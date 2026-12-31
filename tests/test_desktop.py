"""Run the desktop migration against disposable homes."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import tomllib
import unittest

DESKTOP = Path(__file__).resolve().parents[1] / "dotfiles/desktop"


class DesktopTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.home = Path(scratch.name)
        self.settings = self.home / ".local/state/noctalia/settings.toml"
        self.keys = self.home / ".config/umbriel/keybinds.toml"

    def apply(self):
        subprocess.run([sys.executable, "-I", "-B", DESKTOP / "activate.py"],
                       check=True, env={**os.environ, "HOME": str(self.home)})

    def test_fresh_home(self):
        self.apply()
        settings = tomllib.loads(self.settings.read_text())
        self.assertIn("eugene/jarvis", settings["plugins"]["enabled"])
        self.assertNotIn("account", settings["calendar"])
        update = tomllib.loads((self.home / ".config/noctalia/nixos-updates.toml").read_text())
        self.assertEqual(update["plugin_settings"]["dmopp/nixos-updates"]["flake_dir"],
                         str(self.home / "nixos-config"))
        self.assertTrue(Path(settings["wallpaper"]["default"]["path"]).is_file())
        self.assertIn("systemctl --user restart noctalia.service", self.keys.read_text())
        self.assertTrue((self.home / ".config/noctalia/jarvis-calendar.toml").is_file())

    def test_portable(self):
        subprocess.run([sys.executable, "-I", "-B", DESKTOP / "activate.py", "--portable"],
                       check=True, env={**os.environ, "HOME": str(self.home)})
        settings = tomllib.loads(self.settings.read_text())
        self.assertNotIn("eugene/jarvis", settings["plugins"]["enabled"])
        self.assertNotIn("account", settings["calendar"])
        self.assertNotIn("@home@", self.settings.read_text())
        self.assertTrue(Path(settings["wallpaper"]["default"]["path"]).is_file())
        self.assertNotIn("nvibrant", (self.keys.parent / "system.toml").read_text())
        self.assertFalse(tomllib.loads((self.keys.parent / "monitors.toml").read_text()))
        self.assertFalse((self.home / ".config/noctalia/nixos-updates.toml").exists())

    def test_portable_preferences(self):
        personal = DESKTOP.parent / "personal"
        dest = self.home / ".config"
        preserved = dest / "kitty/kitty.conf"
        preserved.parent.mkdir(parents=True)
        preserved.write_text("font_size 14")
        subprocess.run(["bash", personal / "seed-settings.sh", personal / "config", dest,
                        "--portable"], env={**os.environ, "HOME": str(self.home)}, check=True)
        self.assertEqual(preserved.read_text(), "font_size 14")
        self.assertTrue((dest / "kitty/themes/noctalia.conf").is_file())
        self.assertFalse((dest / "vesktop").exists())

    def test_existing_home(self):
        self.settings.parent.mkdir(parents=True)
        self.keys.parent.mkdir(parents=True)
        self.keys.write_text("# custom bindings")
        old = '''[plugins]
enabled = ["yuuto/arch-updater", "eugene/jarvis"]
[widget.updater]
type = "yuuto/arch-updater:widget"
[plugin_settings."eugene/jarvis"]
custom = "preserve"
'''
        self.settings.write_text(old)
        self.apply()
        result = self.settings.read_text()
        self.assertEqual(tomllib.loads(result)["plugins"]["enabled"],
                         ["dmopp/nixos-updates", "eugene/jarvis"])
        self.assertIn('type = "dmopp/nixos-updates:updates"', result)
        self.assertIn('custom = "preserve"', result)
        self.apply()
        self.assertEqual(result, self.settings.read_text())
        self.assertEqual(old, self.settings.with_suffix(".toml.before-whiteout").read_text())
        self.assertEqual("# custom bindings", self.keys.read_text())

    def test_preserve_symlink(self):
        self.settings.parent.mkdir(parents=True)
        self.settings.symlink_to("personal.toml")
        self.apply()
        self.assertEqual(self.settings.readlink(), Path("personal.toml"))
        self.assertFalse(self.settings.exists())


if __name__ == "__main__":
    unittest.main()
