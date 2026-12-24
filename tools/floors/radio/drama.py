from floor_kit import *
W="radio_walnut"; O="radio_orange"; T="radio_teal"; BR="#b08a42 r0.3 m0.9"; IN="#1a1614 r0.7"; CR="#efe4c8 r0.7"; ST="steel"; BK="metal_dark"
PROPS={}; PLACES=[]; LIGHTS=[]; VIEWS=[]
PX,PZ=4.0,-8.26 # The performer.
def face(x,z): return round(math.degrees(math.atan2(PX-x,PZ-z)),1)
def ring(r,wide,h): return [[r-wide,0],[r,0],[r,h],[r-wide,h],[r-wide,0]]
def polar(deg,r): return PX+r*math.sin(math.radians(deg)),PZ-r*math.cos(math.radians(deg))
def around(id,kind,deg,r,**k):
    x,z=polar(deg,r); PLACES.append(P(id,kind,round(x,2),round(z,2),face(x,z),**k)); return x,z

# --- Thunder sheet
B=[]
for x in (-.55,.55):
    B+=[b(.07,2.06,.07,x,0.05,0,W,.012),b(.09,.05,.62,x,0,0,W,.015),tube([[x,.55,0],[x,.06,.27]],.016,BR),tube([[x,.55,0],[x,.06,-.27]],.016,BR),sph(.07,.07,.07,x,2.14,0,BR,12)]
B+=[b(1.24,.075,.08,0,2.035,0,W,.012),b(1.1,.05,.05,0,.1,0,W,.012)]
for x in (-.34,.34): B+=[tube([[x,2.04,0],[x,1.965,0]],.008,"#d8c8a0 r1"),b(.05,.045,.02,x,1.955,0,BR,.004)]
B+=[hit(.1,2.1,.4,-.55,0,0),hit(.1,2.1,.4,.55,0,0),hit(.95,1.5,.06,0,.45,-.03)]
PROPS["radio_foley_thunder"]=prop(B,script="radio/foley_thunder")

# --- Wind machine
B=[]
for x in (-.4,.4):
    B+=[tube([[x,.03,.3],[x,.68,0],[x,.03,-.3]],.024,W),b(.07,.05,.72,x,0,0,W,.014),b(.05,.045,.42,x,.26,0,W,.01),cyl(.09,.05,x,.635,0,BR,turn=[0,0,90])]
B+=[b(.8,.045,.05,0,.03,.3,W,.01),b(.8,.045,.05,0,.03,-.3,W,.01)]
A=[[p[0],p[1]] for p in arc(0,0,.318,-6,186,22)]; I=[[p[0],p[1]] for p in arc(0,0,.311,186,-6,22)]
low=min(p[1] for p in A+I); B.append(prism([[x,y-low] for x,y in A+I],.54,0,.66+low,0,"#d6c7a0 r1",turn=[0,90,0]))
B+=[b(.56,.03,.03,0,.61,.316,W,.008),b(.56,.03,.03,0,.61,-.316,W,.008)]
for x in (-.2,0,.2): B+=[tube([[x,.61,.32],[x,.3,.325],[x,.07,.31]],.006,"#d8c8a0 r1"),b(.03,.03,.03,x,.055,.3,BR,.005)]
B+=[hit(.9,.95,.6,0,0,0)]
PROPS["radio_foley_wind"]=prop(B,script="radio/foley_wind")

# --- Door to nowhere
B=[b(1.06,.17,.5,0,.05,0,W,.012),b(1.1,.03,.54,0,.205,0,"#2b211a r0.6",.008)]
for x in (-.46,.46):
    for z in (-.19,.19): B+=[cyl(.055,.03,x,0,z,IN,turn=[0,0,90])]
for x in (-.4,.4): B+=[b(.075,1.6,.13,x,.235,0,CR,.008),b(.045,1.6,.15,x*1.07,.235,0,CR,.008),tube([[x,1.2,-.05],[x,.24,-.22]],.013,BR)]
B+=[b(.95,.08,.13,0,1.785,0,CR,.008),b(1.02,.035,.17,0,1.86,0,CR,.01),b(.98,.02,.15,0,1.895,0,CR,.008),b(.7,.02,.12,0,.235,0,BR,.004)]
B+=[hit(1.08,.24,.52,0,0,0),hit(.09,1.7,.16,-.42,.2,0),hit(.09,1.7,.16,.42,.2,0),hit(.7,1.52,.03,0,.24,-.03)]
PROPS["radio_foley_door"]=prop(B,script="radio/foley_door")

# --- Prop table and what stands on it
B=[s(1.62,.045,.62,0,.765,0,W,.012),b(1.54,.006,.54,0,.808,0,T,.002),b(1.5,.1,.52,0,.665,0,W,.008)]
for x in (-.72,.72):
    for z in (-.23,.23): B.append(lathe([[.02,0],[.026,.02],[.018,.05],[.024,.3],[.034,.42],[.022,.46],[.034,.5],[.034,.67]],x,0,z,W,14))
for x in (-.38,.38): B+=[b(.6,.075,.012,x,.678,.262,"#5d3a24 r0.5",.004),sph(.026,.026,.026,x,.703,.278,BR,10)]
B+=[b(1.36,.03,.04,0,.16,0,W,.008),b(.04,.03,.42,-.72,.16,0,W,.008),b(.04,.03,.42,.72,.16,0,W,.008),hit(1.5,.7,.5,0,0,0)]
# Under it, a crate of spare noises.
B+=[b(.42,.2,.3,-.38,.19,0,"wood",.01),b(.38,.02,.26,-.38,.375,0,IN),cyl(.08,.22,-.48,.3,.03,ST,turn=[18,0,12]),lathe([[.005,.2],[.07,0],[.066,0],[0,.18]],-.3,.36,.02,BR,16),tube([[-.46,.38,-.06],[-.4,.47,-.02],[-.3,.45,-.08],[-.24,.38,-.04]],.012,"#b8532a r0.8")]
B+=[b(.3,.02,.22,.4,.19,0,"#d9c39a r0.9"),b(.28,.02,.2,.41,.21,.01,"#ece2c8 r0.9",turn=[0,8,0])]
PROPS["radio_prop_table"]=prop(B)
import random; dice=random.Random(52)
G=["#8a8378 r0.95","#6d665c r0.95","#a39a8a r0.95","#57514a r0.95"]
def stones(n,w,d,x,y,big=.03):
    return [sph(q:=dice.uniform(big*.6,big),q*.65,q*dice.uniform(.8,1.2),x+dice.uniform(-w/2,w/2),y,dice.uniform(-d/2,d/2),dice.choice(G),7) for _ in range(n)]
