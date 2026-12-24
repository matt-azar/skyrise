#!/usr/bin/env python3
"""Draws the Evenholm's playing cards, roulette layout and wheel into art/textures/hotel_cards/. Needs Pillow."""
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
R=Path(__file__).resolve().parents[2]; OUT=R/'art/textures/hotel_cards'
def font(n,s): return ImageFont.truetype(str(R/f'art/fonts/{n}.ttf'),s)
RED="#a81f2a";INK="#1c1b22";GOLD="#b48a3c";PAPER="#f4ecd9";GREEN="#17492f"
S=2 # drawn at twice the size, then shrunk
CW,CH=158*S,220*S
def pip(d,suit,x,y,r,c):
    if suit==1: d.polygon([(x,y-r*1.15),(x+r*.85,y),(x,y+r*1.15),(x-r*.85,y)],fill=c)
    elif suit==2: heart(d,x,y,r,c,1)
    elif suit==3: heart(d,x,y-r*.1,r,c,-1); stem(d,x,y,r,c)
    else:
        q=r*.5
        for a,b in((0,-.52),(-.52,.2),(.52,.2)): d.ellipse([x+a*r-q,y+b*r-q,x+a*r+q,y+b*r+q],fill=c)
        d.rectangle([x-r*.15,y-r*.3,x+r*.15,y+r*.5],fill=c); stem(d,x,y,r,c)
def stem(d,x,y,r,c): d.polygon([(x,y),(x+r*.4,y+r*1.1),(x-r*.4,y+r*1.1)],fill=c)
def heart(d,x,y,r,c,way):
    pts=[]
    for i in range(60):
        t=i/60*2*math.pi; hx=16*math.sin(t)**3; hy=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        pts.append((x+hx/16.5*r,y-(hy+2)/15.5*r*way))
    d.polygon(pts,fill=c)
LAY={1:[(0,0)],2:[(0,-1),(0,1)],3:[(0,-1),(0,0),(0,1)],4:[(-1,-1),(1,-1),(-1,1),(1,1)]}
LAY[5]=LAY[4]+[(0,0)];LAY[6]=LAY[4]+[(-1,0),(1,0)];LAY[7]=LAY[6]+[(0,-.5)];LAY[8]=LAY[7]+[(0,.5)]
F=[(-1,-1),(1,-1),(-1,-.34),(1,-.34),(-1,.34),(1,.34),(-1,1),(1,1)];LAY[9]=F+[(0,0)];LAY[10]=F+[(0,-.67),(0,.67)]
NAMES=["A","2","3","4","5","6","7","8","9","10","J","Q","K"]
def frame(paper=PAPER):
    im=Image.new("RGB",(CW,CH),paper); d=ImageDraw.Draw(im); return im,d
