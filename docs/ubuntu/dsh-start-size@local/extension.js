import Meta from 'gi://Meta';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

export default class DshStartSize extends Extension {
    enable() {
        this._mapId = global.window_manager.connect('map', (_, actor) => {
            const win = actor.meta_window;
            if (win.get_wm_class() !== 'deepseek-harness' ||
                win.get_window_type() !== Meta.WindowType.NORMAL ||
                win.get_transient_for() || !win.allows_resize())
                return;

            // Mutter uses logical pixels, excluding Electron's shadow.
            const area = win.get_work_area_current_monitor();
            const width = Math.min(1708, area.width);
            const height = Math.min(1159, area.height);
            const frame = win.get_frame_rect();
            const x = Math.round(frame.x + (frame.width - width) / 2);
            const y = Math.round(frame.y + (frame.height - height) / 2);
            win.move_resize_frame(true,
                Math.max(area.x, Math.min(x, area.x + area.width - width)),
                Math.max(area.y, Math.min(y, area.y + area.height - height)),
                width, height);
        });
    }

    disable() {
        global.window_manager.disconnect(this._mapId);
    }
}
