#!/bin/bash
# "No molestar": las notificaciones no salen (se guardan en el historial),
# salvo las críticas (batería muy baja), que pasan siempre.
#   nomolestar.sh on | off | toggle   → a mano (campana de la barra)
#   nomolestar.sh auto                → según la hora (al iniciar sesión)
# Horario automático: de 01:00 a 10:00 (temporizadores de systemd en
# systemd/user/nomolestar-*.timer)

NIVEL=50                      # las críticas tienen override_pause_level 60 (dunstrc)
DESDE=1; HASTA=10             # horas del horario automático

activar()    { dunstctl set-pause-level $NIVEL; }
desactivar() {
    dunstctl set-pause-level 0
    [ "$1" = "avisar" ] && notify-send -t 2500 "󰂚  No molestar desactivado" "Vuelves a recibir notificaciones"
}

case "$1" in
    on)     activar ;;
    off)    desactivar avisar ;;
    toggle) if [ "$(dunstctl get-pause-level)" -gt 0 ]; then desactivar avisar; else activar; fi ;;
    auto)   h=$((10#$(date +%H)))
            if [ "$h" -ge $DESDE ] && [ "$h" -lt $HASTA ]; then activar; fi ;;
esac
