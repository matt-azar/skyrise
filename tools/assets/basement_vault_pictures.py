#!/usr/bin/env python3
"""Draws the vault and shelter's own pictures: floors, the dial, the mural, the
safety lecture, the view through the periscope and the posters.

  tools/assets/basement_vault_pictures.py [NAME ...]

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import csv,math,sys
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageFont,ImageChops

R=Path(__file__).resolve().parents[2]
OUT=R/"art/textures/basement_vault"
dice=np.random.default_rng(1929)
def font(name,size): return ImageFont.truetype(str(R/f"art/fonts/{name}.ttf"),size)
def grain(im,amount,blur=0.0):
    a=np.asarray(im).astype(float); n=dice.normal(0,1,a.shape[:2])
    if blur: n=np.asarray(Image.fromarray((n*40+128).clip(0,255).astype("uint8")).filter(ImageFilter.GaussianBlur(blur))).astype(float)-128; n/=n.std()+1e-6
    return Image.fromarray((a+n[...,None]*amount).clip(0,255).astype("uint8"))
def middle(d,x,y,text,f,fill,anchor="mm"): d.text((x,y),text,font=f,fill=fill,anchor=anchor,align="center")
def save(im,name,q=86): OUT.mkdir(parents=True,exist_ok=True); im.save(OUT/name,**({"quality":q,"optimize":True} if name.endswith("jpg") else {})); print(name,(OUT/name).stat().st_size//1024,"KB")

def bank_floor():
    """Cream slabs with black corners and a green frame, 2.4 m across."""
    S=1024; cream=Image.open(R/"art/textures/hotel_marble_cream/color.jpg").convert("RGB").resize((S,S)); dark=Image.open(R/"art/textures/marble_black/color.jpg").convert("RGB").resize((S,S))
    green=Image.merge("RGB",[c.point(lambda v,k=k:int(v*k)) for c,k in zip(dark.split(),(.55,1.15,.8))])
    im=Image.new("RGB",(S,S)); n=4; c=S//n
    for i in range(n):
        for j in range(n):
            t=cream.rotate(90*((i*3+j)%4)).crop((i*50,j*70,i*50+c,j*70+c)); k=.9+.12*dice.random()
            im.paste(t.point(lambda v:min(255,int(v*k))),(i*c,j*c))
    d=ImageDraw.Draw(im)
    for i in range(n+1): d.line([(i*c,0),(i*c,S)],fill=(120,104,82),width=2); d.line([(0,i*c),(S,i*c)],fill=(120,104,82),width=2)
    m=Image.new("L",(S,S),0); md=ImageDraw.Draw(m)
    for i in range(n+1):
        for j in range(n+1):
            r=44; md.polygon([(i*c-r,j*c),(i*c,j*c-r),(i*c+r,j*c),(i*c,j*c+r)],fill=255)
    im.paste(green,(0,0),m); save(im,"bank_floor.jpg")

def shelter_floor():
    """Vinyl squares a foot across, walked on for years, 2.4 m across."""
    S=1024; n=8; c=S//n; im=Image.new("RGB",(S,S)); d=ImageDraw.Draw(im)
    for i in range(n):
        for j in range(n):
            base=np.array((126,132,120) if (i+j)%2 else (104,111,102))+dice.normal(0,3); d.rectangle([i*c,j*c,i*c+c,j*c+c],fill=tuple(int(v) for v in base))
    for _ in range(9000):
        x,y=dice.integers(0,S,2); r=dice.integers(1,4); a=dice.uniform(0,6.3); v=dice.integers(80,175); d.line([(x,y),(x+r*3*math.cos(a),y+r*3*math.sin(a))],fill=(int(v),int(v),int(v*.94)),width=1)
    for i in range(n+1): d.line([(i*c,0),(i*c,S)],fill=(70,73,68)); d.line([(0,i*c),(S,i*c)],fill=(70,73,68))
    dirt=dice.normal(0,1,(16,16)); dirt=np.asarray(Image.fromarray((dirt*50+128).clip(0,255).astype("uint8")).resize((S,S),Image.BICUBIC)).astype(float)/255
    a=np.asarray(im).astype(float)*(.8+.35*dirt[...,None]); save(grain(Image.fromarray(a.clip(0,255).astype("uint8")),3),"shelter_floor.jpg")

def digits():
    im=Image.new("L",(1024,128),0); d=ImageDraw.Draw(im); f=font("serif_bold",118)
    for i in range(10): middle(d,51.2+102.4*i,62,str(i),f,255)
    save(im,"digits.png")

def dial():
    S=1024; im=Image.new("RGB",(S,S),(14,14,15)); d=ImageDraw.Draw(im); C=S/2; f=font("sign",58)
    for i in range(100):
        a=math.tau*i/100; long=i%10==0; half=i%5==0; r0=C-14; r1=r0-(84 if long else 62 if half else 40)
        p=lambda r:(C+r*math.sin(a),C-r*math.cos(a)); d.line([p(r0),p(r1)],fill=(238,234,220),width=8 if long else 5 if half else 3)
        if long:
            t=Image.new("L",(130,130),0); ImageDraw.Draw(t).text((65,65),str(i),font=f,fill=255,anchor="mm"); t=t.rotate(-math.degrees(a),resample=Image.BICUBIC); x,y=p(C-150); im.paste((238,234,220),(int(x-65),int(y-65)),t)
    save(im,"dial.jpg",90)

def laylight():
    """Leaded glass, lit from behind."""
    S=512; im=Image.new("RGB",(S,S),(236,204,138)); d=ImageDraw.Draw(im); C=S/2
    tones=[(240,214,150),(228,190,116),(244,224,172),(150,170,104),(206,150,76)]
    n=16
    for ring,(r0,r1) in enumerate([(0,60),(60,120),(120,190),(190,380)]):
        for i in range(n):
            a0,a1=(math.tau*(i+k)/n for k in (0,1)); p=lambda r,a:(C+r*math.sin(a),C-r*math.cos(a)); t=tones[(i%2)+(3 if ring==1 else 0)] if ring!=3 else tones[2 if i%2 else 0]
            j=1+dice.normal(0,.04); d.polygon([p(r0,a0),p(r1,a0),p(r1,a1),p(r0,a1)],fill=tuple(min(255,int(v*j)) for v in t),outline=(40,32,20),width=4)
    for w,c in ((26,(150,170,104)),(20,(40,32,20))): d.rectangle([0,0,S-1,S-1],outline=c,width=w)
    d.rectangle([22,22,S-23,S-23],outline=(150,170,104),width=18); d.rectangle([40,40,S-41,S-41],outline=(40,32,20),width=4); save(im,"laylight.jpg")

def mural():
    """Corn on one side, the harbor on the other, and a sun with too many rays."""
    W,H=2048,480; im=Image.new("RGB",(W,H),(206,162,92)); d=ImageDraw.Draw(im); sx,sy=W//2,H-60
    for i in range(37):
        a0,a1=(math.pi*(i+k)/37 for k in (0,1)); c=(226,188,116) if i%2 else (190,132,70); d.polygon([(sx,sy),(sx-1600*math.cos(a0),sy-1600*math.sin(a0)),(sx-1600*math.cos(a1),sy-1600*math.sin(a1))],fill=c)
    d.ellipse([sx-120,sy-120,sx+120,sy+120],fill=(242,214,150))
    for x,w,h in [(-190,54,130),(-128,60,190),(-60,120,290),(70,58,210),(136,50,150),(192,60,100)]:
        d.rectangle([sx+x,sy-h,sx+x+w,sy],fill=(74,58,48)); d.rectangle([sx+x+w*.55,sy-h,sx+x+w,sy],fill=(98,76,60))
    d.rectangle([sx-22,sy-350,sx+22,sy-290],fill=(74,58,48)); d.polygon([(sx-22,sy-350),(sx+22,sy-350),(sx,sy-400)],fill=(74,58,48))
    d.rectangle([W//2,sy,W,H],fill=(44,92,92)); d.rectangle([0,sy,W//2,H],fill=(94,84,38))
    for i in range(26): x=W//2+dice.integers(0,W//2); y=sy+dice.integers(4,56); d.line([(x,y),(x+dice.integers(30,120),y)],fill=(108,150,140),width=3)
    for x,s in ((1360,1.0),(1700,1.35)): # Two steamers.
        y=sy+18; p=lambda a,b:(x+a*s,y-b*s); d.polygon([p(-130,40),p(140,40),p(110,0),p(-110,0)],fill=(122,42,34)); d.rectangle([*p(-80,66),*p(80,40)],fill=(230,214,176)); 
        for k in (-40,0,40): d.rectangle([*p(k-9,120),*p(k+9,66)],fill=(40,36,34)); d.rectangle([*p(k-9,108),*p(k+9,98)],fill=(206,162,92))
        for k in range(8): r=16+k*5; a,b=p(40+k*26,136+k*12); d.ellipse([a-r,b-r,a+r,b+r],fill=(232,214,180) if k%2 else (216,194,154))
    for x in range(-20,W//2-200,58): # Corn, tall as houses.
        h=230+50*math.sin(x*.7)+dice.integers(-15,15); y=H; d.line([(x,y),(x,y-h)],fill=(74,92,42),width=9)
        for k in range(4):
            yy=y-60-k*48
            for s in (-1,1): d.polygon([(x,yy),(x+s*44,yy-44),(x+s*62,yy-20),(x+s*20,yy-6)],fill=(92,116,50) if s>0 else (66,84,40))
        d.ellipse([x-13,y-h-26,x+13,y-h+44],fill=(226,176,64)); d.polygon([(x-13,y-h+20),(x+13,y-h+20),(x,y-h+66)],fill=(92,116,50))
    d.rectangle([0,0,W-1,H-1],outline=(92,62,34),width=14); save(grain(im,5,1.2),"mural.jpg")

def mole(d,x,y,s,wave=False,hat=False,sleep=False):
    p=lambda a,b:(x+a*s,y+b*s); e=lambda a,b,rx,ry,c:d.ellipse([*p(a-rx,b-ry),*p(a+rx,b+ry)],fill=c)
    e(0,0,52,68,(74,62,58)); e(0,20,34,42,(196,168,140)); e(0,-52,42,38,(74,62,58)); e(0,-38,16,11,(214,130,120))
    for k in (-1,1):
        if sleep: d.arc([*p(k*17-9,-64),*p(k*17+9,-50)],0,180,fill=(20,20,20),width=max(2,int(3*s)))
        else: e(k*17,-60,7,8,(240,236,224)); e(k*17,-59,3,4,(20,20,20))
        d.ellipse([*p(k*17-13,-72),*p(k*17+13,-46)],outline=(20,20,20),width=max(2,int(3*s)))
        up=-46 if wave and k>0 else 14; e(k*56,up,17,13,(214,130,120)); e(k*24,68,20,10,(214,130,120))
    if hat: d.pieslice([*p(-46,-112),*p(46,-46)],180,360,fill=(222,184,60)); d.rectangle([*p(-54,-82),*p(54,-76)],fill=(222,184,60)); middle(d,*p(0,-93),"M",font("bold",max(8,int(22*s))),(40,40,40))

def lecture():
    """Twelve frames of the safety lecture, four across."""
    w,h=512,384; sheet=Image.new("RGB",(w*4,h*3)); tones=[(214,196,150),(168,186,176),(204,160,120),(150,168,186)]
    def frame(i,title,draw):
        im=Image.new("RGB",(w,h),tones[i%4]); d=ImageDraw.Draw(im); d.rectangle([0,h-74,w,h],fill=(48,46,44)); draw(d,im); middle(d,w/2,h-38,title,font("round",27),(240,228,196)); im=grain(im,6,.8)
        v=np.asarray(im).astype(float); yy,xx=np.mgrid[0:h,0:w]; f=1-.45*(((xx-w/2)/(w/2))**2+((yy-h/2)/(h/2))**2)/2; im=Image.fromarray((v*f[...,None]).clip(0,255).astype("uint8")); d=ImageDraw.Draw(im)
        for _ in range(3): x=int(dice.integers(0,w)); d.line([(x,0),(x+3,h)],fill=(230,220,200))
        sheet.paste(im,(i%4*w,i//4*h))
    def one(d,im): middle(d,w/2,96,"SO YOU ARE",font("deco",64),(60,40,36)); middle(d,w/2,176,"DOWNSTAIRS",font("deco",64),(150,48,38)); middle(d,w/2,250,"a lecture for tenants, in twelve pictures",font("script",28),(60,40,36))
    def two(d,im): d.ellipse([110,40,400,330],fill=(228,214,176)); mole(d,256,190,1.25,wave=True)
    def three(d,im):
        for k in range(7): d.rectangle([60+k*52,60+k*34,w,310],fill=(120-k*8,104-k*7,92-k*6))
        mole(d,170,72,.62,hat=True); mole(d,330,176,.62,hat=True); d.polygon([(420,40),(470,40),(445,86)],fill=(150,48,38))
    def four(d,im):
        d.rectangle([250,20,262,80],fill=(70,70,72)); d.pieslice([216,50,296,120],180,360,fill=(70,70,72)); mole(d,256,214,1.0)
        for k in range(26): x=206+k*4; y=100+(k*37)%190; d.line([(x,y),(x-4,y+18)],fill=(236,244,248),width=3)
    def bunks(d):
        for r in range(3):
            y=80+r*78; d.rectangle([60,y,452,y+12],fill=(90,96,92)); d.rectangle([64,y-14,448,y],fill=(176,164,130))
        for x in (60,250,440): d.rectangle([x,30,x+12,308],fill=(90,96,92))
    def five(d,im):
        bunks(d)
        for r in range(3):
            for c in range(2): x=112+c*192; y=54+r*78; d.ellipse([x-20,y-20,x+20,y+16],fill=(74,62,58)); d.arc([x-12,y-8,x+12,y+6],0,180,fill=(230,220,200),width=2)
    def six(d,im):
        d.rectangle([120,70,260,300],fill=(122,134,96))
        for y in (70,146,222,290): d.rectangle([114,y,266,y+10],fill=(96,108,76))
        middle(d,190,190,"WATER",font("bold",34),(236,226,190)); d.polygon([(320,190),(400,190),(388,300),(332,300)],fill=(214,232,238)); middle(d,360,150,"1 QT.",font("bold",40),(60,40,36))
    def seven(d,im):
        for k in range(6): x=96+(k%3)*120; y=66+(k//3)*120; d.rounded_rectangle([x,y,x+90,y+90],8,fill=(220,178,110),outline=(168,120,64),width=4); [d.ellipse([x+16+a*24,y+16+b*24,x+22+a*24,y+22+b*24],fill=(150,100,50)) for a in range(3) for b in range(3)]
    def eight(d,im):
        d.ellipse([240,60,440,260],outline=(70,72,70),width=22); d.line([(340,160),(270,240)],fill=(150,48,38),width=14); d.ellipse([252,226,290,262],fill=(150,48,38)); mole(d,170,196,1.0,wave=True)
    def nine(d,im):
        for k in range(12): mole(d,70+(k%6)*74,110+(k//6)*120,.46,hat=k%5==0)
    def ten(d,im):
        for k in range(13):
            if k<12: mole(d,56+(k%7)*66,110+(k//7)*120,.46)
        d.ellipse([388,158,438,212],fill=(30,30,32)); d.rounded_rectangle([382,200,444,276],22,fill=(30,30,32)) # Not a mole.
    def eleven(d,im):
        d.rounded_rectangle([150,20,362,310],14,fill=(112,118,112),outline=(70,72,70),width=10); d.ellipse([206,110,306,210],outline=(222,184,60),width=12)
        for a in range(0,180,60): t=math.radians(a); d.line([(256-44*math.cos(t),160-44*math.sin(t)),(256+44*math.cos(t),160+44*math.sin(t))],fill=(222,184,60),width=8)
        for k in (0,1): d.arc([382+k*20,120,412+k*20,190],290,70,fill=(60,40,36),width=6)
    def twelve(d,im): middle(d,w/2,120,"THE END",font("deco",80),(150,48,38)); mole(d,256,238,.8,sleep=True)
    for i,(t,f) in enumerate([("A TENANTS' COUNCIL PRESENTATION",one),("THIS IS MORTIMER",two),("WALK. DO NOT RIDE.",three),("ONE MINUTE EACH SIDE",four),("ONE BUNK, ONE PERSON",five),("ONE QUART A DAY",six),("SIX CRACKERS A DAY",seven),("TAKE YOUR TURN",eight),("COUNT EVERYBODY",nine),("IF THERE IS ONE TOO MANY",ten),("LET THEM KNOCK TWICE",eleven),("GO BACK TO THE BEGINNING",twelve)]): frame(i,t,f)
    save(sheet,"lecture.jpg",82)

def street():
    """The view up the periscope: the avenue in the blue hour, all round."""
    W,H=3072,512; im=Image.new("RGB",(W,H)); d=ImageDraw.Draw(im)
    for y in range(H): t=y/H; d.line([(0,y),(W,y)],fill=(int(120+70*t),int(128+64*t),int(120+40*t)))
    x=0
    for layer,(c,lo,hi,base) in enumerate([((112,120,112),150,330,380),((70,76,72),120,290,410)]):
        x=-20
        while x<W:
            w=int(dice.integers(60,170)); hgt=int(dice.integers(lo,hi))
            if layer==1 and (1180<x<1420 or 2500<x<2700): x+=w; continue
            d.rectangle([x,base-hgt,x+w,base],fill=tuple(int(v+dice.integers(-8,8)) for v in c))
            if layer==1:
                for wy in range(base-hgt+14,base-34,22):
                    for wx in range(x+9,x+w-12,17): d.rectangle([wx,wy,wx+8,wy+12],fill=(48,54,52))
                for k in range(w//44): d.rectangle([x+6+k*44,base-26,x+40+k*44,base-4],fill=(44,48,46)); d.polygon([(x+4+k*44,base-26),(x+42+k*44,base-26),(x+46+k*44,base-16),(x+k*44,base-16)],fill=(96,102,94))
            x+=w+int(dice.integers(0,6))
    d.rectangle([0,410,W,H],fill=(84,90,84)); d.rectangle([0,440,W,H],fill=(62,68,64))
    for k in range(0,W,150): d.rectangle([k,474,k+70,479],fill=(150,152,136))
    for k in range(90,W,420): # Lamp posts and parked cars, all pointing the same way.
        d.rectangle([k,270,k+6,436],fill=(34,38,36)); d.line([(k+3,272),(k+46,262)],fill=(34,38,36),width=5); d.ellipse([k+38,258,k+60,270],fill=(206,206,176))
        cx=k+150; d.rounded_rectangle([cx,412,cx+150,446],12,fill=(40,46,46)); d.polygon([(cx+30,414),(cx+48,390),(cx+104,390),(cx+126,414)],fill=(52,58,58)); [d.ellipse([cx+a,434,cx+a+26,460],fill=(20,22,22)) for a in (20,104)]
    im=im.filter(ImageFilter.GaussianBlur(1.1)); save(grain(im,7,.7),"street.jpg",80)

def posters():
    """Six notices, three across."""
    w,h=512,704; sheet=Image.new("RGB",(w*3,h*2))
    Y,K,W_=(226,184,52),(28,30,30),(232,226,206)
    def trefoil(d,x,y,r,a,b):
        d.ellipse([x-r,y-r,x+r,y+r],fill=a)
        for k in range(3): d.polygon([(x,y),*[(x+r*.86*math.sin(t),y+r*.86*math.cos(t)) for t in [math.radians(k*120+v) for v in range(-30,31,6)]]],fill=b)
    def put(i,bg,draw): im=Image.new("RGB",(w,h),bg); draw(ImageDraw.Draw(im)); sheet.paste(grain(im,5,1),(i%3*w,i//3*h))
    def a(d): trefoil(d,w/2,200,165,K,Y); middle(d,w/2,488,"FALLOUT\nSHELTER",font("bold",88),K); middle(d,w/2,620,"CAPACITY 147",font("bold",54),K)
    def b(d): d.rectangle([24,24,w-24,h-24],outline=(150,48,38),width=10); middle(d,w/2,120,"COUNT\nTHEM",font("deco",92),(150,48,38)); mole(d,w/2,380,1.7,hat=True,wave=True); middle(d,w/2,620,"AT SUPPER. AT LIGHTS OUT.",font("round",30),K)
    def c(d): middle(d,w/2,110,"QUIET",font("bold",120),W_); d.ellipse([136,200,376,440],fill=(222,204,150)); d.ellipse([190,180,430,420],fill=(44,62,84)); middle(d,w/2,560,"The walls are thick.\nThe curtains are not.",font("round",38),W_)
    def e(d): middle(d,w/2,90,"YOUR DAY",font("bold",72),(40,62,56)); [ (middle(d,60,190+k*62,t,font("sign",36),(150,48,38),"lm"),middle(d,210,190+k*62,s,font("sign_light",36),K,"lm")) for k,(t,s) in enumerate([("6:30","Lamps up"),("7:00","Crackers"),("8:00","Crank, first shift"),("10:00","Lessons"),("12:00","Crackers"),("5:00","Roll call"),("9:00","Lamps down"),("9:05","Roll call")])]
    def f(d):
        d.rectangle([0,0,w,150],fill=(150,48,38)); middle(d,w/2,76,"IS IT OVER?",font("bold",76),W_); [middle(d,60,230+k*76,t,font("round",34),K,"lm") for k,t in enumerate(["1. Read the needle.","2. Look up the scope.","3. Ask the radio.","4. Wait for two knocks.","5. Not one. Two."])]
    def g(d): d.ellipse([-120,300,w+120,900],fill=(196,150,66)); middle(d,w/2,120,"PUT IT\nBY",font("deco",120),(34,62,54)); d.rectangle([176,330,336,470],fill=(120,82,40)); d.ellipse([206,350,306,450],outline=(226,188,96),width=10); middle(d,w/2,560,"CORN & HARBOR TRUST",font("serif_bold",38),(34,24,18)); middle(d,w/2,620,"Below the street since 1887",font("serif",30),(34,24,18))
    for i,(bg,fn) in enumerate([(Y,a),((226,214,182),b),((44,62,84),c),((214,218,202),e),((226,220,200),f),((224,206,162),g)]): put(i,bg,fn)
    save(sheet,"posters.jpg",84)

def plot():
    """The command room's plotting map: an island, five sectors and rings around the building."""
    W,H=1536,1024; im=Image.new("RGB",(W,H),(24,42,40)); d=ImageDraw.Draw(im); line=(120,160,140)
    for x in range(0,W,96): d.line([(x,0),(x,H)],fill=(34,58,54))
    for y in range(0,H,96): d.line([(0,y),(W,y)],fill=(34,58,54))
    isle=[(560,980),(500,860),(520,640),(600,420),(700,220),(800,60),(900,40),(930,140),(880,340),(860,520),(800,700),(720,860),(640,980)]; d.polygon(isle,fill=(44,74,66)); d.line(isle+[isle[0]],fill=line,width=5)
    for side in ([(0,900),(260,700),(330,420),(470,200),(560,0)],[(1000,1024),(960,820),(1060,560),(1120,300),(1080,0)]): d.line(side,fill=line,width=4)
    for r in (90,190,310,450): d.ellipse([700-r,560-r,700+r,560+r],outline=(206,170,70),width=3)
    f=font("sign",30)
    for x,y,t in ((640,860,"1"),(560,640,"2"),(820,470,"3"),(720,300,"4"),(840,140,"5")): d.ellipse([x-26,y-26,x+26,y+26],outline=(230,226,206),width=3); middle(d,x,y,t,f,(230,226,206))
    d.rectangle([688,548,712,572],fill=(206,80,60)); middle(d,734,560,"HERE",f,(230,140,110),"lm")
    for x,y,t in ((170,230,"PALISADES"),(1300,420,"QUEENS SIDE"),(330,960,"HARBOR")): middle(d,x,y,t,font("sign",36),line)
    middle(d,1300,80,"SECTOR PLOT",font("bold",60),(230,226,206)); [d.line([(1140,150+k*44),(1470,150+k*44)],fill=(60,90,82),width=2) for k in range(4)]
    middle(d,1140,134+0,"Wind",f,line,"lm"); middle(d,1140,178,"Time of report",f,line,"lm"); middle(d,1140,222,"Roof watch: N. BELL",font("hand",40),(230,226,206),"lm"); middle(d,1140,900,"Still nothing.",font("hand",60),(230,226,206),"lm")
    save(grain(im,3),"plot.jpg")

if __name__=="__main__":
    made=dict(bank_floor=bank_floor,shelter_floor=shelter_floor,digits=digits,dial=dial,laylight=laylight,mural=mural,lecture=lecture,street=street,posters=posters,plot=plot)
    for n in sys.argv[1:] or made: made[n]()
    t=R/"docs/assets.csv"; rows={r["path"]:r for r in csv.DictReader(t.open())}
    rows["art/textures/basement_vault/"]=dict(path="art/textures/basement_vault/",description="The vault and shelter's floors and pictures. The marble is made from hotel_marble_cream and marble_black",source="tools/assets/basement_vault_pictures.py",author="Skyrise",licence="Own work")
    with t.open("w",newline="") as f: w=csv.DictWriter(f,["path","description","source","author","licence"],lineterminator="\n"); w.writeheader(); w.writerows(rows.values())
