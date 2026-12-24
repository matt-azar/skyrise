"""Paints the backdrops of the museum's dioramas into art/textures/museum_dioramas/."""
from pathlib import Path
import numpy as np, sys
from PIL import Image, ImageDraw, ImageFilter
W,H=2048,896
OUT=str(Path(__file__).resolve().parents[2]/'art/textures/museum_dioramas')+'/'
rng=np.random.default_rng(7)
def lerp(a,b,t): return a+(b-a)*t
def c(h): return np.array([int(h[i:i+2],16) for i in(1,3,5)],np.float32)
def noise1(n,cells):
    k=rng.random(cells+3); x=np.linspace(0,cells,n); i=x.astype(int); f=x-i; f=f*f*(3-2*f); return k[i]*(1-f)+k[i+1]*f-.5
def ridge(cells=4,octs=7,rough=.55): return sum(noise1(W,cells*2**o)*rough**o for o in range(octs))
def noise2(cx,cy,octs=4):
    r=np.zeros((H,W),np.float32); a=1.
    for o in range(octs):
        g=Image.fromarray(rng.random((cy*2**o+1,cx*2**o+1)).astype(np.float32)).resize((W,H),Image.BICUBIC); r+=(np.asarray(g)-.5)*a; a*=.5
    return r
Y,X=np.mgrid[0:H,0:W].astype(np.float32); Y/=H; X/=W
def sky(stops):
    ys=[s[0] for s in stops]; cs=np.array([c(s[1]) for s in stops]); return np.stack([np.interp(Y,ys,cs[:,i]) for i in range(3)],-1).astype(np.float32)
def put(im,mask,col): m=mask[...,None]; return im*(1-m)+np.asarray(col,np.float32)*m
def hill(im,base,amp,col,mist,mistcol,cells=4,rough=.55,depth=.18,trees=0):
    top=base-ridge(cells,7,rough)*amp
    if trees: top-=np.abs(noise1(W,trees))*.03+rng.random(W)*.006
    m=np.clip((Y-top[None,:])*H*.7,0,1)
    f=np.clip((Y-top[None,:])/depth,0,1)*mist
    tex=noise2(40,20,3)[...,None]*14
    return put(im,m,c(col)*(1-f[...,None])+c(mistcol)*f[...,None]+tex)
def strokes(im,passes=((26,9,14000),(14,5,30000),(7,2,45000)),keep=.45,ang=0.):
    """Repaints the picture in dabs of its own color, coarse to fine."""
    src=np.clip(im,0,255).astype(np.uint8); g=np.asarray(Image.fromarray(src).convert('L').filter(ImageFilter.GaussianBlur(5)),np.float32)
    gy,gx=np.gradient(g); out=Image.fromarray(src); d=ImageDraw.Draw(out)
    for L,w,n in passes:
        xs=rng.integers(0,W,n); ys=rng.integers(0,H,n); j=rng.normal(0,5,(n,3)); a0=rng.normal(ang,.35,n)
        for x,y,e,a in zip(xs,ys,j,a0):
            m=abs(gx[y,x])+abs(gy[y,x])
            if m>1.2: a=np.arctan2(gx[y,x],-gy[y,x])
            if m>4 and L>10: continue
            col=tuple(int(max(0,min(255,v+q))) for v,q in zip(src[y,x],e)); dx,dy=np.cos(a)*L,np.sin(a)*L
            d.line((x-dx,y-dy,x+dx,y+dy),fill=col,width=w)
    return Image.blend(out.filter(ImageFilter.GaussianBlur(.7)),Image.fromarray(src),keep)
def save(im,name,q=74): im.save(OUT+name+'.jpg',quality=q,optimize=True)
def sil(draw_fn,scale=2):
    m=Image.new('L',(W*scale,H*scale),0); draw_fn(ImageDraw.Draw(m),scale); return np.asarray(m.resize((W,H),Image.LANCZOS),np.float32)/255
def clouds(im,col,cx=5,cy=9,lo=.05,hi=.5,top=.0,bot=.5,s=1.):
    n=noise2(cx,cy,5); m=np.clip((n-lo)/(hi-lo),0,1)*np.clip((bot-Y)/.15,0,1)*np.clip((Y-top)/.08+.2,0,1)*s; return put(im,m,c(col))
