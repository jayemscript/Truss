# truss-rs

A modular, NestJS-inspired Rust backend framework built on Axum.

```toml
[dependencies]
truss-rs = "0.2.0"
```

```rust
use truss::prelude::*;

struct HealthModule;
impl Module for HealthModule {
    fn metadata(&self) -> ModuleMetadata { ModuleMetadata::new("health") }
}
impl HttpModule for HealthModule {
    fn controllers(&self) -> Vec<Controller> {
        vec![Controller::new("/health").get("/", truss::http::axum::routing::get(|| async { "ok" }))]
    }
}

let router = AppBuilder::new().module(HealthModule).build()?;
# let _ = router;
# Ok::<(), Box<dyn std::error::Error>>(())
```

The default `axum` feature provides HTTP application composition. The core module and graph APIs remain available with `default-features = false`. Registry installation is pending publication.
