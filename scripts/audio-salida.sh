#!/bin/bash
# Menú de sonido (clic en el volumen de polybar): elegir por dónde sale,
# silenciar y conectar cascos.
# Muestra altavoces, cascos conectados y los cascos emparejados que no
# estén conectados (para conectarlos con un clic).

iconos_de() {  # icono según el tipo de salida
    case "$1" in
        bluez_*) echo "󰋋" ;;
        *hdmi*)  echo "󰡁" ;;
        *)       echo "󰓃" ;;
    esac
}

actual=$(pactl get-default-sink)
nombres=(); opciones=()

# Salidas disponibles ahora mismo
while IFS='|' read -r nombre desc; do
    [ -z "$nombre" ] && continue
    desc=${desc/Audio Interno Estéreo analógico/Altavoces del Mac}
    marca="  "; [ "$nombre" = "$actual" ] && marca="󰄬 "
    nombres+=("$nombre"); opciones+=("$marca$(iconos_de "$nombre")  $desc")
done < <(pactl -f json list sinks | python3 -c '
import json,sys
for s in json.load(sys.stdin): print(s["name"]+"|"+s["description"])')

# Cascos emparejados pero desconectados → "Conectar ..."
while read -r _ mac nombre; do
    [ -z "$mac" ] && continue
    bluetoothctl info "$mac" | grep -q "Connected: yes" && continue
    bluetoothctl info "$mac" | grep -qE "UUID: (Audio Sink|Handsfree)" || continue
    nombres+=("conectar:$mac"); opciones+=("  󰂯  Conectar $nombre")
done < <(bluetoothctl devices Paired 2>/dev/null)

if [ "$(pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}')" = "yes" ] || \
   [ "$(pactl get-sink-mute @DEFAULT_SINK@ | awk '{print $2}')" = "sí" ]; then
    nombres+=("silencio"); opciones+=("  󰕾  Activar sonido")
else
    nombres+=("silencio"); opciones+=("  󰝟  Silenciar")
fi
nombres+=("avanzado"); opciones+=("  󰒓  Más ajustes…")

i=$(printf '%s\n' "${opciones[@]}" | rofi -dmenu -i -no-custom -format i -p "󰓃  Salida" \
    -theme-str "window { location: north east; anchor: north east; x-offset: -60px; y-offset: 48px; width: 380px; }
                mainbox { children: [ listview ]; } listview { lines: ${#opciones[@]}; }")
[ -z "$i" ] && exit 0
elegido=${nombres[$i]}

case "$elegido" in
    avanzado)
        exec pavucontrol ;;
    silencio)
        exec ~/.dotfiles/scripts/volume.sh mute ;;
    conectar:*)
        mac=${elegido#conectar:}
        notify-send -t 3000 -h string:x-dunst-stack-tag:audio "󰋋  Conectando..." "Saca los cascos del estuche"
        if bluetoothctl --timeout 15 connect "$mac" | grep -q "Connection successful"; then
            # Esperar a que aparezca como salida y ponerla por defecto
            for _ in $(seq 10); do
                sink=$(pactl list short sinks | awk -v m="${mac//:/_}" '$2 ~ m {print $2; exit}')
                [ -n "$sink" ] && break; sleep 1
            done
            [ -n "$sink" ] && elegido=$sink || exit 0
        else
            notify-send -h string:x-dunst-stack-tag:audio "󰋋  No se pudieron conectar" "¿Están fuera del estuche y cerca?"
            exit 1
        fi ;;
esac

# Cambiar la salida y mover lo que esté sonando
pactl set-default-sink "$elegido"
for s in $(pactl list short sink-inputs | cut -f1); do
    pactl move-sink-input "$s" "$elegido" 2>/dev/null
done
desc=$(pactl -f json list sinks | python3 -c "
import json,sys
for s in json.load(sys.stdin):
    if s['name']=='$elegido': print(s['description'])")
desc=${desc/Audio Interno Estéreo analógico/Altavoces del Mac}
notify-send -t 2000 -h string:x-dunst-stack-tag:audio "$(iconos_de "$elegido")  Sonido por: $desc"
