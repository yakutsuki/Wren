//! Wren command-line entry point for the Phase 0 skeleton.

const VERSION: &str = env!("CARGO_PKG_VERSION");

fn main() {
    println!("Wren {VERSION}");
}

#[cfg(test)]
mod tests {
    use super::VERSION;

    #[test]
    fn version_matches_workspace() {
        assert_eq!(VERSION, wren_domain::VERSION);
    }
}