B=[b(.46,.012,.32,0,0,0,W,.004),b(.43,.016,.29,0,.01,0,"#6d665c r1")]
for z in (-.155,.155): B.append(b(.46,.04,.014,0,.004,z,W,.005))
for x in (-.225,.225): B.append(b(.014,.04,.3,x,.004,0,W,.005))
B+=stones(110,.4,.26,0,.018)
PROPS["radio_foley_coconuts"]=prop(B,script="radio/foley_coconuts")
gong=[[.004,.0],[.02,.0],[.045,-.004],[.052,-.02],[.05,-.021],[.042,-.008],[.018,-.004],[.004,-.004]]
gong=[[r,y+.021] for r,y in gong]
B=[b(.32,.022,.2,0,0,0,W,.008),b(.28,.22,.13,0,.022,-.01,W,.01),b(.31,.018,.16,0,.24,-.01,W,.006),b(.24,.17,.008,0,.05,.058,"#7a4c2e r0.4",.003)]
for x in (-.066,.066): B+=[lathe(gong,x,.155,.075,"#d0a850 r0.2 m0.95",22,turn=[90,0,0]),cyl(.014,.016,x,.158,.09,ST,turn=[90,0,0]),cyl(.03,.02,x,.155,.066,IN,turn=[90,0,0])]
B+=[b(.09,.03,.02,0,.084,.068,IN,.005),cyl(.03,.045,-.03,.03,.08,"#8a4a24 r0.5 m0.5",turn=[0,0,90]),cyl(.03,.045,.03,.03,.08,"#8a4a24 r0.5 m0.5",turn=[0,0,90]),b(.1,.018,.003,0,.215,.056,BR,.001)]
B+=[tube([[.14,.03,-.06],[.2,.008,-.05],[.24,.006,-.12],[.2,.006,-.2]],.004,IN)]
PROPS["radio_foley_phone"]=prop(B,script="radio/foley_phone")
B=[lathe([[0,0],[.19,0],[.2,.014],[.196,.016],[.185,.006],[0,.006]],0,0,0,"#a9a294 r0.25 m0.85",32),b(.12,.006,.09,.0,.007,.12,"#ece2c8 r1",.002,turn=[0,12,0])]
PROPS["radio_foley_glass"]=prop(B,script="radio/foley_glass")

# --- Shoes and three kinds of ground
B=[b(1.3,.05,.52,0,.42,0,W,.01),b(1.22,.06,.44,0,.36,0,W,.008),b(1.18,.03,.4,0,.1,0,W,.008)]
for x in (-.56,.56):
    for z in (-.18,.18): B.append(b(.055,.38,.055,x,0,z,W,.012))
for x in (-.62,-.2,.2,.62): B.append(b(.022,.045,.5,x,.462,0,BR if abs(x)<.3 else W,.005))
for z in (-.25,.25): B.append(b(1.26,.045,.018,0,.462,z,W,.005))
for i in range(5): B.append(b(.076,.03,.47,-.56+.08*i,.469,0,["wood","#8a5a36 r0.6"][i%2],.004))
B+=[b(.38,.02,.47,0,.468,0,"#57514a r1")]+stones(120,.35,.44,0,.482,.034)
B+=[b(.38,.028,.47,.41,.468,0,ST,.004)]
for i in range(5):
    for j in range(6): B.append(b(.034,.004,.011,.41-.14+.07*i,.4955,-.19+.075*j,ST,turn=[0,45 if (i+j)%2 else -45,0]))
for x,t in((-.41,0),(0,1),(.41,2)): B.append(b(.12,.032,.006,x,.375,.224,BR,.002))
B+=[b(.09,.05,.26,-.3,.13,0,"#1c1a18 r0.25",.02),b(.09,.05,.26,-.18,.13,.01,"#1c1a18 r0.25",.02,turn=[0,8,0]),b(.075,.09,.2,.22,.13,0,"#d8d0c0 r0.6",.03),b(.075,.09,.2,.33,.13,.02,"#d8d0c0 r0.6",.03,turn=[0,-12,0]),hit(1.3,.49,.52,0,0,0)]
PROPS["radio_foley_shoes"]=prop(B,script="radio/foley_shoes")

# --- Rain drum
B=[]
for z in (-.445,.445): B+=[b(.06,1.0,.035,0,.03,z,W,.01),b(.46,.045,.06,0,0,z,W,.014),b(.09,.09,.045,0,.925,z,BR,.012),tube([[-.19,.04,z],[0,.32,z],[.19,.04,z]],.013,BR)]
B+=[b(.05,.045,.88,0,.1,0,W,.01),hit(.5,.85,.95,0,0,0)]
PROPS["radio_foley_rain"]=prop(B,script="radio/foley_rain")

# --- Crash box
B=[b(.7,.05,.5,0,.235,0,W,.012),b(.66,.014,.46,0,.285,0,T,.004)]
for x in (-.28,.28): B+=[tube([[x,.24,0],[x*1.12,.02,.2]],.02,W),tube([[x,.24,0],[x*1.12,.02,-.2]],.02,W),b(.05,.035,.46,x*1.12,0,0,W,.01)]
B+=[b(.62,.03,.03,0,.12,0,W,.008),hit(.66,.3,.48,0,0,0)]
for x,z,w in((.42,.2,.05),(.45,-.05,.035),(-.44,.14,.04)): B.append(b(w,.004,w*.7,x,0,z,"#dfeeee r0.1 a0.5",turn=[0,x*90,0]))
PROPS["radio_foley_crash"]=prop(B,script="radio/foley_crash")

