# dotfiles

Mi escritorio en Arch Linux (MacBook Air): **i3 · Polybar · Picom · Rofi · Dunst · Alacritty · Zsh**,
en modo oscuro con toques morados.

## Instalar en un sistema nuevo

Partiendo de un Arch recién instalado (base, red, usuario con `sudo` y `git`):

```bash
# 0. Si no hay WiFi todavía: conecta un cable USB-Ethernet.
#    El WiFi del MacBook necesita el driver broadcom-wl-dkms (va en la lista de paquetes).

# 1. Descargar los dotfiles
git clone https://github.com/i2byluciia/dotfiles ~/.dotfiles

# 2. Instalar TODO: escritorio, tema, teclado, touchpad, batería, login
#    y tus programas (Chrome, VS Code, Spotify, Discord, VirtualBox...)
~/.dotfiles/scripts/dotfiles install

# 3. Reiniciar
reboot
```

## El comando `dotfiles`

| Comando | Qué hace |
|---|---|
| `dotfiles sync` | Guarda tus cambios y la lista de programas en GitHub |
| `dotfiles update` | Trae los cambios de GitHub y los aplica |
| `dotfiles upgrade` | Actualiza todos los programas (oficiales + AUR) |
| `dotfiles status` | Muestra qué ha cambiado desde el último sync |
| `dotfiles reload` | Recarga i3, polybar y dunst tras editar una config |
| `dotfiles install` | Instala todo en un sistema nuevo |

Las carpetas de `~/.config` son enlaces a `~/.dotfiles`: editar una es editar la otra.

## Scripts

| Script | Qué hace |
|---|---|
| `scripts/dotfiles` | El comando `dotfiles` (llama a los demás) |
| `scripts/install-ricing` | Instala y configura todo el escritorio (se puede repetir sin problema) |
| `scripts/install-apps.sh` | Instala los programas de `packages/` |
| `scripts/save-packages.sh` | Guarda la lista de programas instalados en `packages/` |
| `scripts/links.sh` | Enlaza las configuraciones en `~/.config` (lo llama `install-ricing`) |
| `scripts/autostart.sh` | Se ejecuta al iniciar i3: teclado, applets, pendrives... |
| `scripts/lock.sh` | Pantalla de bloqueo |
| `scripts/powermenu.sh` | Menú de apagar / reiniciar / bloquear |
| `scripts/volume.sh`, `scripts/brightness.sh` | Teclas de volumen y brillo con notificación |

## Atajos principales (⌘ = tecla Super)

| Atajo | Acción |
|---|---|
| ⌘ + Enter | Terminal |
| ⌘ + D | Lanzador de apps (rofi) |
| ⌘ + F | Archivos (Thunar) |
| ⌘ + Ctrl + F | Archivos en terminal (ranger) |
| ⌘ + 1…0 | Cambiar de escritorio |
| ⌘ + Shift + Q | Cerrar ventana |
| ⌘ + V | Historial del portapapeles |
| ⌘ + N · ⌘ + Shift + N | Ver notificación anterior · cerrar todas |
| Campana → No molestar | A mano; además se activa solo de 01:00 a 10:00 (las críticas pasan siempre) |
| ⌘ + M | Tarjeta de la música (carátula y controles). Al cambiar de canción entra sola una tarjetita abajo a la izquierda |
| ⌘ + P | Segunda pantalla: extender, duplicar, solo una… |
| ⌘ + Ctrl + Shift + ← → | Mover el escritorio a la otra pantalla |
| ⌘ + T | Twitch en mpv: directo (con chat en Chatterino) o vídeos anteriores |
| ⌘ + D → Crunchyroll | Crunchyroll en su propia ventana (escritorio 7) |
| ⌘ + 8 | QLC+ (control de luces) se abre en este escritorio |
| F7 · F8 · F9 | Anterior · pausa · siguiente |
| ⌘ + Esc | Bloquear pantalla |
| ⌘ + Shift + S | Captura de pantalla |
| ⌘ + Ctrl + S | Captura de la pantalla entera (guardada + portapapeles) |
| ⌘ + Ctrl + Shift + S | Captura de la ventana activa |
| F1/F2 · F5/F6 · F10–F12 | Brillo · luz del teclado · volumen |

Escritorios fijos: **2** Chrome · **3** VS Code · **4** Discord · **5** Spotify · **6** VirtualBox
