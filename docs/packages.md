# Workstation software

The [package inventory](../packages/pacman.tsv) records every explicitly installed or foreign pacman package on Whiteout on 30 December 2026. There were 281 explicit installs and 45 foreign packages, with 36 in both sets. "Foreign" means absent from the configured pacman repositories. It includes locally rebuilt and retired distribution packages as well as AUR builds.

Use the inventory to look up what happened to an Arch package. The [NixOS module](../modules/packages.nix) and other flake modules select the software. [flake.lock](../flake.lock) pins the Nixpkgs revision. The Arch versions are a reference snapshot.

| Inventory entry | Rows | Meaning |
| --- | ---: | --- |
| `package` | 139 | Nixpkgs application, utility or font. Versions can differ. |
| `module` | 82 | A system service, hardware module, desktop setting, toolchain or Home Manager handles this functionality. Related libraries can be bundled together. |
| `substitute` | 7 | A different edition, version or implementation provides a similar function. |
| `distribution` | 48 | Arch-specific tools, redundant kernels, inactive login managers or distribution-level changes. |
| `omitted` | 14 | No direct match found, or Nixpkgs marks the package insecure or broken. |

## Differences that affect everyday use

- GlobalProtect uses `gpclient`, `gpauth` and `openconnect`. The previous graphical client is absent.
- Nixpkgs supplies stable builds of several formerly Git-based programs. In particular the Umbriel session and its portal are managed together. Bambu Studio, Spotify, r2modman, ZapZap, DeepSeek Harness and YouTube Music Desktop can be older than their Arch versions.
- The Nix store is read-only. Tools that patch installed binaries in place, including some Spicetify workflows, may require a writable per-user copy. Existing logins, licenses and downloaded content belong to the user's home or external services.
- NixOS tracks system configurations as generations. Rolling back a generation does not recover documents or replace a backup of the shared home filesystem. The old Snapper schedules and boot-menu synchronization are absent.

## Desktop and login

The [desktop module](../modules/desktop.nix) starts the Noctalia greeter with Umbriel selected. The greeter accepts wallpaper and palette changes from Eugene's active desktop. The Noctalia shell runs as a user service. Press Super+Alt+R to restart it or Super+Alt+L to lock the session.

[Home Manager](../home/desktop.nix) installs writable defaults for missing files. On a reused home, it updates known copies of the old Umbriel input, startup and shortcut files and fixes the two Noctalia launchers. It also maps the Arch updater and keybind widgets to **NixOS Updates** and **Umbriel Keybinds** and adjusts the Zen dock entry. Each file it replaces keeps a sibling backup ending in `.before-whiteout`. The old Noctalia account settings stay in the home directory. Noctalia manages community plugins, so new widgets need network access on first use.

The AI UsageBar widget uses the [upstream 1.64.0 release](https://github.com/akitaonrails/ai-usagebar/releases/tag/v1.64.0), pinned to the checksum of the installed x86-64 package. Both `ai-usagebar` and `ai-usagebar-tui` are available. The AirPods widget still needs its compatible LibrePods daemon for device controls.

## Software left out

No direct equivalent was identified in the pinned package set for AnyPS5, endcord, hrdr, iCloud for Linux, Odysseus AI, OpenRGB's Scheduler Next plugin, Poketex, protonhax or the three .NET Core 3.1 packages. OpenRGB itself is included.

The pinned Nixpkgs marks Cheat Engine insecure and GTK 2 broken. Those packages, including 32-bit GTK 2, are omitted. Allowing unfree applications does not disable those checks.

## Development

| Tool | Configuration |
| --- | --- |
| .NET | SDKs 11 and 9 and ASP.NET Core runtime 10 share a single `DOTNET_ROOT`. Projects pinned to an exact SDK patch may require an adjustment to `global.json`. |
| Java | Java 8 is the default as on CachyOS. Select Java 21 for a project through `$JAVA_21_HOME`. |
| CUDA | The toolkit and host compiler come from the same Nixpkgs CUDA set. `CUDA_PATH`, `CUDA_HOME` and a compatibility symlink at `/opt/cuda` point to that toolkit. An existing directory at that path is left alone. |
| Python | The system interpreter includes the previously selected libraries and pip. Use a virtual environment for project dependencies. |
| Rust | Packaged Rust, Cargo, Clippy, rustfmt and rust-analyzer are available on first login. Old rustup toolchains in a reused home remain user-managed. |
| Node | Node 22 replaces Node 20. npm, pnpm and Yarn are included. |

To check the toolchains after booting the installed system, run these commands in a new terminal.

```sh
dotnet --list-sdks
dotnet --list-runtimes
java -version
"$JAVA_21_HOME/bin/java" -version
nvcc --version
nvidia-smi
python3 -c 'import defusedxml, httpx, packaging, PyQt5, reportlab'
cargo --version
node --version
```
