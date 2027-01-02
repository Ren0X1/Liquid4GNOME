// Pila de widgets en el escritorio, como la del iPhone. Se cambia solo con su boton: ni rueda ni arrastre, para no cambiarla sin querer.
// Para añadir otro widget: una clase con `icono`, `caja` y `mirar()`, y ponerla en PAGINAS.
// Ajustes en ~/.config/liquid4gnome/widget.json: {"mostrar": true, "lado": "derecha", "pagina": 0, "ciudad": ""}
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import Meta from 'gi://Meta';
import Soup from 'gi://Soup?version=3.0';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const ANCHO = 344, ALTO = 350, MARGEN = 24, CADA = 3, MUESTRAS = 48;
const FILA = Clutter.Orientation.HORIZONTAL, COL = Clutter.Orientation.VERTICAL, CEN = Clutter.ActorAlign.CENTER, FIN = Clutter.ActorAlign.END;
const VERDE = [0.19, 0.82, 0.35], AZUL = [0.04, 0.52, 1], NARANJA = [1, 0.62, 0.04], ROSA = [1, 0.22, 0.37], MORADO = [0.75, 0.35, 0.95];
const AJUSTES = `${GLib.get_user_config_dir()}/liquid4gnome/widget.json`;

const leer = f => { try { return new TextDecoder().decode(GLib.file_get_contents(f)[1]).trim(); } catch { return ''; } };
const listar = d => {
    const r = [];
    try { const e = GLib.Dir.open(d, 0); for (let n = e.read_name(); n; n = e.read_name()) r.push(n); e.close(); } catch {}
    return r.sort();
};
const texto = (t, c, mas = {}) => new St.Label({text: t, style_class: c, ...mas});
const caja = (o, c = '', mas = {}) => new St.BoxLayout({orientation: o, style_class: c, ...mas});
const talla = b => b >= 1e12 ? `${(b / 1e12).toFixed(1).replace('.', ',')} TB` : b >= 1e9 ? `${Math.round(b / 1e9)} GB` : `${Math.round(b / 1e6)} MB`;
const ritmo = b => b >= 1e6 ? `${(b / 1e6).toFixed(1).replace('.', ',')} MB/s` : `${Math.round(b / 1e3)} kB/s`;
const icono = (w, n, t) => new St.Icon({gicon: Gio.icon_new_for_string(`${w.ruta}/iconos/${n}.svg`), icon_size: t, y_align: CEN});

// Anillo con el numero dentro; se mueve suave hasta el valor nuevo
const Anillo = GObject.registerClass(class L4GAnillo extends St.DrawingArea {
    _init(w, lado, grueso, color) {
        super._init({width: lado * w.s, height: lado * w.s, x_align: CEN});
        this._w = w; this._g = grueso * w.s; this._c = color; this._v = 0;
        this._a = new St.Adjustment({actor: this, lower: 0, upper: 1, value: 0});
        // Al cerrarse, la animacion puede avisar una ultima vez cuando el anillo ya no esta
        this._a.connect('notify::value', () => { if (this._a) this.queue_repaint(); });
    }

    poner(v, alerta = v >= 0.9) {
        v = Math.min(1, Math.max(0, v || 0));
        if (alerta !== this._alerta) { this._alerta = alerta; this.queue_repaint(); }
        if (Math.abs(v - this._v) < 0.005) return;
        const salto = Math.abs(v - this._v);
        this._v = v;
        // Un cambio pequeño no se anima: serian 36 fotogramas cada 3 segundos para no ver nada
        if (salto < 0.1) { this._a.remove_transition('value'); this._a.value = v; return; }
        this._a.ease(v, {duration: this._w.animar(600), mode: Clutter.AnimationMode.EASE_OUT_CUBIC});
    }

    vfunc_repaint() {
        if (!this._a) return;
        const cr = this.get_context(), [w, h] = this.get_surface_size(), r = Math.min(w, h) / 2 - this._g / 2, v = this._a.value;
        const f = this._w.oscuro ? 1 : 0;
        cr.setLineWidth(this._g); cr.setLineCap(1);
        cr.setSourceRGBA(f, f, f, 0.15); cr.arc(w / 2, h / 2, r, 0, 2 * Math.PI); cr.stroke();
        if (v > 0.004) {
            cr.setSourceRGBA(...(this._alerta ? ROSA : this._c), 1);
            cr.arc(w / 2, h / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * v); cr.stroke();
        }
        cr.$dispose();
    }
});

