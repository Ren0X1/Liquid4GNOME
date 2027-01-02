# Look and motion of the dock (Dash2Dock Animated): sizes, launcher tile, and the patches its animation needs.
# The glass itself is put by notch-mac@local, with the lens of Blur my Shell.
# Runs again from glass.sh, because an update of the extension brings the original files back
import os,subprocess
H=os.path.expanduser('~'); D=H+'/.local/share/gnome-shell/extensions/dash2dock-lite@icedman.github.com'; V='liquid4gnome 2'
P={}
# The frames follow the screen instead of a 15 ms timer of its own, and get the time that really passed
P['timer.js']=[("import GLib from 'gi://GLib';\n","import GLib from 'gi://GLib';\nimport Clutter from 'gi://Clutter'; // "+V+"\n"),
("    this._time = 0;\n    this._timeoutId = GLib.timeout_add(","""    this._time = 0;
    if (this._resolution <= 20) {
      this._last = GLib.get_monotonic_time();
      this._timeline = new Clutter.Timeline({ actor: global.stage, duration: 1000, repeat_count: -1 });
      this._timeline.connect('new-frame', () => {
        let now = GLib.get_monotonic_time();
        this._step = Math.min(40, Math.max(1, (now - this._last) / 1000));
        this._last = now;
        this.onUpdate();
      });
      this._timeoutId = -1;
      this._timeline.start();
      this._hibernating = false;
      this.onStart();
      return;
    }
    this._timeoutId = GLib.timeout_add("""),
("    GLib.source_remove(this._timeoutId);\n","    if (this._timeline) {\n      this._timeline.stop();\n      this._timeline = null;\n    } else GLib.source_remove(this._timeoutId);\n"),
("        s.onUpdate(s, this._resolution);\n","        s.onUpdate(s, this._step || this._resolution);\n")]
P['dock.js']=[("""              this.animate(s._delay);
            },
            this.animationInterval,""","""              // """+V+"""
              s._time = 0;
              this.animate(this.extension._hiTimer._step || s._delay);
            },
            1,""")]
