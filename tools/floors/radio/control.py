from floor_kit import *
from made_things import made, carton, parcel, standing_book, nearest_cover
import math
WAL="radio_walnut"; ORG="radio_orange"; TEAL="radio_teal"; BAF="radio_baffle"
CREAM="#e4d8bc r0.5"; BLACK="#1a1816 r0.5"; BRASS="#c9a25a r0.3 m0.8"; AMB="#ffb04a g1.6"
def cbox(w,h,d,cx,cy,cz,mat,r=None,turn=None): return b(w,h,d,cx,cy-h/2,cz,mat,r,turn)

# ---- the desk: a U, open toward the operator (+Z) ----
desk=[
 s(4.1,.045,.85,0,.695,0,WAL,.012), s(.75,.045,1.45,-1.675,.695,1.15,WAL,.012), s(.75,.045,1.45,1.675,.695,1.15,WAL,.012),
 b(4.12,.03,.87,0,.665,0,BRASS,.008), b(.77,.03,1.46,-1.675,.665,1.15,BRASS,.008), b(.77,.03,1.46,1.675,.665,1.15,BRASS,.008),
 # leather writing edge
 b(2.5,.008,.12,0,.739,.36,"#6b3420 r0.7",.003),
 # skirts and ends
 s(4.0,.6,.05,0,.07,-.38,"#241a14 r0.7"), s(.05,.6,1.75,-2.0,.07,.95,"#241a14 r0.7"), s(.05,.6,1.75,2.0,.07,.95,"#241a14 r0.7"),
 s(.7,.665,.05,-1.675,0,1.83,WAL,.008), s(.7,.665,.05,1.675,0,1.83,WAL,.008),
 b(3.9,.07,.04,0,0,-.35,"#0f0c0a r0.8"), b(.04,.07,1.7,-1.96,0,.95,"#0f0c0a r0.8"), b(.04,.07,1.7,1.96,0,.95,"#0f0c0a r0.8"),
 # name panel, and a warm strip of light under the lip
 b(1.5,.44,.03,0,.16,-.44,TEAL,.01), b(1.54,.02,.036,0,.14,-.44,BRASS,.004), b(1.54,.02,.036,0,.6,-.44,BRASS,.004),
 b(3.9,.012,.02,0,.648,-.42,"#ffb04a g2.2"), b(.02,.012,1.7,-2.035,.648,.95,"#ffb04a g2.2"), b(.02,.012,1.7,2.035,.648,.95,"#ffb04a g2.2"),
 # drawer units under both wings
 s(.5,.56,.55,-1.7,.07,1.45,WAL,.01), s(.5,.56,.55,1.7,.07,1.45,WAL,.01),
]
for side in(-1,1):
    for i in range(3):
        desk+=[b(.012,.16,.5,side*1.446,.09+i*.18,1.45,"#2d1f16 r0.55",.004), b(.014,.014,.14,side*1.437,.165+i*.18,1.45,BRASS,.004)]
    for i in range(12): desk.append(b(.03,.56,.035,side*(.83+i*.105),.09,-.42,WAL,.008))
    for i in range(16): desk.append(b(.035,.56,.03,side*2.03,.09,.2+i*.105,WAL,.008))
# cables across the top and down the back
desk+=[tube([[-.45,0,0],[-.8,.004,.04],[-1.25,.004,.0],[-1.62,.004,.25],[-1.75,.004,.62]],.005,BLACK,0,.744,-.25),
 tube([[.45,0,0],[.85,.004,.06],[1.2,.004,.02]],.005,BLACK,0,.744,-.28), tube([[.5,0,0],[.9,.004,.0],[1.3,.004,-.06],[1.72,.004,.2],[1.85,.004,.7]],.004,"#6a2c1c r0.7",0,.744,-.25),
 tube([[.1,.0,0],[.12,.74,0],[.1,.77,.06]],.006,BLACK,1.0,0,-.4)]