// Historial en una linea con relleno
const Grafica = GObject.registerClass(class L4GGrafica extends St.DrawingArea {
    _init(w, color) {
        super._init({height: 34 * w.s, x_expand: true});
        this._w = w; this._c = color; this._d = [];
    }

    meter(v) { this._d.push(v); if (this._d.length > MUESTRAS) this._d.shift(); this.queue_repaint(); }

    vfunc_repaint() {
        const cr = this.get_context(), [w, h] = this.get_surface_size(), d = this._d, s = this._w.s;
        if (d.length > 1) {
            const x = i => w - (d.length - 1 - i) * w / (MUESTRAS - 1), y = v => h - 2 * s - Math.min(1, v) * (h - 4 * s);
            const linea = () => {
                cr.moveTo(x(0), y(d[0]));
                for (let i = 1; i < d.length; i++) { const m = (x(i - 1) + x(i)) / 2; cr.curveTo(m, y(d[i - 1]), m, y(d[i]), x(i), y(d[i])); }
            };
            linea(); cr.lineTo(w, h); cr.lineTo(x(0), h); cr.closePath(); cr.setSourceRGBA(...this._c, 0.22); cr.fill();
            linea(); cr.setLineWidth(2 * s); cr.setLineJoin(1); cr.setSourceRGBA(...this._c, 1); cr.stroke();
        }
        cr.$dispose();
    }
});

class Sistema {
    icono = 'sistema-symbolic'; cada = CADA;

