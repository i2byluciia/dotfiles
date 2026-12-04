#!/bin/bash
# Bloquear pantalla. Lo usa xss-lock (i3/config): al suspender, tras 5 min
# sin actividad y con ⌘+Esc o "Bloquear" del menú de energía.
#
# - Con betterlockscreen instalado: wallpaper difuminado, hora y anillo morado
# - Si no: i3lock con una imagen difuminada que dice que está bloqueado

if command -v betterlockscreen >/dev/null; then
    exec betterlockscreen -l blur
fi

WALL="$HOME/.dotfiles/wallpaper/frieren.png"
IMG="$HOME/.cache/lock-i3lock.png"
FONT="/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Bold.ttf"

# Generar la imagen una vez (o si cambia el wallpaper o la resolución)
RES=$(xrandr | awk '/\*/ {print $1; exit}')
if [ ! -f "$IMG" ] || [ "$WALL" -nt "$IMG" ] || [ "$(magick identify -format '%wx%h' "$IMG" 2>/dev/null)" != "$RES" ]; then
    magick "$WALL" -resize "${RES}^" -gravity center -extent "$RES" \
        -blur 0x12 -fill '#1A1A1A' -colorize 60% \
        -font "$FONT" -fill white -gravity center \
        -pointsize 34 -annotate +0-190 '󰌾  Pantalla bloqueada' \
        -pointsize 18 -fill '#CBA6F7' -annotate +0-140 'Escribe tu contraseña y pulsa Enter' \
        "$IMG"
fi

exec i3lock --nofork -c 1A1A1A -i "$IMG"
