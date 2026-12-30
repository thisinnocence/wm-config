import gi

gi.require_version("Atspi", "2.0")
from gi.repository import Atspi, GLib


def release_minimum(window):
    if not window.get_state_set().contains(Atspi.StateType.DEFUNCT):
        window.set_size(-1, -1)
    return GLib.SOURCE_REMOVE


def on_window_created(event):
    window = event.source
    if window.get_application().get_name() != "clash-verge":
        return
    if window.get_role() != Atspi.Role.FRAME or window.get_name() != "Clash Verge":
        return

    # GTK 3 implements AT-SPI SetSize as a minimum request. Let Wayland
    # configure the window, then restore GTK's normal resizing constraints.
    if window.set_size(1842, 1251):
        GLib.timeout_add(750, release_minimum, window)


listener = Atspi.EventListener.new(on_window_created)
listener.register("window:create")
Atspi.event_main()
