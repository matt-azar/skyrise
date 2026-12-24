#!/usr/bin/env python3
"""Draws the library's globe and postcards into art/textures/hotel_library/. Needs Pillow and numpy."""
from pathlib import Path
import math,random
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
R=Path(__file__).resolve().parents[2]; OUT=R/'art/textures/hotel_library'; OUT.mkdir(parents=True,exist_ok=True)
random.seed(4); np.random.seed(4)
def font(n,s): return ImageFont.truetype(str(R/f'art/fonts/{n}.ttf'),s)
# The globe: rough coasts as (longitude, latitude), drawn by hand.
LAND={"North America":((214,176,96),[(-168,66),(-156,71),(-128,70),(-110,68),(-95,69),(-82,73),(-70,62),(-78,62),(-80,55),(-93,58),(-90,64),(-82,68),(-66,60),(-56,52),(-65,48),(-70,43),(-75,38),(-81,31),(-80,26),(-83,30),(-90,29),(-97,27),(-97,21),(-92,18),(-88,21),(-88,16),(-83,14),(-83,9),(-78,8),(-86,12),(-95,16),(-105,20),(-110,25),(-114,31),(-110,24),(-118,34),(-124,41),(-124,48),(-132,55),(-145,60),(-155,58),(-164,55),(-160,60)]),
"Greenland":((226,214,180),[(-73,78),(-55,82),(-30,83),(-20,76),(-24,70),(-42,60),(-52,65),(-54,71)]),
"South America":((178,190,120),[(-78,8),(-72,12),(-62,10),(-51,4),(-50,0),(-35,-6),(-39,-14),(-41,-22),(-48,-26),(-54,-34),(-58,-38),(-65,-42),(-66,-48),(-69,-53),(-74,-50),(-73,-40),(-71,-28),(-71,-18),(-76,-14),(-81,-5),(-79,2)]),
"Africa":((222,190,120),[(-6,35),(10,37),(20,32),(32,31),(37,20),(43,12),(51,12),(46,3),(40,-5),(40,-15),(35,-22),(32,-28),(26,-34),(18,-34),(14,-24),(12,-15),(13,-5),(9,1),(8,5),(-4,5),(-9,5),(-15,11),(-17,18),(-13,27)]),
"Europe":((200,150,120),[(-9,37),(-9,43),(-1,44),(-4,48),(3,51),(8,54),(9,57),(12,54),(20,55),(24,59),(29,60),(22,61),(24,66),(18,63),(16,57),(10,59),(5,60),(12,66),(20,70),(30,70),(42,67),(55,68),(60,60),(55,50),(48,45),(38,46),(30,45),(28,41),(23,37),(20,41),(13,45),(18,40),(15,38),(8,44),(0,40),(-5,36)]),
"Asia":((190,184,130),[(60,60),(55,68),(68,69),(80,73),(105,77),(130,72),(160,70),(180,68),(178,63),(162,58),(156,51),(155,58),(140,59),(138,53),(130,43),(127,37),(126,35),(122,40),(119,36),(122,30),(113,22),(108,21),(109,12),(103,10),(104,1),(98,8),(94,17),(89,22),(80,15),(77,8),(73,18),(67,25),(57,26),(51,29),(56,25),(59,22),(52,15),(43,13),(39,21),(33,31),(36,37),(28,38),(38,42),(48,45),(55,50)]),
"Australia":((214,160,110),[(114,-22),(122,-17),(131,-11),(136,-12),(136,-16),(141,-11),(146,-19),(153,-27),(150,-37),(140,-38),(131,-32),(115,-34)]),
"":((226,220,196),[(-180,-72),(-120,-74),(-60,-66),(0,-70),(60,-67),(120,-66),(180,-72),(180,-90),(-180,-90)])}
ISLES=[[(-6,50),(1,51),(0,54),(-3,58),(-6,56),(-3,54)],[(-10,52),(-6,53),(-7,55)],[(-24,64),(-14,65),(-18,66)],[(130,31),(136,34),(141,36),(141,42),(138,37)],[(96,5),(105,-5),(101,-3)],[(109,1),(117,6),(117,-3),(111,-3)],[(131,-1),(141,-3),(150,-10),(140,-8)],[(44,-25),(47,-25),(50,-15),(46,-16)],[(173,-35),(178,-38),(168,-46),(173,-41)],[(-84,22),(-75,20),(-80,23)]]
def globe(w=1024,h=512):
    k=2; im=Image.new('RGB',(w*k,h*k),(92,120,116)); d=ImageDraw.Draw(im)
    X=lambda q:((q[0]+180)/360*w*k,(90-q[1])/180*h*k)
    def soft(pts):
        out=[]
        for a,b in zip(pts,pts[1:]+pts[:1]):
            for i in range(6):
                t=i/6; out.append((a[0]+(b[0]-a[0])*t+random.uniform(-.8,.8),a[1]+(b[1]-a[1])*t+random.uniform(-.8,.8)))
        return [X(q) for q in out]
    for a in range(-180,180,15): d.line([X((a,90)),X((a,-90))],fill=(82,108,104),width=2)
    for a in range(-75,90,15): d.line([X((-180,a)),X((180,a))],fill=(82,108,104),width=2)
    for name,(c,p) in LAND.items():
        q=soft(p); d.line(q+[q[0]],fill=(150,164,140),width=16); d.polygon(q,fill=c,outline=(90,66,40)); 
    for p in ISLES: q=soft(p); d.polygon(q,fill=(208,186,130),outline=(90,66,40))
    f=font('deco',30)
    for name,at in (("NORTH AMERICA",(-118,46)),("SOUTH AMERICA",(-73,-12)),("AFRICA",(8,14)),("ASIA",(84,48)),("AUSTRALIA",(121,-25)),("ATLANTIC",(-48,32)),("PACIFIC OCEAN",(-160,4)),("INDIAN OCEAN",(68,-22))): d.text(X(at),name,font=f,fill=(70,48,30))
    c=X((-141,-31)); d.ellipse([c[0]-9,c[1]-6,c[0]+9,c[1]+6],fill=(208,186,130),outline=(90,66,40)); d.text((c[0]+14,c[1]-12),"23",font=font('hand',30),fill=(120,30,30))
    im=im.resize((w,h),Image.LANCZOS); a=np.asarray(im).astype(float); a*=(1+np.random.normal(0,.03,(h,w,1))); Image.fromarray(a.clip(0,255).astype('uint8')).save(OUT/'globe.jpg',quality=84)
