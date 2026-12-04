#!/bin/bash

########################################
# Dotfiles installer — symlinks seguros
# Se puede ejecutar varias veces sin problema
########################################

set -e

# --------------------------------------------------
# Rutas
# --------------------------------------------------
DOTFILES="$HOME/.dotfiles"
BACKUP="$HOME/.dotfiles_backup"

echo "🔗 Aplicando dotfiles desde: $DOTFILES"

mkdir -p "$BACKUP" "$HOME/.config"

# --------------------------------------------------
# Función de enlace con backup
# --------------------------------------------------
link() {
    SRC="$1"
    DEST="$2"

    if [ ! -e "$SRC" ]; then
        echo "❌ No existe el origen: $SRC"
        return
    fi

    # Ya enlazado correctamente: no tocar
    if [ -L "$DEST" ] && [ "$(readlink "$DEST")" = "$SRC" ]; then
        echo "✔️  $DEST"
        return
    fi

    if [ -e "$DEST" ] || [ -L "$DEST" ]; then
        TS=$(date +"%Y%m%d-%H%M%S")
        echo "📦 Backup de $DEST"
        mv "$DEST" "$BACKUP/$(basename "$DEST").$TS"
    fi

    mkdir -p "$(dirname "$DEST")"
    echo "➡️  $DEST → $SRC"
    ln -sfn "$SRC" "$DEST"
}

# --------------------------------------------------
# Terminal y shell
# --------------------------------------------------
link "$DOTFILES/zsh/zshrc"                 "$HOME/.zshrc"
link "$DOTFILES/alacritty"                 "$HOME/.config/alacritty"
link "$DOTFILES/starship/starship.toml"    "$HOME/.config/starship.toml"
link "$DOTFILES/ranger"                    "$HOME/.config/ranger"
link "$DOTFILES/btop"                      "$HOME/.config/btop"
link "$DOTFILES/chrome/chrome-flags.conf"  "$HOME/.config/chrome-flags.conf"
link "$DOTFILES/mpv"                       "$HOME/.config/mpv"
link "$DOTFILES/qt6ct"                     "$HOME/.config/qt6ct"
link "$DOTFILES/fastfetch"                 "$HOME/.config/fastfetch"
link "$DOTFILES/spicetify/Themes/Dotfiles" "$HOME/.config/spicetify/Themes/Dotfiles"
link "$DOTFILES/vesktop/dotfiles.theme.css" "$HOME/.config/vesktop/themes/dotfiles.theme.css"
link "$DOTFILES/chatterino/Dotfiles.json" "$HOME/.local/share/chatterino/Themes/Dotfiles.json"
link "$DOTFILES/systemd/user/nomolestar-on.service" "$HOME/.config/systemd/user/nomolestar-on.service"
link "$DOTFILES/systemd/user/nomolestar-on.timer" "$HOME/.config/systemd/user/nomolestar-on.timer"
link "$DOTFILES/systemd/user/nomolestar-off.service" "$HOME/.config/systemd/user/nomolestar-off.service"
link "$DOTFILES/systemd/user/nomolestar-off.timer" "$HOME/.config/systemd/user/nomolestar-off.timer"
link "$DOTFILES/autorandr/postswitch"     "$HOME/.config/autorandr/postswitch"
link "$DOTFILES/x/xprofile"                "$HOME/.xprofile"
link "$DOTFILES/applications/crunchyroll.desktop" "$HOME/.local/share/applications/crunchyroll.desktop"
link "$DOTFILES/applications/whatsapp.desktop" "$HOME/.local/share/applications/whatsapp.desktop"

# --------------------------------------------------
# Escritorio
# --------------------------------------------------
link "$DOTFILES/i3"                        "$HOME/.config/i3"
link "$DOTFILES/picom/picom.conf"          "$HOME/.config/picom/picom.conf"
link "$DOTFILES/polybar"                   "$HOME/.config/polybar"
link "$DOTFILES/rofi"                      "$HOME/.config/rofi"
link "$DOTFILES/dunst"                     "$HOME/.config/dunst"
link "$DOTFILES/betterlockscreen"          "$HOME/.config/betterlockscreen"
link "$DOTFILES/thunar"                    "$HOME/.config/Thunar"

# --------------------------------------------------
# Tema GTK, iconos y cursor
# --------------------------------------------------
link "$DOTFILES/gtk/gtk-3.0/settings.ini"  "$HOME/.config/gtk-3.0/settings.ini"
link "$DOTFILES/gtk/gtk-3.0/gtk.css"       "$HOME/.config/gtk-3.0/gtk.css"
link "$DOTFILES/gtk/gtk-4.0/settings.ini"  "$HOME/.config/gtk-4.0/settings.ini"
link "$DOTFILES/gtk/gtkrc-2.0"             "$HOME/.gtkrc-2.0"
link "$DOTFILES/gtk/icons-default/index.theme" "$HOME/.icons/default/index.theme"

# --------------------------------------------------
# Final
# --------------------------------------------------
echo ""
echo "✅ Dotfiles enlazados correctamente."
echo "📦 Backups (si hubo) en: $BACKUP"
