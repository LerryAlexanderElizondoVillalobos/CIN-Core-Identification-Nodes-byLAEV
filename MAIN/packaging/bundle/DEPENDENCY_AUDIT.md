# CIN Main Lobby — Runtime Dependency and Linux Host Boundary Audit

**Scope:** Self-contained directory distribution prototype  
**Status:** Initial implementation inventory; final dependency closure remains under CI qualification  
**Rule:** Bundle every redistributable CIN application dependency inside `CIN/`. Do not copy kernel, hardware drivers, display server, or host service managers into the application directory.

## 1. Runtime packages shipped inside `CIN/runtime/`

The runtime is resolved from conda-forge using `runtime-environment.yml`. The builder and the shipped runtime are separate environments: build-only tools such as `conda-pack` are not intended to ship with users.

| Package family | Direct packages | Purpose |
|---|---|---|
| Language and launcher | `python=3.12`, `bash` | Execute the application and the bundle launcher |
| GUI | `gtk4`, `pygobject` | GTK 4 interface and Python bindings |
| GObject stack | `glib`, `gobject-introspection` | GObject, Gio, GLib and introspection runtime |
| Rendering/text | `cairo`, `pango`, `harfbuzz`, `gdk-pixbuf`, `graphene`, `epoxy`, `libglvnd` | GTK drawing, text shaping, image loading, geometry, OpenGL abstraction and vendor-neutral GL dispatch |
| Display protocols | `wayland`, `libxkbcommon`, `xorg-libx11`, `xorg-libxext`, `xorg-libxrender`, `xorg-libxrandr`, `xorg-libxi`, `xorg-libxcursor`, `xorg-libxfixes`, `xorg-libxcomposite`, `xorg-libxdamage`, `xorg-libxinerama` | Client-side protocol libraries; the actual compositor/X server and drivers remain host-provided |
| Desktop/session integration | `dbus` | D-Bus client library; the session bus and desktop portal remain host services |
| Native runtime | `libffi`, `libgcc-ng`, `libstdcxx-ng` | Native ABI support used by conda-forge libraries |
| Fonts and icons | `fontconfig`, `freetype`, `font-ttf-dejavu`, `fonts-conda-forge`, `adwaita-icon-theme` | Font discovery, rasterization, baseline fonts and GTK symbolic icons |
| Cryptography/TLS | `openssl`, `ca-certificates`, `certifi` | Deploy signature verification and HTTPS trust roots |

The direct packages are explicit runtime requirements. GTK's documented supporting stack also includes GLib, GdkPixbuf, Pango, GObject Introspection, X Window libraries, fontconfig, Cairo, epoxy, Graphene and Wayland; the conda-forge runtime explicitly requests these components where available. See the [GTK build dependency documentation](https://docs.gtk.org/gtk4/building.html). The complete transitive package set is not inferred from this table. It is captured from the resolved runtime environment in:

- `release/package-inventory.json` — package name, version, build, license metadata and channel.
- `release/runtime-explicit-spec.txt` — exact package URLs/builds resolved for that architecture.
- `release/component-manifest.json` — SHA-256 and size of every packaged file.

The runtime environment must be built independently for each target architecture. Never reuse x86_64 native binaries in an AArch64 bundle or vice versa.

## 2. Build-only tools — not shipped

| Tool | Use |
|---|---|
| `conda-pack` | Create the relocatable runtime archive during build |
| Python build interpreter | Generate package inventory and release metadata |
| `micromamba` or Conda | Resolve/install the runtime during CI/build |
| `tar` | Assemble/extract the single-directory archive |
| `desktop-file-utils` | Validate the desktop entry in CI only |
| `Xvfb` | Headless display for CI smoke tests only |
| `ldd` / ELF inspection tools | Dependency qualification only |

The builder must fail if the dedicated runtime prefix is missing. The package builder environment is not copied into `CIN/runtime/`.

## 3. Host operating-system interfaces that remain external

These are not ordinary CIN application packages and cannot safely be replaced by arbitrary copies inside the bundle:

