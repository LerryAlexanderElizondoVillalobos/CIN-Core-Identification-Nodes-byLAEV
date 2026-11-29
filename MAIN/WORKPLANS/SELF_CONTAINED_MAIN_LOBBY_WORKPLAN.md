# CIN Main Lobby — Self-Contained Directory Workplan

**Project:** CIN — Core Identification Nodes byLAEV  
**Workstream:** Linux Main Lobby distribution redesign  
**Status:** Phase 0 inventory and Phase 1 architecture completed; first runtime prototype passed CI on x86_64 and AArch64; bundle directory skeleton, bundle-native Deploy paths and package inventory generation have now been implemented; the expanded CI run verified the bundle tree and component hashes and successfully loaded GTK/GLib/introspection/OpenSSL from the bundle, then exposed an unset DISPLAY variable in the sanitized Xvfb launch; that CI invocation has been corrected. The builder/runtime environments have now been separated and an explicit runtime dependency inventory plus ELF dependency scan have been added; the new workflow run must confirm the solver and launch tests. Full host-library classification, filesystem tracing, license-text review and manual desktop double-click qualification remain pending  
**Target branch:** `feat/self-contained-main-lobby`  
**Architecture:** `MAIN/ARCHITECTURE/MAIN_ARCHITECTURE_V2.md`

## 1. Objective

Deliver CIN Main Lobby as one downloadable archive which, when extracted, produces one self-contained directory. The user opens that directory and double-clicks the included Main Lobby launcher/icon. The application runs using its application files, runtime, libraries, packages, engines, configuration, records, and resources contained inside that same directory.

The normal user experience must not install CIN files into Linux system or user-wide application directories, create external launchers, require a separate installation step, or download application dependencies on first launch.

## 2. Binding product requirements

1. **One download:** one release archive contains the complete prepared Main Lobby directory.
2. **One directory after extraction:** all CIN-owned files and directories remain below the selected root directory.
3. **Pre-prepared application:** extraction is the only preparation step; no separate installer is required.
4. **Double-click launch:** a clearly named launcher/icon is included inside the directory and starts the Lobby.
5. **Bundled dependencies:** include the application runtime, libraries and distributable dependencies wherever technically and legally feasible.
6. **No system-wide installation:** no writes to `/usr`, `/opt`, `/etc`, system application directories, package databases, or user-wide XDG launcher/configuration paths as part of normal operation.
7. **No dependency installation:** no `apt install`, `pip install`, `npm install`, or equivalent dependency installation during extraction or first launch.
8. **Internal paths:** resolve application resources, engines, libraries, configuration and data relative to the bundle root, not the current working directory.
9. **All CIN state stays inside:** configuration, cache, logs, deployment state and persistent node data are stored in designated subdirectories below the bundle root.
10. **User-selected extraction path:** the archive must work when extracted directly into the user's chosen destination. If the runtime needs a one-time prefix adjustment, the launcher performs it locally on first launch. Moving the folder after that first launch is a separate capability and must not be promised unless the selected packaging technology passes a dedicated relocation test.
11. **Preserve data:** application updates must not silently overwrite persistent node records or user configuration.
12. **Honest compatibility:** document unavoidable host requirements (kernel, CPU architecture, graphics/display stack, and any libraries or interfaces that cannot reasonably be bundled). Do not claim universal Linux compatibility.

## 3. Target directory model

The following is a logical target. Exact names and files are finalized during architecture and implementation:

```text
CIN/
├── CIN_MAIN_LOBBY              # double-click launcher / application entry
├── CIN_MAIN_LOBBY.desktop      # local icon entry where supported
├── application/                # Lobby UI and application code
├── runtime/                    # bundled language/runtime environment
├── libraries/                  # additional bundled native shared libraries
├── dependencies/               # bundled shared libraries and third-party packages
├── engines/                    # CIN engines included in this release
├── resources/                  # icons, UI assets, schemas, translations
├── configuration/              # bundle-local settings and trust configuration
├── data/                       # persistent local node records
├── storage/                    # local databases and content storage
├── cache/                      # rebuildable runtime cache and staging
├── logs/                       # operational logs
├── licenses/                   # third-party notices and licenses
└── release/                    # build metadata and component manifest
```