def bump(cx,cy,rx,ry): return np.exp(-(((X-cx)/rx)**2+((Y-cy)/ry)**2))
def hudson():
    im=sky([(0,'#35496a'),(.2,'#6f7a92'),(.36,'#d79a72'),(.46,'#f3c98a'),(.52,'#f7dcae'),(1,'#f0c890')])
    im=clouds(im,'#8b5a62',4,16,.0,.5,.02,.40,.8); im=clouds(im,'#f8c088',6,24,.1,.6,.16,.46,.7)
    im+=bump(.56,.49,.16,.14)[...,None]*c('#ffd890')*.45
    im=hill(im,.46,.16,'#8d8296','.6' and .6,'#e8bc92',5)
    im=hill(im,.48,.24,'#6a6a80',.55,'#d8a888',3)
    # river
    r=np.clip((Y-.535)*H*.5,0,1); w=np.clip(1-np.abs(X-.55-(Y-.535)*.12)/(.10+(Y-.535)*1.1),0,1); w=np.clip(w*14,0,1)
    a=X-.55; vl=np.where(X<.55,.40+.12*(X/.55)**1.5,.52-(X-.55)*.42); 
    for side,b,amp,colr in ((0,.42,.18,'#46504f'),(1,.40,.2,'#3d4648')):
        top=b-ridge(4)*amp*.7+ (np.clip((np.linspace(0,1,W)-.36)/.16,0,1) if side==0 else np.clip((.74-np.linspace(0,1,W))/.13,0,1))**1.3*.17
        top-=np.abs(noise1(W,260))*.012
        m=np.clip((Y-top[None])*H*.6,0,1); f=np.clip((Y-top[None])/.2,0,1)[...,None]*.4
        im=put(im,m*(Y<.56),c(colr)*(1-f)+c('#a88874')*f+noise2(60,30,3)[...,None]*18)
    water=sky([(.5,'#f3cd98'),(.62,'#c49a86'),(.8,'#6d7488'),(1,'#3d4a60')])+noise2(6,120,3)[...,None]*34
    water+=(np.exp(-((X-.56)/.035)**2)*np.clip(1-(Y-.54)*2,0,1)*(noise2(8,200,2)>-.05))[...,None]*c('#ffd898')*.35
    im=put(im,np.clip((Y-.54)*H*.4,0,1),water)
    def ship(d,s):
        x,y=.575*W*s,.553*H*s; u=s*1.0
        d.polygon([(x-20*u,y-7*u),(x-15*u,y+2*u),(x+14*u,y+2*u),(x+21*u,y-9*u),(x+12*u,y-5*u),(x-12*u,y-4*u)],fill=235)
        for mx,h in((-9,30),(1,38),(11,27)):
            d.line((x+mx*u,y-4*u,x+mx*u,y-h*u),fill=235,width=max(1,int(u)))
            d.polygon([(x+(mx-6)*u,y-(h-4)*u),(x+(mx+5)*u,y-(h-4)*u),(x+(mx+7)*u,y-(h*.35)*u),(x+(mx-7)*u,y-(h*.35)*u)],fill=190)
    im=put(im,sil(ship),c('#4a3c3e'))
    im=hill(im,.73,.12,'#28302a',.25,'#4c4a40',6,.6,trees=500)
    save(strokes(im),'hudson')
