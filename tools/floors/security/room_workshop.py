"""The camera workshop, the whole west wing of the third tier (level 49): the repair
bench opposite the door, old cameras and the paint corner to the north, electronics,
the test rig and the drill to the south."""
from base import *
GRN="#3f6b5c r0.45"; DGRN="#24423a r0.4"; TOPM="#8a6a44 r0.6"; STEEL="#9aa09c r0.4 m0.7"; CRM="#d8cfb4 r0.5"; BLK="#1a1c1b r0.45"; AMB="#e0a040 r0.45"; CARD="#b08a58 r0.9"; WHITE="#e8e4d4 r0.5"
W="security/workshop/"
def disc(d,t,x,y,z,mat): return cyl(d,t,x,y-t/2,z,mat,turn=[90,0,0])
def rod(d,l,x,y,z,mat): return cyl(d,l,x,y-l/2,z,mat,turn=[0,0,90]) # along x
def ring(r,t,x,y,z,mat,n=24): return tube([[r*cos(2*pi*i/n),r+r*sin(2*pi*i/n),0] for i in range(n+1)],t,mat,x,y-r,z,sides=6)
def bench(w,d=.74,drawers=()):
    o=[s(w,.05,d,0,.87,0,TOPM,.008),b(w,.03,.012,0,.88,d/2,STEEL),s(w-.1,.03,d-.16,0,.2,-.03,GRN),b(w-.1,.1,.03,0,.76,-d/2+.04,GRN)]
    o+=[s(.06,.87,.06,x,0,z,DGRN) for x in (-w/2+.05,w/2-.05) for z in (-d/2+.05,d/2-.05)]
    return o
def crate(w,h,d,x,y,z,mat=CARD,turn=None):
    return [b(w,h,d,x,y,z,mat,.006,turn=turn,solid=True),b(w*.5,h*.4,.004,x,y+h*.3,z+d/2+.001,"#e6dcbc r0.8")] if not turn else [b(w,h,d,x,y,z,mat,.006,turn=turn,solid=True)]
STOOL=[hit(.36,.6,.36,0,0,0),lathe([[0,0],[.17,0],[.18,.02],[.18,.045],[.15,.065],[0,.07]],0,.585,0,"#5a3a26 r0.5",28),cyl(.05,.58,0,.02,0,STEEL),ring(.0,.0,0,0,0,STEEL)][:3]
STOOL+=[tube([[0,.16,0],[.12*c,.1,.12*q],[.2*c,.0,.2*q]],.013,STEEL) for c,q in ((1,1),(1,-1),(-1,1),(-1,-1))]+[tube([[.15*cos(i*pi/12),0,.15*sin(i*pi/12)] for i in range(25)],.008,STEEL,0,.24,0,sides=6)]

BENCH=[*bench(2.3,.76),b(2.3,.95,.02,0,.92,-.36,"#c2a878 r0.95"),b(2.3,.035,.05,0,1.87,-.35,GRN),
 # the card on its easel, toward the camera
 b(.012,.25,.4,-.985,.96,-.02,"#dcd8c6 r0.8",turn=[0,-22,0]),b(.02,.3,.03,-1.0,.92,-.02,BLK),b(.12,.015,.34,-1.0,.92,-.02,BLK),
 disc(.0,.0,0,0,0,BLK),
 b(.24,.036,.11,-.22,.92,-.02,"security_iron",.006),b(.36,.022,.09,-.66,.921,.24,"#5a3a26 r0.5",.006),
 # the monitor
 s(.56,.36,.36,.5,.97,-.12,"#3a4a44 r0.45",.02),b(.62,.05,.4,.5,.92,-.12,BLK,.01),b(.5,.34,.02,.5,.98,.054,"#141a18 r0.4",.02),b(.44,.29,.004,.5,1.005,.063,"#0a0e0c r0.3"),
 *[b(.3,.004,.12,.5,1.331,-.2+i*.04,BLK) for i in range(3)],
 b(.44,.07,.17,.5,.92,.22,"#3a4a44 r0.45",.008),cyl(.07,.025,.86,.92,.2,"#8c3526 r0.5"),
 tube([[0,0,0],[.12,.02,-.05],[.3,.0,-.02],[.45,.04,-.1]],.006,BLK,-.04,.93,-.12),
 # tools on the board
 *[q for i in range(7) for q in (cyl(.02,.1,-1.02+i*.085,1.62,-.335,("#a5402c r0.4","#e0a040 r0.4","#3f6b5c r0.4")[i%3]),cyl(.007,.13,-1.02+i*.085,1.49,-.335,STEEL))],
 *[q for x in (-.3,-.14) for q in (tube([[-.03,0,0],[-.012,.12,0],[.008,.2,0]],.007,"#a5402c r0.4",x,1.45,-.335),tube([[.03,0,0],[.012,.12,0],[-.008,.2,0]],.007,"#a5402c r0.4",x,1.45,-.335),b(.02,.05,.012,x,1.64,-.335,STEEL))],
 ring(.1,.012,.08,1.6,-.33,BLK),ring(.09,.011,.32,1.62,-.33,"#e0a040 r0.6"),*[ring(.02+.008*i,.004,.56+i*.09,1.64,-.335,STEEL) for i in range(5)],
 # underneath
 *crate(.4,.3,.36,-.8,.23,0),*crate(.36,.22,.34,-.36,.23,0,"#7f8f84 r0.8"),*crate(.44,.34,.4,.2,.23,0),*crate(.3,.24,.32,.78,.23,0,"#a5604a r0.8")]
