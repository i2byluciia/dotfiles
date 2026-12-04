#!/bin/bash
# Segunda pantalla (⌘+P, como en Windows): elegir cómo usar el monitor externo.
#   pantallas.sh          → menú
#   pantallas.sh aplicar  → recolocar barra y fondo (lo usa autorandr al enchufar)
# Lo que elijas se guarda con autorandr: la próxima vez que conectes esa
# misma pantalla se pondrá igual automáticamente.

INTERNA=eDP-1

recolocar() {
    sleep 1
    feh --bg-fill "$HOME/.dotfiles/wallpaper/luna.jpg"
    "$HOME/.config/polybar/launch.sh" >/dev/null 2>&1 &
}

if [ "$1" = "aplicar" ]; then
    recolocar; exit 0
fi

EXTERNA=$(xrandr --query | awk -v i="$INTERNA" '$2=="connected" && $1!=i {print $1; exit}')
if [ -z "$EXTERNA" ]; then
    notify-send -t 3000 -h string:x-dunst-stack-tag:pantallas "󰍹  No hay otra pantalla" \
        "Conecta el monitor (Thunderbolt / Mini DisplayPort) y vuelve a pulsar ⌘+P"
    exit 0
fi

opciones=(
    "󰍺  Extender a la derecha"
    "󰍺  Extender a la izquierda"
    "󰍺  Extender encima"
    "󰍹  Duplicar (lo mismo en las dos)"
    "󰍹  Solo la pantalla externa"
    "󰌢  Solo el portátil"
    "󰒓  Más ajustes (arandr)…"
)
i=$(printf '%s\n' "${opciones[@]}" | rofi -dmenu -i -no-custom -format i \
    -p "󰍺  Pantallas" -mesg "Conectada: <b>$EXTERNA</b>" \
    -theme-str 'window { width: 420px; } listview { lines: 7; }')
[ -z "$i" ] && exit 0

case "$i" in
    0) xrandr --output "$INTERNA" --auto --primary --output "$EXTERNA" --auto --right-of "$INTERNA"; perfil=derecha ;;
    1) xrandr --output "$INTERNA" --auto --primary --output "$EXTERNA" --auto --left-of "$INTERNA"; perfil=izquierda ;;
    2) xrandr --output "$INTERNA" --auto --primary --output "$EXTERNA" --auto --above "$INTERNA"; perfil=encima ;;
    3) xrandr --output "$INTERNA" --auto --primary --output "$EXTERNA" --auto --same-as "$INTERNA" --scale-from 1440x900; perfil=duplicar ;;
    4) xrandr --output "$EXTERNA" --auto --primary --output "$INTERNA" --off; perfil=externa ;;
    5) xrandr --output "$INTERNA" --auto --primary --output "$EXTERNA" --off; perfil=portatil ;;
    6) exec arandr ;;
esac

# Recordar la elección para esta pantalla (autorandr) y recolocar barra y fondo
command -v autorandr >/dev/null && autorandr --save "$perfil-$EXTERNA" --force >/dev/null 2>&1
recolocar
notify-send -t 2500 -h string:x-dunst-stack-tag:pantallas "󰍺  Pantallas" "${opciones[$i]:3}"
