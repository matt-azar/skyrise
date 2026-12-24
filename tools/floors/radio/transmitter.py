from floor_kit import *
TEAL="#1f4a4c r0.35 m0.2"; DTEAL="#173739 r0.4 m0.2"; CREAM="#dccfac r0.45"; ORANGE="#b8532a r0.4"; DARK="#14110f r0.7"; INK="#26201a r0.5"
COPPER="#b0683c r0.3 m0.9"; BRASS="#c9a55a r0.3 m0.9"; WAL="radio_walnut"; WHITE="#efe6d2 r0.4"; BLACK="#1a1614 r0.45"; STEEL="#9a9d9c r0.35 m0.8"
def ring(r,t,x,y,z,mat,n=24): # facing +Z
    return tube([[r*math.cos(2*math.pi*i/n),r+r*math.sin(2*math.pi*i/n),0] for i in range(n+1)],t,mat,x,y-r,z,sides=6)
def disc(d,t,x,y,z,mat): return cyl(d,t,x,y-t/2,z,mat,turn=[90,0,0])
def helix(r,h,turns,t,mat,x,y,z,n=12,sides=6,lying=False):
    pts=[]
    for i in range(turns*n+1):
        a=2*math.pi*i/n; u=h*i/(turns*n)
        pts.append([r*math.cos(a),r+r*math.sin(a),u-h/2] if lying else [r*math.cos(a),u,r*math.sin(a)])
    return tube(pts,t,mat,x,y,z,sides=sides)

# ---- the transmitter, 6 m of it
X=[-2.4,-1.2,0,1.2,2.4]
T=[hit(6.0,2.32,.86,0,0,0),b(5.94,.12,.78,0,0,0,DARK)]
for i,x in enumerate(X):
    if i in (1,3,4):
        T+=[b(1.19,.84,.86,x,.12,0,TEAL,.012),b(1.19,.62,.86,x,1.66,0,TEAL,.012),
            b(.1,.72,.86,x-.545,.95,0,TEAL),b(.1,.72,.86,x+.545,.95,0,TEAL),b(1.0,.72,.03,x,.95,-.36,"#1c1512 r0.8"),
            b(1.0,.012,.76,x,.955,0,"#8f8a7c r0.5 m0.5"),b(1.0,.7,.008,x,.96,.41,"glass"),
            b(1.04,.018,.02,x,.945,.435,"chrome"),b(1.04,.018,.02,x,1.655,.435,"chrome"),b(.018,.71,.02,x-.51,.95,.435,"chrome"),b(.018,.71,.02,x+.51,.95,.435,"chrome")]
        for q in range(6): T.append(b(.9,.006,.004,x,1.05+q*.1,-.342,"#4a3c30 r0.6"))
    else: T.append(b(1.19,2.16,.86,x,.12,0,TEAL,.012))
    # lower door: louvers and a latch
    T+=[b(1.06,.6,.012,x,.2,.434,DTEAL,.005),b(.07,.025,.03,x+.44,.72,.45,"chrome",.008)]
    if i not in (0,3): T+=[b(.7,.012,.012,x,.32+.045*q,.444,DARK) for q in range(8)]
    else:
        T+=[disc(.38,.012,x,.52,.446,DARK),ring(.19,.008,x,.52,.47,"chrome"),ring(.12,.004,x,.52,.478,"chrome"),ring(.055,.004,x,.52,.478,"chrome"),b(.37,.006,.006,x,.517,.478,"chrome"),b(.006,.37,.006,x,.335,.478,"chrome")]
    T.append(b(1.1,.022,.008,x,.86,.433,ORANGE)); T.append(b(1.1,.01,.008,x,.838,.433,"#e0a93a r0.4"))
    if i<4: T.append(b(.012,2.14,.01,x+.6,.13,.43,"chrome"))
T+=[b(.84,.8,.024,-2.4,.96,.44,CREAM,.006),b(.24,.24,.024,-2.4,1.74,.44,INK,.01),ring(.09,.006,-2.4,1.86,.456,"chrome"),
    b(1.08,.54,.024,0,.94,.44,CREAM,.006),b(1.14,.4,.024,0,1.6,.44,INK,.01),b(.24,.24,.024,2.62,1.8,.44,INK,.01),ring(.09,.006,2.62,1.92,.456,"chrome")]
T+=[ring(.153,.007,x,1.8,.458,"chrome",32) for x in (-.37,0,.37)]
T+=[b(.03,.17,.016,-2.4+q*.06,1.215,.446,DARK) for q in (-1,1)]
T+=[b(.05,.1,.012,-.4,1.12,.452,BLACK,.004),b(.045,.22,.012,.4,1.01,.452,BLACK,.004),disc(.13,.01,.14,1.17,.455,STEEL),disc(.075,.012,-.13,1.17,.455,STEEL)]
# sockets, coils and wiring behind the glass
for x,z,k in ((-1.45,.1,2),(-1.2,0,2),(-.95,.1,2),(.96,.02,3.5),(1.44,.02,3.5),(2.1,.1,2),(2.4,0,2),(2.7,.1,2)):
    T.append(cyl(.036*k,.02,x,.965,z,"#e8e0cc r0.3"))
    if (x,z)!=(2.7,.1):
        T+=[lathe([[0,.012*k],[.026*k,.012*k],[.026*k,.04*k],[0,.04*k]],x,.98,z,"#4a2a1c r0.35",16),
            lathe([[.024*k,.04*k],[.034*k,.055*k],[.036*k,.09*k],[.034*k,.12*k],[.024*k,.143*k],[.01*k,.155*k],[0,.156*k]],x,.98,z,"#dfe9ea r0.05 a0.08",20),
            lathe([[.018*k,.06*k],[.018*k,.115*k],[.021*k,.117*k],[.021*k,.058*k],[.018*k,.06*k]],x,.98,z,"#55585c r0.5 m0.7",16),
            lathe([[0,.154*k],[.008*k,.154*k],[.008*k,.17*k],[0,.17*k]],x,.98,z,"#b9b4a6 r0.3 m0.9",10),
            tube([[0,0,0],[0,.05,-.02],[0,.12,-.14],[0,.1,-.3]],.006,ORANGE if k>3 else "#c9b48a r0.5",x,.98+.17*k if k<3 else 1.545,z,6)]
