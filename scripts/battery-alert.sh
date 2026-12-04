#!/bin/bash
# Avisos de batería (se lanza desde autostart.sh y se queda en segundo plano)
#   15% → aviso normal
#    5% → aviso urgente (rojo, no desaparece hasta que lo cierres)
#    2% → avisa y, si en 30 s no has enchufado el cargador, suspende
#   Al enchufar / desenchufar el cargador → aviso corto
# Cada aviso sale una sola vez por descarga; se reinicia al cargar.

BAT=${BAT:-/sys/class/power_supply/BAT0}
BAJA=15
CRITICA=5
SUSPENDER=2
MARGEN=${MARGEN:-30}      # segundos para enchufar el cargador antes de suspender
INTERVALO=${INTERVALO:-30}   # segundos entre comprobaciones

avisado_baja=0
avisado_critica=0
estado_anterior=$(cat "$BAT/status")

while true; do
    nivel=$(cat "$BAT/capacity")
    estado=$(cat "$BAT/status")

    # Cargador enchufado / desenchufado
    if [ "$estado" != "$estado_anterior" ]; then
        if [ "$estado" = "Charging" ] && [ "$estado_anterior" = "Discharging" ]; then
            notify-send -t 2000 -h string:x-dunst-stack-tag:bateria -h int:value:"$nivel" \
                "󰂄  Cargando" "Batería al $nivel%"
        elif [ "$estado" = "Discharging" ]; then
            notify-send -t 2000 -h string:x-dunst-stack-tag:bateria -h int:value:"$nivel" \
                "󰁹  Cargador desconectado" "Batería al $nivel%"
        fi
        estado_anterior=$estado
    fi

    if [ "$estado" = "Discharging" ]; then
        if [ "$nivel" -le "$SUSPENDER" ]; then
            notify-send -u critical -h string:x-dunst-stack-tag:bateria -h int:value:"$nivel" \
                "󰂎  Batería al $nivel%: suspendiendo en $MARGEN s" "Enchufa el cargador para cancelarlo"
            sleep "$MARGEN"
            if [ "$(cat "$BAT/status")" = "Discharging" ]; then
                systemctl suspend
                # Al despertar, esperar un poco antes de volver a comprobar
                sleep 60
            else
                notify-send -t 3000 -h string:x-dunst-stack-tag:bateria "󰂄  Suspensión cancelada" "Cargador conectado"
            fi
            continue
        elif [ "$nivel" -le "$CRITICA" ] && [ "$avisado_critica" -eq 0 ]; then
            notify-send -u critical -h string:x-dunst-stack-tag:bateria -h int:value:"$nivel" \
                "󰂃  ¡Batería crítica: $nivel%!" "Enchufa el cargador ya o el portátil se apagará"
            avisado_critica=1
            avisado_baja=1
        elif [ "$nivel" -le "$BAJA" ] && [ "$avisado_baja" -eq 0 ]; then
            notify-send -u normal -t 10000 -h string:x-dunst-stack-tag:bateria -h int:value:"$nivel" \
                "󰁻  Batería baja: $nivel%" "Conecta el cargador pronto"
            avisado_baja=1
        fi
    else
        # Cargando o llena: preparar los avisos para la próxima descarga
        avisado_baja=0
        avisado_critica=0
    fi

    sleep "$INTERVALO"
done
