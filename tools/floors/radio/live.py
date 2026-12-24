"""The live room and the lobby of Halflight 108.3."""
from floor_kit import *
import random
from math import cos, sin, radians, atan2, degrees, pi

WAL="radio_walnut"; ORG="radio_orange"; TEAL="radio_teal"; BAF="radio_baffle"; CRM="radio_cream"
CREAM="#e8dcc0 r0.45"; ORANGE="#b8532a r0.4"; TEALP="#1f4a4c r0.45"; AMBER="#d89a3c r0.45"
DARK="#17120f r0.7"; BROWN="#3a2014 r0.4"; BRASS="#c9a45a r0.3 m0.85"; GLOW="#ffd9a0 r0.4 g1.6"
PROPS={}; PLACES=[]; LIGHTS=[]; VIEWS=[]
dice=random.Random(108)

# ---- shapes ----------------------------------------------------------------
def pol(r,a): return r*cos(radians(a)), r*sin(radians(a))
def ring(r0,r1,a0,a1,h,y,mat,n=24,cx=0,cz=0):
    """A slab bent round (cx,cz). Angles run from +x toward +z."""
    out=[[r1*cos(radians(a0+(a1-a0)*i/n)),r1*sin(radians(a0+(a1-a0)*i/n))] for i in range(n+1)]
    out+=[[r0*cos(radians(a1-(a1-a0)*i/n)),r0*sin(radians(a1-(a1-a0)*i/n))] for i in range(n+1)]
    return b(2*r1,1,h,cx,y+h/2-.5,cz+.5,mat,turn=[90,0,0],shape="prism",points=[[rn(x),rn(z)] for x,z in out])
def bend(r,a0,a1,y,rad,mat,n=28,sides=8): return tube([[pol(r,a0+(a1-a0)*i/n)[0],y,pol(r,a0+(a1-a0)*i/n)[1]] for i in range(n+1)],rad,mat,sides=sides)
def yaw_at(a): return -(a+90)
def curve_hits(r0,r1,a0,a1,h,n):
    out=[]; step=(a1-a0)/n; mid=(r0+r1)/2; wide=2*r1*sin(radians(step/2))
    for i in range(n):
        a=a0+step*(i+.5); x,z=pol(mid,a); q=hit(wide,h,r1-r0,x,0,z); q["turn"]=[0,rn(yaw_at(a)),0]; out.append(q)
    return out
def hc(dia,long,x,y,z,mat,axis="z",sides=None):
    """A lying cylinder, by its middle."""
    t=[90,0,0] if axis=="z" else [0,0,90]
    if sides: return lathe([[0,0],[dia/2,0],[dia/2,long],[0,long]],x,y-long/2,z,mat,sides=sides,turn=t)
    return cyl(dia,long,x,y-long/2,z,mat,turn=t)
def post(dia,h,x,y,z,mat,sides=10): return lathe([[0,0],[dia/2,0],[dia/2,h],[0,h]],x,y,z,mat,sides=sides)
def hoop(r,h,x,y,z,mat,sides=28,turn=None,t=.008): return lathe([[r-t,0],[r,0],[r+.002,h/2],[r,h],[r-t,h]],x,y,z,mat,sides=sides,turn=turn)
def tripod(x,z,top,mat="chrome",spread=.2,rise=.28,rad=.007,first=30):
    out=[post(.016,top-.05,x,.05,z,mat)]
    for i in range(3):
        a=first+120*i; dx,dz=pol(spread,a)
        out.append(tube([[x,rise,z],[x+dx,.02,z+dz]],rad,mat,sides=6)); out.append(b(.03,.02,.03,x+dx,0,z+dz,"plastic_black",.008))
    out.append(b(.03,.04,.03,x,rise-.02,z,"plastic_black",.008)); return out
def spline(pts,n=6):
    out=[]
    for i in range(len(pts)-1):
        p0=pts[max(i-1,0)];p1=pts[i];p2=pts[i+1];p3=pts[min(i+2,len(pts)-1)]
        for j in range(n):
            t=j/n
            out.append([.5*(2*p1[k]+(p2[k]-p0[k])*t+(2*p0[k]-5*p1[k]+4*p2[k]-p3[k])*t*t+(-p0[k]+3*p1[k]-3*p2[k]+p3[k])*t**3) for k in (0,1)])
    return out+[list(pts[-1])]
def disc(cx,cy,r,z,mat,d=.004,n=28,sx=1): return prism([[cx+r*sx*cos(2*pi*i/n),cy+r*sin(2*pi*i/n)] for i in range(n)],d,0,0,z,mat)
def seat(at,yaw=0,size=(.6,1,.6)): return {"at":[rn(v) for v in at],"yaw":rn(yaw),"size":list(size)}
def slats(w,h,y,z,step=.09,wide=.05,deep=.03,mat=WAL,x=0):
    n=int(w/step); return [b(wide,h,deep,x-(n-1)*step/2+i*step,y,z,mat) for i in range(n)]

# ---- instruments -----------------------------------------------------------
side=[[.11,.78],[-.13,.78],[-.13,.935],[-.075,1.035],[.11,1.035]]
q=[prism(side,.5,0,0,0,"#5a3018 r0.3",turn=[0,90,0]),
   prism([[p[0]*1.03,p[1]] for p in side],.012,-.25,0,0,"#2c160a r0.3",turn=[0,90,0]),prism([[p[0]*1.03,p[1]] for p in side],.012,.25,0,0,"#2c160a r0.3",turn=[0,90,0]),
   b(.52,.014,.25,0,1.033,.005,"#3a1e0e r0.25",.005),
   b(.3,.095,.006,-.06,.805,.131,"#3a2a1a r0.95"),b(.31,.006,.012,-.06,.8,.132,BRASS,.002),b(.31,.006,.012,-.06,.898,.132,BRASS,.002)]
q+=[tube([[-.2+.035*i,.806,.136],[-.2+.035*i+.02,.85,.136],[-.2+.035*i,.895,.136]],.0014,BRASS,sides=5) for i in range(9)]
q+=[b(.38,.1,.004,0,.936,.1,"#1a120c r0.3",turn=[-31.5,0,0])]
q+=[tube([[.24,.96,0],[.31,.96,0],[.335,.975,0]],.007,"chrome"),cyl(.022,.03,.335,.945,0,"chrome"),sph(.018,.018,.018,.335,1.388,0,"chrome",10),
    tube([[-.24,.985,.02],[-.297,1.0,.02]],.007,"chrome")]
for x in (-.2,.2):
    for z in (-.075,.095): q+=[tube([[x,.78,z],[x*1.35,.03,z*1.9]],.012,"#3a1e0e r0.35"),tube([[x*1.33,.06,z*1.87],[x*1.35,.0,z*1.9]],.0135,BRASS)]
q+=[tube([[0,.8,-.1],[.02,.3,-.16],[.1,.012,-.3],[.35,.01,-.7]],.004,DARK,sides=6),hit(.56,1.05,.26,0,0,0)]
PROPS["radio_theremin"]=prop(q,script="radio/theremin")

plain=[m for m in range(53,90) if m%12 in (0,2,4,5,7,9,11)]
def bar_x(m): return (plain.index(m)-10.5)*.0585 if m in plain else (plain.index(m-1)-10)*.0585
q=[]
for m in range(53,90):
    k=(m-53)/36; long=.44*(1-k)**1.3+.11; z=.115 if m in plain else -.135
    q.append(lathe([[0,0],[.019,0],[.019,long]],bar_x(m),.835-long,z,"#c4a560 r0.28 m0.8",sides=12))
for z in (.03,.2,-.05,-.22): q.append(b(1.36,.03,.018,0,.855,z,"#2c160a r0.35",.004))
for x in (-.69,.69):
    q+=[b(.035,.1,.56,x,.8,-.01,WAL,.012),tube([[x,.8,.2],[x,.06,.24]],.014,"chrome"),tube([[x,.8,-.2],[x,.06,-.24]],.014,"chrome"),b(.04,.035,.56,x,.055,0,"chrome",.01),
        cyl(.05,.05,x,0,.25,"plastic_black"),cyl(.05,.05,x,0,-.25,"plastic_black")]
q+=[hc(.022,1.38,0,.13,-.1,"chrome","x"),tube([[0,.13,-.1],[0,.13,.18]],.009,"chrome"),b(.34,.018,.07,0,.12,.2,"chrome",.006),tube([[0,.13,-.02],[0,.84,-.02]],.005,"chrome"),
    b(.07,.09,.16,.71,.74,.15,"#2c160a r0.3",.01),b(.1,.012,.03,0,.835,.235,BRASS,.003),hit(1.44,.88,.56,0,0,0)]
PROPS["radio_vibraphone"]=prop(q,script="radio/vibraphone")