T+=[helix(.075,.42,7,.009,COPPER,1.2,1.02,-.05,14),cyl(.02,.5,1.2,.97,-.05,WHITE),b(.12,.2,.1,-1.62,.97,-.2,BLACK,.01),b(.12,.2,.1,-.78,.97,-.2,BLACK,.01)]
# crown, pipe and tray
T+=[b(6.04,.05,.9,0,2.28,0,"chrome",.01),b(5.9,.03,.8,0,2.33,0,DARK),
    cyl(.13,1.05,1.2,2.35,-.1,COPPER),cyl(.2,.03,1.2,2.36,-.1,BRASS),cyl(.2,.03,1.2,2.86,-.1,BRASS),cyl(.22,.03,1.2,3.36,-.1,BRASS),
    *[tube([[0,0,0],[0,.3,-.02],[.03,.55,-.04],[.03,.62,-.05]],.014,m,x,2.34,-.05,6) for x,m in ((-2.5,BLACK),(-2.38,ORANGE),(-1.2,BLACK),(0,BLACK),(.1,TEAL),(2.4,BLACK))]]
def tray(w):
    o=[b(w,.06,.012,0,0,-.14,STEEL),b(w,.06,.012,0,0,.14,STEEL)]
    n=int(w/.25)
    o+=[b(.025,.012,.28,-w/2+.12+i*w/n,.0,0,STEEL) for i in range(n)]
    o+=[tube([[-w/2,.03+.006*(j%2),0],[-w/4,.034,.006],[0,.028,-.006],[w/4,.034,.004],[w/2,.03,0]],.014,m,0,0,-.1+.035*j,6) for j,m in enumerate((BLACK,BLACK,ORANGE,TEAL,BLACK,"#c9b48a r0.6"))]
    o+=[cyl(.01,.42,x,.0,z,STEEL) for x in (-w/2+.3,w/2-.3) for z in (-.146,.146)]
    return o

def swivel(mat):
    o=[hit(.5,.5,.5,0,0,0),lathe([[0,.05],[.03,.05],[.03,.36],[.05,.38],[.05,.42],[0,.42]],0,0,0,"chrome")]
    for i in range(5):
        a=2*math.pi*i/5+.3; c,s_=math.cos(a),math.sin(a)
        o+=[tube([[0,.09,0],[.14*c,.08,.14*s_],[.27*c,.05,.27*s_]],.016,"chrome"),sph(.05,.05,.03,.27*c,0,.27*s_,BLACK,10)]
    o+=[b(.5,.09,.48,0,.42,0,mat,.035),b(.46,.02,.44,0,.405,0,BLACK,.008),b(.46,.42,.08,0,.58,-.25,mat,.035,turn=[-8,0,0]),b(.05,.24,.03,0,.42,-.27,"chrome",turn=[-8,0,0]),b(.42,.36,.012,0,.61,-.296,WAL,.006,turn=[-8,0,0])]
    return o

def desk(w,d,h,drawers=1):
    o=[s(w,.04,d,0,h-.04,0,WAL,.012),b(w-.02,.012,d-.02,0,h-.052,0,BRASS),b(w-.1,.34,.02,0,h-.4,-d/2+.06,WAL)]
    for x in ((-1,1) if drawers>1 else (1,)):
        px=x*(w/2-.24)
        o+=[s(.42,.56,d-.08,px,h-.61,0,WAL,.008)]
        for q in range(3): o+=[b(.38,.165,.014,px,h-.595+q*.18,d/2-.04,"#6e4526 r0.4",.005),b(.12,.014,.02,px,h-.51+q*.18,d/2-.026,BRASS,.005)]
        o+=[cyl(.035,h-.61,px+a,0,c,"chrome") for a in (-.17,.17) for c in (-d/2+.1,d/2-.1)]
    if drawers<2: o+=[cyl(.04,h-.04,-w/2+.08,0,c,"chrome",solid=True) for c in (-d/2+.1,d/2-.1)]
    return o

RCV=[hit(.95,.44,.4,0,.02,0),b(.95,.42,.38,0,.02,-.0,WAL,.018),b(.915,.385,.03,0,.038,.19,"#2b2622 r0.45",.008),
 b(.59,.262,.012,-.055,.154,.2,BRASS,.004),b(.575,.247,.014,-.055,.1615,.2,INK),
 b(.132,.048,.008,.33,.291,.206,BRASS,.003),b(.12,.036,.01,.33,.297,.206,"#0c0806 r0.3"),disc(.082,.01,.33,.235,.206,BRASS),disc(.068,.012,.33,.235,.206,"#050807 r0.2"),
 *[b(.17,.006,.006,.33,.055+q*.015,.207,"#c9b48a r0.5") for q in range(8)],
 *[b(.86,.004,.004,0,y,.207,BRASS) for y in (.05,.413)],
 *[b(.3,.008,.02,x,.441,-.05+q*.03,DARK) for x in (-.22,.22) for q in range(-3,4)],
 *[cyl(.04,.02,x,0,z,BLACK) for x in (-.4,.4) for z in (-.13,.13)],
 b(.04,.014,.014,.492,.345,.05,BRASS,.004),
 tube([[0,0,0],[.0,.12,-.05],[0,.3,-.06],[0,.6,-.05]],.004,BLACK,-.3,.42,-.17,6)]

SHELF=[hit(1.0,1.9,.42,0,0,0),*[b(.04,1.9,.04,x,0,z,TEAL,.004) for x in (-.48,.48) for z in (-.19,.19)],*[b(.98,.03,.42,0,y,0,WAL,.006) for y in (.12,.56,1.0,1.44,1.87)],*[tube([[-.48,0,0],[.48,.42,0]],.006,STEEL,0,y,-.2,5) for y in (.15,1.03)]]
for y,row in ((.15,((-.3,.3,.24,"#c8a06a r0.9"),(.02,.24,.3,"#b8532a r0.8"),(.32,.26,.2,"#c8a06a r0.9"))),(.59,((-.34,.2,.22,"#1f4a4c r0.6"),(-.12,.2,.22,"#1f4a4c r0.6"),(.24,.34,.18,"#c8a06a r0.9"))),(1.03,((-.28,.3,.16,"#e8dcc0 r0.8"),(.3,.28,.28,"#8a5a34 r0.8"))),(1.47,((-.3,.26,.2,"#c8a06a r0.9"),(-.02,.2,.14,"#e0a93a r0.8")))):
    for x,w,h,m in row: SHELF+=[b(w,h,.3,x,y,0,m,.008),b(w*.5,h*.35,.004,x,y+h*.3,.151,"#efe6d2 r0.8"),b(.03,h+.002,.302,x,y,0,"#d8c090 r0.5")]
