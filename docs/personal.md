# Shell and application preferences

[Home Manager](../home/personal.nix) installs Zsh, Oh My Zsh's Git plugin, Powerlevel10k, autosuggestions, syntax highlighting, fzf integration and the original shell shortcuts. The `fetch` command builds the existing local rendering changes against a pinned upstream archive. It shows NixOS and keeps the colored sections and rotating logo. The desktop session keeps NixOS's graphics and XDG paths. Bambu Studio gets its own WebKit workaround.

## Using the existing home

The workstation backs up conflicting Home Manager files with the suffix `.before-whiteout`. Managed files include the shell configuration, Powerlevel10k profile, XDG user directories, Git's XDG config, the local launchers for Bambu Studio, Beeper, fetch and Vesktop, and the ONLYOFFICE, Bambu Studio and Vesktop desktop entries. Documents continues to point to the home directory.

Before activation, the system moves the old Jarvis and HomePod startup links beside their unit files with the suffix `.wants.before-whiteout`. It only moves links pointing directly to the old local units. Home Manager installs the replacement links.

During activation, [the settings helper](../dotfiles/personal/seed-settings.sh) adds only missing application preferences. These stay writable for updates from the programs and Noctalia. It also handles two specific migrations with local backups.

- It replaces the two known, unchanged fetch and Fastfetch defaults that label the system as Arch or invoke Hyprland. Edited files are preserved.
- It changes the GitHub and Gist helper entries in `~/.gitconfig` only when they invoke the former `/usr/bin/gh` path. Git identity and other local settings stay in place.

Application state, chat data, login sessions, keys, editor history and project directories stay outside the repository. Old application data and locally installed proprietary programs depend on retaining the home directory. The shell loads Anaconda when available.

## Gaussian 16 and GaussView

[The Gaussian package](../packages/gaussian.nix) supplies launchers for the existing licensed installation in `~/Programs/Gaussian/{g16,gv}`. Keep the installation and its keys in your home directory. The launchers load the vendor profile and compatibility libraries for each process, leaving other applications' library paths and resource limits alone.

- Run `g16 < job.com > job.log` in the directory containing the input file. Check the end of the log for normal termination. Run `formchk job.chk job.fchk` if the job wrote a checkpoint.
- Start **GaussView 6** from the desktop menu, or run `gv job.log`, `gaussview` or `gview` in a new terminal. A running XWayland session provides the display.
- Run `gaussian-env` to enter a shell with the full vendor environment. Use `exit` to leave. For an existing workflow, run `gaussian-env bash my-workflow.sh`.
- Scratch defaults to `~/Programs/Gaussian/scratch`. Set `GAUSS_SCRDIR` to select another directory for a job. The launchers leave existing scratch files in place.

## Fresh accounts

The [settings templates](../dotfiles/personal/config) cover Kitty, Neovim with the LazyVim plugin lock file, Fastfetch, btop, Cava, Yazi, parts of the JetBrains preferences, ONLYOFFICE, Vesktop, Teams and YouTube Music Desktop. Neovim downloads missing plugins when first opened. Third-party IDE themes need the corresponding plugin.

The [Spotify launcher](../packages/spotify.nix) applies Spicetify on first launch and after package changes. It keeps the executable and writable UI in `$XDG_DATA_HOME/whiteout/spotify` (normally `~/.local/share/whiteout/spotify`). Noctalia can reapply the palette there. A new account starts with the Comfy palette and CSS. An existing account keeps its selected theme, including any local theme script. If setup fails, the launcher falls back to stock Spotify. Run `spotify` in a terminal to see the error.

## Flathub applications

The user service checks for Proton VPN, Caprine and Zoom at login. It skips installed copies from either installation scope. New downloads go into the user profile so no administrator password is needed. If Flathub is unavailable, the service retries after five minutes, up to five attempts per hour. Other applications can start while downloads finish.

```sh
flatpak list --app
journalctl --user -u whiteout-flatpaks.service -b
systemctl --user restart whiteout-flatpaks.service
```

Remove an app from [the application list](../dotfiles/personal/flatpaks.sh) before uninstalling it permanently. Use `flatpak update --user` to update the installed Flatpaks.
