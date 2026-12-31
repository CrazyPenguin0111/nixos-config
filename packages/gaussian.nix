# Resolve the licensed installation at run time. Never copy it into the store.
{
  lib,
  runCommand,
  writeShellScript,
  coreutils,
  which,
  libGLU,
  libice,
  libsm,
  desktop-file-utils,
}:
let
  viewLibs = lib.makeLibraryPath [
    libGLU
    libice
    libsm
  ];
  launcher = writeShellScript "whiteout-gaussian-launcher" ''
    tool="''${0##*/}"
    export g16root="$HOME/Programs/Gaussian"
    export GAUSS_SCRDIR="''${GAUSS_SCRDIR:-$g16root/scratch}"
    if [[ ! -r "$g16root/g16/bsd/g16.profile" || ! -x "$g16root/g16/g16" ]]; then
      echo "Gaussian 16 is missing from $g16root/g16" >&2
      exit 1
    fi
    if [[ ! -d "$GAUSS_SCRDIR" ]]; then
      ${coreutils}/bin/mkdir -p -m 700 -- "$GAUSS_SCRDIR" || exit 1
    fi
    if [[ ! -w "$GAUSS_SCRDIR" || ! -x "$GAUSS_SCRDIR" ]]; then
      echo "Cannot write Gaussian scratch files in $GAUSS_SCRDIR" >&2
      exit 1
    fi

    # Keep the vendor profile, resource limits and Qt 4 libraries in this
    # process. Put the real tools first so gau-machine won't call this wrapper.
    unset LD_LIBRARY_PATH LD_LIBRARY64_PATH
    export NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so
    export NIX_LD_LIBRARY_PATH="${viewLibs}:/run/current-system/sw/share/nix-ld/lib"
    export PATH="$g16root/g16/bsd:$g16root/g16:${lib.makeBinPath [ coreutils which ]}:$PATH"
    source "$g16root/g16/bsd/g16.profile"

    case "$tool" in
      gv|gview|gaussview|scjobmangui)
        unset QT_QPA_PLATFORM_PLUGIN_PATH QML2_IMPORT_PATH
        script=gview.sh
        if [[ "$tool" == scjobmangui ]]; then script=scjobmangui.sh; fi
        exec "$GV_DIR/$script" "$@"
        ;;
      gaussian-env)
        if (( $# == 0 )); then exec "''${SHELL:-/bin/bash}"; fi
        exec "$@"
        ;;
      *) exec "$g16root/g16/$tool" "$@" ;;
    esac
  '';
in
runCommand "whiteout-gaussian" { nativeBuildInputs = [ desktop-file-utils ]; } ''
  mkdir -p "$out/bin" "$out/share/applications"
  for tool in g16 gv gaussview gview scjobmangui gaussian-env \
      c8616 chkchk copychk cubegen cubman demofc formchk freqchk freqmem \
      gau-cpp gau-fsplit gau-machine gauopt gauoptl gautraj gdrgen ghelp grate \
      ham506 mm newzmat pluck rdmat rwfdump solname testrt trajgen unfchk wrmat; do
    ln -s ${launcher} "$out/bin/$tool"
  done
  cat > "$out/share/applications/gaussview.desktop" <<EOF
  [Desktop Entry]
  Type=Application
  Name=GaussView 6
  Comment=View molecules and prepare Gaussian 16 calculations
  Exec=$out/bin/gaussview %F
  Icon=applications-science-chemistry
  Terminal=false
  Categories=Science;Chemistry;
  Keywords=Gaussian;G16;Molecule;
  EOF
  desktop-file-validate "$out/share/applications/gaussview.desktop"
''
