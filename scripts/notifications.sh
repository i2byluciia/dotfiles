#!/bin/bash
# Campanita de notificaciones para polybar (y atajos de i3)
#   notifications.sh          → icono + nº de notificaciones guardadas (polybar)
#   notifications.sh menu     → menú con todas las opciones (clic en la campana)
#   notifications.sh anterior → vuelve a mostrar la última notificación
#   notifications.sh cerrar   → cierra todas las que están en pantalla
#   notifications.sh nomolestar → activa/desactiva "No molestar"
#   notifications.sh borrar   → vacía el historial

case "$1" in
    menu)
        n=$(dunstctl count history 2>/dev/null || echo 0)
        if [ "$(dunstctl is-paused)" = "true" ]; then
            nm="  Desactivar No molestar"
        else
            nm="  Activar No molestar"
        fi
        opciones=(
            "  Ver la anterior ($n)"
            "  Vaciar historial"
            "  Cerrar las de pantalla"
            "$nm"
        )
        elegido=$(printf '%s\n' "${opciones[@]}" | rofi -dmenu -i -no-custom -format i \
            -p "" -theme-str '
                window   { location: north west; anchor: north west; x-offset: 12px; y-offset: 48px; width: 320px; }
                mainbox  { children: [ listview ]; }
                listview { lines: 4; }')
        case "$elegido" in
            0) dunstctl history-pop ;;
            1) dunstctl history-clear
               notify-send -t 1500 "  Historial vaciado" && sleep 1.6 && dunstctl history-clear ;;
            2) dunstctl close-all ;;
            3) "$0" nomolestar ;;
        esac ;;
    anterior)   dunstctl history-pop ;;
    cerrar)     dunstctl close-all ;;
    borrar)     dunstctl history-clear ;;
    nomolestar)
        dunstctl set-paused toggle
        if [ "$(dunstctl is-paused)" = "false" ]; then
            notify-send -t 2000 "󰂚  No molestar desactivado" "Vuelves a recibir notificaciones"
        fi ;;
    *)
        if [ "$(dunstctl is-paused 2>/dev/null)" = "true" ]; then
            # En pausa: campana tachada + las que esperan
            esperando=$(dunstctl count waiting 2>/dev/null || echo 0)
            if [ "$esperando" -gt 0 ]; then
                echo "%{F#8C8C8C}󰂛%{F-} $esperando"
            else
                echo "%{F#8C8C8C}󰂛%{F-}"
            fi
        else
            n=$(dunstctl count history 2>/dev/null || echo 0)
            if [ "$n" -gt 0 ]; then
                echo "%{F#A79DDA}󰂚%{F-} $n"
            else
                echo "%{F#8C8C8C}󰂜%{F-}"
            fi
        fi ;;
esac
