#!/bin/bash

########################################
# Autostart — sesión gráfica (agnóstico)
########################################

set -e

run() {
    if ! pgrep -x "$1" > /dev/null; then
        "$@" &
    fi
}

# --------------------------------------------------
# Teclado: español, con los dos ⌥ Option como AltGr (como en Mac)
# Lo fija de forma permanente /etc/X11/xorg.conf.d/00-keyboard.conf
# (install-ricing); esto es solo un respaldo para esta sesión
# --------------------------------------------------
setxkbmap -model pc105 -layout es -option "" -option lv3:alt_switch &
xset r rate 300 50 &

# --------------------------------------------------
# Bloqueo automático: tras 5 min sin actividad se activa el
# "salvapantallas" y xss-lock (en i3/config) bloquea la pantalla
# --------------------------------------------------
xset s 300 5 &

# --------------------------------------------------
# NetworkManager
# --------------------------------------------------
run nm-applet

# --------------------------------------------------
# Bluetooth
# --------------------------------------------------
run blueman-applet

# --------------------------------------------------
# Pendrives y discos USB: se montan solos y avisan con una notificación
# --------------------------------------------------
command -v udiskie >/dev/null && run udiskie --automount --notify --no-tray

# --------------------------------------------------
# Historial del portapapeles (⌘+V)
# --------------------------------------------------
command -v clipmenud >/dev/null && { pgrep -f "bin/clipmenud" >/dev/null || "$HOME/.dotfiles/scripts/clipboard.sh" daemon & }

# --------------------------------------------------
# Música: tarjeta que entra desde la izquierda al cambiar de canción
# --------------------------------------------------
"$HOME/.dotfiles/scripts/musica-toast.py" >/dev/null 2>&1 &

# --------------------------------------------------
# "No molestar" automático si se inicia sesión entre la 01:00 y las 10:00
# --------------------------------------------------
"$HOME/.dotfiles/scripts/nomolestar.sh" auto &

# --------------------------------------------------
# Avisos de batería baja (15%) y crítica (5%)
# --------------------------------------------------
pgrep -f battery-alert.sh >/dev/null || "$HOME/.dotfiles/scripts/battery-alert.sh" &

echo "🚀 Autostart de sesión ejecutado"