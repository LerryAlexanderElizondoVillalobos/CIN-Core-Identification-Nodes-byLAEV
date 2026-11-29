# CIN Main — Architecture V2: Self-Contained Linux Directory

**Project:** CIN — Core Identification Nodes byLAEV  
**Status:** Active distribution architecture decision  
**Supersedes:** `MAIN/ARCHITECTURE/MAIN_ARCHITECTURE_V1.md` only for Main Lobby distribution and installation behavior  
**Workplan:** `MAIN/WORKPLANS/SELF_CONTAINED_MAIN_LOBBY_WORKPLAN.md`

## 1. Product decision

CIN Main Lobby is distributed as one downloadable archive containing one prepared, self-contained `CIN/` directory. After extraction, the user opens that directory and double-clicks its included Main Lobby launcher/icon. There is no separate installer step.

The complete CIN-owned application, bundled runtime, feasible dependencies, engines, configuration, local records, storage, cache, logs and resources reside under that one directory. Normal operation does not install CIN files into system-wide or user-wide Linux directories.

This architecture replaces the per-user distributed-path installation experience defined in V1. The Debian installer pipeline is a migration source until the new bundle is qualified; it is not the target user experience.

## 2. User experience

1. Download one archive.
2. Extract it; the archive produces exactly one top-level `CIN/` directory.
3. Open `CIN/`.
4. Double-click the included Main Lobby launcher/icon.
5. Main Lobby starts using the runtime and dependencies packaged inside that directory.

No separate installer, system package registration, administrator privilege, first-run dependency installation or global desktop integration is required.

## 3. Directory contract

The following is the target logical structure. Exact runtime and dependency subtrees depend on the packaging prototype.

```text
CIN/
├── CIN_MAIN_LOBBY              # executable launcher
├── CIN_MAIN_LOBBY.desktop      # local desktop/file-manager icon entry
├── application/                # Main Lobby and CIN application code
├── runtime/                    # bundled language/runtime components
├── libraries/                  # additional bundled native shared libraries
├── dependencies/               # distributable shared libraries and packages
├── engines/                    # engines shipped with this release
├── resources/                  # UI assets, icons, schemas and translations
├── configuration/              # all CIN configuration, including publisher trust
├── data/                       # persistent node records and lifecycle documents
├── storage/                    # local databases and content-addressed storage
├── cache/                      # rebuildable local cache
├── logs/                       # operational logs
├── licenses/                   # third-party license and notice files
└── release/                    # release manifest, versions and build metadata
```

All CIN-owned runtime writes must resolve beneath the canonical bundle root. The application must derive this root from its own executable location, not the shell's current working directory. The archive must work when extracted directly into any user-selected destination. If the selected runtime requires a one-time local prefix adjustment on first launch, the launcher performs it inside the bundle. Paths containing spaces and non-ASCII characters must be supported.

The data boundary is within the same directory: replaceable application/runtime files remain separate from persistent configuration and node records, but no CIN-owned data is redirected to `~/.config`, `~/.local/share`, `~/.cache`, `/tmp` or another external path during normal operation.

## 4. Dependency and host boundary

CIN must bundle its application runtime, Python packages, native libraries, GTK/PyGObject components and other redistributable dependencies where the selected Linux packaging approach can reliably include and load them.

The current implementation is Python 3 with GTK 4 through PyGObject. It also invokes OpenSSL and systemd user-scope commands. The existing code therefore has host dependencies that must be explicitly evaluated; they are not considered bundled merely because they are listed in this architecture.

The following are not expected to be bundled as application dependencies: Linux kernel, CPU architecture/ABI baseline, device firmware, GPU/display drivers, display server or desktop session, and kernel/system services. If a feature requires a host service (for example systemd user manager and cgroup networking policy), its requirement must be documented and its behavior must fail honestly when unavailable.

