# truss-rs-core

HTTP-independent module contracts and application validation for Truss.

The core crate defines module names, imports, typed service exports, and graph validation. It does not construct or resolve service values. Pass dependencies through ordinary Rust constructors.

```rust
use truss_rs_core::{Module, ModuleGraph, ModuleMetadata};

struct Clock;
struct TimeModule;

impl Module for TimeModule {
    fn metadata(&self) -> ModuleMetadata {
        ModuleMetadata::new("time").export::<Clock>()
    }
}

let mut modules = ModuleGraph::new();
modules.register(&TimeModule)?;
modules.validate()?;
# Ok::<(), Box<dyn std::error::Error>>(())
```

```toml
[dependencies]
truss-rs-core = "0.2.0"
```

Registry installation is pending publication. See the [Truss roadmap](https://github.com/jayemscript/Truss/blob/main/docs/nestjs-inspired-rust-framework-roadmap.md).
