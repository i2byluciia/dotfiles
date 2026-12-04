#!/bin/bash
# Bloquear pantalla. Lo usa xss-lock (i3/config): al suspender, tras 5 min
# sin actividad y con ⌘+Esc o "Bloquear" del menú de energía.
#
# Diseño en "tarjetas", como las islas del escritorio (abajo a la izquierda):
#   [ 21:30            󰁾 54% ]   [ ▣  Sonando ahora      ]
#   [ viernes 04 de dic...    ]   [ ▣  Canción / Artista ]
#   [ 󰌾 Escribe tu contraseña ]   [ ▣  Álbum              ]
# - La hora la dibuja i3lock (se actualiza sola); el resto se pinta en la
#   imagen al bloquear (fecha, batería y la canción que suene en ese momento).
# - La tarjeta de música solo aparece si hay algo sonando.
#
#   lock.sh            → bloquear
#   lock.sh vista      → solo generar la imagen (para ver el diseño)

FUENTE="JetBrainsMono Nerd Font"
TTF="/usr/share/fonts/TTF/JetBrainsMonoNerdFont"
JUGADOR="spotify,%any"
CACHE="$HOME/.cache/lock"
WALL="$HOME/.dotfiles/wallpaper/luna.jpg"
mkdir -p "$CACHE"
IMG="$CACHE/pantalla.png"

# ---------- Pantalla principal (las tarjetas van en ella) ----------
geo=$(xrandr --query | grep " connected primary" | grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+' | head -1)
[ -z "$geo" ] && geo=$(xrandr --query | grep " connected" | grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+' | head -1)
IFS='x+' read -r PW PH PX PY <<< "${geo:-1440x900+0+0}"
TOTAL=$(xdpyinfo 2>/dev/null | awk '/dimensions:/ {print $2}')
TOTAL=${TOTAL:-${PW}x${PH}}

# ---------- Fondo difuminado (el de betterlockscreen o uno propio) ----------
BASE="$HOME/.cache/betterlockscreen/current/wall_blur.png"
if [ ! -f "$BASE" ] || [ "$(magick identify -format '%wx%h' "$BASE" 2>/dev/null)" != "$TOTAL" ]; then
    BASE="$CACHE/fondo.png"
    if [ ! -f "$BASE" ] || [ "$WALL" -nt "$BASE" ] || [ "$(magick identify -format '%wx%h' "$BASE")" != "$TOTAL" ]; then
        magick "$WALL" -resize "${TOTAL}^" -gravity center -extent "$TOTAL" -blur 0x12 "$BASE"
    fi
fi

# ---------- Datos ----------
fecha=$(date +"%A %d de %B"); fecha="${fecha^}"

bat=""
if [ -r /sys/class/power_supply/BAT0/capacity ]; then
    n=$(cat /sys/class/power_supply/BAT0/capacity)
    iconos=(󰂎 󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹)
    if [ "$(cat /sys/class/power_supply/BAT0/status)" = "Charging" ]; then
        bat="󰂄 $n%"
    else
        bat="${iconos[$((n / 10))]} $n%"
    fi
fi

recortar() { local t="$1"; [ "${#t}" -gt "$2" ] && t="${t:0:$(($2 - 1))}…"; printf '%s' "$t"; }

sonando=""
if [ "$(playerctl --player=$JUGADOR status 2>/dev/null)" = "Playing" ]; then
    sonando=1
    titulo=$(recortar "$(playerctl --player=$JUGADOR metadata title 2>/dev/null)" 22)
    artista=$(recortar "$(playerctl --player=$JUGADOR metadata artist 2>/dev/null)" 26)
    album=$(recortar "$(playerctl --player=$JUGADOR metadata album 2>/dev/null)" 28)
    url=$(playerctl --player=$JUGADOR metadata mpris:artUrl 2>/dev/null)
    portada="$HOME/.cache/musica/portada-$(printf '%s' "$url" | md5sum | cut -c1-12).jpg"
    case "$url" in
        http*) [ -s "$portada" ] || { mkdir -p "${portada%/*}"; curl -sfL --max-time 3 "$url" -o "$portada"; } ;;
        file://*) portada="${url#file://}" ;;
        *) portada="" ;;
    esac
    [ -s "$portada" ] || portada=""
fi

# ---------- Geometría de las tarjetas ----------
M=40; H=170
RW=380                                   # tarjeta reloj
RX=$((PX + M)); RY=$((PY + PH - M - H))
MW=430                                   # tarjeta música
MX=$((RX + RW + 16)); MY=$RY
C=138                                    # carátula