SHELF+=[q for i in range(4) for q in (cyl(.08,.14,-.02+.1*i-.03,1.03,-.02,["#b8532a r0.4","#1f4a4c r0.4","#8a9a6a r0.4","#e0a93a r0.4"][i]),) if i<2]+[cyl(.26,.012,.3,1.47+.03*i,0,m) for i,m in enumerate((STEEL,BLACK,STEEL,"#b8532a r0.4",STEEL))]
def knobs(xs,y,z,mat=BLACK): return [disc(.035,.022,x,y,z,mat) for x in xs]
RACK=[hit(1.2,2.05,.5,0,0,0),b(1.2,.1,.5,0,0,0,DARK),b(.05,1.95,.5,-.575,.1,0,TEAL,.006),b(.05,1.95,.5,.575,.1,0,TEAL,.006),b(1.2,.05,.5,0,2.02,0,TEAL,.008),b(1.1,1.94,.44,0,.1,-.02,DARK),
 b(1.08,.4,.05,0,1.16,.225,INK,.006),b(1.08,.17,.05,0,1.635,.225,"#d9cba6 r0.5",.006),
 disc(.13,.01,-.32,1.72,.25,DARK),ring(.066,.004,-.32,1.72,.256,"chrome"),*[b(.12,.004,.006,-.32,1.68+q*.018,.256,"chrome") for q in range(5)],
 *knobs((-.08,.02,.12,.22,.32),1.72,.258),*[disc(.02,.012,-.08+.1*q,1.67,.252,"#b8532a r0.4") for q in range(5)],
 b(1.08,.15,.05,0,1.85,.225,"#23201d r0.5",.006),*[b(.16,.07,.006,x,1.89,.25,"#e8d6a4 r0.4 g0.35",.002) for x in (-.36,-.14)],*[disc(.03,.02,.06+.09*q,1.925,.255,STEEL) for q in range(5)],
 b(1.08,.17,.05,0,.97,.225,"#d9cba6 r0.5",.006),*[disc(.06,.012,-.42+.12*q,1.055,.254,BLACK) for q in range(8)],*[disc(.036,.02,-.42+.12*q,1.055,.262,BRASS) for q in range(8)],
 b(1.08,.38,.05,0,.57,.225,"#1f4a4c r0.45",.006),b(1.08,.42,.05,0,.13,.225,"#1f4a4c r0.45",.006),
 *[b(.8,.01,.01,0,.2+.05*q,.25,DARK) for q in range(6)],*[b(.12,.02,.03,x,.75,.265,"chrome",.006) for x in (-.4,.4)],
 *[disc(.012,.008,x,y,.252,STEEL) for x in (-.525,.525) for y in (.18,.5,.62,.9,1.0,1.11,1.19,1.53,1.67,1.77,1.88,1.97)]]

BENCH=[s(2.0,.05,.65,0,.87,0,"wood",.01),b(2.0,.02,.05,0,.85,.31,STEEL),*[s(.06,.87,.06,x,0,z,TEAL) for x in (-.94,.94) for z in (-.27,.27)],s(1.9,.03,.55,0,.22,0,TEAL),b(1.9,.1,.03,0,.75,-.28,TEAL),
 b(2.0,.8,.02,0,1.15,-.325,"#c9a878 r0.9"),b(2.0,.03,.03,0,1.95,-.32,TEAL),b(2.0,.03,.03,0,1.12,-.32,TEAL),
 # tube rack
 b(.52,.03,.12,-.62,.92,-.14,WAL,.006),*[cyl(.06,.008,-.62+(i-2)*.095,.945,-.14,"#e8e0cc r0.4") for i in range(5)],
 # tester
 b(.44,.22,.25,.28,.93,-.1,TEAL,.015),b(.4,.19,.01,.28,.945,.025,CREAM,.004),b(.216,.146,.006,.37,1.017,.026,BRASS,.002),*knobs((.14,.2),1.0,.036),b(.44,.02,.04,.28,1.13,-.2,"chrome",.006),cyl(.07,.015,.18,1.148,-.1,"#e8e0cc r0.4"),
 # vise, solder, jars, tools on the board
 b(.12,.05,.16,.8,.92,.18,"#5a6a6c r0.5 m0.4",.01),b(.14,.07,.05,.8,.97,.13,"#5a6a6c r0.5 m0.4",.01),b(.14,.07,.05,.8,.97,.22,"#5a6a6c r0.5 m0.4",.01),cyl(.014,.2,.8,.9,.33,STEEL,turn=[90,0,0]),
 *[cyl(.07,.09,x,.92,-.2,"#dfe9ea r0.1 a0.3") for x in (.62,.72,.82)],*[cyl(.06,.05,x,.925,-.2,m) for x,m in ((.62,BRASS),(.72,STEEL),(.82,COPPER))],
 helix(.03,.05,5,.004,STEEL,-.18,.92,-.12,10),cyl(.02,.03,-.18,.92,-.12,BLACK),
 *[q for i in range(6) for q in (cyl(.018,.1,-.8+i*.075,1.62,-.3,ORANGE if i%2 else "#e0a93a r0.4"),cyl(.007,.13,-.8+i*.075,1.49,-.3,STEEL))],
 *[q for x in (-.2,-.05) for q in (tube([[-.03,0,0],[-.012,.12,0],[.008,.2,0]],.007,ORANGE,x,1.45,-.3),tube([[.03,0,0],[.012,.12,0],[-.008,.2,0]],.007,ORANGE,x,1.45,-.3),b(.02,.05,.012,x,1.64,-.3,STEEL))],
 ring(.11,.012,.25,1.65,-.29,BLACK),ring(.1,.012,.25,1.65,-.275,BLACK),ring(.08,.01,.52,1.62,-.29,ORANGE),
 b(.05,.3,.012,.75,1.4,-.3,STEEL),b(.12,.05,.03,.75,1.68,-.3,STEEL,.006),
 # below: boxes of tubes
 *[s(.26,.2,.3,x,.25,-.02,m,.006) for x,m in ((-.7,"#c8a06a r0.9"),(-.4,"#c8a06a r0.9"),(-.1,"#b8532a r0.8"))],b(.24,.16,.28,-.55,.45,-.02,"#e8dcc0 r0.8",.006),s(.4,.3,.36,.5,.25,0,TEAL,.02),b(.14,.02,.03,.5,.56,0,"chrome",.006)]

