#!/bin/zsh
# Use a dedicated checkout at the upstream release and an isolated build cache.
set -euo pipefail
WD="${1:?Pass the absolute working directory containing the clean source checkout}"
[[ "$WD" = /* && "$WD" != *" "* ]] || { echo "Use an absolute directory without spaces"; exit 1; }
cd "$WD/source"
test -z "$(git status --porcelain)"
test "$(git rev-parse HEAD)" = 6293902b54164057d024ef7569bd9843b9d41b78
export CARGO_HOME="$WD/cargo-home" CARGO_TARGET_DIR="$WD/target" MACOSX_DEPLOYMENT_TARGET=12.0
export CARGO_PROFILE_RELEASE_LTO=thin CARGO_PROFILE_RELEASE_DEBUG=0 CARGO_PROFILE_RELEASE_CODEGEN_UNITS=8
export CARGO_TARGET_X86_64_APPLE_DARWIN_RUSTFLAGS="--remap-path-prefix=$WD/source=/bae --remap-path-prefix=$WD/cargo-home=/cargo --remap-path-prefix=$WD/target=/target --remap-path-prefix=$HOME=/build"
export CARGO_NET_RETRY=5 CARGO_HTTP_TIMEOUT=60
cargo +stable build --locked --release --target x86_64-apple-darwin -p bae -p bae-aex-runner --bins -j 9 > "$WD/build.log" 2>&1 || { tail -45 "$WD/build.log"; exit 1; }
tail -8 "$WD/build.log"
file "$CARGO_TARGET_DIR"/x86_64-apple-darwin/release/bae{,-aex-runner}