W,H=360,240
def base(top,bot):
    a=np.linspace(0,1,H)[:,None,None]; g=np.array(top)[None,None]*(1-a)+np.array(bot)[None,None]*a
    return Image.fromarray(np.broadcast_to(g,(H,W,3)).astype('uint8').copy())
def words(d,t,y=206,c=(240,220,170),s=21): d.text((W/2,y),t,font=font('deco',s),fill=c,anchor='mt')
def tower(d,x,w,h,c,lit=None):
    for i,(q,r) in enumerate(((1,.6),(.72,.82),(.42,1))): d.rectangle([x-w*q/2,H-34-h*r,x+w*q/2,H-34],fill=c)
    if lit:
        for yy in range(int(H-34-h*.95),H-40,9):
            for xx in range(int(x-w/2)+4,int(x+w/2)-4,8):
                if yy>H-34-h*.6 or abs(xx-x)<w*.3:
                    if random.random()<.35: d.rectangle([xx,yy,xx+3,yy+4],fill=lit)
def c_hotel():
    im=base((22,30,58),(168,92,74)); d=ImageDraw.Draw(im)
    for i in range(9): tower(d,20+i*42,34,60+random.random()*50,(38,36,58))
    tower(d,180,84,176,(20,22,40),(255,206,120)); d.rectangle([0,206,W,H],fill=(20,18,28)); words(d,"THE EVENHOLM, NEW YORK"); return im
def c_moon():
    im=base((14,34,48),(60,110,116)); d=ImageDraw.Draw(im); d.ellipse([220,30,276,86],fill=(246,232,190)); d.rectangle([0,140,W,H],fill=(18,50,60))
    for i in range(12): w=60-i*3+random.randint(-8,8); d.line([248-w/2,146+i*5,248+w/2,146+i*5],fill=(210,200,150),width=2)
    d.polygon([(84,146),(124,146),(116,156),(92,156)],fill=(12,20,26)); words(d,"THE LAKE, FROM NO SHORE"); return im
