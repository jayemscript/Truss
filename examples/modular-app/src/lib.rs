use std::sync::Arc;

use truss::http::axum::{Router, extract::Request, middleware, middleware::Next, response::Response, routing::get};
use truss::prelude::*;

use messages_feature::{MessagesModule, MessagesService};

struct HealthModule {
    messages: Arc<MessagesService>,
}

impl HealthModule {
    fn new(messages: Arc<MessagesService>) -> Self {
        Self { messages }
    }
}

impl Module for HealthModule {
    fn metadata(&self) -> ModuleMetadata {
        ModuleMetadata::new("health").import_export::<MessagesService>("messages")
    }
}

impl HttpModule for HealthModule {
    fn controllers(&self) -> Vec<Controller> {
        let messages = Arc::clone(&self.messages);
        vec![Controller::new("").get(
            "/health",
            get(move || {
                let messages = Arc::clone(&messages);
                async move { messages.health_status() }
            }),
        )]
    }
}

pub fn app() -> Result<Router, AppBuildError> {
    let messages_service = Arc::new(MessagesService);
    Ok(AppBuilder::new()
        .module(HealthModule::new(Arc::clone(&messages_service)))
        .module(MessagesModule::new(messages_service))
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
