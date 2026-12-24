"""Draws the butterflies and moths and lists them. tools/museum/wings.py PROJECT_FOLDER"""
import numpy as np, json, math, sys
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter
N=640; OUT=256
rng=np.random.default_rng(5)
def smooth(p,n=14):
    p=[np.array(q,float) for q in p]; o=[]
    for i in range(len(p)):
        a,b,c,d=p[i-1],p[i],p[(i+1)%len(p)],p[(i+2)%len(p)]
        for t in np.linspace(0,1,n,endpoint=False):
            o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o)
# root at 0,0; x outward, y up
F={ "nymph":[(0,.03),(.35,.36),(.72,.6),(.93,.62),(.97,.5),(.86,.25),(.8,0),(.4,-.08),(0,-.05)],
 "swallow":[(0,.03),(.4,.42),(.8,.66),(.97,.66),(.96,.52),(.84,.2),(.74,-.04),(.35,-.08),(0,-.05)],
 "morpho":[(0,.03),(.3,.4),(.7,.64),(.95,.62),(1,.48),(.9,.2),(.86,-.05),(.4,-.12),(0,-.05)],
 "pierid":[(0,.03),(.3,.36),(.65,.58),(.84,.6),(.92,.45),(.86,.15),(.72,-.04),(.35,-.07),(0,-.05)],
 "blue":[(0,.03),(.35,.36),(.7,.55),(.88,.53),(.92,.35),(.82,.08),(.66,-.06),(.3,-.07),(0,-.05)],
 "helicon":[(0,.03),(.45,.3),(.85,.5),(1.02,.48),(1.04,.36),(.88,.12),(.7,-.03),(.35,-.08),(0,-.05)],
 "bird":[(0,.03),(.45,.45),(.9,.76),(1.05,.74),(1.02,.58),(.78,.2),(.6,-.02),(.3,-.08),(0,-.05)],
 "saturn":[(0,.04),(.3,.36),(.7,.62),(.98,.66),(1.0,.55),(.86,.3),(.88,.05),(.8,-.08),(.4,-.1),(0,-.06)],
 "luna":[(0,.05),(.3,.3),(.68,.44),(.95,.42),(.93,.3),(.82,.14),(.76,-.06),(.4,-.1),(0,-.06)],
 "sphinx":[(0,.05),(.4,.24),(.85,.42),(1.06,.44),(1.02,.33),(.78,.1),(.56,-.08),(.3,-.08),(0,-.06)],
 "tiger":[(0,.05),(.4,.3),(.8,.46),(.95,.42),(.95,.28),(.78,.03),(.6,-.1),(.3,-.09),(0,-.06)],
 "leaf":[(0,.03),(.3,.36),(.62,.58),(.95,.74),(.98,.66),(.84,.36),(.8,0),(.35,-.08),(0,-.05)]}
H={ "round":[(0,0),(.35,.04),(.68,.02),(.82,-.16),(.76,-.42),(.52,-.6),(.26,-.56),(.1,-.3),(0,-.08)],
 "scallop":[(0,0),(.35,.04),(.7,.02),(.82,-.14),(.77,-.26),(.79,-.36),(.68,-.44),(.64,-.55),(.5,-.56),(.42,-.65),(.28,-.6),(.12,-.34),(0,-.08)],
 "tail":[(0,0),(.35,.02),(.62,-.04),(.7,-.24),(.62,-.42),(.52,-.56),(.52,-.74),(.56,-.88),(.5,-.93),(.44,-.84),(.4,-.64),(.26,-.6),(.12,-.36),(0,-.08)],
 "small":[(0,0),(.3,.0),(.55,-.05),(.66,-.2),(.58,-.42),(.4,-.52),(.2,-.46),(.08,-.26),(0,-.08)],
 "luna":[(0,0),(.35,0),(.68,-.06),(.72,-.24),(.58,-.42),(.46,-.6),(.42,-.85),(.5,-1.1),(.54,-1.22),(.44,-1.26),(.34,-1.1),(.26,-.8),(.2,-.55),(.1,-.3),(0,-.08)],
 "sphinx":[(0,0),(.25,.02),(.5,-.03),(.56,-.14),(.44,-.3),(.24,-.36),(.1,-.24),(0,-.08)],
 "leaf":[(0,0),(.35,.04),(.7,.0),(.8,-.16),(.7,-.38),(.5,-.56),(.34,-.74),(.28,-.86),(.24,-.72),(.14,-.36),(0,-.08)],
 "hair":[(0,0),(.35,.02),(.62,-.02),(.72,-.18),(.62,-.36),(.45,-.48),(.37,-.62),(.35,-.7),(.32,-.6),(.26,-.5),(.12,-.3),(0,-.08)]}
