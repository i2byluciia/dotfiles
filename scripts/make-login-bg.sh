#!/bin/bash
# Genera el fondo de la pantalla de inicio: wallpaper difuminado y oscurecido
# (igual que la pantalla de bloqueo). Uso: make-login-bg.sh [salida.png]
WALL="$HOME/.dotfiles/wallpaper/luna.jpg"
OUT="${1:-$HOME/.cache/login-bg.png}"
magick "$WALL" -resize '1920x1200^' -gravity center -extent 1920x1200 \
    -blur 0x14 -fill '#2B2B2B' -colorize 30% "$OUT"
