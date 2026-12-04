#!/bin/bash
# Música en la barra (Spotify o cualquier reproductor MPRIS) con playerctl
#   musica.sh barra    → texto para polybar (se queda escuchando cambios)
#   musica.sh tarjeta  → despliega la tarjeta con carátula y controles
#   musica.sh play|siguiente|anterior

P="playerctl --player=spotify,%any"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/musica"
mkdir -p "$CACHE"

recortar() {  # recortar "texto" largo
    local t="$1" n="$2"
    [ "${#t}" -gt "$n" ] && t="${t:0:$((n-1))}…"
    printf '%s' "$t"
}

barra() {
    # Escucha cambios de canción/estado; si no hay reproductor, reintenta
    while true; do
        # playerctl no dice nada si no hay reproductor: avisar antes de escuchar
        $P status >/dev/null 2>&1 || echo "%{F#8C8C8C}󰝛  Nada sonando%{F-}"
        $P --follow metadata --format '{{status}}|{{artist}}|{{title}}' 2>/dev/null |
        while IFS='|' read -r estado artista titulo; do
            if [ -z "$titulo" ]; then
                echo "%{F#8C8C8C}󰝛  Nada sonando%{F-}"
            elif [ "$estado" = "Playing" ]; then
                echo "%{F#A79DDA}󰎆%{F-}  $(recortar "$titulo" 17) %{F#8C8C8C}· $(recortar "$artista" 9)%{F-}"
            else
                echo "%{F#8C8C8C}󰏤%{F-}  %{F#8C8C8C}$(recortar "$titulo" 17) · $(recortar "$artista" 9)%{F-}"
            fi
        done
        echo "%{F#8C8C8C}󰝛  Nada sonando%{F-}"
        sleep 3
    done
}

portada() {  # descarga la carátula (Spotify da una URL https) y devuelve la ruta
    local url ruta
    url=$($P metadata mpris:artUrl 2>/dev/null)
    ruta="$CACHE/portada-$(printf '%s' "$url" | md5sum | cut -c1-12).jpg"
    case "$url" in
        http*) [ -s "$ruta" ] || curl -sfL --max-time 4 "$url" -o "$ruta" ;;
        file://*) ruta="${url#file://}" ;;
        *) ruta="" ;;
    esac
    [ -s "$ruta" ] && printf '%s' "$ruta"
}

tarjeta() {
    while true; do
        titulo=$($P metadata title 2>/dev/null)
        if [ -z "$titulo" ]; then
            notify-send -t 2000 "󰝛  Nada sonando" "Abre Spotify y dale al play"
            exit 0
        fi
        artista=$($P metadata artist 2>/dev/null)
        album=$($P metadata album 2>/dev/null)
        estado=$($P status 2>/dev/null)
        pos=$($P position --format '{{duration(position)}}' 2>/dev/null)
        dur=$($P metadata --format '{{duration(mpris:length)}}' 2>/dev/null)
        img=$(portada)
        esc() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' <<< "$1"; }

        [ "$estado" = "Playing" ] && pp="󰏤" || pp="󰐊"
        msg="<span size='large' weight='bold'>$(esc "$(recortar "$titulo" 30)")</span>
<span foreground='#A79DDA'>$(esc "$(recortar "$artista" 34)")</span>
<span foreground='#8C8C8C' size='small'>$(esc "$(recortar "$album" 30)")</span>

<span foreground='#8C8C8C' size='small'>$pos / $dur</span>"

        if [ -n "$img" ]; then
            fondo="background-image: url(\"$img\", both);"
        else
            fondo="background-color: #3D3D3D;"
        fi

        elegido=$(printf '󰒮\n%s\n󰒭\n' "$pp" | rofi -dmenu -no-custom -format i -selected-row 1 \
            -mesg "$msg" -theme-str "
            window   { location: north west; anchor: north west; x-offset: 318px; y-offset: 48px; width: 440px; }
            mainbox  { orientation: horizontal; padding: 14px; spacing: 16px; children: [ portada, derecha ]; }
            portada  { expand: false; width: 130px; border-radius: 6px; $fondo }
            derecha  { orientation: vertical; spacing: 10px; children: [ message, listview ]; }
            message  { background-color: transparent; padding: 0; expand: false; }
            listview { columns: 3; lines: 1; spacing: 8px; fixed-height: true; expand: false; }
            element  { padding: 4px 0; border-radius: 6px; children: [ element-text ]; }
            element normal.normal { background-color: @tarjeta-alta; }
            element-text { horizontal-align: 0.5; font: \"JetBrainsMono Nerd Font 16\"; }
            ")
        case "$elegido" in
            0) $P previous ;;
            1) $P play-pause ;;
            2) $P next ;;
            *) exit 0 ;;   # Esc o clic fuera: cerrar
        esac
        sleep 0.4
    done
}

case "$1" in
    barra)     barra ;;
    tarjeta)   tarjeta ;;
    play)      $P play-pause ;;
    siguiente) $P next ;;
    anterior)  $P previous ;;
esac