# --- Bass drum
B=[lathe([[.362,0],[.375,0],[.375,.32],[.362,.32],[.362,0]],0,.62-.16,0,"#a8431c r0.25 m0.3",40,turn=[90,0,0])]
for z in (-.165,.165): B.append(lathe(ring(.402,.03,.045),0,.62-.0225,z,W,40,turn=[90,0,0]))
B.append(cyl(.74,.006,0,.617,-.165,"#e9dcbc r0.8",turn=[90,0,0]))
for i in range(8):
    a=math.radians(22.5+45*i); x,y=.386*math.cos(a),.386*math.sin(a)
    B+=[b(.024,.06,.03,x,.62+y-.03,0,"chrome",.006,turn=[0,0,math.degrees(a)-90]),tube([[x,.62+y,-.17],[x,.62+y,.17]],.005,"chrome")]
B+=[tube([[-.34,.5,.1],[-.44,.02,.24]],.012,"chrome"),tube([[.34,.5,.1],[.44,.02,.24]],.012,"chrome"),b(.34,.07,.3,0,.18,0,W,.012),b(.5,.05,.36,0,0,0,W,.012),b(.08,.14,.2,0,.045,0,W,.01)]
B+=[b(.13,.012,.27,.12,.045,.45,ST,.004,turn=[12,0,0]),b(.18,.02,.34,.12,0,.42,BK,.006),b(.02,.1,.02,.06,.02,.34,ST,.004),b(.02,.1,.02,.18,.02,.34,ST,.004),cyl(.012,.14,.12,.093,.34,ST,turn=[0,0,90])]
B+=[hit(.8,1.0,.4,0,0,0)]
PROPS["radio_foley_heart"]=prop(B,script="radio/foley_heart")

# --- Bell tree and ship's bell
B=[lathe([[0,0],[.2,0],[.205,.02],[.17,.035],[.05,.05],[.03,.09],[0,.09]],-.02,0,0,W,28),cyl(.022,1.66,-.02,.06,0,BR)]
B+=[tube([[-.02,1.68,0],[-.02,1.74,0],[.03,1.765,0],[.17,1.765,0],[.2,1.74,0],[.2,1.5,0]],.01,BR),tube([[-.02,1.68,0],[-.02,1.74,0],[-.06,1.765,0],[-.13,1.765,0],[-.16,1.74,0],[-.16,.88,0]],.008,BR),tube([[-.02,.86,0],[-.16,.88,0]],.008,BR),sph(.04,.04,.04,-.02,1.755,0,BR,12)]
B+=[tube([[.02,1.0,.02],[.1,1.02,.05]],.007,BR),tube([[.1,1.02,.05],[.12,1.02,.06],[.13,.75,.06]],.005,W),sph(.03,.03,.03,.13,.735,.06,"#b8532a r0.9",10),hit(.3,.5,.3,-.02,0,0)]
PROPS["radio_foley_bells"]=prop(B,script="radio/foley_bells")

# --- Elevator box
B=[b(.84,.05,.48,0,0,0,"#2b211a r0.5",.01),b(.8,.26,.44,0,.05,0,W,.01),b(.13,.66,.44,-.335,.31,0,W,.006),b(.13,.66,.44,.335,.31,0,W,.006),b(.8,.35,.44,0,.97,0,W,.01),b(.86,.035,.5,0,1.31,0,"#2b211a r0.5",.012)]
B+=[b(.56,.66,.02,0,.31,-.2,"#4a3022 r0.6"),b(.56,.02,.4,0,.305,0,"#7a2f18 r0.95"),b(.3,.006,.2,0,.325,0,BR,.002)]
for i in range(7): B.append(b(.06,.62,.012,-.24+.08*i,.33,-.186,W,.005))
B+=[cyl(.13,.02,0,.945,0,BR),sph(.09,.07,.09,0,.895,0,"#ffd9a0 g2.2",14)]
for x in (-.274,.274): B.append(b(.016,.64,.03,x,.32,.224,BR,.004))
for y in (.312,.95): B.append(b(.56,.016,.03,0,y,.224,BR,.004))
half=arc(0,0,.19,-8,188,28); lo=min(p[1] for p in half); B+=[prism([[x,y-lo] for x,y in half],.008,0,1.1+lo,.222,BR)]
half=arc(0,0,.18,-7,187,28); lo=min(p[1] for p in half); B+=[prism([[x,y-lo] for x,y in half],.012,0,1.1+lo,.223,CR)]
B+=[b(.04,.2,.13,.415,.76,.05,BK,.01),b(.02,.16,.02,.438,.78,.05,IN,.004),b(.26,.05,.006,0,.17,.222,BR,.002)]
for x in (-.36,.36): B+=[b(.02,.16,.05,x*1.12,.6,-.08,BK,.006)] if x<0 else []
B+=[hit(.84,1.33,.46,0,0,-.01)]
PROPS["radio_foley_lift"]=prop(B,script="radio/foley_lift")

# --- Microphones, cue light, music stand
body=[[-.034,0],[.034,0],[.062,.045],[.062,.21],[.034,.255],[-.034,.255],[-.062,.21],[-.062,.045]]
B=[lathe([[0,0],[.165,0],[.17,.012],[.165,.03],[.13,.042],[0,.042]],0,0,0,W,32),lathe([[0,0],[.06,0],[.055,.014],[.02,.03],[.014,.06],[0,.06]],0,.04,0,BR),cyl(.02,1.16,0,.08,0,"chrome"),cyl(.03,.05,0,.72,0,BR),
 lathe([[0,0],[.014,0],[.028,.03],[.028,.06],[0,.06]],0,1.225,0,"chrome",16),tube([[-.078,1.44,0],[-.078,1.33,0],[-.05,1.285,0],[0,1.275,0],[.05,1.285,0],[.078,1.33,0],[.078,1.44,0]],.007,"chrome")]
B+=[prism(body,.052,0,1.325,0,"#8d8478 r0.3 m0.85"),b(.135,.02,.072,0,1.4,0,"chrome",.006),b(.135,.012,.066,0,1.565,0,"chrome",.004)]
for i in range(9):
    w=.108 if i<7 else .108-.02*(i-6)
    B.append(b(w,.0075,.062,0,1.428+i*.0155,0,IN,.002))
