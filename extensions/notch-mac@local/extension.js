// Barra de arriba y, en portatiles, una isla que solo sale cuando pasa algo. Hecho a medida para este proyecto.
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
import {Widgets} from './widget.js';

const CERRADA = [210, 26], ABIERTA = 390, MS = 320;
const DOCK = 'dash2dock-lite@icedman.github.com', LENTE = 'blur-my-shell@aunetx';
const FILA = Clutter.Orientation.HORIZONTAL, COL = Clutter.Orientation.VERTICAL, CEN = Clutter.ActorAlign.CENTER;

export default class NotchMac extends Extension {
    enable() {
        this._abierto = this._sonaba = false;
        this._cargaba = this._poca = undefined;
        this._cargando = false; this._carga = '';
        // En un sobremesa no hay notch: quedan los botones, la barra y el nombre de la aplicacion
        this._portatil = this._esPortatil();
        this._notch = new St.Widget({style_class: 'isla', reactive: false, track_hover: true, opacity: 0, width: 0, height: 0,
            clip_to_allocation: true, layout_manager: new Clutter.BinLayout(), accessible_name: 'Actividad'});

        // Cerrada con musica: caratula a la izquierda y ecualizador a la derecha
        this._mini = new St.BoxLayout({style_class: 'isla-mini', x_expand: true, y_expand: true});
        this._nota = new St.Icon({style_class: 'isla-caratula', y_align: CEN});
        this._eq = new St.BoxLayout({style_class: 'isla-eq', x_expand: true, x_align: Clutter.ActorAlign.END, y_align: CEN});
        for (let i = 0; i < 4; i++) {
            const b = new St.Widget({style_class: 'isla-barra', y_align: CEN});
            b.set_pivot_point(0.5, 0.5);
            this._eq.add_child(b);
        }
        this._mini.add_child(this._nota); this._mini.add_child(this._eq);
        this._notch.add_child(this._mini);

        // Cerrada con un aviso de bateria
        this._avisoCaja = new St.BoxLayout({style_class: 'isla-mini', x_expand: true, y_expand: true, opacity: 0});
        this._avisoTexto = new St.Label({style_class: 'isla-aviso', x_expand: true, y_align: CEN});
        this._avisoDato = new St.Label({style_class: 'isla-aviso', y_align: CEN});
        this._avisoCaja.add_child(this._avisoTexto); this._avisoCaja.add_child(this._avisoDato);
        this._notch.add_child(this._avisoCaja);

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
        this._pista = new St.Widget({style_class: 'isla-pista', x_expand: true, visible: false});
        this._avance = new St.Widget({style_class: 'isla-avance'});
        this._pista.add_child(this._avance);
        this._dentro.add_child(this._pista);
        this._notch.add_child(this._dentro);

        if (this._portatil) Main.layoutManager.addTopChrome(this._notch, {affectsStruts: false, trackFullscreen: true});
        this._notch.connect('notify::width', () => this._centrar());
        this._notch.connect('notify::hover', () => this._programar());
        Main.layoutManager.connectObject('monitors-changed', () => this._medir(false), this);
        Main.panel.connectObject('notify::height', () => this._medir(false), this);

        this._reloj = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, 1, () => {
            if (this._abierto) { this._ponerHora(); this._ponerAvance(); }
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
        this._widgets = new Widgets(this.path, this._portatil);
        this._ponerGota();
        // En la pantalla de bloqueo solo queda la hoja de estilo: ni notch ni nombre de aplicacion
        const modo = () => {
            const libre = !Main.sessionMode.isLocked;
            this._medir(false);
            this._app.container.visible = libre;
            if (!libre) { this._luces.remove_all_transitions(); this._luces.visible = this._lucesSi = false; }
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
        this._lucesSi = false;
        this._luces = new St.BoxLayout({style_class: 'notch-luces', y_align: CEN, visible: false, clip_to_allocation: true});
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
        this._verLuces(!!this._maxi);
    }

    // Entran uno detras de otro y el nombre del programa se aparta a la vez, sin saltos
    _verLuces(si) {
        if (this._lucesSi === si) return;
        this._lucesSi = si;
        const c = this._luces, bs = c.get_children(), rebote = Clutter.AnimationMode.EASE_OUT_BACK, suave = Clutter.AnimationMode.EASE_OUT_CUBIC;
        const desde = c.visible ? c.width : 0;
        c.remove_all_transitions();
        c.visible = true; c.width = -1;
        const ancho = c.get_preferred_width(-1)[1];
        c.width = desde;
        c.ease({width: si ? ancho : 0, duration: 240, mode: suave, onComplete: () => {
            if (this._luces !== c) return;
            c.width = -1; c.visible = this._lucesSi;
        }});
        bs.forEach((b, i) => {
            b.remove_all_transitions();
            b.set_pivot_point(0.5, 0.5);
            if (si && !desde) b.set({scale_x: 0, scale_y: 0, opacity: 0});
            b.ease({scale_x: si ? 1 : 0, scale_y: si ? 1 : 0, opacity: si ? 255 : 0, delay: si ? 40 + i * 45 : 0, duration: si ? 260 : 140, mode: si ? rebote : suave});
        });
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

    // Dock y widgets de cristal: la lente de Blur my Shell puesta en su fondo, clara u oscura segun el modo del sistema.
    // Si falta alguna de las dos, la hoja de estilo le deja un fondo translucido normal
    _ponerGota() {
        this._gotas = new Map();
        const mirar = () => {
            if (this._gotaId) return;
            this._gotaId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 300, () => {
                this._gotaId = 0;
                this._mirarGota().catch(e => logError(e, 'Dock: cristal'));
                return GLib.SOURCE_REMOVE;
            });
        };
        Main.extensionManager.connectObject('extension-state-changed', (_m, e) => {
            if (e.uuid !== DOCK && e.uuid !== LENTE) return;
            // Si se apaga la lente, el cristal se quita ya: si el dock se cierra antes, soltaria señales que no existen
            if (e.uuid === LENTE && e.state !== 1) for (const fondo of [...this._gotas.keys()]) this._quitarGota(fondo);
            mirar();
        }, this);
        // Al cambiar de pantalla el dock se crea otra vez
        Main.uiGroup.connectObject('child-added', mirar, this);
        St.Settings.get().connectObject('notify::color-scheme', () => this._ponerModo(), this);
        this._ponerModo();
        mirar();
    }

    _ponerModo() {
        const oscuro = St.Settings.get().color_scheme === St.SystemColorScheme.PREFER_DARK;
        this._cristales = oscuro ? {gota: 'pipeline_gota_oscura', widget: 'pipeline_cristal'} : {gota: 'pipeline_gota_clara', widget: 'pipeline_cristal_claro'};
        Main.uiGroup.remove_style_class_name(oscuro ? 'modo-claro' : 'modo-oscuro');
        Main.uiGroup.add_style_class_name(oscuro ? 'modo-oscuro' : 'modo-claro');
        for (const {g, tipo} of this._gotas.values()) g.change_pipeline_to(this._cristales[tipo]);
        this._widgets.modo(oscuro);
    }

    async _mirarGota() {
        const activa = u => { const e = Main.extensionManager.lookup(u); return e?.state === 1 ? e : null; };
        const lente = activa(LENTE), obra = lente?.stateObj?._effects_manager;
        for (const [fondo, v] of this._gotas) if (v.obra !== obra) this._quitarGota(fondo);
        if (!obra) return;
        const {DynamicPipeline} = await import(lente.dir.resolve_relative_path('render/dynamic_surface.js').get_uri());
        // Mientras se cargaba pudo apagarse cualquiera de las tres
        if (!this._gotas || lente.stateObj?._effects_manager !== obra) return;
        const sitios = (activa(DOCK)?.stateObj?.docks ?? []).map(d => [d._background, 'gota', f => Math.floor(f.height / 2)]);
        sitios.push([this._widgets.tarjeta, 'widget', () => 30 * St.ThemeContext.get_for_stage(global.stage).scale_factor]);
        for (const [fondo, tipo, radio] of sitios) {
            if (!fondo || this._gotas.has(fondo)) continue;
            const g = new DynamicPipeline(obra, lente.stateObj._pipelines_manager, this._cristales[tipo], {corner_radius: radio(fondo)});
            this._gotas.set(fondo, {g, obra, tipo});
            g.attach_to_container(fondo, 'liquid4gnome-gota');
            fondo.add_style_class_name('con-gota');
            fondo.connectObject('notify::height', () => g.set_corner_radius(radio(fondo)),
                'destroy', () => this._gotas?.delete(fondo), this);
        }
    }

    _quitarGota(fondo) {
        const {g, obra} = this._gotas.get(fondo);
        this._gotas.delete(fondo);
        fondo.disconnectObject(this);
        fondo.remove_style_class_name('con-gota');
        const a = g.actor;
        // Si Blur my Shell se apago antes, ya solto sus señales y efectos: se le da un gestor vacio para no soltarlos dos veces
        if (Main.extensionManager.lookup(LENTE)?.stateObj?._effects_manager !== obra) {
            const nadie = {disconnect() {}, remove() {}};
            g.pipelinesManager = g.effectsManager = nadie;
            if (g.pipeline) g.pipeline.pipelines_manager = g.pipeline.effects_manager = nadie;
            if (g.roundedPipeline) g.roundedPipeline.effectsManager = nadie;
        }
        try { g.destroy(); } catch (e) { logError(e, 'Dock: quitar el cristal'); try { a?.destroy(); } catch {} }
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
            const n = this._enUso?.get_name() ?? 'Escritorio', l = this._appTexto;
            if (l.text === n && !l.get_transition('opacity')) return;
            if (!l.text) { l.text = n; return; }
            l.remove_all_transitions();
            l.ease({opacity: 0, translation_y: -5, duration: 90, mode: Clutter.AnimationMode.EASE_IN_QUAD, onComplete: () => {
                if (this._appTexto !== l) return;
                l.text = n; l.translation_y = 6;
                l.ease({opacity: 255, translation_y: 0, duration: 200, mode: Clutter.AnimationMode.EASE_OUT_CUBIC});
            }});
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
        this._app.destroy(); this._app = this._appTexto = this._enUso = null;
        St.Settings.get().disconnectObject(this); Main.extensionManager.disconnectObject(this); Main.uiGroup.disconnectObject(this);
        for (const fondo of [...this._gotas.keys()]) this._quitarGota(fondo);
        this._gotas = null;
        this._widgets.destroy(); this._widgets = null;
        Main.uiGroup.remove_style_class_name('modo-claro'); Main.uiGroup.remove_style_class_name('modo-oscuro');
        for (const t of ['_reloj', '_espera', '_pendiente', '_avisoId', '_pausaId', '_eqId', '_gotaId'])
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
        this._avisoCaja = this._avisoTexto = this._avisoDato = this._eq = this._pista = this._avance = null;
        this._mini = this._nota = this._dentro = this._hora = this._fecha = this._batTexto = this._batIcono = null;
        this._musica = this._portada = this._titulo = this._artista = this._antes = this._play = this._sig = null;
    }

    _centrar() {
        const m = Main.layoutManager.primaryMonitor;
        // Solo la x: la altura la anima _medir
        if (m) this._notch.x = m.x + Math.round((m.width - this._notch.width) / 2);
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

    // Que toca enseñar: abierta si el raton esta encima, si no el aviso, si no la musica, si no la carga mientras dure, y si no hay nada, nada
    _estado() {
        if (Main.sessionMode.isLocked) return 'nada';
        if (this._abierto) return 'abierta';
        if (this._avisoId) return 'aviso';
        return this._player && (this._player.status === 'Playing' || this._pausaId) ? 'musica' : this._cargando ? 'carga' : 'nada';
    }

    _medir(animar) {
        if (!this._portatil || !this._notch) return;
        const s = St.ThemeContext.get_for_stage(global.stage).scale_factor, y0 = Main.layoutManager.primaryMonitor?.y ?? 0;
        const e = this._estado(), alto = CERRADA[1] * s;
        let w = CERRADA[0] * s, h = alto, y = y0 + Math.max(2 * s, Math.round((Main.panel.height - alto) / 2));
        this._musica.visible = !!this._player;
        if (e === 'abierta') {
            this._ponerHora(); this._ponerAvance();
            this._dentro.visible = true;
            w = ABIERTA * s;
            h = this._dentro.get_preferred_height(w)[1];
            y = y0 + 8 * s;
        } else if (e === 'nada') w = h = alto / 2;
        if (e === 'carga') this._ponerAviso('Cargando', this._carga, 'verde');
        this._notch.reactive = e !== 'nada';
        const d = animar ? MS : 0, mode = Clutter.AnimationMode.EASE_OUT_CUBIC;
        const crece = e === 'nada' || e === this._ultimo ? mode : Clutter.AnimationMode.EASE_OUT_BACK;
        this._ultimo = e;
        for (const a of [this._notch, this._dentro, this._mini, this._avisoCaja]) a.remove_all_transitions();
        this._notch.ease({width: w, height: h, y, duration: d, mode: crece});
        this._notch.ease({opacity: e === 'nada' ? 0 : 255, duration: d / 2, mode});
        this._mini.ease({opacity: e === 'musica' ? 255 : 0, duration: d / 2, mode});
        this._avisoCaja.ease({opacity: e === 'aviso' || e === 'carga' ? 255 : 0, duration: d / 2, mode});
        this._dentro.ease({opacity: e === 'abierta' ? 255 : 0, duration: e === 'abierta' ? d : d / 3, mode,
            onComplete: () => { if (this._dentro && !this._abierto) this._dentro.visible = false; }});
        this._ecualizar(e === 'musica' && this._player.status === 'Playing');
        this._centrar();
    }

    // Ocho pasos por segundo y solo mientras se ve: a 60 gastaria bateria para nada
    _ecualizar(mover) {
        if (mover === !!this._eqId) return;
        if (!mover) {
            GLib.source_remove(this._eqId); this._eqId = 0;
            for (const b of this._eq.get_children()) b.scale_y = 0.25;
            return;
        }
        let n = 0;
        this._eqId = GLib.timeout_add(GLib.PRIORITY_LOW, 125, () => {
            n++;
            if (this._notch.visible) this._eq.get_children().forEach((b, i) => { b.scale_y = 0.3 + 0.7 * Math.abs(Math.sin(n * (0.55 + i * 0.17) + i * 1.9)); });
            return GLib.SOURCE_CONTINUE;
        });
    }

    _ponerAvance() {
        const p = this._player, m = p?._playerProxy?.Metadata, largo = Number(m?.['mpris:length']?.deepUnpack() ?? 0);
        this._pista.visible = largo > 0;
        if (!largo) return;
        Gio.DBus.session.call(p._busName, '/org/mpris/MediaPlayer2', 'org.freedesktop.DBus.Properties', 'Get',
            new GLib.Variant('(ss)', ['org.mpris.MediaPlayer2.Player', 'Position']), null, Gio.DBusCallFlags.NONE, 1000, this._cancel, (c, res) => {
                try {
                    const pos = Number(c.call_finish(res).recursiveUnpack()[0]);
                    if (this._avance) this._avance.width = Math.round(this._pista.width * Math.min(1, Math.max(0, pos / largo)));
                } catch { if (this._pista) this._pista.visible = false; }
            });
    }

    _ponerAviso(texto, dato, clase) {
        this._avisoTexto.text = texto; this._avisoDato.text = dato;
        this._avisoDato.style_class = `isla-aviso ${clase}`;
    }

    _avisar(texto, dato, clase, segundos) {
        this._ponerAviso(texto, dato, clase);
        if (this._avisoId) GLib.source_remove(this._avisoId);
        this._avisoId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, segundos, () => {
            this._avisoId = 0; this._medir(true);
            return GLib.SOURCE_REMOVE;
        });
        this._medir(true);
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
                    const n = Math.round(v('Percentage') ?? 0), carga = [1, 4, 5].includes(v('State')), poca = !carga && n <= 15;
                    this._batTexto.text = this._carga = `${n} %`;
                    // Solo cargando de verdad: llena o con la carga en espera (limite de bateria), la isla no se queda
                    const sigue = v('State') === 1, cambia = sigue !== this._cargando;
                    this._cargando = sigue;
                    // Solo al enchufar y al bajar del 15 %, no al iniciar sesion
                    if (carga && this._cargaba === false) this._avisar('Cargando', `${n} %`, 'verde', 4);
                    else if (poca && this._poca === false) this._avisar('Batería baja', `${n} %`, 'roja', 6);
                    this._cargaba = carga; this._poca = poca;
                    if (cambia) this._medir(true);
                    else if (this._estado() === 'carga') this._ponerAviso('Cargando', this._carga, 'verde');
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
        const antes = this._player?.status === 'Playing' || this._sonaba;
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
            if (this._titulo.text !== this._tituloVisto) {
                this._tituloVisto = this._titulo.text;
                for (const a of [this._portada, this._nota]) {
                    a.set_pivot_point(0.5, 0.5); a.remove_all_transitions();
                    a.set({scale_x: 0.8, scale_y: 0.8, opacity: 90});
                    a.ease({scale_x: 1, scale_y: 1, opacity: 255, duration: 320, mode: Clutter.AnimationMode.EASE_OUT_BACK});
                }
            }
            this._nota.gicon = this._portada.gicon;
            if (!this._nota.gicon) this._nota.icon_name = 'audio-x-generic-symbolic';
        }
        // En pausa aguanta unos segundos antes de esconderse
        this._sonaba = p?.status === 'Playing';
        if (this._pausaId && (this._sonaba || !p)) { GLib.source_remove(this._pausaId); this._pausaId = 0; }
        if (antes && p && !this._sonaba && !this._pausaId) this._pausaId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 8, () => {
            this._pausaId = 0; this._medir(true);
            return GLib.SOURCE_REMOVE;
        });
        this._medir(true);
    }
}