B="        if (hideLabel && icon._label) {\n"
P['animator.js']=[
# One amount for the whole dock, on a spring, and the pointer followed as it is: no steps, no icon by icon delays
("    dock._nearestIcon = nearestIcon;\n","""    dock._nearestIcon = nearestIcon;

    // """+V+""": the dock swells and settles as one piece
    const spring = (o, x, v, target, tau) => {
      let w = 1 / tau;
      let d = o[x] - target;
      let t = (o[v] + w * d) * dt;
      let e = Math.exp(-w * dt);
      o[x] = target + (d + t) * e;
      o[v] = (o[v] - w * t) * e;
    };
    let L = (this._l4g ||= { a: 0, v: 0, p: 0, sx: null, sy: null, vx: 0, vy: 0 });
    let along = vertical ? py : px;
    if (nearestIcon) {
      L.p = L.a < 0.02 ? along : L.p + (along - L.p) * (1 - Math.exp(-dt / 14));
    }
    spring(L, 'a', 'v', nearestIcon ? 1 : 0, nearestIcon ? 42 : 60);
    let swelling = L.a > 0.002;
"""),
("""      let dx = original_pos[0] - px;
      if (vertical) {
        dx = original_pos[1] - py;
      }
""","      let dx = original_pos[vertical ? 1 : 0] - L.p;\n"),
("      if (dx * dx < threshold * threshold && nearestIcon) {\n","      if (dx * dx < threshold * threshold && swelling) {\n"),
("""          scale = scaleAtMax * Ease(hoverProgress);
          if (scale < 1) scale = 1;
""","          scale = 1 + magnify * L.a * (0.5 - 0.5 * Math.cos(Math.PI * hoverProgress));\n"),
("      if (scale > 1.1) {\n","      if (scale > 1) {\n"),
("""        let offset = Math.floor(
          1.25 * (scale - 1) * iconSize * scaleFactor * spread * 0.5
        );
""","        let offset = (scale - 1) * iconSize * scaleFactor * 0.5;\n"),
# The point under the mouse does not move, also at both ends
("    if (nearestIcon) {\n      nearestIcon._targetScale += 0.1;\n","""    if (swelling && iconTable.length) {
      let k = vertical ? 1 : 0;
      let shift = iconTable[0]._translate;
      for (let i = 0; i < iconTable.length; i++) {
        let c = iconTable[i]._pos[k];
        if (c > L.p) {
          if (i > 0) {
            let b = iconTable[i - 1];
            let f = (L.p - b._pos[k]) / Math.max(1, c - b._pos[k]);
            shift = b._translate + (iconTable[i]._translate - b._translate) * f;
          }
          break;
        }
        shift = iconTable[i]._translate;
      }
      iconTable.forEach((icon) => (icon._translate -= shift));
    }
    // eslint-disable-next-line no-constant-condition
    if (false) {
      nearestIcon._targetScale += 0.1;
"""),
("    let lockPosition =\n      didScale &&","    let lockPosition =\n      false && didScale &&"),
("""        if (deltaMag < mag) {
          appliedVector = currentPosition.add(deltaVector);
        }
""","""        if (mag > 0.05) {
          let k = 1 - Math.exp(-dt / 16);
          appliedVector = new Vector([
            currentPosition.x + (targetPosition.x - currentPosition.x) * k,
            currentPosition.y + (targetPosition.y - currentPosition.y) * k,
            0,
          ]);
        }
"""),
("      if (dock.animation_fps > 0) {\n        icon._icon.translationX = translationX;","      // eslint-disable-next-line no-constant-condition\n      if (true) {\n        icon._icon.translationX = translationX;"),
("        let targetSize = unscaledIconSize * icon._targetScale;\n","        // the icon gives a little under the click\n        let targetSize = unscaledIconSize * icon._targetScale * (icon._appwell?.pressed ? 0.88 : 1);\n"),
("          let appliedSize = deltaSize;\n","          let appliedSize = dst * (1 - Math.exp(-dt / 16));\n"),
# The name: it appears sooner, in whole pixels, never lower than where it was, and glides sideways
("          icon === hoveredIcon &&\n          icon._label &&\n","          icon === hoveredIcon &&\n          dock._nearestIcon &&\n          icon._label &&\n"),
("this._dwellTick > 450","this._dwellTick > 160"),
("          let lsz = icon._label.get_transformed_size();\n","          let lsz = [icon._label.width, icon._label.height];\n"),
(B,"""        if (icon === hoveredIcon && dock._nearestIcon && icon._label && !vertical) {
          let l = icon._label, h = this._labelHold;
          let bottom = dock._position == DockPosition.BOTTOM;
          if (!h || h.label !== l || h.w !== l.width || l.opacity < 30) {
            h = this._labelHold = { label: l, w: l.width, x: l.x, y: Math.round(l.y) };
          }
          if (Math.abs(l.x - h.x) > 1.5) h.x += (l.x - h.x) * (1 - Math.exp(-dt / 50));
          h.y = bottom ? Math.min(h.y, Math.round(l.y)) : Math.max(h.y, Math.round(l.y));
          l.x = Math.round(h.x);
          l.y = h.y;
        } else if (this._labelHold && this._labelHold.label === icon._label) {
          this._labelHold = null;
        }

"""+B),
# Hiding and coming back: same spring, the same speed on any screen
("""        let v3 = v2.add(dst.multiplyScalar(speed));
        translationX = v3.x;
        translationY = v3.y;
""","""        if (L.sx === null) {
          L.sx = v2.x;
          L.sy = v2.y;
        }
        spring(L, 'sx', 'vx', targetX, dock._hidden ? 75 : 58);
        spring(L, 'sy', 'vy', targetY, dock._hidden ? 75 : 58);
        if (Math.abs(L.sx - targetX) + Math.abs(L.sy - targetY) < 0.3) {
          L.sx = targetX;
          L.sy = targetY;
          L.vx = L.vy = 0;
        } else didScale = true;
        translationX = L.sx;
        translationY = L.sy;
"""),
("    if (didFadeIn || didScale || dock._dragging || didBounce) {\n","    if (didFadeIn || didScale || swelling || dock._dragging || didBounce) {\n"),
# Launch: jumps like a ball, each one lower, instead of going up in a straight line
("          let res = Linear.easeNone(f._time, 0, travel, f._duration);\n","          let res = travel * f._amp * Math.sin((Math.PI / 2) * Math.min(1, f._time / f._duration));\n"),
("          let res = Bounce.easeOut(f._time, travel, -travel, f._duration);\n","          let res = travel * f._amp * Math.cos((Math.PI / 2) * Math.min(1, f._time / f._duration));\n"),
("    let t = 250;\n","    let t = 270;\n"),("        _duration: t * 3,\n","        _duration: t,\n"),
("          ...b,\n        });","          ...b,\n          _amp: [1, 0.55, 0.25][i] ?? 1,\n        });")]
# The box was not centred on the icons (10 px above them and 21 below) and did not cover the ones that grow at the ends
P['dockItems.js']=[("        this.height -= az * (1 + vertical);\n","""        this.height -= az * (1 + vertical);

        // """+V+"""
        let fp = first.get_transformed_position();
        if (!vertical && !isNaN(fp[1])) {
          let size = iconSize * scaleFactor;
          let grow = (i) => Math.max(0, ((i._targetSize || size) - size) / 2);
          let x0 = this.x - grow(first) - size * 0.06;
          let x1 = this.x + this.width + grow(last) + size * 0.06;
          this.x = Math.round(x0);
          this.width = Math.round(x1) - Math.round(x0);
          this.height = Math.round((size * 1.46) / 2) * 2;
          this.y = Math.round(fp[1] + first.height / 2 - dock.y - this.height / 2);
        }
""")]
def poner(nombre,cambios):
    f=f'{D}/{nombre}'; o=f+'.original'; t=open(f).read()
    if V in t: return 'already there'
    if 'liquid4gnome' in t:
        # the first version of this patch kept no copy: undo it
        viejo={'animator.js':[("          // liquid4gnome: own size, without the animation\n          let lsz = [icon._label.width, icon._label.height];\n","          let lsz = icon._label.get_transformed_size();\n")]}.get(nombre,[])
        for a,b in viejo: t=t.replace(a,b)
        for ini,fin in (("        // liquid4gnome: the name stays still over its icon\n",B),("\n        // liquid4gnome: same space above and below the icons\n","\n        if (panel_mode) {\n")):
            if ini in t: i=t.index(ini); t=t[:i]+t[t.index(fin,i):]
    mal=[a[:60] for a,_ in cambios if t.count(a)!=1]
    if mal: return f'this version of the dock is different, left as it was {mal}'
    open(o,'w').write(t)
    for a,b in cambios: t=t.replace(a,b)
    open(f+'.tmp','w').write(t); os.replace(f+'.tmp',f); return 'ok'
