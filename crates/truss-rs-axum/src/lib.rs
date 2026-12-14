//! Axum application composition for Truss.
//!
//! Use controllers to declare method routes once, validate module routes,
//! then compose the resulting router with ordinary Axum routes.

use std::{collections::BTreeMap, panic::AssertUnwindSafe};

use axum::{Router, routing::MethodRouter};
use truss_rs_core::{Module, ModuleGraph, ModuleGraphError};

pub use axum;

/// Identifies an HTTP route for conflict checks during application startup.
#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct RouteSpec {
    /// Uppercase HTTP method name.
    pub method: String,
    /// Fully prefixed route path.
    pub path: String,
}

impl RouteSpec {
    /// Create metadata for an HTTP route.
    pub fn new(method: impl Into<String>, path: impl Into<String>) -> Self {
        Self {
            method: method.into().to_ascii_uppercase(),
            path: path.into(),
        }
    }
}

struct RouteDeclaration {
    spec: RouteSpec,
    method_router: MethodRouter,
}

/// Groups routes under an optional path prefix.
///
/// Each method builder records route metadata and its Axum handler together,
/// so Truss validates the same declaration that it later mounts.
#[derive(Default)]
pub struct Controller {
    prefix: String,
    routes: Vec<RouteDeclaration>,
}

impl Controller {
    /// Create a controller with an optional route prefix.
    pub fn new(prefix: impl Into<String>) -> Self {
        Self {
            prefix: prefix.into(),
            ..Self::default()
        }
    }

    /// Register one GET route. Pass an Axum `get(handler)` method router.
    pub fn get(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("GET", path, route);
        self
    }

    /// Register one POST route. Pass an Axum `post(handler)` method router.
    pub fn post(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("POST", path, route);
        self
    }

    /// Register one PUT route. Pass an Axum `put(handler)` method router.
    pub fn put(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("PUT", path, route);
        self
    }

    /// Register one PATCH route. Pass an Axum `patch(handler)` method router.
    pub fn patch(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("PATCH", path, route);
        self
    }

    /// Register one DELETE route. Pass an Axum `delete(handler)` method router.
    pub fn delete(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("DELETE", path, route);
        self
    }

    /// Register one HEAD route. Pass an Axum `head(handler)` method router.
    pub fn head(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("HEAD", path, route);
        self
    }

    /// Register one OPTIONS route. Pass an Axum `options(handler)` method router.
    pub fn options(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("OPTIONS", path, route);
        self
    }

    /// Register one TRACE route. Pass an Axum `trace(handler)` method router.
    pub fn trace(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("TRACE", path, route);
        self
    }

    /// Register one CONNECT route. Pass an Axum `connect(handler)` method router.
    pub fn connect(mut self, path: &str, route: MethodRouter) -> Self {
        self.add("CONNECT", path, route);
        self
    }

    fn add(&mut self, method: &str, path: &str, method_router: MethodRouter) {
        let prefix = self.prefix.trim_end_matches('/');
        let path = path.trim_start_matches('/');
        let full_path = match (prefix.is_empty(), path.is_empty()) {
            (true, true) => "/".to_owned(),
            (true, false) => format!("/{path}"),
            (false, true) => prefix.to_owned(),
            (false, false) => format!("{prefix}/{path}"),
        };
        self.routes.push(RouteDeclaration {
            spec: RouteSpec::new(method, full_path),
            method_router,
        });
    }

    /// Return metadata generated from the controller's method declarations.
    pub fn route_specs(&self) -> Vec<RouteSpec> {
        self.routes.iter().map(|route| route.spec.clone()).collect()
    }

    /// Build an Axum router from the declared routes.
    pub fn router(self) -> Router {
        let mut grouped = BTreeMap::<String, MethodRouter>::new();
        for route in self.routes {
            let path = route.spec.path;
            if let Some(existing) = grouped.remove(&path) {
                grouped.insert(path, existing.merge(route.method_router));
            } else {
                grouped.insert(path, route.method_router);
            }
        }
        grouped
            .into_iter()
            .fold(Router::new(), |router, (path, method_router)| {
                router.route(&path, method_router)
            })
    }
}

/// An HTTP-capable feature module mounted in a Truss application.
///
/// Return the same controller declarations that build the module's router.
/// Truss derives route metadata from these declarations before composition.
pub trait HttpModule: Module {
    /// Return controller declarations for route validation and composition.
    fn controllers(&self) -> Vec<Controller>;

    /// Return route metadata derived from the controller declarations.
    fn route_specs(&self) -> Vec<RouteSpec> {
        self.controllers()
            .into_iter()
            .flat_map(|controller| controller.route_specs())
            .collect()
    }

    /// Build a router from the controller declarations.
    fn router(&self) -> Router {
        self.controllers()
            .into_iter()
            .fold(Router::new(), |router, controller| {
                router.merge(controller.router())
            })
    }
}

