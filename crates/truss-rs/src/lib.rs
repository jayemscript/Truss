//! Public facade for the Truss Rust backend framework.
//!
//! The default `axum` feature re-exports application composition and routing.
//! Disable default features to use only HTTP-independent module contracts.
//!
//! ```
//! use truss::prelude::*;
//!
//! struct HealthModule;
//! impl Module for HealthModule {
//!     fn metadata(&self) -> ModuleMetadata { ModuleMetadata::new("health") }
//! }
//! impl HttpModule for HealthModule {
//!     fn controllers(&self) -> Vec<Controller> {
//!         vec![Controller::new("/health").get(
//!             "/",
//!             truss::http::axum::routing::get(|| async { "ok" }),
//!         )]
//!     }
//! }
//!
//! let router = AppBuilder::new().module(HealthModule).build()?;
//! # let _ = router;
//! # Ok::<(), Box<dyn std::error::Error>>(())
//! ```

pub use truss_rs_core as core;
pub use truss_rs_core::{Module, ModuleGraph, ModuleGraphError, ModuleMetadata, ServiceExport};

#[cfg(feature = "axum")]
pub use truss_rs_axum as http;

pub mod prelude {
    pub use truss_rs_core::{Module, ModuleGraph, ModuleGraphError, ModuleMetadata, ServiceExport};

    #[cfg(feature = "axum")]
    pub use truss_rs_axum::{AppBuildError, AppBuilder, Controller, HttpModule, RouteSpec};
}
