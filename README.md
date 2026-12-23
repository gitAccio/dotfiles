# I miei dotfiles: CachyOS + Mango + vibepanel

Desktop leggero basato sul compositor Mango, con vibepanel modificato
per avere un pannello separato per ogni funzione.

## Cosa c'e'
- `config/`: Mango, vibepanel, hyprlock, fuzzel e la vecchia mangobar
  (vibepanel usa ancora i suoi temi)
- `patches/`: modifiche a vibepanel (base: `ad0badd83b54de648d130b0fdb4aa92d6972cd36`)
- `bin/`: script di supporto
- `packages.txt`, `VERSIONS.md`: dipendenze e versioni

## Pannelli aggiunti
`quick_settings-` wifi, bluetooth, vpn, audio, luce, sessione.
Il Wi-Fi mostra il nome della rete, IP, download e upload.

    vibepanel popover toggle quick_settings-audio

## Installazione
Serve CachyOS (o Arch) con `paru`.

    git clone <URL-del-repository> dotfiles
    cd dotfiles && ./install.sh

Le configurazioni esistenti vengono spostate in `~/.config-backup-*`.
Sfondi e font non sono inclusi (font: ShureTechMono Nerd Font).
Controlla poi le regole dei monitor nella config di Mango.

## Aggiornare
Rilancia `crea-dotfiles.sh`, poi `git add -A && git commit && git push`.

## Crediti
[vibepanel](https://github.com/prankstr/vibepanel), licenza MIT.