for x in (-.018,.018): B.append(b(.003,.15,.066,x,1.42,0,"chrome"))
for x in (-.078,.078): B.append(cyl(.026,.02,x*1.02,1.43,0,BR,turn=[0,0,90]))
B+=[b(.05,.022,.004,0,1.355,.027,"#b8532a r0.3",.002),tube([[0,1.25,-.02],[.03,.9,-.03],[.02,.4,-.02],[.04,.06,-.03],[.12,.045,-.08],[.2,.006,-.16],[.3,.006,-.3]],.0045,IN),hit(.12,1.2,.12,0,0,0)]
PROPS["radio_drama_mic"]=prop(B,script="radio/drama_mic")
B=[lathe([[0,0],[.12,0],[.122,.014],[.04,.03],[.014,.05],[0,.05]],0,0,0,W),cyl(.018,1.36,0,.04,0,BR),b(.11,.235,.07,0,1.395,0,IN,.012),b(.12,.016,.08,0,1.385,0,BR,.004),b(.12,.016,.08,0,1.625,0,BR,.004)]
for y in (1.59,1.5): B.append(b(.078,.008,.05,0,y,.055,BK,.003))
B+=[tube([[0,1.4,-.03],[.01,.9,-.02],[-.01,.4,-.02],[0,.05,-.03],[-.05,.006,-.12]],.004,IN)]
PROPS["radio_cue_light"]=prop(B,script="radio/cue_light")
B=[lathe([[0,0],[.2,0],[.205,.018],[.17,.034],[.05,.05],[.026,.1],[0,.1]],0,0,-.02,W,32),cyl(.036,.72,0,.08,-.02,BR),cyl(.024,.5,0,.72,-.02,BR),cyl(.05,.05,0,.78,-.02,W),sph(.03,.03,.03,.035,.79,-.02,BR,10)]
B+=[b(.67,.48,.016,0,.985,.004,W,.006,turn=[-43,0,0]),b(.67,.02,.06,0,1.045,.19,W,.006,turn=[-43,0,0]),b(.16,.1,.03,0,1.17,-.02,BK,.008,turn=[-43,0,0])]
B+=[b(.34,.022,.05,0,1.405,-.125,BR,.01),b(.3,.008,.03,0,1.4,-.115,"#ffd08a g2.5"),tube([[-.1,1.38,-.17],[-.1,1.42,-.14]],.006,BR),tube([[.1,1.38,-.17],[.1,1.42,-.14]],.006,BR),hit(.36,1.0,.2,0,0,-.03)]
PROPS["radio_drama_stand"]=prop(B,script="radio/drama_stage")

# --- The stage: rug, tape marks, lanterns
B=[cyl(d,h,0,0,0,m) for d,h,m in ((5.0,.006,"#5a3422 r1"),(4.8,.008,O),(4.2,.010,"#d8c49a r1"),(3.95,.012,T),(3.1,.014,"#d8c49a r1"),(2.95,.016,O),(1.7,.018,"#5a3422 r1"))]
for deg in (-50,-17,17,50):
    x,z=1.75*math.sin(math.radians(deg)),-1.75*math.cos(math.radians(deg)); k=1.27; x,z=x*k,z*k
    for t in (45,-45): B.append(b(.2,.002,.03,x,.0145,z,"#f2ead6 r0.8",turn=[0,-deg+t,0]))
PROPS["radio_drama_rug"]=prop(B)
B=[cyl(.045,6.4,0,-3.2,0,BK,turn=[0,0,90])]
for x in (-3,-1,1,3): B.append(cyl(.016,.33,x,.0,0,BK))
for i,x in enumerate((-2.6,-1.3,0,1.3,2.6)):
    t=[-24,0,-x*9]
    B+=[b(.05,.07,.06,x,-.05,0,BK,.01),b(.24,.014,.03,x,-.075,0,BK,.004),b(.014,.17,.03,x-.115,-.23,0,BK,.004),b(.014,.17,.03,x+.115,-.23,0,BK,.004),
        cyl(.18,.24,x,-.36,0,"#2a2622 r0.45",turn=t),cyl(.2,.03,x,-.37,.05,"#2a2622 r0.45",turn=t),cyl(.15,.012,x,-.375,.053,"#ffdca6 g1.6",turn=t),b(.05,.05,.05,x,-.13,-.04,BK,.01)]
    B+=[b(.17,.002,.1,x,-.4,.17,"#2a2622 r0.6",turn=[-50,0,0]),b(.17,.002,.1,x,-.44,-.05,"#2a2622 r0.6",turn=[60,0,0])]
B.append(tube([[-3.1,.02,.03],[-1.8,-.015,.035],[-.6,.02,.03],[.7,-.015,.035],[2,.02,.03],[3.1,.3,.03]],.008,IN))
PROPS["radio_drama_lanterns"]=prop(B)

# --- Curtains
def rod(w,h): return [cyl(.035,w+.36,0,h+.02-(w+.36)/2,0,BR,turn=[0,0,90])]+[sph(.07,.07,.07,x*(w/2+.18),h-.015,0,BR,12) for x in (-1,1)]+[b(.03,.05,.14,x*(w/2-.4),h+.0,-.06,BR,.006) for x in (-1,0,1)]
PROPS["radio_window_curtain"]=prop(rod(7.5,2.92),script="radio/drama_curtain")
B=[]
for x in (-4.05,4.05): B+=[b(.2,2.86,.2,x,0,.02,W,.02),b(.27,.16,.27,x,0,.02,W,.02),b(.27,.08,.27,x,2.68,.02,W,.02),b(.03,2.3,.012,x,.25,.125,BR,.004),hit(.2,2.8,.2,x,0,.02)]
B+=[b(8.5,.2,.24,0,2.84,.02,W,.02),b(8.3,.03,.26,0,2.82,.02,BR,.008),b(8.6,.04,.32,0,3.04,.02,W,.015)]
B+=[lathe([[0,0],[.16,0],[.17,.02],[.14,.04],[0,.045]],0,2.78,.15,BR,28,turn=[90,0,0]),b(.05,.2,.02,0,2.74,.175,"#b8532a r0.35",.01),b(.2,.05,.02,0,2.815,.175,"#b8532a r0.35",.01)]
PROPS["radio_grand_curtain"]=prop(B,script="radio/drama_curtain")

