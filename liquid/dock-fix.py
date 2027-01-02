# Dash2Dock Animated moves the name of the app on every frame, following the icon while it grows: it trembles.
# Here it stays still: whole pixels, never lower than where it already was, and sideways only if the icon really moves.
# Runs again from glass.sh, because an update of the extension brings the original file back
import os
f=os.path.expanduser('~/.local/share/gnome-shell/extensions/dash2dock-lite@icedman.github.com/animator.js')
A="          let lsz = icon._label.get_transformed_size();\n"
B="        if (hideLabel && icon._label) {\n"
if os.path.exists(f):
    t=open(f).read()
    if 'liquid4gnome' in t: print('dock-fix: already there')
    elif t.count(A)!=1 or t.count(B)!=1: print('dock-fix: this version of the dock is different, left as it was')
    else:
        t=t.replace(A,"          // liquid4gnome: own size, without the animation\n          let lsz = [icon._label.width, icon._label.height];\n")
        t=t.replace(B,"""        // liquid4gnome: the name stays still over its icon
        if (icon === hoveredIcon && icon._label && !vertical) {
          let l = icon._label, h = this._labelHold;
          let bottom = dock._position == DockPosition.BOTTOM;
          if (!h || h.label !== l || h.w !== l.width) {
            h = this._labelHold = { label: l, w: l.width, x: Math.round(l.x), y: Math.round(l.y) };
          }
          if (Math.abs(l.x - h.x) > 6) h.x = Math.round(l.x);
          h.y = bottom ? Math.min(h.y, Math.round(l.y)) : Math.max(h.y, Math.round(l.y));
          l.x = h.x;
          l.y = h.y;
        } else if (this._labelHold && this._labelHold.label === icon._label) {
          this._labelHold = null;
        }

"""+B)
        open(f+'.tmp','w').write(t); os.replace(f+'.tmp',f); print('dock-fix: ok')
