#!/usr/bin/env python3
"""
Calendario desplegable bajo el reloj de polybar (clic en el reloj).
Se cierra con Esc, haciendo clic fuera o volviendo a pulsar el reloj.
Mes anterior / siguiente con las flechas de la cabecera o la rueda del ratón.
"""
import os
import signal
import sys

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GLib, Gtk  # noqa: E402

PID = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "calendario.pid")
ANCHO = 300
ARRIBA = 48            # justo debajo de las islas de polybar

CSS = """
#tarjeta {
    background-color: #343434;
    border: 2px solid #514575;
    border-top: 3px solid #a79dda;
    border-radius: 8px;
    padding: 12px;
}
#hoy { color: #f5f1e8; font: bold 12pt "JetBrainsMono Nerd Font"; }
#anio { color: #8c8c8c; font: 9pt "JetBrainsMono Nerd Font"; }

calendar {
    background-color: transparent;
    color: #f5f1e8;
    border: none;
    font: 10pt "JetBrainsMono Nerd Font";
    padding: 4px;
}
calendar.header {
    background: transparent; border: none; color: #a79dda;
    font-weight: bold;
}
calendar.button { color: #a79dda; background: transparent; border: none; box-shadow: none; }
calendar.button:hover { color: #f5f1e8; }
calendar.highlight { color: #8c8c8c; font-weight: bold; }   /* nombres de los días */
calendar:indeterminate { color: #5a5a5a; }                  /* días de otro mes */
calendar:selected {
    background-color: #7166a6;
    color: #f5f1e8;
    border-radius: 6px;
}
"""


def ya_abierto():
    """Si ya hay uno abierto, cerrarlo (el clic en el reloj alterna)."""
    try:
        pid = int(open(PID).read())
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            if b"calendario.py" not in f.read():
                return False
        os.kill(pid, signal.SIGTERM)
        return True
    except Exception:
        return False


class Calendario(Gtk.Window):
    def __init__(self):
        # Ventana "popup": i3 no la coloca en mosaico; la posición es nuestra
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_app_paintable(True)
        visual = self.get_screen().get_rgba_visual()
        if visual:
            self.set_visual(visual)

        proveedor = Gtk.CssProvider()
        proveedor.load_from_data(CSS.encode())
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), proveedor, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        caja = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        caja.set_name("tarjeta")
        self.add(caja)

        ahora = GLib.DateTime.new_now_local()
        hoy = Gtk.Label(xalign=0)
        hoy.set_name("hoy")
        hoy.set_text(ahora.format("%A %d de %B").capitalize())
        anio = Gtk.Label(xalign=0)
        anio.set_name("anio")
        anio.set_text(ahora.format("Semana %V · %Y"))
        caja.pack_start(hoy, False, False, 0)
        caja.pack_start(anio, False, False, 0)

        cal = Gtk.Calendar()
        cal.set_display_options(Gtk.CalendarDisplayOptions.SHOW_HEADING
                                | Gtk.CalendarDisplayOptions.SHOW_DAY_NAMES)
        cal.connect("scroll-event", self.rueda)
        caja.pack_start(cal, False, False, 0)
        self.cal = cal

        self.set_size_request(ANCHO, -1)
        self.connect("key-press-event", self.tecla)
        self.connect("button-press-event", self.clic)
        self.connect("destroy", Gtk.main_quit)

    def atrapar(self):
        """Recibir teclado y ratón aunque se haga clic fuera (para cerrarse)."""
        seat = Gdk.Display.get_default().get_default_seat()
        seat.grab(self.get_window(), Gdk.SeatCapabilities.ALL, True, None, None, None)
        return False

    def clic(self, _w, evento):
        ancho, alto = self.get_size()
        if not (0 <= evento.x <= ancho and 0 <= evento.y <= alto):
            Gtk.main_quit()          # clic fuera del calendario
        return False

    def colocar(self):
        pantalla = Gdk.Display.get_default()
        g = (pantalla.get_primary_monitor() or pantalla.get_monitor(0)).get_geometry()
        self.move(g.x + (g.width - ANCHO) // 2, g.y + ARRIBA)

    def tecla(self, _w, evento):
        if evento.keyval == Gdk.KEY_Escape:
            Gtk.main_quit()

    def rueda(self, _w, evento):
        anio, mes, _dia = self.cal.get_date()
        if evento.direction == Gdk.ScrollDirection.UP:
            mes -= 1
        elif evento.direction == Gdk.ScrollDirection.DOWN:
            mes += 1
        else:
            return False
        anio += mes // 12
        self.cal.select_month(mes % 12, anio)
        return True


def main():
    if ya_abierto():
        return
    open(PID, "w").write(str(os.getpid()))
    try:
        w = Calendario()
        w.show_all()
        w.colocar()
        GLib.timeout_add(50, w.atrapar)
        signal.signal(signal.SIGTERM, lambda *_: GLib.idle_add(Gtk.main_quit))
        Gtk.main()
    finally:
        try:
            os.remove(PID)
        except OSError:
            pass


if __name__ == "__main__":
    sys.exit(main())
