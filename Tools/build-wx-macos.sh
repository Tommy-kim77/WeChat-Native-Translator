#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

root=$(pwd -P)
engine_commit=3abec1e85c681674bc744bb28c272e71a68a660e
checkout="$root/.build/wx-macos-v2.3.0"
patch="$root/patches/agent-wechat-v2.3.0-macos-sidecar.patch"
if [[ ! -d "$checkout" ]]; then
    mkdir -p "$root/.build"
    git clone --depth 1 --branch v2.3.0 https://github.com/thisnick/agent-wechat.git "$checkout"
fi
if [[ "$(git -C "$checkout" rev-parse HEAD)" != "$engine_commit" ]]; then
    printf '%s\n' 'Unexpected wx source commit. Use a fresh engine checkout.' >&2
    exit 1
fi
# Rebuild safely whether this dedicated checkout is clean or already patched.
if [[ -z "$(git -C "$checkout" status --porcelain)" ]]; then
    git -C "$checkout" apply --index "$patch"
else
    current=$(git -C "$checkout" diff --cached --binary HEAD | git patch-id --stable)
    expected=$(git patch-id --stable < "$patch")
    if [[ "$current" != "$expected" ]] || ! git -C "$checkout" diff --quiet ||         [[ -n "$(git -C "$checkout" ls-files --others --exclude-standard)" ]]; then
        printf '%s\n' 'Unexpected local changes in the wx build checkout.' >&2
        exit 1
    fi
fi

rustup_bin=$(command -v rustup || true)
if [[ -z "$rustup_bin" && -x /opt/homebrew/bin/rustup ]]; then
    rustup_bin=/opt/homebrew/bin/rustup
fi
if [[ -z "$rustup_bin" ]]; then
    printf '%s\n' 'Rustup with the pinned 1.93.1 toolchain is required.' >&2
    exit 1
fi
toolchain_bin=$(dirname "$("$rustup_bin" which --toolchain 1.93.1 rustc)")
export PATH="$toolchain_bin:$PATH"
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$root/.build/wx-macos-target}"
cargo build --locked --release --manifest-path "$checkout/packages/native-client-rust/Cargo.toml" -p wx-native
mkdir -p "$root/Dependencies"
install -m 755 "$CARGO_TARGET_DIR/release/wx" "$root/Dependencies/wx-macos-optimized"