BENCH=[q for q in BENCH if q["size"][0]>.001]
SHELF=[s(1.72,.62,.34,0,0,0,GRN),b(1.76,.03,.36,0,.62,0,DGRN),*[b(1.72,.025,.32,0,.64+i*.42,0,TOPM) for i in range(1,3)],*[b(.03,1.5,.32,x,.62,0,DGRN) for x in (-.86,.86)],b(1.72,1.4,.01,0,.63,-.155,CRM),
 *[b(1.66,.034,.006,0,.623+i*.42,.162,"#e6dcbc r0.7") for i in range(3)],b(1.76,.18,.34,0,1.92,0,DGRN,.006),hit(1.72,1.5,.3,0,.62,-.02)]

# ---- 1931 to 1979. Each stands on its shelf at x, facing the room.
def models():
    o=[hit(6.0,2.3,.4,0,0,0),b(6.0,.86,.42,0,0,0,GRN),b(6.04,.06,.46,0,.86,0,DGRN,.006),b(6.0,1.74,.02,0,.9,-.2,CRM),b(6.04,.06,.46,0,1.66,0,DGRN,.006),b(6.04,.07,.46,0,2.52,0,DGRN,.006),*[b(.05,1.7,.42,x,.86,0,DGRN) for x in (-3.0,3.0)],
       *[b(1.1,.66,.012,(i-2)*1.18,.1,.212,"#35594d r0.5",.004) for i in range(5)]]
    X=[(i-2)*1.16 for i in range(5)]; hi,lo=1.72,.92
    BR="brass"; WD="#5a3520 r0.4"
    x=X[0] # 1931, wood and bellows
    o+=[b(.3,.3,.18,x,hi+.12,-.08,WD,.006),*[b(.24-.02*i,.24-.02*i,.03,x,hi+.15+.01*i,.03+i*.03,BLK) for i in range(4)],b(.2,.2,.03,x,hi+.17,.15,WD),disc(.11,.06,x,hi+.27,.19,BR),disc(.085,.01,x,hi+.27,.222,"#203a4c r0.1 m0.5"),b(.36,.03,.36,x,hi+.09,.03,WD),*[b(.03,.1,.03,x+a,hi,z,BR) for a in (-.15,.15) for z in (-.1,.16)]]
    x=X[1] # 1936, periscope
    o+=[cyl(.12,.05,x,hi,0,BLK),cyl(.07,.5,x,hi+.04,0,BR),b(.12,.13,.14,x,hi+.52,.01,BR,.01),disc(.09,.02,x,hi+.585,.085,"#203a4c r0.1 m0.5"),*[cyl(.085,.02,x,hi+.12+.14*i,0,BLK) for i in range(3)],b(.1,.09,.12,x,hi+.07,.05,BR,.01),disc(.05,.02,x,hi+.115,.115,BLK)]
    x=X[2] # 1941, porthole
    o+=[ring(.2,.03,x,hi+.28,.05,BR,32),disc(.4,.16,x,hi+.28,-.02,BR),disc(.33,.01,x,hi+.28,.066,"#18303c r0.08 m0.4"),disc(.12,.02,x,hi+.28,.076,BLK),*[disc(.03,.02,x+.2*cos(i*pi/4),hi+.28+.2*sin(i*pi/4),.085,BLK) for i in range(8)],b(.26,.08,.16,x,hi,-.02,WD)]
    x=X[3] # 1948, two eyes
    o+=[b(.4,.2,.24,x,hi+.12,-.03,"#5d6f68 r0.45",.03),*[q for a in (-.1,.1) for q in (disc(.13,.08,x+a,hi+.22,.12,BLK),disc(.1,.01,x+a,hi+.22,.163,"#203a4c r0.1 m0.5"),ring(.066,.006,x+a,hi+.22,.162,"chrome"))],cyl(.06,.12,x,hi,-.02,STEEL),cyl(.2,.02,x,hi,-.02,STEEL)]
    x=X[4] # 1954, turret
    o+=[b(.24,.28,.26,x,hi+.12,-.06,"#8f9c92 r0.45",.02),disc(.25,.03,x,hi+.26,.09,"chrome"),*[q for a,l in ((90,.06),(210,.12),(330,.17)) for q in (disc(.075,l,x+.075*cos(radians(a)),hi+.26+.075*sin(radians(a)),.1+l/2,BLK),disc(.055,.01,x+.075*cos(radians(a)),hi+.26+.075*sin(radians(a)),.103+l,"#203a4c r0.1 m0.5"))],cyl(.05,.12,x,hi,-.06,STEEL),cyl(.2,.02,x,hi,-.06,STEEL)]
    x=X[0] # 1959, rocket
    o+=[b(.18,.18,.34,x,lo+.2,-.02,"#c4553a r0.3",.07),b(.05,.02,.36,x,lo+.375,-.02,"chrome",.008),*[prism([[0,0],[.12,-.06],[.14,.02],[.0,.12]],.012,x+.07*q,lo+.25,-.1,"chrome",turn=[0,0 if q>0 else 180,0]) for q in (1,-1)],disc(.13,.05,x,lo+.29,.16,"chrome"),disc(.09,.02,x,lo+.29,.18,"#203a4c r0.1 m0.5"),cyl(.03,.2,x,lo+.02,0,"chrome"),cyl(.18,.02,x,lo,0,"chrome")]
    x=X[1] # 1963, box with a sunshade
    o+=[b(.18,.17,.34,x,lo+.18,-.02,"#b9b198 r0.5",.008),b(.24,.012,.42,x,lo+.37,.01,"#a09878 r0.5"),disc(.09,.06,x,lo+.26,.17,BLK),disc(.066,.01,x,lo+.26,.202,"#203a4c r0.1 m0.5"),b(.05,.18,.08,x,lo,-.04,STEEL),b(.16,.02,.16,x,lo,-.04,STEEL)]
    x=X[2] # 1968, a ball on a stalk
    o+=[sph(.3,.3,.3,x,lo+.24,0,"#e6e2d4 r0.25"),disc(.17,.05,x,lo+.39,.125,BLK),disc(.12,.02,x,lo+.39,.148,"#203a4c r0.1 m0.5"),lathe([[0,0],[.12,0],[.12,.012],[.03,.03],[.018,.1],[.018,.26],[0,.26]],x,lo,0,"#e6e2d4 r0.25")]
    x=X[3] # 1974, the standard one
    o+=[b(.14,.14,.32,x,lo+.2,-.02,"#8f9c92 r0.45",.01),disc(.08,.07,x,lo+.27,.17,BLK),disc(.06,.01,x,lo+.27,.206,"#203a4c r0.1 m0.5"),b(.04,.2,.05,x,lo,-.06,"security_iron"),b(.14,.02,.14,x,lo,-.06,"security_iron"),*[b(.144,.004,.14,x,lo+.22+.02*i,-.06,BLK) for i in range(4)]]
    x=X[4] # 1979, a dome on a scrap of ceiling
    o+=[b(.34,.02,.3,x,lo+.3,0,"#d9d6cc r0.7"),lathe([[.0,-.066],[.02,-.063],[.036,-.052],[.044,-.036],[.046,-.02],[.0,-.02]],x,lo+.3,.02,"#0b0d10 r0.12 m0.2"),lathe([[.044,-.021],[.056,-.021],[.062,-.012],[.062,0]],x,lo+.3,.02,"#d9d6cc r0.5"),*[b(.015,.3,.015,x+a,lo,-.12,STEEL) for a in (-.14,.14)]]
    return o
