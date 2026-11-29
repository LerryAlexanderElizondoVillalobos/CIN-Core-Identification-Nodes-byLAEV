# CIN Main Lobby — Self-Contained Directory Workplan

**Project:** CIN — Core Identification Nodes byLAEV  
**Workstream:** Linux Main Lobby distribution redesign  
**Status:** Approved workplan baseline; implementation not yet qualified  
**Target branch:** `feat/self-contained-main-lobby`  
**Supersedes:** The per-user distributed-path installation model as the target distribution experience. Historical installer material remains reference until migration is complete.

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
10. **Relocatable directory:** moving the whole directory to another location on a compatible Linux system must not break launch or internal references.
11. **Preserve data:** application updates must not silently overwrite persistent node records or user configuration.
12. **Honest compatibility:** document unavoidable host requirements (kernel, CPU architecture, graphics/display stack, and any libraries or interfaces that cannot reasonably be bundled). Do not claim universal Linux compatibility.

## 3. Target directory model

The following is a logical target. Exact names and files are finalized during architecture and implementation:

```text
CIN/
├── CIN_MAIN_LOBBY              # double-click launcher / application entry
├── CIN_MAIN_LOBBY.desktop      # file-manager icon entry where supported
├── application/                # Lobby UI and application code
├── runtime/                    # bundled language/runtime environment
├── dependencies/               # bundled shared libraries and third-party packages
├── engines/                    # CIN engines included in this release
├── resources/                  # icons, UI assets, schemas, translations
├── configuration/              # bundle-local settings
├── data/                       # persistent local node records
├── storage/                    # local databases and content storage
├── cache/                      # rebuildable runtime cache
├── logs/                       # operational logs
├── licenses/                   # third-party notices and licenses
└── release/                    # build metadata and component manifest
```

No path in this tree is created as a symlink to a CIN-owned installation elsewhere on the host. Runtime-created files must resolve under the selected root directory.

## 4. Technical boundaries

- “Self-contained” means CIN-owned application components and distributable dependencies are bundled. It does not mean bundling the Linux kernel, CPU microcode, device firmware, GPU drivers, display server, or every host ABI component.
- Bundled libraries must be loaded from controlled bundle-relative paths. The launcher must establish the required runtime environment before starting the Lobby.
- The chosen packaging/build approach must be selected by evidence from the dependency inventory and a working prototype, not by assumption.
- Candidate approaches may include a bundled runtime with a relocatable directory, a frozen application with collected shared libraries, or another Linux bundle format whose extracted contents remain in one directory. A single-file AppImage is not the target experience unless it can provide the required visible directory structure and local data behavior.
- The included `.desktop` entry is a convenience. The primary launcher must remain directly executable and must not depend on registering that entry globally.
- CIN must not silently fall back to system-installed Python packages or libraries when a bundled component is missing. Missing bundled components must produce a clear diagnostic.
- The package engine may later install specialized engines inside the bundle's `engines/` directory, subject to its package contract and lifecycle rules.

## 5. Work phases and execution sequence

### Phase 0 — Baseline and inventory
- [ ] Inspect current active `MAIN/` source, build scripts, workflows, tests and installer payload.
- [ ] Identify actual Main Lobby language/framework and all runtime, native and Python/package dependencies.
- [ ] Separate CIN-owned components from unavoidable Linux host interfaces.
- [ ] Record architecture support (initially only architectures demonstrated by the build and runtime tests).
- [ ] Record current paths that write outside the application directory.
- **Exit gate:** dependency and filesystem-write inventory reviewed; no packaging strategy chosen without evidence.

### Phase 1 — Architecture decision and documentation
- [ ] Replace the per-user installer distribution model in active architecture docs with the single-directory model.
- [ ] Define directory layout, launcher contract, relative path rules and bundle-local state boundaries.
- [ ] Define upgrade, backup and uninstall semantics; no automatic deletion of `data/` or `storage/`.
- [ ] Define host compatibility matrix and explicit exceptions to full bundling.
- [ ] Define release artifact format and reproducible build requirements.
- **Exit gate:** architecture decision and acceptance criteria are documented in `MAIN/`.

### Phase 2 — Bundle prototype
- [ ] Build a minimal bundle containing the actual Lobby and its selected runtime.
- [ ] Launch it from its extracted directory without relying on the repository checkout.
- [ ] Move the directory to a different path and launch again.
- [ ] Run with a sanitized environment to detect accidental reliance on user-wide packages and environment variables.
- [ ] Trace filesystem writes and confirm CIN-owned writes remain below the bundle root.
- **Exit gate:** prototype starts and passes relocation and filesystem-boundary tests on a declared target Linux environment.

### Phase 3 — Complete runtime and dependency integration
- [ ] Bundle all feasible runtime components, shared libraries and application packages.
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
- [ ] Ensure uninstall/removal behavior does not delete persistent data without explicit operator action.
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

## 6. Acceptance criteria

The workstream is complete only when all of the following are demonstrated:

- [ ] Download is a single archive with exactly one top-level CIN directory.
- [ ] Extracting it does not install packages or write CIN files outside the extracted directory.
- [ ] The Lobby is already prepared; no separate installer is required.
- [ ] Double-clicking the included launcher starts the Lobby on a supported target Linux system.
- [ ] The application works after moving the complete directory to another path.
- [ ] Application runtime and feasible dependencies are loaded from inside the bundle.
- [ ] No CIN-owned configuration, data, cache, logs or storage are written outside the bundle.
- [ ] No dependency is fetched or installed on first launch.
- [ ] Persistent node data survives an application update test.
- [ ] Third-party licenses and host requirements are documented.
- [ ] CI and manual test evidence is linked from the release record.

## 7. Out of scope for this workstream

- Automatic execution from every Linux distribution, architecture or desktop environment without qualification.
- Bundling the Linux kernel, hardware drivers, firmware or the complete graphics stack.
- Cross-device portable operation as a guaranteed feature; removable-drive execution is not a current requirement.
- Implementing future certificate workflows or Phase 2 Package Engine capabilities merely to complete the packaging redesign.
- Adding speculative security mechanisms unrelated to identified bundle, dependency, update or data-integrity risks.

## 8. Progress tracking

Only mark a task complete when implementation or documentation exists and its stated evidence has been inspected. A design statement, source file presence, or successful build alone is not proof that the user experience works. Record test environment, architecture, command, result and artifact/commit reference for each qualification gate.

## 9. Immediate next action

Execute Phase 0 against the active `MAIN/` implementation. Do not begin broad refactoring until the current application entry point, dependency graph, external filesystem writes and CI/release pipeline are known.
