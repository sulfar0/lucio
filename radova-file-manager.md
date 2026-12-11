# radova file manager

## requirement

1. Keep `build-luciole.sh` and `PKGBUILD` together.
2. Run the script as a regular user, not with `sudo`:

   ```sh
   chmod +x build-luciole.sh
   ./build-luciole.sh
   ```

The script builds and installs the latest Luciole release with `makepkg`.
It saves the package beside the script with a short name such as
`luciole-radova-1.1.0-x86_64.pkg.tar.zst`. The package metadata retains
the release number and package release. During installation, it replaces
existing Luciole-owned D-Bus service files, including the portal chooser
service, without allowing overwrites of unrelated system files.