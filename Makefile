.PHONY: dev prod build test

ARGS ?= --help

dev:
	cargo run --locked -- $(ARGS)

prod:
	cargo run --release --locked -- $(ARGS)

build:
	cargo build --release --locked

test:
	cargo test --workspace --locked
