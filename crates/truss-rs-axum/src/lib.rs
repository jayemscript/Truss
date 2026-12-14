use std::collections::BTreeMap;

use axum::{Router, routing::MethodRouter};
use truss_rs_core::{Module, ModuleGraph, ModuleGraphError};

pub use axum;

/// Identifies a route so duplicate module registrations can be reported before serving.
#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct RouteSpec {
    pub method: String,
    pub path: String,
}

impl RouteSpec {
    pub fn new(method: impl Into<String>, path: impl Into<String>) -> Self {
        Self {
            method: method.into(),
            path: path.into(),
        }
    }
}

/// Groups method routes under one path prefix.
#[derive(Default)]
pub struct Controller {
    prefix: String,
    routes: Vec<RouteSpec>,
    router: Router,
}

impl Controller {
    pub fn new(prefix: impl Into<String>) -> Self {
        Self {
            prefix: prefix.into(),
            ..Self::default()
        }
    }

    pub fn route(mut self, method: impl Into<String>, path: &str, route: MethodRouter) -> Self {
        let path = format!(
            "{}/{}",
            self.prefix.trim_end_matches('/'),
            path.trim_start_matches('/')
        );
        let method = method.into();
        self.routes.push(RouteSpec::new(method, path.clone()));
        self.router = self.router.route(&path, route);
        self
    }

    pub fn route_specs(&self) -> &[RouteSpec] {
        &self.routes
    }

    pub fn router(self) -> Router {
        self.router
    }
}

/// An HTTP-capable feature module that can be mounted in a Truss application.
pub trait HttpModule: Module {
    fn route_specs(&self) -> Vec<RouteSpec>;
    fn router(&self) -> Router;
}

/// Composes framework modules with ordinary Axum routes.
#[derive(Default)]
pub struct AppBuilder {
    modules: Vec<Box<dyn HttpModule>>,
    router: Router,
}

impl AppBuilder {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn module<M: HttpModule>(mut self, module: M) -> Self {
        self.modules.push(Box::new(module));
        self
    }

    /// Mount a regular Axum router. Apply Tower layers using Axum's `Router::layer` first.
    pub fn router(mut self, router: Router) -> Self {
        self.router = self.router.merge(router);
        self
    }

    pub fn build(self) -> Result<Router, AppBuildError> {
        let mut graph = ModuleGraph::new();
        let mut routes = BTreeMap::new();
        for module in &self.modules {
            graph.register(module.as_ref())?;
            for route in module.route_specs() {
                let key = (route.method.to_ascii_uppercase(), route.path);
                let module_name = module.metadata().name().to_owned();
                if let Some(previous) = routes.insert(key.clone(), module_name.clone()) {
                    return Err(AppBuildError::DuplicateRoute {
                        method: key.0,
                        path: key.1,
                        first_module: previous,
                        second_module: module_name,
                    });
                }
            }
        }
        graph.validate()?;

        let mut router = self.router;
        for module in self.modules {
            router = router.merge(module.router());
        }
        Ok(router)
    }
}

#[derive(Debug)]
pub enum AppBuildError {
    ModuleGraph(ModuleGraphError),
    DuplicateRoute {
        method: String,
        path: String,
        first_module: String,
        second_module: String,
    },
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

    struct TestModule(&'static str, &'static str);

    impl Module for TestModule {
        fn metadata(&self) -> ModuleMetadata {
            ModuleMetadata::new(self.0)
        }
    }

    impl HttpModule for TestModule {
        fn route_specs(&self) -> Vec<RouteSpec> {
            vec![RouteSpec::new("GET", "/health")]
        }

        fn router(&self) -> Router {
            Router::new().route(self.1, get(|| async { "ok" }))
        }
    }

    #[test]
    fn reports_duplicate_module_routes_before_router_merge() {
        let error = AppBuilder::new()
            .module(TestModule("health-a", "/health"))
            .module(TestModule("health-b", "/health"))
            .build()
            .unwrap_err();
        assert!(error.to_string().contains("duplicate route GET /health"));
    }

    #[test]
    fn accepts_regular_axum_routers() {
        let router = AppBuilder::new()
            .router(Router::new().route("/plain", get(|| async { "plain" })))
            .build();
        assert!(router.is_ok());
    }

    #[tokio::test]
    async fn serves_module_and_plain_axum_routes() {
        let router = AppBuilder::new()
            .module(TestModule("health", "/health"))
            .router(Router::new().route("/plain", get(|| async { "plain" })))
            .build()
            .unwrap();

        for (path, expected) in [("/health", "ok"), ("/plain", "plain")] {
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
}
