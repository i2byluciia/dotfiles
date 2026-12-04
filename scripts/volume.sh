#!/bin/bash
# Control de volumen con tope en 100% y notificación con barra (dunst)
# Uso: volume.sh up | down | mute | micmute

SINK="@DEFAULT_AUDIO_SINK@"
SOURCE="@DEFAULT_AUDIO_SOURCE@"
PASO="5%"

case "$1" in
    up)      wpctl set-mute "$SINK" 0; wpctl set-volume -l 1.0 "$SINK" "$PASO+" ;;
    down)    wpctl set-volume "$SINK" "$PASO-" ;;
    mute)    wpctl set-mute "$SINK" toggle ;;
    micmute) wpctl set-mute "$SOURCE" toggle
             if wpctl get-volume "$SOURCE" | grep -q MUTED; then
                 notify-send -t 1500 -h string:x-dunst-stack-tag:mic "󰍭  Micrófono silenciado"
             else
                 notify-send -t 1500 -h string:x-dunst-stack-tag:mic "󰍬  Micrófono activado"
             fi
             exit 0 ;;
    *)       echo "Uso: $0 up|down|mute|micmute"; exit 1 ;;
esac

# Notificación (se reemplaza a sí misma en vez de apilarse)
estado=$(wpctl get-volume "$SINK")
vol=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$estado")

if grep -q MUTED <<< "$estado"; then
    notify-send -t 1500 -h string:x-dunst-stack-tag:volumen -h int:value:0 "󰖁  Silenciado"
else
    if   [ "$vol" -ge 66 ]; then icono="󰕾"
    elif [ "$vol" -ge 33 ]; then icono="󰖀"
    else                         icono="󰕿"; fi
    notify-send -t 1500 -h string:x-dunst-stack-tag:volumen -h int:value:"$vol" "$icono  Volumen: $vol%"
fi