| Host component | Why it remains host-provided | Runtime behavior |
|---|---|---|
| Linux kernel and CPU architecture | Hardware/OS foundation | Required |
| ELF dynamic loader and glibc ABI | Process startup and core OS ABI | Required; define minimum supported Linux baseline |
| GPU/display drivers and firmware | Hardware-specific kernel/userspace interface | Required where graphics hardware needs them |
| Wayland compositor or X11 server | The user's active desktop/display session | Required to show the GUI |
| Session D-Bus and XDG runtime socket | Desktop/session IPC | Used when available; the bus daemon and session socket remain host-provided |\n| Desktop URI handler / portal | Opens the project repository link and desktop integration requests | Optional host integration; not required for Lobby startup |
| systemd user manager | Enforces current per-application cgroup network policy | Optional for launching; required for current network ON/OFF enforcement |
| Host `systemctl` and `systemd-run` commands | Control the host's own systemd user manager and scope | Optional integration; not copied into the bundle |

The launcher must still start the Lobby if systemd user services are unavailable. Main Lobby output is redirected to `logs/main-lobby.log` so the application's runtime log remains inside the extracted directory. In that case, the network-control UI must clearly report that the current host cannot enforce CIN-only network isolation. Do not silently claim the OFF policy is active.

## 4. Host display and graphics boundary

GTK 4 may use Wayland or X11 depending on the active session. CIN bundles the GTK runtime and the distributable GUI dependencies resolved by conda-forge, but it does not bundle the user's compositor, X server, kernel graphics modules, GPU firmware or device-specific driver stack.

The qualification workflow must record which mapped shared libraries are loaded from `CIN/runtime` and which are supplied by the host. Any host library outside the documented OS/display/driver boundary is an unresolved dependency, not an accepted exception.

**Compatibility status:** CI currently targets Ubuntu 24.04 runners on x86_64 and AArch64. This is test infrastructure, not yet a declared minimum Linux distribution or glibc baseline. The minimum host ABI must be derived from the solved runtime's ELF requirements and then tested on the oldest supported Linux image before a compatibility promise is published.

## 5. Network and certificate behavior

- Lobby startup and local navigation must work offline.
- Official-channel checks and deployment downloads require network connectivity.
- The runtime contains OpenSSL and CA certificate material.
- The launcher places the bundled runtime's `share/`, icon theme, XDG data/config and GSettings schema directories ahead of host fallback locations. The builder includes a bundle-owned, relocatable fontconfig file that points to the fonts inside `CIN/runtime/share/fonts` and caches under `CIN/cache/fontconfig`; the UI therefore does not silently depend on fonts installed by the host.
- The current CIN network switch depends on systemd's user-scope `IPAddressDeny` property and cgroup support. This is a host integration, not a bundled daemon.
- The package must not fetch or install missing runtime dependencies during extraction or first launch.

## 6. Required dependency qualification evidence

For each architecture and supported Linux baseline:

1. Build the runtime from `runtime-environment.yml`.
2. Capture the exact resolved package specification and metadata.
3. Extract the bundle to a path containing spaces and non-ASCII characters.
4. Launch with a controlled `PATH`, isolated `HOME`/XDG paths, no Python user site and no repository checkout.
5. Inspect `/proc/self/maps` while GTK, GLib, Gio, Python SSL and OpenSSL are loaded.
6. Inspect ELF dependencies and fail on unresolved shared libraries.
7. Classify every host-loaded library as core ABI, display/driver, session integration or unresolved.
8. Trace CIN-owned writes and prove they remain below the bundle root.
9. Run the Lobby offline and test the explicit network-unavailable behavior.
10. Test on a clean target Linux installation, not only a GitHub Actions runner.

## 7. Current limitations

The current prototype has already demonstrated that GTK 4, GLib, introspection and OpenSSL can load from the bundle on the CI runners. That does not yet prove the entire dependency closure is bundled or that all supported Linux distributions are compatible.

The bundle remains a development prototype until the host-library audit, clean-host test, filesystem tracing, license review and desktop double-click tests pass.