HEAD="#efe6d0 r0.6"; SHELL="#b04a22 r0.22"
q=[lathe([[.245,0],[.25,0],[.25,.35],[.245,.35]],0,.105,-.325,SHELL,sides=36,turn=[90,0,0]),
   hc(.49,.004,0,.28,-.152,HEAD),hc(.49,.004,0,.28,-.498,"#efe6d0 r0.5"),hoop(.262,.03,0,.265,-.16,"#5a3018 r0.3",36,[90,0,0],.02),hoop(.262,.03,0,.265,-.49,"#5a3018 r0.3",36,[90,0,0],.02)]
for i in range(8):
    x,y=pol(.262,22.5+45*i); q+=[hc(.012,.3,x,.28+y,-.325,"chrome",sides=8),b(.02,.03,.05,x*.985,.265+y*.985,-.325,"chrome",.006)]
for s_ in (-1,1): q+=[tube([[s_*.2,.2,-.42],[s_*.36,.01,-.52]],.008,"chrome"),]
def drum(dia,h,x,y,z,n,legs=False):
    r=dia/2
    o=[lathe([[r-.006,0],[r,0],[r,h],[r-.006,h]],x,y,z,SHELL,sides=30),cyl(dia-.006,.003,x,y+h-.004,z,HEAD),cyl(dia-.006,.003,x,y,z,HEAD),hoop(r+.008,.014,x,y+h-.006,z,"chrome"),hoop(r+.008,.014,x,y-.006,z,"chrome")]
    for i in range(n):
        dx,dz=pol(r+.008,360*i/n+20); o+=[b(.016,.04,.016,x+dx,y+h/2-.02,z+dz,"chrome",.005),post(.005,h,x+dx,y,z+dz,"chrome",6)]
        if legs and i%2==0: o+=[post(.011,y+h*.6,x+dx*1.05,.0,z+dz*1.05,"chrome"),cyl(.024,.02,x+dx*1.05,0,z+dz*1.05,"plastic_black")]
    return o
q+=drum(.36,.13,-.2,.527,.2,8)+tripod(-.2,.2,.5)+[tube([[-.2,.46,.2],[-.2+dx,.52,.2+dz]],.006,"chrome") for dx,dz in (pol(.17,a) for a in (0,120,240))]
q+=drum(.32,.21,.02,.585,-.18,6)+[post(.02,.12,.02,.5,-.26,"chrome")]+drum(.4,.37,.5,.225,.2,6,True)
q+=tripod(-.58,.02,.88,first=80)+[post(.006,.1,-.58,.84,.02,"chrome",8),b(.08,.015,.24,-.5,.03,.14,"chrome",.005,turn=[8,12,0])]
q+=tripod(.6,-.22,.94,first=10)+tripod(-.42,-.38,1.15,first=50)
q+=[b(.09,.012,.26,0,.03,0,"chrome",.004,turn=[9,0,0]),b(.12,.02,.3,0,0,-.0,DARK,.004),b(.012,.1,.012,-.045,.02,-.13,"chrome"),b(.012,.1,.012,.045,.02,-.13,"chrome")]
q+=[hit(1.0,.6,.62,0,0,-.2),hit(.42,.66,.42,-.25,0,.18),hit(.42,.6,.42,.5,0,.2)]
PROPS["radio_drum_kit"]=prop(q,script="radio/drum_kit")

half=spline([[.03,1.33],[.075,1.28],[.17,1.2],[.245,1.1],[.25,1.0],[.215,.93],[.185,.86],[.175,.79],[.19,.71],[.255,.64],[.32,.54],[.335,.43],[.3,.31],[.2,.215],[.0,.19]],5)
full=[[x,y] for x,y in half]+[[-x,y] for x,y in reversed(half[:-1])]
inner=[[x*.955,.765+(y-.765)*.965] for x,y in full]
VARN="#8a4316 r0.2"
q=[prism(full,.022,0,0,.085,VARN),prism(full,.022,0,0,-.085,"#6a3010 r0.22"),prism(inner,.15,0,0,0,"#4a200c r0.28"),
   tube([[x*.97,.765+(y-.765)*.975,.0965] for x,y in full],.0022,"#2a1208 r0.3",sides=5)]
for s_ in (-1,1): # f-holes
    f=spline([[s_*.085,.86],[s_*.066,.845],[s_*.07,.8],[s_*.1,.72],[s_*.118,.665],[s_*.112,.635],[s_*.095,.64]],5)
    q+=[tube([[x,y,.0965] for x,y in f],.0055,"#100806 r0.9",sides=6),disc(s_*.085,.855,.012,.0965,"#100806 r0.9",.004,12),disc(s_*.098,.643,.014,.0965,"#100806 r0.9",.004,12)]
q+=[prism([[-.075,0],[-.045,0],[-.03,.03],[.03,.03],[.045,0],[.075,0],[.062,.05],[.045,.062],[-.045,.062],[-.062,.05]],.014,0,.605,.122,"#d8b888 r0.6",turn=[0,0,0]),
    b(.09,.02,.02,0,.648,.138,"#d8b888 r0.6",.006),
    prism([[-.022,0],[.022,0],[.045,.27],[-.045,.27]],.016,0,.3,.118,"#141010 r0.3",turn=[4,0,0]),
    tube([[0,.31,.115],[0,.22,.1],[0,.2,.06]],.004,DARK),post(.012,.2,0,0,0,"chrome"),b(.03,.02,.03,0,0,0,"plastic_black",.008),
    b(.056,.7,.022,0,.925,.0865,"#120d0b r0.28",.008,turn=[-4.6,0,0]),
    b(.046,.38,.05,0,1.27,.045,"#6a3010 r0.22",.02,turn=[-4.6,0,0]),b(.05,.2,.045,0,1.6,.035,"#5a280e r0.22",.012,turn=[4,0,0]),
    b(.05,.012,.03,0,1.612,.066,"#e8dcc0 r0.4",.003)]
for i in range(4):
    s_=-1 if i%2 else 1; y=1.66+.035*i; q+=[hc(.012,.11,s_*.045,y,.035,BRASS,"x",8),b(.03,.034,.008,s_*.105,y-.017,.035,BRASS,.003)]
q+=[hc(.075,.05,0,1.845,.028,"#5a280e r0.22","x",20),hc(.05,.062,0,1.845,.028,"#3a1808 r0.25","x",16),hc(.022,.074,0,1.845,.028,"#8a4316 r0.2","x",12)]
# Its stand.
q+=[tube([[-.26,.02,.16],[-.2,.24,.13],[-.17,.26,-.02],[-.12,.3,-.2]],.011,DARK),tube([[.26,.02,.16],[.2,.24,.13],[.17,.26,-.02],[.12,.3,-.2]],.011,DARK),
    tube([[0,.02,-.42],[0,.3,-.2],[0,1.2,-.13],[0,1.42,-.07]],.012,DARK),tube([[-.12,.3,-.2],[.12,.3,-.2]],.011,DARK),tube([[-.06,1.43,.03],[-.055,1.42,-.06],[.055,1.42,-.06],[.06,1.43,.03]],.009,DARK),
    hit(.62,1.35,.24,0,0,0),hit(.1,1.88,.12,0,0,0)]
PROPS["radio_upright_bass"]=prop(q,script="radio/upright_bass")

q=[b(.68,.54,.2,0,.75,-.06,WAL,.012),b(.68,.15,.3,0,.75,0,"#cfc4a8 r0.4 m0.3",.012),
   b(.62,.37,.018,0,.885,.052,"#b8b2a2 r0.35 m0.6",.006,turn=[-11.46,0,0]),b(.7,.02,.24,0,1.285,-.06,"#2c160a r0.35",.006),
   b(.16,.05,.045,0,.892,.115,"#2a2622 r0.4",.008,turn=[-11.46,0,0]),b(.045,.03,.02,0,.9,.142,BRASS,.004,turn=[-11.46,0,0]),
   b(.13,.055,.006,.165,.81,.151,"#120c08 r0.2",.002),b(.26,.07,.004,-.135,.8,.151,"#3a2a1c r0.5",.002)]
for x in (-.09,.09): q.append(hc(.018,.03,x,.92,.105,"chrome"))
q+=[tube([[-.25,.98,.105],[-.09,.913,.125],[.09,.913,.125],[.235,.985,.105]],.0022,"#3a2216 r0.4",sides=5)]
for i,c in enumerate(("#a02818 r0.4","#e8dcc0 r0.4","#e8dcc0 r0.4","#e8dcc0 r0.4")): q.append(b(.032,.016,.02,-.03+i*.04,.765,.155,c,.004))
for x in (-.28,.265): q+=[hc(.036,.03,x,.835,.16,"#2a160e r0.35"),b(.004,.014,.004,x,.838,.175,"#e8dcc0 r0.5")]
for x in (-.32,.32):
    for z in (-.18,.12): q+=[post(.022,.72,x,.04,z,"steel"),cyl(.05,.045,x,0,z,"plastic_black")]
    q.append(b(.022,.022,.32,x,.73,-.03,"steel",.005)); q.append(b(.022,.022,.32,x,.2,-.03,"steel",.005))