hexc=lambda c:np.array([int(c[i:i+2],16) for i in(1,3,5)],float)/255
class Wing:
    def __init__(s,pts,box,fore):
        s.fore=fore; k,ox,oy=box; P=smooth(pts); px=[(ox+x*k,oy-y*k) for x,y in P]
        im=Image.new('L',(N,N)); ImageDraw.Draw(im).polygon(px,fill=255); s.m=np.asarray(im)>127
        yy,xx=np.mgrid[0:N,0:N]; s.x=(xx-ox)/k; s.y=(oy-yy)/k
        s.edge=distance_transform_edt(s.m)/k
        # Edge distance counted only from the outer margin, not from the leading or inner edges.
        out=np.zeros((N,N),bool); far=max(math.hypot(*q) for q in P)
        s.a=np.arctan2(s.y,s.x)
        lo,hi=(math.radians(-6),math.radians(41)) if fore else (math.radians(-80),math.radians(2))
        s.v=np.clip((s.a-lo)/(hi-lo),0,1)
        poly=np.zeros((N,N),np.uint8); d=Image.new('L',(N,N)); dr=ImageDraw.Draw(d)
        for i,q in enumerate(P):
            r=P[(i+1)%len(P)]; mid=(q+r)/2; an=math.atan2(mid[1],mid[0]); L=math.hypot(*mid)
            ok=(L>.5*far) and ((-.2<an<.66) if fore else (-1.45<an<-.03))
            if ok: dr.line([px[i],px[(i+1)%len(P)]],fill=255,width=3)
        s.md=distance_transform_edt(np.asarray(d)<128)/k
        s.r=np.hypot(s.x,s.y); s.rm=s.r/(s.r+s.md+1e-6) # 0 root .. 1 margin
        s.c=np.zeros((N,N,3)); s.n=7 if fore else 6
        s.ph=np.abs((s.v*s.n)%1-.5)*2 # 1 on a vein, 0 between
    def mixin(s,col,w): w=np.clip(w,0,1)[...,None]; s.c=s.c*(1-w)+hexc(col)*w
    def do(s,op):
        k,*a=op; S=lambda e,x:1/(1+np.exp(-np.clip((x)/e,-30,30)))
        if k=="base": s.mixin(a[0],np.ones((N,N))); (len(a)>1) and s.mixin(a[1],np.clip((s.rm-.15)/.8,0,1)**(a[2] if len(a)>2 else 1.3))
        elif k=="margin": # colour, width, scallop
            w=a[1]*(1+(a[2] if len(a)>2 else 0)*(s.ph-.5)); s.mixin(a[0],S(.006,w-s.md))
        elif k=="veins": s.mixin(a[0],np.clip(1-((1-s.ph)/ (a[1]/np.maximum(s.r,.08))),0,1)*np.clip((s.r-.16)*8,0,1))
        elif k=="dots": # colour, distance from margin, size
            q=np.hypot(s.md-a[1],(s.ph)*s.r*.05*(1.7 if s.fore else 1.9)); s.mixin(a[0],S(.004,a[2]-q))
        elif k=="band": # colour, r0, r1, wobble
            wb=(a[3] if len(a)>3 else 0)*(np.sin(s.v*s.n*2*math.pi)+.6*np.sin(s.v*9+1)); s.mixin(a[0],S(.01,s.rm+wb-a[1])*S(.01,a[2]-s.rm-wb))
        elif k=="eye": # x,y,radius, colours outer->inner
            q=np.hypot(s.x-a[0],s.y-a[1])/a[2]; n=len(a[3])
            for i,c in enumerate(a[3]): s.mixin(c,S(.03,1-i/n-q))
        elif k=="blob": # colour,x,y,rx,ry,angle
            an=math.radians(a[5] if len(a)>5 else 0); X=s.x-a[1];Y=s.y-a[2]
            q=np.hypot((X*math.cos(an)+Y*math.sin(an))/a[3],(-X*math.sin(an)+Y*math.cos(an))/a[4]); s.mixin(a[0],S(.05,1-q))
        elif k=="bars": # colour, count, duty, slope: stripes across the wing
            q=(s.x+a[3]*s.y)*a[1]; t=np.abs(q%1-.5)*2; s.mixin(a[0],S(.05,t-(1-a[2])))
        elif k=="tip": s.mixin(a[0],S(.015,s.x+.55*s.y-a[1]))
        elif k=="fade": s.mixin(a[0],np.clip((s.rm-a[1])/(a[2]-a[1]),0,1)*a[3])
        elif k=="rootglow": s.mixin(a[0],np.clip(1-s.r/a[1],0,1)**.7)
        elif k=="fleck": s.mixin(a[0],(gaussian_filter(rng.random((N,N)),a[2] if len(a)>2 else 3)-.5)*30*a[1])
    def alpha(s): return s.m