    constructor(w) {
        this._w = w; this._antes = {};
        this.caja = caja(COL, 'wd-pagina');
        const t = caja(FILA);
        t.add_child(texto('Sistema', 'wd-titulo', {x_expand: true})); this.caja.add_child(t);
        this._encendido = texto('', 'wd-gris'); this.caja.add_child(this._encendido);

        const aros = caja(FILA, 'wd-aros', {x_expand: true});
        this._aros = {};
        for (const [k, n, c] of [['cpu', 'CPU', AZUL], ['gpu', 'GPU', VERDE], ['ram', 'RAM', NARANJA], ['disco', 'Disco', MORADO]]) {
            const col = caja(COL, 'wd-aro', {x_expand: true, x_align: CEN}), pila = new St.Widget({layout_manager: new Clutter.BinLayout(), x_align: CEN});
            const aro = new Anillo(w, 62, 7, c), num = texto('–', 'wd-num', {x_align: CEN, y_align: CEN, x_expand: true, y_expand: true});
            pila.add_child(aro); pila.add_child(num); col.add_child(pila); const pie = texto(n, 'wd-gris', {x_align: CEN}); col.add_child(pie);
            aros.add_child(col); this._aros[k] = {col, aro, num, pie};
        }
        this.caja.add_child(aros);

        const graf = caja(FILA, 'wd-graficas', {x_expand: true});
        this._graf = {};
        for (const [k, n, c] of [['cpu', 'CPU', AZUL], ['gpu', 'GPU', VERDE]]) {
            const b = caja(COL, 'wd-hueco', {x_expand: true}), f = caja(FILA);
            f.add_child(texto(n, 'wd-gris', {x_expand: true, y_align: CEN}));
            const grados = texto('', 'wd-grados'), g = new Grafica(w, c);
            f.add_child(grados); b.add_child(f); b.add_child(g); graf.add_child(b);
            this._graf[k] = {b, g, grados};
        }
        this.caja.add_child(graf);

        this._discos = caja(COL, 'wd-discos', {x_expand: true}); this.caja.add_child(this._discos);
        const pie = caja(FILA, 'wd-pie', {x_expand: true, y_expand: true, y_align: FIN});
        this._red = texto('', 'wd-gris', {x_expand: true}); this._io = texto('', 'wd-gris');
        pie.add_child(this._red); pie.add_child(this._io); this.caja.add_child(pie);

        // Sensor de temperatura del procesador: Intel, AMD y placas ARM
        for (const d of listar('/sys/class/hwmon')) {
            if (['coretemp', 'k10temp', 'zenpower', 'cpu_thermal'].includes(leer(`/sys/class/hwmon/${d}/name`))) this._tcpu = `/sys/class/hwmon/${d}/temp1_input`;
        }
        // Grafica: AMD lo cuenta en /sys; NVIDIA con su programa. En un portatil NVIDIA no se pregunta: la despertaria cada vez
        for (const d of listar('/sys/class/drm')) {
            const r = `/sys/class/drm/${d}/device`;
            if (/^card\d+$/.test(d) && !this._amd && leer(`${r}/gpu_busy_percent`) !== '') {
                const hw = listar(`${r}/hwmon`)[0];
                this._amd = {uso: `${r}/gpu_busy_percent`, t: hw ? `${r}/hwmon/${hw}/temp1_input` : ''};
            }
        }
        this._nvidia = !this._amd && !w.portatil ? GLib.find_program_in_path('nvidia-smi') : null;
        const hay = !!(this._amd || this._nvidia);
        // Sin grafica que medir (casi todos los portatiles), su anillo es el de la bateria
        const bat = !hay && listar('/sys/class/power_supply').find(d => /^BAT/.test(d));
        if (bat) { this._bat = `/sys/class/power_supply/${bat}/capacity`; this._aros.gpu.pie.text = 'Batería'; }
        this._aros.gpu.col.visible = !!(hay || bat); this._graf.gpu.b.visible = hay;
    }

    _poner(k, v, alerta) { const a = this._aros[k]; a.aro.poner(v, alerta); a.num.text = `${Math.round(v * 100)}%`; }

    _gpu(uso, t) {
        if (isNaN(uso)) return;
        this._poner('gpu', uso / 100); this._graf.gpu.g.meter(uso / 100);
        this._graf.gpu.grados.text = isNaN(t) ? '' : `${Math.round(t)}°`;
    }

