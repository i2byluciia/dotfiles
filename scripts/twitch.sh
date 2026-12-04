#!/bin/bash
# Twitch ligero (⌘+T): el directo en mpv (vídeo por la gráfica) + chat en Chatterino
#   twitch.sh          → pregunta el canal (recuerda los últimos)
#   twitch.sh <canal>  → abre ese canal directamente
# Calidad: 720p60 si existe (va fluido en este portátil); si no, la mejor.

HIST="${XDG_DATA_HOME:-$HOME/.local/share}/twitch-canales"
touch "$HIST"

canal="$1"
if [ -z "$canal" ]; then
    canal=$(rofi -dmenu -i -p "󰕃  Canal" -mesg "Escribe un canal o elige uno reciente" \
        -theme-str 'listview { lines: 6; }' < "$HIST")
fi
canal=$(printf '%s' "$canal" | sed 's#.*twitch.tv/##; s#[/?].*##' | tr -d ' ' | tr 'A-Z' 'a-z')
[ -z "$canal" ] && exit 0

# Guardar en el historial (el último arriba, máximo 20)
{ echo "$canal"; grep -vx "$canal" "$HIST"; } | head -20 > "$HIST.tmp" && mv "$HIST.tmp" "$HIST"

notify-send -t 3000 -h string:x-dunst-stack-tag:twitch "󰕃  Abriendo $canal" "Cargando el directo..."

# Chat
if command -v chatterino >/dev/null; then
    chatterino --channels "t:$canal" >/dev/null 2>&1 &
fi

# Directo
if ! streamlink --player mpv --title "{author} — {title}" \
        "https://twitch.tv/$canal" 720p60,720p,best >/dev/null 2>&1; then
    notify-send -h string:x-dunst-stack-tag:twitch "󰕃  $canal no está en directo" "O el nombre del canal no existe"
fi
