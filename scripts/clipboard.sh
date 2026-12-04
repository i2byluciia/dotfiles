#!/bin/bash
# Historial del portapapeles con clipmenu + rofi
#   clipboard.sh daemon  → guarda todo lo que copias (lo lanza autostart.sh)
#   clipboard.sh         → abre el historial (⌘+V); al elegir algo se copia
#                          y lo pegas con Ctrl+V (Ctrl+Shift+V en la terminal)

# Solo lo copiado con Ctrl+C (no cada texto que seleccionas con el ratón)
export CM_SELECTIONS="clipboard"
export CM_MAX_CLIPS=200
export CM_LAUNCHER=rofi

if [ "$1" = "daemon" ]; then
    exec clipmenud
fi

exec clipmenu -i -p "󰅌  Portapapeles" -theme-str 'listview {lines: 10;}'