def face(suit,rank):
    im,d=frame(); c=RED if suit in(1,2) else INK
    f=font("deco",46*S//2+6)
    def corner():
        d.text((19*S,20*S),NAMES[rank-1],font=font("serif_bold",30*S),fill=c,anchor="mm"); pip(d,suit,19*S,45*S,8*S,c)
    corner(); im2=im.rotate(180); im.paste(im2.crop((CW-34*S,CH-60*S,CW,CH)),(CW-34*S,CH-60*S)); d=ImageDraw.Draw(im)
    cx,cy=CW/2,CH/2
    if rank==1:
        for i in range(24):
            a=i*math.pi/12; d.line([(cx+30*S*math.cos(a),cy+30*S*math.sin(a)),(cx+44*S*math.cos(a),cy+44*S*math.sin(a))],fill=GOLD,width=2*S)
        pip(d,suit,cx,cy,26*S,c)
    elif rank<=10:
        for a,b_ in LAY[rank]: pip(d,suit,cx+a*30*S,cy+b_*66*S,13*S,c)
    else: court(im,d,suit,rank,c)
    return im
def court(im,d,suit,rank,c):
    x0,y0,x1,y1=37*S,20*S,CW-37*S,CH-20*S
    half=Image.new("RGB",(x1-x0,(y1-y0)//2),"#efe2c2"); h=ImageDraw.Draw(half); w,hh=half.size; m=w/2
    for i in range(13): # rays behind the head
        a=math.pi*(i/12); h.polygon([(m,hh*.62),(m+200*S*math.cos(a-.05),hh*.62-200*S*math.sin(a-.05)),(m+200*S*math.cos(a+.05),hh*.62-200*S*math.sin(a+.05))],fill="#dfc88e")
    dark="#2a3350" if c==INK else "#6a1420"
    h.polygon([(0,hh),(4*S,hh*.86),(m-13*S,hh*.7),(m+13*S,hh*.7),(w-4*S,hh*.86),(w,hh)],fill=dark)
    for k in range(3): h.line([(m-22*S+k*7*S,hh),(m,hh*.72+k*7*S),(m+22*S-k*7*S,hh)],fill=GOLD,width=2*S)
    hair={11:"#7a4a22",12:"#2a2024",13:"#8a8478"}[rank]
    if rank==12: h.ellipse([m-18*S,hh*.3,m+18*S,hh*.74],fill=hair)
    else: h.rectangle([m-14*S,hh*.38,m+14*S,hh*.64],fill=hair)
    h.rectangle([m-5*S,hh*.6,m+5*S,hh*.74],fill="#e8c8a0"); h.ellipse([m-11*S,hh*.34,m+11*S,hh*.67],fill="#f0d4ae")
    if rank==13: h.polygon([(m-11*S,hh*.54),(m+11*S,hh*.54),(m+6*S,hh*.74),(m-6*S,hh*.74)],fill=hair)
    for q in(-1,1): h.line([(m+q*2.5*S,hh*.485),(m+q*7*S,hh*.485)],fill=INK,width=S+1) # eyes closed
    h.line([(m-3*S,hh*.6),(m+3*S,hh*.6)],fill="#a03038",width=S+1)
    top=hh*.36
    if rank==13: h.polygon([(m-16*S,top),(m-19*S,top-20*S),(m-9*S,top-10*S),(m,top-25*S),(m+9*S,top-10*S),(m+19*S,top-20*S),(m+16*S,top)],fill=GOLD)
    elif rank==12:
        h.pieslice([m-16*S,top-14*S,m+16*S,top+14*S],180,360,fill=GOLD); [h.ellipse([m+q*S-3*S,top-19*S,m+q*S+3*S,top-13*S],fill=c) for q in(-10,0,10)]
    else: h.polygon([(m-16*S,top+2*S),(m-14*S,top-10*S),(m+16*S,top-13*S),(m+14*S,top+2*S)],fill=dark); h.line([(m+12*S,top-6*S),(m+20*S,top-26*S)],fill=RED,width=3*S)
    pip(h,suit,10*S,11*S,8*S,c)
    im.paste(half,(x0,y0)); im.paste(half.rotate(180),(x0,y0+(y1-y0)//2))
    d.rectangle([x0,y0,x1,y1],outline=GOLD,width=2*S); d.line([(x0,CH/2),(x1,CH/2)],fill=GOLD,width=2*S)
def back():
    im,d=frame("#143828"); cx,cy=CW/2,CH/2
    d.rectangle([0,0,CW,CH],outline=PAPER,width=7*S); d.rectangle([11*S,11*S,CW-11*S,CH-11*S],outline="#c8a258",width=2*S)
    for y in range(4):
        for x in range(3):
            px,py=(31+x*48)*S,(52+y*50)*S
            for r in(24,17,10): d.arc([px-r*S,py-r*S,px+r*S,py+r*S],180,360,fill="#c8a258",width=2*S)
            d.line([(px-24*S,py),(px+24*S,py)],fill="#c8a258",width=S)
            for a in range(1,6): d.line([(px+10*S*math.cos(a*math.pi/6),py-10*S*math.sin(a*math.pi/6)),(px+24*S*math.cos(a*math.pi/6),py-24*S*math.sin(a*math.pi/6))],fill="#8c7a44",width=S)
    return im
sheet=Image.new("RGB",(13*160,5*222),PAPER)
def put(im,col,row): sheet.paste(im.resize((158,220),Image.LANCZOS),(col*160+1,row*222+1))
for s_ in range(4):
    for r_ in range(13): put(face(s_,r_+1),r_,s_)
put(back(),0,4)
OUT.mkdir(parents=True,exist_ok=True); sheet.save(OUT/'cards.jpg',quality=88)
# Roulette layout: 14 columns by 5 rows of cells, 0.09 m each
Q=80; W,H=14*Q,5*Q; im=Image.new("RGB",(W*2,H*2),GREEN); d=ImageDraw.Draw(im); q=Q*2; L="#e2c582"
REDS={1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36}
def cell(x,y,w,h,text,fill=None,size=60,f="serif_bold",turn=0):
    if fill: d.rounded_rectangle([x*q+14,y*q+14,(x+w)*q-14,(y+h)*q-14],30,fill=fill)
    d.rectangle([x*q,y*q,(x+w)*q,(y+h)*q],outline=L,width=5)
    d.text(((x+w/2)*q,(y+h/2)*q),text,font=font(f,size),fill="#f2e6c4",anchor="mm")
cell(0,0,1,3,"0",size=80)
for n in range(1,37): cell(1+(n-1)//3,2-(n-1)%3,1,1,str(n),RED if n in REDS else INK)
for i,t in enumerate(("1st 12","2nd 12","3rd 12")): cell(1+4*i,3,4,1,t)
for i,t in enumerate(("1 to 18","Even","","","Odd","19 to 36")): cell(1+2*i,4,2,1,t)
for i,c in((2,RED),(3,INK)):
    x=(2+2*i)*q; y=4.5*q; d.polygon([(x-110,y),(x,y-55),(x+110,y),(x,y+55)],fill=c,outline=L)
d.text((13.5*q,1.5*q),"THE\nEVENHOLM",font=font("deco",28),fill=L,anchor="mm",align="center")
im.resize((W,H),Image.LANCZOS).save(OUT/'layout.jpg',quality=88)
# Wheel
ORDER=[0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
N=1536; im=Image.new("RGB",(N,N),"#3a2216"); d=ImageDraw.Draw(im); c=N/2; step=360/37
d.ellipse([4,4,N-4,N-4],fill="#b48a3c"); d.ellipse([22,22,N-22,N-22],fill="#201410")
for i,n in enumerate(ORDER):
    a=-90+(i-.5)*step; col="#1b6a3c" if n==0 else RED if n in REDS else "#17161a"
    d.pieslice([30,30,N-30,N-30],a,a+step,fill=col)
    t=Image.new("RGBA",(120,120)); ImageDraw.Draw(t).text((60,60),str(n),font=font("serif_bold",62),fill="#f4ecd9",anchor="mm")
    t=t.rotate(-i*step,resample=Image.BICUBIC); ang=math.radians(-90+i*step); r=N*.44; im.paste(t,(int(c+r*math.cos(ang)-60),int(c+r*math.sin(ang)-60)),t)
for r in(.385,.27):
    d.ellipse([c-r*N,c-r*N,c+r*N,c+r*N],outline="#d8b060",width=8)
r=.27*N; d.ellipse([c-r,c-r,c+r,c+r],fill="#4a2a18",outline="#d8b060",width=8)
for i in range(37):
    a=math.radians(-90+(i-.5)*step); d.line([(c+.27*N*math.cos(a),c+.27*N*math.sin(a)),(c+.485*N*math.cos(a),c+.485*N*math.sin(a))],fill="#d8b060",width=5)
for i in range(16):
    a=i*math.pi/8; d.polygon([(c,c),(c+r*.95*math.cos(a-.07),c+r*.95*math.sin(a-.07)),(c+r*.95*math.cos(a+.07),c+r*.95*math.sin(a+.07))],fill="#7a4c28")
im.resize((768,768),Image.LANCZOS).save(OUT/'wheel.jpg',quality=88)
