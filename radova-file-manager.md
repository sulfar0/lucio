# Radova File Manager

The `PKGBUILD` defines the release source, Radova desktop branding, build,
and package contents. Update `pkgver` when packaging a new Luciole release.

Build and install from this directory as a regular user:

```sh
makepkg -Csi
```

`makepkg` builds the package and asks pacman to install it, including its
dependencies. The package conflicts with upstream `luciole` and the previous
`luciole-radova` package so their files are replaced through pacman's normal
package handling rather than forced file overwrites.