# ---- the mixing console. The panel leans back 12 degrees ----
STR=[-.44,-.275,-.11,.055,.22,.42]; A=math.radians(78)
def pn(x,v,n): return x,.07+v*math.cos(A)+n*math.sin(A),.27-v*math.sin(A)+n*math.cos(A)
def onp(w,l,t,x,v,mat,n=None,r=None):  # w across, l up the slope, t thick, lying on the panel
    cx,cy,cz=pn(x,v,t/2 if n is None else n); return cbox(w,t,l,cx,cy,cz,mat,r,[12,0,0])
B=math.radians(72)
def br(x,v,n): return x,.175+v*math.sin(B)+n*math.cos(B),-.165-v*math.cos(B)+n*math.sin(B)
def onb(w,l,t,x,v,mat,n=None,r=None,roll=0):
    cx,cy,cz=br(x,v,t/2 if n is None else n); return cbox(w,l,t,cx,cy,cz,mat,r,[-18,0,roll])
con=[
 prism([[-.30,0],[.30,0],[.30,.075],[.27,.09],[-.15,.182],[-.205,.345],[-.30,.345]],.035,-.575,0,0,WAL,turn=[0,-90,0]),
 prism([[-.30,0],[.30,0],[.30,.075],[.27,.09],[-.15,.182],[-.205,.345],[-.30,.345]],.035,.575,0,0,WAL,turn=[0,-90,0]),
 b(1.12,.066,.56,0,0,0,BLACK), b(1.12,.16,.13,0,.06,-.235,BLACK),
 b(1.12,.05,.03,0,.02,.285,WAL,.01),
 onp(1.115,.445,.02,0,.215,"#a8987a r0.45 m0.25",n=-.01), onb(1.115,.175,.02,0,.08,"#2a2420 r0.45",n=-.01),
 onb(1.12,.012,.026,0,.172,BRASS,n=-.004),
]
for i,x in enumerate(STR):
    m=i==5
    con+=[onp(.148,.425,.002,x,.217,"#94794f r0.5" if m else ("#b9aa88 r0.5" if i%2 else "#afa07e r0.5")),
     onp(.012,.2,.003,x,.2,"#0c0a09 r0.8"), onp(.118,.026,.003,x,.396,"#f1e9d2 r0.8")]
    for k in range(7): con.append(onp(.022 if k%3==0 else .014,.0022,.0028,x+.032,.115+k*.17/6,"#3a2f22 r0.7"))
    if not m: con+=[onp(.072,.056,.008,x,.052,"#2a2420 r0.4",r=.003)]
    for k,c in enumerate(("#1f4a4c r0.4","#b8532a r0.4")):
        kx=x-.03+k*.06; cx,cy,cz=pn(kx,.345,.009)
        con+=[b(.026,.018,.026,cx,cy-.009,cz,c,shape="cylinder",turn=[12,0,0]), onp(.003,.011,.002,kx,.3505,"#f1e9d2 r0.5",n=.019)]
    # meter: bezel, glowing face, scale
    con+=[onb(.136,.116,.012,x,.075,"#0e0c0b r0.35",r=.004), onb(.118,.094,.003,x,.077,"#ffd48a r0.6 g0.75",n=.0125)]
    for k in range(9):
        a=(-.86+1.72*k/8); R=.071
        con.append(onb(.0022 if k<6 else .003,.009,.0012,x+R*math.sin(a)*.92,.028+R*math.cos(a),"#241808 r0.6" if k<6 else "#b02010 r0.6",n=.0145,roll=-math.degrees(a)))
    con+=[onb(.118,.018,.004,x,.024,"#0e0c0b r0.35",n=.0145)]
con+=[cbox(.012,.012,.012,*br(x,.028,.018),BLACK) for x in STR]

