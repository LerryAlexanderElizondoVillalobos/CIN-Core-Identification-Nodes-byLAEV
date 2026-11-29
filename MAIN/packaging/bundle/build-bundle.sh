#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
OUTPUT_DIR="${1:-$ROOT/dist}"
RUNTIME_PREFIX="${CIN_RUNTIME_PREFIX:-}"
if [[ -z "$RUNTIME_PREFIX" || ! -x "$RUNTIME_PREFIX/bin/python" ]]; then
  echo "Set CIN_RUNTIME_PREFIX to the prepared CIN Main Lobby runtime environment before building." >&2
  exit 2
fi
command -v conda-pack >/dev/null || { echo "conda-pack is required in the build environment." >&2; exit 2; }
command -v tar >/dev/null || { echo "tar is required." >&2; exit 2; }
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"
STAGE="$OUTPUT_DIR/CIN"
TMP="$(mktemp -d)"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT
mkdir -p "$STAGE"/{application,runtime,libraries,dependencies,engines,packages,certificates,resources,configuration,data,storage,cache,logs,licenses,release}
cp "$ROOT/MAIN/packaging/bundle/DEPENDENCY_AUDIT.md" "$STAGE/release/dependency-audit.md"
cat > "$STAGE/libraries/README.md" <<'README'
# CIN native libraries

The primary Python/GTK/GLib/OpenSSL shared libraries are resolved from
runtime/lib. Additional CIN-specific shared libraries, when required by the
dependency audit, are placed here and loaded through an explicit bundle-local
library path. Do not copy host libraries speculatively.
README
cat > "$STAGE/dependencies/README.md" <<'README'
# Bundled dependencies

The Python, GTK 4, PyGObject, GLib and OpenSSL runtime is currently shipped
under ../runtime as one relocatable Conda environment. Additional native
libraries required by CIN must be added here only when the dependency audit
shows they are not already correctly resolved from that runtime.
README
cat > "$STAGE/engines/README.md" <<'README'
# CIN engines

Specialized CIN engines are installed and managed here by the future Package
Engine. This prototype does not claim those engines are implemented.
README
cat > "$STAGE/packages/README.md" <<'README'
# CIN packages

This directory is reserved for verified CIN application packages. Runtime
environment packages are recorded in release/package-inventory.json.
README
cat > "$STAGE/certificates/README.md" <<'README'
# CIN certificates and public trust material

Public verification certificates and trust records belong here. Private
signing keys are not bundled in CIN. The deployment publisher public key is
expected at deploy.pub when provisioned for a release.
README
cat > "$STAGE/resources/cin-main-lobby.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <rect x="6" y="6" width="116" height="116" rx="24" fill="#172b4d"/>
  <path d="M64 20 103 42v44L64 108 25 86V42z" fill="none" stroke="#66d9c2" stroke-width="7"/>
  <path d="M45 48h38M45 64h38M45 80h25" stroke="#fff" stroke-width="7" stroke-linecap="round"/>
</svg>
SVG
cp "$ROOT/MAIN/app/launcher/cin_main.py" "$STAGE/application/cin_main.py"
cp -a "$ROOT/MAIN/app/settings" "$STAGE/application/settings"
cat > "$STAGE/README.md" <<'README'
# CIN Main Lobby — Self-Contained Directory

1. Extract this archive into the final directory where you want CIN to remain.
2. Open the extracted `CIN/` folder.
3. Double-click `CIN_MAIN_LOBBY`.

No CIN installer or system package installation is required. The bundled
Python/GTK runtime and application dependencies are stored inside this folder.
The Lobby is designed to start offline; Internet is needed only for functions
that explicitly use the official deployment channel.

If your Linux file manager blocks downloaded executables, mark
`CIN_MAIN_LOBBY` as executable using the file's Properties dialog, then launch
it again. Do not move this prototype after its first launch: its Conda runtime
performs a one-time prefix adjustment at the chosen extraction location.

This is a development prototype, not a production-qualified release. The
supported Linux baseline, full native dependency closure, license notices and
desktop double-click behavior remain under qualification.
README
conda-pack -p "$RUNTIME_PREFIX" -o "$TMP/runtime.tar.gz" --format tar.gz
tar -xzf "$TMP/runtime.tar.gz" -C "$STAGE/runtime"
# Preserve license/notice files shipped inside the installed runtime packages.
mkdir -p "$STAGE/licenses/runtime"
while IFS= read -r -d '' license_file; do
  relative="${license_file#"$RUNTIME_PREFIX"/}"
  destination="$STAGE/licenses/runtime/$relative"
  mkdir -p "$(dirname -- "$destination")"
  cp -p "$license_file" "$destination"