    mirar() {
        const a = this._antes, ahora = GLib.get_monotonic_time() / 1e6, dt = a.t ? ahora - a.t : 0;
        const c = leer('/proc/stat').split('\n')[0].split(/\s+/).slice(1, 9).map(Number), tot = c.reduce((x, y) => x + y, 0), libre = c[3] + c[4];
        if (a.tot && tot > a.tot) { const v = 1 - (libre - a.libre) / (tot - a.tot); this._poner('cpu', v); this._graf.cpu.g.meter(v); }
        const tc = this._tcpu ? Number(leer(this._tcpu)) / 1000 : 0;
        this._graf.cpu.grados.text = tc > 0 ? `${Math.round(tc)}°` : '';

        if (this._amd) this._gpu(Number(leer(this._amd.uso)), this._amd.t ? Number(leer(this._amd.t)) / 1000 : NaN);
        else if (this._nvidia && !this._preguntando) {
            this._preguntando = true;
            try {
                const p = Gio.Subprocess.new([this._nvidia, '--query-gpu=utilization.gpu,temperature.gpu', '--format=csv,noheader,nounits'], Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE);
                p.communicate_utf8_async(null, this._w.cancel, (o, r) => {
                    this._preguntando = false;
                    try { const [, s] = o.communicate_utf8_finish(r); if (this._w.vivo) this._gpu(...s.split('\n')[0].split(',').map(x => parseFloat(x))); } catch {}
                });
            } catch { this._nvidia = null; }
        }

        if (this._bat) { const b = Number(leer(this._bat)) / 100; this._poner('gpu', b, b <= 0.2); }

        const m = leer('/proc/meminfo'), kb = k => Number(m.match(new RegExp(`^${k}:\\s+(\\d+)`, 'm'))?.[1] ?? 0);
        if (kb('MemTotal')) this._poner('ram', 1 - kb('MemAvailable') / kb('MemTotal'));

        let baja = 0, sube = 0, lee = 0, escribe = 0;
        for (const l of leer('/proc/net/dev').split('\n')) {
            const [n, r] = l.trim().split(/:\s*/);
            if (!r || !GLib.file_test(`/sys/class/net/${n}/device`, GLib.FileTest.EXISTS)) continue;
            const v = r.split(/\s+/).map(Number); baja += v[0]; sube += v[8];
        }
        for (const l of leer('/proc/diskstats').split('\n')) {
            const v = l.trim().split(/\s+/);
            if (/^(sd[a-z]+|vd[a-z]+|nvme\d+n\d+|mmcblk\d+)$/.test(v[2] ?? '')) { lee += v[5] * 512; escribe += v[9] * 512; }
        }
        if (dt > 0) {
            const por = (x, y) => ritmo(Math.max(0, (x - y) / dt));
            this._red.text = `Red  ↓ ${por(baja, a.baja)}  ↑ ${por(sube, a.sube)}`;
            this._io.text = `Disco  ${por(lee + escribe, a.io)}`;
        }
        this._antes = {t: ahora, tot, libre, baja, sube, io: lee + escribe};

        const up = Number(leer('/proc/uptime').split(' ')[0]) / 60, h = Math.floor(up / 60);
        this._encendido.text = `Encendido hace ${h >= 24 ? `${Math.floor(h / 24)} d ${h % 24} h` : h ? `${h} h ${Math.floor(up % 60)} min` : `${Math.floor(up)} min`}`;
        if (!this._vueltas || this._vueltas++ % 10 === 0) { this._vueltas ||= 1; this._mirarDiscos(); }
    }

    _mirarDiscos() {
        const vistos = new Set(), lista = [];
        for (const l of leer('/proc/self/mounts').split('\n')) {
            const [dev, punto] = l.split(' ');
            if (!dev?.startsWith('/dev/') || dev.startsWith('/dev/loop') || /^\/(boot|efi|snap|var\/lib)/.test(punto) || vistos.has(dev)) continue;
            vistos.add(dev); lista.push(punto.replace(/\\040/g, ' '));
        }
        lista.sort((x, y) => x.length - y.length).splice(2);
        if (lista.join() !== this._lista) {
            this._lista = lista.join(); this._discos.destroy_all_children(); this._barras = new Map();
            for (const p of lista) {
                const b = caja(COL, 'wd-disco', {x_expand: true}), f = caja(FILA), barra = new St.Widget({style_class: 'wd-barra', x_expand: true}), dentro = new St.Widget({style_class: 'wd-lleno'});
                const nombre = p === '/' ? 'Este equipo' : p === '/home' ? 'Carpeta personal' : p.split('/').pop(), dato = texto('', 'wd-gris');
                f.add_child(texto(nombre, 'wd-fuerte', {x_expand: true})); f.add_child(dato); barra.add_child(dentro);
                b.add_child(f); b.add_child(barra); this._discos.add_child(b); this._barras.set(p, {dato, dentro});
            }
        }
        for (const p of lista) {
            Gio.File.new_for_path(p).query_filesystem_info_async('filesystem::size,filesystem::free', GLib.PRIORITY_LOW, this._w.cancel, (o, r) => {
                let i; try { i = o.query_filesystem_info_finish(r); } catch { return; }
                const b = this._w.vivo && this._barras.get(p), total = i.get_attribute_uint64('filesystem::size'), libre = i.get_attribute_uint64('filesystem::free');
                if (!b || !total) return;
                b.dato.text = `${talla(libre)} libres de ${talla(total)}`;
                b.dentro.width = Math.round((ANCHO - 40) * this._w.s * (1 - libre / total));
                if (p === '/') this._poner('disco', 1 - libre / total);
            });
        }
    }
}