def shade(w):
    g=gaussian_filter(rng.random((N,N)),1.2); s=1+(g-.5)*.35
    s=s*(1-.16*np.clip(1-(1-w.ph)/.12,0,1)*(w.r>.12)); s=s*(.72+.28*np.clip(w.edge/.02,0,1))
    return np.clip(w.c*s[...,None],0,1)
B="#15110e"
# name, latin, where, real span cm, fore, hind, ops both, ops fore, ops hind, body colour, extra scale
SP=[
("Blue Morpho","Morpho peleides","Costa Rica",13,"morpho","scallop",[("base","#1d5fd0","#2a86f0"),("rootglow","#0d2c70",.3)],[("margin",B,.13,.5),("dots","#eef2ff",.05,.012)],[("margin",B,.08,.6)],"#201a16"),
("Monarch","Danaus plexippus","New York",10,"nymph","round",[("base","#e0761a","#d9640f"),("veins",B,.05),("margin",B,.1),("dots","#f5efe2",.035,.012),("dots","#f5efe2",.072,.009)],[("tip",B,1.0),("blob","#f0b070",.72,.44,.05,.02,40),("blob","#f0b070",.8,.36,.035,.018,30),("dots","#f5efe2",.035,.012)],[],B),
("Eastern Tiger Swallowtail","Papilio glaucus","New Jersey",11,"swallow","tail",[("base","#f2cf3a"),("bars",B,4.2,.24,.55),("margin",B,.1),("dots","#f2cf3a",.045,.016)],[],[("dots","#4d7fd0",.1,.022),("blob","#d9571f",.2,-.52,.03,.03)],B),
("Luna Moth","Actias luna","Connecticut",11,"luna","luna",[("base","#bfe3b0","#a8d9a4"),("margin","#e6dfa0",.012)],[("eye",.5,.2,.045,[B,"#e8d070","#f0f0e0"]),("blob","#7a3a4e",.3,.31,.34,.018,24)],[("eye",.42,-.2,.045,[B,"#e8d070","#f0f0e0"])],"#eee8d8"),
("Mourning Cloak","Nymphalis antiopa","Vermont",8,"nymph","scallop",[("base","#3a1518","#4a1a1c"),("margin","#ecd9a0",.075,.3),("dots","#4a78d8",.11,.016)],[],[],B),
("Cabbage White","Pieris rapae","Central Park",5,"pierid","round",[("base","#f0efe4")],[("tip","#4a4640",1.12),("eye",.62,.18,.045,["#4a4640"])],[],"#6a665c"),
("Common Blue","Polyommatus icarus","England",3,"blue","round",[("base","#5a6fd0","#7d92e6"),("margin","#f0f0f4",.02),("band",B,.955,.975)],[],[],"#7a86b0"),
("Queen Alexandra's Birdwing","Ornithoptera alexandrae","New Guinea",20,"bird","small",[("base",B)],[("blob","#38b89a",.5,.36,.42,.05,36),("blob","#38b89a",.5,.1,.3,.045,20)],[("base","#e0c23a","#38a888"),("veins",B,.05),("margin",B,.05)],"#d0a820"),
("Postman","Heliconius melpomene","Peru",7,"helicon","round",[("base",B)],[("blob","#d32a20",.63,.25,.16,.08,75)],[("band","#e8d58a",.34,.46,.01)],B),
("Emperor Moth","Saturnia pavonia","Scotland",7,"saturn","round",[("base","#8f8176","#b9aa9a"),("band","#5a3f3c",.72,.76,.012),("margin","#d9cdbb",.05),("eye",.48,.18,.07,[B,"#c9a24a",B,"#3a3a60"])],[("blob","#a03a3c",.86,.54,.06,.03,30)],[("base","#d98a30","#e0a040"),("band",B,.76,.84,.01),("eye",.4,-.24,.075,[B,"#c9a24a",B,"#3a3a60"])],"#7a6a60"),
("Atlas Moth","Attacus atlas","Borneo",24,"saturn","round",[("base","#8a3418","#b0592a"),("band","#f0dcc0",.36,.4,.02),("band","#f0dcc0",.7,.735,.02),("fade","#d99a50",.8,1,.7),("margin","#e8c070",.03),("dots",B,.05,.008)],[("blob","#f3ead6",.48,.23,.07,.04,60),("blob","#e8b060",.9,.56,.08,.05,20)],[("blob","#f3ead6",.4,-.2,.06,.045,-50)],"#9a4a24"),
("Death's-head Hawkmoth","Acherontia atropos","Spain",12,"sphinx","sphinx",[("base","#33261c","#4a3726")],[("fleck","#8a6a40",.5,4),("band","#a5824e",.6,.64,.02),("band","#a5824e",.84,.87,.02)],[("base","#d99a28"),("band",B,.5,.6,.01),("band",B,.75,.88,.01)],"#5a4a30"),
("Red Admiral","Vanessa atalanta","Long Island",6,"nymph","scallop",[("base","#2a1a14",B)],[("blob","#d8451f",.52,.2,.26,.045,125),("tip",B,1.02),("blob","#f2ece0",.72,.46,.06,.022,70),("blob","#f2ece0",.86,.5,.02,.02),("blob","#f2ece0",.86,.4,.015,.015)],[("margin","#d8451f",.09,.2),("dots",B,.045,.012)],B),
("Peacock","Aglais io","Denmark",6,"nymph","scallop",[("base","#8f2a1a","#a63320"),("margin","#4a3a30",.05,.4)],[("eye",.78,.46,.13,["#e8c860","#22242c","#5a6fd0","#7a2a2a"]),("blob",B,.42,.32,.07,.04,40)],[("eye",.55,-.2,.14,["#cfc4b0",B,"#4a6ad8",B])],"#3a2018"),
("Glasswing","Greta oto","Panama",6,"helicon","round",[("base","#a9b8b4"),("veins","#3a2a20",.035),("margin","#5a2f1e",.05)],[("blob","#f0ece4",.74,.34,.035,.13,-25)],[],B),
("Zebra Swallowtail","Eurytides marcellus","Virginia",8,"swallow","tail",[("base","#eef0e2"),("bars",B,5.2,.32,.62),("margin",B,.07)],[],[("blob","#c02a2a",.22,-.42,.04,.018,20),("dots","#4d7fd0",.06,.012)],B),
("Io Moth","Automeris io","Pennsylvania",7,"saturn","round",[("base","#e0b040","#c99028"),("band","#8a5a20",.7,.72,.02)],[("fleck","#8a5a20",.25,5)],[("base","#e6b848"),("rootglow","#c05a50",.4),("eye",.4,-.24,.15,[B,"#4a68b8",B,"#f0f0f0"]),("band",B,.8,.83)],"#c08a30"),
("Garden Tiger","Arctia caja","Germany",6,"tiger","round",[("base","#efe6d2")],[("fleck","#4a2a1c",9,20),("margin","#efe6d2",.012)],[("base","#dd4a20"),("eye",.42,-.12,.08,[B,"#28406a"]),("eye",.3,-.38,.08,[B,"#28406a"]),("eye",.58,-.32,.07,[B,"#28406a"])],"#c84020"),
("Ulysses","Papilio ulysses","Queensland",11,"swallow","tail",[("base","#1f8fe0","#28a4ea"),("rootglow",B,.2)],[("margin",B,.2,.3)],[("margin",B,.13,.7)],B),
("Orange Tip","Anthocharis cardamines","France",4,"pierid","round",[("base","#f4f2e8")],[("tip","#ec8424",.78),("tip","#403c38",1.16),("eye",.55,.24,.028,[B])],[],"#77736a"),
("Cinnabar","Tyria jacobaeae","Wales",4,"tiger","round",[("base","#2c2a2e")],[("blob","#c8222e",.42,.27,.4,.02,28),("blob","#c8222e",.86,.3,.035,.035),("blob","#c8222e",.68,.02,.035,.03)],[("base","#c8222e"),("margin","#2c2a2e",.03)],B),
("Green Hairstreak","Callophrys rubi","Ireland",3,"blue","hair",[("base","#3f9a58","#5ab070"),("dots","#eaf2e0",.16,.008),("margin","#7a5a3a",.02)],[],[],"#6a7a5a"),
("Dead Leaf","Kallima inachus","India",10,"leaf","leaf",[("base","#7a5230","#9a6a3a"),("fleck","#4a3018",.4,8)],[("base","#28446e","#1a2436"),("blob","#e08a28",.58,.24,.12,.32,-32),("tip","#1a1c24",1.08),("blob","#f0f0f0",.82,.5,.018,.018)],[("fade","#4a6484",.0,.6,.25)],"#5a3a22"),
("Cecropia","Hyalophora cecropia","Ohio",15,"saturn","round",[("base","#5a3a30","#77584c"),("band","#c8452a",.7,.76,.012),("band","#f0e6d8",.66,.7,.012),("margin","#cbb89a",.06),("blob","#f0dcc8",.45,.2,.06,.03,50)],[("eye",.88,.54,.05,["#a89ad0",B]),("rootglow","#b03a28",.2)],[("blob","#f0dcc8",.4,-.22,.075,.035,-45)],"#b0402c"),
("Painted Lady","Vanessa cardui","Morocco",6,"nymph","scallop",[("base","#c8875a","#dd8c4c"),("fleck","#3a2418",.4,14),("dots",B,.1,.018),("margin","#5a4030",.025)],[("tip",B,1.02),("blob","#f4eee2",.72,.46,.05,.02,70),("blob","#f4eee2",.86,.48,.018,.018),("blob","#f4eee2",.87,.38,.014,.014)],[("dots",B,.045,.012)],"#7a5a40"),
("Brimstone","Gonepteryx rhamni","Sussex",6,"leaf","hair",[("base","#e6e25a","#d8dc4a"),("eye",.46,.12,.02,["#e07a20"])],[],[("eye",.4,-.22,.022,["#e07a20"])],"#8a8450"),
("Paradise Birdwing","Ornithoptera paradisea","New Guinea",14,"bird","hair",[("base",B)],[("blob","#8ad040",.5,.38,.46,.045,37),("blob","#8ad040",.46,.08,.3,.05,16)],[("base","#e0c030","#7ac040"),("margin",B,.03)],"#d8b020"),
("Madagascan Sunset Moth","Chrysiridia rhipheus","Madagascar",9,"swallow","tail",[("base","#0e1a18")],[("bars","#38b070",6,.35,.35),("fade","#2a8a8a",.0,.5,.3)],[("band","#38b070",.1,.35,.02),("band","#e0a030",.35,.52,.03),("band","#d04a30",.52,.7,.03),("band","#8a3aa0",.7,.82,.02),("dots",B,.12,.03)],B),
("Elephant Hawkmoth","Deilephila elpenor","Kent",6,"sphinx","sphinx",[("base","#a8925a","#b88a62")],[("band","#c8507a",.52,.6,.02),("margin","#c8507a",.06),("blob","#c8507a",.5,.26,.5,.02,23)],[("base",B,"#c8507a",.6)],"#b87060"),
("Purple Emperor","Apatura iris","Wiltshire",7,"nymph","scallop",[("base","#3a2a5a","#4a3aa0"),("margin","#2a2028",.07)],[("blob","#f2efe8",.55,.12,.05,.02,60),("blob","#f2efe8",.62,.3,.05,.02,50),("blob","#f2efe8",.8,.48,.02,.02)],[("band","#f2efe8",.42,.52,.02),("eye",.5,-.44,.05,["#e08a30",B])],"#3a3040"),
("Death's Wing Clearwing","Cithaerias aurorina","Brazil",6,"nymph","round",[("base","#93a39e"),("veins","#4a3a34",.03),("margin","#5a4640",.018)],[],[("blob","#e04a88",.38,-.4,.2,.12,-35),("eye",.6,-.24,.045,["#e8d070",B,"#f0f0f0"])],"#4a3a34"),
("White Ermine","Spilosoma lubricipeda","Wales",4,"tiger","round",[("base","#f3f0e4")],[("fleck",B,2.2,6.0)],[("eye",.5,-.3,.03,[B]),("eye",.32,-.42,.02,[B])],"#e0b040"),
]
SP[30]=("Pink Glasswing",)+SP[30][1:]
def main(out):
    sheet=Image.new('RGBA',(8*OUT,4*OUT)); info=[]
    for i,(name,latin,where,span,f,h,both,fo,hi,body) in enumerate(SP):
        P=np.vstack([smooth(F[f]),smooth(H[h])]); lo,hi_=P.min(0),P.max(0); k=min((N-24)/hi_[0],(N-24)/(hi_[1]-lo[1]))
        oy=12+hi_[1]*k; box=(k,2,oy)
        img=np.zeros((N,N,3)); al=np.zeros((N,N),bool)
        for fore,pts,ops in((0,H[h],hi),(1,F[f],fo)):
            w=Wing(pts,box,bool(fore))
            for o in list(both)+list(ops): w.do(o)
            c=shade(w)
            if fore: # a soft shadow of the forewing on the hindwing
                sh=gaussian_filter(w.m.astype(float),9); img*=1-.45*sh[...,None]
            img[w.m]=c[w.m]; al|=w.m
        # bleed colour outward so edges stay clean
        _,ix=distance_transform_edt(~al,return_indices=True); img=img[ix[0],ix[1]]
        im=Image.fromarray((img*255).astype(np.uint8)).resize((OUT,OUT),Image.LANCZOS); a=Image.fromarray((al*255).astype(np.uint8)).resize((OUT,OUT),Image.LANCZOS)
        im.putalpha(a); sheet.paste(im,((i%8)*OUT,(i//8)*OUT))
        info.append({"name":name,"latin":latin,"where":where,"span":span,"root":round(oy/N,4),"width":round(N/k,4),"body":body})
    sheet.save(out+'/art/textures/museum_small_wings.webp',quality=88,exact=True)
    (open(out+'/data/museum_small_wings.json','w')).write('{\n  "species": [\n'+',\n'.join('    '+json.dumps(q) for q in info)+'\n  ]\n}\n')
if __name__=="__main__": main(sys.argv[1])