# --- Eight seats
B=[b(4.62,.035,.1,0,0,-.1,BK,.01)]
for i in range(9):
    x=(i-4)*.56
    B+=[b(.045,.6,.34,x,.02,-.06,BK,.015),b(.062,.035,.38,x,.615,-.04,W,.015),b(.052,.2,.02,x,.36,.115,BR,.006)]
for i in range(8):
    x=(i-3.5)*.56
    B+=[b(.49,.56,.03,x,.42,-.305,W,.014,turn=[-9,0,0]),b(.47,.52,.09,x,.44,-.262,O,.04,turn=[-9,0,0]),b(.4,.03,.02,x,.93,-.312,W,.008,turn=[-9,0,0]),cyl(.03,.004,x,.955,-.283,BR,turn=[81,0,0])]
    for y in (.56,.8): B.append(sph(.02,.02,.012,x,y,-.216-(y-.6)*.16,"#8c3a18 r0.8",8))
B+=[hit(4.6,.55,.12,0,.4,-.3),hit(4.6,.36,.3,0,0,-.1)]
PROPS["radio_drama_seats"]=prop(B,script="radio/drama_seats",seats=[{"at":[rn((i-3.5)*.56),.465,.06],"size":[.5,.95,.46]} for i in range(8)])

# --- APPLAUSE sign (its origin is its middle), director's desk and stool
B=[b(1.48,.42,.11,0,-.21,0,W,.02),b(1.38,.33,.01,0,-.165,.055,BR,.004),b(1.34,.3,.012,0,-.15,.057,IN,.004)]
for x in (-.55,.55): B+=[cyl(.018,.7,x,.2,0,BR),lathe([[0,0],[.05,0],[.045,.012],[0,.014]],x,.2,0,BR,14)]
for i in range(15): B+=[sph(.026,.026,.026,-.665+.095*i,y,.066,"#ffc070 g0.9",8) for y in (.155,-.181)]
PROPS["radio_drama_applause"]=prop(B,script="radio/drama_applause")
B=[b(.62,.06,.42,0,0,0,"#2b211a r0.5",.012),b(.54,.9,.3,0,.05,0,W,.012),b(.62,.022,.4,0,1.044,.02,W,.008,turn=[18.3,0,0]),b(.56,.006,.33,0,1.062,.02,"#241c18 r0.5",.002,turn=[18.3,0,0]),b(.5,.2,.26,0,.9,0,W,.01)]
for x in (-.18,0,.18): B.append(b(.13,.6,.012,x,.2,.15,"#5d3a24 r0.5",.005))
B+=[b(.46,.062,.014,0,.884,.158,IN,.004),b(.62,.03,.02,0,.985,.215,W,.006),hit(.6,1.05,.38,0,0,0)]
# A stopwatch on a hook, and a pencil on a string.
B+=[cyl(.055,.014,.315,.74,.02,BR,turn=[0,0,90]),cyl(.046,.003,.324,.7455,.02,CR,turn=[0,0,90]),cyl(.012,.018,.315,.79,.02,BR),tube([[.3,.86,.02],[.315,.85,.02],[.315,.81,.02]],.003,BR),tube([[-.29,.96,.12],[-.31,.8,.12],[-.3,.66,.13]],.002,CR),cyl(.008,.14,-.3,.53,.13,"#d99a3a r0.5",turn=[6,0,4])]
PROPS["radio_drama_desk"]=prop(B,script="radio/drama_desk")
B=[lathe([[0,0],[.17,0],[.19,.015],[.19,.04],[.17,.065],[.1,.075],[0,.077]],0,.62,0,O,28),lathe([[0,0],[.175,0],[.18,.02],[0,.02]],0,.602,0,W,28),lathe(ring(.165,.014,.018),0,.24,0,BR,28)]
for i in range(4):
    a=math.radians(45+90*i); c,q=math.cos(a),math.sin(a); B+=[tube([[.12*c,.61,.12*q],[.19*c,.0,.19*q]],.016,W),cyl(.04,.01,.19*c,0,.19*q,IN)]
B+=[tube([[-.13,.63,-.12],[-.15,.92,-.18]],.01,BR),tube([[.13,.63,-.12],[.15,.92,-.18]],.01,BR),b(.36,.1,.028,0,.87,-.185,W,.013,turn=[-8,0,0]),hit(.3,.62,.3,0,0,0)]
PROPS["radio_drama_stool"]=prop(B,seats=[{"at":[0,.69,0],"size":[.46,1.0,.46]}])

# --- Costumes
B=[]
for x in (-.72,.72): B+=[cyl(.03,1.66,x,.06,0,BR),b(.05,.04,.5,x,.05,0,BK,.012)]+[cyl(.05,.025,x,.0,z,IN,turn=[0,0,90]) for z in (-.21,.21)]+[sph(.045,.045,.045,x,1.71,0,BR,12)]
B+=[cyl(.028,1.44,0,1.62-.72+.014,0,BR,turn=[0,0,90]),b(1.4,.03,.05,0,.08,0,BK,.01),b(.44,.02,.34,.42,1.712,0,W,.008)]
for x in (.25,.6): B.append(tube([[x,1.64,0],[x,1.715,0]],.008,BR))
def garment(x,color,long,turn,trim=None,wide=.23,flare=.0):
    y=1.52; out=[[-.05,0],[.05,0],[wide,-.07],[wide+.05,-.34],[wide+.03,-.62],[wide-.03,-.62],[wide-.05,-.3],[wide-.06+flare,-long],[-wide+.06-flare,-long],[-wide+.05,-.3],[-wide+.03,-.62],[-wide-.03,-.62],[-wide-.05,-.34],[-wide,-.07]]
    r=[prism([[p,q+long] for p,q in out],.06,x,y-long,0,color,turn=[0,turn,0]),prism([[p*.9,(q+long)*.985] for p,q in out],.1,x,y-long+.01,0,color,turn=[0,turn,0]),tube([[x,1.52,0],[x,1.6,0],[x,1.66,.02],[x,1.65,-.02],[x,1.635,-.022]],.004,"chrome")]
    if trim:
        a=math.radians(turn)
        for s_ in (-1,1): r.append(b(.035,long*.8,.012,x+s_*.052*math.sin(a),y-long*.88,s_*.052*math.cos(a),trim,.004,turn=[0,turn,0]))
    return r
