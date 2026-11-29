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
                "print(engine.KEY_PATH); print(engine.RECORD_PATH)"
            )
            result = subprocess.run(
                [sys.executable, "-c", script],
                cwd=Path(__file__).resolve().parents[3],
                env=env, capture_output=True, text=True, check=True,
            )
            paths = [Path(line) for line in result.stdout.splitlines()]
            self.assertEqual(len(paths), 6)
            for path in paths:
                self.assertTrue(path.is_relative_to(root), f"{path} escaped {root}")


if __name__ == "__main__":
    unittest.main()
