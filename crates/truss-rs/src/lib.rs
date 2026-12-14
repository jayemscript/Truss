pub use truss_rs_core as core;
pub use truss_rs_core::{Module, ModuleGraph, ModuleGraphError, ModuleMetadata};

#[cfg(feature = "axum")]
pub use truss_rs_axum as http;

pub mod prelude {
    pub use truss_rs_core::{Module, ModuleGraph, ModuleGraphError, ModuleMetadata};

    #[cfg(feature = "axum")]
    pub use truss_rs_axum::{AppBuildError, AppBuilder, Controller, HttpModule, RouteSpec};
}
