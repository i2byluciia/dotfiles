#!/bin/bash
# Actualizaciones pendientes para polybar (repos oficiales + AUR).
# Sin actualizaciones no muestra nada, así que el icono desaparece.
#   updates.sh            → lee el número guardado (polybar, cada 10 s)
#   updates.sh comprobar  → vuelve a mirar cuántas hay (cada 30 min o tras actualizar)
#   updates.sh lanzar     → abre una terminal con "dotfiles upgrade"

CACHE="${XDG_RUNTIME_DIR:-/tmp}/actualizaciones"

comprobar() {
    repo=$(checkupdates 2>/dev/null | wc -l)
    aur=0
    command -v yay >/dev/null && aur=$(yay -Qua 2>/dev/null | wc -l)
    echo $((repo + aur)) > "$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
}

case "$1" in
    lanzar)
        exec alacritty --class popup -e zsh -c '~/.dotfiles/scripts/dotfiles upgrade; echo; read -k1 "?Pulsa una tecla para cerrar..."' ;;
    comprobar)
        comprobar ;;
    *)
        # Comprobar en segundo plano si no hay dato o tiene más de 30 min
        if [ ! -f "$CACHE" ] || [ -n "$(find "$CACHE" -mmin +30)" ]; then
            touch "$CACHE"
            comprobar &
        fi
        total=$(cat "$CACHE" 2>/dev/null)
        if [ "${total:-0}" -gt 0 ]; then
            echo "%{F#A79DDA}󰚰%{F-} $total"
        else
            echo ""
        fi ;;
esac