/// Composes framework modules with regular Axum routers.
#[derive(Default)]
pub struct AppBuilder {
    modules: Vec<Box<dyn HttpModule>>,
    routers: Vec<Router>,
}

impl AppBuilder {
    /// Start a new application composition.
    pub fn new() -> Self {
        Self::default()
    }

    /// Register a Truss HTTP module.
    pub fn module<M: HttpModule>(mut self, module: M) -> Self {
        self.modules.push(Box::new(module));
        self
    }

    /// Mount an opaque Axum router. Apply Tower layers to that router first.
    ///
    /// Axum does not expose route metadata for arbitrary third-party routers.
    /// Composition conflicts are therefore reported as startup errors.
    pub fn router(mut self, router: Router) -> Self {
        self.routers.push(router);
        self
    }

    /// Validate registered modules and routes, then build the Axum router.
    pub fn build(self) -> Result<Router, AppBuildError> {
        let mut graph = ModuleGraph::new();
        let mut routes = BTreeMap::new();
        let mut module_controllers = Vec::with_capacity(self.modules.len());

        for module in &self.modules {
            graph.register(module.as_ref())?;
            let module_name = module.metadata().name().to_owned();
            let controllers = module.controllers();
            for route in controllers.iter().flat_map(Controller::route_specs) {
                let key = (route.method.clone(), route.path.clone());
                if let Some(previous) = routes.insert(key.clone(), module_name.clone()) {
                    return Err(AppBuildError::DuplicateRoute {
                        method: key.0,
                        path: key.1,
                        first_module: previous,
                        second_module: module_name,
                    });
                }
            }
            module_controllers.push((module_name, controllers));
        }
        graph.validate()?;

        let mut router = Router::new();
        for (module, controllers) in module_controllers {
            let mut next = Router::new();
            for controller in controllers {
                let controller_router =
                    try_build_controller(controller, format!("controller in module '{module}'"))?;
                next = try_merge(
                    next,
                    controller_router,
                    format!("controllers in module '{module}'"),
                )?;
            }
            router = try_merge(router, next, format!("module '{module}'"))?;
        }
        for (index, next) in self.routers.into_iter().enumerate() {
            router = try_merge(router, next, format!("direct Axum router {}", index + 1))?;
        }
        Ok(router)
    }
}

fn try_build_controller(controller: Controller, source: String) -> Result<Router, AppBuildError> {
    std::panic::catch_unwind(AssertUnwindSafe(|| controller.router())).map_err(|_| {
        AppBuildError::RouterComposition {
            source,
            guidance: "check for conflicting Axum route patterns and duplicate method declarations"
                .into(),
        }
    })
}

fn try_merge(left: Router, right: Router, source: String) -> Result<Router, AppBuildError> {
    std::panic::catch_unwind(AssertUnwindSafe(|| left.merge(right))).map_err(|_| {
        AppBuildError::RouterComposition {
            source,
            guidance: "check for overlapping route patterns, paths, or methods; third-party Axum route metadata is opaque to Truss".into(),
        }
    })
}

#[derive(Debug)]
pub enum AppBuildError {
    /// Module registration or dependency validation failed.
    ModuleGraph(ModuleGraphError),
    /// Two framework modules declared the same method and path.
    DuplicateRoute {
        method: String,
        path: String,
        first_module: String,
        second_module: String,
    },
    /// Axum rejected composition of routers or route patterns.
    RouterComposition { source: String, guidance: String },
}

impl From<ModuleGraphError> for AppBuildError {
    fn from(error: ModuleGraphError) -> Self {
        Self::ModuleGraph(error)
    }
}

impl std::fmt::Display for AppBuildError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::ModuleGraph(error) => write!(f, "{error}"),
            Self::DuplicateRoute {
                method,
                path,
                first_module,
                second_module,
            } => write!(
                f,
                "duplicate route {method} {path} in modules '{first_module}' and '{second_module}'"
            ),
            Self::RouterComposition { source, guidance } => {
                write!(f, "could not compose {source}: {guidance}")
            }
        }
    }
}

impl std::error::Error for AppBuildError {}

#[cfg(test)]
mod tests {
    use axum::{Router, body::Body, http::Request, routing::get};
    use tower::ServiceExt;
    use truss_rs_core::{Module, ModuleMetadata};

    use super::*;

    struct TestModule {
        name: &'static str,
        prefix: &'static str,
        path: &'static str,
    }

    impl Module for TestModule {
        fn metadata(&self) -> ModuleMetadata {
            ModuleMetadata::new(self.name)
        }
    }

    impl HttpModule for TestModule {
        fn controllers(&self) -> Vec<Controller> {
            vec![Controller::new(self.prefix).get(self.path, get(|| async { "ok" }))]
        }
    }

