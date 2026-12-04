#!/bin/bash
# Brillo de pantalla y luz del teclado con notificación con barra (dunst)
# Uso: brightness.sh screen up|down
#      brightness.sh kbd    up|down

case "$1" in
    screen) DEV="acpi_video0";        PASO="5%";  TAG="brillo"
            ICONO="󰃠"; TITULO="Brillo" ;;
    kbd)    DEV="smc::kbd_backlight"; PASO="10%"; TAG="teclado"
            ICONO="󰌌"; TITULO="Luz del teclado" ;;
    *)      echo "Uso: $0 screen|kbd up|down"; exit 1 ;;
esac

case "$2" in
    up)   brightnessctl -q -d "$DEV" set "$PASO+" ;;
    # Pantalla: mínimo 1% para que nunca se quede totalmente negra
    down) if [ "$1" = screen ]; then
              brightnessctl -q -d "$DEV" -n1 set "$PASO-"
          else
              brightnessctl -q -d "$DEV" set "$PASO-"
          fi ;;
    *)    echo "Uso: $0 screen|kbd up|down"; exit 1 ;;
esac

actual=$(brightnessctl -d "$DEV" get)
max=$(brightnessctl -d "$DEV" max)
pct=$(( (actual * 100 + max / 2) / max ))

notify-send -t 1500 -h string:x-dunst-stack-tag:"$TAG" -h int:value:"$pct" "$ICONO  $TITULO: $pct%"
