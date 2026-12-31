# This runs in the user's session. Skipping existing apps keeps subsequent
# logins offline and leaves Flatpak version upgrades under the user's control.
set -euo pipefail
apps=(com.protonvpn.www com.sindresorhus.Caprine us.zoom.Zoom)
missing=()
for app in "${apps[@]}"; do
    if ! flatpak info --user "$app" >/dev/null 2>&1 &&
       ! flatpak info --system "$app" >/dev/null 2>&1; then
        missing+=("$app")
    fi
done
if (( ${#missing[@]} == 0 )); then exit 0; fi

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
result=0
for app in "${missing[@]}"; do
    flatpak install --user --noninteractive -y flathub "$app" || result=1
done
exit "$result"
