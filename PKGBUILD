# Maintainer: Sultan Fajar Ramadhan <sultan@radova.org>

pkgname=file-manager
pkgver=1.2.0
pkgrel=1
pkgdesc='Luciole file manager with Radova desktop branding'
arch=('x86_64')
url="https://github.com/noctalia-dev/luciole"
license=('MIT')
provides=('luciole')
conflicts=('luciole' 'luciole-radova')
replaces=('luciole-radova')
depends=(
	'acl'
	'adwaita-icon-theme'
	'cairo'
	'curl'
	'dconf'
	'fontconfig'
	'freetype2'
	'gdk-pixbuf2'
	'glib2'
	'glibc'
	'gsettings-desktop-schemas'
	'gvfs'
	'harfbuzz'
	'hicolor-icon-theme'
	'libarchive'
	'libgcc'
	'libglvnd'
	'libpng'
	'librsvg'
	'libstdc++'
	'libxkbcommon'
	'libxml2'
	'pango'
	'shared-mime-info'
	'tomlplusplus'
	'wayland'
	'xz'
)
makedepends=(
  'gcc'
  'meson>=1.1'
  'ninja'
  'nlohmann-json'
  'pkgconf'
  'stb'
  'tomlplusplus'
  'wayland-protocols>=1.49'
)
checkdepends=(
	'ffmpeg'
	'poppler'
	'7zip'
)
optdepends=(
	"ffmpeg: video and audio thumbnails and metadata"
	"ffmpegthumbnailer: filmstrip edges on video thumbnails"
	"poppler: PDF thumbnails and metadata"
	"7zip: encrypted 7z archives"
	"gvfs-smb: SMB network locations"
	"gvfs-dnssd: WebDAV and DNS-SD network discovery"
	"gvfs-mtp: MTP support for phones and media devices"
	"gvfs-afc: AFC support for iPhones and iPads"
	"glib-networking: secure WebDAV (TLS)"
	"xdg-terminal-exec: automatic terminal selection"
	"xdg-desktop-portal: use Luciole as the Open and Save file picker"
)
options=('!debug')
source=(
  "luciole-source.tar.gz::https://github.com/noctalia-dev/luciole/archive/refs/tags/v${pkgver}.tar.gz"
)
sha256sums=('SKIP')

_app_name='File Manager'
_chooser_name='File Chooser'
_icon_name='system-file-manager'

_run_step() {
  local description=$1 status
  shift

  printf '==> %s...\n' "$description" >&2
  if "$@"; then
    printf '==> %s: berhasil.\n' "$description" >&2
  else
    status=$?
    printf 'ERROR: %s gagal (exit code %d).\n' "$description" "$status" >&2
    return "$status"
  fi
}

_set_desktop_key() {
  local file=$1 key=$2 value=$3 count
  count="$(_run_step "Memeriksa entri $key di $file" \
    awk -F= -v key="$key" '$1 == key { count++ } END { print count+0 }' "$file")" || return $?
  if [[ "$count" != 1 ]]; then
    printf 'ERROR: Diharapkan tepat satu entri %s= di %s, ditemukan %s.\n' \
      "$key" "$file" "$count" >&2
    return 1
  fi

  value=${value//\\/\\\\}
  value=${value//&/\\&}
  value=${value//|/\\|}
  _run_step "Mengubah entri $key di $file" \
    sed -i "s|^${key}=.*|${key}=${value}|" "$file"
}

_brand_desktop_entry() {
  local file=$1 display_name=$2
  if [[ ! -f "$file" ]]; then
    printf 'ERROR: Entri desktop tidak ditemukan: %s\n' "$file" >&2
    return 1
  fi
  printf '==> Desktop entry ditemukan: %s\n' "$file" >&2
  _set_desktop_key "$file" Name "$display_name" || return $?
  _set_desktop_key "$file" Icon "$_icon_name" || return $?
  printf '==> Branding berhasil diterapkan: %s\n' "$file" >&2
}

prepare() {
  local upstream_dir
  printf '==> Memulai persiapan sumber Luciole.\n' >&2
  upstream_dir="$(_run_step 'Mencari direktori sumber Luciole' \
    find "$srcdir" -mindepth 1 -maxdepth 1 -type d -print -quit)" || return $?
  if [[ -z "$upstream_dir" ]]; then
    printf 'ERROR: Direktori sumber Luciole hasil ekstraksi tidak ditemukan.\n' >&2
    return 1
  fi
  printf '==> Direktori sumber ditemukan: %s\n' "$upstream_dir" >&2
  if [[ "$upstream_dir" != "$srcdir/luciole" ]]; then
    _run_step 'Menyiapkan nama direktori sumber' \
      mv -- "$upstream_dir" "$srcdir/luciole" || return $?
  else
    printf '==> Nama direktori sumber sudah sesuai.\n' >&2
  fi

  _brand_desktop_entry \
    "$srcdir/luciole/assets/desktop/dev.noctalia.luciole.desktop" \
    "$_app_name" || return $?
  _brand_desktop_entry \
    "$srcdir/luciole/assets/desktop/dev.noctalia.luciole-chooser.desktop" \
    "$_chooser_name" || return $?
  printf '==> Persiapan sumber Luciole berhasil.\n' >&2
}

build() {
  printf '==> Memulai proses build Luciole.\n' >&2
  _run_step 'Mengonfigurasi build Meson' \
    meson setup "$srcdir/luciole/build" "$srcdir/luciole" \
    --prefix=/usr \
    --buildtype=release \
    "-Dbuild_revision=v$pkgver" || return $?
  _run_step 'Mengompilasi Luciole' ninja -C "$srcdir/luciole/build" || return $?
  printf '==> Build Luciole berhasil.\n' >&2
}

package() {
  printf '==> Memulai pemasangan file ke direktori paket.\n' >&2
  _run_step 'Memasang file ke direktori paket' \
    env "DESTDIR=$pkgdir" ninja -C "$srcdir/luciole/build" install || return $?
  printf '==> Pengemasan Luciole berhasil.\n' >&2
}
