pkgname=luciole-radova
pkgver="${LUCIOLE_PKGVER:-1.0.0}"
pkgrel=1
pkgdesc='Luciole file manager with Radova desktop branding'
arch=('x86_64' 'aarch64')
url="https://github.com/${LUCIOLE_REPO:-noctalia-dev/luciole}"
license=('MIT')
depends=(
  acl
  cairo
  curl
  fontconfig
  freetype2
  gdk-pixbuf2
  glib2
  harfbuzz
  libarchive
  libglvnd
  libpng
  librsvg
  libxml2
  libxkbcommon
  mesa
  pango
  wayland
  xz
)
makedepends=(
  gcc
  'meson>=1.1'
  ninja
  nlohmann-json
  pkgconf
  python
  stb
  tomlplusplus
  'wayland-protocols>=1.49'
)
options=('!debug')
source=(
  "luciole-source.tar.gz::https://github.com/${LUCIOLE_REPO:-noctalia-dev/luciole}/archive/refs/tags/${LUCIOLE_TAG:-v$pkgver}.tar.gz"
)
sha256sums=('SKIP')

prepare() {
  local upstream_dir
  upstream_dir="$(find "$srcdir" -mindepth 1 -maxdepth 1 -type d -print -quit)"
  if [[ -z "$upstream_dir" ]]; then
    printf 'ERROR: Could not find extracted Luciole source directory.\n' >&2
    return 1
  fi
  if [[ "$upstream_dir" != "$srcdir/luciole" ]]; then
    mv -- "$upstream_dir" "$srcdir/luciole"
  fi

  python3 - "$srcdir/luciole" \
    "${LUCIOLE_APP_NAME:-File Manager}" \
    "${LUCIOLE_CHOOSER_NAME:-File Chooser}" \
    "${LUCIOLE_ICON_NAME:-system-file-manager}" <<'PY'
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
}

build() {
  meson setup "$srcdir/luciole/build" "$srcdir/luciole" \
    --prefix=/usr \
    --buildtype=release \
    "-Dbuild_revision=${LUCIOLE_TAG:-v$pkgver}"
  ninja -C "$srcdir/luciole/build"
}

package() {
  DESTDIR="$pkgdir" ninja -C "$srcdir/luciole/build" install
}
