#!/usr/bin/env bash
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

usage() {
  cat <<'EOF'
Usage:
  scripts/build/release-metadata.sh

Environment:
  RELEASE_INPUT_VERSION    Optional workflow input. When set, it must match VERSION.
  RELEASE_VERSION_FILE     VERSION file path. Defaults to the repository VERSION.
  RELEASE_PACKAGE_JSON     package.json path. Defaults to the repository package.json.
EOF
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  usage
  exit 0
fi

require_command node

ROOT="$(repo_root)"
VERSION_FILE="${RELEASE_VERSION_FILE:-${ROOT}/VERSION}"
PACKAGE_JSON="${RELEASE_PACKAGE_JSON:-${ROOT}/package.json}"
INPUT_VERSION="${RELEASE_INPUT_VERSION:-}"

if [[ ! -s "$VERSION_FILE" ]]; then
  printf 'ERROR: release VERSION file not found or empty: %s\n' "$VERSION_FILE" >&2
  exit 1
fi
if [[ ! -s "$PACKAGE_JSON" ]]; then
  printf 'ERROR: release package.json not found or empty: %s\n' "$PACKAGE_JSON" >&2
  exit 1
fi

SOURCE_VERSION="$(<"$VERSION_FILE")"
MANIFEST_VERSION="$(
  node -e 'const fs = require("node:fs"); const value = JSON.parse(fs.readFileSync(process.argv[1], "utf8")).version; if (typeof value !== "string") process.exit(1); process.stdout.write(value);' "$PACKAGE_JSON"
)"

if [[ ! "$SOURCE_VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  printf 'ERROR: invalid VERSION value: %s. Must be X.Y.Z\n' "$SOURCE_VERSION" >&2
  exit 1
fi
if [[ "$MANIFEST_VERSION" != "$SOURCE_VERSION" ]]; then
  printf 'ERROR: package.json version must match VERSION: %s != %s\n' "$MANIFEST_VERSION" "$SOURCE_VERSION" >&2
  exit 1
fi
if [[ -n "$INPUT_VERSION" && "$INPUT_VERSION" != "$SOURCE_VERSION" ]]; then
  printf 'ERROR: requested version %s does not match VERSION (%s)\n' "$INPUT_VERSION" "$SOURCE_VERSION" >&2
  exit 1
fi

printf 'version=%s\n' "$SOURCE_VERSION"