def steppe():
    im=sky([(0,'#75879a'),(.3,'#a9b3ba'),(.46,'#d9d3c4'),(.52,'#e6dfd0'),(1,'#d5dade')]); im=clouds(im,'#8996a4',3,10,0,.6,0,.42,.7)
    im+=bump(.3,.44,.12,.1)[...,None]*40
    im=hill(im,.47,.10,'#a7b0ba',.7,'#dcd8ce',4); im=hill(im,.50,.06,'#98a2ab',.8,'#dcdad4',3)
    plain=sky([(.5,'#d8d8d2'),(.6,'#c3cbd0'),(.8,'#aab8c4'),(1,'#b9c6d0')])+noise2(10,60,4)[...,None]*30
    im=put(im,np.clip((Y-.525)*H*.15,0,1),plain)
    gr=np.clip(noise2(30,80,3)-.12,0,.5)*2*np.clip((Y-.56)*5,0,1); im=put(im,gr*.6,c('#9a8a66'))
    def mam(d,s,x,y,k,f=1):
        P=lambda pts:[(x+f*a*k,y-b*k) for a,b in pts]
        d.polygon(P([(-52,2),(-54,30),(-50,52),(-38,66),(-18,76),(2,86),(14,84),(20,74),(26,84),(36,96),(48,92),(56,78),(60,58),(63,36),(66,18),(62,6),(56,10),(56,34),(50,48),(42,46),(38,30),(36,0),(22,0),(22,24),(8,28),(-14,26),(-24,22),(-26,0),(-42,0),(-42,20)]),fill=255)
        d.polygon(P([(18,40),(22,14),(34,12),(36,40)]),fill=255)
        import math
        pts=[(56+22*math.sin(t),30-22*math.cos(t)+6) for t in np.linspace(-.6,2.3,14)]
        d.line(P(pts),fill=255,width=max(2,int(3.4*k)),joint='curve')
    for z,al,colr,herd in ((0,.50,'#77818c',[(.60,.548,.42),(.63,.55,.46),(.655,.549,.3),(.69,.552,.5),(.725,.55,.44),(.755,.549,.26),(.79,.552,.47)]),(1,.72,'#56606a',[(.20,.60,1.0),(.255,.603,.6),(.31,.606,1.12)])):
        m=sil(lambda d,s:[mam(d,s,x*W*s,y*H*s,k*s,1) for x,y,k in herd])
        fade=np.clip(1-(Y-(.535 if z==0 else .575))*8,.25,1)
        im=put(im,m*al*fade,c(colr))
    mist=np.clip(noise2(5,14,4)+.35,0,1)*np.exp(-((Y-.56)/.05)**2); im=put(im,mist*.75,c('#e2e0d8'))
    save(strokes(im,keep=.4),'steppe')
def swamp():
    im=sky([(0,'#3f4f3c'),(.3,'#7b8a5c'),(.5,'#c0bd80'),(.6,'#a9a970'),(1,'#3a4430')])+noise2(8,8,4)[...,None]*26
    im+=bump(.45,.42,.2,.3)[...,None]*c('#e8dc98')*.35
    def trunks(n,wr,col,al,top,mist):
        nonlocal im
        def f(d,s):
            for i in range(n):
                x=rng.random()*W*s; w=rng.uniform(*wr)*s; lean=rng.normal(0,14)*s; bt=(.62+rng.random()*.06)*H*s; cr=rng.uniform(-.1,top)*H*s
                d.polygon([(x-w*.8,bt),(x-w*.5+lean,cr),(x+w*.5+lean,cr),(x+w*.8,bt)],fill=255)
                d.polygon([(x-w*1.6,bt+4*s),(x-w*.7,bt-30*s),(x+w*.7,bt-30*s),(x+w*1.6,bt+4*s)],fill=255)
                for k in range(26): # crown fronds
                    a=rng.uniform(-3.3,.2); L=rng.uniform(4,9)*w+30*s; px,py=x+lean,cr; q=[]
                    for t in np.linspace(0,1,7): q.append((px+np.cos(a)*L*t,py+np.sin(a)*L*t*.7+L*.7*t*t))
                    d.line(q,fill=255,width=max(1,int(w*.13)))
        im=put(im,sil(f,1)*al,c(col)+noise2(200,30,2)[...,None]*20); im=put(im,np.exp(-((Y-.6)/.09)**2)*mist,c('#b5b67e'))
    trunks(26,(4,8),'#8d966a',.6,.4,.6); trunks(17,(9,16),'#66734e',.8,.32,.5); trunks(8,(20,32),'#3c4934',.95,.12,.35)
    wat=im[::-1][int(H*.0):]; idx=np.clip((2*.64*H-np.arange(H)).astype(int),0,H-1); ref=im[idx]*.62+c('#28301f')*.3
    wob=(noise2(6,160,3)*22).astype(int); ref=ref[np.arange(H)[:,None],np.clip(np.arange(W)[None]+wob,0,W-1)]
    im=put(im,np.clip((Y-.64)*H*.3,0,1),ref)
    save(strokes(im),'swamp')
