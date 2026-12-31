"""Install mutable desktop defaults without copying the existing home into Nix."""

import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import tomllib

SOURCE = Path(__file__).resolve().parent
HOME = Path.home()
SW = Path("/run/current-system/sw/bin")

# Exact copies of the original Arch files can be upgraded safely. Customized
# files, symlinks, and previous backups are left alone.
PREVIOUS = {
    ".config/umbriel/input.toml": "c388746a61742db512aa0273b609938bee6a5204eca4894e16baeacfa493ef77",
    ".config/umbriel/keybinds.toml": "06f72abd835b584d650ed05cad6d21943d58b64f6033b61175d13cb992ffa26a",  # Original SHA-256, gitleaks:allow
    ".config/umbriel/system.toml": "33cfa3656d59dd2be0ff8268f54984de1298c3e7a4278ce34d3ae81868ce346b",
    ".local/bin/noctalia-screenshot": "8accf5a7d6508c8b53c60ed35eb684d52c4c26ba8dfd53b047843ed65e709328",
}


def replace_with_backup(dest, original, new):
    """Back up and atomically replace a known file or link in the same directory."""
    backup = dest.with_name(dest.name + ".before-whiteout")
    if os.path.lexists(backup):
        return
    with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
        staged = Path(tmp) / "new"
        if isinstance(new, Path):
            staged.symlink_to(new)
        else:
            staged.write_bytes(new)
        if isinstance(original, Path):
            if not dest.is_symlink() or dest.readlink() != original:
                return
            backup.symlink_to(original)
        else:
            if dest.is_symlink() or dest.read_bytes() != original:
                return
            with backup.open("xb") as f:
                f.write(original)
        staged.replace(dest)


def migrate_noctalia(path):
    # Account information stays in the home directory. Keep all text, formatting
    # and comments intact outside a few exact identifiers. Reject other changes
    # by comparing the full parsed result against the intended changes.
    if path.is_symlink() or not path.is_file():
        return
    old = path.read_bytes()
    try:
        expected = tomllib.loads(old.decode())
    except (tomllib.TOMLDecodeError, UnicodeError):
        print("Noctalia settings could not be parsed. Leaving them untouched.")
        return
    updated = old
    for previous, replacement in (
        ("yuuto/arch-updater:widget", "dmopp/nixos-updates:updates"),
        ("kenn/keybind-cheatsheet:keybinds", "soul/umbriel-keybinds:bar"),
    ):
        before, after = previous.split(":")[0], replacement.split(":")[0]
        enabled = expected.get("plugins", {}).get("enabled", [])
        if before in enabled and after not in enabled:
            enabled[enabled.index(before)] = after
            updated = updated.replace(json.dumps(before).encode(), json.dumps(after).encode())
        for widget in expected.get("widget", {}).values():
            if widget.get("type") == previous:
                widget["type"] = replacement
                updated = updated.replace(json.dumps(previous).encode(), json.dumps(replacement).encode())

    dock = expected.get("dock", {}).get("pinned", [])
    if dock == ["zen", "discord", "kitty"]:
        dock[0] = "zen-beta"
        updated = updated.replace(b'"zen", "discord", "kitty"', b'"zen-beta", "discord", "kitty"')
    if updated != old and tomllib.loads(updated.decode()) == expected:
        replace_with_backup(path, old, updated)


def activate():
    portable = "--portable" in sys.argv
    os.umask(0o077)
    if not portable:
        migrate_noctalia(HOME / ".local/state/noctalia/settings.toml")
    for name in (".config", ".local/state/noctalia", "Pictures/wallpapers"):
        for src in (SOURCE / name).rglob("*"):
            if not src.is_file():
                continue
            rel = src.relative_to(SOURCE)
            if portable and rel.name in {
                "jarvis-calendar.toml", "nixos-updates.toml", "umbriel-mimeapps.list"
            }:
                continue
            dest = HOME / rel
            if dest.is_symlink():
                continue
            if not dest.exists():
                dest.parent.mkdir(parents=True, exist_ok=True)
                content = src.read_bytes()
                if rel.suffix == ".toml":
                    # Home occurs inside quoted TOML strings. Escape it before substitution.
                    home = json.dumps(str(HOME), ensure_ascii=False)[1:-1].encode()
                    content = content.replace(b"@home@", home)
                if portable:
                    if rel.name == "monitors.toml":
                        content = b"# Use the connected monitors' defaults.\n"
                    elif rel.name == "system.toml":
                        content = b"".join(line for line in content.splitlines(True)
                                           if b"nvibrant" not in line and b"Samsung G9" not in line)
                    elif rel == Path(".local/state/noctalia/settings.toml"):
                        content = content.replace(b'    "eugene/jarvis"\n', b"")
                with dest.open("xb") as output:
                    output.write(content)
            elif not portable and str(rel) in PREVIOUS and dest.is_file():
                old = dest.read_bytes()
                if hashlib.sha256(old).hexdigest() == PREVIOUS[str(rel)]:
                    replace_with_backup(dest, old, src.read_bytes())

    marker = HOME / ".local/state/noctalia/.setup-complete"
    if not os.path.lexists(marker):
        marker.touch(exist_ok=False)
    # The preserved GTK stylesheet imports these files by relative name.
    theme = Path("share/themes/adw-gtk3-dark/gtk-4.0")
    for asset in ("assets", "gtk-dark.css", "libadwaita.css", "libadwaita-tweaks.css"):
        dest = HOME / ".config/gtk-4.0" / asset
        target = SW.parent / theme / asset
        if not os.path.lexists(dest):
            dest.symlink_to(target)
        elif dest.is_symlink():
            replace_with_backup(dest, Path("/usr") / theme / asset, target)

    launcher = HOME / ".local/bin/noctalia"
    screenshot = HOME / ".local/bin/noctalia-screenshot"
    if not os.path.lexists(launcher):
        launcher.parent.mkdir(parents=True, exist_ok=True)
        launcher.symlink_to(SW / "noctalia")
    elif launcher.is_symlink():
        replace_with_backup(launcher, Path("/usr/bin/noctalia"), SW / "noctalia")
    if screenshot.is_file() and not screenshot.is_symlink():
        old = screenshot.read_bytes()
        if hashlib.sha256(old).hexdigest() == PREVIOUS[".local/bin/noctalia-screenshot"]:
            replace_with_backup(screenshot, old, SW / "noctalia-screenshot")


if __name__ == "__main__":
    activate()