# ---- turntable: plinth, arm base, lamps ----
deck=[s(.54,.115,.42,0,.012,0,WAL,.012), b(.52,.012,.4,0,.123,0,"#2a2622 r0.4",.004), *[cyl(.045,.014,x,0,z,BLACK) for x in(-.22,.22) for z in(-.16,.16)],
 cyl(.335,.004,-.08,.134,0,"#0f0d0c r0.6"),
 cyl(.075,.012,.16,.134,-.13,"#c9c2b2 r0.35 m0.7"), cyl(.03,.05,.16,.14,-.13,"chrome"), cyl(.042,.01,.16,.182,-.13,BLACK),
 b(.012,.05,.014,.16,.134,.03,"chrome"), b(.02,.008,.02,.16,.174,.03,BLACK,.002),
 b(.05,.002,.1,.232,.1345,.075,"#c9bda0 r0.5"), b(.05,.002,.05,.232,.1345,.15,"#c9bda0 r0.5"),
 *[b(.007,.0022,.002,.232+dx,.1353,.075+dz,"#2a221a r0.6") for dx,dz in((.012,.022),(0,.026),(-.012,.022))],
 cyl(.022,.02,-.235,.134,.17,BLACK), sph(.012,.012,.012,-.225,.15,.163,"#ff7a2a g3",12),
 b(.09,.02,.006,-.02,.05,.212,BRASS,.002)]

# ---- cart machine ----
cart=[s(.76,.31,.3,0,.0,-.03,WAL,.012), b(.72,.275,.012,0,.018,.118,"#2a2622 r0.4",.004), b(.36,.09,.24,0,.3,0,"#c9bda0 r0.45 m0.3",.008), b(.3,.05,.01,0,.32,.118,BLACK,.003),
 b(.76,.01,.012,0,.3,.122,BRASS,.003), *[cyl(.04,.012,x,-.0,z,BLACK) for x in(-.3,.3) for z in(-.12,.08)]]
