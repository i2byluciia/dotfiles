#!/usr/bin/env python3
"""
Tarjeta de música vertical que entra deslizándose desde la izquierda (abajo)
al empezar una canción o al darle al play, y se esconde sola a los pocos
segundos. No roba el teclado (ventana "popup").

  Carátula grande · título · artista · álbum · barra de progreso · ⏮ ⏯ ⏭

  - Ratón encima: se queda mientras esté el ratón.
  - Botones: anterior / pausa / siguiente directamente desde la tarjeta.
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
ANCHO = 260
PORTADA = ANCHO - 28   # carátula cuadrada, casi todo el ancho
MARGEN = 12            # separación con los bordes de la pantalla
SEGUNDOS = 6           # tiempo visible
DURACION_MS = 260      # duración del deslizamiento
CACHE = os.path.expanduser("~/.cache/musica")
PID = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "musica-toast.pid")
JUGADOR = "spotify,%any"
FORMATO = "{{status}}\t{{title}}\t{{artist}}\t{{album}}\t{{mpris:artUrl}}"

CSS = b"""
#tarjeta {
    background-color: #343434;
    border: 2px solid #514575;
    border-top: 3px solid #a79dda;
    border-radius: 8px;
    padding: 12px;
}
#portada { background-color: #3d3d3d; border-radius: 6px; }
#titulo  { color: #f5f1e8; font: bold 12pt "JetBrainsMono Nerd Font"; }
#artista { color: #a79dda; font: 10pt "JetBrainsMono Nerd Font"; }
#album   { color: #8c8c8c; font: 9pt "JetBrainsMono Nerd Font"; }
#tiempo  { color: #8c8c8c; font: 8pt "JetBrainsMono Nerd Font"; }

progressbar trough {
    min-height: 4px; border-radius: 2px;
    background-color: #3d3d3d; border: none;
}
progressbar progress {
    min-height: 4px; border-radius: 2px;
    background-color: #a79dda; border: none;
}

