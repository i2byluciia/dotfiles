#!/bin/bash
# Twitch ligero (⌘+T): vídeo en mpv (por la gráfica) + chat en Chatterino
#   twitch.sh            → pregunta el canal (recuerda los últimos) y luego:
#                          directo o uno de sus vídeos anteriores
#   twitch.sh <canal>    → menú de ese canal
#   twitch.sh <enlace>   → abre ese directo o vídeo (twitch.tv/videos/...)
# Calidad: 720p a 30 fps si existe (calienta menos el portátil); si no, 720p60 o la mejor.

HIST="${XDG_DATA_HOME:-$HOME/.local/share}/twitch-canales"
touch "$HIST"
aviso() { notify-send -t "${3:-4000}" -h string:x-dunst-stack-tag:twitch "󰕃  $1" "$2"; }

# Vídeo anterior: mpv con yt-dlp, se puede avanzar y retroceder (← →)
# (yt-dlp saca la dirección del vídeo y se la pasamos a mpv; dejar que mpv
#  lo cargue él solo falla con Twitch)
ver_video() {
    aviso "Abriendo vídeo" "Cargando..." 3000
    local info url titulo
    info=$(yt-dlp -f 'best[height<=720][fps<=30]/best[height<=720]/best' --print "%(title)s" --print "%(url)s" "$1" 2>/dev/null)
    titulo=$(sed -n 1p <<< "$info")
    url=$(sed -n 2p <<< "$info")
    if [ -z "$url" ]; then
        aviso "No se pudo abrir el vídeo" "Puede que sea solo para suscriptores o se haya borrado"
        return 1
    fi
    mpv --force-media-title="$titulo" "$url" >/dev/null 2>&1
}

# Directo: streamlink → mpv, y el chat en Chatterino
ver_directo() {
    aviso "Abriendo $1" "Cargando el directo..." 3000
    command -v chatterino >/dev/null && { chatterino --channels "t:$1" >/dev/null 2>&1 & }
    streamlink --player mpv --title "{author} — {title}" \
        "https://twitch.tv/$1" 720p,720p60,480p,best >/dev/null 2>&1 ||
        aviso "$1 no está en directo" "Mira sus vídeos anteriores con ⌘+T"
}

entrada="$1"
if [ -z "$entrada" ]; then
    entrada=$(rofi -dmenu -i -p "󰕃  Canal" -mesg "Escribe un canal, pega un enlace o elige uno reciente" \
        -theme-str 'listview { lines: 6; }' < "$HIST")
fi
entrada=$(printf '%s' "$entrada" | tr -d ' ')
[ -z "$entrada" ] && exit 0

# Enlace a un vídeo concreto
if [[ "$entrada" =~ /videos/([0-9]+) ]]; then
    ver_video "https://www.twitch.tv/videos/${BASH_REMATCH[1]}"
    exit
fi

canal=$(printf '%s' "$entrada" | sed 's#.*twitch.tv/##; s#[/?].*##' | tr 'A-Z' 'a-z')
{ echo "$canal"; grep -vx "$canal" "$HIST"; } | head -20 > "$HIST.tmp" && mv "$HIST.tmp" "$HIST"

# Menú: directo + últimos vídeos del canal
aviso "$canal" "Buscando sus vídeos..." 2500
mapfile -t videos < <(yt-dlp --flat-playlist --playlist-end 15 --print "%(id)s|%(title)s" \
    "https://www.twitch.tv/$canal/videos?filter=all&sort=time" 2>/dev/null)

opciones="󰐊  En directo"
for v in "${videos[@]}"; do
    titulo="${v#*|}"
    [ "${#titulo}" -gt 60 ] && titulo="${titulo:0:59}…"
    opciones+=$'\n'"󰕧  $titulo"
done

i=$(printf '%s\n' "$opciones" | rofi -dmenu -i -no-custom -format i -p "󰕃  $canal" \
    -mesg "Directo o vídeos anteriores (${#videos[@]})" -theme-str 'window { width: 640px; } listview { lines: 10; }')
[ -z "$i" ] && exit 0

if [ "$i" = "0" ]; then
    ver_directo "$canal"
else
    id="${videos[$((i-1))]%%|*}"
    id="${id#v}"
    ver_video "https://www.twitch.tv/videos/$id"
fi
