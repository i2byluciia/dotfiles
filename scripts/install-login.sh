#!/bin/bash
########################################
# Instala la pantalla de inicio (LightDM) con el tema de los dotfiles.
# Se copia (no se enlaza) porque LightDM no puede leer tu carpeta personal.
# Ejecútalo de nuevo tras cambiar algo en ~/.dotfiles/lightdm/
########################################
set -e
D="$HOME/.dotfiles"

echo "🔑 Instalando pantalla de inicio..."
tmp=$(mktemp --suffix=.png)
"$D/scripts/make-login-bg.sh" "$tmp"
sudo install -Dm644 "$tmp" /usr/share/backgrounds/dotfiles/login.png
rm -f "$tmp"

# Avatar (la luna): imagen por defecto del usuario en la pantalla de inicio
sudo install -Dm644 "$D/lightdm/avatar.png" /usr/share/backgrounds/dotfiles/avatar.png

sudo rm -rf /usr/share/themes/Dotfiles-Login
sudo install -Dm644 "$D/lightdm/theme/index.theme"       /usr/share/themes/Dotfiles-Login/index.theme
sudo install -Dm644 "$D/lightdm/theme/gtk-3.0/gtk.css"   /usr/share/themes/Dotfiles-Login/gtk-3.0/gtk.css
sudo install -Dm644 "$D/lightdm/50-i3.conf"               /etc/lightdm/lightdm.conf.d/50-i3.conf
sudo install -Dm644 "$D/lightdm/lightdm-gtk-greeter.conf" /etc/lightdm/lightdm-gtk-greeter.conf

echo "✅ Pantalla de inicio instalada (se verá al cerrar sesión o reiniciar)"