def sea():
    im=sky([(0,'#0a2434'),(.25,'#061522'),(.6,'#030a12'),(1,'#020508')]); im+=bump(.5,-.1,.4,.35)[...,None]*c('#1a5068')*.4
    im=hill(im,.74,.2,'#04090e',.3,'#081620',5); im=hill(im,.86,.12,'#020507',0,'#081620',6)
    save(strokes(im+noise2(20,20,4)[...,None]*4,keep=.5),'sea',82)
def pines():
    im=sky([(0,'#0f1a30'),(.3,'#1f3350'),(.48,'#41607a'),(.56,'#6a8494'),(.62,'#33454c'),(1,'#161c1c')]); 
    st=(rng.random((H,W))>.9994)*np.clip(1-Y*2.6,0,1); st=np.asarray(Image.fromarray((st*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)),np.float32)/255*7; im+=st[...,None]*c('#dfe8f8')*.8
    im+=bump(.68,.2,.05,.11)[...,None]*c('#a8c0d8')*.5; im=put(im,np.clip((.016-np.hypot((X-.68),(Y-.2)*H/W))*W*.5,0,1),c('#f2efdc'))
    def layer(n,w,col,base,mist,al):
        nonlocal im
        def f(d,s):
            for i in range(n):
                x=rng.random()*W*s; ww=rng.uniform(*w)*s; b=(base+rng.random()*.03)*H*s; t=rng.uniform(.02,.32)*H*s
                d.polygon([(x-ww,b),(x-ww*.45,t),(x+ww*.45,t),(x+ww,b)],fill=255)
                for k in range(24):
                    y=t+(b-t)*(k/24)**1.2*.62; L=ww*(2+k*.42)*rng.uniform(.6,1.25)+10*s; sg=rng.choice([-1,1])
                    d.line([(x,y),(x+sg*L*.6,y-L*.05),(x+sg*L,y+L*.12)],fill=255,width=max(1,int(ww*.35)))
                    for q in range(46):
                        u=rng.uniform(.25,1.12); px=x+sg*L*u; r=ww*rng.uniform(.15,.55)+2*s; py=y+rng.normal(0,.35)*ww+L*.1*(u-.6); a=rng.uniform(-.9,.9); d.line((px-r*1.6,py-r*a,px+r*1.6,py+r*a),fill=255,width=max(2,int(r*.8)))
        im=put(im,sil(f,1)*al,c(col)); im=put(im,np.exp(-((Y-base)/.05)**2)*mist,c('#52697a'))
    layer(48,(2,4),'#36505f',.60,.5,.75); layer(24,(5,8),'#1e303a',.63,.4,.9); layer(9,(10,16),'#0c1518',.68,.15,1)
    im=put(im,np.clip((Y-.66)*H*.05,0,1),sky([(0,'#141a18'),(.66,'#26302f'),(1,'#15191a')])+noise2(60,60,3)[...,None]*14)
    save(strokes(im),'pines')
