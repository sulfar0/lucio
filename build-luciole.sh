#!/usr/bin/env bash
set -Eeuo pipefail

REPO="${LUCIOLE_REPO:-noctalia-dev/luciole}"
APP_NAME="${LUCIOLE_APP_NAME:-File Manager}"
CHOOSER_NAME="${LUCIOLE_CHOOSER_NAME:-File Chooser}"
ICON_NAME="${LUCIOLE_ICON_NAME:-system-file-manager}"

for command_name in curl tar python3 meson ninja; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'ERROR: Required command not found: %s\n' "$command_name" >&2
    exit 1
  fi
done

if (( EUID != 0 )) && ! command -v sudo >/dev/null 2>&1; then
  printf 'ERROR: sudo is required to install Luciole.\n' >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/luciole-build.XXXXXX")"
SOURCE_DIR="$WORK_DIR/source"

cleanup() {
  if [[ "${LUCIOLE_KEEP_BUILD:-0}" == 1 ]]; then
    printf 'Build files kept at: %s\n' "$WORK_DIR"
  else
    rm -rf -- "$WORK_DIR"
  fi
}
trap cleanup EXIT

run_privileged() {
  if (( EUID == 0 )); then
    "$@"
  elif [[ -n "${SUDO_ASKPASS:-}" && -x "$SUDO_ASKPASS" ]]; then
    sudo -A "$@"
  elif [[ -t 0 || -t 2 ]]; then
    sudo "$@"
  else
    printf 'ERROR: Run this script from an interactive terminal or configure SUDO_ASKPASS.\n' >&2
    return 1
  fi
}

printf '==> Checking the latest Luciole release from %s...\n' "$REPO"
curl --fail --silent --show-error --location --retry 3 \
  "https://api.github.com/repos/${REPO}/releases/latest" \
  --output "$WORK_DIR/release.json"

LATEST_TAG="$(python3 - "$WORK_DIR/release.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as release_file:
    release = json.load(release_file)
tag = release.get("tag_name")
if not isinstance(tag, str) or not tag:
    raise SystemExit("ERROR: GitHub release response has no tag_name.")
print(tag)
PY
)"
printf '==> Latest release: %s\n' "$LATEST_TAG"

ARCHIVE="$WORK_DIR/luciole.tar.gz"
mkdir -p "$SOURCE_DIR"
printf '==> Downloading source archive...\n'
curl --fail --silent --show-error --location --retry 3 \
  "https://github.com/${REPO}/archive/refs/tags/${LATEST_TAG}.tar.gz" \
  --output "$ARCHIVE"
tar -xzf "$ARCHIVE" --strip-components=1 -C "$SOURCE_DIR"

printf '==> Applying Radova desktop name and icon...\n'
python3 - "$SOURCE_DIR" "$APP_NAME" "$CHOOSER_NAME" "$ICON_NAME" <<'PY'
from pathlib import Path
import sys

source_dir = Path(sys.argv[1])
entries = (
    ("assets/desktop/dev.noctalia.luciole.desktop", sys.argv[2]),
    ("assets/desktop/dev.noctalia.luciole-chooser.desktop", sys.argv[3]),
)
icon_name = sys.argv[4]

def set_key(lines, key, value, path):
    indices = [
        index for index, line in enumerate(lines)
        if line.partition("=")[0] == key
    ]
    if len(indices) != 1:
        raise SystemExit(
            f"ERROR: Expected one {key}= entry in {path}, found {len(indices)}."
        )
    lines[indices[0]] = f"{key}={value}"

for relative_path, display_name in entries:
    path = source_dir / relative_path
    if not path.is_file():
        raise SystemExit(f"ERROR: Desktop entry not found: {path}")
    lines = path.read_text(encoding="utf-8").splitlines()
    set_key(lines, "Name", display_name, path)
    set_key(lines, "Icon", icon_name, path)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
PY

printf '==> Configuring and building with Meson/Ninja...\n'
meson setup "$SOURCE_DIR/build" "$SOURCE_DIR" --prefix=/usr --buildtype=release
ninja -C "$SOURCE_DIR/build"

printf '==> Installing Luciole...\n'
run_privileged ninja -C "$SOURCE_DIR/build" install
if command -v update-desktop-database >/dev/null 2>&1; then
  run_privileged update-desktop-database /usr/share/applications
else
  printf 'NOTICE: update-desktop-database not found; skipped desktop cache refresh.\n'
fi

printf '==> Luciole %s installed as %s.\n' "$LATEST_TAG" "$APP_NAME"
