use std::sync::Arc;

use truss::http::axum::routing::get;
use truss::prelude::{Controller, HttpModule, Module, ModuleMetadata};

#[derive(Clone, Default)]
pub struct MessagesService;

impl MessagesService {
    pub fn message(&self) -> &'static str {
        "messages module"
    }

    pub fn health_status(&self) -> &'static str {
        "ok"
    }
}

pub struct MessagesModule {
    service: Arc<MessagesService>,
}

impl MessagesModule {
    pub fn new(service: Arc<MessagesService>) -> Self {
        Self { service }
    }
}

impl Module for MessagesModule {
    fn metadata(&self) -> ModuleMetadata {
        ModuleMetadata::new("messages").export::<MessagesService>()
    }
}

impl HttpModule for MessagesModule {
    fn controllers(&self) -> Vec<Controller> {
        let service = Arc::clone(&self.service);
        vec![Controller::new("").get(
            "/messages",
            get(move || {
                let service = Arc::clone(&service);
                async move { service.message() }
            }),
        )]
    }
}