DRAWERS=[s(1.4,.76,.34,0,0,-.02,GRN),b(1.42,.03,.37,0,.7,-.01,DGRN),b(1.42,.05,.37,0,1.375,-.01,DGRN,.006),b(1.4,.66,.02,0,.72,-.18,DGRN),*[b(.012,.66,.33,-.7+i*.2333*1.0,.72,-.02,DGRN) for i in (0,6)],hit(1.4,.68,.28,0,.72,-.05),
 *crate(.34,.2,.26,-.42,1.42,-.03),*crate(.28,.14,.24,-.06,1.42,-.03,"#7f8f84 r0.8"),*[b(.62,.56,.012,x,.08,.152,"#35594d r0.5",.004) for x in (-.34,.34)],
 *[q for i in range(3) for q in (cyl(.1,.16,.26+i*.14,1.425,-.03,"#dfe9ea r0.08 a0.3"),cyl(.09,.07,.26+i*.14,1.43,-.03,("brass",STEEL,"#a5402c r0.5")[i]),cyl(.102,.02,.26+i*.14,1.585,-.03,BLK))]]
ELEC=[*bench(2.1),b(2.1,.5,.02,0,.92,-.35,DGRN),b(2.1,.03,.06,0,1.42,-.34,GRN),
 # oscilloscope at (-.55, .92, -.08)
 s(.46,.36,.42,-.55,.935,-.09,"#5d7f8a r0.45",.012),b(.44,.33,.012,-.55,.95,.122,"#c9cdbf r0.45",.006),b(.27,.222,.02,-.64,1.01,.121,BLK,.012),b(.16,.02,.02,-.55,1.3,.02,"chrome",.006),b(.17,.026,.004,-.64,.973,.1295,"#e6dcbc r0.7"),
 *[b(.04,.016,.04,x,.92,z,BLK) for x in (-.73,-.37) for z in (-.26,.08)],tube([[0,0,0],[.06,-.05,.08],[.2,-.06,.1],[.3,-.05,-.04],[.32,-.04,-.2]],.005,BLK,-.4,.985,.13),
 # iron's stand, sponge, practice board, solder
 b(.12,.012,.2,.12,.92,.05,BLK,.004),tube([[.022*cos(i*pi/5),.004*i,.022*sin(i*pi/5)] for i in range(24)],.003,STEEL,.12,.93,.0,sides=5),cyl(.07,.02,.22,.92,-.06,"#d9b04a r0.95"),
 b(.24,.006,.17,.42,.92,.1,"#2f5a44 r0.5"),*[b(.2,.001,.004,.42,.926,.1-.045+.045*i,"#c98a3a r0.4 m0.5") for i in range(3)],lathe([[.012,0],[.032,0],[.032,.006],[.016,.008],[.016,.04],[.032,.042],[.032,.048],[.012,.048]],.64,.92,.14,STEEL),
 # meter
 b(.2,.24,.16,.45,.92,-.2,"#8a5a3a r0.5",.012),b(.16,.1,.006,.45,1.03,-.12,"#efe6cc r0.5 g0.15"),b(.002,.07,.002,.44,1.04,-.115,"#a02018 r0.4",turn=[0,0,28]),*[disc(.03,.015,.4+i*.05,.97,-.113,BLK) for i in range(3)],
 # lamp
 cyl(.14,.02,.86,.92,-.16,"security_iron"),tube([[0,0,0],[0,.42,0],[-.05,.5,.03],[-.2,.5,.15]],.009,"brass",.86,.93,-.16),lathe([[.026,.09],[.07,.0],[.075,.0],[.03,.095],[0,.1]],.66,1.33,-.01,"#2f5a44 r0.3",24),
 *crate(.46,.3,.4,-.7,.23,0,"#7f8f84 r0.8"),*crate(.36,.36,.34,0,.23,0),*crate(.4,.24,.36,.66,.23,0)]
