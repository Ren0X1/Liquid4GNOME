# "Cristal" icon theme: inherits MacTahoe-dark and replaces the Apple logos with original drawings and the distro logo
import os,glob,math
H=os.path.expanduser('~'); D=H+'/.local/share/icons/Cristal'; B=H+'/.local/share/icons/MacTahoe/apps/scalable/'
for d in ('apps/scalable','apps/symbolic','places/scalable','places/symbolic'): os.makedirs(f'{D}/{d}',exist_ok=True)
open(D+'/index.theme','w').write('''[Icon Theme]
Name=Cristal
Comment=MacTahoe without Apple logos, with the logo of your distro
Inherits=MacTahoe-dark,MacTahoe,hicolor
Directories=apps/scalable,apps/symbolic,places/scalable,places/symbolic

'''+'\n'.join(f'[{d}]\nSize=64\nMinSize=8\nMaxSize=512\nType=Scalable\nContext={c}\n' for d,c in (('apps/scalable','Applications'),('apps/symbolic','Applications'),('places/scalable','Places'),('places/symbolic','Places'))))
def base(c1,c2,dentro,defs=''):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs>
<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>
<linearGradient id="b" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".85"/><stop offset=".45" stop-color="#fff" stop-opacity=".12"/><stop offset="1" stop-color="#fff" stop-opacity=".5"/></linearGradient>
<linearGradient id="v" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".98"/><stop offset="1" stop-color="#fff" stop-opacity=".62"/></linearGradient>{defs}</defs>
<rect x="4" y="4" width="56" height="56" rx="14.5" fill="url(#f)"/>{dentro}
<rect x="4.5" y="4.5" width="55" height="55" rx="14" fill="none" stroke="url(#b)"/></svg>'''
carpeta='''<path d="M14 23.5a4.5 4.5 0 0 1 4.5-4.5h8.2c1.3 0 2.5.55 3.35 1.5l1.9 2.1h13.55a4.5 4.5 0 0 1 4.5 4.5V40H14z" fill="#fff" fill-opacity=".5"/>
<path d="M12.8 30.2a3.6 3.6 0 0 1 3.6-3.9h31.2a3.6 3.6 0 0 1 3.6 3.9l-1.1 11.6a4.5 4.5 0 0 1-4.5 4.1H18.4a4.5 4.5 0 0 1-4.5-4.1z" fill="#0a3f9c" fill-opacity=".22" transform="translate(0 1.3)"/>
<path d="M12.8 30.2a3.6 3.6 0 0 1 3.6-3.9h31.2a3.6 3.6 0 0 1 3.6 3.9l-1.1 11.6a4.5 4.5 0 0 1-4.5 4.1H18.4a4.5 4.5 0 0 1-4.5-4.1z" fill="url(#v)"/>
<rect x="25" y="38.2" width="14" height="2.6" rx="1.3" fill="#2f7bf6" fill-opacity=".55"/>'''
bolsa='''<path d="M24.5 26v-3.2a7.5 7.5 0 0 1 15 0V26" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round"/>
<path d="M18.6 24.5h26.8a2.6 2.6 0 0 1 2.6 2.4l1.3 17.2a4.6 4.6 0 0 1-4.6 4.9H19.3a4.6 4.6 0 0 1-4.6-4.9L16 26.900a2.600 2.600 0 0 1 2.600-2.400z" fill="url(#v)"/>'''
flecha=lambda s:f'<circle cx="48" cy="48" r="11" fill="#fff"/><path d="{s}" fill="none" stroke="{C2}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
import json,re
M=json.load(open(H+'/.local/share/liquid4gnome/brand.json')); COL=M['color']; G=re.search(r'<path.*/>',open(f"{H}/.local/share/liquid4gnome/logos/{M['id']}.svg").read()).group(0)  # distro logo
def cof2(cx,cy,r,col): return f'<g transform="translate({cx-r} {cy-r}) scale({2*r/100})">{G.replace(COL,col)}</g>'
def tono(k): # lighter (k>0) or darker (k<0) shade of the distro colour
    v=[int(COL[i:i+2],16) for i in (1,3,5)]; return '#%02x%02x%02x'%tuple(round(c+(255-c)*k if k>0 else c*(1+k)) for c in v)
C1,C2=tono(.32),tono(-.14)
if M['id']=='linux': C1,C2='#8fa3bd','#4a5a70'
disco='''<rect x="15" y="12" width="34" height="40" rx="5" fill="url(#v)"/><circle cx="32" cy="28" r="12" fill="#5b6472" fill-opacity=".35"/><circle cx="32" cy="28" r="4" fill="#fff"/>
<path d="M41 43 33.500 30.500" stroke="#39404b" stroke-width="2.600" stroke-linecap="round"/><circle cx="20" cy="47" r="1.800" fill="#32d74b"/>'''
I={'file-manager':base('#4cc3ff','#1f6bf2',carpeta),
 'org.gnome.Software':base(C1,C2,bolsa+cof2(32,36.500,7.600,C2)),
 'system-software-update':base(C1,C2,bolsa+flecha('M48 53.500V42.800M43.600 47 48 42.500 52.400 47')),
 'system-software-install':base(C1,C2,bolsa+flecha('M48 42.500V53.200M43.600 49 48 53.500 52.400 49')),
 'software-properties':base(C1,C2,bolsa+f'<circle cx="48" cy="48" r="11" fill="#fff"/><circle cx="48" cy="48" r="6.4" fill="none" stroke="{C2}" stroke-width="2.6" stroke-dasharray="2.5 2.526"/><circle cx="48" cy="48" r="4" fill="none" stroke="{C2}" stroke-width="2.6"/>'),
 'org.gnome.DiskUtility':base('#6b7685','#2a3038',disco)}
I['softwarecenter']=I['org.gnome.Software']  # the name behind mintinstall, snap-store, discover...
for k,v in I.items(): open(f'{D}/apps/scalable/{k}.svg','w').write(v)
# Same aliases MacTahoe uses for every icon
n=0
for f in glob.glob(B+'*.svg'):
    b=os.path.basename(f)[:-4]; r=os.path.basename(os.path.realpath(f))[:-4]
    if r in I and b not in I:
        l=f'{D}/apps/scalable/{b}.svg'
        if os.path.lexists(l): os.remove(l)
        os.symlink(r+'.svg',l); n+=1
s=lambda c:f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{cof2(32,32,29,c)}</svg>'
for x in ('start-here','start-here-kde','start-here-kde-plasma','distributor-logo','ubuntu-logo','distributor-logo-'+M['id']):
    open(f'{D}/places/scalable/{x}.svg','w').write(s(COL))
for x in ('start-here-symbolic','start-here-kde-symbolic','start-here-kde-plasma-symbolic','ubuntu-logo-symbolic'):
    open(f'{D}/places/symbolic/{x}.svg','w').write(s('#dedede').replace('width="64" height="64"','width="16" height="16"',1))
Y={'software':'<path d="M5 5V4a3 3 0 0 1 6 0v1h1.300a1 1 0 0 1 1 .9l.7 7a1.900 1.900 0 0 1-1.900 2.100H3.900A1.900 1.900 0 0 1 2 12.900l.7-7a1 1 0 0 1 1-.9zm1.500 0h3V4a1.500 1.500 0 0 0-3 0z" fill="#dedede"/>','carpeta':'<path d="M1 4a2 2 0 0 1 2-2h3l2 2h5a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2z" fill="#dedede"/>'}
for f in os.listdir(H+'/.local/share/icons/MacTahoe/apps/symbolic'):
    l=f.lower(); k='software' if ('software' in l or 'app-store' in l or 'appstore' in l or 'snap-store' in l) else 'carpeta' if ('nautilus' in l or 'file-manager' in l or 'finder' in l) and 'app' not in l else None
    if k: open(f'{D}/apps/symbolic/{f}','w').write('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'+Y[k]+'</svg>')
print('icons',len(I),'aliases',n)