done < <(find "$RUNTIME_PREFIX" -type f \
  \( -iname 'license*' -o -iname 'copying*' -o -iname 'notice*' \) \
  -not -path '*/conda-meta/*' -print0)
test -x "$STAGE/runtime/bin/python"
test -x "$STAGE/runtime/bin/bash"
cat > "$STAGE/configuration/fonts.conf" <<'FONTCONFIG'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <dir prefix="relative">../runtime/share/fonts</dir>
  <cachedir prefix="relative">../cache/fontconfig</cachedir>
  <alias>
    <family>sans-serif</family>
    <prefer><family>DejaVu Sans</family></prefer>
  </alias>
  <alias>
    <family>serif</family>
    <prefer><family>DejaVu Serif</family></prefer>
  </alias>
  <alias>
    <family>monospace</family>
    <prefer><family>DejaVu Sans Mono</family></prefer>
  </alias>
</fontconfig>
FONTCONFIG
test -f "$STAGE/runtime/bin/conda-unpack"
cat > "$STAGE/CIN_MAIN_LOBBY" <<'LAUNCHER'
#!/bin/sh
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
exec "$ROOT/runtime/bin/bash" "$ROOT/CIN_MAIN_LOBBY.sh" "$@"
LAUNCHER
chmod 0755 "$STAGE/CIN_MAIN_LOBBY"

cat > "$STAGE/CIN_MAIN_LOBBY.sh" <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
RUNTIME="$ROOT/runtime"
if [[ ! -x "$RUNTIME/bin/python" || ! -f "$ROOT/application/cin_main.py" ]]; then
  echo "CIN Main Lobby bundle is incomplete. Re-extract the original archive." >&2
  exit 1
fi
mkdir -p "$ROOT"/{configuration,data,storage,cache,logs,release}
LOG_FILE="$ROOT/logs/main-lobby.log"
touch "$LOG_FILE"
export CIN_BUNDLE_ROOT="$ROOT"
# Keep HOME and all XDG-managed application state inside this extracted directory.
export HOME="$ROOT/data/home"
export CIN_APP_DIR="$ROOT/application"
export CIN_CONFIG_DIR="$ROOT/configuration"
export CIN_DATA_DIR="$ROOT/data"
export CIN_TEMP_DIR="$ROOT/cache/tmp"
export XDG_CONFIG_HOME="$ROOT/configuration/xdg"
export XDG_DATA_HOME="$ROOT/data/xdg"
export XDG_CACHE_HOME="$ROOT/cache/xdg"
export XDG_STATE_HOME="$ROOT/data/state"
export XDG_DATA_DIRS="$RUNTIME/share:$ROOT/resources/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
export XDG_CONFIG_DIRS="$RUNTIME/etc/xdg:${XDG_CONFIG_DIRS:-/etc/xdg}"
export FONTCONFIG_PATH="$ROOT/configuration"
# Fontconfig is generated at build time with relative bundle paths; no host font directories are searched.
export FONTCONFIG_FILE="$ROOT/configuration/fonts.conf"
if [[ -d "$RUNTIME/share/glib-2.0/schemas" ]]; then
  export GSETTINGS_SCHEMA_DIR="$RUNTIME/share/glib-2.0/schemas"
fi
export TMPDIR="$CIN_TEMP_DIR"
export PYTHONNOUSERSITE=1
mkdir -p "$HOME" "$CIN_TEMP_DIR" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
# Fontconfig relative paths and application resources are anchored to the bundle root.
cd "$ROOT"
if [[ ! -f "$ROOT/release/.runtime-relocated" ]]; then
  "$RUNTIME/bin/python" "$RUNTIME/bin/conda-unpack" >> "$LOG_FILE" 2>&1
  : > "$ROOT/release/.runtime-relocated"
fi
# shellcheck disable=SC1091
set +u
source "$RUNTIME/bin/activate"
set -u
export PATH="$RUNTIME/bin:$PATH"
if command -v systemd-run >/dev/null 2>&1 && command -v systemctl >/dev/null 2>&1 \
   && systemctl --user show-environment >/dev/null 2>&1 \
   && systemd-run --user --scope --unit=cin-main-lobby-preflight -- true >/dev/null 2>&1; then
  exec systemd-run --user --scope --unit=cin-main-lobby -- \
    "$RUNTIME/bin/python" "$ROOT/application/cin_main.py" "$@" >> "$LOG_FILE" 2>&1
