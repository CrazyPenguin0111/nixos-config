# Run during Home Manager activation with a directory of audited templates.
# Application settings remain ordinary, writable files. Noctalia can regenerate
# its palettes and application updates can change their own config formats.
set -euo pipefail
umask 077
source_dir=$1
destination=$2
mode=${3:-}
cd "$source_dir"

# The old defaults identify the computer as Arch and run Hyprland commands.
# Only migrate those two known versions. Preserve later edits and symlinks.
migrate_default() {
    local path="$destination/$1" expected="$2" digest
    if [[ -f "$path" && ! -L "$path" && ! -e "$path.before-whiteout" && ! -L "$path.before-whiteout" ]]; then
        digest=$(sha256sum < "$path")
        if [[ ${digest%% *} == "$expected" ]]; then
            cp -p -- "$path" "$path.before-whiteout"
            install -m600 -- "$1" "$path"
        fi
    fi
}
if [[ "$mode" != --portable ]]; then
    migrate_default fetch/config 2ff3e22ca52d64347bbd2006d52c453ddd284bf51b5792e2d0999d9dcaf42f30
    migrate_default fastfetch/config.jsonc 08fd7b25b99ee43b7abe40a3467d976c86f10d402a2fa1ff77b105c46c2a8d8f
fi

while IFS= read -r -d '' file; do
    if [[ "$mode" == --portable ]]; then
        case "$file" in
            ./kitty/*|./btop/*|./cava/*|./yazi/*|./fastfetch/*) ;;
            *) continue ;;
        esac
    fi
    target="$destination/${file#./}"
    if [[ -e "$target" || -L "$target" ]]; then continue; fi
    mkdir -p -- "$(dirname "$target")"
    # Write into a temporary file first so a session starting concurrently
    # cannot see partial JSON. Linking never replaces an existing file.
    tmp=$(mktemp -- "$target.XXXXXXXX")
    sed "s|@configHome@|$destination|g" "$file" > "$tmp"
    if ! ln -- "$tmp" "$target"; then
        if [[ ! -e "$target" && ! -L "$target" ]]; then
            rm -f -- "$tmp"
            exit 1
        fi
    fi
    rm -f -- "$tmp"
done < <(find . -type f -print0)

if [[ "$mode" == --portable ]]; then exit 0; fi

# Preserve the account's identity and local preferences. Only the two old
# credential helper entries that reference Arch's /usr/bin/gh need changing.
gitfile="$HOME/.gitconfig"
if [[ -f "$gitfile" && ! -L "$gitfile" ]]; then
    for host in github.com gist.github.com; do
        key="credential.https://$host.helper"
        old='!/usr/bin/gh auth git-credential'
        if git config --file "$gitfile" --fixed-value --get-all "$key" "$old" >/dev/null; then
            if [[ ! -e "$gitfile.before-whiteout" && ! -L "$gitfile.before-whiteout" ]]; then
                cp -p -- "$gitfile" "$gitfile.before-whiteout"
            fi
            git config --file "$gitfile" --fixed-value --replace-all "$key" '!gh auth git-credential' "$old"
        fi
    done
fi