No final bundling technology is selected yet. The first prototype evaluates a Conda-forge runtime containing Python, GTK 4, PyGObject and OpenSSL, packaged with conda-pack. Official PyGObject guidance documents Conda as a supported way to install GTK 4/PyGObject, and Conda-forge publishes GTK 4 and PyGObject builds for Linux x86_64 and AArch64. Conda-pack can create an archive usable on a target without a Conda installation, but its documented caveat is that after `conda-unpack` runs, that environment cannot subsequently be relocated. Therefore the prototype must be extracted into the user's final chosen directory before first launch; post-first-launch folder movement is not assumed. PyGObject's own deployment guide notes that Linux deployment has no single simple strategy and points to PyInstaller-based deployment as another option. The prototype will compare these trade-offs before a final technology decision. Sources: [PyGObject Getting Started](https://pygobject.gnome.org/getting_started.html), [PyGObject Application Deployment](https://gnome.pages.gitlab.gnome.org/pygobject/guide/deploy.html), [Conda-forge GTK 4](https://anaconda.org/conda-forge/gtk4), [Conda-forge PyGObject](https://anaconda.org/conda-forge/pygobject), [Conda-pack usage and caveats](https://conda.github.io/conda-pack/). Do not replace the UI toolkit or remove existing behavior merely to simplify packaging without a documented technical comparison.

## 5. Launcher and desktop icon

- `CIN_MAIN_LOBBY` is the primary executable entry point.
- `CIN_MAIN_LOBBY.desktop` provides a named icon entry for Linux file managers that support local desktop entries.
- Both entries resolve the bundle root and launch the bundled runtime.
- Neither entry writes a launcher into user-wide or system-wide application directories.
- The primary launcher works when started from any current working directory.
- File managers may apply executable/trust prompts to downloaded files; the package must document the minimal user action required by the relevant desktop environment without installing a global entry.

## 6. Local state, update and removal

- Configuration, publisher trust material, deployment records, cache, logs, node records and storage are all below the bundle root.
- Persistent node records are not stored inside replaceable application files.
- Updating application/runtime files must preserve `configuration/`, `data/` and `storage/`.
- Update staging and temporary files must be created within the bundle's designated staging/cache area, not in external temporary directories.
- Removing the directory removes the application bundle. Users must be warned that local records are in that directory and should back up the complete folder before removal.
- No uninstaller is required for the base distribution; deleting the directory is the removal operation. Any future cleanup helper must never silently delete records or touch external paths.

## 7. Existing feature migration

### Main Lobby
Retain the current Lobby, Settings navigation and truthful capability reporting.

### Deploy engine
Retain component manifest generation, Ed25519 publisher verification, explicit operator approval, staging, post-deployment verification and rollback. Refactor all application, trust, state and staging paths to bundle-relative locations. The release archive's own publisher authentication remains a distinct release-engineering concern.

### Network access control
The current switch uses a systemd user scope and `IPAddressDeny`. Its host-service dependency must be evaluated and documented. The bundle must not install or modify systemd units globally. If the host does not provide the required user manager/cgroup policy, CIN must report that the control is unavailable rather than claiming enforcement. The Lobby itself must remain launchable.

### Future engines
The Phase 2 Package Engine, when implemented, manages engine packages below `engines/` and keeps package configuration/data within the bundle's declared boundaries. This distribution redesign does not claim that future engines are already implemented.

## 8. Release artifact

The target release is one compressed archive whose extraction yields exactly one top-level `CIN/` directory. The final archive extension/compression is selected after the prototype confirms compatibility with supported Linux environments. It must not be a Debian system package or a multi-file download set.

A release is publishable only after the archive has passed dependency completeness, clean-environment launch from a user-selected extraction destination, local filesystem boundary, data-preservation, architecture and manual double-click qualification. Moving the folder after first launch is claimed only if separately tested.

## 9. Compatibility and honesty

The project will publish a tested Linux compatibility matrix. Support is limited to CPU architectures, distributions and desktop environments actually qualified. The architecture does not claim universal compatibility with every Linux distribution.

The package includes all CIN-owned and redistributable dependencies feasible for the selected target. Kernel, hardware drivers, display stack and required host services remain host responsibilities and must be disclosed.

## 10. Relationship to prior architecture

V1 remains in the repository as the historical record of the earlier per-user Debian installer proposal. Its installation paths and procedure are superseded by this V2 decision. The CIN product lifecycle, certificate processes, Package Engine responsibilities and separation between application files and persistent node records remain applicable unless explicitly revised.
