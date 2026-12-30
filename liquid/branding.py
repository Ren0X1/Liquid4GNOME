# Distro logo and colour: top bar, terminal, icons and boot splash. Usage: branding.py [id]  (detected when omitted)
import json,os,re,subprocess,sys
H=os.path.expanduser('~'); E=H+'/.local/share/liquid4gnome'; T=json.load(open(E+'/logos/distros.json')); C=os.environ.get('XDG_CONFIG_HOME',H+'/.config')
def detecta():
    o={}
    for l in open(os.environ.get('OS_RELEASE','/etc/os-release')):
        if '=' in l: k,v=l.strip().split('=',1); o[k]=v.strip('"\'')
    alias={'archarm':'arch','opensuse-leap':'opensuse','opensuse-tumbleweed':'opensuse','lmde':'linuxmint'}
    i=o.get('ID','linux').lower(); i=alias.get(i,i)
    # a derivative without its own logo gets Tux, not the logo of its parent
    return i if i in T else 'linux'
I=sys.argv[1] if len(sys.argv)>1 else detecta()
if I not in T: sys.exit('Unknown distro '+I+'. Available: '+' '.join(T))
M=T[I]; col=M['color']; rgb=[int(col[i:i+2],16) for i in (1,3,5)]; g=M['glifo']
json.dump(dict(id=I,**M),open(E+'/brand.json','w'))
def cambia(p,*rr):
    if not os.path.exists(p): return print('skipped (missing):',p)
    t=open(p).read()
    for a,b in rr:
        t,n=re.subn(a,lambda m,b=b:b,t)
        if not n: print('WARNING: no match for',a,'in',p)
    open(p,'w').write(t)
cambia(H+'/.p10k-mac.zsh',(r"naranja='#[0-9A-Fa-f]{6}'",f"naranja='{col}'"),(r"(?<=OS_ICON_CONTENT_EXPANSION=\$')\\u[0-9A-Fa-f]{4}(?=')",'\\u'+g.upper()))
cambia(C+'/fastfetch/config.jsonc',(r'(?<="source": ")[^"]*(?=")',f'~/.local/share/liquid4gnome/logos/{I}.txt'),(r'(?<="color": \{ "1": ")[^"]*(?=")','38;2;%d;%d;%d'%tuple(rgb)),(r'(?<="type": "os", "key": ")\{#38;2;[0-9;]*\}\\u[0-9a-f]{4}','{#38;2;%d;%d;%d}\\u%s'%(*rgb,g)))
X=H+'/.local/share/gnome-shell/extensions/logomenu@aryan_k/schemas'
if os.path.isdir(X):
    for k,v in (('custom-icon-path',f'{E}/logos/{I}-symbolic.svg'),('use-custom-icon','true')): subprocess.run(['gsettings','--schemadir',X,'set','org.gnome.shell.extensions.logo-menu',k,v])
for x in ('icons/make.py','boot/make.py'):
    r=subprocess.run([sys.executable,f'{E}/{x}'],capture_output=True,text=True); print(x,'ok' if r.returncode==0 else 'FAILED: '+r.stderr[-300:])
print('Brand:',M['nombre'],col)
