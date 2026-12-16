//! Pure domain models and algorithms.

/// Cargo package version of this crate.
pub const VERSION: &str = env!("CARGO_PKG_VERSION");

#[cfg(test)]
mod tests {
    use super::VERSION;

    #[test]
    fn version_has_numeric_major_component() {
        assert!(
            VERSION
                .split('.')
                .next()
                .and_then(|part| part.parse::<u64>().ok())
                .is_some()
        );
    }
}