RIG=[*[{**q,"at":[rn(q["at"][0]+.3),q["at"][1],q["at"][2]]} for q in bench(1.3,.62)],
 s(.5,.08,.36,.3,.92,-.12,BLK,.01),s(.64,.44,.4,.3,1.0,-.12,"#3a4a44 r0.45",.02),b(.6,.4,.02,.3,1.015,.078,"#141a18 r0.4",.02),b(.54,.35,.004,.3,.985,.0875,"#0a0e0c r0.3"),
 b(.46,.035,.13,.3,.92,.2,"#c9cdbf r0.45",.008),cyl(.02,.04,.46,.95,.2,BLK),sph(.026,.026,.026,.46,.985,.2,"#8c3526 r0.35"),*[cyl(.022,.012,.12+.05*i,.953,.2,("#a03a2a r0.4","#e0a040 r0.4","#c9c2ae r0.4")[i]) for i in range(3)],
 lathe([[0,0],[.24,0],[.24,.03],[.06,.07],[.045,.12],[.045,1.42],[.06,1.44],[.06,1.47],[0,1.47]],-.95,0,0,"security_iron",28),hit(.44,.1,.44,-.95,0,0),hit(.1,1.4,.1,-.95,.1,0),ring(.046,.01,-.95,.9,0,"brass"),
 tube([[0,0,0],[.2,-.02,.05],[.5,.3,-.05],[.8,.85,-.2]],.007,BLK,-.9,.06,-.1),*crate(.4,.3,.36,.1,.23,0,"#7f8f84 r0.8"),*crate(.3,.36,.36,.56,.23,0)]