No path in this tree is created as a symlink to a CIN-owned installation elsewhere on the host. Runtime-created files must resolve under the selected root directory.

## 4. Phase 0 — Baseline and dependency/filesystem inventory

<badge color="success">Completed: source inspection</badge>

### Inspected active files

- `MAIN/app/launcher/cin_main.py`
- `MAIN/app/settings/network_access.py`
- `MAIN/app/settings/deployment/engine.py`
- `MAIN/installer/linux/build-deb.sh`
- `MAIN/installer/linux/install-user.sh`
- `MAIN/installer/linux/uninstall-user.sh`
- `.github/workflows/settings-deploy-isolation.yml`
- Lobby and Settings specifications
- Existing Phase 1 workplan, architecture and roadmap

### Confirmed implementation facts

- Main Lobby is Python 3 using GTK 4 through PyGObject/GObject Introspection.
- The current GUI imports GTK 4, Gio and GLib.
- The application uses Python standard-library modules including argparse, json, sys, pathlib, hashlib, shutil, subprocess, tempfile, urllib, datetime and typing.
- The network controller invokes the host `systemctl --user` command and requires a systemd user manager plus cgroup/IP filtering support for its current enforcement mechanism.
- The Deploy engine invokes the host `openssl` executable for Ed25519 verification and uses HTTPS/network access.
- The existing launcher invokes `systemd-run --user --scope` and a host `python3` executable.
- The existing installer explicitly checks host Python, PyGObject, GTK 4, OpenSSL, dpkg-deb and systemd commands; it does not bundle them.
- Existing deployment paths point outside the application: `~/.local/opt/cin-main-lobby`, `~/.config/cin-main-lobby`, and `~/.local/share/cin-main-lobby`.
- Deployment verification uses the system temporary directory; deployment staging currently uses a temporary directory adjacent to the external application root.
- The existing build creates a Debian payload and does not create a relocatable self-contained directory archive.
- Existing CI tests source contracts, GTK application behavior and systemd network policy on x86_64 and ARM64. The workflow provisions host packages for its test environment; that is CI setup, not evidence that the release bundles them.
- The inspected source and workflow establish the current design and test intentions. A green workflow run and a downloadable release artifact have not been verified as part of this inspection.

### Phase 0 conclusion

The present build is **not self-contained**. GTK/PyGObject, Python, OpenSSL, systemd/systemd-run and relevant host interfaces are external requirements. Several configuration, data and staging paths are outside the app directory. A real packaging prototype is required to determine how much of GTK/PyGObject and its native dependency tree can be bundled reliably. Do not claim complete dependency inclusion yet.

**Phase 0 source-inspection exit gate:** passed.  
**Runtime dependency closure and external filesystem behavior:** still require executable tests in Phase 2.

## 5. Technical boundaries

- “Self-contained” means CIN-owned application components and distributable dependencies are bundled. It does not mean bundling the Linux kernel, CPU microcode, device firmware, GPU drivers, display server, or every host ABI component.
- Bundled libraries must be loaded from controlled bundle-relative paths. The launcher must establish the required runtime environment before starting the Lobby.
- The chosen packaging/build approach must be selected by evidence from the dependency inventory and a working prototype, not by assumption.
- Candidate approaches may include a bundled runtime with a relocatable directory, a frozen application with collected shared libraries, or another Linux bundle format whose extracted contents remain in one directory. A single-file AppImage is not the target experience unless it can provide the required visible directory structure and local data behavior.
- The included `.desktop` entry is a convenience. The primary launcher must remain directly executable and must not depend on registering that entry globally.
- CIN must not silently fall back to system-installed Python packages or libraries when a bundled component is missing. Missing bundled components must produce a clear diagnostic.
- The package engine may later install specialized engines inside the bundle's `engines/` directory, subject to its package contract and lifecycle rules.

## 6. Remaining work phases

### Phase 1 — Architecture decision and documentation

<badge color="success">Documented</badge>

- [x] Define the single-directory distribution model in `MAIN/ARCHITECTURE/MAIN_ARCHITECTURE_V2.md`.
- [x] Define directory layout, launcher contract, relative path rules and bundle-local state boundaries.
- [x] Define update, backup and removal behavior without automatic deletion of persistent records.
- [x] Define dependency-bundling boundaries and host exceptions.
- [x] Define the single-archive release goal; compression format remains subject to prototype results.

