#!/usr/bin/env python3
"""Draws the pictures in the guests' rooms at the Evenholm into art/textures/hotel/."""
import math,random
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageFont,ImageChops
import numpy as np
R=Path(__file__).resolve().parents[2]; OUT=R/"art/textures/hotel"; F=R/"art/fonts"
font=lambda n,s: ImageFont.truetype(str(F/f"{n}.ttf"),s)
def grain(im,amount,seed=1):
    a=np.asarray(im).astype(float); a+=np.random.default_rng(seed).normal(0,amount,a.shape[:2])[...,None]; return Image.fromarray(a.clip(0,255).astype("uint8"))
def tint(im,dark,light):
    g=np.asarray(im.convert("L")).astype(float)[...,None]/255; return Image.fromarray((np.array(dark)*(1-g)+np.array(light)*g).astype("uint8"))
def vignette(im,k):
    w,h=im.size; y,x=np.mgrid[0:h,0:w]; d=((x/w-.5)**2+(y/h-.5)**2)*2; return Image.fromarray((np.asarray(im)*(1-k*d)[...,None]).clip(0,255).astype("uint8"))

# The jigsaw: a travel poster of the hotel at night, with one window lit red.
def jigsaw():
    W,H=960,720; im=Image.new("RGB",(W,H)); d=ImageDraw.Draw(im)
    for y in range(H): t=y/H; d.line([(0,y),(W,y)],fill=(int(18+60*t),int(30+48*t),int(66+38*t)))
    for i in range(-14,15): # a sunburst behind the tower
        a=math.pi/2+i*.11; 
        if i%2==0: d.polygon([(480,560),(480+1100*math.cos(a-.05),560-1100*math.sin(a-.05)),(480+1100*math.cos(a+.05),560-1100*math.sin(a+.05))],fill=(66,66,104))
    d.ellipse([690,70,800,180],fill=(246,228,178))
    rnd=random.Random(4)
    for i in range(26):
        x=i*40-20; h=rnd.randint(90,300); d.rectangle([x,H-90-h,x+44,H],fill=(22,26,48))
        for k in range(rnd.randint(2,9)): wx=x+6+rnd.randint(0,3)*9; wy=H-80-rnd.randint(10,h-6); d.rectangle([wx,wy,wx+4,wy+6],fill=(196,150,80))
    for hw,top in ((210,330),(165,220),(118,130),(66,70),(24,34)): d.rectangle([480-hw,top,480+hw,H],fill=(168,120,66)); d.rectangle([480-hw+6,top+6,480+hw,H],fill=(56,34,42)); d.line([(480-hw,top),(480+hw,top)],fill=(236,196,110),width=5)
    d.line([(480,34),(480,0)],fill=(236,196,110),width=6)
    for r in range(16):
        y=150+r*34
        hw=104 if y<220 else 150 if y<330 else 196
        for x in range(480-hw+10,480+hw-16,30):
            lit=rnd.random()<.38; d.rectangle([x,y,x+15,y+21],fill=(244,196,104) if lit else (30,24,40))
    d.rectangle([486+30*2,150+34*6,486+30*2+15,150+34*6+21],fill=(214,50,44))
    d.rectangle([0,H-92,W,H],fill=(20,46,44)); d.line([(0,H-92),(W,H-92)],fill=(236,196,110),width=4)
    d.text((W/2,H-48),"THE EVENHOLM",font=font("deco",62),fill=(240,206,126),anchor="mm")
    d.rectangle([8,8,W-9,H-9],outline=(236,196,110),width=4)
    grain(im,5).save(OUT/"jigsaw.jpg",quality=84)

