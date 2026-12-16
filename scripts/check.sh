#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

check_boundaries() {
    printf '\n==> Wren crate dependency boundaries\n'
    python3 - <<'PY'
import json
from pathlib import Path
import subprocess
import sys

allowed = {
    "wren-domain": set(),
    "wren-storage": {"wren-domain"},
    "wren-memory": {"wren-domain", "wren-storage"},
    "wren-llm": {"wren-domain"},
    "wren-agent": {"wren-domain", "wren-storage", "wren-memory", "wren-llm"},
    "wren-ui": {"wren-domain"},
    "wren-app": {
        "wren-domain", "wren-storage", "wren-memory",
        "wren-llm", "wren-agent", "wren-ui",
    },
}
core = {"wren-storage", "wren-memory", "wren-llm", "wren-agent"}
outer = {"wren-ui", "wren-app"}


def metadata(*flags):
    return json.loads(subprocess.check_output(
        ["cargo", "metadata", "--format-version", "1", *flags],
        text=True,
    ))


def fail(message):
    sys.exit(f"Dependency boundary violation: {message}")


declared = metadata("--no-deps")
members = {package["name"]: package for package in declared["packages"]}
if members.keys() != allowed.keys() or len(declared["workspace_members"]) != len(allowed):
    fail(f"expected exactly {', '.join(sorted(allowed))}; found {', '.join(sorted(members))}")

member_paths = {
    name: Path(package["manifest_path"]).parent.resolve()
    for name, package in members.items()
}
for name, package in members.items():
    if member_paths[name] != (Path("crates") / name).resolve():
        fail(f"{name} must be located at crates/{name}")
    for dependency in package["dependencies"]:
        target = dependency["name"]
        if name == "wren-domain":
            fail(f"{name} must have zero dependencies (found {target})")
        if target in members:
            path = dependency["path"]
            if path is None or Path(path).resolve() != member_paths[target]:
                fail(f"{name} must use the workspace path for {target}")
            if target not in allowed[name]:
                fail(f"{name} may not depend on {target}")

# The resolved graph also covers paths through external crates.
resolved = metadata("--all-features")
names = {package["id"]: package["name"] for package in resolved["packages"]}
edges = {node["id"]: node["dependencies"] for node in resolved["resolve"]["nodes"]}
for name in sorted(core):
    root = members[name]["id"]
    visited = {root}
    pending = list(edges[root])
    while pending:
        dependency = pending.pop()
        if dependency in visited:
            continue
        if names[dependency] in outer:
            fail(f"{name} reaches {names[dependency]} in the resolved graph")
        visited.add(dependency)
        pending.extend(edges[dependency])

print("Dependency boundaries OK (7 workspace crates).")
PY
}

case "${1-}" in
    --boundaries-only)
        check_boundaries
        exit 0
        ;;
    "")
        ;;
    *)
        printf 'Usage: %s [--boundaries-only]\n' "$0" >&2
        exit 2
        ;;
esac

printf '==> cargo fmt --all -- --check\n'
cargo fmt --all -- --check
check_boundaries

printf '\n==> cargo clippy --workspace --all-targets -- -D warnings\n'
cargo clippy --workspace --all-targets -- -D warnings

printf '\n==> cargo test --workspace\n'
cargo test --workspace

if command -v cargo-deny >/dev/null 2>&1; then
    printf '\n==> cargo deny check\n'
    cargo deny check
else
    printf '\n==> cargo-deny is not installed; license and advisory checks run in CI.\n'
fi

printf '\nAll local checks passed.\n'