fi
echo "CIN: host systemd scope unavailable; starting Lobby without per-application network enforcement." >> "$LOG_FILE"
exec "$RUNTIME/bin/python" "$ROOT/application/cin_main.py" "$@" >> "$LOG_FILE" 2>&1
LAUNCHER
chmod 0755 "$STAGE/CIN_MAIN_LOBBY.sh"
cat > "$STAGE/CIN_MAIN_LOBBY.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=CIN Main Lobby
Comment=Core Identification Nodes byLAEV
Exec=/bin/sh -c "exec \"\$(dirname -- \"\$1\")/CIN_MAIN_LOBBY\"" cin-main %k
Icon=applications-system
Terminal=false
Categories=Utility;
StartupNotify=true
DESKTOP
chmod 0755 "$STAGE/CIN_MAIN_LOBBY.desktop"
cat > "$STAGE/licenses/THIRD_PARTY_NOTICES.md" <<'NOTICES'
# Third-party notices

The builder copies license and notice files found in the installed runtime and
records package license metadata in release/package-inventory.json. This
automated collection is not a legal review: before public release, reconcile
the inventory with every redistributed component and verify required notices.
Do not publish this prototype as a production release.
NOTICES
ARCH="$(uname -m)"
# Record the exact resolved package URLs used to construct this runtime.
if command -v micromamba >/dev/null 2>&1; then
  micromamba list --explicit --prefix "$RUNTIME_PREFIX" > "$STAGE/release/runtime-explicit-spec.txt"
elif command -v conda >/dev/null 2>&1; then
  conda list --explicit --prefix "$RUNTIME_PREFIX" > "$STAGE/release/runtime-explicit-spec.txt"
else
  echo "Cannot record exact runtime package solution: micromamba/conda unavailable." >&2
  exit 2
fi
python3 - "$STAGE/release/build-info.json" "$STAGE/release/package-inventory.json" "$RUNTIME_PREFIX" "$ARCH" <<'PY'
import json, platform, sys
from pathlib import Path

build_info = Path(sys.argv[1])
inventory = Path(sys.argv[2])
prefix = Path(sys.argv[3])
arch = sys.argv[4]
packages = []
for metadata in sorted((prefix / "conda-meta").glob("*.json")):
    try:
        item = json.loads(metadata.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        continue
    packages.append({
        "name": item.get("name"),
        "version": item.get("version"),
        "build": item.get("build"),
        "license": item.get("license"),
        "license_family": item.get("license_family"),
        "channel": item.get("channel"),
    })
inventory.write_text(json.dumps(packages, indent=2) + "\n", encoding="utf-8")
build_info.write_text(json.dumps({
    "application": "cin-main-lobby",
    "bundle_schema": 1,
    "bundle_format": "single-directory-archive-prototype",
    "architecture": arch,
    "build_platform": platform.platform(),
    "runtime": "conda-forge Python 3.12 / GTK4 / PyGObject / OpenSSL",
    "runtime_environment_definition": "MAIN/packaging/bundle/runtime-environment.yml",
    "package_inventory": "package-inventory.json",
    "exact_runtime_solution": "runtime-explicit-spec.txt",
    "dependency_audit": "dependency-audit.md",
    "qualification": "prototype-not-for-production"
}, indent=2) + "\n", encoding="utf-8")
PY
python3 - "$STAGE" <<'PY'
import hashlib, json, sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
manifest_path = root / "release" / "component-manifest.json"
components = []
for path in sorted(p for p in root.rglob("*") if p.is_file() and p != manifest_path):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    components.append({
        "path": path.relative_to(root).as_posix(),
        "size": path.stat().st_size,
        "sha256": digest,
    })
manifest_path.write_text(json.dumps({
    "schema": 1,
    "root": "CIN",
    "integrity": "sha256",
    "signed": False,
    "components": components,
}, indent=2) + "\n", encoding="utf-8")
PY
ARCHIVE="$OUTPUT_DIR/CIN_Main_Lobby_linux_$ARCH.tar.gz"
tar -czf "$ARCHIVE" -C "$OUTPUT_DIR" CIN
tar -tzf "$ARCHIVE" | awk 'index($0, "CIN/") != 1 { exit 1 }'
test -s "$ARCHIVE"
printf 'CIN bundle prototype: %s\n' "$ARCHIVE"
