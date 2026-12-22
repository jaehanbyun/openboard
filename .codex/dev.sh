#!/bin/bash
# Keep the installer and its CLI link inside this checkout, even in linked worktrees.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-run}" in
  run|build|snap) ;;
  *) echo "Usage: $0 [run|build|snap]" >&2; exit 2 ;;
esac
export CARGO_HOME="${CARGO_HOME:-$HOME/.cargo}" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}"
dev="$PWD/dist/dev"
mkdir -p "$dev"
HOME="$dev" SIGN_IDENTITY=- mac/build.sh
[[ ${1:-run} == build ]] && exit 0

fixture=$(mktemp -d /tmp/openboard-dev.XXXXXXXX)
echo "Sample store: $fixture/store.sqlite"
export APP_STORE="$fixture/store.sqlite" APP_SEED=1
if [[ ${1:-run} == snap ]]; then
  export APP_SNAPSHOT="$fixture/shots" APP_CONNECTOR_SAMPLES="$PWD/samples/connector"
fi
exec "$dev/Applications/OpenBoard.app/Contents/MacOS/OpenBoard"