    #[test]
    fn reports_duplicate_module_routes_before_composition() {
        let error = AppBuilder::new()
            .module(TestModule {
                name: "a",
                prefix: "",
                path: "/health",
            })
            .module(TestModule {
                name: "b",
                prefix: "",
                path: "/health",
            })
            .build()
            .unwrap_err();
        assert!(error.to_string().contains("duplicate route GET /health"));
    }

    #[test]
    fn reports_conflict_with_an_opaque_axum_router() {
        let error = AppBuilder::new()
            .module(TestModule {
                name: "health",
                prefix: "",
                path: "/health",
            })
            .router(Router::new().route("/health", get(|| async { "duplicate" })))
            .build()
            .unwrap_err();
        assert!(
            error
                .to_string()
                .contains("third-party Axum route metadata is opaque")
        );
    }

    #[test]
    fn reports_conflicting_axum_route_patterns() {
        struct PatternModule;
        impl Module for PatternModule {
            fn metadata(&self) -> ModuleMetadata {
                ModuleMetadata::new("patterns")
            }
        }
        impl HttpModule for PatternModule {
            fn controllers(&self) -> Vec<Controller> {
                vec![
                    Controller::new("").get("/users/{id}", get(|| async { "id" })),
                    Controller::new("").get("/users/{name}", get(|| async { "name" })),
                ]
            }
        }

        let error = AppBuilder::new().module(PatternModule).build().unwrap_err();
        assert!(error.to_string().contains("overlapping route patterns"));
    }

    #[tokio::test]
    async fn serves_prefixed_modules_and_plain_axum_routes() {
        let router = AppBuilder::new()
            .module(TestModule {
                name: "health",
                prefix: "/api",
                path: "/health",
            })
            .router(Router::new().route("/plain", get(|| async { "plain" })))
            .build()
            .unwrap();

        for (path, expected) in [("/api/health", "ok"), ("/plain", "plain")] {
            let response = router
                .clone()
                .oneshot(Request::builder().uri(path).body(Body::empty()).unwrap())
                .await
                .unwrap();
            assert_eq!(response.status(), axum::http::StatusCode::OK);
            let body = axum::body::to_bytes(response.into_body(), usize::MAX)
                .await
                .unwrap();
            assert_eq!(body, expected);
        }
    }

    #[tokio::test]
    async fn combines_different_methods_on_one_path() {
        use axum::routing::post;

        struct MultiMethodModule;
        impl Module for MultiMethodModule {
            fn metadata(&self) -> ModuleMetadata {
                ModuleMetadata::new("multi")
            }
        }
        impl HttpModule for MultiMethodModule {
            fn controllers(&self) -> Vec<Controller> {
                vec![
                    Controller::new("")
                        .get("/same", get(|| async { "get" }))
                        .post("/same", post(|| async { "post" })),
                ]
            }
        }

        let router = AppBuilder::new().module(MultiMethodModule).build().unwrap();
        let response = router
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/same")
                    .body(Body::empty())
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), axum::http::StatusCode::OK);
        let body = axum::body::to_bytes(response.into_body(), usize::MAX)
            .await
            .unwrap();
        assert_eq!(body, "post");
    }

    #[tokio::test]
    async fn retains_axum_path_query_header_and_json_extractors() {
        use axum::{
            Json,
            extract::{Path, Query},
            http::HeaderMap,
            routing::post,
        };
        use std::collections::HashMap;

        struct ExtractorModule;
        impl Module for ExtractorModule {
            fn metadata(&self) -> ModuleMetadata {
                ModuleMetadata::new("extractors")
            }
        }
        impl HttpModule for ExtractorModule {
            fn controllers(&self) -> Vec<Controller> {
                vec![Controller::new("/items").post(
                    "/{id}",
                    post(
                        |Path(id): Path<u32>,
                         Query(query): Query<HashMap<String, String>>,
                         headers: HeaderMap,
                         Json(body): Json<serde_json::Value>| async move {
                            format!(
                                "{id}:{}:{}:{}",
                                query.get("view").unwrap(),
                                headers.get("x-trace").unwrap().to_str().unwrap(),
                                body["name"].as_str().unwrap()
                            )
                        },
                    ),
                )]
            }
        }

        let response = AppBuilder::new()
            .module(ExtractorModule)
            .build()
            .unwrap()
            .oneshot(
                Request::builder()
                    .method("POST")
                    .uri("/items/17?view=full")
                    .header("content-type", "application/json")
                    .header("x-trace", "trace-1")
                    .body(Body::from(r#"{"name":"sample"}"#))
                    .unwrap(),
            )
            .await
            .unwrap();
        assert_eq!(response.status(), axum::http::StatusCode::OK);
        let body = axum::body::to_bytes(response.into_body(), usize::MAX)
            .await
            .unwrap();
        assert_eq!(body, "17:full:trace-1:sample");
    }
}
