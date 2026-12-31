# Jarvis, Noctalia and Umbriel

The active Noctalia plugin is Eugene's local `eugene/jarvis` 1.9.0. [Home Manager](../home/jarvis.nix) starts its backend as `noctalia-jarvis.service` with the graphical session. It provides the CLI, desktop entries, PipeWire tools and the Linux dynamic loader and native libraries used by the dedicated Python 3.12.16 Conda environment. Noctalia supplies the widget and chat panel. The local calendar continues to use its existing vdir.

## Files to keep together

Back up the entire home, including hidden files, symlinks and their targets. In particular, keep the following directories.

- `~/.local/share/noctalia/plugins/jarvis` contains your plugin code, including the Python backend and Luau UI.
- `~/.local/share/noctalia-jarvis` contains the voice models, calendar and local helpers.
- `~/anaconda3/envs/jarvis` is the named Conda environment. Keep the Anaconda base at `~/anaconda3` with it. The original virtualenv is preserved for recovery. Jarvis on NixOS uses Conda independently of the old UV interpreter.
- `~/.local/state/noctalia`, `~/.config/noctalia`, `~/.config/umbriel` and the login keyring hold personal settings and account state.

The image relies on these local files. It does not contain a copy of private plugin code, voice models, your keyring, messages, chat history or account tokens.

## Conda

The service and CLI select `~/anaconda3/envs/jarvis/bin/python` automatically. You can also work in the environment from Zsh.

```sh
conda activate jarvis
python -c 'import sys; print(sys.executable)'
python -m pip check
conda deactivate
```

The old base launcher still references a previous home directory. The NixOS shell runs Conda through the base Python interpreter to accommodate the move. The base installation and other environments are left in place.

If the environment is missing, run `jarvis-setup` as Eugene with internet access, then `systemctl --user restart noctalia-jarvis`. The setup command uses the [explicit Linux Conda packages](../dotfiles/jarvis/conda-linux-64.lock) and [67 pinned Python requirements](../dotfiles/jarvis/requirements.txt). It can also repair missing Python packages in the existing environment. The [environment file](../dotfiles/jarvis/environment.yml) provides a conventional Conda recipe. The plugin and models still require your home backup.

## Diagnostics

```sh
whiteout-check
jarvis-check
jarvis runtime-status
systemctl --user status noctalia noctalia-jarvis
journalctl --user -b -u noctalia-jarvis -n 60
wpctl status
```

`jarvis-check` checks plugin files, voice models, Python imports, shared libraries and command availability without using the microphone or contacting accounts. If only Jarvis fails, verify the environment with `conda env list`, check the login keyring, then run `systemctl --user restart noctalia-jarvis`. For a missing widget, check that the local plugin is enabled and run `jarvis show`.

Ollama is a separate system service using the RTX 5080. Its migrated model files live under `/var/lib/whiteout-models`. Check `systemctl status ollama` and `ollama list` for local model issues. Private keys from the old Ollama service are excluded.