for i in range(8):
    x=-.255+.17*(i%4); y=.2-.105*(i//4); cart.append(b(.152,.04,.02,x,y-.02,.114,"#0c0a09 r0.8",.003))

# ---- microphone base ----
mic=[s(.1,.03,.1,-.2,0,-.18,BLACK,.01), cyl(.03,.12,-.2,.02,-.18,BRASS), cyl(.045,.02,-.2,.12,-.18,BLACK)]
guest_mic=[cyl(.12,.018,0,0,0,BLACK), cyl(.075,.012,0,.018,0,"chrome"), tube([[0,0,0],[0,.14,-.02],[0,.21,-.01]],.007,"chrome",0,.015,0),
  tube([[-.034,.035,.02],[-.034,0,0],[0,-.012,-.012],[.034,0,0],[.034,.035,.02]],.004,"chrome",0,.232,0),
  lathe([[0,0],[.02,0],[.028,.012],[.028,.07],[.03,.074],[.03,.085],[.022,.1],[0,.106]],0,.215,0,"chrome",24,turn=[55,0,0]),
  *[lathe([[.0282,0],[.0305,0],[.0305,.004],[.0282,.004]],0,.243+.0068*i,.0035+.0098*i,"#1c1a18 r0.6",24,turn=[55,0,0]) for i in range(5)],
  *[sph(.014,.014,.014,x,.265,.018,BLACK,10) for x in (-.033,.033)]]

# ---- chairs ----
def star(): 
    o=[cyl(.05,.3,0,.09,0,"chrome"), cyl(.09,.03,0,.38,0,BLACK)]
    for i in range(5):
        a=math.radians(90+72*i); x,z=.26*math.cos(a),.26*math.sin(a)
        o+=[tube([[0,.03,0],[x,0,z]],.014,"chrome",0,.075,0), sph(.05,.05,.05,x,0.0,z,BLACK,12)]
    return o+[hit(.5,.5,.48,0,0,0)]
guest=[b(.54,.1,.52,0,.38,0,TEAL,.045), b(.48,.05,.46,0,.45,.01,TEAL,.024), b(.52,.46,.08,0,.5,-.24,TEAL,.036,turn=[-10,0,0]), b(.5,.44,.02,0,.5,-.29,WAL,.009,turn=[-10,0,0]),
 *[tube([[x*.24,.40,.2],[x*.27,.0,.25]],.013,WAL) for x in(-1,1)], *[tube([[x*.24,.42,-.2],[x*.28,.0,-.29]],.013,WAL) for x in(-1,1)],
 *[b(.05,.028,.42,x*.3,.63,.0,WAL,.012) for x in(-1,1)], *[tube([[x*.27,.42,.16],[x*.3,.64,.17]],.011,BRASS) for x in(-1,1)], hit(.56,.5,.54,0,0,0)]
couch=[s(1.9,.12,.78,0,.14,0,WAL,.02), *[b(.6,.17,.68,(i-1)*.61,.25,.03,ORG if i!=1 else ORG,.05) for i in range(3)], *[b(.6,.44,.17,(i-1)*.61,.38,-.27,ORG,.06,turn=[-9,0,0]) for i in range(3)],
 s(.07,.44,.76,-.955,.14,0,WAL,.02), s(.07,.44,.76,.955,.14,0,WAL,.02), s(1.9,.5,.05,0,.2,-.385,WAL,.015),
 *[cyl(.035,.14,x,0,z,BRASS) for x in(-.86,.86) for z in(-.3,.3)], b(.4,.38,.13,-.66,.42,-.08,TEAL,.055,turn=[-16,14,0]),
 # someone has slept here
 *made("ThrowBlue",.61,.42,.06,4,.95,kit="jazz_things"), hit(1.7,.4,.7,0,0,0)]

# ---- racks ----
def rack(kind):
    o=[s(.56,1.92,.54,0,.03,0,"#241d18 r0.55",.012), b(.5,.05,.5,0,0,0,BLACK), b(.012,1.86,.02,-.262,.06,.274,"#8a8478 r0.35 m0.8"), b(.012,1.86,.02,.262,.06,.274,"#8a8478 r0.35 m0.8"), b(.56,.02,.55,0,1.95,0,WAL,.006)]
    def plate(y,h,mat): 
        return [b(.5,h,.016,0,y,.276,mat,.003)]+[cbox(.009,.009,.004,x,yy,.286,"#d8d2c4 r0.3 m0.8") for x in(-.236,.236) for yy in(y+.015,y+h-.015)]
    if kind==0:
        o+=plate(1.66,.22,"#c9bda0 r0.45 m0.3")+[cbox(.16,.12,.006,-.12,1.78,.286,"#0e0c0b r0.35",.003),cbox(.14,.1,.004,-.12,1.78,.291,"#ffd48a g0.9"),cbox(.16,.12,.006,.09,1.78,.286,"#0e0c0b r0.35",.003),cbox(.14,.1,.004,.09,1.78,.291,"#ffd48a g0.9"),
          cbox(.0025,.075,.002,-.13,1.775,.294,"#1a1208 r0.5",turn=[0,0,18]),cbox(.0025,.075,.002,.1,1.775,.294,"#1a1208 r0.5",turn=[0,0,-9])]
        o+=plate(1.42,.2,"#2a2622 r0.45")+[cyl(.05,.02,x,1.5,.293,"#c9b48a r0.3 m0.7",turn=[90,0,0]) for x in(-.17,-.06,.06,.17)]+[cbox(.01,.01,.004,x,1.58,.287,"#ffb04a g3" if i!=2 else "#3a2a14 r0.5") for i,x in enumerate((-.17,-.06,.06,.17))]
        o+=plate(1.17,.16,"#1f4a4c r0.5")+[cbox(.11,.075,.004,-.145,1.25,.287,"#0e0c0b r0.35",.003),cbox(.1,.065,.003,-.145,1.25,.2905,"#ffd48a g0.9"),cbox(.17,.04,.004,.145,1.25,.287,"#0e0c0b r0.35",.003)]
        o+=plate(.86,.28,"#c9bda0 r0.45 m0.3")+[cyl(.012,.012,-.19+.038*i,.88+.045*j,.29,"#c9a25a r0.3 m0.8" if (i*7+j*3)%4 else BLACK,turn=[90,0,0]) for i in range(11) for j in range(5)]
        o+=[tube([[-.152,.18,0],[-.12,.04,.09],[.0,.02,.09],[.038,.09,0]],.005,"#b8532a r0.6",0,.89,.29),tube([[.114,.135,0],[.1,.0,.07],[-.06,.02,.08],[-.076,.135,0]],.005,"#1f7a7c r0.6",0,.89,.29),tube([[.19,.0,0],[.17,-.08,.06],[.08,-.08,.06],[.076,.045,0]],.005,"#c9a03c r0.6",0,.93,.29)]
    else:
        o+=plate(1.38,.5,"#3a342e r0.4 m0.4")+[b(.1,.045,.04,0,1.4,.295,BLACK,.008)]+[cbox(.022,.016,.008,x,1.4,.288,c) for x,c in((-.2,"#8a2c18 g0.6"),(-.17,"#e4d8bc r0.5"),(-.14,"#e4d8bc r0.5"),(.17,"#e4d8bc r0.5"))]
        o+=plate(1.12,.22,"#c9bda0 r0.45 m0.3")+[cbox(.4,.05,.005,0,1.26,.288,"#0e0c0b r0.35",.003),cbox(.38,.034,.003,0,1.26,.2915,"#ffcf80 g1.0"),cbox(.003,.04,.003,.06,1.26,.294,"#c8391f r0.4")]+[cbox(.0016,.014,.002,-.18+.0225*i,1.268,.2935,"#241808 r0.6") for i in range(17)]+[cyl(.045,.022,x,1.15,.294,BLACK,turn=[90,0,0]) for x in(-.15,0,.15)]
        o+=plate(.86,.22,"#2a2622 r0.45")+[cbox(.03,.05,.012,-.18+.06*i,.97,.29,"#8a2c18 r0.5" if i==5 else "#e4d8bc r0.5",.004) for i in range(7)]+[cbox(.01,.01,.004,-.18+.06*i,1.03,.287,"#58e08a g2" if i in(0,1,3,4) else "#ff5030 g2" if i==5 else "#203024 r0.5") for i in range(7)]
    o+=plate(.5,.32,"#1d1a18 r0.6")+[b(.42,.008,.004,0,.53+i*.034,.286,"#0a0908 r0.8") for i in range(8)]
    o+=plate(.1,.36,"#1d1a18 r0.6")+[b(.36,.16,.02,0,.2,.29,"#2a2622 r0.5",.006), b(.2,.02,.03,0,.27,.305,"chrome",.008)]
    return o

# ---- cart shelf ----
cols=["#b8532a","#1f4a4c","#c9a03c","#54616a","#a8402c","#8a7a5c","#4a6a3c"]
shelf=[s(1.34,.05,.32,0,.79,0,WAL,.008), s(1.3,.79,.3,0,0,0,WAL,.01), b(.62,.66,.012,-.32,.07,.152,"#33231a r0.5",.004), b(.62,.66,.012,.32,.07,.152,"#33231a r0.5",.004), b(.014,.14,.02,-.05,.36,.165,BRASS,.004), b(.014,.14,.02,.05,.36,.165,BRASS,.004), b(1.24,.05,.27,0,0,0,BLACK),
 *[b(.02,.7,.2,x,1.2,-.05,WAL) for x in(-.65,.65)], *[b(1.3,.02,.2,0,1.2+j*.225,-.05,WAL) for j in range(4)], b(1.3,.7,.01,0,1.2,-.145,"#33231a r0.6")]
for j in range(3):
    n=0
    for i in range(33):
        if (i*13+j*7)%11==0 or (j==1 and 20<i<26): continue
        h=.13; x=-.615+i*.0385; lean=[0,0,-14] if j==1 and i==20 else None
        shelf+=[b(.033,h,.14,x,1.222+j*.225,-.05,"#e4dac0 r0.55",turn=lean)]
        shelf+=[b(.026,.085,.002,x,1.245+j*.225,.021,cols[(i//5+j*2)%7]+" r0.6",turn=lean)]

# ---- walls ----
def cushions():
    o=[b(1.16,1.36,.03,0,0,.015,WAL,.008)]
    for i in range(4):
        for j in range(5):
            c=BAF if (i+j)%2 else (TEAL if (i*3+j)%5 else ORG)
            o.append(b(.262,.248,.07 if (i+j)%2 else .05,-.4125+i*.275,.046+j*.257,.06,c,.022))
    return o
slats=[b(1.0,2.95,.02,0,.06,.01,"#1d1511 r0.8")]+[b(.05,2.95,.035,-.4583+i*.0833,.06,.035,WAL,.006) for i in range(12)]
board=[b(1.66,1.36,.03,0,.92,.0,WAL,.012), b(1.52,1.215,.012,0,.985,.02,"#efe4c8 r0.7 g0.28"),
 b(1.66,.06,.09,0,2.25,.03,WAL,.012), b(1.4,.012,.02,0,2.243,.062,"#ffd9a0 g3"), b(1.5,.13,.006,0,1.108,.0285,"#1a1511 r0.45",.002),
 b(.004,.8,.002,.33,1.27,.027,"#b8532a r0.6"), b(1.46,.004,.002,0,1.983,.027,"#b8532a r0.6"), b(1.66,.03,.07,0,.905,.03,WAL,.008), cyl(.012,.15,-.5,.94,.055,"#25356b r0.4",turn=[0,0,90]),
 *[b(1.44,.0022,.002,0,.98+.925-.041-.082*i,.0268,"#c9b48a r0.7") for i in range(8)], *[b(.052,.052,.002,-.17,.98+.925-.026-.082*i,.0272,"#c9b48a r0.7") for i in range(8)], *[b(.044,.044,.002,-.17,.98+.925-.022-.082*i,.0277,"#f6eed8 r0.7") for i in range(8)]]
clockb=[cyl(.42,.03,0,-.21+.195,.015,WAL,turn=[90,0,0]), cyl(.385,.01,0,-.005,.03,"#efe4c8 r0.6 g0.25",turn=[90,0,0])]
clockb+=[cbox(.012 if k%3==0 else .006,.03 if k%3==0 else .018,.002,.165*math.sin(math.tau*k/12),.165*math.cos(math.tau*k/12),.036,"#1c1611 r0.6",turn=[0,0,-30*k]) for k in range(12)]
onair=[b(.5,.2,.055,0,0,.028,WAL,.012), b(.43,.155,.01,0,.0225,.055,BRASS,.003)]
pendant=[lathe([[.035,.2],[.05,.19],[.075,.12],[.17,.0],[.162,.0],[.066,.115],[.03,.18]],0,1.92,0,"#b8532a r0.35"), sph(.08,.08,.08,0,1.94,0,"#ffdca0 g3"), cyl(.006,.98,0,2.12,0,BLACK), cyl(.1,.02,0,3.08,0,BRASS)]
side=[cyl(.46,.025,0,.46,0,WAL,solid=True), cyl(.04,.44,0,.02,0,BRASS), cyl(.3,.02,0,0,0,BRASS),
 lathe([[0,0],[.07,0],[.09,.03],[.075,.14],[.03,.2],[.016,.24],[0,.24]],-.02,.485,-.04,"#1f4a4c r0.25"), lathe([[.15,0],[.115,.2],[.112,.2],[.147,0]],-.02,.7,-.04,"#ffdfae r0.8 g1.1")]
rug=[cyl(2.1,.012,0,0,0,"#8a3c1e r0.95"), cyl(1.7,.014,0,0,0,"#e0cda2 r0.95"), cyl(1.3,.016,0,0,0,"#b8532a r0.95"), cyl(.8,.018,0,0,0,"#1f4a4c r0.95")]
mugb=[lathe([[0,0],[.036,0],[.04,.006],[.04,.095],[.036,.095],[.035,.01],[0,.01]],0,0,0,"#e8dcc0 r0.3"), b(.0815,.02,.0815,0,.045,0,"#b8532a r0.3",shape="cylinder"), tube([[.038,.075,0],[.066,.068,0],[.066,.032,0],[.038,.022,0]],.005,"#e8dcc0 r0.3"),
 *[b(.004,.0006,.014,-.07+.047*math.cos(a),0,.05+.047*math.sin(a),"#4a2a18 r0.8",turn=[0,-math.degrees(a),0]) for a in [math.tau*i/20 for i in range(17)]]]
hook=[b(.07,.1,.014,0,-.03,.007,WAL,.004), tube([[0,0,0],[0,-.012,.05],[0,.012,.075]],.005,BRASS,0,.012,.01)]

PROPS={
 "radio_desk":prop(desk,script="radio/control_desk"),
 "radio_console":prop(con,script="radio/desk"),
 "radio_turntable":prop(deck,script="radio/turntable"),
 "radio_cart_machine":prop(cart,script="radio/cart_machine"),
 "radio_air_mic":prop(mic,script="radio/air_mic"),
 "radio_guest_mic":prop(guest_mic,merge=True),
 "radio_operator_chair":prop(star(),script="radio/control_chair",seats=[{"at":[0,.53,0],"yaw":0,"size":[.62,1.1,.6]}]),
 "radio_guest_chair":prop(guest,seats=[{"at":[0,.5,0],"yaw":0,"size":[.64,1.0,.64]}]),
 "radio_control_couch":prop(couch,seats=[{"at":[x,.42,.03],"yaw":0,"size":[.6,.9,.76]} for x in(-.61,0,.61)]),
 "radio_rack":prop(rack(0),script="radio/control_rack"),
 "radio_rack_logger":prop(rack(1),script="radio/control_logger"),
 "radio_cart_shelf":prop(shelf,script="radio/control_carts"),
 "radio_cushions":prop(cushions()),
 "radio_control_slats":prop(slats),
 "radio_program_log":prop(board,script="radio/program_log"),
 "radio_studio_clock":prop(clockb,script="radio/control_clock"),
 "radio_on_air":prop(onair,script="radio/on_air_light",merge=True),
 "radio_pendant":prop(pendant),
 "radio_side_lamp":prop(side),
 "radio_talk_table":prop([cyl(.95,.035,0,.5,0,WAL,solid=True),cyl(.96,.012,0,.49,0,BRASS),lathe([[.2,0],[.19,.02],[.05,.06],[.035,.2],[.045,.44],[.12,.47]],0,0,0,WAL),hit(.4,.5,.4,0,0,0),
  lathe([[0,0],[.075,0],[.085,.03],[.075,.03],[.065,.01],[0,.01]],.2,.535,.18,"#b8532a r0.25"),lathe([[0,0],[.028,0],[.032,.1],[.029,.1],[.026,.006],[0,.006]],-.24,.535,.2,"#c8d8d4 r0.1"),lathe([[0,0],[.028,0],[.032,.1],[.029,.1],[.026,.006],[0,.006]],.05,.535,-.3,"#c8d8d4 r0.1")]),
 "radio_round_rug":prop(rug),
 "radio_mug":prop(mugb,script="radio/control_mug"),
 "radio_headphones":prop(hook,script="radio/control_headphones",merge=True),
}
D=.74
PLACES=[
 P("control_desk","radio_desk",-14.5,1.575,180),
 P("control_console","radio_console",-14.5,1.55,180,D),
 P("control_deck_a","radio_turntable",-12.86,.5,-90,D,deck="A",first="blue_hour_standing"),
 P("control_deck_b","radio_turntable",-16.14,.5,90,D,deck="B"),
 P("control_carts","radio_cart_machine",-15.98,1.5,136,D),
 P("control_mic","radio_air_mic",-13.62,1.6,180,D),
 P("control_guest_mic","radio_guest_mic",-15.3,1.88,20,D),
 P("control_mug","radio_mug",-13.05,1.35,150,D),
 P("control_chair","radio_operator_chair",-14.5,.3),
 P("control_guest_chair","radio_guest_chair",-14.6,2.8,176),
 P("control_couch","radio_control_couch",-19.4,-3.35,90),
 P("control_side_lamp","radio_side_lamp",-19.55,-2.05),
 P("control_rug","radio_round_rug",-17.75,-3.0),
 P("control_rack","radio_rack",-16.95,-4.62),
 P("control_logger","radio_rack_logger",-16.37,-4.62),
 P("control_cart_shelf","radio_cart_shelf",-10.1,-4.74),
 P("control_log","radio_program_log",-10.95,3.83,180),
 P("control_slats_log","radio_control_slats",-11.45,3.893,180,rep=(2,1,1.0,0)),
 P("control_slats_west","radio_control_slats",-19.3,3.893,180,rep=(3,1,.9,0)),
 P("control_slats_north","radio_control_slats",-15.0,-4.893),
 P("control_slats_east","radio_control_slats",-8.107,-1.45,-90),
 P("control_baffle_e1","radio_cushions",-8.107,-3.6,-90,.95),
 P("control_baffle_e2","radio_cushions",-8.107,.7,-90,.95),
 P("control_baffle_n","radio_cushions",-18.6,-4.893,0,1.1),
 P("control_baffle_w","radio_cushions",-19.84,-3.35,90,1.15),
 P("control_clock","radio_studio_clock",-14.5,3.893,180,2.66),
 P("control_on_air_window","radio_on_air",-13.55,3.893,180,2.55,glows=True),
 P("control_on_air_door","radio_on_air",-8.107,2.9,-90,2.25),
 P("control_pendant","radio_pendant",-16.14,.5,rep=(2,1,3.28,0)),
 P("control_headphones","radio_headphones",-12.83,-.31,180,.6),
 P("control_talk_rug","radio_round_rug",-10.3,-1.2,scale=1.25),
 P("control_talk_table","radio_talk_table",-10.3,-1.2),
 P("control_talk_chair_a","radio_guest_chair",-10.75,-2.25,24), P("control_talk_chair_b","radio_guest_chair",-9.15,-1.05,-98), P("control_talk_chair_c","radio_guest_chair",-11.1,-.35,137),
 P("control_talk_magazine","magazine_idle_hour",-10.42,-1.1,25,.537),
 P("control_plant","tall_plant",-8.75,-4.35), P("control_plant_w","tall_plant",-19.3,3.2,40),
 P("control_note_start","document",-15.35,1.24,172,.7485,text="radio_control/sign_on"),
 P("control_note_deck","document",-12.62,.02,-100,.742,text="radio_control/deck_b"),
 P("control_note_ring","document",-13.75,1.27,196,.745,text="radio_control/silence"),
 P("control_note_license","document",-8.17,-1.45,-90,1.55,text="radio_control/license",standing=True,fixed=True),
 P("control_note_couch","document",-19.42,-1.92,70,.486,text="radio_control/couch"),
]
W="#ffd9a8"
LIGHTS=[Lt("control_pendants",-16.14,.5,1.9,(.25,.25),1.5,5,W,panel=False,rep=(2,1,3.28,0)),
 Lt("control_east",-10.9,.6,3.05,(.35,.35),2.0,7,W), Lt("control_north",-16.8,-2.6,3.05,(.35,.35),1.8,7,W)]
def V(n,x,z,yaw,pitch,y=1.67): return {"name":f"radio_control_{n}","level":52,"at":[x,y,z],"yaw":yaw,"pitch":pitch}
def S(n,node,use=False): 
    o={"name":f"radio_control_{n}","level":52,"at":[0,0,0],"yaw":0,"pitch":0,"station":f"Generated/Props/{node}/Station"}
    if use:o["use"]=True
    return o
VIEWS=[V("1",-13,-4.3,195,-14),V("2",-8.9,2.6,75,-12),V("3",-14.5,-.2,180,-14,1.4),V("4",-17.6,3.2,-50,-12),V("5",-9.2,-3.8,115,-10),V("6",-13.5,-1.2,40,-8),V("7",-14.5,-.3,-90,-32),V("8",-11,-2.4,15,-6),
 S("desk","ControlConsole"),S("deck","ControlDeckA"),S("log","ControlLog"),V("carts",-15.3,.85,133,-24),V("logger",-16.4,-3.6,0,-2),S("mic","ControlMic",True)]