q+=[b(.66,.02,.32,0,.215,-.03,WAL,.005),b(.68,.02,.34,0,.735,-.03,WAL,.005)]
for i,c in enumerate((ORANGE,CREAM,TEALP,CREAM,"#7c5a30 r0.6",ORANGE,CREAM)): q.append(b(.028,.27,.27,-.2+i*.033,.235,-.03,c,.003,turn=[0,0,6 if i==6 else 0]))
q+=[cyl(.27,.03,.17,.235,-.02,"#c9b48a r0.35 m0.6"),cyl(.1,.034,.17,.234,-.02,DARK)]
q+=[b(.16,.03,.24,.52,0,.2,DARK,.008),b(.13,.014,.2,.52,.03,.19,"#b8532a r0.5",.005,turn=[-7,0,0]),tube([[.52,.02,.08],[.5,.01,-.1],[.36,.01,-.2],[.32,.3,-.18]],.005,DARK,sides=6)]
q+=[hit(.72,1.3,.36,0,0,-.03)]
PROPS["radio_loop_deck"]=prop(q,script="radio/loop_pedal")

q=[b(.66,.64,.32,0,.05,0,"#3a2418 r0.8",.02),b(.6,.5,.01,0,.08,.161,"#c8a878 r0.95",.004),b(.62,.075,.012,0,.617,.16,"#1a120c r0.35",.004),b(.68,.03,.34,0,.69,0,"#2c160a r0.35",.01),
   b(.34,.02,.14,0,.7,-.1,"#8a8478 r0.35 m0.7",.004),tube([[-.12,.72,0],[-.12,.76,0],[.12,.76,0],[.12,.72,0]],.012,DARK)]
q+=[b(.004,.5,.003,-.28+i*.04,.08,.167,"#8a6a40 r0.9") for i in range(15)]+[b(.64,.012,.012,0,.07,.166,BRASS,.003),b(.64,.012,.012,0,.585,.166,BRASS,.003)]
for i in range(5): q+=[hc(.034,.022,-.25+i*.075,.655,.176,CREAM,sides=16),b(.003,.012,.003,-.25+i*.075,.655,.187,DARK)]
for x in (-.27,.27):
    for z in (-.11,.11): q.append(cyl(.05,.05,x,0,z,"plastic_black"))
q.append(hit(.66,.72,.33,0,0,0))
PROPS["radio_live_amp"]=prop(q,script="radio/live_amp")

# ---- live room furniture ---------------------------------------------------
q=[b(.5,.34,.012,0,.905,-.035,"#1c1815 r0.5",.004,turn=[-20.6,0,0]),b(.5,.014,.06,0,.905,.05,"#1c1815 r0.5",.004)]+tripod(0,-.02,1.0,"#1c1815 r0.5",.26,.3,.008)
PROPS["radio_music_stand"]=prop(q+[hit(.3,1.1,.12,0,0,0)],script="radio/live_music_stand")

q=[lathe([[0,0],[.2,0],[.205,.012],[.12,.03],[.03,.045],[.022,.07],[.022,.62],[0,.62]],0,0,0,"chrome",24),bend(.15,0,360,.24,.009,"chrome",20)]
q+=[tube([[.022*cos(a),.24,.022*sin(a)],[.15*cos(a),.24,.15*sin(a)]],.006,"chrome",sides=6) for a in (0,2.094,4.189)]
PROPS["radio_stool"]=prop(q+[hit(.3,.66,.3,0,0,0)],script="radio/live_stool",seats=[seat((0,.685,0),0,(.46,.95,.46))])

def mic(x,y,z,pitch): # head at the origin of a boom
    return [hc(.05,.13,x,y,z,"#a8a49a r0.35 m0.7",sides=16),sph(.056,.056,.06,x,y-.028,z+.07,"#6a665e r0.5 m0.6",12),hoop(.0275,.012,x,y-.006,z+.045,BRASS,16,[90,0,0])]
q=tripod(0,-.55,1.35,"#1c1815 r0.45",.3,.12,.009)+[tube([[0,1.33,-.85],[0,1.4,-.55],[0,1.375,-.07]],.007,"#1c1815 r0.45"),hc(.05,.09,0,1.325,-.86,DARK)]+mic(0,1.35,0,0)
q+=[tube([[0,1.35,-.06],[.02,1.3,-.2],[.015,1.35,-.5],[.02,.7,-.56],[.03,.05,-.55],[.3,.006,-.8]],.0035,DARK,sides=5)]
PROPS["radio_mic_boom"]=prop(q+[hit(.12,1.35,.12,0,0,-.55)],script="radio/live_mic")
q=[lathe([[0,0],[.13,0],[.13,.012],[.03,.025],[.01,.04],[.01,.5],[0,.5]],0,0,-.12,"#1c1815 r0.45",20),tube([[0,.5,-.12],[0,.56,-.1],[0,.56,-.06]],.007,"#1c1815 r0.45")]+mic(0,.56,0,0)
PROPS["radio_mic_low"]=prop(q+[tube([[0,.55,-.07],[.03,.3,-.16],[.06,.01,-.2],[.4,.006,-.4]],.0035,DARK,sides=5),hit(.1,.5,.1,0,0,-.12)],script="radio/live_mic")

q=[]
for i,(r,m) in enumerate(((3.02,"#e8dcc0 r0.95"),(2.92,ORG),(2.25,"#7c3418 r0.95"),(2.12,"#d8843c r0.95"),(1.55,ORG),(1.2,"#e8dcc0 r0.95"),(1.12,"#8a3c1c r0.95"))): q.append(lathe([[0,.004+.0014*i],[r-.01,.004+.0014*i],[r,.001]],0,0,0,m,sides=64) if 0 else lathe([[r,0],[r-.008,.005+.0015*i],[0,.005+.0015*i]],0,0,0,m,sides=64))
PROPS["radio_rug"]=prop(q)
def cable(pts,mat=DARK,rad=.005): return tube([[x,rad+.012,z] for x,z in spline(pts,6)],rad,mat,sides=6)
PROPS["radio_cables"]=prop([cable([[2.2,-2.2],[1.2,-1.3],[.6,-.3],[1.3,.6],[2.4,1.0]]),cable([[-2.3,.5],[-1.2,.9],[-.4,.2],[.6,-.9],[1.9,-2.3]],"#b8532a r0.6"),cable([[0,1.4],[.5,.7],[.2,-.4],[1.5,-1.7],[2.0,-2.4]]),
  cable([[-1.4,-1.5],[-.6,-1.9],[.5,-1.5],[1.6,-2.4]],"#c9b48a r0.6")]+[cable([[2.6+pol(.13+.004*i,30*i)[0],-1.2+pol(.13+.004*i,30*i)[1]] for i in range(40)])])
q=[b(1.2,1.3,.06,0,.16,0,WAL,.015),b(1.1,1.2,.03,0,.21,.03,ORG,.014),b(1.1,1.2,.03,0,.21,-.03,TEAL,.014),b(.3,.02,.03,0,1.45,0,BRASS,.006)]
for x in (-.5,.5): q+=[b(.05,.04,.44,x,.07,0,WAL,.012),b(.05,.12,.05,x,.08,0,WAL,.01),cyl(.045,.07,x,0,.18,"plastic_black"),cyl(.045,.07,x,0,-.18,"plastic_black")]
for i in range(4):
    for j in range(4):
        for z,m in ((.046,"#7c3418 r0.8"),(-.046,"#143436 r0.8")): q.append(sph(.018,.018,.01,-.41+i*.273,.35+j*.3,z,m,8))
q.append(hit(1.24,1.5,.12,0,0,0))
PROPS["radio_gobo"]=prop(q,script="radio/live_screen")
q=[b(1.24,.11,.03,0,.12,.015,WAL,.008)]
for i in range(4): q+=[tube([[-.42+i*.28,.19,.03],[-.42+i*.28,.182,.085],[-.42+i*.28,.2,.11]],.007,BRASS)]
PROPS["radio_headphone_rack"]=prop(q,script="radio/live_headphones")
PROPS["radio_silence_lamp"]=prop([b(.8,.25,.06,0,0,.035,WAL,.012),b(.76,.21,.01,0,.02,.066,BRASS,.004),b(.03,.05,.03,0,.25,.03,BRASS,.006)],script="radio/live_silence")
PROPS["radio_floor_lamp"]=prop([lathe([[0,0],[.15,0],[.155,.015],[.03,.035],[.011,.06],[.011,1.5],[0,1.5]],0,0,0,BRASS,20),tube([[.011,1.4,0],[.2,1.39,0]],.004,BRASS),tube([[0,1.4,0],[-.2,1.39,0]],.004,BRASS),
  tube([[.06,1.42,0],[.06,1.2,0]],.0015,BRASS,sides=5),sph(.014,.014,.014,.06,1.18,0,BRASS,8),hit(.24,1.4,.24,0,0,0)],script="radio/live_lamp")