// Codigos del tiempo de la OMM: nombre e icono de dia y de noche
const CIELO = c => c === 0 ? ['Despejado', 'sol', 'luna'] : c <= 2 ? ['Algo nublado', 'nubes-sol', 'nubes-luna'] : c === 3 ? ['Nublado', 'nube', 'nube'] : c <= 48 ? ['Niebla', 'niebla', 'niebla']
    : c <= 57 ? ['Llovizna', 'lluvia', 'lluvia'] : c <= 67 ? ['Lluvia', 'lluvia', 'lluvia'] : c <= 77 ? ['Nieve', 'nieve', 'nieve'] : c <= 82 ? ['Chubascos', 'lluvia', 'lluvia'] : c <= 86 ? ['Nieve', 'nieve', 'nieve'] : ['Tormenta', 'tormenta', 'tormenta'];

// Nada sale a internet hasta que se abre esta pagina por primera vez
class Tiempo {
    icono = 'tiempo-symbolic'; cada = 60;

    constructor(w) {
        this._w = w; this._visto = 0;
        this.caja = caja(COL, 'wd-pagina');
        this._ciudad = texto('Tiempo', 'wd-titulo'); this.caja.add_child(this._ciudad);
        const f = caja(FILA, 'wd-ahora', {x_expand: true}), d = caja(COL, '', {x_expand: true, y_align: CEN, x_align: FIN});
        this._grados = texto('–', 'wd-grande', {y_align: CEN}); this._dibujo = new St.Icon({icon_size: 46, x_align: FIN});
        this._estado = texto('Buscando tu zona…', 'wd-fuerte', {x_align: FIN}); this._extremos = texto('', 'wd-gris', {x_align: FIN});
        d.add_child(this._dibujo); d.add_child(this._estado); d.add_child(this._extremos);
        f.add_child(this._grados); f.add_child(d); this.caja.add_child(f);
        this._horas = caja(FILA, 'wd-hueco wd-horas', {x_expand: true}); this.caja.add_child(this._horas);
        this._dias = caja(COL, 'wd-dias', {x_expand: true}); this.caja.add_child(this._dias);
        this.caja.add_child(texto('Datos: Open-Meteo', 'wd-pie wd-gris', {y_expand: true, y_align: FIN, x_align: FIN}));
    }

    async _pedir(url) {
        this._red ??= new Soup.Session({timeout: 12});
        const m = Soup.Message.new('GET', url);
        const b = await new Promise((si, no) => this._red.send_and_read_async(m, GLib.PRIORITY_LOW, this._w.cancel, (s, r) => { try { si(s.send_and_read_finish(r)); } catch (e) { no(e); } }));
        if (m.get_status() !== Soup.Status.OK) throw new Error(`El servicio del tiempo responde ${m.get_status()}`);
        return JSON.parse(new TextDecoder().decode(b.get_data()));
    }

    // La ciudad de los ajustes o, si no hay, la zona aproximada de la conexion. Las coordenadas se redondean a unos 10 km
    async _donde() {
        const c = this._w.ajustes.ciudad;
        if (c) {
            const r = (await this._pedir(`https://geocoding-api.open-meteo.com/v1/search?count=1&language=es&name=${encodeURIComponent(c)}`)).results?.[0];
            if (!r) throw new Error(`No encuentro la ciudad ${c}`);
            return [r.name, r.latitude, r.longitude];
        }
        const r = await this._pedir('https://get.geojs.io/v1/ip/geo.json');
        return [r.city || r.region || 'Tu zona', Number(r.latitude), Number(r.longitude)];
    }

