import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class BundlePathContractTests(unittest.TestCase):
    def test_environment_overrides_keep_cin_state_under_bundle_root(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "CIN folder"
            env = os.environ.copy()
            env.update({
                "CIN_BUNDLE_ROOT": str(root),
                "CIN_APP_DIR": str(root / "application"),
                "CIN_CONFIG_DIR": str(root / "configuration"),
                "CIN_DATA_DIR": str(root / "data"),
                "CIN_TEMP_DIR": str(root / "cache" / "tmp"),
            })
            script = (
                "from MAIN.app.settings.deployment import engine; "
                "print(engine.APP_DIR); print(engine.CONFIG_DIR); "
                "print(engine.DATA_DIR); print(engine.TEMP_DIR); "
                "print(engine.KEY_PATH); print(engine.RECORD_PATH); "
                "print(engine.STORAGE_DIR); print(engine.CERTIFICATES_DIR); "
                "print(engine.OPENSSL_BIN)"
            )
            result = subprocess.run(
                [sys.executable, "-c", script],
                cwd=Path(__file__).resolve().parents[3],
                env=env, capture_output=True, text=True, check=True,
            )
            paths = [Path(line) for line in result.stdout.splitlines()]
            self.assertEqual(len(paths), 9)
            for path in paths:
                self.assertTrue(path.is_relative_to(root), f"{path} escaped {root}")

    def test_packaged_signature_verification_requires_bundled_openssl(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "CIN"
            openssl = root / "runtime" / "bin" / "openssl"
            openssl.parent.mkdir(parents=True)
            openssl.write_text("#!/bin/sh\\nexit 0\\n", encoding="utf-8")
            openssl.chmod(0o755)
            env = os.environ.copy()
            env["CIN_BUNDLE_ROOT"] = str(root)
            script = (
                "from MAIN.app.settings.deployment import engine; "
                "assert engine._openssl_executable() == str(engine.OPENSSL_BIN); "
                "print(engine.KEY_PATH)"
            )
            result = subprocess.run(
                [sys.executable, "-c", script],
                cwd=Path(__file__).resolve().parents[3],
                env=env, capture_output=True, text=True, check=True,
            )
            self.assertEqual(Path(result.stdout.strip()), root / "certificates/deploy.pub")

    def test_launcher_redirects_home_xdg_and_temporary_files_into_bundle(self):
        repo_root = Path(__file__).resolve().parents[3]
        launcher = (repo_root / "MAIN/packaging/bundle/build-bundle.sh").read_text(encoding="utf-8")
        required_contract = (
            'export CIN_BUNDLE_ROOT="$ROOT"',
            'export HOME="$ROOT/data/home"',
            'export XDG_CONFIG_HOME="$ROOT/configuration/xdg"',
            'export XDG_DATA_HOME="$ROOT/data/xdg"',
            'export XDG_CACHE_HOME="$ROOT/cache/xdg"',
            'export XDG_STATE_HOME="$ROOT/data/state"',
            'export XDG_DATA_DIRS="$RUNTIME/share:$ROOT/resources/share:',
            'export FONTCONFIG_PATH="$ROOT/configuration"',
            'export FONTCONFIG_FILE="$ROOT/configuration/fonts.conf"',
            'systemd scope unavailable; starting Lobby without per-application network enforcement.',
            'export TMPDIR="$CIN_TEMP_DIR"',
            'export PYTHONNOUSERSITE=1',
            'LOG_FILE="$ROOT/logs/main-lobby.log"',
            '>> "$LOG_FILE" 2>&1',
        )
        for contract in required_contract:
            self.assertIn(contract, launcher)
        self.assertIn('cd "$ROOT"', launcher)

    def test_runtime_dependencies_are_separate_from_build_tools(self):
        root = Path(__file__).resolve().parents[3] / "MAIN/packaging/bundle"
        runtime = (root / "runtime-environment.yml").read_text(encoding="utf-8")
        builder = (root / "environment.yml").read_text(encoding="utf-8")
        for package in (
            "python=3.12", "bash", "gtk4", "pygobject", "glib",
            "gobject-introspection", "cairo", "pango", "harfbuzz",
            "gdk-pixbuf", "graphene", "epoxy", "wayland",
            "libxkbcommon", "libglvnd", "xorg-libx11", "xorg-libxext",
            "dbus", "openssl", "ca-certificates", "certifi",
            "fontconfig", "freetype", "font-ttf-dejavu",
            "fonts-conda-forge", "adwaita-icon-theme",
        ):
            self.assertIn(f"  - {package}", runtime)
        self.assertIn("conda-pack", builder)
        self.assertNotIn("conda-pack", runtime)
        builder_script = (root / "build-bundle.sh").read_text(encoding="utf-8")
        self.assertIn('<dir prefix="relative">../runtime/share/fonts</dir>', builder_script)
        self.assertIn('<cachedir prefix="relative">../cache/fontconfig</cachedir>', builder_script)

    def test_offline_smoke_test_is_available_without_network_controller(self):
        app = (Path(__file__).resolve().parents[3] / "MAIN/app/launcher/cin_main.py").read_text(encoding="utf-8")
        self.assertIn("--offline-smoke-test", app)
        self.assertIn("Lobby starts and navigates offline without requiring systemd network control.", app)

    def test_bundle_mode_ignores_external_home_and_xdg_locations(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "chosen CIN directory"
            home = Path(tmp) / "host-home"
            env = os.environ.copy()
            env.update({
                "HOME": str(home),
                "XDG_CONFIG_HOME": str(home / ".config"),
                "XDG_DATA_HOME": str(home / ".local/share"),
                "XDG_CACHE_HOME": str(home / ".cache"),
                "CIN_BUNDLE_ROOT": str(root),
                "PYTHONNOUSERSITE": "1",
            })
            script = (
                "from MAIN.app.settings.deployment import engine; "
                "assert engine.APP_DIR == engine.BUNDLE_ROOT / 'application'; "
                "assert engine.CONFIG_DIR == engine.BUNDLE_ROOT / 'configuration'; "
                "assert engine.DATA_DIR == engine.BUNDLE_ROOT / 'data'; "
                "assert engine.TEMP_DIR == engine.BUNDLE_ROOT / 'cache' / 'tmp'; "
                "assert engine.CERTIFICATES_DIR == engine.BUNDLE_ROOT / 'certificates'; "
                "assert engine.STORAGE_DIR == engine.BUNDLE_ROOT / 'storage'; "
                "print('bundle-path-contract-ok')"
            )
            result = subprocess.run(
                [sys.executable, "-c", script],
                cwd=Path(__file__).resolve().parents[3],
                env=env, capture_output=True, text=True, check=True,
            )
            self.assertIn("bundle-path-contract-ok", result.stdout)
            self.assertFalse(home.exists(), "Bundle path resolution created host-home state")


    def test_bundle_font_lookup_runs_after_runtime_relocation(self):
        repo_root = Path(__file__).resolve().parents[3]
        workflow = (repo_root / ".github/workflows/cin-self-contained-bundle.yml").read_text(encoding="utf-8")
        relocation = workflow.index('str(root / "runtime/bin/conda-unpack")')
        font_lookup = workflow.index('str(fc_match), "-f", "%{file}", "DejaVu Sans"')
        marker = workflow.index('(root / "release/.runtime-relocated").touch()')
        self.assertLess(relocation, font_lookup)
        self.assertLess(relocation, marker)
        self.assertLess(marker, font_lookup)
if __name__ == "__main__":
    unittest.main()