q=[hc(.028,5.7,0,2.7,.13,BRASS,"x"),sph(.06,.06,.06,-2.87,2.67,.13,BRASS,12),sph(.06,.06,.06,2.87,2.67,.13,BRASS,12)]
for x in (-2.7,0,2.7): q.append(b(.025,.04,.14,x,2.68,.065,BRASS,.006))
q+=[hoop(.02,.006,-2.6+i*.065,2.678,.13,BRASS,10,[0,0,90],.004) for i in range(18)]+[hoop(.02,.006,2.6-i*.065,2.678,.13,BRASS,10,[0,0,90],.004) for i in range(18)]
PROPS["radio_curtain"]=prop(q,script="radio/live_curtain",)
def panel(mat,btn): return prop([b(1.2,2.3,.05,0,0,.025,WAL,.01),b(1.1,2.2,.05,0,.05,.045,mat,.02)]+[sph(.022,.022,.012,-.4+.4*i,.35+.5*j,.071,btn,8) for i in range(3) for j in range(4)])
PROPS["radio_panel_orange"]=panel(ORG,"#7c3418 r0.8"); PROPS["radio_panel_teal"]=panel(TEAL,"#143436 r0.8"); PROPS["radio_panel_brown"]=panel(BAF,"#4a3a2c r0.8")
q=[b(1.44,2.4,.03,0,0,.015,"#2c160a r0.6",.004)]
for i in range(8):
    for j in range(13):
        h=.03+.028*((i*i*3+j*j*5+i*j)%7); q.append(b(.165,.17,h,-.6125+i*.175,.06+j*.176,.03+h/2,WAL if (i+j)%4 else "#7a4a28 r0.5"))
PROPS["radio_diffuser"]=prop(q)
PROPS["radio_slats"]=prop([b(1.8,3.3,.012,0,.05,.006,"#120d0a r0.9")]+slats(1.8,3.3,.05,.027))
def cloud(r,m1,m2,m3):
    return prop([lathe([[0,0],[r*.35,0],[r*.35,.06],[0,.06]],0,-.03,0,m3,40),lathe([[r*.35,0],[r*.68,0],[r*.68,.07],[r*.35,.07]],0,-.015,0,m2,48),lathe([[0,0],[r-.03,0],[r,.03],[r,.07],[r-.03,.1],[0,.1]],0,0,0,m1,56)]+[post(.008,.4,x*r*.6,.08,z*r*.6,"chrome",6) for x,z in ((1,0),(-.5,.87),(-.5,-.87))])
PROPS["radio_cloud_a"]=cloud(1.35,"#e8dcc0 r0.9","#b8532a r0.9","#d89a3c r0.9"); PROPS["radio_cloud_b"]=cloud(.8,"#1f4a4c r0.9","#e8dcc0 r0.9","#1f4a4c r0.9"); PROPS["radio_cloud_c"]=cloud(.95,"#8a3c1c r0.9","#d89a3c r0.9","#e8dcc0 r0.9")
# Benches, cases, coffee.
q=[b(2.1,.05,.5,0,.27,0,WAL,.015),b(2.1,.05,.06,0,.32,-.24,WAL,.01)]
for i in range(3): q+=[b(.68,.13,.5,-.69+i*.69,.32,.0,ORG,.045)]
for x in (-.85,.85): q+=[b(.05,.27,.42,x,0,0,WAL,.012)]
PROPS["radio_bench"]=prop(q+[hit(2.1,.44,.5,0,0,0)],seats=[seat((-.69+i*.69,.45,0),0,(.68,.95,.6)) for i in range(3)])
def case(w,h,d,x,y,z,mat,turn=0):
    t=[0,turn,0]; o=[b(w,h,d,x,y,z,mat,.012,turn=t)]
    if not turn:
        for sx in (-1,1):
            for sy in (0,1): o.append(b(w+.01,.02,.02,x,y+(h-.02)*sy,z+sx*(d/2-.005),"steel",.005))
        o+=[b(.05,.05,.012,x-w*.28,y+h*.6,z+d/2+.004,"chrome",.004),b(.05,.05,.012,x+w*.28,y+h*.6,z+d/2+.004,"chrome",.004),tube([[x-.06,y+h*.45,z+d/2],[x-.05,y+h*.45,z+d/2+.03],[x+.05,y+h*.45,z+d/2+.03],[x+.06,y+h*.45,z+d/2]],.007,DARK)]
    return o
PROPS["radio_cases"]=prop(case(.9,.42,.5,0,0,0,"#1f3a3c r0.7")+case(.62,.3,.4,-.1,.42,.02,"#2a211a r0.7")+case(.34,.16,.26,-.15,.72,0,"#7c3418 r0.6",18)+[lathe([[.1,0],[.16,0],[.17,.03],[.15,.07],[.1,.07]],.27,.42,.02,DARK,20),hit(.9,.72,.5,0,0,0)])
q=[cyl(.56,.03,0,.47,0,WAL),lathe([[0,0],[.18,0],[.18,.012],[.03,.03],[.02,.47],[0,.47]],0,0,0,"chrome",20)]
for i,(x,z,c) in enumerate(((-.13,.08,CREAM),(.02,.16,CREAM),(-.08,-.12,CREAM),(.12,-.13,CREAM),(.17,.06,ORANGE))):
    q+=[lathe([[0,0],[.03,0],[.038,.03],[.038,.075],[.034,.075],[.034,.055],[0,.055]],x,.5,z,c,16),tube([[x+.036,.56,z],[x+.06,.555,z],[x+.058,.525,z],[x+.035,.518,z]],.004,c,sides=6),cyl(.066,.002,x,.553,z,"#1c0e06 r0.1")]
q+=[b(.09,.004,.14,-.02,.5,.0,"#d8c8a0 r0.8",.001,turn=[0,24,0]),hit(.5,.5,.5,0,0,0)]
PROPS["radio_live_coffee"]=prop(q,script="radio/live_coffee")

# ---- lobby -----------------------------------------------------------------
q=[b(5.5,3.2,.14,0,.02,0,"#1c120c r0.8",solid=True),b(5.6,.1,.2,0,0,0,BROWN,.01),b(5.6,.06,.2,0,3.2,0,BROWN,.01)]
q+=[b(.045,3.1,.03,x*.0925,.1,.083,WAL) for x in range(-29,30)]
for x in (-2.78,2.78): q.append(b(.08,3.2,.2,x,.02,0,BROWN,.012))
q+=[b(5.0,.03,.06,0,.86,.11,BRASS,.008),b(3.4,.14,.02,0,.685,.095,"#3a2014 r0.5",.006)]
PROPS["radio_big_sign"]=prop(q,script="radio/lobby_sign")
q=[b(5.4,.66,.05,0,.08,.025,TEAL,.01),b(5.4,.04,.07,0,.74,.03,BRASS,.008),b(4.95,2.02,.1,0,.8,.05,"#5a3018 r0.3",.03),b(4.7,1.78,.01,0,.92,.1,"#3a1e0e r0.35",.004),b(4.62,.62,.008,0,1.55,.102,BRASS,.003),
   b(3.6,.36,.008,0,2.24,.104,"#1c100a r0.3",.003),hc(.6,.02,0,1.2,.1,BRASS)]
for s_ in (-1,1):
    q+=[b(1.3,.36,.012,s_*1.45,1.02,.104,"#c8a878 r0.95",.004)]+[b(.012,.36,.012,s_*1.45-.6+i*.1,1.02,.112,"#6a4020 r0.4",.003) for i in range(13)]+[tube([[s_*2.3,.98,.108],[s_*2.3,2.6,.108]],.008,BRASS)]
PROPS["radio_wall_dial"]=prop(q,script="radio/lobby_dial")

A0,A1=198,342
q=[ring(1.55,1.68,A0,A1,.1,0,DARK,30),ring(1.6,1.72,A0,A1,.92,.1,"#2c160a r0.5",30),ring(1.42,1.86,A0-2,A1+2,.045,1.035,"#e8dcc0 r0.3",36),ring(1.44,1.84,A0-2,A1+2,.02,1.015,BRASS,36),
   ring(.98,1.6,A0+4,A1-4,.035,.7,WAL,30),ring(1.725,1.745,A0,A1,.07,.84,ORANGE,36),ring(1.725,1.742,A0,A1,.05,.76,AMBER,36),ring(1.725,1.739,A0,A1,.035,.695,CREAM,36)]
n=74
for i in range(n+1):
    x,z=pol(1.735,A0+(A1-A0)*i/n); q.append(lathe([[0,0],[.021,0],[.021,.56],[0,.56]],x,.11,z,WAL,sides=8))
