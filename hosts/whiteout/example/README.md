This directory is the public default for the `machine` input. It deliberately contains no real disk layout. The Whiteout rebuild helper supplies a local directory with `layout.json` and `printer.json` at build time. Those files contain hardware identifiers. Keep credentials elsewhere because Nix inputs enter the store.

For the AirPlay 2 stereo bridge, the local machine directory also accepts an optional `homepods.json`. Set `interface` to the Wi-Fi interface name and `macs` to a JSON array of the speakers' Wi-Fi MAC addresses from `ip neigh`. The firewall accepts AirPlay timing requests on bound UDP ports from those addresses. Omit the file to skip these rules.

Use the desktop module on a different machine. It leaves your disks, bootloader and graphics drivers under your own NixOS configuration.
