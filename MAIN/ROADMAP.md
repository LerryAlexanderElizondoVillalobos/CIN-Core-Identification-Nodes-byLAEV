# CIN Main — Delivery Roadmap

**Active distribution architecture:** [Main Architecture V2 — Self-Contained Linux Directory](ARCHITECTURE/MAIN_ARCHITECTURE_V2.md)  
**Execution plan:** [Self-Contained Main Lobby Workplan](WORKPLANS/SELF_CONTAINED_MAIN_LOBBY_WORKPLAN.md)

## Distribution objective

Deliver one downloadable archive containing exactly one prepared top-level `CIN/` directory. The user extracts it, opens the directory and double-clicks the included Main Lobby launcher/icon. CIN's application, runtime, feasible dependencies, configuration, records, storage, cache, logs and resources remain inside that directory.

No separate installer, system package registration, global launcher, administrator privilege, or first-run dependency installation is part of the target user experience.

The earlier Debian per-user installer is a migration source only. It is not the target distribution model. The new archive format and dependency-bundling technology are not considered selected until the bundle prototype passes the workplan's technical gates.

## Milestone 0 — Baseline inventory

<badge color="success">Source inspection completed</badge>

- Inspected the current Python 3 / GTK 4 / PyGObject Lobby.
- Identified external host requirements: Python, GTK/PyGObject, OpenSSL, systemd user manager, systemd-run and cgroup networking support.
- Identified external state paths under `~/.local` and `~/.config`, plus use of system temporary directories.
- Confirmed the existing build produces a Debian payload and does not bundle the current runtime dependency graph.
- Runtime closure, clean-host execution and relocatability remain unverified.

## Milestone 1 — Architecture and directory contract

<badge color="success">Documented</badge>

- One top-level `CIN/` directory after extraction.
- Included executable launcher and local desktop icon entry.
- Bundle-relative application and resource paths.
- Bundle-local configuration, trust material, persistent node data, storage, cache, logs and deployment records.
- Separate replaceable application files from persistent records within the same directory.
- Explicit host requirements and licensing boundaries.
- No system-wide or user-wide CIN installation paths.

## Milestone 2 — Runtime packaging prototype

- [x] First Conda-pack prototype bundles Python 3.12, GTK 4, PyGObject and OpenSSL; actual Lobby smoke test passes in CI on x86_64 and AArch64. [Evidence](https://github.com/LerryAlexanderElizondoVillalobos/CIN-Core-Identification-Nodes-byLAEV/actions/runs/46234361832).
- [x] Build archive with exactly one top-level CIN directory and extract into a path containing spaces.
- [x] Launch extracted bundle's Lobby smoke test and verify bundle-local configuration/data/cache/log directories.
- [ ] Compare Conda-pack with at least one alternative packaging approach.
- [ ] Verify runtime dependency closure and prove no user-installed Python packages or host GTK/OpenSSL are used.
- [ ] Run sanitized-environment and filesystem-write tracing tests.
- [ ] Test fresh extraction at multiple destinations. The current Conda-pack runtime is not assumed movable after its one-time prefix adjustment.
- [ ] Evaluate systemd user-scope network access as an optional host-service integration; its absence must not prevent Lobby launch.

**Exit condition:** a working prototype and evidence-based packaging decision on a declared Linux baseline.

## Milestone 3 — Complete self-contained application bundle

- Integrate the selected runtime and all feasible dependencies.
- Refactor launcher and resource resolution to be bundle-relative.
- Refactor Deploy trust, staging, records and update paths to remain inside the directory.
- Keep configuration, data and storage persistent across application replacement.
- Include third-party licenses and build manifest.
- Remove dependency installation and external path creation from normal startup.

**Exit condition:** clean-environment launch, no first-run dependency installation, no CIN-owned writes outside the directory.

## Milestone 4 — Double-click user experience

- Include a recognizable Main Lobby launcher and icon.
- Launch successfully from a file manager after extraction.
- Handle downloaded executable trust prompts with clear instructions.
- Work from paths with spaces/non-ASCII characters and from arbitrary current working directories.
- No global desktop entry or command symlink.

**Exit condition:** operator completes extract → open folder → double-click → Main Lobby.

## Milestone 5 — Data lifecycle and updates

- Preserve configuration, publisher trust, deployment records and node data.
- Stage application updates within the bundle.
- Verify the updated application before activation and preserve the prior application on failure.
- Make full-folder backup the documented backup method.
- Removing the folder must not silently trigger deletion of external records because CIN has no external data store in this model.

**Exit condition:** update and preservation tests pass.

## Milestone 6 — Qualification and release

- Source and bundle contract tests.
- Dependency completeness checks.
- Clean target Linux launch.
- Relocation test.
- Filesystem boundary test.
- Architecture and desktop compatibility qualification.
- Archive inspection: one top-level `CIN/` directory.
- Manual double-click qualification.
- Publish one archive only after all gates pass.

## Product development after distribution foundation

The distribution redesign does not claim these product capabilities are implemented. They remain in the existing product sequence:

1. Main Lobby lifecycle foundation and local record persistence.
2. Genesis Environment Certificate and Genesis Environment Manifest.
3. CIN Node Birth Certificate and verified Node Birth Record.
4. CIN Global Personal Document and Node Marriage Certificate with explicit external signing.
5. Phase 2 CIN Package Engine and specialized engine packages, including dedicated Ledger, Binary Merkle Tree, Enterprise Merkle Tree, request/permission, external signing and generalized one-time resource engines.

## Release discipline

A documentation update is not a working bundle. A successful source test is not dependency completeness. A generated archive is not a qualified release. Publish only an artifact that has passed the automated gates and manual extract-and-double-click verification on its declared target environment.