for a in (A0,A1):
    x,z=pol(1.64,a); q+=[post(.26,1.02,x,.0,z,WAL,24),post(.27,.06,x,.08,z,BRASS,24)]
    x,z=pol(1.1,a+(6 if a==A0 else -6)); q.append(post(.05,.7,x,0,z,"chrome"))
# On the working side: tray, message pads, cup of pencils, an intercom and a visitor bell nobody hung up.
def on(r,a,y=.735): x,z=pol(r,a); return x,y,z
x,y,z=on(1.27,240); q+=[b(.3,.012,.22,x,y,z,"#3a2014 r0.5",.004,turn=[0,30,0]),b(.27,.03,.19,x,y+.012,z,"#efe6d0 r0.8",turn=[0,33,0]),b(.27,.004,.19,x,y+.042,z,"#f0dfa8 r0.8",turn=[0,27,0])]
x,y,z=on(1.32,297); q+=[lathe([[0,0],[.034,0],[.036,.09],[.032,.09],[.03,.01],[0,.01]],x,y,z,ORANGE,16)]+[tube([[x+.01*i-.02,y+.01,z],[x+.022*i-.04,y+.16,z+.01*(i%2)]],.0035,c,sides=6) for i,c in enumerate(("#d89a3c r0.5","#1f4a4c r0.5","#b8532a r0.5","#d89a3c r0.5"))]
x,y,z=on(1.3,318); q+=[b(.26,.08,.17,x,y,z,CREAM,.015,turn=[0,-48,0])]+[b(.02,.012,.02,*[x+(i-2)*.032*cos(radians(48)),y+.078,z+(i-2)*.032*sin(radians(48))],["#b8532a r0.4","#e8c070 r0.4 g0.8"][i==3],.004) for i in range(5)]
x,y,z=on(1.28,268); q+=[b(.44,.006,.3,x,y,z,"#1f4a4c r0.8",.002)]
q+=curve_hits(1.0,1.86,A0,A1,1.05,8)
PROPS["radio_front_desk"]=prop(q)
def shell_chair(swivel):
    o=[lathe([[0,0],[.27,0],[.275,.012],[.05,.035],[.028,.06],[.028,.25],[0,.25]],0,0,0,"chrome",24),lathe([[0,0],[.2,0],[.33,.05],[.37,.12],[0,.12]],0,.24,0,WAL,28),
       lathe([[0,0],[.27,0],[.3,.03],[.3,.08],[.27,.115],[0,.125]],0,.34,.02,ORG,28)]
    o+=[ring(.335,.4,-192,12,.34,.32,ORG,24),bend(.368,-196,16,.665,.05,ORG,24),ring(.4,.418,-190,10,.36,.29,WAL,24)]
    for a in (-196,16): x,z=pol(.368,a); o+=[post(.1,.33,x,.33,z,ORG,14),sph(.1,.1,.1,x,.615,z,ORG,12)]
    return o+[hit(.8,.46,.74,0,0,0),hit(.8,.7,.16,0,0,-.33)]
PROPS["radio_tub_chair"]=prop(shell_chair(0),seats=[seat((0,.465,.02),0,(.86,1.0,.9))])

# The lounge: one curved sofa sunk behind a walnut ledge.
B0,B1=-8,188
q=[ring(1.68,2.4,B0,B1,.1,0,DARK,40),ring(1.58,2.36,B0,B1,.2,.1,WAL,44),ring(2.42,2.8,B0-1,B1+1,.52,0,"#4a2a18 r0.4",48),ring(2.38,2.84,B0-1.5,B1+1.5,.04,.52,CREAM,48),ring(2.4,2.47,B0-1,B1+1,.3,.55,WAL,44)]
n=6; step=(B1-B0)/n
for i in range(n):
    a0=B0+step*i+.35; a1=B0+step*(i+1)-.35
    q+=[ring(1.6,2.27,a0,a1,.15,.3,ORG,9),bend(1.6,a0,a1,.375,.075,ORG,9,10)]
n=52
for i in range(n+1):
    x,z=pol(2.325,B0+1+(B1-B0-2)*i/n); q.append(lathe([[0,0],[.07,0],[.078,.2],[.07,.4],[0,.4]],x,.42,z,ORG,sides=9))
q+=[bend(2.35,B0,B1,.835,.075,ORG,48,10)]
for a in (B0,B1):
    q+=[ring(1.56,2.4,a-1.4,a+1.4,.6,.0,WAL,3)]
for i in range(60):
    x,z=pol(2.815,B0+(B1-B0)*i/59); q.append(b(.05,.5,.02,x,.01,z,WAL,turn=[0,rn(yaw_at(B0+(B1-B0)*i/59)),0]))
seats=[]
for i in range(6):
    a=B0+step*(i+.5); x,z=pol(1.92,a); seats.append(seat((x,.455,z),degrees(atan2(-cos(radians(a)),-sin(radians(a)))),(.98,1.0,.86)))
q+=curve_hits(1.56,2.3,B0,B1,.44,9)+curve_hits(2.28,2.84,B0,B1,.86,9)[0:0]+curve_hits(2.28,2.48,B0,B1,.88,9)+curve_hits(2.44,2.84,B0,B1,.56,9)
PROPS["radio_lounge_pit"]=prop(q,seats=seats)
q=[]
for i,(r,m) in enumerate(((2.3,"#7c3418 r0.95"),(1.45,"#e8dcc0 r0.95"),(1.38,"#d8843c r0.95"),(1.18,"#e8dcc0 r0.95"),(1.11,"#1f4a4c r0.95"))): q.append(lathe([[r,0],[r-.01,.006+.002*i],[0,.006+.002*i]],0,0,0,m,sides=56))
PROPS["radio_lobby_rug"]=prop(q)
q=[lathe([[0,0],[.46,0],[.46,.04],[.4,.06],[.4,.3],[.7,.335],[.72,.35],[.72,.385],[.7,.4],[0,.4]],0,0,0,WAL,48),lathe([[.655,0],[.68,0],[.68,.003],[.655,.003]],0,.3995,0,BRASS,48),
   lathe([[0,0],[.1,0],[.15,.05],[.16,.055],[.145,.05],[.1,.012],[0,.012]],.0,.4,-.02,"#b8532a r0.2",28),sph(.075,.075,.075,-.03,.41,-.03,"#c8a030 r0.4",12),sph(.07,.07,.07,.045,.41,.01,"#8a3018 r0.35",12),sph(.07,.07,.07,.0,.415,.04,"#a8542a r0.4",12)]
q+=[s(1.2,.39,1.2,0,0,0,"none")]
PROPS["radio_lobby_table"]=prop(q)
q=[]
for i,(x,z,d,dia) in enumerate(((0,0,.95,.34),(.42,.18,.6,.24),(-.38,.26,.72,.28),(-.2,-.4,.5,.22),(.3,-.36,.78,.26))):
    y=-d; q+=[post(.008,d,x,y,z,BRASS,6),sph(dia,dia*.86,dia,x,y-dia*.86+.02,z,"#ffcf8c r0.35 g1.5",20),lathe([[0,0],[.05,0],[.05,.03],[.015,.05],[0,.05]],x,y-.005,z,BRASS,16)]
q.append(lathe([[0,0],[.5,0],[.5,.03],[0,.03]],0,-.03,0,WAL,40))
PROPS["radio_globes"]=prop(q)
PROPS["radio_ceiling_disc"]=prop([lathe([[0,0],[.3,.0],[.3,.02],[0,.02]],0,-.075,0,GLOW,36),lathe([[.3,0],[.37,.0],[.4,.03],[.4,.09],[.3,.09]],0,-.09,0,ORANGE,40)])
PROPS["radio_can_lights"]=prop([hc(.03,3.0,0,-.05,0,DARK,"x")]+[p_ for x in (-1.2,-.4,.4,1.2) for p_ in (lathe([[0,0],[.055,0],[.055,.16],[.03,.18],[0,.18]],x,-.24,.05,BROWN,18,turn=[-55,0,0]),lathe([[0,0],[.045,0],[.045,.01],[0,.01]],x,-.21,.118,GLOW,18,turn=[-55,0,0]))])

# Portraits in flat geometry.
def clip(pts,x0=-.25,x1=.25,y0=.07,y1=.85):
    for ax,lim,sg in ((0,x0,1),(0,x1,-1),(1,y0,1),(1,y1,-1)):
        out=[]
        for i in range(len(pts)):
            p,q_=pts[i-1],pts[i]; ip=(p[ax]-lim)*sg>=0; iq=(q_[ax]-lim)*sg>=0
            if ip!=iq:
                t=(lim-p[ax])/(q_[ax]-p[ax]); out.append([p[k]+(q_[k]-p[k])*t for k in (0,1)])
            if iq: out.append(list(q_))
        pts=out
    return pts
