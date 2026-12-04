#!/bin/bash
# Lanza las cuatro "islas" de polybar (ver config.ini)

# 1. Cerrar las que ya estén abiertas para no duplicarlas
killall -q polybar
while pgrep -u $UID -x polybar >/dev/null; do sleep 0.5; done

# 2. Lanzar cada isla
for barra in izquierda musica reloj derecha energia; do
    polybar "$barra" &
done

echo "Polybar lanzada..."
