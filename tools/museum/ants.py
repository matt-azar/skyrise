"""Draws the ant farm's tunnels. tools/museum/ants.py PROJECT_FOLDER"""
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
W,H=832,576; rng=np.random.default_rng(3)
NODES=[(.18,.1),(.52,.1),(.82,.1),(.2,.27),(.12,.42),(.33,.38),(.5,.3),(.62,.45),(.82,.34),(.9,.52),(.24,.6),(.42,.62),(.1,.78),(.32,.82),(.56,.78),(.72,.66),(.88,.76),(.7,.88)]
EDGES=[(0,3),(3,4),(3,5),(5,6),(1,6),(6,7),(7,8),(2,8),(8,9),(5,10),(10,12),(10,13),(5,11),(11,14),(7,15),(15,16),(9,16),(14,17),(11,13)]
ROOMS={4:(.06,.045),10:(.07,.04),12:(.06,.05),13:(.08,.05),14:(.08,.055),16:(.07,.055),17:(.07,.04),9:(.05,.05),11:(.05,.04)}
def curve(a,b,i):
    a,b=np.array(NODES[a]),np.array(NODES[b]); n=np.array([-(b-a)[1],(b-a)[0]])*(.22 if i%2 else -.22)
    m=(a+b)/2+n; t=np.linspace(0,1,24)[:,None]; return (1-t)**2*a+2*t*(1-t)*m+t*t*b
s=2; im=Image.new('L',(W*s,H*s)); d=ImageDraw.Draw(im)
for i,(a,b) in enumerate(EDGES):
    for x,y in curve(a,b,i): r=.0155*W*s; d.ellipse([x*W*s-r,y*H*s-r*.9,x*W*s+r,y*H*s+r*.9],fill=255)
for n,(rx,ry) in ROOMS.items():
    x,y=NODES[n]; d.ellipse([(x-rx)*W*s,(y-ry)*H*s,(x+rx)*W*s,(y+ry)*H*s],fill=255)
hole=gaussian_filter(np.asarray(im.resize((W,H),Image.LANCZOS)).astype(float)/255+(gaussian_filter(rng.random((H,W)),3)-.5)*3,1.2); hole=np.clip((hole-.35)*4,0,1)
yy=np.linspace(0,1,H)[:,None]
grain=gaussian_filter(rng.random((H,W)),.8); lump=gaussian_filter(rng.random((H,W)),6)
soil=np.stack([.52-.2*yy,.36-.15*yy,.22-.1*yy],-1)*(.65+.7*grain+3*(lump-.5))[...,None]
lay=np.sin((yy*9+gaussian_filter(rng.random((H,W)),30)*30))*.05; soil+=lay[...,None]
top=.105+.012*np.sin(np.linspace(0,9,W))[None,:]
air=(yy<top)[...,None]
dark=np.array([.17,.115,.075])*(1+.8*grain)[...,None]
rim=np.clip(gaussian_filter(hole,4)-hole,0,1)[...,None]
c=soil*(1-hole[...,None])+dark*hole[...,None]+rim*.18
c=np.where(air,np.array([.62,.68,.66])*(1-.2*yy[...,None]),c)
im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); d=ImageDraw.Draw(im)
for n in (12,13): # brood
    x,y=NODES[n]; rx,ry=ROOMS[n]
    for _ in range(26):
        px,py=(x+rng.uniform(-.7,.7)*rx)*W,(y+ry*rng.uniform(.1,.75))*H; d.ellipse([px-5,py-3,px+5,py+3],fill=(228,214,184),outline=(150,130,100))
x,y=NODES[16] # seeds
for _ in range(30):
    px,py=(x+rng.uniform(-.7,.7)*.07)*W,(y+.055*rng.uniform(.1,.75))*H; d.ellipse([px-4,py-3,px+4,py+3],fill=tuple(int(v) for v in rng.integers(90,190,3)))
im.save(sys.argv[1]+'/art/textures/museum_small_ants.webp',quality=86)