def frame(mat="#4a2a18 r0.35",art=()):
    o=[b(.64,.05,.045,0,0,.0325,mat,.01),b(.64,.05,.045,0,.87,.0325,mat,.01),b(.05,.92,.045,-.295,0,.0325,mat,.01),b(.05,.92,.045,.295,0,.0325,mat,.01),b(.56,.84,.01,0,.04,.012,CREAM),b(.2,.045,.006,0,-.075,.01,BRASS,.002),
       tube([[0,.92,.03],[0,1.0,.05],[0,1.06,.1],[0,1.065,.14]],.006,BRASS),hc(.03,.3,0,1.07,.142,BRASS,"x",14)]
    for i,(pts,mat_) in enumerate(art):
        c=clip(pts)
        if len(c)>2: o.append(prism(c,.004,0,0,.018+.0011*i,mat_))
    return prop(o,script="radio/lobby_portrait")
def cir(cx,cy,r,n=30,sx=1,a0=0,a1=360): return [[cx+r*sx*cos(radians(a0+(a1-a0)*i/n)),cy+r*sin(radians(a0+(a1-a0)*i/n))] for i in range(n+(a1-a0<360))]
def rect(x0,y0,x1,y1): return [[x0,y0],[x1,y0],[x1,y1],[x0,y1]]
def neck(c): return [[-.045,.25],[.045,.25],[.05,.42],[-.05,.42]],c
bg=lambda c:(rect(-.25,.07,.25,.85),c)
O,Cc,Te,Am,Br,Dk="#b8532a r0.6","#e8dcc0 r0.6","#1f4a4c r0.6","#d89a3c r0.6","#7c3418 r0.6","#2a1810 r0.6"
SK=["#c8895a r0.6","#e0b088 r0.6","#6a3c22 r0.6","#d8a078 r0.6","#a86a40 r0.6"]
del_=[bg(O)]+[([[0,.5]]+[[pol(1,a)[0],.5+pol(1,a)[1]] for a in (k,k+15)],Am if k%60 else Cc) for k in range(0,360,30)]+[(cir(0,.52,.215),Br),(cir(0,.12,.27,30,1.05,0,180),Te),([[-.1,.36],[0,.17],[.1,.36],[.17,.33],[.0,.1],[-.17,.33]],Cc),neck(SK[0]),(cir(0,.52,.125,30,.86),SK[0]),(cir(0,.55,.135,30,.9,10,170)+[[-.1,.62],[.02,.585]],Dk),(cir(0,.535,.165,24,.95,0,180)+[[-.14,.535]]+[[.14*cos(radians(a)),.535+.145*sin(radians(a))] for a in range(180,-1,-12)],Dk),(cir(-.135,.52,.045,18,.7),Cc),(cir(.135,.52,.045,18,.7),Cc)]
ode=[bg(Te)]+[(cir(.05,.3,r,40),c) for r,c in ((.5,"#5a8a8a r0.6"),(.42,Cc),(.36,Am),(.3,O),(.24,Te))]+[(cir(0,.1,.24,30,1,0,180),Cc),(cir(0,.5,.19,36,.92),"#efe6d4 r0.6"),([[-.175,.5],[.175,.5],[.19,.33],[.1,.3],[-.1,.3],[-.19,.33]],"#efe6d4 r0.6"),neck(SK[1]),(cir(0,.5,.115,30,.85),SK[1]),(cir(-.03,.585,.12,24,1.05,0,180),"#efe6d4 r0.6"),(cir(-.12,.41,.026,16),O),(cir(.12,.41,.026,16),O)]
mar=[bg(Am)]+[([[x-.02,.85],[x+.03,.85],[x*3+.1,.07],[x*3-.1,.07]],Dk) for x in (-.09,.07)]+[(rect(-.01,.07+.12*i,.01,.13+.12*i),Cc) for i in range(7)]+[(cir(0,.58,.225,36),Dk),(cir(0,.58,.2,36),"#3a2014 r0.6"),(cir(0,.09,.25,30,1,0,180),O),(cir(0,.09,.19,30,1,0,180),Cc),(cir(0,.09,.14,30,1,0,180),O),neck(SK[2]),(cir(0,.52,.12,30,.86),SK[2]),(rect(-.105,.56,.105,.585),Te),(cir(-.13,.45,.035,18),Am),(cir(.13,.45,.035,18),Am)]
lun=[bg(Cc)]+[(rect(-.22+.035*i,.07,.22-.035*i,.82-.05*i),c) for i,c in enumerate((Br,Am,O,Cc,Te))]+[(cir(0,.1,.23,30,1,0,180),Dk),([[-.04,.34],[.04,.34],[.02,.1],[-.02,.1]],Cc),neck(SK[3]),(cir(0,.53,.13,30,.84),SK[3]),(cir(0,.48,.115,24,.92,180,360),"#8a8478 r0.6"),(rect(-.1,.51,-.015,.57),Dk),(rect(.015,.51,.1,.57),Dk),(rect(-.02,.54,.02,.55),Dk),(rect(-.088,.522,-.027,.558),Am),(rect(.027,.522,.088,.558),Am)]
bix=[bg(Cc),(rect(-.25,.07,.25,.42),O),(cir(0,.42,.34,40,1,0,180),"#f0e6d0 r0.6"),(cir(0,.42,.23,40,1,0,180),Am)]+[(cir(0,.08,.235,30,1,0,180),Br)]+[(rect(-.2+.08*i,.07,-.17+.08*i,.24),Cc) for i in range(6)]+[neck(SK[4]),(cir(0,.5,.12,30,.85),SK[4]),([[-.11,.56],[-.12,.64],[-.03,.72],[.1,.7],[.145,.62],[.105,.55],[.03,.6]],Dk),([[0,.29],[-.07,.33],[-.07,.25],[0,.28],[.07,.25],[.07,.33]],Te)]
emp=[bg("#cfc0a0 r0.8"),(rect(-.2,.13,.2,.79),"#d8caac r0.8"),([[-.2,.13],[.2,.13],[.2,.79]],"#d4c5a6 r0.8")]
for k,a in (("del",del_),("odette",ode),("marguerite",mar),("lund",lun),("bix",bix),("empty",emp)): PROPS["radio_portrait_"+k]=frame(art=a)

q=[b(1.9,.8,.42,0,.02,0,WAL,.01),b(1.94,.05,.46,0,.81,0,"#2c160a r0.4",.01),b(1.9,1.24,.025,0,.84,-.2,TEAL),b(.04,1.24,.4,-.93,.84,-.005,WAL),b(.04,1.24,.4,.93,.84,-.005,WAL),b(1.94,.06,.46,0,2.05,0,"#2c160a r0.4",.012),b(1.8,.02,.32,0,1.42,-.02,"#4a2a18 r0.4"),b(1.6,.012,.02,0,2.035,.12,GLOW)]
q+=[b(.05,.66,.02,-.85+i*.1,.09,.215,"#3a2014 r0.45",.005) for i in range(18)]
gold="#d8b868 r0.22 m0.9"; silver="#c8c8c4 r0.22 m0.9"
def plinth(x,y,m): return [b(.13,.05,.12,x,y,0,"#1c1512 r0.25",.006),b(.08,.022,.003,x,y+.014,.061,m)]
q+=plinth(-.6,1.44,gold)+[prism(spline([[-.07,.06],[-.02,0],[.05,.01],[.085,.08],[.08,.18],[.02,.25],[-.05,.235],[-.075,.17],[-.045,.16],[-.03,.2],[.015,.21],[.045,.165],[.045,.09],[.015,.045],[-.02,.07],[-.03,.12],[-.06,.11],[-.07,.06]],4)[:-1],.03,-.6,1.49,0,gold)]
q+=plinth(0,1.44,gold)+[tube([[-.06,1.49,0],[0,1.78,0],[.06,1.49,0]],.005,gold),tube([[-.045,1.56,0],[.045,1.56,0]],.003,gold),tube([[-.03,1.64,0],[.03,1.64,0]],.003,gold),tube([[-.045,1.56,0],[.03,1.64,0]],.002,gold),sph(.025,.025,.025,0,1.775,0,"#ff5030 r0.3 g1",10)]
q+=plinth(.6,1.44,silver)+[disc(.6,1.6,.06,0,silver,.02)]+[prism([[-.012,0],[.012,0],[0,.05]],.014,.6+.082*cos(t),1.575+.082*sin(t),0,silver,turn=[0,0,rn(degrees(t)-90)]) for t in (pi*i/4 for i in range(8))]
q+=plinth(-.6,.86,gold)+[lathe([[0,0],[.028,0],[.036,.05],[.034,.09],[.018,.14],[.022,.17],[.02,.2],[0,.215]],-.6,.91,0,CREAM,18),hoop(.0215,.012,-.6,1.04,0,ORANGE,18)]
q+=plinth(.6,.86,gold)+[lathe([[0,0],[.03,0],[.01,.03],[.01,.06],[.05,.1],[.07,.18],[.066,.18],[.046,.105],[0,.08]],.6,.91,0,gold,24),bend(.03,0,360,0,.004,gold,12)|{"at":[.69,1.03,0],"turn":[90,0,0]},bend(.03,0,360,0,.004,gold,12)|{"at":[.51,1.03,0],"turn":[90,0,0]}]
q+=[hit(1.94,.86,.46,0,0,0),hit(1.94,1.24,.04,0,.86,-.2),hit(.04,1.24,.4,-.93,.86,0),hit(.04,1.24,.4,.93,.86,0)]
PROPS["radio_trophy_case"]=prop(q,script="radio/lobby_awards")