EXT=[hit(.18,.6,.18,0,.0,0),lathe([[0,0],[.07,0],[.075,.02],[.075,.38],[.055,.44],[.025,.47],[.025,.5],[0,.5]],0,0,0,"#a82a1c r0.3",24),b(.05,.05,.05,0,.5,0,BRASS,.008),b(.03,.02,.16,0,.55,.03,BLACK,.006),
 tube([[.02,.52,0],[.1,.48,0],[.115,.3,0],[.1,.12,0]],.011,BLACK),cyl(.022,.09,.1,.05,0,BLACK),b(.1,.12,.004,0,.2,.074,CREAM),b(.12,.03,.05,0,.3,-.07,STEEL)]

# ---- break room
WD="#8a5a34 r0.45"; CUPD="#c8743c r0.4"
def shell(w,h,d,mat,back=None,shelf=(),plinth=0,t=.018,inner="#d8c8a0 r0.6"):
    return [s(t,h,d,-w/2+t/2,plinth,0,mat),s(t,h,d,w/2-t/2,plinth,0,mat),s(w,t,d,0,plinth,0,mat),s(w,t,d,0,plinth+h-t,0,mat),s(w-2*t,h-2*t,t,0,plinth+t,-d/2+t/2,inner)]+[s(w-2*t,.012,d-.06,0,y,-.01,inner) for y in shelf]
def door_set(w,h,d,at,mat,title,right=False): return dict(door=[w,h,d],at=at,material=mat,title=title,right=right)
UP=shell(.9,.6,.32,WAL,shelf=(.29,))
base=lambda:shell(.675,.76,.58,WAL,shelf=(.45,),plinth=.1)+[b(.675,.1,.5,0,0,-.03,DARK)]
def cans(xs,y,z=0): return [q for i,x in enumerate(xs) for q in (cyl(.075,.11,x,y,z,["#b8532a r0.4","#1f4a4c r0.4","#e0a93a r0.4","#8a9a6a r0.4"][i%4]),cyl(.077,.05,x,y+.03,z,WHITE))]
def plates(x,y,n,m=WHITE): return [lathe([[0,0],[.06,0],[.11,.012],[.112,.016],[.06,.006],[0,.006]],x,y+.012*i,0,m,20) for i in range(n)]
SL=-.35 # sink
TOP=[*[s(w,.04,.64,x,.86,0,"#e8dcc0 r0.3",.008) for w,x in ((.72,-.99),(1.45,.625))],s(.55,.04,.1,SL,.86,-.27,"#e8dcc0 r0.3"),s(.55,.04,.1,SL,.86,.27,"#e8dcc0 r0.3"),
 b(2.7,.02,.012,0,.87,.322,BRASS),s(.5,.01,.42,SL,.7,0,"steel"),b(.012,.19,.44,SL-.25,.7,0,"steel"),b(.012,.19,.44,SL+.25,.7,0,"steel"),b(.5,.19,.012,SL,.7,-.215,"steel"),b(.5,.19,.012,SL,.7,.215,"steel"),
 b(.53,.008,.47,SL,.897,0,"none"),cyl(.05,.006,SL,.708,0,"chrome"),
 b(2.7,.56,.012,0,.9,-.312,"#c8743c r0.25"),*[b(2.7,.004,.004,0,.9+.14*i,-.305,"#efe6d2 r0.7") for i in range(5)],*[b(.004,.56,.004,-1.35+.15*i,.9,-.305,"#efe6d2 r0.7") for i in range(19)],
 # jars, sugar, spoons, a cloth
 *[q for i,(x,m) in enumerate(((.12,"#c8a06a r0.8"),(.25,"#f4f0e6 r0.8"))) for q in (cyl(.1,.14,x,.9,-.2,"#dfe9ea r0.1 a0.25"),cyl(.09,.09,x,.905,-.2,m),cyl(.105,.02,x,1.04,-.2,WAL))],
 cyl(.07,.1,-.02,.9,-.2,ORANGE),*[tube([[0,0,0],[.01*(i-1),.1,.008*i],[.018*(i-1),.17,.012*i]],.004,STEEL,-.02,.92,-.2,6) for i in range(3)],
 b(.16,.006,.12,-.75,.9,.1,"radio_teal")]
MAKER=[hit(.26,.42,.3,0,0,-.02),b(.26,.05,.32,0,0,0,BLACK,.012),cyl(.13,.008,0,.048,.045,STEEL),b(.26,.4,.1,0,.03,-.11,"#b8532a r0.35",.015),b(.26,.13,.28,0,.27,-.02,"#b8532a r0.35",.02),b(.22,.07,.008,0,.295,.118,WHITE,.003),lathe([[.02,0],[.05,.04],[.055,.06],[0,.06]],0,.215,.045,BLACK),b(.2,.012,.2,0,.4,-.02,"chrome",.005),b(.03,.016,.012,.05,.322,.124,BLACK,.004)]
MUGS=[b(.54,.02,.07,0,.13,0,WAL,.006),*[q for i in range(4) for q in (cyl(.008,.05,(i-1.5)*.125,.085,0,BRASS),)]]
FR=[s(.03,1.62,.62,-.345,.1,-.03,"#b8532a r0.25",.01),s(.03,1.62,.62,.345,.1,-.03,"#b8532a r0.25",.01),s(.72,.03,.62,0,1.7,-.03,"#b8532a r0.25",.01),s(.72,.05,.62,0,.1,-.03,"#b8532a r0.25",.01),s(.66,1.58,.02,0,.13,-.33,WHITE),
 *[b(.004,1.55,.56,x,.14,-.03,WHITE) for x in (-.328,.328)],s(.68,.1,.56,0,0,-.04,DARK),b(.3,.03,.02,0,1.655,-.2,"#fff2d0 g2.5"),
 *[s(.65,.01,.5,0,y,-.05,"#c8d0cc r0.3") for y in (.3,.71,1.05,1.36)],s(.6,.2,.4,0,.16,-.05,"#e4e8e2 r0.2"),
 *[q for x in (-.2,-.09) for q in (cyl(.075,.17,x,1.37,-.1,"#f4f0e6 r0.3"),cyl(.05,.05,x,1.54,-.1,ORANGE))],lathe([[0,0],[.035,0],[.035,.12],[.014,.17],[.014,.21],[0,.21]],.06,1.37,-.1,"#4a2a14 r0.15"),lathe([[0,0],[.035,0],[.035,.12],[.014,.17],[.014,.21],[0,.21]],.15,1.37,-.05,"#2a4a2c r0.15"),
 b(.2,.07,.12,-.15,.31,-.05,"#d8a13a r0.6",.01),sph(.075,.075,.075,.12,.31,0,"#8a2a1a r0.35"),sph(.075,.075,.075,.2,.31,-.04,"#8a9a3a r0.35")]
