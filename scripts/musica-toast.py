#!/usr/bin/env python3
"""
Tarjeta de música que entra deslizándose desde la izquierda (abajo) al
empezar una canción o al darle al play, y se esconde sola a los pocos
segundos. No roba el teclado (ventana "popup").

  - Pasar el ratón por encima: se queda mientras esté el ratón.
  - Clic: abre la tarjeta completa con controles (musica.sh tarjeta).
  - musica-toast.py           → se queda escuchando (lo arranca autostart.sh)
  - musica-toast.py mostrar   → la saca ahora (atajo de teclado)
"""
import hashlib
import os
import signal
import subprocess
import sys
import threading
import urllib.request

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk  # noqa: E402

# ---------- Ajustes ----------
ANCHO, ALTO = 360, 96
MARGEN = 12            # separación con los bordes de la pantalla
SEGUNDOS = 6           # tiempo visible
DURACION_MS = 260      # duración del deslizamiento
PORTADA = 72
CACHE = os.path.expanduser("~/.cache/musica")
PID = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "musica-toast.pid")
JUGADOR = "spotify,%any"

CSS = b"""
#tarjeta {
    background-color: #343434;
    border: 2px solid #514575;
    border-left: 3px solid #a79dda;
    border-radius: 8px;
}
#titulo  { color: #f5f1e8; font: bold 11pt "JetBrainsMono Nerd Font"; }
#artista { color: #a79dda; font: 10pt "JetBrainsMono Nerd Font"; }
#album   { color: #8c8c8c; font: 9pt "JetBrainsMono Nerd Font"; }
#portada { background-color: #3d3d3d; border-radius: 6px; }
"""


def recortar(texto, n):
    return texto if len(texto) <= n else texto[: n - 1] + "…"


