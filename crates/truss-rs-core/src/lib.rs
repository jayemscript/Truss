use std::collections::{BTreeMap, BTreeSet};

/// Describes a feature module and the modules it imports.
#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ModuleMetadata {
    name: String,
    imports: Vec<String>,
}

impl ModuleMetadata {
    pub fn new(name: impl Into<String>) -> Self {
        Self {
            name: name.into(),
            imports: Vec::new(),
        }
    }

    pub fn import(mut self, module: impl Into<String>) -> Self {
        self.imports.push(module.into());
        self
    }

    pub fn name(&self) -> &str {
        &self.name
    }

    pub fn imports(&self) -> &[String] {
        &self.imports
    }
}

/// Implemented by application and extension modules.
pub trait Module: Send + Sync + 'static {
    fn metadata(&self) -> ModuleMetadata;
}

/// A validated set of registered feature modules.
#[derive(Clone, Debug, Default)]
pub struct ModuleGraph {
    modules: BTreeMap<String, ModuleMetadata>,
}

impl ModuleGraph {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn register<M: Module + ?Sized>(&mut self, module: &M) -> Result<(), ModuleGraphError> {
        let metadata = module.metadata();
        if metadata.name.trim().is_empty() {
            return Err(ModuleGraphError::EmptyName);
        }
        let name = metadata.name.clone();
        if self.modules.contains_key(&name) {
            return Err(ModuleGraphError::DuplicateModule(name));
        }
        self.modules.insert(name, metadata);
        Ok(())
    }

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
        }

        let mut complete = BTreeSet::new();
        let mut active = Vec::new();
        for name in self.modules.keys() {
            self.visit(name, &mut complete, &mut active)?;
        }
        Ok(())
    }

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
    EmptyName,
    DuplicateModule(String),
    MissingImport { module: String, imported: String },
    ImportCycle(Vec<String>),
}

impl std::fmt::Display for ModuleGraphError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::EmptyName => write!(f, "module name cannot be empty"),
            Self::DuplicateModule(name) => {
                write!(f, "module '{name}' is registered more than once")
            }
            Self::MissingImport { module, imported } => {
                write!(f, "module '{module}' imports missing module '{imported}'")
            }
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
}
