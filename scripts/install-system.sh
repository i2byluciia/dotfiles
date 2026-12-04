#!/bin/bash
# Ajustes del sistema (necesitan sudo). Se puede ejecutar las veces que quieras.
#  - Pendrive: sin fechas de acceso (noatime), escrituras agrupadas, registros pequeños
#  - Ventilador: mbpfan con curva suave (MacBook)
#  - zram: memoria comprimida en RAM como swap
#  - Bluetooth: modo clásico (BR/EDR) y re-emparejado sin pegas (cascos OPPO)
set -e
D="$HOME/.dotfiles"

echo "💾 Menos escrituras en el disco..."
# noatime + commit=60 en la raíz (solo si aún no está)
if ! grep -qE '^\S+\s+/\s+ext4\s+\S*noatime' /etc/fstab; then
    sudo cp /etc/fstab /etc/fstab.bak
    sudo sed -i -E 's#^(\S+\s+/\s+ext4\s+)rw,relatime#\1rw,noatime,commit=60#' /etc/fstab
fi
sudo mount -o remount,noatime,commit=60 /
sudo install -Dm644 "$D/system/journald-usb.conf" /etc/systemd/journald.conf.d/10-usb.conf
sudo systemctl restart systemd-journald
sudo journalctl --vacuum-size=50M >/dev/null
sudo install -Dm644 "$D/system/sysctl-usb.conf" /etc/sysctl.d/99-usb.conf
sudo sysctl -q --system

echo "🧠 Memoria comprimida (zram)..."
if pacman -Q zram-generator >/dev/null 2>&1; then
    sudo install -Dm644 "$D/system/zram-generator.conf" /etc/systemd/zram-generator.conf
    sudo install -Dm644 "$D/system/sysctl-zram.conf" /etc/sysctl.d/99-zram.conf
    sudo sysctl -q --system
    sudo systemctl daemon-reload
    sudo systemctl restart systemd-zram-setup@zram0.service
else
    echo "   (falta zram-generator: sudo pacman -S zram-generator)"
fi

echo "🌀 Ventilador suave (mbpfan)..."
if pacman -Q mbpfan >/dev/null 2>&1; then
    sudo install -Dm644 "$D/system/mbpfan.conf" /etc/mbpfan.conf
    sudo systemctl enable mbpfan.service >/dev/null 2>&1
    sudo systemctl restart mbpfan.service
else
    echo "   (falta mbpfan: yay -S mbpfan)"
fi

echo "🎧 Bluetooth en modo clásico..."
f=/etc/bluetooth/main.conf
if [ -f "$f" ]; then
    sudo sed -i -E 's/^#?\s*ControllerMode\s*=.*/ControllerMode = bredr/; s/^#?\s*JustWorksRepairing\s*=.*/JustWorksRepairing = always/' "$f"
fi

echo "✅ Ajustes del sistema aplicados"