tarjeta() {  # x y ancho alto → órdenes de dibujo de ImageMagick
    local x=$1 y=$2 w=$3 h=$4
    printf '%s\n' \
        -fill '#343434eb' -stroke '#514575' -strokewidth 2 \
        -draw "roundrectangle $x,$y $((x + w)),$((y + h)) 10,10" \
        -stroke none -fill '#a79dda' \
        -draw "roundrectangle $((x + 10)),$((y)) $((x + w - 10)),$((y + 3)) 1,1"
}

args=( "$BASE" )
mapfile -t t1 < <(tarjeta $RX $RY $RW $H); args+=( "${t1[@]}" )
args+=( -gravity NorthWest
        -font "$TTF-Regular.ttf" -pointsize 15 -fill '#d6d6d6' -annotate +$((RX + 26))+$((RY + 98)) "$fecha" )
[ -n "$bat" ] && args+=( -gravity NorthEast -font "$TTF-Medium.ttf" -pointsize 14 -fill '#a79dda'
        -annotate +$((${TOTAL%x*} - RX - RW + 24))+$((RY + 24)) "$bat" -gravity NorthWest )

if [ -n "$sonando" ]; then
    mapfile -t t2 < <(tarjeta $MX $MY $MW $H); args+=( "${t2[@]}" )
    tx=$((MX + 16 + C + 20))
    args+=( -font "$TTF-Regular.ttf" -pointsize 11 -fill '#8c8c8c' -annotate +$tx+$((MY + 26)) "󰎆  Sonando ahora"
            -font "$TTF-Bold.ttf"    -pointsize 18 -fill '#f5f1e8' -annotate +$tx+$((MY + 52)) "$titulo"
            -font "$TTF-Regular.ttf" -pointsize 14 -fill '#a79dda' -annotate +$tx+$((MY + 86)) "$artista"
            -font "$TTF-Regular.ttf" -pointsize 12 -fill '#8c8c8c' -annotate +$tx+$((MY + 114)) "$album" )
    if [ -n "$portada" ]; then
        # Carátula cuadrada con esquinas redondeadas
        magick "$portada" -resize "${C}x${C}^" -gravity center -extent "${C}x${C}" \
            \( +clone -alpha extract -fill black -colorize 100 -fill white \
               -draw "roundrectangle 0,0 $((C - 1)),$((C - 1)) 8,8" \) \
            -alpha off -compose CopyOpacity -composite "$CACHE/portada.png"
        args+=( "$CACHE/portada.png" -gravity NorthWest -geometry +$((MX + 16))+$((MY + 16)) -compose over -composite )
    fi
fi
magick "${args[@]}" "$IMG"

[ "$1" = "vista" ] && { echo "$IMG"; exit 0; }

# ---------- Bloquear (i3lock-color) ----------
T=00000000          # transparente: sin el círculo al escribir
exec i3lock --nofork -i "$IMG" --color 2b2b2bff \
    --ind-pos "$((RX + RW - 40)):$((RY + 40))" --radius 1 --ring-width 1 \
    --inside-color $T --ring-color $T --line-uses-inside --separator-color $T \
    --keyhl-color $T --bshl-color $T \
    --insidever-color $T --ringver-color $T --insidewrong-color $T --ringwrong-color $T \
    --clock --force-clock \
    --time-str "%H:%M" --time-font "$FUENTE:style=Bold" --time-size 52 --time-color f5f1e8ff \
    --time-pos "$((RX + 24)):$((RY + 80))" --time-align 1 \
    --date-str "" \
    --greeter-text "󰌾  Escribe tu contraseña…" --greeter-font "$FUENTE" --greeter-size 13 \
    --greeter-color 8c8c8cff --greeter-pos "$((RX + 26)):$((RY + 148))" --greeter-align 1 \
    --verif-text "Comprobando…" --verif-font "$FUENTE" --verif-size 13 --verif-color a79ddaff \
    --verif-pos "$((RX + RW - 24)):$((RY + 148))" --verif-align 2 \
    --wrong-text "Contraseña incorrecta" --wrong-font "$FUENTE" --wrong-size 13 --wrong-color e08a8aff \
    --wrong-pos "$((RX + RW - 24)):$((RY + 148))" --wrong-align 2 \
    --modif-font "$FUENTE" --modif-size 12 --modif-color e08a8aff \
    --modif-pos "$((RX + RW - 24)):$((RY + 124))" --modif-align 2 \
    --layout-pos "-100:-100" \
    --noinput-text "" \
    --pass-media-keys --pass-screen-keys --pass-volume-keys --pass-power-keys
