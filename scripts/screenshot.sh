#!/bin/bash
# Capturas de pantalla: se guardan en ~/Imágenes/Capturas y se copian al portapapeles
#   screenshot.sh pantalla → pantalla entera   (⌘ + Ctrl + S)
#   screenshot.sh ventana  → ventana activa    (⌘ + Ctrl + Shift + S)
#   (⌘ + Shift + S sigue siendo flameshot: elegir zona y dibujar encima)

DIR="$HOME/Imágenes/Capturas"
mkdir -p "$DIR"
FILE="$DIR/captura-$(date +%Y-%m-%d_%H-%M-%S).png"

case "$1" in
    ventana) maim -u -i "$(xdotool getactivewindow)" "$FILE" ;;
    *)       maim -u "$FILE" ;;
esac || exit 1

xclip -selection clipboard -t image/png -i "$FILE"
notify-send -i "$FILE" -h string:x-dunst-stack-tag:captura \
    "Captura guardada" "Copiada al portapapeles\n<small>$(basename "$FILE")</small>"
