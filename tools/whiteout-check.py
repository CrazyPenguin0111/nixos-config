"""Local, read-only checks to run in Eugene's Umbriel session."""
import json
from pathlib import Path
import subprocess
import sys

layout = json.loads(Path(sys.argv[1]).read_text())
failures = []


def check(label, action):
    try:
        if not action():
            raise RuntimeError("unexpected result")
    except (OSError, RuntimeError, subprocess.SubprocessError) as exc:
        failures.append(label)
        print(f"CHECK  {label} ({exc})")
    else:
        print(f"OK     {label}")


def output(*args):
    return subprocess.check_output(args, text=True, timeout=60).strip()


def active(unit, user=False):
    return output("systemctl", *(["--user"] if user else []), "is-active", unit) == "active"


def mounted(path, key):
    return output("findmnt", "-nr", "-o", key, "--mountpoint", path)


def home():
    expected = {(Path("/dev/disk/by-partuuid") / part).resolve(strict=True).name
                for part in [*layout["home"]["members"], layout["home"]["extra"]]}
    btrfs = Path("/sys/fs/btrfs") / layout["home"]["uuid"]
    return (mounted("/home", "UUID") == layout["home"]["uuid"]
            and mounted("/home", "FSROOT") == "/"
            and {p.name for p in (btrfs / "devices").iterdir()} == expected
            and all((p / "missing").read_text().strip() == "0"
                    for p in (btrfs / "devinfo").iterdir()))


check("NixOS root", lambda: mounted("/", "UUID") == layout["root"]["uuid"]
      and mounted("/", "FSROOT") == "/" + layout["root"]["subvolume"])
check("EFI partition", lambda: mounted("/boot", "PARTUUID") == layout["boot"]["partuuid"])
check("512 GiB root partition", lambda: int(output("lsblk", "-bdnro", "SIZE",
      "/dev/disk/by-partuuid/" + layout["root"]["partuuid"])) == layout["root"]["targetBytes"])
check("Three home members on two drives", home)
check("Zstd zram swap", lambda: "/dev/zram0" in Path("/proc/swaps").read_text()
      and "[zstd]" in Path("/sys/block/zram0/comp_algorithm").read_text())
check("Home Manager", lambda: active("home-manager-eugene.service"))
check("NVIDIA", lambda: "5080" in output("nvidia-smi", "--query-gpu=name", "--format=csv,noheader"))
check("Umbriel session", lambda: bool(output("umbriel", "outputs")))
for unit in ["noctalia", "pipewire", "wireplumber", "noctalia-jarvis"]:
    check(unit, lambda: active(unit + ".service", user=True))
check("Jarvis speech models and runtime", lambda: bool(output("jarvis-check")))
check("Ollama", lambda: active("ollama.service"))
if failures:
    print("Review the items marked CHECK. See ~/nixos-config/README.md.")
sys.exit(bool(failures))
