import sys,math; S='.'; D=sys.argv[1]
pass  # hace falta python3-fonttools
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset
from fontTools.pens.ttGlyphPen import TTGlyphPen
f=TTFont(S+'/MartianMono.ttf'); f=instantiateVariableFont(f,{'wght':500,'wdth':100})
o=subset.Options(); o.layout_features=[]; o.notdef_outline=True; s=subset.Subsetter(o); s.populate(text=''.join(map(chr,range(32,127)))+'áéíóúüñÁÉÍÓÚÑ¿¡·…—←→↑↓'); s.subset(f)
upm=f['head'].unitsPerEm; gs=f['glyf']; hm=f['hmtx']; cm=f.getBestCmap(); cap=f['OS/2'].sCapHeight or int(.7*upm)
size=70; k=upm/size; adv=hm[cm[ord('n')]][0]; trk=int(-.04*upm)
for n in list(hm.metrics): a,l=hm[n]; hm[n]=(max(0,a+trk),l)   # mismo interletraje que la propuesta
adv+=trk
def rect(p,x0,y0,x1,y1): p.moveTo((x0,y0)); [p.lineTo(q) for q in((x0,y1),(x1,y1),(x1,y0))]; p.closePath()
def poly(p,pts): p.moveTo(pts[0]); [p.lineTo(q) for q in pts[1:]]; p.closePath()
box=600; ic=62*k; gap=34*k; y0=cap/2-ic/2
def add(name,cp,letters,draw):
    total=ic+gap+letters*adv; left=(box*k-total)/2; p=TTGlyphPen(None)
    draw(p,lambda x,y:(round(left+x/100*ic),round(y0+(100-y)/100*ic)))
    f.setGlyphOrder(f.getGlyphOrder()+[name]); g=p.glyph(); gs[name]=g; g.recalcBounds(gs); hm[name]=(round(left+ic+gap),g.xMin)
    for t in f['cmap'].tables:
        if t.isUnicode(): t.cmap[cp]=name
def win(p,T):
    for a,b in((8,8),(52,8),(8,52),(52,52)): x,y=T(a,b+40); X,Y=T(a+40,b); rect(p,x,y,X,Y)
def ubu(p,T):
    P=lambda a,r,cx=50,cy=50:T(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)))
    for a in(180,300,60):
        A=[a+27+i*66/16 for i in range(17)]; poly(p,[P(q,35.5) for q in A]+[P(q,22.5) for q in reversed(A)])
        cx,cy=50+37*math.cos(math.radians(a)),50+37*math.sin(math.radians(a)); poly(p,[P(q,9.5,cx,cy) for q in range(0,360,15)])
add('logowin',0xE000,7,win); add('logoubu',0xE001,6,ubu)
f['maxp'].numGlyphs=len(f.getGlyphOrder())
for n in f['name'].names:
    if n.nameID in(1,16): n.string='Cotas'
    if n.nameID==4: n.string='Cotas Regular'
    if n.nameID in(2,17): n.string='Regular'
f.save(D+'/cotas.ttf'); print('upm',upm,'adv px',adv/k)
