# Boot splash frames: glass ring in the distro colour, logo in white
import gi,os,math
gi.require_version('GdkPixbuf','2.0')
from gi.repository import GdkPixbuf,Gio,GLib
D=os.path.expanduser('~/.local/share/liquid4gnome/boot/liquid4gnome'); os.makedirs(D,exist_ok=True)
def guardar(svg,w,h,f):
    s=Gio.MemoryInputStream.new_from_bytes(GLib.Bytes.new(svg.encode())); GdkPixbuf.Pixbuf.new_from_stream_at_scale(s,w,h,True,None).savev(f'{D}/{f}','png',[],[])
import json
M=json.load(open(os.path.expanduser('~/.local/share/liquid4gnome/brand.json'))); V=[int(M['color'][i:i+2],16) for i in (1,3,5)]
if M['id']=='linux': V=[143,163,189]
K=[round(c+(255-c)*.35) for c in V]
N=60; T=72; R=28; C=36
for k in range(N):
    a0=k*360/N; g=''
    # glass track
    g+=f'<circle cx="{C}" cy="{C}" r="{R}" fill="none" stroke="#ffffff" stroke-opacity=".10" stroke-width="4.5"/>'
    P=56; L=250
    for i in range(P):
        a=a0-L*(1-i/P); b=a+L/P+1.2; o=(i/P)**1.7
        x=lambda t:(C+R*math.cos(math.radians(t-90)),C+R*math.sin(math.radians(t-90)))
        p,q=x(a),x(b); r,v,z=[int(a+(b-a)*(i/P)) for a,b in zip(V,K)]
        g+=f'<path d="M{p[0]:.2f} {p[1]:.2f}A{R} {R} 0 0 1 {q[0]:.2f} {q[1]:.2f}" fill="none" stroke="rgb({r},{v},{z})" stroke-opacity="{o:.3f}" stroke-width="4.5"/>'
    h=(C+R*math.cos(math.radians(a0-90)),C+R*math.sin(math.radians(a0-90)))
    g+=f'<circle cx="{h[0]:.2f}" cy="{h[1]:.2f}" r="5.4" fill="rgb({K[0]},{K[1]},{K[2]})" fill-opacity=".28"/><circle cx="{h[0]:.2f}" cy="{h[1]:.2f}" r="3.1" fill="#fff"/>'
    guardar(f'<svg xmlns="http://www.w3.org/2000/svg" width="{T}" height="{T}" viewBox="0 0 {T} {T}">{g}</svg>',T,T,f'throbber-{k+1:04d}.png')
import re,shutil
G=re.search(r'<path.*/>',open(f"{os.path.expanduser('~/.local/share/liquid4gnome/logos')}/{M['id']}-symbolic.svg").read()).group(0)
guardar(f'<svg xmlns="http://www.w3.org/2000/svg" width="150" height="150" viewBox="0 0 100 100">{G}</svg>',150,150,'watermark.png')
# two-step refuses to show anything without lock.png, even when no disk asks for a password
guardar('<svg xmlns="http://www.w3.org/2000/svg" width="26" height="34" viewBox="0 0 26 34"><path d="M6 15V10a7 7 0 0 1 14 0v5" fill="none" stroke="#fff" stroke-width="3"/><rect x="2" y="14" width="22" height="18" rx="4.5" fill="#fff"/></svg>',26,34,'lock.png')
open(D+'/../logo.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 100 100">{G}</svg>')
