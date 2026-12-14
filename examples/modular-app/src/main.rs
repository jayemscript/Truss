#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:3000").await?;
    truss::http::axum::serve(listener, modular_app_example::app()?).await?;
    Ok(())
}
