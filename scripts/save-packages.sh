#!/bin/bash
########################################
# Guarda la lista de paquetes instalados en ~/.dotfiles/packages/
# Ejecútalo cuando instales o quites programas, y haz commit.
# Para reinstalarlos en otro sistema: scripts/install-apps.sh
########################################

set -e
OUT="$HOME/.dotfiles/packages"
mkdir -p "$OUT"

# Paquetes que NO se guardan:
# - *-debug: símbolos de depuración que genera yay al compilar
# - yay: lo instala install-ricing antes que nada
# - orchis-theme: lo sustituye orchis-theme-git (trae la variante morada)
EXCLUIR='(-debug$|^yay$|^orchis-theme$)'

# Instalados a propósito (no dependencias), de los repos oficiales
pacman -Qqen | grep -vE "$EXCLUIR" > "$OUT/repo.txt"
# Instalados a propósito desde AUR (o paquetes externos)
pacman -Qqem | grep -vE "$EXCLUIR" > "$OUT/aur.txt"

echo "📦 Guardados $(wc -l < "$OUT/repo.txt") paquetes oficiales y $(wc -l < "$OUT/aur.txt") de AUR en $OUT"
echo "💡 No olvides: cd ~/.dotfiles && git add packages && git commit -m 'Actualizar lista de paquetes'"
