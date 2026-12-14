use truss::http::axum::{Router, routing::get};
use truss::prelude::{Controller, HttpModule, Module, ModuleMetadata, RouteSpec};

pub struct MessagesModule;

impl Module for MessagesModule {
    fn metadata(&self) -> ModuleMetadata {
        ModuleMetadata::new("messages").import("health")
    }
}

impl HttpModule for MessagesModule {
    fn route_specs(&self) -> Vec<RouteSpec> {
        messages_controller().route_specs().to_vec()
    }

    fn router(&self) -> Router {
        messages_controller().router()
    }
}

fn messages_controller() -> Controller {
    Controller::new("").route("GET", "/messages", get(|| async { "messages module" }))
}