DRILL=[*bench(1.9),b(.3,.03,.4,-.42,.92,.0,"security_iron",.008),cyl(.08,.9,-.42,.94,-.14,STEEL),b(.3,.025,.26,-.42,1.02,.08,"security_iron",.006),cyl(.1,.08,-.42,.98,-.14,"security_iron"),
 s(.2,.24,.44,-.42,1.5,-.04,GRN,.03),b(.21,.03,.36,-.42,1.62,-.03,"brass",.004),b(.23,.09,.5,-.42,1.74,-.06,DGRN,.03),cyl(.15,.22,-.42,1.5,-.28,BLK),b(.12,.05,.004,-.42,1.54,.181,"#e6dcbc r0.6"),cyl(.03,.02,-.36,1.665,.17,"#a03a2a r0.4",turn=[90,0,0]),
 b(.16,.06,.24,.45,.92,.12,GRN,.01),b(.17,.1,.06,.45,.98,.19,GRN,.008),b(.16,.05,.006,.45,1.025,.222,STEEL),b(.1,.05,.16,.45,.98,.24,GRN,.008),
 b(.36,.06,.24,.02,.92,-.22,DGRN,.006),*[cyl(.004+.0016*i,.09,-.12+i*.035,.97,-.22,STEEL) for i in range(9)],*[b(.05,.02,.03,.78+.02*i,.92+.02*i,-.1+.03*i,STEEL) for i in range(3)],b(.3,.24,.016,.6,1.3,-.355,"#e0a040 r0.6"),
 *crate(.5,.3,.42,-.55,.23,0,"#a5604a r0.8"),*crate(.4,.26,.4,.1,.23,0),*crate(.36,.34,.4,.6,.23,0,"#7f8f84 r0.8")]