for g in ((-.58,"#a8794a r0.95",1.05,72,"#5a3a20 r0.8"),(-.43,"#23364a r0.95",1.2,80,BR,.2,.08),(-.28,"#7c2618 r0.9",.98,68,"#d9a84a r0.6"),(-.12,"#d8cdb4 r0.95",.8,84,None),(.05,"#2d5a52 r0.9",1.15,74,"#d8cdb4 r0.8",.21,.06),(.2,"#4a4440 r0.95",1.02,78,"#201c1a r0.8")): B+=garment(*g)
B+=[b(.09,.12,.25,-.4,.11,.0,"#2c1c12 r0.4",.03),b(.09,.12,.25,-.28,.11,.02,"#2c1c12 r0.4",.03),b(.4,.26,.3,.36,.11,0,"#8a5a36 r0.6",.02),b(.42,.03,.32,.36,.35,0,"#5a3420 r0.5",.01),b(.03,.27,.31,.25,.11,0,BR,.004),b(.03,.27,.31,.47,.11,0,BR,.004),hit(1.5,1.55,.4,0,0,0)]
PROPS["radio_drama_rack"]=prop(B,script="radio/drama_rack")

# --- Organ
B=[b(1.36,.06,.6,0,0,-.05,"#2b211a r0.5",.012),b(1.3,.7,.3,0,.05,-.16,W,.012),b(1.34,.035,.5,0,.735,.05,W,.01),b(1.0,.05,.17,0,.775,.045,W,.006)]
for x in (-.61,.61): B+=[b(.12,.43,.5,x,.76,.05,W,.02),b(.1,.7,.08,x,.05,.24,W,.015),b(.03,.32,.38,x*1.02,.82,.06,"#5d3a24 r0.45",.008)]
B+=[b(1.1,.36,.03,0,.86,-.03,"#5d3a24 r0.45",.005),b(1.1,.13,.02,0,1.01,.035,"#2b211a r0.5",.005,turn=[-20,0,0]),b(1.4,.04,.42,0,1.18,-.05,W,.014),b(.96,.014,.02,0,.758,.285,BR,.004)]
for x in (-.45,-.225,0,.225,.45): B.append(b(.19,.5,.012,x,.14,.0,"#5d3a24 r0.45",.006))
B+=[b(.7,.02,.09,0,1.22,.02,W,.006),b(.7,.26,.014,0,1.235,-.04,W,.006,turn=[-14,0,0]),b(.24,.23,.004,-.13,1.243,-.022,CR,turn=[-14,0,0]),b(.24,.23,.004,.13,1.243,-.022,CR,turn=[-14,0,0])]
for i in range(15):
    x=(i-7)*.084; h=.36+.34*(1-abs(i-7)/7)**.8 if i%2==0 else .3+.26*(1-abs(i-7)/7)
    B+=[lathe([[.008,0],[.03,.09],[.03,h],[.026,h],[.026,h-.02],[0,h-.02]],x,1.21,-.17,"#c9a050 r0.25 m0.9",14),b(.03,.014,.01,x,1.31,-.139,IN,.003)]
B+=[b(1.3,.04,.03,0,1.44,-.135,W,.008)]
for i in range(13): B.append(b(.045,.022,.34,(i-6)*.085,.07,.2,"wood" if i%7 not in (2,5) else IN,.006))
B+=[b(.12,.02,.2,-.06,.17,.0,BK,.005,turn=[30,0,0]),b(.12,.02,.2,.1,.17,.0,BK,.005,turn=[30,0,0]),hit(1.36,.76,.5,0,0,-.05),hit(1.36,.7,.3,0,.7,-.12)]
PROPS["radio_drama_organ"]=prop(B,script="radio/drama_organ")
B=[b(.9,.035,.34,0,.46,0,W,.012),b(.84,.05,.3,0,.49,0,O,.022)]
for x in (-.38,.38): B+=[b(.045,.46,.28,x,0,0,W,.014),b(.06,.03,.36,x,0,0,W,.01)]
B+=[b(.76,.05,.03,0,.2,0,W,.008),hit(.88,.46,.3,0,0,0)]
PROPS["radio_drama_bench"]=prop(B,seats=[{"at":[0,.54,0],"yaw":180,"size":[.8,1.0,.4]}])

# --- Walls: notices, posters, panels, side table
B=[b(1.52,.78,.022,0,-.39,0,W,.008),b(1.42,.68,.03,0,-.34,0,"#a87a4c r1",.004)]
for x in (-.74,.74): B.append(b(.05,.8,.045,x,-.4,.004,W,.012))
for y in (-.4,.35): B.append(b(1.52,.05,.045,0,y,.004,W,.012))
B+=[b(.34,.05,.012,0,.36,.024,BR,.004)]
PROPS["radio_drama_notices"]=prop(B,script="radio/drama_notices")
def frame(w,h): return [b(w+.02,h+.02,.012,0,-h/2-.01,-.012,IN)]+[b(.045,h+.09,.034,x*(w/2+.022),-h/2-.045,0,W,.01) for x in (-1,1)]+[b(w+.09,.045,.034,0,y,0,W,.01) for y in (h/2,-h/2-.045)]

Z=.0135
def flat(pts,mat,z=Z,x=0,y=0):
    lo=min(q[1] for q in pts); return prism([[a,c-lo] for a,c in pts],.001,x,y+lo,z,mat)
def bar(x0,y0,x1,y1,w,mat,z=Z):
    n=math.hypot(x1-x0,y1-y0); a,c=-(y1-y0)/n*w/2,(x1-x0)/n*w/2
    return flat([[x0+a,y0+c],[x1+a,y1+c],[x1-a,y1-c],[x0-a,y0-c]],mat,z)
