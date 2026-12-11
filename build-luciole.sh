#!/usr/bin/env bash
set -Eeuo pipefail

REPO="${LUCIOLE_REPO:-noctalia-dev/luciole}"
APP_NAME="${LUCIOLE_APP_NAME:-File Manager}"
CHOOSER_NAME="${LUCIOLE_CHOOSER_NAME:-File Chooser}"
ICON_NAME="${LUCIOLE_ICON_NAME:-system-file-manager}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

for command_name in curl python3 makepkg pacman; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'ERROR: Required command not found: %s\n' "$command_name" >&2
    exit 1
  fi
done

if (( EUID != 0 )) && ! command -v sudo >/dev/null 2>&1; then
  printf 'ERROR: sudo is required to install Luciole.\n' >&2
  exit 1
fi

if (( EUID == 0 )); then
  printf 'ERROR: makepkg must not be run as root. Run this script as a regular user.\n' >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/luciole-build.XXXXXX")"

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

if [[ "$LATEST_TAG" == [vV]* ]]; then
  PKGVER="${LATEST_TAG:1}"
else
  PKGVER="$LATEST_TAG"
fi
if [[ ! "$LATEST_TAG" =~ ^[vV]?[0-9A-Za-z._+-]+$ || ! "$PKGVER" =~ ^[0-9][A-Za-z0-9._+]*$ ]]; then
  printf 'ERROR: Latest Luciole tag is not a valid Arch package version: %s\n' "$LATEST_TAG" >&2
  exit 1
fi

cp -- "$SCRIPT_DIR/PKGBUILD" "$WORK_DIR/"
export LUCIOLE_REPO="$REPO"
export LUCIOLE_TAG="$LATEST_TAG"
export LUCIOLE_PKGVER="$PKGVER"
export LUCIOLE_APP_NAME="$APP_NAME"
export LUCIOLE_CHOOSER_NAME="$CHOOSER_NAME"
export LUCIOLE_ICON_NAME="$ICON_NAME"

printf '==> Building Luciole package with makepkg...\n'
(
  cd "$WORK_DIR"
  makepkg --syncdeps --noconfirm --force --cleanbuild
)

PACKAGE_ARCH="$(uname -m)"
package_files=("$WORK_DIR"/luciole-radova-"$PKGVER"-*.pkg.tar.zst)
if ((${#package_files[@]} != 1)) || [[ ! -f "${package_files[0]}" ]]; then
  printf 'ERROR: Expected one Luciole .pkg.tar.zst package from makepkg.\n' >&2
  exit 1
fi

PACKAGE_FILE="$SCRIPT_DIR/luciole-radova-${PKGVER}-${PACKAGE_ARCH}.pkg.tar.zst"
cp -f -- "${package_files[0]}" "$PACKAGE_FILE"
printf '==> Installing package: %s\n' "$PACKAGE_FILE"
run_privileged pacman -U --noconfirm \
  --overwrite '/usr/bin/luciole' \
  --overwrite '/usr/share/applications/dev.noctalia.luciole*.desktop' \
  --overwrite '/usr/share/bash-completion/completions/luciole' \
  --overwrite '/usr/share/dbus-1/services/dev.noctalia.luciole*.service' \
  --overwrite '/usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.luciole.service' \
  --overwrite '/usr/share/fish/vendor_completions.d/luciole.fish' \
  --overwrite '/usr/share/icons/hicolor/scalable/apps/dev.noctalia.luciole.svg' \
  --overwrite '/usr/share/licenses/luciole/*' \
  --overwrite '/usr/share/luciole/assets/fonts/*' \
  --overwrite '/usr/share/luciole/assets/translations/*' \
  --overwrite '/usr/share/xdg-desktop-portal/portals/luciole.portal' \
  --overwrite '/usr/share/zsh/site-functions/_luciole' \
  "$PACKAGE_FILE"
if command -v update-desktop-database >/dev/null 2>&1; then
  run_privileged update-desktop-database /usr/share/applications
else
  printf 'NOTICE: update-desktop-database not found; skipped desktop cache refresh.\n'
fi

printf '==> Built %s and installed Luciole %s as %s.\n' "$PACKAGE_FILE" "$LATEST_TAG" "$APP_NAME"
