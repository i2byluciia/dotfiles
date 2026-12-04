#!/bin/bash
########################################
# Instala TODOS tus programas guardados con save-packages.sh
# (Chrome, VS Code, Spotify, Discord, VirtualBox, drivers...)
#
# Orden recomendado en un sistema nuevo:
#   1. ~/.dotfiles/scripts/install-ricing   (escritorio + yay)
#   2. ~/.dotfiles/scripts/install-apps.sh  (el resto de programas)
########################################

set -e
PKGS="$HOME/.dotfiles/packages"

if ! command -v yay >/dev/null; then
    echo "❌ Falta yay. Ejecuta primero scripts/install-ricing"
    exit 1
fi

echo "📦 Instalando $(wc -l < "$PKGS/repo.txt") paquetes oficiales..."
# Ignora los que ya no existan en los repos en vez de fallar
disponibles=$(comm -12 <(sort "$PKGS/repo.txt") <(pacman -Slq | sort -u))
no_encontrados=$(comm -23 <(sort "$PKGS/repo.txt") <(pacman -Slq | sort -u))
sudo pacman -S --needed $disponibles

echo "📦 Instalando $(wc -l < "$PKGS/aur.txt") paquetes de AUR..."
yay -S --needed $(cat "$PKGS/aur.txt")

if [ -n "$no_encontrados" ]; then
    echo ""
    echo "⚠️  Estos paquetes ya no están en los repos oficiales (puede que se hayan"
    echo "   renombrado o movido a AUR). Revísalos a mano:"
    echo "$no_encontrados" | sed 's/^/   - /'
fi

echo ""
echo "🎉 Programas instalados."