# Cut-paper portraits: man, woman, girl, boy / grandmother, dog, empty chair, nobody.
def silhouettes():
    S=256; T=199; sheet=Image.new("L",(T*4,S*2),0)
    def cell(i,fn):
        im=Image.new("L",(S*4,S*4),0); fn(ImageDraw.Draw(im)); im=im.resize((S,S),Image.LANCZOS).crop((28,0,28+T,S))
        frame=Image.new("L",(T*4,S*4),0); ImageDraw.Draw(frame).ellipse([10,10,T*4-10,S*4-10],fill=255) # Cut to the frame's oval.
        sheet.paste(ImageChops.multiply(im,frame.resize((T,S),Image.LANCZOS)),((i%4)*T,(i//4)*S))
    def curve(pts,n=14): # Catmull-Rom through the points
        out=[];m=len(pts)
        for i in range(m):
            p=[pts[(i+k-1)%m] for k in range(4)]
            for j in range(n):
                t=j/n; out.append(tuple(.5*((2*p[1][a])+(-p[0][a]+p[2][a])*t+(2*p[0][a]-5*p[1][a]+4*p[2][a]-p[3][a])*t*t+(-p[0][a]+3*p[1][a]-3*p[2][a]+p[3][a])*t**3)*4 for a in (0,1)))
        return out
    # A profile facing right: forehead, brow, nose, lips, chin, throat.
    face=[(150,62),(163,84),(162,98),(178,116),(166,121),(170,130),(165,135),(167,143),(158,154),(140,156)]
    def man(d):
        d.polygon(curve([(110,42),(140,46)]+face+[(142,176),(196,204),(214,270),(24,270),(40,206),(92,180),(94,150),(80,120),(80,80)]),fill=255)
        d.polygon([(560,700),(660,690),(600,760)],fill=60)
    def woman(d):
        f=[(x-6,y+4) for x,y in face]; d.polygon(curve([(100,52),(134,50)]+f+[(130,184),(176,210),(190,270),(50,270),(58,212),(98,186),(102,160),(86,130),(80,90)]),fill=255); d.ellipse([190,190,390,380],fill=255); d.ellipse([500,640,530,670],fill=70)
        for i in range(7): d.ellipse([400+i*22,742+(3-abs(3-i))*9,420+i*22,762+(3-abs(3-i))*9],fill=70)
    def child(d,girl):
        f=[(62+x*.62-4,62+y*.66) for x,y in face]; d.polygon(curve([(116,86),(146,92)]+f+[(144,182),(176,212),(184,270),(70,270),(76,212),(110,186),(108,166),(92,146),(92,112)]),fill=255)
        if girl: d.polygon(curve([(100,96),(84,120),(62,168),(70,196),(92,176),(108,140)]),fill=255); d.polygon([(330,330),(240,280),(250,390)],fill=255); d.polygon([(330,330),(400,250),(420,360)],fill=255)
        else: d.polygon(curve([(92,100),(120,74),(160,84),(172,104),(140,104)]),fill=255)
    def gran(d):
        f=[(x-14,y+18) for x,y in face]; d.polygon(curve([(92,70),(124,66)]+f+[(118,190),(180,214),(196,270),(34,270),(42,206),(84,186),(84,160),(72,130),(70,96)]),fill=255); d.ellipse([230,150,400,310],fill=255); d.rectangle([560,440,640,452],fill=60)
    def dog(d):
        d.polygon(curve([(112,96),(140,88),(160,104),(206,122),(210,136),(196,146),(158,150),(150,180),(170,230),(172,270),(52,270),(60,214),(92,176),(96,130)]),fill=255); d.polygon(curve([(104,96),(84,110),(74,150),(90,164),(108,136)]),fill=255); d.ellipse([590,440,612,462],fill=60)
    def chair(d):
        for q in ([330,300,390,1024],[330,640,760,700],[700,640,760,1024],[330,300,400,320]): d.rectangle(q,fill=255)
        d.ellipse([300,260,420,350],fill=255)
        for y in (420,520): d.rectangle([330,y,410,y+30],fill=255)
    for i,fn in enumerate([man,woman,lambda d:child(d,True),lambda d:child(d,False),gran,dog,chair,lambda d:None]): cell(i,fn)
    im=Image.new("RGBA",sheet.size,(24,18,20,0)); im.putalpha(sheet); im.save(OUT/"silhouettes.png",optimize=True)

# Playing cards, 13 across and 4 down: spades, hearts, clubs, diamonds. A back is drawn in code.
def cards():
    w,h=104,146; sheet=Image.new("RGB",(w*13,h*4),(246,240,224)); d=ImageDraw.Draw(sheet)
    def suit(s,x,y,r,c):
        if s in(0,1):
            k=1 if s==1 else -1
            for q in(-1,1): d.ellipse([x+q*r*.45-r*.5,y-k*r*.3-r*.5,x+q*r*.45+r*.5,y-k*r*.3+r*.5],fill=c)
            d.polygon([(x-r*.92,y-k*r*.12),(x+r*.92,y-k*r*.12),(x,y+k*r)],fill=c)
        if s==2:
            for a,b in((-.5,.15),(.5,.15),(0,-.5)): d.ellipse([x+a*r-r*.46,y+b*r-r*.46,x+a*r+r*.46,y+b*r+r*.46],fill=c)
        if s==3: d.polygon([(x,y-r),(x+r*.72,y),(x,y+r),(x-r*.72,y)],fill=c)
        if s in(0,2): d.polygon([(x-r*.35,y+r),(x+r*.35,y+r),(x,y)],fill=c)
    for s in range(4):
        c=(168,30,34) if s%2 else (28,26,34)
        for n in range(13):
            x,y=n*w,s*h; d.rounded_rectangle([x+2,y+2,x+w-3,y+h-3],8,outline=(176,140,72),width=2)
            t="A 2 3 4 5 6 7 8 9 10 J Q K".split()[n]; d.text((x+21,y+22),t,font=font("deco",30),fill=c,anchor="mm"); suit(s,x+21,y+48,9,c)
            suit(s,x+w/2+6,y+h/2+14,30 if n else 38,c)
            if n>9: d.ellipse([x+w/2-10,y+h/2-2,x+w/2+22,y+h/2+30],fill=(236,200,112)); d.text((x+w/2+6,y+h/2+14),t,font=font("deco",24),fill=c,anchor="mm")
    sheet.save(OUT/"cards.png",optimize=True)

# Mrs. Strand's room, once a decade from the 1930s to the 2020s. She says the cat is in all of them.
def album():
    W,H=560,400; sheet=Image.new("RGB",(W*5,H*2))
    walls=[(150,140,112),(128,150,130),(176,150,140),(190,120,70),(150,100,50),(150,130,160),(210,196,170),(170,186,176),(196,196,192),(120,130,128)]
    for i in range(10):
        rnd=random.Random(i); im=Image.new("RGB",(W*2,H*2),walls[i]); d=ImageDraw.Draw(im); c2=tuple(int(v*.86) for v in walls[i])
        for x in range(0,W*2,56): # wallpaper of the day
            if i in(0,1,7): d.line([(x,0),(x,560)],fill=c2,width=8)
            elif i in(3,4):
                for y in range(0,560,70): d.ellipse([x-26+(y//70%2)*28,y,x+26+(y//70%2)*28,y+56],outline=c2,width=9)
            elif i in(2,5):
                for y in range(0,560,60): d.polygon([(x,y),(x+14,y+22),(x,y+44),(x-14,y+22)],fill=c2)
        d.rectangle([0,560,W*2,H*2],fill=(92-i*2,66,52)); d.rectangle([0,545,W*2,562],fill=(70,50,40))
        d.rectangle([80,90,420,470],fill=(70,52,42)); d.rectangle([96,106,404,454],fill=(226,226,214)) # window and what stands outside it
        for k in range(3+i*2): bx=100+rnd.randint(0,270); bh=rnd.randint(40,110+i*16); d.rectangle([bx,454-bh,min(bx+rnd.randint(22,46),404),454],fill=(150-rnd.randint(0,50),)*3)
        d.line([(250,106),(250,454)],fill=(70,52,42),width=8); d.line([(96,280),(404,280)],fill=(70,52,42),width=8)
        cur=[(110,30,30),(60,84,60),(170,120,110),(200,90,30),(120,70,30),(120,60,110),(180,170,150),(80,100,96),(150,150,150),(60,66,70)][i]
        for a,b_ in((60,140),(360,440)): d.polygon([(a,70),(b_,70),(b_-(10 if a<100 else -8),500),(a,500)],fill=cur)
        d.rounded_rectangle([780,430,1160,640],20,fill=(204,196,180)); d.rectangle([760,330,790,700],fill=(80,54,38)); d.rounded_rectangle([800,400,930,450],16,fill=(232,228,216)) # bed
        # a table with a lamp, and whatever people kept there
        d.rectangle([600,520,740,534],fill=(74,50,36)); d.rectangle([662,534,676,690],fill=(74,50,36))
        d.rectangle([640,440,648,520],fill=(180,140,70)); d.polygon([(610,440),(680,440),(664,380),(626,380)],fill=(250,232,180))
        if i<3: d.pieslice([684,464,740,560],180,360,fill=(110,66,40)); d.line([(700,500),(724,500)],fill=(230,200,120),width=4)
        elif i<7: d.rectangle([684,470,742,520],fill=(50,44,44)); d.rectangle([690,476,728,512],fill=(150,170,180))
        else: d.rectangle([690,500,734,520],fill=(30,30,34)); 
        # the chair and Mrs. Strand, who does not change
        d.rounded_rectangle([420,430,600,690],26,fill=(56,92,74)); d.rounded_rectangle([400,560,620,700],18,fill=(48,80,64))
        d.ellipse([474,360,548,446],fill=(222,196,176)); d.ellipse([462,338,556,400],fill=(224,222,218)); d.ellipse([494,322,528,352],fill=(224,222,218))
        d.polygon([(446,452),(574,452),(596,640),(424,640)],fill=(84,60,96)); d.polygon([(430,640),(590,640),(570,730),(450,730)],fill=(60,44,70))
        d.ellipse([488,398,496,406],fill=(60,40,40)); d.ellipse([522,398,530,406],fill=(60,40,40)); d.arc([494,404,526,428],20,160,fill=(130,70,70),width=3)
        n=1+i # her knitting
        for k in range(n*4): d.rectangle([486+(k//22)*0,560+k*6,552,566+k*6],fill=((176,52,48) if (k//4)%2 else (226,196,120))) if 566+k*6<740 else d.rectangle([552+(k-29)*7,728,560+(k-29)*7,752],fill=((176,52,48) if (k//4)%2 else (226,196,120)))
        d.ellipse([250,712,330,742],fill=(236,232,222)); d.ellipse([260,714,320,730],fill=(160,150,140)) # the bowl
        im=im.resize((W,H),Image.LANCZOS)
        im=im.filter(ImageFilter.GaussianBlur([1.6,1.4,1.1,1.0,1.0,.8,.7,.4,.2,.2][i])); im=vignette(im,[.9,.8,.6,.5,.5,.4,.3,.1,.1,.1][i])
        if i<2: im=tint(im,(38,26,18),(236,214,176))
        elif i==2: im=tint(im,(24,24,28),(236,234,226))
        elif i in(3,4): im=Image.blend(im,Image.new("RGB",im.size,(236,140,60)),.2)
        elif i==5: im=Image.blend(im,Image.new("RGB",im.size,(150,70,120)),.1)
        im=grain(im,[13,11,10,9,9,8,6,3,2,2][i],i); sheet.paste(im,((i%5)*W,(i//5)*H))
    sheet.save(OUT/"album.jpg",quality=80)

# Ivy's maze maps: three mazes from the arcade with the way through, and the plan of this storey.
def mazes():
    S=420; sheet=Image.new("RGB",(S*3,S),(236,230,206)); d=ImageDraw.Draw(sheet)
    def wob(a,b_,c,w=3,rnd=random.Random(2)):
        n=6; p=[(a[0]+(b_[0]-a[0])*k/n+rnd.uniform(-1.3,1.3),a[1]+(b_[1]-a[1])*k/n+rnd.uniform(-1.3,1.3)) for k in range(n+1)]; d.line(p,fill=c,width=w,joint="curve")
    for m,N in enumerate((9,13)):
        rnd=random.Random(20+m); seen={(0,0)}; way={}; stack=[(0,0)]; links=set()
        while stack:
            x,y=stack[-1]; q=[(x+a,y+b_) for a,b_ in((1,0),(-1,0),(0,1),(0,-1)) if 0<=x+a<N and 0<=y+b_<N and (x+a,y+b_) not in seen]
            if not q: stack.pop(); continue
            n=rnd.choice(q); seen.add(n); way[n]=(x,y); links|={((x,y),n),(n,(x,y))}; stack.append(n)
        o=30+m*S; g=(S-60)/N; ink=(38,48,84)
        for x in range(N):
            for y in range(N):
                X,Y=o+x*g,30+y*g
                if ((x,y),(x+1,y)) not in links and x<N-1: wob((X+g,Y),(X+g,Y+g),ink)
                if ((x,y),(x,y+1)) not in links and y<N-1: wob((X,Y+g),(X+g,Y+g),ink)
        wob((o+g,30),(o+N*g,30),ink); wob((o,30),(o,30+N*g),ink); wob((o+N*g,30),(o+N*g,30+N*g),ink); wob((o,30+N*g),(o+(N-1)*g,30+N*g),ink)
        p=(N-1,N-1); mid=lambda q:(o+(q[0]+.5)*g,30+(q[1]+.5)*g); wob(mid(p),(mid(p)[0],S-8),(196,52,44),4)
        while p in way: wob(mid(p),mid(way[p]),(196,52,44),4); p=way[p]
        wob((o+g/2,8),mid((0,0)),(196,52,44),4)
    o=2*S; k=9.6; X=lambda x:o+S/2+x*k; Z=lambda z:S/2+z*k; ink=(38,48,84)
    L=lambda a,c,col=ink,w=3: wob((X(a[0]),Z(a[1])),(X(c[0]),Z(c[1])),col,w)
    for a,c in (((-20,-15),(20,-15)),((-20,-15),(-20,15)),((20,-15),(20,15)),((-20,15),(20,15)),((-20,-7.2),(20,-7.2)),((-20,-5),(20,-5)),((-10,-5),(-10,15)),((10,-5),(10,15)),((-20,1.3),(-10,1.3))): L(a,c)
    for x in (-14,-8,-2,4,8,14): L((x,-15),(x,-7.2))
    for q in ((-7,6.5,7,14.8),(-1.2,-1.2,1.2,1.2)): L(q[:2],(q[2],q[1])); L((q[2],q[1]),q[2:]); L(q[2:],(q[0],q[3])); L((q[0],q[3]),q[:2])
    red=(196,52,44); 
    for a,c in (((0,0),(0,3)),((0,3),(-9,3)),((-9,3),(-9,-6)),((-9,-6),(12,-6)),((12,-6),(12,-10))): L(a,c,red,4)
    d.text((X(12)-14,Z(-13)),"me",font=font("hand",34),fill=red)
    d.text((X(-19),Z(8)),"no way\nout",font=font("hand",30),fill=ink); d.text((X(11),Z(5)),"not on\nthe map",font=font("hand",30),fill=ink)
    sheet.save(OUT/"mazes.png",optimize=True)
if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True); jigsaw(); silhouettes(); cards(); album(); mazes()
