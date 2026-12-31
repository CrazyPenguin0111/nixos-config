# nixos-config

My NixOS desktop runs [Umbriel](dotfiles/desktop/.config/umbriel) and [Noctalia](dotfiles/desktop/.local/state/noctalia/settings.toml) on Wayland. Home Manager sets up the shell, themes and launchers. The flake pins Nixpkgs, Home Manager, Catppuccin and Zen Browser.

**For another computer**, import the desktop module below. It uses your existing account, storage, bootloader and GPU configuration. **On Whiteout**, use the [workstation commands](#working-on-whiteout).

## Try the desktop on an existing NixOS installation

The example targets x86-64 Linux. Add this input inside the existing `inputs` block in your system flake.

```nix
desktop = {
  url = "github:CrazyPenguin0111/nixos-config";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Bind `desktop` in the arguments of `outputs`, for example `outputs = { self, nixpkgs, desktop, ... }:`. Add the following two entries to the `modules` list in your existing `nixpkgs.lib.nixosSystem`. Replace `alice` with an existing username and use the Home Manager state version appropriate to that account.

```nix
desktop.nixosModules.desktop
{
  whiteout.user = "alice";
  home-manager.users.alice.home.stateVersion = "26.11";
}
```

The module includes Home Manager and enables the Noctalia greeter. If you already use Home Manager, set `desktop.inputs.home-manager.follows = "home-manager";` in your inputs to share the same revision. Review any existing display manager settings first. This desktop uses recent Nixpkgs modules for Umbriel and Noctalia.

From your own system flake, replace `myhost` with your configuration name and build first. Save your work before switching because changing the greeter can end your graphical session.

```sh
nixos-rebuild build --flake .#myhost
sudo nixos-rebuild switch --flake .#myhost
```

Select **Umbriel** at login. The first activation seeds writable configuration files and wallpapers. Existing application settings are preserved. Community widgets can require downloads and their own account setup. The portable profile skips the Whiteout monitor modes, NVIDIA startup command, personal Jarvis calendar and machine-specific update settings.

| Shortcut | Action |
| --- | --- |
| Super + Enter | Open Kitty |
| Super + Space | Open the launcher |
| Super + E | Open Luciole |
| Super + B | Open Zen Browser |
| Super + Shift + / | Show shortcuts |
| Super + Alt + R | Restart Noctalia |

### Live Zen colors

Enable **Zen Browser** in Noctalia's community templates and keep Zen's appearance on **Auto**. After the template first adds its CSS imports, fully quit and reopen Zen once. Open windows and internal pages then pick up palette changes within about a second.

The [Zen package](packages/zen.nix) gives a [read-only AutoConfig script](packages/zen-noctalia.js) access to Gecko's stylesheet service. It checks only the Noctalia files imported by the current profile and applies validated dark and light colors to Zen's interface and internal pages. It skips troubleshooting mode and profiles without the imports.

## Working on Whiteout

`~/nixos-config` is the working copy. The [rebuild script](rebuild) builds the Git checkout as the logged-in user and requests sudo for activation. Git includes edits to tracked files. Stage new files before building. The previously installed copy under `/etc/nixos` is retained for recovery.

```sh
cd ~/nixos-config
nvim modules/packages.nix
whiteout-rebuild build
whiteout-rebuild
git diff
git add modules/packages.nix
git commit -m "Update desktop packages"
git push
```

To update package versions, run these commands in the checkout. Keep both state versions unchanged. The rebuild helper supplies the local machine input without saving that override in the lock file. Nix may print a warning about skipping that lock file write.

```sh
nix flake update
git diff -- flake.lock
whiteout-rebuild build && whiteout-rebuild
flatpak update --user
```

Commit `flake.lock` after testing. For a temporary switch, use `whiteout-rebuild test`. A previous generation can be selected in Limine. Restore any unwanted source changes in Git before rebuilding again.

### Restoring this workstation

Back up `~/.config/whiteout/host/` separately. This local directory contains the Whiteout disk layout, printer identifiers and optional HomePod Wi-Fi addresses. These are ordinary Nix inputs that enter the local store. Keep passwords and keys in their own credential stores. The old migration installer, real disk identifiers, private plugin data, licensed software and personal accounts are excluded from this repository.

On the original host, restore `layout.json`, `printer.json` and, for the stereo bridge, [`homepods.json`](hosts/whiteout/example/README.md) under that directory. Clone this repository to `~/nixos-config`. Run `./rebuild build` followed by `./rebuild`. Use the helper for local rebuilds, including after updating the lock file. The plain public flake only exports the workstation configuration when the local machine input is supplied. The portable module is available on every clone.

## Where settings live

| Area | Files |
| --- | --- |
| Desktop module and greeter | [profile](modules/profile.nix), [desktop](modules/desktop.nix) |
| Keybindings and session | [Umbriel](dotfiles/desktop/.config/umbriel), [Noctalia](dotfiles/desktop/.local/state/noctalia/settings.toml) |
| Applications, development and gaming | [packages](modules/packages.nix), [gaming](modules/gaming.nix), [media](modules/media.nix) |
| Zsh, Git and app preferences | [Home Manager](home/personal.nix), [Zsh initialization](dotfiles/personal/zsh-init.zsh), [templates](dotfiles/personal/config) |
| Machine-specific settings | [Whiteout](hosts/whiteout) |
| Gaussian, Flatpak and personal services | [personal settings](docs/personal.md), [Jarvis](docs/jarvis.md), [software notes](docs/packages.md) |

## Before sharing new changes

Use `nix flake check` to test fresh-home and migration behavior. Desktop templates are reviewed defaults. Inspect changes manually when copying settings back from an application. Keep calendar accounts, recent files, cloud IDs, sessions and credentials out of Git.

```sh
git diff --cached
./tools/check-staged
```

The check uses Git and Gitleaks. To run it on each commit in a new clone, install it with `install -m755 tools/check-staged .git/hooks/pre-commit` if you have no existing pre-commit hook.
