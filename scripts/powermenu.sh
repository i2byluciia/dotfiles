#!/bin/bash
# Menú de energía vertical con iconos, pegado al lateral derecho (rofi).
# Cerrar sesión, reiniciar y apagar piden confirmación.

#          Bloquear     Suspender    Cerrar sesión Reiniciar    Apagar
iconos=( "󰌾" "󰤄" "󰍃" "󰜉" "󰐥" )

# Tarjeta estrecha en el borde derecho, solo iconos grandes
TEMA='
window   { location: east; anchor: east; x-offset: -12px; width: 68px; }
mainbox  { padding: 8px; children: [ listview ]; }
listview { lines: 5; spacing: 6px; }
element  { padding: 12px 0; border-radius: 6px; spacing: 0; children: [ element-text ]; }
element-text { horizontal-align: 0.5; font: "JetBrainsMono Nerd Font 18"; }
element selected { border: 0; }
'

elegido=$(printf '%s\n' "${iconos[@]}" | rofi -dmenu -i -no-custom -format i -theme-str "$TEMA")

confirmar() {
    resp=$(printf '\uf00c  Sí\n\uf00d  No\n' | rofi -dmenu -i -no-custom -format i -p "$1" -mesg "<b>¿$1?</b>" \
        -theme-str 'window { width: 260px; } mainbox { children: [ message, listview ]; } listview { lines: 2; } message { horizontal-align: 0.5; }')
    [ "$resp" = "0" ]
}

case "$elegido" in
    # xss-lock (i3/config) se encarga de bloquear, también al suspender
    0) loginctl lock-session ;;
    1) systemctl suspend ;;
    2) confirmar "Cerrar sesión" && i3-msg exit ;;
    3) confirmar "Reiniciar" && systemctl reboot ;;
    4) confirmar "Apagar" && systemctl poweroff ;;
esac