### Phase 2 — Bundle prototype

<badge color="success">First prototype CI passed on x86_64 and AArch64</badge>

Evidence: [GitHub Actions run #5](https://github.com/LerryAlexanderElizondoVillalobos/CIN-Core-Identification-Nodes-byLAEV/actions/runs/46234361832). Both architecture jobs completed successfully. The jobs resolved the bundled Python 3.12 / GTK 4 / PyGObject / OpenSSL Conda-forge environment, ran repository unit tests, built the one-directory archive, extracted it into a path containing spaces, launched the bundled Lobby smoke test, and verified bundle-local configuration/data/cache/log directories and the runtime relocation marker.

- [ ] Compare viable packaging approaches against the actual GTK 4/PyGObject dependency graph; Conda-pack is the first working candidate, not yet the final selected technology.
- [x] Build a minimal bundle containing the actual Lobby and its selected runtime.
- [x] Launch it from its extracted directory without relying on the repository checkout.
- [ ] Extract the archive directly into multiple arbitrary destination paths and launch from each fresh extraction; separately test whether a bundle can be moved after first launch. Current Conda-pack prototype performs a one-time prefix adjustment and is not assumed movable after that step.
- [ ] Run with a sanitized environment to detect accidental reliance on user-wide packages and environment variables.
- [ ] Trace filesystem writes and confirm CIN-owned writes remain below the bundle root.
- **Exit gate:** prototype starts from user-selected extraction paths and passes filesystem-boundary tests on a declared target Linux environment; post-first-launch relocation support is measured and documented.

### Phase 3 — Complete runtime and dependency integration

- [x] Define a dedicated runtime environment separate from build-only packaging tools.
- [x] Explicitly request the Python 3.12, Bash, GTK4, PyGObject, GLib, GObject Introspection, Cairo, Pango, HarfBuzz, GdkPixbuf, Graphene, libepoxy, Wayland/X11 client, font, OpenSSL and CA-certificate runtime families.
- [x] Record the exact resolved runtime package URLs/builds and package license metadata in the generated bundle.
- [x] Add a dependency audit document distinguishing bundled runtime packages from unavoidable Linux host services and ABI requirements.
- [x] Add CI checks for required direct packages, exclusion of build-only conda-pack, and unresolved ELF dependencies.
- [x] Add an offline startup smoke-test mode that does not require systemd commands.
- [x] Make the launcher fall back to direct Lobby startup when a systemd user scope cannot be created; network enforcement must report unavailable in that case.
- [x] Redirect runtime relocation diagnostics and Main Lobby stdout/stderr to `logs/main-lobby.log` inside the bundle and verify the smoke-test results from that file.
- [ ] Classify every external ELF dependency reported by CI and prove it belongs only to the documented host ABI/display/driver boundary.
- [ ] Add third-party license and notice files.
- [ ] Make launcher paths independent of the current working directory.
- [ ] Make configuration, data, storage, cache and logs bundle-local.
- [ ] Remove first-run dependency installation and external path creation.
- [ ] Add clear diagnostics for unsupported host requirements and missing/corrupt bundle components.
- **Exit gate:** clean target system test succeeds without installing CIN dependencies or using repository/user Python packages.

### Phase 4 — User launch experience

- [ ] Provide a recognizable launcher/icon inside the root directory.
- [ ] Support direct double-click execution from common Linux file managers where their execution policy permits it.
- [ ] Include concise instructions for file managers that require marking downloaded launchers as trusted/executable.
- [ ] Ensure launch works when invoked from a different current working directory.
- [ ] Confirm no global desktop entry or command symlink is needed.
- **Exit gate:** a user can extract, open the folder, double-click the included launcher and reach the Lobby.

### Phase 5 — Data lifecycle and update behavior

- [ ] Keep persistent records separate from replaceable application/runtime files, but still inside the same root folder.
- [ ] Define update-in-place or side-by-side staging without overwriting user records.
- [ ] Preserve configuration, trust material and node data during application replacement.
- [ ] Provide backup/export guidance for the entire local data scope.
- [ ] Ensure removal behavior does not delete persistent data without explicit operator action.
- **Exit gate:** update and removal tests prove preservation of local records.

### Phase 6 — Qualification and release

- [ ] Automated tests: launcher, relative paths, bundle completeness, filesystem boundaries and missing-component diagnostics.
- [ ] Runtime tests on each declared CPU architecture and supported Linux baseline.
- [ ] Test extraction to paths containing spaces and non-ASCII characters.
- [ ] Test launch from removable storage only if that scenario is later explicitly adopted; it is not a current requirement.
- [ ] Inspect archive contents and confirm one top-level directory.
- [ ] Publish one downloadable archive containing the prepared directory.
- [ ] Update README and release instructions to describe extract-and-double-click usage.
- **Exit gate:** all required CI and manual qualification gates pass; publish only the tested artifact.

## 7. Acceptance criteria

- [ ] Download is a single archive with exactly one top-level CIN directory.
- [ ] Extracting it does not install packages or write CIN files outside the extracted directory.
- [ ] The Lobby is already prepared; no separate installer is required.
- [ ] Double-clicking the included launcher starts the Lobby on a supported target Linux system.
- [ ] The application works when extracted directly into a user-selected path; post-first-launch move support is claimed only if separately demonstrated.
- [ ] Application runtime and feasible dependencies are loaded from inside the bundle.
- [ ] No CIN-owned configuration, data, cache, logs or storage are written outside the bundle.
- [ ] No dependency is fetched or installed on first launch.
- [ ] Persistent node data survives an application update test.
- [ ] Third-party licenses and host requirements are documented.
- [ ] CI and manual test evidence is linked from the release record.

## 8. Out of scope

- Automatic execution from every Linux distribution, architecture or desktop environment without qualification.
- Bundling the Linux kernel, hardware drivers, firmware or the complete graphics stack.
- Cross-device portable operation as a guaranteed feature; removable-drive execution is not a current requirement.
- Implementing future certificate workflows or Phase 2 Package Engine capabilities merely to complete the packaging redesign.
- Adding speculative security mechanisms unrelated to identified bundle, dependency, update or data-integrity risks.

## 9. Progress tracking

Only mark a task complete when implementation or documentation exists and its stated evidence has been inspected. A design statement, source file presence, or successful build alone is not proof that the user experience works. Record test environment, architecture, command, result and artifact/commit reference for each qualification gate.

## 10. Immediate next action

Continue Phase 2: compare the working Conda-pack prototype with at least one alternative, then run sanitized-environment and filesystem-write tracing tests. Do not declare production dependency closure complete until every required native library and executable is verified as bundle-loaded or explicitly recorded as a host service.


## 11. Execution sequence — implementation order

This section converts the remaining work into an executable sequence. Work proceeds in dependency order; a later phase must not be marked complete merely because an earlier build job is green.

### Step 1 — Freeze the bundle contract

- [x] Keep the root directory name exactly `CIN/`.
- [x] Keep the primary launch entry exactly `CIN_MAIN_LOBBY`.
- [x] Keep application/runtime/dependencies/engines/packages/certificates/configuration/data/storage/resources/licenses/logs inside the root.
- [x] Add `packages/` and `certificates/` to the generated bundle and define their ownership.
- [x] Give each generated directory a documented purpose; reserved directories contain concise README markers.
- [ ] Define the release manifest fields: CIN version, bundle schema, target architecture, build timestamp, runtime package inventory and license inventory.

### Step 2 — Make application paths bundle-native

- [x] Derive the canonical root from `CIN_BUNDLE_ROOT` supplied by the launcher; do not use the process working directory.
- [x] Make application, configuration, data, storage, cache, temporary staging, logs and certificate paths resolve below that root.
- [x] Keep source/developer execution behavior explicit and separate from packaged execution.
- [x] Route temporary verification/deployment files to bundle-local cache/staging.
- [x] Use the bundled OpenSSL executable for signature verification; report a missing bundled executable clearly.
- [x] Preserve the existing Main Lobby and Settings behavior while changing only path/runtime integration.

### Step 3 — Build a reproducible directory payload

- [x] Record the exact resolved Conda-forge package solution per architecture in `release/runtime-explicit-spec.txt` (reproducible input for later lock-file generation).
- [x] Include the dedicated Python/GTK4/PyGObject/OpenSSL runtime and package metadata needed for license inventory.
- [ ] Convert the recorded explicit solutions into reviewed, committed per-platform lock files and define update cadence.
- [x] Generate the folder tree, launchers, icon/resources, package directories and release metadata.
- [x] Generate a Conda package inventory in the bundle release metadata.
- [ ] Ensure the archive contains one top-level `CIN/` directory and no repository checkout paths (prototype CI has already checked the single root; rerun against the latest builder).
- [x] Keep build tools and CI-only display tools out of the user payload unless the application requires them at runtime.

### Step 4 — Prove isolation, not just startup

- [ ] Launch with `HOME`, `XDG_*`, `PYTHONPATH`, `PYTHONUSERBASE`, `LD_LIBRARY_PATH` and `PATH` sanitized/controlled.
- [ ] Disable Python user site packages and verify imports resolve from the bundle runtime.
- [x] Inspect loaded shared libraries for GTK, GLib, introspection and OpenSSL in CI.
- [x] Add an ELF dependency scan over runtime executables and shared objects; unresolved entries fail CI.
- [ ] Review and classify all external paths printed by the ELF and process-map audits.
- [ ] Trace file creation and modification during startup, navigation, settings and a deployment dry-run; classify host-owned writes separately from CIN-owned writes.
- [ ] Fail tests when a CIN-owned path escapes the canonical root.
- [ ] Run fresh extraction tests in paths with spaces and non-ASCII characters.

### Step 5 — Qualify the actual desktop launch

- [ ] Validate the launcher and desktop entry syntax.
- [ ] Test GNOME Files and KDE Dolphin double-click behavior on declared target systems.
- [ ] Document executable/trust prompts imposed by each file manager.
- [ ] Test launch from a different current working directory.
- [ ] Confirm offline startup; network-dependent functions must report unavailable without blocking the Lobby.

### Step 6 — Preserve user records through application lifecycle

- [ ] Separate replaceable application/runtime files from persistent configuration/data/storage/certificates.
- [ ] Add update staging and rollback under bundle-local cache.
- [ ] Test update success, update failure rollback and preservation of all persistent directories.
- [ ] Document full-folder backup and removal semantics.

### Step 7 — Release gate

A release candidate is approved only when all of the following are evidenced:

1. One archive extracts to exactly one `CIN/` root.
2. The complete application runtime and redistributable native dependencies load from inside that root.
3. The Lobby starts offline from a clean supported Linux baseline without installing CIN dependencies.
4. No CIN-owned configuration, data, cache, logs, storage or staging writes escape the root.
5. The launcher works from arbitrary working directories and the declared desktop file managers.
6. The license inventory and unavoidable host requirements are included.
7. x86_64 and AArch64 results are recorded separately.
8. Persistent records survive an application update/rollback test.

### Immediate implementation queue

The implementation now separates the build-only environment (`conda-pack`) from the shipped runtime, explicitly requests the GTK/PyGObject/GLib/GObject Introspection/Cairo/Pango/HarfBuzz/GdkPixbuf/Graphene/libepoxy/libglvnd/Wayland/X11/font/icon/OpenSSL/CA-certificate package families, records the exact per-architecture package solution and license metadata, embeds the dependency boundary audit, and scans runtime ELF objects for unresolved dependencies. The launcher also preflights systemd scope creation and falls back to direct Lobby startup when unavailable; a separate offline smoke mode verifies Lobby navigation without systemd commands. The previous expanded CI run confirmed GTK 4, GLib, GObject Introspection and OpenSSL were loaded from the extracted bundle on both architectures; the sanitized launch then failed because the workflow expanded `DISPLAY` before Xvfb created it. That workflow defect has been corrected. The latest dependency split and ELF scan still require a fresh CI result. The expanded CI run verified 12,267 files on x86_64 and 12,291 on AArch64 and checked every recorded component hash; it then stopped at the native-library audit because the Conda activation script was sourced while Bash nounset was enabled. The workflow fix is committed, but its result has not yet been confirmed. Next: run CI against the latest commits; inspect the resolved native dependency graph and loaded libraries; collect license texts; trace filesystem writes; add data-preserving update/rollback tests; and complete real file-manager double-click qualification. The final packaging technology remains provisional until dependency-closure evidence is available.
