#!/bin/bash
# Notificación con el estado de la batería (clic en la batería de polybar)

BAT=/sys/class/power_supply/BAT0
leer() { cat "$BAT/$1" 2>/dev/null || echo 0; }

nivel=$(leer capacity)
estado=$(leer status)
ahora=$(leer charge_now)            # µAh
llena=$(leer charge_full)           # µAh
diseno=$(leer charge_full_design)   # µAh
corriente=$(leer current_now)       # µA
voltaje=$(leer voltage_now)         # µV
ciclos=$(leer cycle_count)

# Consumo en vatios y tiempo restante
vatios=$(awk -v i="$corriente" -v v="$voltaje" 'BEGIN { printf "%.1f", i * v / 1e12 }')
tiempo() { awk -v h="$1" 'BEGIN { if (h <= 0 || h > 48) { print "—"; exit }
                                   printf "%dh %02dmin", int(h), (h - int(h)) * 60 }'; }

case "$estado" in
    Discharging) icono="󰁹"; texto="Con batería"
                 [ "$corriente" -gt 0 ] && resto="Quedan: $(tiempo "$(awk -v a="$ahora" -v c="$corriente" 'BEGIN{print a/c}')")" ;;
    Charging)    icono="󰂄"; texto="Cargando"
                 [ "$corriente" -gt 0 ] && resto="Llena en: $(tiempo "$(awk -v a="$ahora" -v l="$llena" -v c="$corriente" 'BEGIN{print (l-a)/c}')")" ;;
    Full)        icono="󰁹"; texto="Cargada" ;;
    *)           icono="󰂑"; texto="$estado" ;;
esac

salud=$(awk -v l="$llena" -v d="$diseno" 'BEGIN { if (d > 0) printf "%d", l * 100 / d; else print "?" }')

cuerpo=$(printf '%s\n' ${resto:+"$resto"} "Consumo: ${vatios} W" "Salud: ${salud}% de la capacidad original" "Ciclos de carga: $ciclos")

notify-send -t 8000 -h string:x-dunst-stack-tag:bateria-info -h int:value:"$nivel" \
    "$icono  $texto · $nivel%" "$cuerpo"