RAD=[hit(.3,.2,.12,0,0,0),b(.3,.19,.12,0,.012,0,WAL,.02),b(.28,.165,.01,0,.025,.056,"#e8dcc0 r0.45",.004),*[b(.16,.005,.006,-.05,.04+.014*q,.062,"#6e4526 r0.5") for q in range(10)],tube([[-.11,0,0],[-.11,.045,0],[.11,.045,0],[.11,0,0]],.006,BRASS,0,.195,0),tube([[0,0,0],[.12,.3,0]],.002,"chrome",.12,.2,-.04,5),*[cyl(.02,.012,x,0,z,BLACK) for x in (-.12,.12) for z in (-.04,.04)]]
VW=[hit(.95,1.83,.62,0,0,-.09),b(.95,.08,.72,0,0,-.02,DARK),b(.95,1.75,.5,0,.08,-.15,"#b8532a r0.35"),b(.6,.98,.01,-.14,.76,.1,"#ffe9c0 r0.7 g0.55"),
 b(.29,1.75,.3,.33,.08,.25,"#b8532a r0.35",.012),b(.045,1.75,.3,-.4525,.08,.25,"#b8532a r0.35",.01),b(.63,.12,.3,-.125,1.71,.25,"#b8532a r0.35",.01),b(.63,.21,.3,-.125,.55,.25,"#b8532a r0.35",.01),b(.63,.3,.3,-.125,.08,.25,"#b8532a r0.35",.01),
 b(.63,.01,.3,-.125,.378,.25,BLACK),b(.63,.18,.01,-.125,.385,.12,BLACK),b(.6,.95,.006,-.13,.76,.385,"glass"),
 b(.62,.012,.012,-.13,.755,.395,"chrome"),b(.62,.012,.012,-.13,1.71,.395,"chrome"),b(.012,.96,.012,-.43,.755,.395,"chrome"),b(.012,.96,.012,.175,.755,.395,"chrome"),b(.56,.012,.012,-.14,.55,.4,"chrome"),b(.56,.012,.012,-.14,.38,.4,"chrome"),
 *[b(.59,.008,.26,-.14,1.25+(1.5-r)*.225-.074,.22,STEEL) for r in range(4)],*[b(.59,.03,.004,-.14,1.25+(1.5-r)*.225-.106,.342,"#2a201a r0.5") for r in range(4)],
 *[helix(.045,.2,4,.0025,STEEL,-.14+(c-1.5)*.142,1.25+(1.5-r)*.225-.066,.2,8,4,True) for r in range(4) for c in range(4)],
 b(.2,.07,.012,.335,1.51,.4,"#0c0806 r0.2",.004),b(.17,.15,.01,.335,1.325,.4,"#2a201a r0.5",.004),*[b(.032,.022,.008,.335+(c-1)*.042,1.444-r*.034,.404,WHITE,.003) for r in range(4) for c in range(3)],
 b(.09,.05,.012,.335,1.2,.4,"chrome",.004),b(.004,.034,.004,.335,1.208,.406,BLACK),b(.06,.07,.02,.335,1.08,.4,STEEL,.008),
 *[b(.62,.02,.008,-.125,.1+.045*q,.4,m,.003) for q,m in enumerate(("#1f4a4c r0.4","#e0a93a r0.4","#e8dcc0 r0.4"))]]
LK=[]
W=.34
LK+=[b(2.04,.13,.4,0,0,0,DARK),s(2.06,.03,.46,0,1.82,0,"#1f4a4c r0.45",.008),b(2.04,.02,.44,0,.13,0,"#8a5a34 r0.6"),s(2.04,1.7,.015,0,.13,-.215,"#8a7a60 r0.7")]
LK+=[s(.014,1.7,.44,-1.02+W*i,.13,0,"#b89a68 r0.6") for i in range(7)]+[hit(W,1.7,.44,.5*W,.13,0)]
LK+=[b(W-.02,.01,.4,(i-2.5)*W,1.58,-.01,"#8a7a60 r0.7") for i in (0,1,2,4,5)]+[cyl(.012,W-.02,(i-2.5)*W,1.5-(W-.02)/2,-.03,"chrome",turn=[0,0,90]) for i in (0,1,2,4,5)]
c0,c1,c2,c5=(-2.5*W,-1.5*W,-.5*W,2.5*W)
LK+=[tube([[-.1,0,0],[0,.05,0],[.1,0,0]],.006,WD,c0,1.42,-.03),tube([[0,0,0],[0,.04,0],[.012,.055,0]],.003,"chrome",c0,1.46,-.03),
 prism([[-.12,.0],[.12,.0],[.115,.7],[.125,.86],[.06,.94],[.03,.95],[0,.9],[-.03,.95],[-.06,.94],[-.125,.86],[-.115,.7]],.09,c0,.5,-.03,"#7a5230 r0.95"),
 prism([[-.018,.2],[.018,.2],[.012,.9],[.05,.93],[-.05,.93],[-.012,.9]],.096,c0,.5,-.03,"#5a3a20 r0.95"),*[sph(.02,.02,.01,c0+.03,.8+.13*i,.02,"#2a1a10 r0.4",8) for i in range(4)],
 tube([[-.11,.0,.0],[-.125,.3,.01],[-.12,.55,0]],.036,"#7a5230 r0.95",c0,.82,-.0),tube([[.11,.0,.0],[.125,.3,.01],[.12,.55,0]],.036,"#7a5230 r0.95",c0,.82,-.0),b(.2,.09,.2,c0,1.59,0,"#c8a06a r0.9",.01),
 lathe([[0,0],[.012,.02],[.03,.3],[.035,.6],[.01,.64],[.01,.75],[0,.75]],c1-.08,.16,-.1,"#1f4a4c r0.7",12),lathe([[0,.1],[.05,.09],[.1,.04],[.105,0],[.13,-.0],[.1,.045],[.05,.1],[0,.112]],c1,1.59,0,"#e0a93a r0.35"),
 *[prism([[-.02,.1],[0,.06],[.02,.1],[.012,.55],[-.012,.55]],.006,c2-.09+.05*i,.95,-.03,"#5a3a24 r0.8") for i in range(4)],*[b(.2,.02,.24,c2,.15+.021*i,0,["#b8532a r0.8","#e8dcc0 r0.8","#1f4a4c r0.8"][i%3]) for i in range(5)],
 b(.09,.055,.004,c5,.152,.02,WHITE,turn=[-90,0,12])]