.control {
    background: transparent; background-image: none;
    border: none; box-shadow: none;
    color: #f5f1e8; font: 16pt "JetBrainsMono Nerd Font";
    padding: 2px 10px; border-radius: 6px;
}
.control:hover { background-color: #3d3d3d; color: #a79dda; }
#playpausa {
    background-color: #7166a6; color: #f5f1e8;
    font-size: 18pt; padding: 4px 14px;
}
#playpausa:hover { background-color: #a79dda; color: #2b2b2b; }
"""


def recortar(texto, n):
    return texto if len(texto) <= n else texto[: n - 1] + "…"


def mmss(segundos):
    segundos = max(0, int(segundos))
    return f"{segundos // 60}:{segundos % 60:02d}"


def playerctl(*args):
    try:
        return subprocess.run(["playerctl", f"--player={JUGADOR}", *args],
                              capture_output=True, text=True, timeout=3).stdout.strip()
    except Exception:
        return ""


class Tarjeta(Gtk.Window):
    def __init__(self):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_app_paintable(True)
        visual = self.get_screen().get_rgba_visual()
        if visual:
            self.set_visual(visual)
        self.set_size_request(ANCHO, -1)
        self.set_wmclass("musica-toast", "musica-toast")

        proveedor = Gtk.CssProvider()
        proveedor.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), proveedor, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        caja_evento = Gtk.EventBox()
        caja_evento.connect("enter-notify-event", self.al_entrar)
        caja_evento.connect("leave-notify-event", self.al_salir)
        self.add(caja_evento)

        tarjeta = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        tarjeta.set_name("tarjeta")
        caja_evento.add(tarjeta)

        # Carátula
        self.portada = Gtk.Image()
        self.portada.set_name("portada")
        self.portada.set_size_request(PORTADA, PORTADA)
        tarjeta.pack_start(self.portada, False, False, 0)

        # Textos
        self.titulo = Gtk.Label(xalign=0)
        self.titulo.set_name("titulo")
        self.titulo.set_margin_top(6)
        self.artista = Gtk.Label(xalign=0)
        self.artista.set_name("artista")
        self.album = Gtk.Label(xalign=0)
        self.album.set_name("album")
        for etiqueta in (self.titulo, self.artista, self.album):
            tarjeta.pack_start(etiqueta, False, False, 0)

        # Progreso
        self.barra = Gtk.ProgressBar()
        self.barra.set_margin_top(6)
        tarjeta.pack_start(self.barra, False, False, 0)
        tiempos = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        self.pos = Gtk.Label(xalign=0)
        self.pos.set_name("tiempo")
        self.dur = Gtk.Label(xalign=1)
        self.dur.set_name("tiempo")
        tiempos.pack_start(self.pos, True, True, 0)
        tiempos.pack_end(self.dur, True, True, 0)
        tarjeta.pack_start(tiempos, False, False, 0)

        # Botones
        botones = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        botones.set_halign(Gtk.Align.CENTER)
        botones.set_margin_top(2)
        self.btn_play = None
        for icono, accion, nombre in (("\U000f04ae", "previous", None),
                                      ("\U000f03e4", "play-pause", "playpausa"),
                                      ("\U000f04ad", "next", None)):
            b = Gtk.Button(label=icono)
            b.get_style_context().add_class("control")
            b.set_relief(Gtk.ReliefStyle.NONE)
            if nombre:
                b.set_name(nombre)
                self.btn_play = b
            b.connect("clicked", self.al_pulsar, accion)
            botones.pack_start(b, False, False, 0)
        tarjeta.pack_start(botones, False, False, 0)

        self.visible = False
        self.raton = False
        self.x = -ANCHO
        self.temporizador = None
        self.animacion = None
        self.reloj = None
        self.ultima = None          # (título, artista) de la última canción mostrada
        self.ultimo_estado = None

    # ---------- Posición ----------
    def geometria(self):
        pantalla = Gdk.Display.get_default()
        monitor = pantalla.get_primary_monitor() or pantalla.get_monitor(0)
        return monitor.get_geometry()

    def colocar(self, x):
        g = self.geometria()
        alto = self.get_preferred_height()[1]
        self.x = x
        self.move(g.x + int(x), g.y + g.height - alto - MARGEN)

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

    def programar_cierre(self, segundos=SEGUNDOS):
        if self.temporizador:
            GLib.source_remove(self.temporizador)
        self.temporizador = GLib.timeout_add_seconds(segundos, self.esconder)

    def mostrar(self):
        self.programar_cierre()
        self.refrescar_progreso()
        if not self.reloj:
            self.reloj = GLib.timeout_add(1000, self.refrescar_progreso)
        if not self.visible:
            self.visible = True
            self.show_all()
            self.album.set_visible(bool(self.album.get_text()))
            self.colocar(-ANCHO)
            self.deslizar(MARGEN)

    def esconder(self):
        self.temporizador = None
        if self.raton:              # con el ratón encima, esperar
            self.programar_cierre(2)
            return False
        if self.visible:
            self.visible = False
            if self.reloj:
                GLib.source_remove(self.reloj)
                self.reloj = None
            self.deslizar(-ANCHO - 20, self.hide)
        return False

    def al_entrar(self, *_):
        self.raton = True

    def al_salir(self, _w, evento):
        # Al pasar por encima de un botón también llega "salir": ignorarlo
        if evento.detail != Gdk.NotifyType.INFERIOR:
            self.raton = False

    def al_pulsar(self, _boton, accion):
        playerctl(accion)
        self.programar_cierre()
        GLib.timeout_add(350, self.refrescar_progreso)

    # ---------- Datos ----------
    def refrescar_progreso(self):
        estado = playerctl("status")
        if self.btn_play:
            self.btn_play.set_label("\U000f03e4" if estado == "Playing" else "\U000f040a")
        try:
            pos = float(playerctl("position") or 0)
            dur = int(playerctl("metadata", "mpris:length") or 0) / 1_000_000
        except ValueError:
            pos, dur = 0, 0
        self.barra.set_fraction(min(1.0, pos / dur) if dur else 0)
        self.pos.set_text(mmss(pos))
        self.dur.set_text(mmss(dur) if dur else "")
        return self.reloj is not None   # el reloj sigue solo mientras se ve

    def actualizar(self, titulo, artista, album, url):
        self.titulo.set_text(recortar(titulo, 24))
        self.artista.set_text(recortar(artista, 28))
        self.album.set_text(recortar(album, 32))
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
            pb = GdkPixbuf.Pixbuf.new_from_file(ruta)
            # Recortar al centro en cuadrado y escalar
            lado = min(pb.get_width(), pb.get_height())
            pb = pb.new_subpixbuf((pb.get_width() - lado) // 2, (pb.get_height() - lado) // 2, lado, lado)
            pb = pb.scale_simple(PORTADA, PORTADA, GdkPixbuf.InterpType.BILINEAR)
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
        if nueva:
            self.ultima = cancion
            self.actualizar(titulo, artista, album, url)
        if estado == "Playing" and (nueva or empieza):
            self.mostrar()
        elif self.visible:
            self.refrescar_progreso()

    def mostrar_ahora(self, *_):
        """Señal SIGUSR1 (atajo de teclado): sacar la tarjeta con lo que suene."""
        partes = playerctl("metadata", "--format", FORMATO).split("\t")
        if len(partes) >= 5 and partes[1]:
            self.ultima = (partes[1], partes[2])
            self.actualizar(partes[1], partes[2], partes[3], partes[4])
            self.mostrar()
        return True


def escuchar(tarjeta):
    """Hilo: sigue los cambios de playerctl y se reinicia si se corta."""
    while True:
        proc = subprocess.Popen(["playerctl", f"--player={JUGADOR}", "--follow", "metadata", "--format", FORMATO],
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
