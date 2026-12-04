#!/bin/bash
# Menú de energía con rofi (pide confirmación antes de acciones destructivas)

bloquear="󰌾  Bloquear"
suspender="󰤄  Suspender"
salir="󰍃  Cerrar sesión"
reiniciar="󰜉  Reiniciar"
apagar="󰐥  Apagar"

elegido=$(printf '%s\n' "$bloquear" "$suspender" "$salir" "$reiniciar" "$apagar" \
    | rofi -dmenu -i -p "Energía" -theme-str 'window {width: 300px;} listview {lines: 5;}')

confirmar() {
    resp=$(printf 'No\nSí\n' | rofi -dmenu -i -p "¿$1?" -theme-str 'window {width: 300px;} listview {lines: 2;}')
    [ "$resp" = "Sí" ]
}

case "$elegido" in
    # xss-lock (i3/config) se encarga de bloquear, también al suspender
    "$bloquear")   loginctl lock-session ;;
    "$suspender")  systemctl suspend ;;
    "$salir")      confirmar "Cerrar sesión" && i3-msg exit ;;
    "$reiniciar")  confirmar "Reiniciar" && systemctl reboot ;;
    "$apagar")     confirmar "Apagar" && systemctl poweroff ;;
esac