TABLE=[hit(1.1,.74,1.1,0,0,0),lathe([[0,0],[.3,0],[.29,.02],[.08,.06],[.04,.2],[.04,.6],[.1,.69],[0,.69]],0,0,0,WHITE,32),lathe([[0,0],[.58,0],[.6,.015],[.6,.03],[.58,.045],[0,.045]],0,.69,0,WAL,48),lathe([[.598,0],[.606,0],[.606,.018],[.598,.018]],0,.703,0,BRASS,48),
 lathe([[0,0],[.06,0],[.075,.025],[.07,.027],[.055,.008],[0,.008]],-.28,.735,-.2,"#b8532a r0.2"),*[b(.09,.1,.004,.3,.735,-.28+.008*i,WHITE) for i in range(4)],b(.1,.05,.05,.3,.735,-.268,"chrome",.006),*[cyl(.03,.07,x,.735,-.12,m) for x,m in ((.3,WHITE),(.345,"#3a2018 r0.4"))]]
CHAIR=[hit(.42,.46,.42,0,0,0),b(.44,.045,.42,0,.43,0,"radio_orange",.02),b(.42,.3,.05,0,.56,-.215,"radio_orange",.022,turn=[-9,0,0]),b(.4,.012,.38,0,.42,0,WAL,.005)]+[tube([[.18*x,.42,.17*z],[.21*x,0,.2*z]],.011,"chrome") for x in (-1,1) for z in (-1,1)]+[tube([[.16*x,.42,-.17],[.165*x,.5,-.225],[.165*x,.8,-.265]],.011,"chrome") for x in (-1,1)]+[tube([[-.2,.2,0],[.2,.2,0]],.008,"chrome")]
SOFA=[hit(1.96,.42,.8,0,0,0),hit(1.96,.76,.16,0,0,-.32),b(1.96,.06,.8,0,.14,0,WAL,.015),*[cyl(.035,.14,x,0,z,BRASS) for x in (-.88,.88) for z in (-.3,.3)],*[b(.6,.2,.62,x,.2,.07,"radio_orange",.05) for x in (-.605,0,.605)],*[b(.6,.4,.18,x,.36,-.28,"radio_orange",.06,turn=[-8,0,0]) for x in (-.605,0,.605)],*[b(.07,.42,.74,x,.18,0,WAL,.02) for x in (-.95,.95)],b(.34,.3,.1,.66,.4,-.12,"radio_teal",.045,turn=[-18,0,10]),b(.32,.28,.1,-.7,.4,-.12,"#e0a93a r0.9",.045,turn=[-16,0,-8])]
COT=[hit(1.9,.4,.74,0,0,0),*[tube([[-.32,0,0],[.32,.36,0]],.013,"chrome",x,0,0) if 0 else tube([[0,0,-.33],[0,.36,.33]],.013,"chrome",x,0,0) for x in (-.8,0,.8)],*[tube([[0,0,.33],[0,.36,-.33]],.013,"chrome",x,0,0) for x in (-.78,.02,.82)],*[cyl(.03,1.9,0,.37-.95,z,WD,turn=[0,0,90]) for z in (-.33,.33)],b(1.86,.09,.68,0,.37,0,"#d8c8a0 r0.95",.03),
 b(1.22,.05,.76,.3,.425,.01,"radio_teal",.024),b(1.2,.3,.02,.31,.15,.385,"radio_teal",.01),b(.16,.056,.77,-.26,.424,.01,"#b8532a r0.95",.025),b(.42,.1,.56,-.68,.45,0,WHITE,.045,turn=[0,6,0])]
def shoe(x,z,t): return [b(.095,.025,.28,x,0,z,BLACK,.01,turn=[0,t,0]),b(.09,.06,.17,x,.02,z+.05,"#5a3420 r0.3",.028,turn=[0,t,0]),b(.085,.075,.13,x,.02,z-.065,"#5a3420 r0.3",.03,turn=[0,t,0]),b(.05,.01,.08,x,.085,z+.0,"#c9b48a r0.8",.004,turn=[0,t,0])]
STRIPE=[b(6.1,.13,.012,0,y,0,m) for y,m in ((1.02,"#1f4a4c r0.7"),(1.15,"#e0a93a r0.7"),(1.28,"#c8743c r0.7"),(1.41,"#8a3a20 r0.7"))]
BOARD=[b(1.2,.84,.02,0,0,0,"#b98a56 r0.95"),*[b(1.24,.03,.035,0,y,.004,WAL,.005) for y in (-.02,.83)],*[b(.03,.86,.035,x,-.015,.004,WAL,.005) for x in (-.605,.605)],*[sph(.014,.014,.014,x,y,.02,m,8) for x,y,m in ((-.42,.76,"#b8301c r0.3"),(.02,.79,"#e0a93a r0.3"),(.42,.72,"#1f6a6c r0.3"),(.5,.1,"#b8301c r0.3"))]]
BIN=[hit(.36,.7,.36,0,0,0),lathe([[0,0],[.16,0],[.18,.62],[.18,.66],[.17,.72],[0,.74]],0,0,0,"#1f4a4c r0.45",28),lathe([[.181,0],[.186,0],[.186,.02],[.181,.02]],0,.6,0,"chrome",28),b(.24,.18,.03,0,.48,.168,"#1f4a4c r0.45",.01)]
PEND=[cyl(.012,1.15,0,.25,0,BLACK),lathe([[.2,0],[.21,0],[.19,.09],[.1,.2],[.03,.25],[0,.25],[0,.24],[.09,.19],[.18,.085],[.2,0]],0,0,0,"#b8532a r0.35",36),sph(.09,.09,.09,0,.06,0,"#fff0d0 g3")]
SIDE=[hit(.44,.46,.44,0,0,0),lathe([[0,0],[.21,0],[.22,.012],[.22,.024],[0,.024]],0,.44,0,WAL,32),lathe([[0,0],[.14,0],[.13,.015],[.02,.04],[.02,.44],[0,.44]],0,0,0,"chrome")]

