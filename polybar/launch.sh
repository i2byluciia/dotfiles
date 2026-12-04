#!/bin/bash
# Lanza las "islas" de polybar (ver config.ini) en la pantalla principal.
# Las de la derecha y el reloj se colocan según el ancho de esa pantalla,
# así funcionan igual en el portátil (1440) que en un monitor externo.

# 1. Cerrar las que ya estén abiertas para no duplicarlas
killall -q polybar
while pgrep -u $UID -x polybar >/dev/null; do sleep 0.5; done

# 2. Pantalla principal y su ancho
linea=$(xrandr --query | grep " connected primary [0-9]")
[ -z "$linea" ] && linea=$(xrandr --query | grep " connected [0-9]" | head -1)
export MONITOR=$(awk '{print $1}' <<< "$linea")
ancho=$(grep -oE '[0-9]+x[0-9]+\+' <<< "$linea" | head -1 | cut -dx -f1)
ancho=${ancho:-1440}

# 3. Posiciones: energía pegada a la derecha, estado a su izquierda, reloj centrado
export X_ENERGIA=$((ancho - 52))
export X_DERECHA=$((ancho - 52 - 8 - 520))
export X_RELOJ=$(((ancho - 240) / 2))

# 4. Lanzar cada isla
for barra in izquierda musica reloj derecha energia; do
    polybar "$barra" &
done

echo "Polybar lanzada en $MONITOR ($ancho px)"
