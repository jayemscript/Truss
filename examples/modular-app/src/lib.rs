use truss::http::axum::{
    Router, extract::Request, middleware, middleware::Next, response::Response, routing::get,
};
use truss::prelude::*;

use messages_feature::MessagesModule;

struct HealthModule;

impl Module for HealthModule {
    fn metadata(&self) -> ModuleMetadata {
        ModuleMetadata::new("health")
    }
}

impl HttpModule for HealthModule {
    fn route_specs(&self) -> Vec<RouteSpec> {
        health_controller().route_specs().to_vec()
    }

    fn router(&self) -> Router {
        health_controller().router()
    }
}

fn health_controller() -> Controller {
    Controller::new("").route("GET", "/health", get(|| async { "ok" }))
}

pub fn app() -> Result<Router, AppBuildError> {
    Ok(AppBuilder::new()
        .module(HealthModule)
        .module(MessagesModule)
        .router(Router::new().route("/plain", get(|| async { "plain Axum route" })))
        .build()?
        .layer(middleware::from_fn(pass_through)))
}

async fn pass_through(request: Request, next: Next) -> Response {
    next.run(request).await
}

#[cfg(test)]
mod tests {
    use tower::ServiceExt;
    use truss::http::axum::{body::Body, http::Request};

    use super::app;

    #[tokio::test]
    async fn serves_local_external_and_plain_axum_routes() {
        let router = app().unwrap();
        for (path, expected) in [
            ("/health", "ok"),
            ("/messages", "messages module"),
            ("/plain", "plain Axum route"),
        ] {
            let response = router
                .clone()
                .oneshot(Request::builder().uri(path).body(Body::empty()).unwrap())
                .await
                .unwrap();
            assert_eq!(response.status(), truss::http::axum::http::StatusCode::OK);
            let body = truss::http::axum::body::to_bytes(response.into_body(), usize::MAX)
                .await
                .unwrap();
            assert_eq!(body, expected);
        }
    }
}