DUMMY=[b(1.4,1.1,.02,0,1.0,.01,"#c2a878 r0.95"),*[b(1.44,.03,.03,0,y,.012,DGRN) for y in (.98,2.09)],*[b(.03,1.12,.03,x,.98,.012,DGRN) for x in (-.71,.71)],*[b(.02,.02,.06,-.44+(i%3)*.44,1.6-(i//3)*.44,.04,STEEL) for i in range(6)],*[b(.16,.02,.006,-.44+(i%3)*.44,1.55-(i//3)*.44,.023,"#e6dcbc r0.7") for i in range(6)]]
PAINT=[*bench(1.76),b(1.76,1.1,.02,0,.92,-.35,CRM),b(1.76,.04,.06,0,2.02,-.34,GRN),b(.05,.7,.05,-.3,.92,-.3,"security_iron"),b(.04,.04,.26,-.3,1.56,-.18,"security_iron"),
 b(.66,.03,.1,.51,1.425,-.2,TOPM),b(.66,.03,.1,.51,1.225,-.2,TOPM),b(.78,.24,.01,.5,1.54,-.337,DGRN,.004),
 *[q for i in range(4) for q in (cyl(.09,.11,.42+i*.13,.92,-.1 if i%2 else .05,("#a5402c r0.5","#4f7a3c r0.5","#35517a r0.5","#e6dcbc r0.5")[i]),cyl(.094,.008,.42+i*.13,1.03,-.1 if i%2 else .05,STEEL))],
 b(.05,.012,.24,.36,.92,.24,"#5a3520 r0.5",turn=[0,50,0]),b(.05,.014,.08,.46,.92,.155,"#d8c9a0 r0.95",turn=[0,50,0]),
 *crate(.44,.3,.4,-.55,.23,0),*[cyl(.2,.24,.1+i*.24,.23,0,STEEL) for i in range(3)]]
TABLE=[s(2.0,.05,.9,0,.79,0,TOPM,.01),*[s(.07,.79,.07,x,0,z,DGRN) for x in (-.92,.92) for z in (-.38,.38)],b(1.8,.03,.7,0,.16,0,GRN)]
def loose(x,y,z,turn,col="#8f9c92 r0.45"): # a camera waiting its turn
    a=radians(turn); return [b(.13,.12,.27,x,y,z,col,.012,turn=[0,turn,0]),cyl(.07,.06,x+.16*sin(a),y+.03,z+.16*cos(a),BLK,turn=[90,turn,0])]
WAITING=[*TABLE,*loose(-.72,.84,.1,30),*loose(-.4,.84,-.14,-15,"#b9b198 r0.45"),*loose(-.08,.84,.16,70,"#4f6b60 r0.45"),*crate(.5,.3,.4,.55,.84,-.1),*loose(.5,1.14,-.1,10,"#6d7478 r0.45"),*crate(.5,.36,.5,-.5,.19,0),*crate(.44,.3,.5,.3,.19,0,"#7f8f84 r0.8")]
RACKS=[*[s(.05,2.1,.05,x,0,z,DGRN) for x in (-1.0,1.0) for z in (-.24,.24)],*[b(2.04,.03,.52,0,y,0,GRN,solid=True) for y in (.1,.72,1.34,2.0)],hit(2.0,2.0,.46,0,.05,0)]
for y,row in ((.13,((-.7,.5,.44,CARD),(-.1,.56,.38,"#7f8f84 r0.8"),(.6,.6,.5,CARD))),(.75,((-.66,.56,.34,"#a5604a r0.8"),(0,.5,.46,CARD),(.66,.46,.3,"#7f8f84 r0.8"))),(1.37,((-.7,.44,.36,CARD),(-.16,.46,.28,CARD),(.55,.66,.42,"#6d7478 r0.8")))):
    for x,w,h,m in row: RACKS+=[b(w,h,.42,x,y,0,m,.008),b(w*.5,h*.35,.004,x,y+h*.3,.211,"#e6dcbc r0.8")]
LINES=[b(.07,.003,l,x,.002,z,"#c8963a r0.7") for x,z,l in ((-1.1,0,8.6),(1.1,-6.1,7.4))]
CART=[s(.8,.04,.5,0,.78,0,GRN,.008),b(.8,.04,.5,0,.3,0,GRN,.008),*[s(.03,.78,.03,x,.08,z,STEEL) for x in (-.37,.37) for z in (-.22,.22)],*[q for x in (-.37,.37) for z in (-.22,.22) for q in (cyl(.09,.03,x-.015,.045,z,BLK,turn=[0,0,90]),)],b(.03,.03,.5,-.43,.9,0,STEEL,.01),
 *loose(-.14,.82,0,40,"#b9b198 r0.45"),*loose(.2,.82,.05,-60),*crate(.5,.26,.4,0,.34,0)]
CRATES=[*crate(.9,.7,.7,-.5,0,0),*crate(.8,.6,.66,.45,0,.02,"#7f8f84 r0.8"),*crate(.7,.5,.6,-.42,.7,-.02,"#a5604a r0.8"),*crate(.5,.36,.5,.4,.6,0),*crate(.36,.3,.4,-.5,1.2,0,"#7f8f84 r0.8")]
EXT=[hit(.18,.6,.18,0,0,0),lathe([[0,0],[.07,0],[.075,.02],[.075,.38],[.055,.44],[.025,.47],[.025,.5],[0,.5]],0,0,0,"#a82a1c r0.3",24),b(.05,.05,.05,0,.5,0,"brass",.008),b(.03,.02,.16,0,.55,.03,BLK,.006),tube([[.02,.52,0],[.1,.48,0],[.115,.3,0],[.1,.12,0]],.011,BLK),b(.1,.12,.004,0,.2,.074,CRM)]
PROPS={
 "sec_workshop_bench":prop(BENCH,script=W+"repair_bench"),"sec_workshop_shelf":prop(SHELF,script=W+"repair_shelf"),"sec_workshop_models":prop(models(),script=W+"models"),
 "sec_workshop_drawers":prop(DRAWERS,script=W+"drawers"),"sec_workshop_electronics":prop(ELEC,script=W+"electronics"),"sec_workshop_rig":prop(RIG,script=W+"rig"),
 "sec_workshop_drill":prop(DRILL,script=W+"drill"),"sec_workshop_dummies":prop(DUMMY,script=W+"dummies"),"sec_workshop_paint":prop(PAINT,script=W+"paint"),
 "sec_workshop_waiting":prop(WAITING),"sec_workshop_racks":prop(RACKS),"sec_workshop_lines":prop(LINES),"sec_workshop_cart":prop(CART),"sec_workshop_extinguisher":prop(EXT),
 "sec_workshop_map":prop([b(1.45,1.75,.02,0,-.875,.012,DGRN,.006)],script=W+"map"),"sec_workshop_crates":prop(CRATES),
 "sec_workshop_stool":prop(STOOL,seats=[{"at":[0,.655,0],"yaw":0,"size":[.4,.75,.4]}]),
 "sec_workshop_print":prop([],script=W+"print"),"sec_workshop_sign":prop([],script=W+"sign")}
def out(i,along=0,off=.12): # On the far side of the cells' wall, facing away from the tower: side i, meters along it
    a=i*15; x,z=polar(BACK+off,a); return x-along*sin(radians(a)),z+along*cos(radians(a)),facing(a)+180
def doc(id,text,x,z,y,yaw=0,standing=False,fixed=False):
    st={"text":"security_workshop/"+text}
    if standing: st["standing"]=True
    if fixed: st["fixed"]=True
    return P("workshop_"+id,"document",x,z,yaw,y,**st)
WX=-19.85
PLACES=on(2,
 P("workshop_bench","sec_workshop_bench",WX+.38,0,90),P("workshop_shelf","sec_workshop_shelf",WX+.18,-2.35,90),P("workshop_models","sec_workshop_models",WX+.22,-6.7,90),
 P("workshop_dummies","sec_workshop_dummies",WX+.0,2.2,90),P("workshop_drawers","sec_workshop_drawers",WX+.2,3.8,90),
 P("workshop_electronics","sec_workshop_electronics",WX+.38,6.0,90),P("workshop_rig","sec_workshop_rig",WX+.45,9.6,90),
 P("workshop_paint","sec_workshop_paint",-17.4,-14.47),P("workshop_drill","sec_workshop_drill",-13.6,14.47,180),
 P("workshop_waiting","sec_workshop_waiting",-16.0,6.4,90),P("workshop_racks_a","sec_workshop_racks",-13.4,-14.57),P("workshop_racks_b","sec_workshop_racks",-11.1,-14.57),P("workshop_racks_c","sec_workshop_racks",-10.8,14.57,180),
 P("workshop_cart","sec_workshop_cart",-14.6,-10.9,55),P("workshop_lines","sec_workshop_lines",-17.1,0),
 P("workshop_stool_a","sec_workshop_stool",-18.75,.95,90),P("workshop_stool_b","sec_workshop_stool",-18.75,6.6,90),P("workshop_stool_c","sec_workshop_stool",-15.0,6.0,0),P("workshop_stool_d","sec_workshop_stool",-16.3,-13.7,0),
 P("workshop_extinguisher","sec_workshop_extinguisher",-14.78,-1.35,-90),P("workshop_bin","waste_bin",-18.9,-13.9),P("workshop_bin_b","waste_bin",-19.6,7.35),
 P("workshop_name","sec_workshop_sign",WX+.01,0,90,2.35,text="CAMERA REPAIR",width=1.7,height=.26,letters=.14),
 P("workshop_models_name","sec_workshop_sign",WX+.01,-6.7,90,2.82,text="EYES OF THE DEPARTMENT, 1931 - 1979",width=3.4,height=.24,letters=.12),
 P("workshop_paint_name","sec_workshop_sign",-17.4,-14.84,0,2.3,text="CEILINGS AND DOMES",width=1.5,height=.2,letters=.1),
 P("workshop_rig_name","sec_workshop_sign",WX+.01,9.4,90,2.3,ink="#1c2422",text="TEST RIG.  MIND THE ARM.",width=1.7,height=.2,letters=.1,plate="#e0a040 r0.45"),
 P("workshop_dummies_name","sec_workshop_sign",WX+.01,2.2,90,2.24,text="DUMMY CAMERAS. PLEASE BRING BACK.",width=1.4,height=.13,letters=.056),
 P("workshop_slogan","sec_workshop_sign",*out(12,1.3,.11)[:2],-90,1.95,text="SOMEBODY IS\nLOOKING\nAFTER YOU.",width=.9,height=.5,letters=.11),
 *[P(f"workshop_card_{i}","sec_workshop_print",-19.0+i*1.15,14.84,180,1.75,index=i,width=.96,height=.72,remark=r) for i,r in enumerate(("Card 1, the Star. It turns if you look too long. Stop looking.","Card 2, an empty room. The chair is on the right today.","Card 3, color. The department has one color camera. It is kept in a drawer.","Card 5. SOME BODY IS LOOKING AFTER YOU. The last line is very small."))],
 *[P(f"workshop_print_{i}","sec_workshop_print",*out(s_,0,.11)[:2],out(s_)[2],1.75,index=n,width=.8,height=.6) for i,(s_,n) in enumerate(((11,1),(13,0),(10,3)))],
 P("workshop_map","sec_workshop_map",*out(14,.2,.1)[:2],out(14)[2],1.8),P("workshop_crates","sec_workshop_crates",*out(9,.3,.52)[:2],out(9)[2]),P("workshop_crates_b","sec_workshop_crates",*out(15,.0,.52)[:2],out(15)[2]),
 doc("log","log",WX+.18,-.98,.921,84),doc("how","how",WX+.05,-.98,1.6,90,True,True),doc("memo","memo",-16.1,5.55,.841,70),doc("tubes","tubes",WX+.05,6.95,1.17,90,True,True),
 doc("paint_note","paint_note",-18.52,-14.82,1.5,0,True,True),doc("rig_note","rig_note",WX+.45,10.03,.971,90),doc("vise_note","vise_note",-14.2,14.76,1.42,180,True,True),
)
PLACES=[p for p in PLACES]
LIGHTS=on(2,Lt("workshop_bench_light",WX+.75,0,2.3,(.9,.08),.7,3.2,"#ffe2b8",panel=False),Lt("workshop_north_light",-12.0,-12.2,3.72,(1.2,.3),.8,5.5,"#ffeccc"),Lt("workshop_south_light",-12.0,12.2,3.72,(1.2,.3),.8,5.5,"#ffeccc"))
N="Generated/Props/Workshop"
VIEWS=[V("workshop_door",49,-14.9,0,90,-8),V("workshop_north",49,-15.6,-2.5,28,-8),V("workshop_models",49,-16.6,-6.7,90,-4),V("workshop_corner",49,-15.0,-9.5,20,-8),V("workshop_south",49,-16.9,1.5,175,-8),
 V("workshop_rig",49,-17.2,8.6,115,-8),V("workshop_drill",49,-14.4,11.6,210,-10),V("workshop_back",49,-19.0,13.8,-30,-6),V("workshop_electronics",49,-18.4,5.2,120,-22),V("workshop_map",49,-16.2,-9.6,-52,-4),V("workshop_shelves",49,-17.6,-1.2,80,-6),V("workshop_drawers",49,-17.8,3.1,95,-8),
 V("workshop_use_bench",49,0,0,0,0,fov=56,station=N+"Bench/Station",use=True),V("workshop_use_rig",49,0,0,0,0,fov=40,station=N+"Rig/Station",use=True),V("workshop_use_paint",49,0,0,0,0,fov=54,station=N+"Paint/Station",use=True)]
