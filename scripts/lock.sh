#!/bin/bash
# Bloquear pantalla. Lo usa xss-lock (i3/config): al suspender, tras 5 min
# sin actividad y con ⌘+Esc o "Bloquear" del menú de energía.
#
# - Con betterlockscreen instalado: wallpaper difuminado, hora y anillo morado
# - Si no: i3lock con una imagen difuminada que dice que está bloqueado

# Batería: icono según el nivel (y rayo si está cargando)
bateria() {
    local b=/sys/class/power_supply/BAT0 n estado iconos
    [ -r "$b/capacity" ] || return
    n=$(cat "$b/capacity"); estado=$(cat "$b/status")
    iconos=(󰂎 󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹)
    if [ "$estado" = "Charging" ]; then
        printf '󰂄 %s%%%%' "$n"
    else
        printf '%s %s%%%%' "${iconos[$((n / 10))]}" "$n"
    fi
}

# Canción que suena (Spotify u otro), o el texto normal
saludo() {
    local t a
    if [ "$(playerctl --player=spotify,%any status 2>/dev/null)" = "Playing" ]; then
        t=$(playerctl --player=spotify,%any metadata title 2>/dev/null)
        a=$(playerctl --player=spotify,%any metadata artist 2>/dev/null)
        [ "${#t}" -gt 32 ] && t="${t:0:31}…"
        [ "${#a}" -gt 20 ] && a="${a:0:19}…"
        printf '󰎆  %s · %s' "$t" "$a"
    else
        printf 'Escribe tu contraseña...'
    fi
}

if command -v betterlockscreen >/dev/null; then
    # Debajo de la hora: fecha + batería · canción (o "Escribe tu contraseña...")
    # (los % de la batería van dobles: la fecha pasa por strftime)
    FUENTE="JetBrainsMono Nerd Font"
    exec betterlockscreen -l blur -- \
        --date-str "%A %d de %B    $(bateria)" \
        --date-pos "ix-265:iy+16" --date-align 1 \
        --date-font "$FUENTE" --date-size 14 --date-color "d6d6d6ff" \
        --greeter-text "$(saludo)" \
        --greeter-pos "ix-265:iy+44" --greeter-color "a79ddaff" \
        --layout-pos "ix-265:iy+66"
fi

WALL="$HOME/.dotfiles/wallpaper/luna.jpg"
IMG="$HOME/.cache/lock-i3lock.png"
FONT="/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Bold.ttf"

# Generar la imagen una vez (o si cambia el wallpaper o la resolución)
RES=$(xrandr | awk '/\*/ {print $1; exit}')
if [ ! -f "$IMG" ] || [ "$WALL" -nt "$IMG" ] || [ "$(magick identify -format '%wx%h' "$IMG" 2>/dev/null)" != "$RES" ]; then
    magick "$WALL" -resize "${RES}^" -gravity center -extent "$RES" \
        -blur 0x12 -fill '#2B2B2B' -colorize 60% \
        -font "$FONT" -fill white -gravity center \
        -pointsize 34 -annotate +0-190 '󰌾  Pantalla bloqueada' \
        -pointsize 18 -fill '#A79DDA' -annotate +0-140 'Escribe tu contraseña y pulsa Enter' \
        "$IMG"
fi

exec i3lock --nofork -c 2B2B2B -i "$IMG"
