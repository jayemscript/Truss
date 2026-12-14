# truss-rs-axum

Axum adapter, controllers, and HTTP application composition for Truss.

Declare each method route through a controller so Truss can validate the same paths it mounts. Axum handlers and extractors remain available.

```rust
use truss_rs_axum::{AppBuilder, Controller, HttpModule, RouteSpec, axum};
use truss_rs_core::{Module, ModuleMetadata};

struct HealthModule;
impl Module for HealthModule {
    fn metadata(&self) -> ModuleMetadata { ModuleMetadata::new("health") }
}
impl HttpModule for HealthModule {
    fn controllers(&self) -> Vec<Controller> {
        vec![Controller::new("/health").get("/", axum::routing::get(|| async { "ok" }))]
    }
}

let router = AppBuilder::new().module(HealthModule).build()?;
# let _ = router;
# Ok::<(), Box<dyn std::error::Error>>(())
```

```toml
[dependencies]
truss-rs-axum = "0.2.0"
```

Registry installation is pending publication. See the [Truss roadmap](https://github.com/jayemscript/Truss/blob/main/docs/nestjs-inspired-rust-framework-roadmap.md).