    mirar() {
        const t = GLib.get_monotonic_time() / 1e6;
        if (this._pidiendo || t < this._visto) return;
        this._pidiendo = true;
        this._traer().then(() => { this._visto = t + 1800; }).catch(e => {
            if (!this._w.vivo) return;
            this._visto = t + 120;
            if (!this._hay) this._estado.text = 'Sin conexión';
            console.log(`Widget del tiempo: ${e.message}`);
        }).finally(() => { this._pidiendo = false; });
    }

    async _traer() {
        this._sitio ??= await this._donde();
        const [nombre, la, lo] = this._sitio;
        const d = await this._pedir(`https://api.open-meteo.com/v1/forecast?latitude=${la.toFixed(1)}&longitude=${lo.toFixed(1)}&current=temperature_2m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=5`);
        if (!this._w.vivo) return;
        this._hay = true;
        const w = this._w, g = v => `${Math.round(v)}°`, pinta = (c, dia) => CIELO(c)[dia ? 1 : 2], D = d.daily;
        this._ciudad.text = nombre; this._grados.text = g(d.current.temperature_2m);
        this._dibujo.gicon = Gio.icon_new_for_string(`${w.ruta}/iconos/${pinta(d.current.weather_code, d.current.is_day)}.svg`);
        this._estado.text = CIELO(d.current.weather_code)[0]; this._extremos.text = `Máx. ${g(D.temperature_2m_max[0])}  Mín. ${g(D.temperature_2m_min[0])}`;
        this._horas.destroy_all_children(); this._dias.destroy_all_children();
        const i0 = Math.max(0, d.hourly.time.findIndex(x => x > d.current.time) - 1);
        for (let i = i0; i < i0 + 6; i++) {
            const c = caja(COL, 'wd-hora', {x_expand: true});
            c.add_child(texto(i === i0 ? 'Ahora' : d.hourly.time[i].slice(11, 13), 'wd-gris', {x_align: CEN}));
            const ic = icono(w, pinta(d.hourly.weather_code[i], d.hourly.is_day[i]), 22); ic.x_align = CEN; c.add_child(ic);
            c.add_child(texto(g(d.hourly.temperature_2m[i]), 'wd-fuerte', {x_align: CEN})); this._horas.add_child(c);
        }
        const min = Math.min(...D.temperature_2m_min), max = Math.max(...D.temperature_2m_max), largo = 128 * w.s;
        D.time.slice(0, 4).forEach((dia, i) => {
            const f = caja(FILA, 'wd-dia', {x_expand: true}), barra = new St.Widget({style_class: 'wd-barra', width: largo, y_align: CEN}), b = new St.Widget({style_class: 'wd-calor'});
            const n = GLib.DateTime.new_from_iso8601(`${dia}T12:00:00Z`, null).format('%a');
            f.add_child(texto(i ? n.charAt(0).toUpperCase() + n.slice(1) : 'Hoy', 'wd-fuerte', {width: 46 * w.s, y_align: CEN}));
            f.add_child(icono(w, pinta(D.weather_code[i], 1), 20));
            f.add_child(texto(g(D.temperature_2m_min[i]), 'wd-gris wd-min', {x_expand: true, x_align: FIN, y_align: CEN}));
            b.width = Math.max(6 * w.s, Math.round((D.temperature_2m_max[i] - D.temperature_2m_min[i]) / Math.max(1, max - min) * largo));
            b.x = Math.min(largo - b.width, Math.round((D.temperature_2m_min[i] - min) / Math.max(1, max - min) * largo));
            barra.add_child(b); f.add_child(barra); f.add_child(texto(g(D.temperature_2m_max[i]), 'wd-fuerte wd-max', {y_align: CEN}));
            this._dias.add_child(f);
        });
    }
}

const PAGINAS = [Sistema, Tiempo];