def c_stairs():
    im=base((60,20,26),(120,44,40)); d=ImageDraw.Draw(im)
    for i in range(12): d.rectangle([60+i*9,196-i*13,300-i*9,196-i*13+12],fill=(226-i*9,196-i*9,130-i*6))
    for s in (-1,1): d.line([(180+s*130,196),(180+s*26,46)],fill=(240,200,110),width=5)
    words(d,"OUR FAMOUS STAIRCASE"); return im
def c_beach():
    im=base((250,206,150),(240,150,120)); d=ImageDraw.Draw(im); d.ellipse([150,70,210,130],fill=(255,240,200)); d.rectangle([0,112,W,150],fill=(46,110,122)); d.rectangle([0,150,W,H],fill=(232,206,150))
    for x in (80,130,250): d.polygon([(x-24,166),(x+24,166),(x,142)],fill=(170,44,44)); d.line([(x,142),(x,192)],fill=(80,50,30),width=3); d.ellipse([x-20,190,x+20,196],fill=(200,170,120))
    words(d,"WISH YOU WERE HERE",c=(110,40,40)); return im
def c_lift():
    im=base((24,30,34),(40,48,50)); d=ImageDraw.Draw(im); d.rectangle([110,24,250,198],fill=(200,160,84)); d.rectangle([120,34,240,198],fill=(120,90,46)); d.rectangle([172,34,188,198],fill=(255,224,160))
    for i in range(5):
        for s in (-1,1): d.line([(180+s*(14+i*10),34),(180+s*(14+i*10),198)],fill=(200,160,84),width=2)
    d.pieslice([140,-14,220,46],0,180,fill=(240,210,140)); words(d,"GOING UP"); return im
def c_wood():
    im=base((10,22,26),(26,52,46)); d=ImageDraw.Draw(im)
    for i in range(26): x=random.randint(0,W); h=random.randint(70,170); s=random.randint(8,26); c=random.randint(14,34); d.polygon([(x,200-h),(x-s,204),(x+s,204)],fill=(c//2,c+6,c))
    d.rectangle([168,166,196,204],fill=(90,60,36)); d.rectangle([173,171,191,204],fill=(255,206,120)); words(d,"ROOM 2513, GARDEN VIEW"); return im
def c_motel():
    im=base((150,196,214),(250,226,180)); d=ImageDraw.Draw(im); d.rectangle([0,150,W,H],fill=(120,112,104)); d.rectangle([30,104,270,152],fill=(230,214,180)); d.rectangle([24,96,276,106],fill=(180,60,50))
    for i in range(5): d.rectangle([44+i*46,116,60+i*46,152],fill=(60,110,120))
    d.rectangle([300,50,306,152],fill=(80,80,80)); d.rectangle([282,40,340,74],fill=(180,60,50)); d.text((311,57),"2508",font=font('deco',20),fill=(255,240,200),anchor='mm'); words(d,"IT IS ALWAYS MORNING",c=(250,240,214)); return im
def c_you():
    im=base((30,50,44),(50,80,66)); d=ImageDraw.Draw(im)
    for x in (70,150,230,290): d.rectangle([x-20,60,x+20,186],outline=(200,170,100),width=2)
    d.rectangle([140,96,220,186],fill=(90,34,36)); d.ellipse([140,76,220,120],fill=(90,34,36)); d.rectangle([124,140,236,190],fill=(110,42,44)); words(d,"YOUR CHAIR, THIS EVENING"); return im
def cards():
    sheet=Image.new('RGB',(W*4,H*2))
    for i,f in enumerate((c_hotel,c_stairs,c_lift,c_moon,c_beach,c_wood,c_motel,c_you)):
        im=f(); d=ImageDraw.Draw(im); d.rectangle([0,0,W-1,H-1],outline=(236,226,200),width=7); sheet.paste(im,((i%4)*W,(i//4)*H))
    sheet.filter(ImageFilter.GaussianBlur(.5)).save(OUT/'postcards.jpg',quality=86)
globe(); cards()