if os.path.isdir(D):
    for n,c in P.items(): print('dock',n+':',poner(n,c))
    # The launcher as a tile, the same size as the other icons. An icons.json of your own stays
    c=H+'/.config/d2da'; os.makedirs(c,exist_ok=True)
    puntos=''.join(f'<circle cx="{x}" cy="{y}" r="5.6" fill="#fff"/>' for x in (31,50,69) for y in (31,50,69))
    open(c+'/liquid4gnome-apps.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 100 100"><rect x="6.5" y="6.5" width="87" height="87" rx="21" fill="#fff" fill-opacity=".2" stroke="#fff" stroke-opacity=".36" stroke-width="1.4"/>{puntos}</svg>')
    if not os.path.exists(c+'/icons.json'): open(c+'/icons.json','w').write('{"icons": {"view-app-grid-symbolic": "liquid4gnome-apps.svg"}, "apps": {}}\n')
    # The plain background is what shows until the next login, when the glass loads, or without Blur my Shell
    for k,v in {'icon-size':0.22,'icon-spacing':0.0,'animation-magnify':0.36,'animation-spread':0.75,'animation-rise':0.1,'animation-fps':0,'edge-distance':0.6,'dock-padding':0.5,
      'border-thickness':0,'background-color':'(0.07, 0.08, 0.1, 0.72)','border-radius':8,'blur-background':'false','icon-shadow':'false','open-app-animation':'true','lamp-app-animation':'true','autohide-dash':'true','running-indicator-style':2,
      'apps-icon':'true','apps-icon-front':'true','trash-icon':'true','mounted-icon':'false','calendar-icon':'true','separator-thickness':1,'separator-color':'(1.0, 1.0, 1.0, 0.32)'}.items():
        subprocess.run(['gsettings','--schemadir',D+'/schemas','set','org.gnome.shell.extensions.dash2dock-lite',k,str(v)],check=False)