q=[b(1.5,1.02,.03,0,.86,.015,WAL,.006),b(1.56,.04,.24,0,.84,.1,"#2c160a r0.4",.01),b(1.56,.03,.24,0,1.88,.1,"#2c160a r0.4",.01)]
for i in range(5): q.append(b(.025,1.0,.2,-.7375+i*.36875,.88,.1,WAL,.005))
for y in (.9,1.3):
    q+=[b(1.46,.02,.18,0,y+.04,.1,WAL)]
    for i in range(4): q+=[b(.34,.1,.014,-.553+i*.36875,y+.06,.19,"#b8532a r0.5" if (i+(y>1))%2 else "#d89a3c r0.5",.004),b(.12,.03,.004,-.553+i*.36875,y+.09,.199,CREAM)]
PROPS["radio_mail_rack"]=prop(q+[hit(1.56,1.06,.12,0,.84,.03)],script="radio/lobby_mail")
q=[b(2.24,1.06,.06,0,0,.03,"#3a2014 r0.4",.02),b(2.12,.94,.01,0,.06,.062,"#b8532a r0.5",.004)]+[b(.24,.34,.01,-.56+i*.28,.27,.068,"#17120f r0.4",.012) for i in range(5)]+[b(.24,.004,.004,-.56+i*.28,.438,.082,"#000000 r0.9") for i in range(5)]
q+=[lathe([[0,0],[.085,0],[.085,.015],[0,.015]],.82,.4125,.07,BRASS,24,turn=[90,0,0]),lathe([[0,0],[.055,0],[.05,.03],[0,.036]],.82,.402,.09,"#d02818 r0.3 g0.5",24,turn=[90,0,0])]
PROPS["radio_tote_board"]=prop(q,script="radio/lobby_tote")
q=[b(.9,.06,.6,0,0,0,WAL,.015),b(.09,1.5,.07,0,.05,.0,WAL,.015),tube([[-.32,.06,-.18],[0,1.0,-.03]],.018,BROWN),tube([[.32,.06,-.18],[0,1.0,-.03]],.018,BROWN),hc(.05,.12,0,1.38,.07,"chrome"),b(.56,.2,.03,0,.36,.05,"#e8dcc0 r0.5",.01),b(.03,.76,.03,0,1.42,.0,WAL,.006),b(.05,.05,.1,0,2.1,.02,WAL,.008),
   hit(.9,.1,.6,0,0,0),hit(1.3,1.34,.1,0,.72,.1)]
PROPS["radio_prize_wheel"]=prop(q,script="radio/lobby_wheel")
q=[lathe([[0,0],[.2,0],[.21,.02],[.19,.03],[.05,.04],[.022,.08],[.022,1.7],[.03,1.72],[.0,1.78]],0,0,0,WAL,24),bend(.2,0,360,.42,.008,BRASS,24)]+[tube([[0,.42,0],[pol(.2,a)[0],.42,pol(.2,a)[1]]],.006,BRASS,sides=6) for a in (60,180,300)]
for a in (0,60,120,180,240,300):
    x,z=pol(1,a); q+=[tube([[x*.02,1.62,z*.02],[x*.1,1.6,z*.1],[x*.17,1.66,z*.17],[x*.18,1.72,z*.18]],.011,WAL,sides=7),sph(.03,.03,.03,x*.18,1.71,z*.18,BRASS,8)]
q+=[lathe([[.12,0],[.2,0],[.2,.02],[.12,.02]],0,.02,0,BRASS,24),lathe([[0,0],[.21,0],[.2,.003],[0,.003]],.22,.001,.05,"#101416 r0.02 a0.45",22),lathe([[0,0],[.09,0],[.085,.003],[0,.003]],.45,.001,.22,"#101416 r0.02 a0.45",16),hit(.2,1.7,.2,0,0,0)]
PROPS["radio_coat_stand"]=prop(q,script="radio/lobby_umbrella")
q=[b(.68,.02,.38,0,0,0,"#5a2010 r0.6",.006),b(.31,.02,.35,-.16,.018,0,"#efe6cf r0.85",.006),b(.31,.02,.35,.16,.018,0,"#efe6cf r0.85",.006),b(.012,.024,.35,0,.016,0,"#d8caa8 r0.9",.004)]
for p_ in (-.16,.16):
    q+=[b(.28,.0008,.0012,p_,.038,-.09+i*.0285,"#b0a488 r0.9") for i in range(10)]+[b(.0012,.0008,.29,p_+x,.038,.01,"#c88870 r0.9") for x in (-.03,.046,.092)]
