use std::{
    any::{TypeId, type_name},
    collections::{BTreeMap, BTreeSet},
};

/// Describes a feature module, its module dependencies, and its public services.
///
/// A module declares service types that it makes available to importing modules.
/// The framework does not construct or resolve these services. Applications pass
/// values through ordinary Rust constructors.
///
/// ```
/// use truss_rs_core::{ModuleMetadata, ModuleGraph, Module};
///
/// struct HealthService;
/// struct HealthModule;
/// impl Module for HealthModule {
///     fn metadata(&self) -> ModuleMetadata {
///         ModuleMetadata::new("health").export::<HealthService>()
///     }
/// }
///
/// struct MessagesModule;
/// impl Module for MessagesModule {
///     fn metadata(&self) -> ModuleMetadata {
///         ModuleMetadata::new("messages").import_export::<HealthService>("health")
///     }
/// }
///
/// let mut graph = ModuleGraph::new();
/// graph.register(&HealthModule).unwrap();
/// graph.register(&MessagesModule).unwrap();
/// graph.validate().unwrap();
/// ```
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ModuleMetadata {
    name: String,
    imports: Vec<String>,
    exports: Vec<ServiceExport>,
    required_exports: Vec<RequiredExport>,
}

impl ModuleMetadata {
    /// Create metadata for a named module.
    pub fn new(name: impl Into<String>) -> Self {
        Self {
            name: name.into(),
            imports: Vec::new(),
            exports: Vec::new(),
            required_exports: Vec::new(),
        }
    }

    /// Declare a dependency on another registered module.
    pub fn import(mut self, module: impl Into<String>) -> Self {
        self.imports.push(module.into());
        self
    }

    /// Declare a typed service made available to modules that import this module.
    ///
    /// Service values are still created and passed through application constructors.
    pub fn export<T: Send + Sync + 'static>(mut self) -> Self {
        self.exports.push(ServiceExport::of::<T>());
        self
    }

    /// Import a module and require it to export service type `T`.
    ///
    /// This also declares the module dependency, so a separate call to [`Self::import`]
    /// is unnecessary.
    pub fn import_export<T: Send + Sync + 'static>(mut self, module: impl Into<String>) -> Self {
        let module = module.into();
        self.imports.push(module.clone());
        self.required_exports.push(RequiredExport {
            module,
            service: ServiceExport::of::<T>(),
        });
        self
    }

    /// Return the module's registered name.
    pub fn name(&self) -> &str {
        &self.name
    }

    /// Return the module names this module imports.
    pub fn imports(&self) -> &[String] {
        &self.imports
    }

    /// Return the typed service declarations made by this module.
    pub fn exports(&self) -> &[ServiceExport] {
        &self.exports
    }
}

/// Type identity and display name for a service declared by a module.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ServiceExport {
    type_id: TypeId,
    type_name: &'static str,
}

impl ServiceExport {
    fn of<T: Send + Sync + 'static>() -> Self {
        Self {
            type_id: TypeId::of::<T>(),
            type_name: type_name::<T>(),
        }
    }

    /// The Rust type name used in validation diagnostics.
    pub fn type_name(&self) -> &'static str {
        self.type_name
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
struct RequiredExport {
    module: String,
    service: ServiceExport,
}

/// Implemented by application and extension modules.
pub trait Module: Send + Sync + 'static {
    /// Describe this module's imports and exported service types.
    fn metadata(&self) -> ModuleMetadata;
}

/// A validated set of registered feature modules.
#[derive(Clone, Debug, Default)]
pub struct ModuleGraph {
    modules: BTreeMap<String, ModuleMetadata>,
}

impl ModuleGraph {
    /// Create an empty module registry.
    pub fn new() -> Self {
        Self::default()
    }

    /// Register a module and reject duplicate names or service exports.
    pub fn register<M: Module + ?Sized>(&mut self, module: &M) -> Result<(), ModuleGraphError> {
        let metadata = module.metadata();
        if metadata.name.trim().is_empty() {
            return Err(ModuleGraphError::EmptyName);
        }
        let name = metadata.name.clone();
        if self.modules.contains_key(&name) {
            return Err(ModuleGraphError::DuplicateModule(name));
        }
        let mut declared = BTreeSet::new();
        for export in &metadata.exports {
            if !declared.insert(export.type_id) {
                return Err(ModuleGraphError::DuplicateExport {
                    module: name,
                    service: export.type_name,
                });
            }
        }
        self.modules.insert(name, metadata);
        Ok(())
    }

    /// Validate module imports, service requirements, and cycles.
    pub fn validate(&self) -> Result<(), ModuleGraphError> {
        for metadata in self.modules.values() {
            for dependency in &metadata.imports {
                if !self.modules.contains_key(dependency) {
                    return Err(ModuleGraphError::MissingImport {
                        module: metadata.name.clone(),
                        imported: dependency.clone(),
                    });
                }
            }
            for required in &metadata.required_exports {
                let Some(imported) = self.modules.get(&required.module) else {
                    // The missing module has already been reported above.
                    continue;
                };
                if !imported
                    .exports
                    .iter()
                    .any(|export| export.type_id == required.service.type_id)
                {
                    return Err(ModuleGraphError::MissingExport {
                        module: metadata.name.clone(),
                        imported: required.module.clone(),
                        service: required.service.type_name,
                    });
                }
            }
        }

        let mut complete = BTreeSet::new();
        let mut active = Vec::new();
        for name in self.modules.keys() {
            self.visit(name, &mut complete, &mut active)?;
        }
        Ok(())
    }

