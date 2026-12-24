#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

# paru installa sia dai repository sia da AUR
paru -S --needed - < packages.txt

backup="$HOME/.config-backup-$(date +%F_%H%M%S)"
mkdir -p "$backup" "$HOME/.config" "$HOME/.local/bin" "$HOME/Immagini"
for d in rsclip config/*; do
    name=$(basename "$d")
    [ -e "$HOME/.config/$name" ] && mv "$HOME/.config/$name" "$backup/"
    cp -r "$d" "$HOME/.config/$name"
    # percorsi assoluti del PC originale
    { grep -rIl "/home/accio" "$HOME/.config/$name" || true; } | xargs -r sed -i "s|/home/accio|$HOME|g"
done
for f in bin/*; do
    [ -f "$f" ] && install -m755 "$f" "$HOME/.local/bin/"
done

src="$HOME/vibepanel-wifi"
if [ ! -d "$src" ]; then
    git clone https://github.com/prankstr/vibepanel "$src"
    git -C "$src" checkout ad0badd83b54de648d130b0fdb4aa92d6972cd36
    git -C "$src" apply "$PWD/patches/vibepanel-panels.patch"
fi
(cd "$src" && cargo build --release)
install -m755 "$src/target/release/vibepanel" "$HOME/.local/bin/vibepanel"
echo "Fatto. Backup in $backup. Riavvia la sessione."