def disc(x,y,q,mat,z=Z,a0=0,a1=360,n=28): return flat(arc(x,y,q,a0,a1,n) if a1-a0<360 else arc(x,y,q,0,360,n)[:-1],mat,z)
# The elevator's dial, with the hand past the end of it; a door ajar below.
E1="#e8843c r0.8"; E2="#f0dfb4 r0.8"; E3="#0d1b1e r0.8"
art=[disc(0,-.07,.17,E1,a0=0,a1=180),disc(0,-.07,.155,E3,Z+.001,0,180),bar(-.17,-.075,.17,-.075,.012,E1)]
art+=[bar(.125*math.cos(t),-.07+.125*math.sin(t),.145*math.cos(t),-.07+.145*math.sin(t),.006,E2,Z+.002) for t in [math.radians(172-13*i) for i in range(12)]]
art+=[bar(0,-.07,.132,-.055,.007,E1,Z+.003),disc(0,-.07,.013,E1,Z+.004),flat([[-.1,-.25],[.1,-.25],[.1,-.1],[-.1,-.1]],E1),flat([[-.09,-.25],[.09,-.25],[.09,-.11],[-.09,-.11]],E3,Z+.001),flat([[-.012,-.25],[.02,-.25],[.02,-.11],[-.012,-.11]],"#ffd58a r0.8 g0.5",Z+.002)]
PROPS["radio_poster_elevator"]=prop(frame(.6,.86)+art)
# An umbrella, and the hoofprints leading away.
U1="#1c3d40 r0.8"; U2="#fff2d8 r0.8"
top=arc(0,-.05,.19,0,180,28); scal=[]
for i in range(4): scal+=arc(-.19+.0475+.095*i,-.05,.0475,180,0,8)[1:]
art=[flat(top+scal[:-1],U1)]+[bar(0,.14,x,-.045,.004,U2,Z+.001) for x in (-.095,0,.095)]+[bar(0,.12,0,.17,.008,U1),bar(0,-.05,0,-.2,.01,U1)]
art+=[bar(*q,.01,U1) for q in ((0,-.2,.012,-.222),(.012,-.222,.034,-.226),(.034,-.226,.045,-.205))]
for x,y in ((-.2,-.25),(-.13,-.225),(.13,-.25),(.2,-.225)): art+=[disc(x,y,.02,U2,a0=-60,a1=240,n=12),disc(x,y,.01,"#c9622f r0.8",Z+.001,n=10)]
PROPS["radio_poster_halloway"]=prop(frame(.6,.86)+art)
# A lighthouse, most of it under the water, still lit.
S1="#1f4a4c r0.8"; S2="#b8532a r0.8"; S3="#e8b04a r0.8 g0.4"
art=[flat([[0,.06],[-.27,.135],[-.27,.02]],S3),flat([[0,.06],[.27,.135],[.27,.02]],S3),flat([[-.045,-.27],[.045,-.27],[.026,.03],[-.026,.03]],S2,Z+.001),flat([[-.022,.035],[.022,.035],[.022,.09],[-.022,.09]],"#fff0c0 r0.8 g0.8",Z+.002),flat([[-.03,.09],[.03,.09],[0,.125]],S1,Z+.002),bar(-.035,.033,.035,.033,.008,S1,Z+.003)]
for k,y in enumerate((-.06,-.12,-.18,-.24)):
    up=[[-.27+.54*i/36,y+.012*math.sin(i*1.05+k*1.7)] for i in range(37)]; dn=[[a,c-(.012+.008*k)] for a,c in reversed(up)]
    art.append(flat(up+dn,S1,Z+.003))
PROPS["radio_poster_lamp"]=prop(frame(.6,.86)+art)
# A canvas chair for an actor between scenes.
B=[b(.46,.012,.4,0,.465,0,O,.004),b(.5,.17,.014,0,.74,-.2,O,.005,turn=[-6,0,0])]
for x in (-.25,.25):
    B+=[b(.032,.035,.46,x,.45,0,W,.008),b(.032,.03,.44,x,0,0,W,.008),b(.032,.42,.032,x,.03,.19,W,.008),b(.032,.88,.032,x,.03,-.19,W,.008),b(.05,.022,.46,x,.66,0,W,.008),b(.032,.18,.032,x,.48,.19,W,.008)]
for z in (.17,-.15): B+=[tube([[-.24,.03,z],[.24,.45,z]],.012,W,sides=6),tube([[.24,.03,z+.02],[-.24,.45,z+.02]],.012,W,sides=6)]
B.append(hit(.5,.4,.36,0,0,0)); PROPS["radio_actor_chair"]=prop(B,seats=[{"at":[0,.48,.02],"size":[.5,.95,.46]}])
PROPS["radio_plaque_frame"]=prop(frame(.42,.42))
B=[b(1.2,1.7,.03,0,0,0,W,.01)]+[b(.36,1.6,.05,(i-1)*.385,.05,.025,"radio_baffle",.022) for i in range(3)]+[b(.012,1.62,.06,x,.04,.025,BR,.003) for x in (-.1925,.1925)]
PROPS["radio_drama_panel"]=prop(B)
B=[s(1.3,.035,.42,0,.72,0,W,.012),b(1.22,.1,.36,0,.62,0,W,.008),b(1.16,.022,.34,0,.22,0,W,.008)]
for x in (-.57,.57):
    for z in (-.15,.15): B.append(lathe([[.012,0],[.018,.02],[.026,.62],[.026,.72]],x,0,z,W,12))
