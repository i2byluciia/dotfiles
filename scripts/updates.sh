#!/bin/bash
# Actualizaciones pendientes para polybar (repos oficiales + AUR).
# Sin actualizaciones no muestra nada, así que el icono desaparece.
#   updates.sh          → icono + número (polybar, cada 30 min)
#   updates.sh lanzar   → abre una terminal con "dotfiles update"

if [ "$1" = "lanzar" ]; then
    exec alacritty --class popup -e zsh -c '~/.dotfiles/scripts/dotfiles update; echo; read -k1 "?Pulsa una tecla para cerrar..."'
fi

repo=$(checkupdates 2>/dev/null | wc -l)
aur=0
command -v yay >/dev/null && aur=$(yay -Qua 2>/dev/null | wc -l)
total=$((repo + aur))

if [ "$total" -gt 0 ]; then
    echo "%{F#A79DDA}󰚰%{F-} $total"
else
    echo ""
fi