export class Widgets {
    constructor(ruta, portatil) {
        this.ruta = ruta; this.portatil = portatil; this.vivo = true; this.oscuro = true;
        this.cancel = new Gio.Cancellable();
        this.ajustes = {mostrar: true, lado: 'derecha', pagina: 0, ciudad: ''};
        try { Object.assign(this.ajustes, JSON.parse(leer(AJUSTES) || '{}')); } catch { console.log('Widget: widget.json no se entiende'); }
        if (!this.ajustes.mostrar) return;
        this.s = St.ThemeContext.get_for_stage(global.stage).scale_factor;
        const W = ANCHO * this.s, H = ALTO * this.s;

        // Lo que se ve va debajo de las ventanas; como el escritorio de iconos lo tapa, el clic lo recoge un boton invisible encima
        this.tarjeta = new St.Widget({style_class: 'wd-tarjeta', width: W, height: H});
        this._clip = new St.Widget({width: W, height: H, clip_to_allocation: true});
        this.tarjeta.add_child(this._clip);
        this._paginas = PAGINAS.map(P => new P(this));
        for (const p of this._paginas) { p.caja.set_size(W, H); p.caja.set_pivot_point(0.5, 0.5); this._clip.add_child(p.caja); }
        this._boton = new St.Bin({style_class: 'wd-boton', child: new St.Icon({icon_size: 15})});
        this.tarjeta.add_child(this._boton);
        Main.layoutManager._backgroundGroup.add_child(this.tarjeta);

        this._capa = new St.Button({width: 36 * this.s, height: 36 * this.s, accessible_name: 'Cambiar de widget'});
        Main.uiGroup.insert_child_above(this._capa, global.window_group);
        this._capa.connect('clicked', () => this.ir((this._i + 1) % this._paginas.length));
        this._capa.connect('notify::hover', () => this._boton[this._capa.hover ? 'add_style_class_name' : 'remove_style_class_name']('encima'));

        this._i = Math.min(this._paginas.length - 1, Math.max(0, Math.round(Number(this.ajustes.pagina) || 0)));
        this._pos = new St.Adjustment({actor: this.tarjeta, lower: 0, upper: this._paginas.length, value: this._i});
        this._pos.connect('notify::value', () => this._colocarPaginas());
        this._colocarPaginas(); this._marcar(); this._colocar();

        const tapa = () => this._tapado();
        Main.layoutManager.connectObject('monitors-changed', () => this._colocar(), this);
        global.display.connectObject('restacked', tapa, 'grab-op-end', tapa, 'in-fullscreen-changed', tapa, this);
        global.workspace_manager.connectObject('active-workspace-changed', tapa, this);
        Main.overview.connectObject('showing', tapa, 'hidden', tapa, this);
        Main.sessionMode.connectObject('updated', tapa, this);
        this._tic = GLib.timeout_add_seconds(GLib.PRIORITY_LOW, CADA, () => { this._mirar(); return GLib.SOURCE_CONTINUE; });
        this._mirar();
        // La carga del procesador sale de comparar dos lecturas: la segunda, enseguida
        this._primera = GLib.timeout_add(GLib.PRIORITY_LOW, 900, () => { this._primera = 0; this._mirar(); return GLib.SOURCE_REMOVE; });
        this.tarjeta.opacity = 0;
        this.tarjeta.ease({opacity: 255, duration: this.animar(500), mode: Clutter.AnimationMode.EASE_OUT_QUAD});
    }

    animar(ms) { return St.Settings.get().enable_animations ? ms : 0; }

    modo(oscuro) {
        this.oscuro = oscuro;
        const r = a => { if (a instanceof St.DrawingArea) a.queue_repaint(); a.get_children().forEach(r); };
        if (this.tarjeta) r(this.tarjeta);
    }

