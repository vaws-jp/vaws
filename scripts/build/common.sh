#!/usr/bin/env bash
set -euo pipefail

PACKAGE_NAME="vaws"
PACKAGE_DESCRIPTION="Diagram-as-Code CLI for rendering AWS architecture XML diagrams to SVG"
PACKAGE_URL="https://github.com/vaws-jp/vaws"

repo_root() {
  local source_dir
  source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  cd "${source_dir}/../.." && pwd
}

version_from_repository() {
  if [[ -s VERSION ]]; then
    sed -n '1{s/^v//;p;q;}' VERSION
    return
  fi
  printf 'ERROR: VERSION file not found or empty\n' >&2
  return 1
}

native_version() {
  if [[ -n "${NATIVE_VERSION:-}" ]]; then
    printf '%s\n' "${NATIVE_VERSION#v}"
    return
  fi
  if [[ -n "${VERSION:-}" ]]; then
    printf '%s\n' "${VERSION#v}"
    return
  fi
  version_from_repository
}

package_version() {
  if [[ -n "${PACKAGE_VERSION:-}" ]]; then
    printf '%s\n' "${PACKAGE_VERSION#v}"
    return
  fi
  if [[ -n "${VERSION:-}" ]]; then
    printf '%s\n' "${VERSION#v}"
    return
  fi
  if [[ -n "${NATIVE_VERSION:-}" ]]; then
    printf '%s\n' "${NATIVE_VERSION#v}"
    return
  fi
  version_from_repository
}

package_release() {
  printf '%s\n' "${PACKAGE_RELEASE:-1}"
}

validate_native_version() {
  local value
  value="$1"
  if [[ ! "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$ ]]; then
    printf 'ERROR: invalid native version: %s\n' "$value" >&2
    return 1
  fi
}

require_command() {
  local command_name
  command_name="$1"
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'ERROR: required command not found: %s\n' "$command_name" >&2
    exit 1
  fi
}

build_native_binary() {
  local version output target_os target_arch v_os
  version="$1"
  output="$2"
  target_os="$3"
  target_arch="$4"
  require_command v
  mkdir -p "$(dirname "$output")"
  case "$target_os" in
    darwin) v_os="macos" ;;
    linux) v_os="linux" ;;
    windows) v_os="windows" ;;
    *)
      printf 'ERROR: unsupported target OS: %s\n' "$target_os" >&2
      return 1
      ;;
  esac
  v -prod -os "$v_os" -o "$output" cmd
}
