#!/usr/bin/env bash
# Raccoglie le configurazioni in ~/dotfiles. Si puo' rilanciare per aggiornare.
set -euo pipefail

REPO="$HOME/dotfiles"
SRC="$HOME/vibepanel-wifi"
mkdir -p "$REPO/config" "$REPO/bin" "$REPO/patches"

for d in rsclip swayidle mango mangobar vibepanel hypr fuzzel waypaper flameshot satty; do
    [ -d "$HOME/.config/$d" ] || continue
    rm -rf "$REPO/config/$d"
    cp -rL "$HOME/.config/$d" "$REPO/config/$d"
    find "$REPO/config/$d" -name .git -prune -exec rm -rf {} +
done
[ -f "$HOME/.local/bin/shot-window" ] && cp "$HOME/.local/bin/shot-window" "$REPO/bin/"

# patch di vibepanel e versione da cui parte
git -C "$SRC" diff > "$REPO/patches/vibepanel-panels.patch"
BASE=$(git -C "$SRC" rev-parse HEAD)

# pacchetti: solo quelli davvero installati
PKGS="gtk4 gtk4-layer-shell libpulse networkmanager bluez upower rust git
fuzzel hyprlock hyprpicker grim slurp flameshot jq wl-clipboard cliphist
rsclip-bin awww waypaper swaybg swayidle qimgv brightnessctl xfce-polkit libnotify
$(pacman -Qq | grep -iE '^(mango|scenefx)' || true)"
: > "$REPO/packages.txt"
: > "$REPO/VERSIONS.md"
for p in $PKGS; do
    if v=$(pacman -Q "$p" 2>/dev/null); then
        echo "$p" >> "$REPO/packages.txt"
        echo "- $v" >> "$REPO/VERSIONS.md"
    fi
done

cat > "$REPO/install.sh" <<'EOF'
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
    { grep -rIl "@OLDHOME@" "$HOME/.config/$name" || true; } | xargs -r sed -i "s|@OLDHOME@|$HOME|g"
done
for f in bin/*; do
    [ -f "$f" ] && install -m755 "$f" "$HOME/.local/bin/"
done

src="$HOME/vibepanel-wifi"
if [ ! -d "$src" ]; then
    git clone https://github.com/prankstr/vibepanel "$src"
    git -C "$src" checkout @BASE@
    git -C "$src" apply "$PWD/patches/vibepanel-panels.patch"
fi
(cd "$src" && cargo build --release)
install -m755 "$src/target/release/vibepanel" "$HOME/.local/bin/vibepanel"
echo "Fatto. Backup in $backup. Riavvia la sessione."
EOF
sed -i "s|@OLDHOME@|$HOME|g; s|@BASE@|$BASE|g" "$REPO/install.sh"
chmod +x "$REPO/install.sh"

# il README si crea una volta sola, cosi' le tue modifiche restano
if [ ! -f "$REPO/README.md" ]; then
cat > "$REPO/README.md" <<EOF
# I miei dotfiles: CachyOS + Mango + vibepanel

Desktop leggero basato sul compositor Mango, con vibepanel modificato
per avere un pannello separato per ogni funzione.

## Cosa c'e'
- \`config/\`: Mango, vibepanel, hyprlock, fuzzel e la vecchia mangobar
  (vibepanel usa ancora i suoi temi)
- \`patches/\`: modifiche a vibepanel (base: \`$BASE\`)
- \`bin/\`: script di supporto
- \`packages.txt\`, \`VERSIONS.md\`: dipendenze e versioni

## Pannelli aggiunti
\`quick_settings-\` wifi, bluetooth, vpn, audio, luce, sessione.
Il Wi-Fi mostra il nome della rete, IP, download e upload.

    vibepanel popover toggle quick_settings-audio

## Installazione
Serve CachyOS (o Arch) con \`paru\`.

    git clone <URL-del-repository> dotfiles
    cd dotfiles && ./install.sh

Le configurazioni esistenti vengono spostate in \`~/.config-backup-*\`.
Sfondi e font non sono inclusi (font: ShureTechMono Nerd Font).
Controlla poi le regole dei monitor nella config di Mango.

## Aggiornare
Rilancia \`crea-dotfiles.sh\`, poi \`git add -A && git commit && git push\`.

## Crediti
[vibepanel](https://github.com/prankstr/vibepanel), licenza MIT.
EOF
fi
cp "$(readlink -f "$0")" "$REPO/crea-dotfiles.sh" 2>/dev/null || true

[ -d "$REPO/.git" ] || git -C "$REPO" init -q -b main
echo "Pronto in $REPO"
echo "Possibili dati riservati (controlla prima di pubblicare):"
grep -rniIE "api_?key|token|passw(or)?d|secret" "$REPO/config" || echo "nessuna corrispondenza"
