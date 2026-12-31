# Leave NixOS's XDG and NVIDIA environment in place. The Bambu launcher
# carries its WebKit workaround separately so other apps keep acceleration.
export HYPRSHOT_DIR="$HOME/Pictures"
export WINAPPS_SRC_DIR="$HOME/.local/bin/winapps-src"
export PIPX_HOME="$HOME/.local/pipx"
export SUDO_EDITOR=nvim

if [[ -f "$HOME/anaconda3/etc/profile.d/conda.sh" ]]; then
  export CONDA_SHLVL=${CONDA_SHLVL:-0}
  source "$HOME/anaconda3/etc/profile.d/conda.sh"
  # Route activation, deactivation and package commands through the relocated
  # interpreter, even when Conda regenerates CONDA_EXE during activation.
  export CONDA_PYTHON_EXE="$HOME/anaconda3/bin/python"
  export CONDA_EXE="$CONDA_PYTHON_EXE" _CE_M=-m _CE_CONDA=conda
  __conda_exe() ( "$HOME/anaconda3/bin/python" -B -I -m conda "$@" )
  path+=("$HOME/anaconda3/bin")
fi

[[ ! -d "$HOME/.local/share/JetBrains/Toolbox/scripts" ]] || path+=("$HOME/.local/share/JetBrains/Toolbox/scripts")
[[ ! -f "$HOME/.p10k.zsh" ]] || source "$HOME/.p10k.zsh"
