# Legacy Linux Installer — Migration Reference

This directory contains the previous per-user Debian installer implementation. It is retained temporarily as migration source and is **not the target distribution experience**.

The active architecture is [MAIN Architecture V2](../../ARCHITECTURE/MAIN_ARCHITECTURE_V2.md). The active execution plan is [Self-Contained Main Lobby Workplan](../../WORKPLANS/SELF_CONTAINED_MAIN_LOBBY_WORKPLAN.md).

Do not publish or extend the Debian installer as the official Main Lobby user workflow. Its Python/GTK runtime assumptions, external XDG paths, launcher integration and Deploy state paths are being migrated into one self-contained `CIN/` directory. The old build and installer scripts remain until the bundle prototype is qualified and a controlled replacement/removal is completed.

The current code may still be used for source development and comparison. Its existence does not prove that the new bundle works.