PROPS={
 "radio_transmitter":prop(T,script="radio/transmitter"),
 "radio_tx_mat":prop([b(6.0,.012,.9,0,0,0,"#1c1a18 r0.95",.004),*[b(5.8,.004,.012,0,.012,-.4+.08*i,"#2c2926 r0.95") for i in range(11)]]),
 "radio_tx_tray":prop(tray(4.0)),
 "radio_tx_receiver":prop(RCV,script="radio/shortwave"),
 "radio_tx_desk":prop(desk(2.4,.8,.76,2)),
 "radio_tx_small_desk":prop(desk(1.5,.7,.74,1)),
 "radio_tx_chair":prop(swivel("radio_orange"),seats=[{"at":[0,.51,.02],"yaw":0,"size":[.52,.95,.52]}]),
 "radio_tx_rack":prop(RACK,script="radio/patch_bay"),
 "radio_tx_bench":prop(BENCH,script="radio/transmitter_bench"),
 "radio_tx_stool":prop([hit(.34,.62,.34,0,0,0),lathe([[0,0],[.17,0],[.18,.02],[.18,.05],[.15,.07],[0,.075]],0,.58,0,"radio_orange",28),*[tube([[.09*x,.58,.09*z],[.17*x,0,.17*z]],.012,STEEL) for x in (-1,1) for z in (-1,1)],tube([[.14*math.cos(i*math.pi/8),.22,.14*math.sin(i*math.pi/8)] for i in range(17)],.008,STEEL)],seats=[{"at":[0,.655,0],"yaw":0,"size":[.4,.75,.4]}]),
 "radio_tx_extinguisher":prop(EXT,script="radio/break_look"),
 "radio_tx_sign":prop([],script="radio/break_sign"),
 "radio_break_counter":prop(TOP),
 "radio_break_base":prop(base()+[b(.1,.14,.1,-.15,.118,.05,ORANGE,.01),cyl(.07,.2,.1,.118,.0,"#8a9a6a r0.4"),*plates(-.12,.465,6),cyl(.16,.08,.16,.465,0,STEEL)],script=None),
 "radio_break_cupboard":prop(UP+cans((-.3,-.2,-.1,.0),.302)+plates(.25,.302,7)+cans((.1,.2,.3),.02)+[b(.14,.18,.08,-.3,.02,0,"#c8a06a r0.8",.008),b(.12,.2,.07,-.13,.02,0,ORANGE,.006)]),
 "radio_break_tap":prop([],script=None),
 "radio_break_coffee":prop(MAKER,script="radio/coffee_maker"),
 "radio_break_mugs":prop(MUGS,script="radio/break_mugs"),
 "radio_break_fridge":prop(FR,script="radio/break_fridge"),
 "radio_break_radio":prop(RAD,script="radio/break_radio"),
 "radio_break_vending":prop(VW,script="radio/vending"),
 "radio_break_lockers":prop(LK,script="radio/break_lockers"),
 "radio_break_table":prop(TABLE),
 "radio_break_cards":prop([b(.063,.022,.088,0,0,0,WHITE,.003),b(.055,.001,.08,0,.022,0,"#8a3a20 r0.4")],script="radio/break_cards",merge=True),
 "radio_break_chair":prop(CHAIR,seats=[{"at":[0,.475,.02],"yaw":0,"size":[.46,.9,.46]}]),
 "radio_break_sofa":prop(SOFA,seats=[{"at":[x,.4,.12],"yaw":0,"size":[.6,.8,.7]} for x in (-.605,0,.605)]),
 "radio_break_cot":prop(COT,seats=[{"at":[x,.475,.14],"yaw":0,"size":[.6,.8,.7]} for x in (-.1,.55)]),
 "radio_break_shoes":prop(shoe(-.07,0,4)+shoe(.06,.01,-3),script="radio/break_look"),
 "radio_break_stripes":prop(STRIPE),
 "radio_break_stripes_west":prop([{**q,"size":[5.6]+q["size"][1:]} for q in STRIPE]),
 "radio_break_board":prop(BOARD),
 "radio_tx_stripes":prop([b(5.9,.13,.012,0,y,0,m) for y,m in ((1.02,"#1f4a4c r0.7"),(1.15,"#e0a93a r0.7"),(1.28,"#c8743c r0.7"),(1.41,"#8a3a20 r0.7"))]),
 "radio_tx_shelf":prop(SHELF),
 "radio_tx_map":prop([b(1.33,.89,.03,0,-.445,0,WAL,.006)],script="radio/break_poster"),
 "radio_tx_mast":prop([b(.59,.89,.03,0,-.445,0,WAL,.006)],script="radio/break_poster"),
 "radio_break_calendar":prop([b(.37,.52,.012,0,-.26,0,WHITE,.003),b(.38,.02,.022,0,.255,.004,"chrome",.006)],script="radio/break_calendar",merge=True),
 "radio_break_bin":prop(BIN),
 "radio_break_pendant":prop(PEND),
 "radio_break_side_table":prop(SIDE),
 "radio_break_rug":prop([lathe([[0,0],[1.55,0],[1.55,.01],[0,.012]],0,0,0,"radio_teal",48),lathe([[1.3,0],[1.38,0],[1.38,.014],[1.3,.014]],0,0,0,"radio_orange",48)]),
}
PROPS["radio_break_sink_base"]={**PROPS["radio_break_base"],"boxes":[q for i,q in enumerate(PROPS["radio_break_base"]["boxes"]) if i!=3]}
for k,sc in (("radio_break_sink_base","res://game/props/radio/break_cupboard.gd"),("radio_break_base","res://game/props/radio/break_cupboard.gd"),("radio_break_cupboard","res://game/props/radio/break_cupboard.gd"),("radio_break_tap","res://game/props/tap.gd"),("radio_break_bin","res://game/props/radio/break_bin.gd")):
    PROPS[k]={"script":sc,**PROPS[k]}

