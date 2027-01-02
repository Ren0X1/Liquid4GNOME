// Notch tipo MacBook. Hecho a medida para este equipo.
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import Pango from 'gi://Pango';
import Shell from 'gi://Shell';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import {MprisSource} from 'resource:///org/gnome/shell/ui/mpris.js';

const ANCHO = 190, ANCHO_MUSICA = 240, ANCHO_ABIERTO = 420, MS = 260;
const OREJA = 9; // curva hacia fuera que une el notch con el borde de la pantalla
const FILA = Clutter.Orientation.HORIZONTAL, COL = Clutter.Orientation.VERTICAL, CEN = Clutter.ActorAlign.CENTER;

export default class NotchMac extends Extension {
    enable() {
        this._abierto = false;
        // En un sobremesa no hay notch: quedan los botones, la barra y el nombre de la aplicacion
        this._portatil = this._esPortatil();
        this._notch = new St.Widget({style_class: 'notch-forma', reactive: true, track_hover: true,
            clip_to_allocation: true, layout_manager: new Clutter.BinLayout(), accessible_name: 'Notch'});

        this._fondo = new St.DrawingArea({x_expand: true, y_expand: true});
        this._fondo.connect('repaint', a => this._dibujar(a));
        this._notch.add_child(this._fondo);

        // Cerrado: camara y, si suena algo, un icono a la izquierda
        this._mini = new St.Widget({layout_manager: new Clutter.BinLayout(), x_expand: true, y_expand: true});
        this._nota = new St.Icon({icon_name: 'audio-x-generic-symbolic', style_class: 'notch-mini', visible: false,
            x_expand: true, x_align: Clutter.ActorAlign.START, y_align: CEN, translation_x: 14 + OREJA});
        this._mini.add_child(this._nota);
        this._mini.add_child(new St.Widget({style_class: 'notch-camara', x_expand: true, y_expand: true, x_align: CEN, y_align: CEN}));
        this._notch.add_child(this._mini);

        // Abierto
        this._dentro = new St.BoxLayout({style_class: 'notch-dentro', orientation: COL, opacity: 0, visible: false,
            x_expand: true, y_align: Clutter.ActorAlign.START});
        const arriba = new St.BoxLayout({x_expand: true});
        const izq = new St.BoxLayout({orientation: COL, x_expand: true});
        this._hora = new St.Label({style_class: 'notch-hora'});
        this._fecha = new St.Label({style_class: 'notch-fecha'});
        izq.add_child(this._hora); izq.add_child(this._fecha);
        const der = new St.BoxLayout({y_align: CEN, style: 'spacing: 6px;'});
        this._batTexto = new St.Label({style_class: 'notch-bateria', y_align: CEN});
        this._batIcono = new St.Icon({style_class: 'notch-bateria-icono', y_align: CEN});
        der.add_child(this._batTexto); der.add_child(this._batIcono);
        arriba.add_child(izq); arriba.add_child(der);
        this._dentro.add_child(arriba);

        this._musica = new St.BoxLayout({x_expand: true, visible: false, style: 'spacing: 12px;'});
        this._portada = new St.Icon({style_class: 'notch-portada', y_align: CEN});
        const textos = new St.BoxLayout({orientation: COL, x_expand: true, y_align: CEN});
        this._titulo = new St.Label({style_class: 'notch-titulo'});
        this._artista = new St.Label({style_class: 'notch-artista'});
        for (const l of [this._titulo, this._artista]) { l.clutter_text.ellipsize = Pango.EllipsizeMode.END; textos.add_child(l); }
        const mandos = new St.BoxLayout({y_align: CEN});
        const boton = (icono, nombre, f) => {
            const b = new St.Button({style_class: 'notch-boton', accessible_name: nombre, child: new St.Icon({icon_name: icono})});
            b.connect('clicked', () => { if (this._player) f(this._player); });
            mandos.add_child(b);
            return b;
        };
        this._antes = boton('media-skip-backward-symbolic', 'Anterior', p => this._saltar(p, 'previous'));
        this._play = boton('media-playback-start-symbolic', 'Reproducir o pausar', p => {
            this._play.child.icon_name = p.status === 'Playing' ? 'media-playback-start-symbolic' : 'media-playback-pause-symbolic';
            p.playPause();
        });
        this._sig = boton('media-skip-forward-symbolic', 'Siguiente', p => this._saltar(p, 'next'));
        this._musica.add_child(this._portada); this._musica.add_child(textos); this._musica.add_child(mandos);
        this._dentro.add_child(this._musica);
        this._notch.add_child(this._dentro);

        if (this._portatil) Main.layoutManager.addTopChrome(this._notch, {affectsStruts: false, trackFullscreen: true});
        this._notch.connect('notify::width', () => this._centrar());
        this._notch.connect('notify::hover', () => this._programar());
        Main.layoutManager.connectObject('monitors-changed', () => this._medir(false), this);
        Main.panel.connectObject('notify::height', () => this._medir(false), this);

        this._reloj = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 5, () => {
            if (this._abierto) this._ponerHora();
            return GLib.SOURCE_CONTINUE;
        });
        this._cancel = new Gio.Cancellable();
        this._players = new Set();
        if (this._portatil) {
            this._bateria();
            this._mpris = new MprisSource();
            this._mpris.connectObject('player-added', (_s, p) => this._anadir(p), 'player-removed', (_s, p) => this._quitar(p), this);
            this._mpris.players.forEach(p => this._anadir(p));
        }
        this._medir(false);
        this._ponerApp();
        this._ponerLuces();
        this._vigilarVentanas();
        // En la pantalla de bloqueo solo queda la hoja de estilo: ni notch ni nombre de aplicacion
        const modo = () => {
            const libre = !Main.sessionMode.isLocked;
            this._notch.opacity = libre ? 255 : 0; this._notch.reactive = libre;
            this._app.container.visible = libre;
            if (!libre) this._luces.visible = false;
            else this._mirarBarra();
        };
        Main.sessionMode.connectObject('updated', modo, this);
        modo();
    }

    // Por el tipo de caja que declara la placa (8-14 portatiles, 30-32 tabletas y convertibles); si no lo dice, por la bateria
    _esPortatil() {
        const lee = r => { try { return new TextDecoder().decode(GLib.file_get_contents(r)[1]).trim(); } catch { return ''; } };
        const tipo = Number(lee('/sys/class/dmi/id/chassis_type'));
        if ([8, 9, 10, 11, 12, 14, 30, 31, 32].includes(tipo)) return true;
        if (tipo > 2) return false;
        try {
            const d = GLib.Dir.open('/sys/class/power_supply', 0);
            for (let n; (n = d.read_name());) {
                const b = `/sys/class/power_supply/${n}`;
                if (lee(`${b}/type`) === 'Battery' && lee(`${b}/scope`) !== 'Device') return true;
            }
        } catch {}
        return false;
    }

    // Barra transparente en el escritorio, oscura con ventanas y casi opaca si alguna la toca
    _vigilarVentanas() {
        this._ventanas = new Set();
        const mirar = () => this._mirarBarra();
        const seguir = a => {
            const v = a.meta_window;
            if (!v || this._ventanas.has(v)) return;
            this._ventanas.add(v);
            v.connectObject('position-changed', mirar, 'size-changed', mirar, 'notify::minimized', mirar,
                'workspace-changed', mirar, 'unmanaged', () => {
                    v.disconnectObject(this);
                    this._ventanas?.delete(v);
                    if (this._maxi === v) this._maxi = null;
                    mirar();
                }, this);
        };
        global.window_group.get_children().forEach(seguir);
        global.window_group.connectObject('child-added', (_g, a) => { seguir(a); mirar(); }, 'child-removed', mirar, this);
        global.workspace_manager.connectObject('active-workspace-changed', mirar, this);
        global.display.connectObject('notify::focus-window', mirar, this);
        Main.overview.connectObject('showing', mirar, 'hidden', mirar, this);
        mirar();
    }

    // Junta los avisos seguidos (al mover una ventana llegan muchos) en una sola comprobacion
    _mirarBarra() {
        if (this._pendiente || !this._ventanas) return;
        this._pendiente = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 80, () => {
            this._pendiente = 0;
            const m = Main.layoutManager.primaryMonitor, tipos = [Meta.WindowType.NORMAL, Meta.WindowType.DIALOG, Meta.WindowType.MODAL_DIALOG];
            let nivel = 0;
            if (m && !Main.overview.visible) {
                const activo = global.workspace_manager.get_active_workspace(), borde = m.y + Main.panel.height + 4;
                for (const a of global.get_window_actors()) {
                    const v = a.meta_window;
                    if (!v || v.minimized || v.skip_taskbar || !tipos.includes(v.get_window_type()) ||
                        v.get_monitor() !== m.index || !v.located_on_workspace(activo)) continue;
                    nivel = Math.max(nivel, v.get_frame_rect().y <= borde ? 2 : 1);
                }
            }
            this._clase('barra-ventanas', nivel === 1);
            this._clase('barra-opaca', nivel === 2);
            this._mirarLuces(m);
            return GLib.SOURCE_REMOVE;
        });
    }

    // Botones de la ventana maximizada en la barra; su barra de titulo la esconde glass.sh con CSS
    _ponerLuces() {
        this._maxi = null; this._propios = new WeakMap();
        this._luces = new St.BoxLayout({style_class: 'notch-luces', y_align: CEN, visible: false});
        for (const [clase, nombre, f] of [
            ['roja', 'Cerrar', v => v.delete(global.get_current_time())],
            ['amarilla', 'Minimizar', v => v.minimize()],
            ['verde', 'Restaurar', v => v.unmaximize()],
        ]) {
            const b = new St.Button({style_class: `notch-luz ${clase}`, accessible_name: nombre, y_align: CEN});
            b.connect('clicked', () => { if (this._maxi) f(this._maxi); });
            this._luces.add_child(b);
        }
        Main.panel._leftBox.insert_child_at_index(this._luces, 0);
    }

    _mirarLuces(monitor) {
        const activo = global.workspace_manager.get_active_workspace();
        const vale = v => !!v && v.is_maximized() && !v.is_fullscreen() && !v.minimized && v.can_close() &&
            v.get_monitor() === monitor?.index && v.located_on_workspace(activo) && !this._conBotones(v);
        // Con un menu de la barra abierto ninguna ventana tiene el foco: se conserva la ultima
        let v = global.display.focus_window ?? this._maxi;
        // Un aviso o dialogo encima no le quita los botones a su ventana
        while (v && !v.is_maximized() && v.get_transient_for()) v = v.get_transient_for();
        this._maxi = !Main.overview.visible && !Main.sessionMode.isLocked && vale(v) ? v : null;
        if (this._maxi) Main.panel._leftBox.set_child_at_index(this._luces, 0);
        this._luces.visible = !!this._maxi;
    }

    // Brave, Firefox, Electron y los programas Qt dibujan sus propios botones y no siguen el CSS de GTK: ahi no se repiten.
    // Se sabe por las bibliotecas que tiene cargadas; si no se puede leer, se muestran, para que nunca falten
    _conBotones(v) {
        // Programas X11 como VLC: la barra de titulo se la pone GNOME con GTK, y ahi glass.sh tambien esconde los botones
        if (v.decorated) return false;
        if (!this._propios.has(v)) {
            let si = false;
            try {
                const [, d] = GLib.file_get_contents(`/proc/${v.get_pid()}/maps`);
                const m = new TextDecoder().decode(d), xul = m.match(/(\/\S*)\/libxul\.so/);
                si = xul ? !this._barraSistema(xul[1]) : /icudtl\.dat|libQt[56]Gui/.test(m);
            } catch {}
            this._propios.set(v, si);
        }
        return this._propios.get(v);
    }

    // Firefox puede usar la barra de titulo del sistema, la que esconde glass.sh: asi viene en Linux Mint (distribution.ini).
    // Lo que haya elegido el usuario en su perfil manda
    _barraSistema(dir) {
        const lee = r => { try { return new TextDecoder().decode(GLib.file_get_contents(r)[1]); } catch { return ''; } };
        let v = lee(`${dir}/distribution/distribution.ini`).match(/^browser\.tabs\.inTitlebar=(\d)/m)?.[1];
        if (!/firefox/.test(dir)) return v === '0';
        for (const base of ['.mozilla/firefox', '.config/mozilla/firefox', 'snap/firefox/common/.mozilla/firefox']) {
            const raiz = `${GLib.get_home_dir()}/${base}`, perfil = lee(`${raiz}/installs.ini`).match(/^Default=(.+)$/m)?.[1];
            if (perfil) v = lee(`${raiz}/${perfil}/prefs.js`).match(/"browser\.tabs\.inTitlebar", (\d)/)?.[1] ?? v;
        }
        return v === '0';
    }

    _clase(nombre, poner) {
        if (poner) Main.panel.add_style_class_name(nombre);
        else Main.panel.remove_style_class_name(nombre);
    }

    // Forma negra: esquinas de arriba hacia fuera y de abajo redondeadas
    _dibujar(area) {
        const cr = area.get_context(), [w, h] = area.get_surface_size();
        const s = St.ThemeContext.get_for_stage(global.stage).scale_factor;
        const o = OREJA * s, b = Math.min(28 * s, Math.max(11 * s, h * 0.3)), P = Math.PI;
        cr.moveTo(0, 0);
        cr.arc(0, o, o, -P / 2, 0);
        cr.lineTo(o, h - b);
        cr.arcNegative(o + b, h - b, b, P, P / 2);
        cr.lineTo(w - o - b, h);
        cr.arcNegative(w - o - b, h - b, b, P / 2, 0);
        cr.lineTo(w - o, o);
        cr.arc(w, o, o, P, P * 1.5);
        cr.closePath();
        cr.setSourceRGBA(0, 0, 0, 1);
        cr.fill();
        cr.$dispose();
    }

    // Nombre de la aplicacion en uso, en negrita junto a la manzana, con un menu corto
    _ponerApp() {
        this._app = new PanelMenu.Button(0, 'Aplicación en uso');
        this._appTexto = new St.Label({style_class: 'notch-app', y_align: CEN});
        this._app.add_child(this._appTexto);
        Main.panel.addToStatusArea('notch-mac-app', this._app, 1, 'left');
        const wt = Shell.WindowTracker.get_default();
        const ver = () => {
            // Al abrir el menu ninguna ventana tiene el foco: se conserva la ultima
            if (this._app.menu.isOpen) return;
            this._enUso = wt.focus_app;
            this._appTexto.text = this._enUso?.get_name() ?? 'Escritorio';
        };
        wt.connectObject('notify::focus-app', ver, this);
        this._app.menu.connect('open-state-changed', (m, abierto) => {
            if (!abierto) { ver(); return; }
            m.removeAll();
            const a = this._enUso;
            if (!a) {
                m.addAction('Abrir Archivos', () => Shell.AppSystem.get_default().lookup_app('org.gnome.Nautilus.desktop')?.activate());
                m.addAction('Todas las aplicaciones', () => Main.overview.showApps());
                return;
            }
            if (a.can_open_new_window()) m.addAction('Nueva ventana', () => a.open_new_window(-1));
            m.addAction(`Ocultar ${a.get_name()}`, () => a.get_windows().forEach(v => v.minimize()));
            m.addAction(`Salir de ${a.get_name()}`, () => a.request_quit());
        });
        // PopupMenu no abre si esta vacio
        this._app.menu.addAction('…', () => {});
        ver();
    }

    disable() {
        Shell.WindowTracker.get_default().disconnectObject(this);
        this._luces.destroy(); this._luces = this._maxi = this._propios = null;
        this._app.destroy(); this._app = this._appTexto = this._enUso = this._fondo = null;
        for (const t of ['_reloj', '_espera', '_pendiente'])
            if (this[t]) { GLib.source_remove(this[t]); this[t] = 0; }
        for (const v of this._ventanas) v.disconnectObject(this);
        this._ventanas = null;
        for (const o of [global.window_group, global.workspace_manager, global.display, Main.overview, Main.sessionMode]) o.disconnectObject(this);
        this._clase('barra-ventanas', false); this._clase('barra-opaca', false);
        this._cancel.cancel(); this._cancel = null;
        this._upower?.disconnectObject(this); this._upower = null;
        if (this._cargaId) { GLib.source_remove(this._cargaId); this._cargaId = 0; }
        this._mpris?.disconnectObject(this); this._mpris = null;
        for (const p of this._players) p.disconnectObject(this);
        this._players = null; this._player = null;
        Main.layoutManager.disconnectObject(this);
        Main.panel.disconnectObject(this);
        this._notch.destroy(); this._notch = null;
        this._mini = this._nota = this._dentro = this._hora = this._fecha = this._batTexto = this._batIcono = null;
        this._musica = this._portada = this._titulo = this._artista = this._antes = this._play = this._sig = null;
    }

    _centrar() {
        const m = Main.layoutManager.primaryMonitor;
        if (m) this._notch.set_position(m.x + Math.round((m.width - this._notch.width) / 2), m.y);
    }

    _ponerHora() {
        const d = GLib.DateTime.new_now_local();
        this._hora.text = d.format('%H:%M');
        const f = d.format('%A, %-d de %B');
        this._fecha.text = f.charAt(0).toUpperCase() + f.slice(1);
    }

    // Abre enseguida y espera un poco al cerrar, para que no parpadee
    _programar() {
        if (this._espera) { GLib.source_remove(this._espera); this._espera = 0; }
        this._espera = GLib.timeout_add(GLib.PRIORITY_DEFAULT, this._notch.hover ? 60 : 220, () => {
            this._espera = 0;
            if (this._notch.hover !== this._abierto) { this._abierto = this._notch.hover; this._medir(true); }
            return GLib.SOURCE_REMOVE;
        });
    }

    _medir(animar) {
        if (!this._portatil) return;
        const s = St.ThemeContext.get_for_stage(global.stage).scale_factor;
        const suena = !!this._player && this._player.status === 'Playing';
        let w = ((suena ? ANCHO_MUSICA : ANCHO) + 2 * OREJA) * s, h = Math.max(24 * s, Main.panel.height);
        this._nota.visible = suena;
        this._musica.visible = !!this._player;
        if (this._abierto) {
            this._ponerHora();
            this._dentro.visible = true;
            w = (ANCHO_ABIERTO + 2 * OREJA) * s;
            h = this._dentro.get_preferred_height(w)[1];
        }
        const d = animar ? MS : 0, mode = Clutter.AnimationMode.EASE_OUT_CUBIC, abierto = this._abierto;
        this._notch.remove_all_transitions(); this._dentro.remove_all_transitions(); this._mini.remove_all_transitions();
        this._notch.ease({width: w, height: h, duration: d, mode});
        this._mini.ease({opacity: abierto ? 0 : 255, duration: d / 2, mode});
        this._dentro.ease({opacity: abierto ? 255 : 0, duration: abierto ? d : d / 3, mode,
            onComplete: () => { if (this._dentro && !this._abierto) this._dentro.visible = false; }});
        this._centrar();
    }

    _bateria() {
        Gio.DBusProxy.new_for_bus(Gio.BusType.SYSTEM, Gio.DBusProxyFlags.NONE, null, 'org.freedesktop.UPower',
            '/org/freedesktop/UPower/devices/DisplayDevice', 'org.freedesktop.UPower.Device', this._cancel, (_o, res) => {
                let p;
                try { p = Gio.DBusProxy.new_for_bus_finish(res); } catch (e) {
                    if (!e.matches(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED)) logError(e, 'Notch: bateria');
                    return;
                }
                this._upower = p;
                const ver = () => {
                    const v = n => p.get_cached_property(n)?.unpack();
                    if (!this._batTexto || v('IsPresent') === false) return;
                    this._batTexto.text = `${Math.round(v('Percentage') ?? 0)} %`;
                    this._batIcono.icon_name = v('IconName') || 'battery-symbolic';
                };
                p.connectObject('g-properties-changed', ver, this);
                ver();
            });
    }

    _anadir(p) {
        if (this._players.has(p)) return;
        this._players.add(p);
        p.connectObject('changed', () => this._ponerMusica(), this);
        this._ponerMusica();
    }

    _quitar(p) {
        p.disconnectObject(this);
        this._players.delete(p);
        this._ponerMusica();
    }

    // El reproductor puede tardar en cambiar (YouTube carga la pagina): se atenua al pulsar, hasta que llega la cancion
    _saltar(p, orden) {
        p[orden]();
        this._cargando(p.trackTitle ?? '');
    }

    _cargando(titulo) {
        if (this._cargaId) { GLib.source_remove(this._cargaId); this._cargaId = 0; }
        this._tituloViejo = titulo;
        const o = titulo === null ? 255 : 110;
        for (const a of [this._portada, this._titulo, this._artista]) a.ease({opacity: o, duration: 120, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
        if (titulo !== null) this._cargaId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 6, () => {
            this._cargaId = 0; this._cargando(null);
            return GLib.SOURCE_REMOVE;
        });
    }

    _ponerMusica() {
        const todos = [...this._players], p = todos.find(x => x.status === 'Playing') ?? todos.find(x => x.trackTitle) ?? null;
        this._player = p;
        if (this._cargaId && (p?.trackTitle ?? '') !== this._tituloViejo) this._cargando(null);
        if (p) {
            this._titulo.text = p.trackTitle || '';
            this._artista.text = (p.trackArtists ?? []).join(', ');
            this._play.child.icon_name = p.status === 'Playing' ? 'media-playback-pause-symbolic' : 'media-playback-start-symbolic';
            this._antes.reactive = !!p.canGoPrevious; this._antes.opacity = p.canGoPrevious ? 255 : 90;
            this._sig.reactive = !!p.canGoNext; this._sig.opacity = p.canGoNext ? 255 : 90;
            const u = p.trackCoverUrl;
            if (u?.startsWith('file://')) this._portada.gicon = new Gio.FileIcon({file: Gio.File.new_for_uri(u)});
            else if (p.app) this._portada.gicon = p.app.get_icon();
            else { this._portada.gicon = null; this._portada.icon_name = 'audio-x-generic-symbolic'; }
        }
        this._medir(true);
    }
}