class Tarjeta(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_app_paintable(True)
        visual = self.get_screen().get_rgba_visual()
        if visual:
            self.set_visual(visual)
        self.set_default_size(ANCHO, ALTO)
        self.set_size_request(ANCHO, ALTO)
        self.set_wmclass("musica-toast", "musica-toast")

        proveedor = Gtk.CssProvider()
        proveedor.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), proveedor, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        caja_evento = Gtk.EventBox()
        caja_evento.connect("button-press-event", self.al_pulsar)
        caja_evento.connect("enter-notify-event", lambda *_: self.set_raton(True))
        caja_evento.connect("leave-notify-event", lambda *_: self.set_raton(False))
        self.add(caja_evento)

        tarjeta = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        tarjeta.set_name("tarjeta")
        tarjeta.set_border_width(10)
        caja_evento.add(tarjeta)

        self.portada = Gtk.Image()
        self.portada.set_name("portada")
        self.portada.set_size_request(PORTADA, PORTADA)
        tarjeta.pack_start(self.portada, False, False, 0)

        textos = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        textos.set_valign(Gtk.Align.CENTER)
        self.titulo = Gtk.Label(xalign=0)
        self.titulo.set_name("titulo")
        self.artista = Gtk.Label(xalign=0)
        self.artista.set_name("artista")
        self.album = Gtk.Label(xalign=0)
        self.album.set_name("album")
        for etiqueta in (self.titulo, self.artista, self.album):
            textos.pack_start(etiqueta, False, False, 0)
        tarjeta.pack_start(textos, True, True, 0)

        self.visible = False
        self.raton = False
        self.x = -ANCHO
        self.temporizador = None
        self.animacion = None
        self.ultima = None          # (título, artista) de la última canción mostrada
        self.ultimo_estado = None

    # ---------- Posición ----------
    def geometria(self):
        pantalla = Gdk.Display.get_default()
        monitor = pantalla.get_primary_monitor() or pantalla.get_monitor(0)
        return monitor.get_geometry()

    def colocar(self, x):
        g = self.geometria()
        self.x = x
        self.move(g.x + int(x), g.y + g.height - ALTO - MARGEN)

    # ---------- Animación ----------
    def deslizar(self, destino, al_terminar=None):
        if self.animacion:
            GLib.source_remove(self.animacion)
        origen = self.x
        inicio = GLib.get_monotonic_time()

        def paso():
            t = min(1.0, (GLib.get_monotonic_time() - inicio) / 1000 / DURACION_MS)
            suave = 1 - (1 - t) ** 3            # ease-out cúbico
            self.colocar(origen + (destino - origen) * suave)
            if t >= 1.0:
                self.animacion = None
                if al_terminar:
                    al_terminar()
                return False
            return True

        self.animacion = GLib.timeout_add(16, paso)

    def mostrar(self):
        if self.temporizador:
            GLib.source_remove(self.temporizador)
        self.temporizador = GLib.timeout_add_seconds(SEGUNDOS, self.esconder)
        if not self.visible:
            self.visible = True
            self.colocar(-ANCHO)
            self.show_all()
            self.deslizar(MARGEN)

    def esconder(self):
        self.temporizador = None
        if self.raton:              # con el ratón encima, esperar
            self.temporizador = GLib.timeout_add_seconds(2, self.esconder)
            return False
        if self.visible:
            self.visible = False
            self.deslizar(-ANCHO - 20, self.hide)
        return False

    def set_raton(self, dentro):
        self.raton = dentro

    def al_pulsar(self, *_):
        self.raton = False
        self.esconder()
        subprocess.Popen([os.path.expanduser("~/.dotfiles/scripts/musica.sh"), "tarjeta"])

    # ---------- Datos ----------
    def actualizar(self, titulo, artista, album, url):
        self.titulo.set_text(recortar(titulo, 30))
        self.artista.set_text(recortar(artista, 34))
        self.album.set_text(recortar(album, 38))
        self.album.set_visible(bool(album))
        self.portada.set_from_icon_name("audio-x-generic", Gtk.IconSize.DIALOG)
        threading.Thread(target=self.cargar_portada, args=(url,), daemon=True).start()

    def cargar_portada(self, url):
        ruta = None
        try:
            if url.startswith("http"):
                os.makedirs(CACHE, exist_ok=True)
                ruta = os.path.join(CACHE, "portada-" + hashlib.md5(url.encode()).hexdigest()[:12] + ".jpg")
                if not os.path.exists(ruta):
                    urllib.request.urlretrieve(url, ruta)
            elif url.startswith("file://"):
                ruta = url[7:]
        except Exception:
            ruta = None
        if ruta and os.path.exists(ruta):
            GLib.idle_add(self.poner_portada, ruta)

    def poner_portada(self, ruta):
        try:
            pb = GdkPixbuf.Pixbuf.new_from_file_at_scale(ruta, PORTADA, PORTADA, True)
            self.portada.set_from_pixbuf(pb)
        except GLib.Error:
            pass
        return False

    def evento(self, linea):
        partes = linea.rstrip("\n").split("\t")
        if len(partes) < 5:
            return
        estado, titulo, artista, album, url = partes[:5]
        if not titulo:
            return
        cancion = (titulo, artista)
        nueva = cancion != self.ultima
        empieza = estado == "Playing" and self.ultimo_estado != "Playing"
        self.ultimo_estado = estado
        if estado == "Playing" and (nueva or empieza):
            self.ultima = cancion
            self.actualizar(titulo, artista, album, url)
            self.mostrar()

    def mostrar_ahora(self, *_):
        """Señal SIGUSR1 (atajo de teclado): sacar la tarjeta con lo que suene."""
        try:
            fmt = "{{status}}\t{{title}}\t{{artist}}\t{{album}}\t{{mpris:artUrl}}"
            linea = subprocess.run(["playerctl", f"--player={JUGADOR}", "metadata", "--format", fmt],
                                   capture_output=True, text=True, timeout=3).stdout
        except Exception:
            return True
        partes = linea.rstrip("\n").split("\t")
        if len(partes) >= 5 and partes[1]:
            self.actualizar(partes[1], partes[2], partes[3], partes[4])
            self.mostrar()
        return True


def escuchar(tarjeta):
    """Hilo: sigue los cambios de playerctl y se reinicia si se corta."""
    fmt = "{{status}}\t{{title}}\t{{artist}}\t{{album}}\t{{mpris:artUrl}}"
    while True:
        proc = subprocess.Popen(["playerctl", f"--player={JUGADOR}", "--follow", "metadata", "--format", fmt],
                                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        for linea in proc.stdout:
            GLib.idle_add(tarjeta.evento, linea)
        proc.wait()
        GLib.usleep(3_000_000)


def main():
    # "mostrar": avisar a la que ya está en marcha
    if len(sys.argv) > 1 and sys.argv[1] == "mostrar":
        try:
            os.kill(int(open(PID).read()), signal.SIGUSR1)
        except Exception:
            pass
        return

    # Solo una a la vez
    try:
        viejo = int(open(PID).read())
        os.kill(viejo, 0)
        print("Ya está en marcha")
        return
    except Exception:
        pass
    open(PID, "w").write(str(os.getpid()))

    tarjeta = Tarjeta()
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, tarjeta.mostrar_ahora)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, Gtk.main_quit)
    threading.Thread(target=escuchar, args=(tarjeta,), daemon=True).start()
    Gtk.main()


if __name__ == "__main__":
    main()
