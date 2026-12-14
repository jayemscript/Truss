use anyhow::{Result, bail};

const RUST_RESERVED: &[&str] = &[
    "as", "async", "await", "break", "const", "continue", "crate", "dyn", "else", "enum", "extern",
    "false", "fn", "for", "if", "impl", "in", "let", "loop", "match", "mod", "move", "mut", "pub",
    "ref", "return", "self", "Self", "static", "struct", "super", "trait", "true", "type",
    "unsafe", "use", "where", "while", "abstract", "become", "box", "do", "final", "macro",
    "override", "priv", "typeof", "unsized", "virtual", "yield", "try", "gen",
];

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ModuleName {
    pub rust_name: String,
    pub type_name: String,
    pub http_path: String,
}

/// Convert a user module name into a Rust name, type name, and route path.
pub fn module_name(input: &str) -> Result<ModuleName> {
    if input.is_empty()
        || !input
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        bail!(
            "invalid module name '{input}'. Use ASCII letters, numbers, '-' or '_' without path separators"
        );
    }
    let mut words = Vec::new();
    for word in input.split(['-', '_']) {
        if word.is_empty() {
            bail!("invalid module name '{input}'. Separators must be between name parts");
        }
        words.push(word.to_ascii_lowercase());
    }
    if !words[0].as_bytes()[0].is_ascii_alphabetic() {
        bail!("invalid module name '{input}'. Start with an ASCII letter");
    }
    let rust_name = words.join("_");
    if RUST_RESERVED.contains(&rust_name.as_str()) || rust_name == "health" {
        bail!("module name '{input}' is reserved by Rust or the generated Truss application");
    }
    let mut type_name = String::new();
    for word in &words {
        let mut chars = word.chars();
        if let Some(first) = chars.next() {
            type_name.extend(first.to_uppercase());
            type_name.extend(chars);
        }
    }
    let http_path = format!("/{}", words.join("-"));
    Ok(ModuleName {
        rust_name,
        type_name,
        http_path,
    })
}

/// Validate an application name before using it as a directory name.
pub fn project_name(name: &str) -> Result<()> {
    let mut chars = name.chars();
    let Some(first) = chars.next() else {
        bail!("project name cannot be empty");
    };
    if !first.is_ascii_alphabetic()
        || !chars.all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
    {
        bail!(
            "invalid project name '{name}'. Use an ASCII letter first, followed by letters, numbers, '-' or '_'"
        );
    }
    let device = name.to_ascii_uppercase();
    if matches!(
        device.as_str(),
        "CON"
            | "PRN"
            | "AUX"
            | "NUL"
            | "COM1"
            | "COM2"
            | "COM3"
            | "COM4"
            | "COM5"
            | "COM6"
            | "COM7"
            | "COM8"
            | "COM9"
            | "LPT1"
            | "LPT2"
            | "LPT3"
            | "LPT4"
            | "LPT5"
            | "LPT6"
            | "LPT7"
            | "LPT8"
            | "LPT9"
    ) {
        bail!("'{name}' is reserved on Windows");
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalizes_module_names() {
        assert_eq!(
            module_name("User-Messages").unwrap(),
            ModuleName {
                rust_name: "user_messages".into(),
                type_name: "UserMessages".into(),
                http_path: "/user-messages".into(),
            }
        );
    }

    #[test]
    fn rejects_traversal_keywords_and_reserved_names() {
        for name in [
            "../escape",
            "messages/foo",
            "async",
            "health",
            "foo--bar",
            "9lives",
        ] {
            assert!(module_name(name).is_err(), "accepted {name}");
        }
    }
}