PROPS["radio_guest_book"]=prop(q,script="radio/lobby_guest_book")
q=[b(.21,.055,.21,0,0,0,CREAM,.02),b(.17,.03,.12,0,.045,-.03,CREAM,.014),lathe([[0,0],[.055,0],[.055,.006],[0,.01]],.03,.05,.05,"#d8ccb0 r0.4",24),b(.02,.03,.03,-.075,.05,-.07,CREAM,.006),b(.02,.03,.03,-.075,.05,.07,CREAM,.006)]
q+=[b(.017,.008,.017,-.0+.028*(i%3)+.005,.055,.025+.025*(i//3),"#3a2014 r0.4",.003) for i in range(12)]+[tube([[-.08,.03,.1],[-.12,.01,.14],[-.17,.01,.1],[-.19,.01,.0],[-.16,.01,-.1]],.004,CREAM,sides=6)]
PROPS["radio_lobby_phone"]=prop(q,script="radio/lobby_phone")
PROPS["radio_desk_bell"]=prop([lathe([[0,0],[.045,0],[.045,.008],[.04,.012],[0,.012]],0,0,0,"#1c1512 r0.4",20),lathe([[.04,.012],[.038,.03],[.026,.044],[.008,.05],[0,.05]],0,0,0,"#d8b868 r0.18 m0.95",24)],script="radio/lobby_bell")
def stripes(w):
    return prop([b(w,.075,.012,0,.17-.085*i,.006,c,.003) for i,c in enumerate((AMBER,ORANGE,"#8a3018 r0.45"))])
PROPS["radio_stripes_w"]=stripes(6.0); PROPS["radio_stripes_e"]=stripes(6.0)
q=[cyl(.42,.03,0,.45,0,WAL),lathe([[0,0],[.15,0],[.15,.012],[.03,.03],[.02,.45],[0,.45]],0,0,0,"chrome",20),hit(.4,.48,.4,0,0,0)]
PROPS["radio_side_table"]=prop(q)

# ---- where it all goes -----------------------------------------------------
L_=lambda id,kind,x,z,yaw=0,y=None,**k: PLACES.append(P("live_"+id,kind,x,z,yaw,y,**k))
O_=lambda id,kind,x,z,yaw=0,y=None,**k: PLACES.append(P("lobby_"+id,kind,x,z,yaw,y,**k))
cx,cz=-14.4,9.3
L_("rug","radio_rug",cx,cz); L_("cables","radio_cables",cx,cz)
L_("theremin","radio_theremin",cx,7.85); L_("drum_kit","radio_drum_kit",cx,11.0)
L_("vibraphone","radio_vibraphone",-16.95,9.7,-45); L_("bass","radio_upright_bass",-11.9,9.4,225)
L_("loop_deck","radio_loop_deck",-12.2,6.75,-60); L_("amp","radio_live_amp",-11.05,10.55,225)
L_("throne","radio_stool",cx,11.92,180); L_("stool_bass","radio_stool",-10.9,8.7,240); L_("stool_vibes","radio_stool",-18.4,10.6,120); L_("stool_fourth","radio_stool",-15.8,7.75,-10,turning=True)
L_("stand_theremin","radio_music_stand",-13.45,7.45,-20,text="radio_lobby/chart_theremin"); L_("stand_vibes","radio_music_stand",-18.3,8.75,-45,text="radio_lobby/chart_vibes")
L_("stand_bass","radio_music_stand",-10.75,7.6,225,text="radio_lobby/chart_bass"); L_("stand_drums","radio_music_stand",-15.75,11.4,30,text="radio_lobby/chart_drums")
L_("mic_vibes","radio_mic_boom",-16.4,9.15,-45); L_("mic_drums","radio_mic_low",-14.4,10.15,0); L_("mic_bass","radio_mic_low",-12.45,9.75,135); L_("mic_center","radio_mic_boom",-15.55,8.45,15)
L_("screen_a","radio_gobo",-10.3,13.0,235); L_("screen_b","radio_gobo",-18.4,12.9,140)
L_("headphones","radio_headphone_rack",-8.1,8.7,-90,1.4); L_("silence","radio_silence_lamp",-14.5,4.1,0,2.62)
L_("lamp_a","radio_floor_lamp",-18.9,6.9); L_("lamp_b","radio_floor_lamp",-10.6,11.75)
L_("curtain_w","radio_curtain",-17.0,14.85,180); L_("curtain_e","radio_curtain",-11.1,14.85,180)
L_("bench","radio_bench",-14.05,14.1,180); L_("cases","radio_cases",-19.3,14.1,90); L_("coffee","radio_live_coffee",-9.1,13.6)
L_("session","document",-10.75,4.125,0,1.5,text="radio_lobby/session",standing=True); L_("set_list","document",-15.05,9.35,14,.018,text="radio_lobby/set_list")
for i,k in enumerate(("panel_orange","diffuser","panel_teal","panel_brown","diffuser","panel_orange")): L_("west_%d"%i,"radio_"+k,-19.85,5.05+i*1.72,90,.55)
for i,(k,z) in enumerate((("panel_teal",4.95),("diffuser",6.5),("panel_orange",12.4),("panel_brown",13.9))): L_("east_%d"%i,"radio_"+k,-8.1,z,-90,.55)
L_("north_w","radio_diffuser",-18.4,4.1,0,.55); L_("north_e","radio_panel_orange",-11.1,4.1,0,.55)
PLACES[-1]["at"]=[-11.35,4.1]
for q_ in PLACES:
    if q_["id"]=="live_session": q_["at"]=[-10.3,4.12]
L_("cloud_a","radio_cloud_a",cx,9.4,0,2.98); L_("cloud_b","radio_cloud_b",-17.7,11.9,0,3.05); L_("cloud_c","radio_cloud_c",-11.2,6.9,0,3.02)
LIGHTS+=[Lt("live_stage",cx,9.4,2.92,e=2.6,r=7,c="#ffd0a0",panel=False),Lt("live_nw",-18.0,6.4,3.3,(.5,.5),1.1,6,"#ffd9a8"),Lt("live_e",-10.2,8.2,3.3,(.5,.5),1.1,6,"#ffd9a8"),Lt("live_s",-14.4,13.2,3.3,(.5,.5),.9,6,"#ffd9a8")]

O_("sign","radio_big_sign",0,8.6,180); O_("dial","radio_wall_dial",0,8.67); O_("desk","radio_front_desk",0,7.05)
def desk(a,r=1.64): x,z=pol(r,a); return x,7.05+z
x,z=desk(270); O_("guest_book","radio_guest_book",x,z,180,1.08)
x,z=desk(305); O_("phone","radio_lobby_phone",x,z,200,1.08)
x,z=desk(244); O_("bell","radio_desk_bell",x,z,0,1.08)
x,z=desk(226); O_("guide_desk","document",x,z,226,1.085,text="radio_lobby/guide")
O_("desk_chair","radio_tub_chair",0,7.2,180)
O_("pit_rug","radio_lobby_rug",0,11.75); O_("pit","radio_lounge_pit",0,11.75); O_("table","radio_lobby_table",0,11.65); O_("globes","radio_globes",0,11.75,0,3.4)
O_("guide_a","document",-.38,11.35,20,.405,text="radio_lobby/guide"); O_("guide_b","document",.42,11.95,-155,.405,text="radio_lobby/guide")
O_("magazine_a","magazine_idle_hour",-.34,11.98,150,.405); O_("magazine_b","magazine_vantage",.4,11.35,-25,.405)
x,z=pol(2.64,35); O_("ledge_plant_a","small_plant",x,11.75+z,10,.56); x,z=pol(2.64,90); O_("ledge_plant_b","small_plant",x,11.75+z,70,.56); x,z=pol(2.64,145); O_("ledge_plant_c","small_plant",x,11.75+z,200,.56)
says={"del":("DEL MARROW","Del Marrow. Overnight. The lamp has never been switched off, and there is no switch."),
 "odette":("ODETTE CRANE","Odette Crane, Slow Weather. She was right about today."),
 "marguerite":("M. TOLL","Marguerite Toll, Dream Traffic. Never learned to drive."),
 "lund":("PROF. LUND","Professor Lund, Rooms I Have Been In. This is one of them."),
 "bix":("BIX HALLORAN","Bix Halloran, The Late Late Breakfast. Eggs on air since 1971."),
 "empty":("3:08","A frame, hung level, with nothing in it. The glass has been cleaned today.")}
for i,k in enumerate(("bix","odette","del","empty","marguerite","lund")):
    extra={"shining":True} if k=="del" else {}
    O_("portrait_"+k,"radio_portrait_"+k,-7.9,4.4+i*.93,90,1.22,plate=says[k][0],says=says[k][1],**extra)
O_("bench","radio_bench",-7.45,6.75,90)
O_("awards","radio_trophy_case",4.4,1.68); O_("mail","radio_mail_rack",-4.3,1.4)
O_("wheel","radio_prize_wheel",6.9,3.0,-50); O_("tote","radio_tote_board",7.9,5.9,-90,1.15)
O_("rules","document",7.895,4.45,-90,1.55,text="radio_lobby/rules",standing=True)
O_("coats","radio_coat_stand",-2.2,1.9,20)
O_("chair_a","radio_tub_chair",-6.5,12.6,125); O_("chair_b","radio_tub_chair",-5.6,14.0,165); O_("side_a","radio_side_table",-6.7,13.8); O_("magazine_c","magazine_slow_supper",-6.7,13.8,150,.485)
O_("chair_c","radio_tub_chair",6.7,12.5,-120); O_("chair_d","radio_tub_chair",5.8,13.9,-160); O_("plant_c","tall_plant",7.2,14.3)
O_("plant_a","tall_plant",-7.3,3.95 if 0 else 9.35); O_("plant_b","tall_plant",7.3,7.6); O_("plant_d","tall_plant",-6.7,1.95)
O_("stripes_w","radio_stripes_w",-7.9,6.55,90,2.33); O_("stripes_e","radio_stripes_e",7.9,4.9,-90,2.33)
O_("slats_a","radio_slats",-2.1,1.4); O_("slats_b","radio_slats",2.1,1.4); O_("slats_c","radio_slats",-7.9,13.3,90); O_("slats_d","radio_slats",7.9,13.3,-90)
O_("disc_w","radio_ceiling_disc",-5,6.4,0,3.4); O_("disc_e","radio_ceiling_disc",5,6.4,0,3.4); O_("cans","radio_can_lights",0,5.2,0,3.4)
try:
    import control
    if "radio_on_air" in control.PROPS and not any(p["id"]=="lobby_on_air" for p in control.PLACES): O_("on_air","radio_on_air",-7.85,2.9,90,2.35)
except Exception: pass
LIGHTS+=[Lt("lobby_sign_spot",0,5.2,3.25,e=2.6,r=7,c="#ffd0a0",panel=False,spot=62,pitch=-24,yaw=180),Lt("lobby_pit",0,11.75,2.3,e=1.7,r=8,c="#ffc890",panel=False),
 Lt("lobby_w",-5,6.4,3.25,e=1.5,r=8,c="#ffd9a8",panel=False),Lt("lobby_e",5,6.4,3.25,e=1.5,r=8,c="#ffd9a8",panel=False)]
def V(n,x,z,yaw,pitch=-6,y=1.67): VIEWS.append({"name":n,"level":52,"at":[x,y,z],"yaw":yaw,"pitch":pitch})
def VS(n,node): VIEWS.append({"name":n,"level":52,"at":[0,0,0],"yaw":0,"pitch":0,"station":"Generated/Props/%s/Station"%node})
V("radio_lobby_1",0,2.0,180,-1); V("radio_lobby_2",-3.6,9.0,215,-14); V("radio_lobby_3",3.6,9.6,75,-4); V("radio_lobby_4",-4.4,7.2,-60,-3); V("radio_lobby_5",-5.6,6.6,90,-3); V("radio_lobby_6",5.3,4.6,-90,-4); V("radio_lobby_7",4.4,3.6,0,-10); V("radio_lobby_8",-3.6,3.5,15,-10); VS("radio_lobby_dial","LobbyDial"); VS("radio_lobby_book","LobbyGuestBook")
V("radio_live_1",-14.5,2.6,180,-6); V("radio_live_2",-9.2,10.5,80,-10); V("radio_live_3",-18.8,12.0,-55,-10); V("radio_live_4",-12.2,12.9,30,-8)
VS("radio_live_theremin","LiveTheremin"); VS("radio_live_vibes","LiveVibraphone"); VS("radio_live_drums","LiveDrumKit"); VS("radio_live_bass","LiveBass"); VS("radio_live_deck","LiveLoopDeck")