B+=[b(.5,.07,.01,-.28,.634,.182,"#5d3a24 r0.5",.004),b(.5,.07,.01,.28,.634,.182,"#5d3a24 r0.5",.004),sph(.024,.024,.024,-.28,.657,.194,BR,10),sph(.024,.024,.024,.28,.657,.194,BR,10),hit(1.25,.7,.38,0,0,0)]
B+=[lathe([[0,0],[.05,0],[.052,.004],[.052,.026],[.049,.03],[0,.03]],.53,.755,.09,"#1f5558 r0.35 m0.4",22),lathe([[0,0],[.034,0],[.034,.001],[0,.001]],.53,.7852,.09,"#e8c878 r0.4",22)]
for i,(w,c) in enumerate(((.3,"#c9b48a r0.9"),(.29,"#e4d8bc r0.9"),(.3,"#b8a37a r0.9"),(.28,"#d8c8a0 r0.9"))): B.append(b(w,.03,.24,-.3,.242+.03*i,0,c,.003,turn=[0,(i*37)%11-5,0]))
B+=[b(.36,.16,.26,.3,.242,0,"#7a4c2e r0.6",.008),b(.37,.02,.27,.3,.402,0,"#5a3420 r0.6",.005)]
PROPS["radio_drama_side"]=prop(B)

# --- Places
Q=PLACES.append
Q(P("drama_rug","radio_drama_rug",PX,PZ))
Q(P("drama_stand","radio_drama_stand",PX,-8.9))
around("drama_cue","radio_cue_light",33,1.7)
for i,deg in enumerate((-50,-17,17,50)): around(f"drama_mic_{i+1}","radio_drama_mic",deg,1.75,number=i)
around("foley_wind","radio_foley_wind",-49,3.1); around("foley_rain","radio_foley_rain",-24,3.35); around("foley_crash","radio_foley_crash",24,3.25); around("foley_shoes","radio_foley_shoes",49,3.1)
Q(P("drama_table","radio_prop_table",PX,-11.3))
for id,x in (("coconuts",-.52),("phone",.02),("glass",.52)): Q(P("foley_"+id,"radio_foley_"+id,PX+x,-11.28,0,.815))
around("foley_thunder","radio_foley_thunder",-40,4.9); around("foley_bells","radio_foley_bells",-20,5.0); around("foley_lift","radio_foley_lift",0,4.95); around("foley_heart","radio_foley_heart",20,5.0); around("foley_door","radio_foley_door",40,4.9)
Q(P("drama_lanterns","radio_drama_lanterns",PX,-9.0,0,3.07))
Q(P("drama_curtain_west","radio_window_curtain",.05,-14.7,width=7.5,height=2.9))
Q(P("drama_curtain_east","radio_window_curtain",7.95,-14.7,width=7.5,height=2.9,starts_open=True))
Q(P("drama_grand_curtain","radio_grand_curtain",PX,-13.85,width=7.7,height=2.72,fabric=O,valance=.42,starts_open=True))
Q(P("drama_applause","radio_drama_applause",PX,-13.35,0,2.5))
Q(P("drama_seats","radio_drama_seats",PX,-5.62,180))
Q(P("drama_desk","radio_drama_desk",6.75,-7.75,-20)); Q(P("drama_stool","radio_drama_stool",7.55,-7.35,-120))
Q(P("drama_rack","radio_drama_rack",-2.5,-13.6,12))
Q(P("drama_organ","radio_drama_organ",11.35,-8.9,-90)); Q(P("drama_bench","radio_drama_bench",10.45,-8.9,-90))
Q(P("drama_notices","radio_drama_notices",-3.89,-10.6,90,1.62)); Q(P("drama_side","radio_drama_side",-3.66,-10.6,90))
for i,(x,t) in enumerate(((2.2,"elevator"),(4.0,"halloway"),(5.8,"lamp"))):
    Q(P(f"drama_frame_{i+1}","radio_poster_"+t,x,-5.1,180,1.72)); Q(P(f"drama_poster_{i+1}","document",x,-5.112,180,1.72,text="radio_drama/poster_"+t,standing=True,fixed=True))
Q(P("drama_rules_frame","radio_plaque_frame",-3.9,-6.1,90,1.55)); Q(P("drama_rules","document",-3.885,-6.1,90,1.55,text="radio_drama/house_rules",standing=True,fixed=True))
for i,(t,z,yaw) in enumerate((("call_sheet",-11.05,80),("script_elevator",-10.78,98),("script_halloway",-10.5,86),("effects_sheet",-10.22,94))): Q(P(f"drama_doc_{i+1}","document",-3.62,z,yaw,.757,text="radio_drama/"+t))
Q(P("drama_doc_5","document",10.98,-8.9+.0,-90,1.5,text="radio_drama/lozenges",standing=True))
for i,(x,z,yaw) in enumerate(((-3.9,-13.0,90),(-1.6,-5.1,180),(0,-5.1,180),(8.1,-5.1,180),(11.9,-6.4,-90),(11.9,-10.75,-90))): Q(P(f"drama_panel_{i+1}","radio_drama_panel",x,z,yaw,.75))
Q(P("drama_on_air","radio_on_air",10,-5.2,180,2.35))
for i,(x,z,yaw) in enumerate(((-1.7,-9.5,82),(-1.75,-10.5,97),(9.0,-11.5,-120),(9.4,-6.6,-60))): Q(P(f"drama_chair_{i+1}","radio_actor_chair",x,z,yaw))
w="#ffd9a8"
LIGHTS+=[Lt("drama_stage",4,-10.7,3.36,(1.8,.3),2.3,8,w),Lt("drama_house",4,-6.7,3.36,(1.6,.3),1.2,6.5,w),Lt("drama_west",-1.7,-10,3.36,(.3,1.2),1.6,6.5,w),Lt("drama_east",9.8,-9.6,3.36,(.3,1.2),1.6,6.5,w)]
def V(n,x,z,yaw,pitch=-6,**k): VIEWS.append({"name":"radio_drama_"+n,"level":52,"at":[x,1.67,z],"yaw":yaw,"pitch":pitch,**k})
V("1",3.9,-6.4,0,-8); V("2",-3.2,-7.4,-65,-6); V("3",.2,-9.2,-40,-14); V("4",7.6,-9.3,42,-14); V("5",4.9,-10.5,188,-6); V("6",7.2,-8.7,-88,-8); V("7",-.6,-10.4,82,-6)
VIEWS.append({"name":"radio_drama_station","level":52,"at":[0,0,0],"yaw":0,"pitch":0,"station":"Generated/Props/DramaStand/Station"})
V("8",4,-6.6,180,3)
