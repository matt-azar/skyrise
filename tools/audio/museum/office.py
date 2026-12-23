"""Makes the sounds of the museum's office area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np
from synth import *
def m(n,*p): return mix(n,*p)
S={}
S["museum_off_drawer"]=lambda: m(.5,(0,shape(band(noise(.44),120,1400)*(.5+.5*band(noise(.44),high=20)*6),.05,.12),.6),(.35,decay(band(noise(.1),80,500),.05),1.2))
S["museum_off_thud"]=lambda: room(decay(band(noise(.35),40,260),.12)+decay(sine(62,.35),.1)*.6,.5,.2)
S["loop_museum_off_shelves"]=lambda: seamless(band(noise(3.0),70,420)*(.7+.3*np.sign(sine(7,3.0)))*.9+band(noise(3.0),1200,2600)*.12*(.5+.5*sine(3.5,3.0)),.5)
S["loop_museum_off_lift"]=lambda: seamless(sine(52,3.0)*.4+sine(104,3.0)*.25+band(noise(3.0),200,900)*.4*(.7+.3*sine(6,3.0)),.5)
S["museum_off_bell"]=lambda: room(ring(1650,BELL,1.6),.6,.2)
S["museum_off_glass"]=lambda: room(ring(2600,GLASS,.9),.4,.2)
S["museum_off_shell"]=lambda: m(.25,(0,ring(3100,WOOD,.12),.6),(.02,decay(band(noise(.08),1500,6000),.02),.5))
for i,(a,b) in enumerate([(1500,.9),(1720,1.),(1380,.95)]):
    S[f"museum_off_type_{i}"]=(lambda a=a,b=b: m(.16,(0,decay(band(noise(.06),900,7000),.012),1*b),(.004,decay(band(noise(.1),150,700),.03),.9),(.002,ring(a*2,WOOD,.06),.25)))
S["museum_off_type_stop"]=lambda: m(.12,(0,decay(band(noise(.08),300,2400),.018),1))
S["museum_off_type_bell"]=lambda: room(ring(2950,GLASS,1.0),.3,.12)
S["museum_off_type_return"]=lambda: m(.7,*[(i*.024,decay(band(noise(.03),1200,5000),.006),.45) for i in range(20)],(.0,shape(band(noise(.5),200,900),.02,.1),.3),(.5,decay(band(noise(.12),90,700),.04),1.2))
S["loop_museum_off_clock"]=lambda: m(4.0,*[(i+.02,decay(band(noise(.05),600+300*(i%2),2600),.012)+decay(sine(210-30*(i%2),.05),.02)*.5,.8) for i in range(4)])
R=44100
def wax(x,sec):
    x=x[:int(sec*R)];n=len(x);t=np.arange(n)/R
    x=band(x,260,3000);x=np.tanh(x/np.abs(x).max()*2.2)
    hiss=band(noise(sec),300,4200)[:n];hiss/=np.abs(hiss).max()
    thump=np.zeros(n);k=decay(band(noise(.05),400,1600),.01);k/=np.abs(k).max()
    for i in np.arange(0,sec-.1,1/2.67): j=max(0,int((i+dice.uniform(-.004,.004))*R));thump[j:j+len(k)]+=k[:n-j]*dice.uniform(.6,1)
    pops=np.zeros(n)
    for _ in range(int(sec*9)): pops[dice.integers(0,n-1)]=dice.uniform(-1,1)
    y=x*.62+hiss*.16+thump*.12+band(pops,600,4500)*.5
    e=np.minimum(1,np.minimum(t/.4,(sec-t)/.6)).clip(0,1);return y*e
def surf():
    s=24.;n=int(s*R);t=np.arange(n)/R;y=np.zeros(n);a=band(noise(s),200,3000)[:n];b=band(noise(s),200,900)[:n]
    for c in(2.2,8.6,15.4,21.3):
        up=np.exp(-((t-c)/1.5)**2)*(t<c)+np.exp(-(t-c).clip(0)/1.9)*(t>=c);y+=a*up+b*np.exp(-((t-c+1)/2.4)**2)*.8
    return wax(y+b*.15,s)
def ice():
    s=24.;n=int(s*R);t=np.arange(n)/R
    w=band(noise(s),300,900)[:n]*(.5+.5*np.sin(t*.7)*np.sin(t*.31+1))
    y=w/np.abs(w).max()*.5
    for c in(3.1,6.0,10.4,11.6,16.2,20.5):
        f=dice.uniform(900,1700);d=1.6;q=(t-c).clip(0);y+=np.sin(2*np.pi*(260*q+f*.22*(1-np.exp(-q/.22))))*np.exp(-q/.45)*(t>c)*.9
        y+=np.sin(2*np.pi*(150*q+f*.1*(1-np.exp(-q/.3))))*np.exp(-(q-.35).clip(0)/.6)*(t>c+.35)*.35
    return wax(y,s)
def bird():
    s=24.;n=int(s*R);y=np.zeros(n)
    def put(c,x,g=1.):
        j=int(c*R);x=np.asarray(x)[:n-j];y[j:j+len(x)]+=x*g
    def chirp(a,b,d): return shape(sine(slide(a,b,d),d),.01,.03)
    for k,c in enumerate((.8,1.3,1.8)): put(c,chirp(1700+200*k,2600,.3))
    for i in range(9): put(3+i*.11,chirp(2300,1500 if i%2 else 2700,.08))
    for i in range(4): put(4.6+i*.35,chirp(1200,2400,.2)); 
    for i in range(4): put(7.2+i*.62,decay(band(noise(.2),500,2200),.04),2.2)      # axe
    for i in range(3): put(11+i*.8,decay(band(noise(.05),1500,3000),.01),2.5);put(11.09+i*.8,decay(band(noise(.05),1200,2600),.012),2)  # shutter
    for i in range(6): put(14+i*.16,chirp(2600-i*150,1900,.12))
    put(16.4,ring(1320,[(1,1,.8),(2,.3,.5)],1.3),1.1);put(16.95,ring(1050,[(1,1,.8),(2,.3,.5)],1.5),1.1)  # elevator bell
    for k in range(5): put(19.4+k*.4,chirp(1500+k*180,2300,.28))
    return wax(y+band(noise(s),300,2500)[:n]*.05,s)
def crowd():
    s=26.;n=int(s*R);t=np.arange(n)/R;y=np.zeros(n)
    for v in range(46):
        f0=dice.uniform(95,230);ph=0;syl=np.interp(t,np.arange(0,s+.3,.19),(dice.random(int(s/.19)+3)**1.5)[:len(np.arange(0,s+.3,.19))])
        f=f0*(1+.08*np.sin(t*dice.uniform(1,3)+dice.uniform(0,6)))
        p=2*np.pi*np.cumsum(f)/R;src=sum(np.sin(p*h)/h**.7 for h in range(1,9))
        fm=dice.uniform(400,900);y+=band(src,fm,fm*3.2)[:n]*syl*dice.uniform(.3,1)
    y/=np.abs(y).max()
    for _ in range(12):
        c=dice.uniform(.5,16);g=ring(dice.uniform(2000,2900),[(1,1,.2),(2.4,.4,.1)],.35)*.18;j=int(c*R);y[j:j+len(g)]+=g
    stop=1/(1+np.exp((t-18.2)*16));return wax(y*stop*1.0+0,s) if False else wax_quiet(y*stop,s)
def wax_quiet(x,s): return wax(x,s)
S["museum_off_rec_surf"]=surf;S["museum_off_rec_ice"]=ice;S["museum_off_rec_bird"]=bird;S["museum_off_rec_crowd"]=crowd
if __name__=="__main__":
    for n,f in S.items():
        if len(sys.argv)<2 or n in sys.argv[1:]: save(n,f())