    /// Iterate over registered module metadata.
    pub fn modules(&self) -> impl Iterator<Item = &ModuleMetadata> {
        self.modules.values()
    }

    fn visit(
        &self,
        name: &str,
        complete: &mut BTreeSet<String>,
        active: &mut Vec<String>,
    ) -> Result<(), ModuleGraphError> {
        if complete.contains(name) {
            return Ok(());
        }
        if let Some(start) = active.iter().position(|item| item == name) {
            let mut cycle = active[start..].to_vec();
            cycle.push(name.to_owned());
            return Err(ModuleGraphError::ImportCycle(cycle));
        }
        active.push(name.to_owned());
        if let Some(metadata) = self.modules.get(name) {
            for dependency in &metadata.imports {
                self.visit(dependency, complete, active)?;
            }
        }
        active.pop();
        complete.insert(name.to_owned());
        Ok(())
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub enum ModuleGraphError {
    /// A module name was empty.
    EmptyName,
    /// A module name was registered more than once.
    DuplicateModule(String),
    /// A module declared the same typed export more than once.
    DuplicateExport {
        module: String,
        service: &'static str,
    },
    /// A module imported a name that was not registered.
    MissingImport { module: String, imported: String },
    /// An imported module did not declare the required service type.
    MissingExport {
        module: String,
        imported: String,
        service: &'static str,
    },
    /// Registered modules form a cycle of imports.
    ImportCycle(Vec<String>),
}

impl std::fmt::Display for ModuleGraphError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::EmptyName => write!(f, "module name cannot be empty"),
            Self::DuplicateModule(name) => {
                write!(f, "module '{name}' is registered more than once")
            }
            Self::DuplicateExport { module, service } => {
                write!(
                    f,
                    "module '{module}' declares service '{service}' more than once"
                )
            }
            Self::MissingImport { module, imported } => {
                write!(f, "module '{module}' imports missing module '{imported}'")
            }
            Self::MissingExport {
                module,
                imported,
                service,
            } => write!(
                f,
                "module '{module}' requires service '{service}' from '{imported}', but it is not exported"
            ),
            Self::ImportCycle(chain) => write!(f, "module import cycle: {}", chain.join(" -> ")),
        }
    }
}

impl std::error::Error for ModuleGraphError {}

#[cfg(test)]
mod tests {
    use super::*;

    struct TestModule(ModuleMetadata);

    impl Module for TestModule {
        fn metadata(&self) -> ModuleMetadata {
            self.0.clone()
        }
    }

    #[test]
    fn validates_imports_and_reports_missing_modules() {
        let mut graph = ModuleGraph::new();
        graph
            .register(&TestModule(
                ModuleMetadata::new("messages").import("health"),
            ))
            .unwrap();
        assert_eq!(
            graph.validate(),
            Err(ModuleGraphError::MissingImport {
                module: "messages".into(),
                imported: "health".into()
            })
        );
        graph
            .register(&TestModule(ModuleMetadata::new("health")))
            .unwrap();
        assert!(graph.validate().is_ok());
    }

    #[test]
    fn reports_module_import_cycles() {
        let mut graph = ModuleGraph::new();
        graph
            .register(&TestModule(ModuleMetadata::new("a").import("b")))
            .unwrap();
        graph
            .register(&TestModule(ModuleMetadata::new("b").import("a")))
            .unwrap();
        assert_eq!(
            graph.validate(),
            Err(ModuleGraphError::ImportCycle(vec![
                "a".into(),
                "b".into(),
                "a".into()
            ]))
        );
    }

    struct HealthService;
    struct LoggerService;

    #[test]
    fn validates_typed_service_exports() {
        let health = TestModule(ModuleMetadata::new("health").export::<HealthService>());
        let messages =
            TestModule(ModuleMetadata::new("messages").import_export::<HealthService>("health"));
        let mut graph = ModuleGraph::new();
        graph.register(&health).unwrap();
        graph.register(&messages).unwrap();
        assert!(graph.validate().is_ok());
    }

    #[test]
    fn reports_required_service_that_is_not_exported() {
        let health = TestModule(ModuleMetadata::new("health").export::<HealthService>());
        let messages =
            TestModule(ModuleMetadata::new("messages").import_export::<LoggerService>("health"));
        let mut graph = ModuleGraph::new();
        graph.register(&health).unwrap();
        graph.register(&messages).unwrap();
        assert_eq!(
            graph.validate(),
            Err(ModuleGraphError::MissingExport {
                module: "messages".into(),
                imported: "health".into(),
                service: type_name::<LoggerService>(),
            })
        );
    }

    #[test]
    fn rejects_duplicate_typed_exports() {
        let module = TestModule(
            ModuleMetadata::new("health")
                .export::<HealthService>()
                .export::<HealthService>(),
        );
        let mut graph = ModuleGraph::new();
        assert_eq!(
            graph.register(&module),
            Err(ModuleGraphError::DuplicateExport {
                module: "health".into(),
                service: type_name::<HealthService>(),
            })
        );
    }
}