EX=19.5; KZ=-12.4  # the counter's middle
def K(id,kind,lx,lz=0,y=None,**st): return P(id,kind,EX-lz,KZ+lx,-90,y,**st)
def doc(id,text,x,z,yaw,y,standing=False,fixed=False): return P(id,"document",x,z,yaw,y,text="radio_transmitter/"+text,standing=standing,fixed=fixed)
PLACES=[
 P("transmitter","radio_transmitter",8.56,-.25,90),P("transmitter_mat","radio_tx_mat",9.5,-.25,90),
 P("transmitter_tray","radio_tx_tray",8.65,-.9,90,2.98),P("transmitter_tray_b","radio_tx_tray",10.6,2.5,0,2.98),
 P("transmitter_desk","radio_tx_small_desk",12.3,-.6,90),P("transmitter_desk_chair","radio_tx_chair",13.0,-.65,-82),
 P("transmitter_desk_lamp","desk_lamp",12.2,-1.1,110,.74),
 doc("transmitter_engineer_log","engineer_log",12.42,-.55,82,.742),doc("transmitter_cold_start","cold_start",12.35,-.12,97,.742),
 P("transmitter_rack","radio_tx_rack",11.2,2.62,180),doc("transmitter_patch_notes","patch_notes",12.05,2.885,180,1.5,True),
 P("transmitter_bench","radio_tx_bench",13.7,2.5,180),P("transmitter_stool","radio_tx_stool",13.3,1.75,150),
 doc("transmitter_warning","high_voltage",8.12,-4.0,90,1.6,True),
 P("transmitter_extinguisher","radio_tx_extinguisher",15.3,2.78,180,.75,prompt="Check the tag",lines="Inspected monthly. Every month is signed Ivy.|The first signature is older than the extinguisher."),
 P("transmitter_receiver_desk","radio_tx_desk",19.4,-.6,-90),P("transmitter_receiver","radio_tx_receiver",19.48,-.35,-90,.76),P("transmitter_receiver_chair","radio_tx_chair",18.55,-.4,96),
 doc("transmitter_morse","morse",19.84,-.95,-90,1.72,True),
 P("transmitter_clocks","wall_clock",19.84,.55,-90,1.95,rep=(1,3,0,.55)),
 P("transmitter_clock_a","radio_tx_sign",19.84,.55,-90,1.6,text="HERE",height=.055),P("transmitter_clock_b","radio_tx_sign",19.84,1.1,-90,1.6,text="KESMAR",height=.055),P("transmitter_clock_c","radio_tx_sign",19.84,1.65,-90,1.6,text="LINE 4",height=.055),
 P("transmitter_shelf","radio_tx_shelf",19.45,-4.2,-90),
 P("transmitter_stripes","radio_tx_stripes",13.5,-4.89),P("transmitter_map","radio_tx_map",19.83,-2.75,-90,1.62),P("transmitter_mast","radio_tx_mast",12.0,-4.87,0,1.75,subject="mast"),

 P("break_stripes","radio_break_stripes",19.85,-8.1,-90),
 P("break_stripes_west","radio_break_stripes_west",12.105,-8.5,90),P("break_mast","radio_tx_mast",12.12,-7.9,90,1.95,subject="mast"),P("break_clock","wall_clock",12.13,-6.6,90,2.1),
 P("break_fridge","radio_break_fridge",19.45,-14.2,-90,None),
 K("break_counter","radio_break_counter",0),
 *[K(f"break_base_{i+1}","radio_break_sink_base" if i==1 else "radio_break_base",-1.0125+.675*i,-.02,None,right=bool(i%2)) for i in range(4)],
 *[K(f"break_cupboard_{i+1}","radio_break_cupboard",-.9+.9*i,-.18,1.5,upper=True,right=i==0) for i in range(3)],
 K("break_tap","radio_break_tap",SL,-.09),K("break_mugs","radio_break_mugs",-.98,-.1,1.35),K("break_coffee","radio_break_coffee",.62,-.06,.9),K("break_radio","radio_break_radio",1.12,-.1,.9),
 doc("break_kitchen_note","kitchen",19.8,KZ+.18,-90,1.32,True),
 P("break_vending","radio_break_vending",18.6,-5.55,180),P("break_bin","radio_break_bin",19.5,-5.4,180),
 P("break_lockers","radio_break_lockers",13.25,-5.34,180),
 P("break_board","radio_break_board",15.3,-5.115,180,1.15),
 doc("break_rota","rota",15.7,-5.14,180,1.76,True),doc("break_contest","contest",15.28,-5.14,180,1.78,True),doc("break_memo","memo_line_4",14.93,-5.14,180,1.7,True),
 P("break_rug","radio_break_rug",15.6,-9.7),P("break_table","radio_break_table",15.6,-9.7),P("break_cards","radio_break_cards",15.65,-9.4,20,.735),
 P("break_chair_n","radio_break_chair",15.65,-10.55,4),P("break_chair_s","radio_break_chair",15.5,-8.8,174),P("break_chair_e","radio_break_chair",16.5,-9.6,-88),P("break_chair_w","radio_break_chair",14.72,-9.75,100),
 P("break_pendant","radio_break_pendant",15.6,-9.7,0,2.0),
 P("break_sofa","radio_break_sofa",14.6,-14.4),P("break_side_table","radio_break_side_table",15.95,-14.35),P("break_magazine","magazine_idle_hour",15.95,-14.3,12,.465),P("break_plant","small_plant",13.3,-14.5),
 P("break_cot","radio_break_cot",12.52,-8.1,90),P("break_shoes","radio_break_shoes",12.98,-7.75,84,None,prompt="Look at the shoes",lines="Del's shoes. Laced, side by side.|The soles are clean. All the way across."),
 doc("break_del_note","del_note",12.6,-8.45,75,.482),
 P("break_calendar","radio_break_calendar",12.125,-10.4,90,1.6),
 P("break_tall_plant","tall_plant",19.35,-10.5),
]
WARM="#ffd9a8"
LIGHTS=[Lt("transmitter_light",10.9,-1,3.35,(.3,1.2),1.5,7,WARM,rep=(3,1,3.6,0)),
 Lt("break_light",15.4,-7.2,3.35,(1.2,.3),1.6,7.5,WARM),Lt("break_kitchen_light",18.3,-12.4,3.35,(.3,1.2),1.6,6,WARM),Lt("break_sofa_light",14.2,-12.7,3.35,(1.2,.3),1.2,6,WARM),
 Lt("break_table_light",15.6,-9.7,1.98,(.1,.1),1.4,5,"#ffc98a",panel=False)]
def V(n,x,z,yaw,pitch=-6,**k): return {"name":"radio_"+n,"level":52,"at":[x,1.67,z],"yaw":yaw,"pitch":pitch,**k}
def ST(n,node): return {"name":"radio_"+n,"level":52,"at":[0,0,0],"yaw":0,"pitch":0,"station":"Generated/Props/"+node+"/Station"}
VIEWS=[V("transmitter_1",14.6,-2.6,72,-4),V("transmitter_2",16.4,-1.4,-72,-12),V("transmitter_3",14.2,-1.6,155,-8),V("transmitter_7",13.5,.9,20,-4),V("transmitter_4",11.0,-.3,90,-8),
 ST("transmitter_5","TransmitterReceiver"),ST("transmitter_6","TransmitterRack"),
 V("break_room_1",12.9,-13.2,-135,-10),V("break_room_2",17.3,-10.8,-65,-10),V("break_room_3",16.4,-10.9,150,-8),V("break_room_4",17.4,-8.2,75,-12),ST("break_room_5","BreakVending"),V("break_room_6",13.3,-7.2,180,-14),V("break_room_7",18.2,-13.6,-110,-14)]