    _colocar() {
        const m = Main.layoutManager.primaryMonitor; if (!m) return;
        const M = MARGEN * this.s, W = ANCHO * this.s;
        const x = this.ajustes.lado === 'izquierda' ? m.x + M : m.x + m.width - W - M, y = m.y + Main.panel.height + M;
        this.tarjeta.set_position(x, y); this._capa.set_position(x + W - 46 * this.s, y + 10 * this.s);
        // En una pantalla donde no cabe, no se pone
        this.tarjeta.visible = m.height - Main.panel.height > (ALTO + 2 * MARGEN + 90) * this.s;
        this._boton.set_position(W - 42 * this.s, 14 * this.s);
        this._tapado();
    }

    // El boton solo recoge clics si no tiene ninguna ventana encima, y si una cubre todo el widget se deja de medir
    _tapado() {
        const [x, y] = this.tarjeta.get_position(), [w, h] = this.tarjeta.get_size(), [cx, cy] = this._capa.get_position(), c = this._capa.width;
        let toca = false, cubre = false;
        for (const a of global.get_window_actors()) {
            const v = a.meta_window;
            if (!v || v.minimized || !v.showing_on_its_workspace() || !v.located_on_workspace(global.workspace_manager.get_active_workspace())) continue;
            if (v.window_type === Meta.WindowType.DESKTOP || v.title?.startsWith('@!') || v.get_gtk_application_id?.()?.startsWith('com.rastersoft.ding')) continue;
            const f = v.get_frame_rect();
            if (f.x < cx + c && f.x + f.width > cx && f.y < cy + c && f.y + f.height > cy) toca = true;
            if (f.x <= x && f.y <= y && f.x + f.width >= x + w && f.y + f.height >= y + h) cubre = true;
        }
        const fuera = !this.tarjeta.visible || Main.overview.visible || Main.sessionMode.isLocked;
        this._capa.visible = !fuera && !toca;
        this._quieto = fuera || cubre;
    }

    _mirar() {
        this._tapado();
        if (this._quieto) return;
        this._vez = (this._vez ?? 0) + 1;
        const p = this._paginas[this._i];
        if (this._vez * CADA >= p.cada || p !== this._ultima) { this._vez = 0; this._ultima = p; p.mirar(); }
    }

    _colocarPaginas() {
        const H = ALTO * this.s, v = this._pos.value;
        this._paginas.forEach((p, i) => {
            const d = i - v, l = Math.min(1, Math.abs(d));
            p.caja.visible = l < 1;
            p.caja.translation_y = Math.round(d * H);
            p.caja.opacity = Math.round(255 * (1 - l) ** 1.4);
            p.caja.scale_x = p.caja.scale_y = 1 - 0.12 * l;
        });
    }

    _marcar() {
        const sig = this._paginas[(this._i + 1) % this._paginas.length];
        this._boton.child.gicon = Gio.icon_new_for_string(`${this.ruta}/iconos/${sig.icono}.svg`);
    }

    ir(i) {
        i = Math.min(this._paginas.length - 1, Math.max(0, i));
        const cambia = i !== this._i;
        this._i = i;
        this._pos.ease(i, {duration: this.animar(420), mode: Clutter.AnimationMode.EASE_OUT_QUINT});
        if (!cambia) return;
        this._marcar(); this._mirar();
        this.ajustes.pagina = i;
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(AJUSTES), 0o755);
            GLib.file_set_contents(AJUSTES, `${JSON.stringify(this.ajustes, null, 2)}\n`);
        } catch (e) { console.log(`Widget: no se pudo guardar la pagina: ${e.message}`); }
    }

    destroy() {
        this.vivo = false; this.cancel.cancel();
        if (this._primera) { GLib.source_remove(this._primera); this._primera = 0; }
        if (this._tic) { GLib.source_remove(this._tic); this._tic = 0; }
        for (const o of [Main.layoutManager, global.display, global.workspace_manager, Main.overview, Main.sessionMode]) o.disconnectObject(this);
        this._capa?.destroy(); this.tarjeta?.destroy();
        this._capa = this.tarjeta = null;
    }
}