def skyline(name,base,night,stops,far,near,win,n1=70,n2=34):
    im=sky(stops); im=clouds(im,night,4,12,0,.6,0,base,.6)
    def row(n,wr,hr,col,wcol,p,ww):
        nonlocal im
        arr=im.copy(); xs=np.sort(rng.random(n))*W
        for x in xs:
            w=int(rng.uniform(*wr)); h=rng.uniform(*hr)*H; x0=int(x-w/2); y0=int(base*H-h); cc=c(col)*rng.uniform(.8,1.2)
            steps=[(0,1.)]+([(rng.uniform(.12,.3),rng.uniform(.5,.75))] if rng.random()<.6 else [])+([(.4,.25)] if rng.random()<.3 else [])
            for up,frac in steps:
                a=int(x0+w*(1-frac)/2); b=int(a+w*frac); t=int(y0-(h*up*.4)); a_,b_,t_=max(a,0),min(b,W),max(t,0)
                if b_<=a_ or t_>=H: continue
                sh=np.linspace(1.15,.8,b_-a_)[None,:,None]; gradient=np.linspace(0,.35,H-t_)[:,None,None]; body=cc*sh*(1-gradient)+c(stops[-2][1])*gradient; arr[t_:,a_:b_]=body
            if ww:
                for yy in range(y0+6,int(base*H),ww*2+3):
                    for xx in range(x0+4,x0+w-ww-2,ww+4):
                        if 0<=xx<W-ww and yy>0 and rng.random()<p: arr[yy:yy+ww+2,xx:xx+ww]=c(wcol)*rng.uniform(.55,1.1)
            if rng.random()<.3: # water tower
                tx=x0+w//2; r=max(4,w//9); yy=y0-r*3
                if 0<tx-r and tx+r<W and yy>0: arr[yy:yy+int(r*1.8),tx-r:tx+r]=cc*.55; arr[yy+int(r*1.8):y0,tx-r+1:tx-r+3]=cc*.5; arr[yy+int(r*1.8):y0,tx+r-3:tx+r-1]=cc*.5
        im=np.clip(arr,0,255)
    row(n1,(26,70),(.12,.42),far,win,.05,3); im=put(im,np.exp(-((Y-base)/.14)**2)*.45,c(stops[-2][1])); row(n2,(70,170),(.05,.27),near,win,.10,6)
    return im
def roof():
    im=skyline('roof',.72,'#3a3550',[(0,'#10162a'),(.3,'#27304a'),(.55,'#5a5468'),(.72,'#8d7470'),(1,'#1a1a22')],'#2f374c','#191e2c','#f0c070')
    save(strokes(im,passes=((14,5,16000),(7,2,40000)),keep=.6),'roof')
def window():
    im=skyline('window',1.1,'#48566a',[(0,'#4c5f78'),(.4,'#7688a0'),(.8,'#9aa6b4'),(1,'#8a94a0')],'#5c6a7e','#3a4658','#f4d898',50,22)
    save(strokes(im,passes=((14,5,16000),(7,2,40000)),keep=.6).resize((1024,448)),'window')
def wing():
    w,h=1024,256; S=2; m=Image.new('RGBA',(w*S,h*S),(200,190,130,0)); d=ImageDraw.Draw(m)
    xs=np.linspace(0,1,60); up=.5-.10*np.sin(xs*2.2)-.24*np.sin(np.pi*xs**.8)*.5; lo=.5+.42*np.sin(np.pi*np.clip(xs,0,1)**.62)*(1-.25*xs)+.02
    out=[(x*w*S*.985+4,u*h*S) for x,u in zip(xs,up)]+[(x*w*S*.985+4,v*h*S) for x,v in zip(xs[::-1],lo[::-1])]
    d.polygon(out,fill=(205,196,140,70)); vein=(70,48,24,255); mask=Image.new('L',m.size,0); ImageDraw.Draw(mask).polygon(out,fill=255)
    v=Image.new('RGBA',m.size,(0,0,0,0)); e=ImageDraw.Draw(v); e.line(out+out[:1],fill=vein,width=9)
    n=11
    lines=[[(x*w*S,lerp(u,l,(k/n)**1.1)*h*S) for x,u,l in zip(xs,up,lo)] for k in range(n+1)]
    for k,L in enumerate(lines): e.line(L,fill=vein,width=7 if k<3 else 3)
    for k in range(n):
        for i in range(1,59):
            for _ in range(2 if k>3 else 1):
                f=rng.random(); a=lines[k][i]; b=lines[k][i+1]; a2=lines[k+1][i]; b2=lines[k+1][i+1]
                e.line((lerp(a[0],b[0],f),lerp(a[1],b[1],f),lerp(a2[0],b2[0],f)+rng.normal(0,3),lerp(a2[1],b2[1],f)),fill=vein,width=2)
    m=Image.alpha_composite(m,Image.composite(v,Image.new('RGBA',m.size,(0,0,0,0)),mask)); m.resize((w,h),Image.LANCZOS).save(OUT+'wing.png')
import time
for n in (sys.argv[1:] or ['hudson','steppe','swamp','sea','pines','roof','window','wing']):
    t=time.time(); rng=np.random.default_rng(7); globals()[n](); print(n,round(time.time()-t,1))
