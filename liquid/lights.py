#!/usr/bin/env python3
# Keyboard and mouse lights in the colour of the wallpaper, through the OpenRGB server. Started by lights.sh
# Keyboards breathe; the rest holds a steady colour, so nothing is sent to a mouse while you use it. The Rival 600 breathes by itself.
# lights.py PHOTO.jpg    prints the colour it would pick
import colorsys, fcntl, glob, json, math, os, subprocess, sys, time
E = os.path.dirname(os.path.realpath(__file__)); sys.path.insert(0, E + '/lights-lib')
from PIL import Image
PERIOD, FPS, FADE = 6.0, 30, 2.0      # seconds per breath, updates per second, seconds to go from one colour to the next
STATE = os.path.join(os.environ.get('XDG_STATE_HOME') or os.path.expanduser('~/.local/state'), 'liquid4gnome-lights.json')

def colour(path):
    """The most present vivid hue of the photo, pushed up because LEDs wash out soft colours"""
    i = Image.open(path); i.draft('RGB', (160, 90)); i = i.convert('RGB').resize((96, 54)); raw = i.tobytes(); B = [[0, 0, 0, 0] for _ in range(24)]
    for n in range(0, len(raw), 3):
        r, g, b = raw[n:n + 3]; h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if s < .12 or v < .12: continue
        w = s ** 1.5 * v; k = B[int(h * 24) % 24]; k[0] += w; k[1] += r * w; k[2] += g * w; k[3] += b * w
    t = [B[n - 1][0] * .5 + B[n][0] + B[(n + 1) % 24][0] * .5 for n in range(24)]; k = B[t.index(max(t))]
    if not k[0]: return (255, 255, 255)
    h, s, _ = colorsys.rgb_to_hsv(*(x / k[0] / 255 for x in k[1:]))
    return tuple(round(255 * x) for x in colorsys.hsv_to_rgb(h, min(1, .55 + s * .6), 1))

def rival600_packet(led, rgb):
    """Black - colour - black, repeated by the mouse itself. Same bytes as rivalcfg; without its save command nothing goes to the mouse's memory"""
    h = bytearray(28); h[0] = h[5] = led; h[6:8] = int(PERIOD * 1000).to_bytes(2, 'little'); h[27] = 3
    return bytes([0x05, 0x00]) + bytes(h) + bytes(3) + bytes(4) + bytes(rgb) + bytes([127]) + bytes([0, 0, 0, 128])

def rival600(rgb):
    """OpenRGB lists the SteelSeries Rival 600 but the mouse ignores its colours, so it is spoken to directly"""
    for h in glob.glob('/sys/class/hidraw/hidraw*'):
        try: ids = open(h + '/device/uevent').read().upper()
        except OSError: continue
        if not ('00001038:00001724' in ids or '00001038:0000172E' in ids) or not os.path.realpath(h + '/device/..').endswith(':1.0'): continue
        try:
            with open('/dev/' + os.path.basename(h), 'r+b', buffering=0) as f:
                for led in range(8):
                    b = bytearray(b'\0' + rival600_packet(led, rgb)); fcntl.ioctl(f, 0xC0004806 | len(b) << 16, b); time.sleep(.05)   # HIDIOCSFEATURE
            say('Rival 600 #%02x%02x%02x' % tuple(rgb))
        except OSError as x: say('Rival 600:', x)

say = lambda *a: print(*a, flush=True)
if len(sys.argv) > 1: print('#%02x%02x%02x' % colour(sys.argv[1])); sys.exit()

from gi.repository import Gio, GLib
from openrgb import OpenRGBClient
from openrgb.utils import DeviceType, RGBColor
bg = Gio.Settings.new('org.gnome.desktop.background'); ui = Gio.Settings.new('org.gnome.desktop.interface')

def wallpaper():
    while GLib.MainContext.default().iteration(False): pass
    u = bg.get_string('picture-uri-dark' if ui.get_string('color-scheme') == 'prefer-dark' else 'picture-uri') or bg.get_string('picture-uri')
    return Gio.File.new_for_uri(u).get_path() if u else None

def usb():
    r = set()
    for d in glob.glob('/sys/bus/usb/devices/*/devnum'):
        try: r.add((d, open(d).read()))
        except OSError: pass
    return r

def known():
    try: return set(json.load(open(STATE)))
    except Exception: return set()

def connect(tries=[0]):
    """At login the server can start before it is allowed to open the keyboard, and it only looks once: it is restarted if something it knows is missing"""
    while True:
        try: c = OpenRGBClient('127.0.0.1', 6742, 'liquid4gnome')
        except Exception: time.sleep(2); continue
        d = [x for x in c.devices if any(m.name == 'Direct' for m in x.modes)]; n = {x.name for x in d}; missing = known() - n
        if (d and not missing) or tries[0] >= 3:
            tries[0] = 0
            if n - known(): os.makedirs(os.path.dirname(STATE), exist_ok=True); json.dump(sorted(n | known()), open(STATE, 'w'))
            if missing: say('not found:', ', '.join(sorted(missing)))
            d = [x for x in d if 'Rival 600' not in x.name]
            for x in d: x.set_mode('Direct')
            say('lights:', ', '.join(sorted(n)) or 'none'); return c, d
        tries[0] += 1; say('missing:', ', '.join(sorted(missing)) or 'everything', '- restarting the server'); c.disconnect()
        subprocess.run(['systemctl', '--user', 'restart', 'openrgb-server.service']); time.sleep(3 + 4 * tries[0])

now = goal = None; photo = None
while True:
    try:
        cli, devs = connect(); plugged = usb(); keys = [d for d in devs if d.type == DeviceType.KEYBOARD]; rest = [d for d in devs if d not in keys]
        start = time.monotonic(); look = 0; mouse = None; step = 0; origin = now; since = start; sent = None
        while True:
            t = time.monotonic()
            if t >= look:
                look = t + 1; p = wallpaper()
                if p != photo:
                    photo = p
                    try: new = colour(p); say(os.path.basename(p), '#%02x%02x%02x' % new)
                    except Exception as x: say('no colour for', p, x); new = goal or (255, 255, 255)
                    origin = now or new; goal = new; since = t
                if usb() != plugged: say('USB devices changed'); time.sleep(3); subprocess.run(['systemctl', '--user', 'restart', 'openrgb-server.service']); time.sleep(4); break
            if goal is None: time.sleep(1); continue
            if goal != mouse: rival600(goal); mouse = goal; t = time.monotonic()
            f = min(1, (t - since) / FADE); now = tuple(a + (b - a) * f for a, b in zip(origin or goal, goal))
            k = ((1 - math.cos(2 * math.pi * (t - start) / PERIOD)) / 2) ** 1.6
            for d in keys: d.set_colors([RGBColor(*(int(v * k) for v in now))] * len(d.leds), fast=True)
            step += 1; c = tuple(round(v) for v in now)
            if c != sent and (f == 1 or step % 6 == 0):
                sent = c
                for d in rest: d.set_colors([RGBColor(*c)] * len(d.leds), fast=True)
            time.sleep(1 / FPS if keys or f < 1 else 1)
        cli.disconnect()
    except Exception as x: say('reconnecting:', type(x).__name__, x); time.sleep(3)
