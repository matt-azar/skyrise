from floor_kit import *
import random
W="radio_walnut"; BR="#b08d57 r0.35 m0.9"; DK="#1c1a18 r0.4"; WP="#6b4227 r0.45"
PROPS={}

# Tall shelves. Rows start at .105 and are .375 apart; record_shelf.gd packs them.
q=[hit(2,2.42,.33,0,0,0),
   b(.03,2.4,.34,-.985,0,0,W),b(.03,2.4,.34,.985,0,0,W),b(.024,2.25,.31,0,.1,-.005,W),
   b(1.98,2.3,.012,0,.08,-.172,"#2c1c12 r0.8"),b(1.96,.08,.29,0,0,-.01,"#20150e r0.7"),
   b(2.02,.1,.37,0,2.355,0,W,.006),b(2.04,.022,.385,0,2.455,0,W,.006)]
for i in range(7): q.append(b(1.96,.024,.335,0,.081+i*.375,0,W))
for i in range(6):
    for x in (-.75,.25) if i==3 else (-.52,.48): 
        if i==3 and x==-.75: x=-.85
        q+=[b(.07,.018,.003,x,.084+i*.375,.169,BR),b(.058,.011,.003,x,.0875+i*.375,.1705,"#efe6d0 r0.8")]
PROPS["radio_library_shelf"]=prop(q,script="radio/record_shelf")

# The ladder and its rail.
import math
a=math.degrees(math.atan2(.45,2.35))
def lz(y): return .70-(y-.05)*.45/2.35
q=[hit(.46,2.2,.3,0,.02,.5)]
for x in (-.225,.225):
    q+=[b(.032,2.42,.07,x,.015,.475,WP,.006,turn=[-a,0,0]),
        cyl(.09,.026,x*1.13,.045-.013,.72,DK,turn=[0,0,90]),cyl(.03,.034,x*1.13,.045-.017,.72,BR,turn=[0,0,90]),
        b(.02,.05,.075,x*1.13,.07,.70,BR,.004),
        tube([[0,0,.05],[0,.05,.03],[0,.075,0],[0,.05,-.03],[0,.02,-.03]],.007,BR,x=x,y=2.33,z=.235)]
for i in range(8):
    y=.27+i*.275; z=lz(y)
    q+=[b(.44,.024,.105,0,y,z,WP,.005),b(.40,.004,.022,0,y+.022,z+.036,BR)]
q+=[tube([[-.24,0,0],[.24,0,0]],.009,BR,y=2.05,z=lz(2.05)+.07)]
PROPS["radio_library_ladder"]=prop(q,script="radio/library_ladder")
q=[tube([[-4,0,0],[4,0,0]],.013,BR,y=2.40,z=.235)]
for x in (-3.95,-2,0,2,3.95): q+=[b(.03,.06,.012,x,2.37,.19,BR,.003),b(.016,.016,.05,x,2.392,.212,BR)]
for x in (-3.98,3.98): q.append(sph(.045,.045,.045,x,2.378,.235,BR))
PROPS["radio_library_rail"]=prop(q)
PROPS["radio_library_tin"]=prop([b(.24,.13,.17,0,0,0,"#b8532a r0.35 m0.3",.012),b(.25,.022,.18,0,.125,0,"#e8dcc0 r0.35 m0.3",.008),
  b(.15,.06,.003,0,.035,.086,"#e8dcc0 r0.5"),b(.11,.012,.003,0,.06,.0875,"#1f4a4c r0.5"),b(.09,.009,.003,0,.045,.0875,"#1f4a4c r0.5")])

# A trough of the browser.
q=[hit(.5,.86,.62,0,0,0),
   b(.46,.08,.5,0,0,-.02,"#20150e r0.7"),
   b(.5,.6,.6,0,.08,0,W,.006),b(.5,.02,.62,0,.68,0,W),
   b(.5,.135,.022,0,.70,.299,W,.006),b(.5,.3,.022,0,.70,-.299,W,.006),
   b(.02,.02,.6,0,.0,0,"none")]
q.pop()
for x in (-.24,.24): q+=[prism([[-.3,0],[.3,0],[.3,.135],[-.28,.3],[-.3,.3]],.02,x,.70,0,W,turn=[0,-90,0])]
q+=[b(.38,.008,.56,0,.697,0,"#1f4a4c r0.95"),
    b(.42,.46,.006,0,.15,.301,"radio_orange"),b(.5,.02,.03,0,.835,.3,BR,.006),
    b(.012,.42,.012,-.19,.9,-.29,BR),b(.012,.42,.012,.19,.9,-.29,BR),
    b(.46,.085,.016,0,1.24,-.29,"#1f4a4c r0.5",.006),b(.47,.095,.01,0,1.235,-.294,BR,.004),
    b(.44,.02,.016,0,.16,.31,W),b(.44,.02,.016,0,.6,.31,W)]
PROPS["radio_library_bin"]=prop(q,script="radio/record_bin")

# The hi-fi.
q=[hit(1.3,.77,.44,0,0,0),b(1.3,.5,.44,0,.27,0,W,.012),
   b(1.26,.03,.4,0,.245,0,"#20150e r0.7"),b(.62,.145,.008,.29,.535,.2165,"#23201c r0.35",.003),
   b(.6,.004,.004,.29,.68,.221,BR),b(.6,.004,.004,.29,.535,.221,BR),
   b(.56,.42,.006,-.33,.31,.219,"radio_orange"),b(.58,.012,.012,-.33,.735,.22,BR),b(.58,.012,.012,-.33,.3,.22,BR)]
for x in (-.55,.55):
    for z in (-.15,.15): q.append(lathe([[.011,0],[.018,.25]],x,0,z,"#20150e r0.5",sides=12))
for i in range(7): q.append(b(.004,.42,.006,-.57+i*.08,.31,.2225,W))
q+=[b(.58,.21,.005,.29,.305,.2185,"#17110c r0.9")] # Open slots, with records in them.
rnd=random.Random(4); x=.015
while x<.555:
    w=rnd.uniform(.005,.011); q.append(b(w-.001,.195+rnd.uniform(-.004,.004),.004,x+w/2,.31,.2215,rnd.choice(["#e8dcc0 r0.8","#1f4a4c r0.8","#b8532a r0.8","#2a2521 r0.8","#6d1f2f r0.8","#d9a441 r0.8","#33506b r0.8","#8c5a3c r0.8"]))); x+=w
# The turntable's plinth, platter and arm rest.
q+=[b(.56,.026,.38,-.3,.77,0,"#2a2622 r0.45",.008),b(.555,.004,.375,-.3,.794,0,"#c9b48a r0.35 m0.7",.002),
    cyl(.316,.012,-.33,.796,0,"#8a8478 r0.3 m0.8"),cyl(.3,.003,-.33,.8045,0,"#1d1a18 r0.95"),cyl(.007,.02,-.33,.805,0,"chrome"),
    cyl(.066,.012,-.115,.797,-.12,"#1c1a18 r0.4"),b(.012,.02,.012,-.112,.797,.03,"#1c1a18 r0.4",.003)]
# The headphones, lying on their ear cups. A cord to the panel.
for x in (-.075,.075):
    q+=[lathe([[0,0],[.036,0],[.042,.008],[.042,.026],[.034,.036],[.0,.038]],.42+x,.77,.1,"#c9b48a r0.4" if 0 else "#e8dcc0 r0.4"),
        lathe([[.02,0],[.043,0],[.046,.008],[.043,.016],[.02,.016]],.42+x,.768,.1,"#1d1a18 r0.9")]
q+=[tube([[.075*math.cos(math.radians(t)),.035+.0*t,-.105*math.sin(math.radians(t))] for t in range(0,181,15)],.009,"#1d1a18 r0.6",x=.42,y=.77,z=.095),
    tube([[-.075,.02,.03],[-.06,.008,.09],[-.02,.006,.115],[.0,-.02,.128],[.0,-.1,.13],[.015,-.16,.127]],.003,DK,x=.42,y=.77,z=.1),
    cyl(.014,.02,.435,.6,.222,BR,turn=[90,0,0]),
    b(.32,.006,.03,.36,.77,-.17,W),b(.32,.05,.01,.36,.77,-.205,W)]
PROPS["radio_library_hifi"]=prop(q,script="radio/listening_booth")

# The lounge chair: a walnut shell on a swivel foot with loose orange cushions.
def hull(x,w): return None
q=[hit(.76,.4,.7,0,0,0),hit(.76,.5,.16,0,.4,-.32),
   lathe([[0,0],[.3,0],[.3,.012],[.06,.035],[.03,.06],[.03,.2],[.09,.22],[0,.22]],0,0,0,"#8a8478 r0.3 m0.85"),
   b(.72,.05,.66,0,.215,.01,W,.02),b(.6,.15,.6,0,.255,.03,"radio_orange",.055),
   b(.62,.56,.05,0,.33,-.335,W,.02,turn=[-13,0,0]),b(.58,.52,.14,0,.36,-.265,"radio_orange",.055,turn=[-13,0,0]),
   b(.5,.15,.11,0,.76,-.32,"radio_orange",.045,turn=[-13,0,0])]
for x in (-.35,.35): q+=[b(.05,.32,.6,x,.23,0,W,.018),b(.08,.045,.5,x,.535,.02,"radio_orange",.02)]
for x in (-.15,.15):
    for y in (.5,.66): q.append(cyl(.02,.01,x,y,-.195-(y-.5)*.22,"#8c3c1c r0.8",turn=[77,0,0]))
PROPS["radio_library_lounge"]=prop(q,seats=[{"at":[0,.41,.05],"yaw":0,"size":[.78,.95,.74]}])
PROPS["radio_library_table"]=prop([hit(.6,.4,.6,0,0,0),lathe([[0,0],[.2,0],[.2,.012],[.035,.05],[.028,.09],[.028,.34],[.12,.38],[0,.38]],0,0,0,"#8a8478 r0.3 m0.85"),
   lathe([[0,0],[.37,0],[.385,.012],[.38,.03],[.36,.032],[0,.032]],0,.38,0,W,sides=48),
   lathe([[0,0],[.05,0],[.062,.02],[.068,.03],[.06,.03],[.045,.012],[0,.01]],.2,.412,-.17,"#1f4a4c r0.25"), # A dish, a mug.
   lathe([[0,0],[.034,0],[.038,.01],[.038,.09],[.034,.09],[.032,.012],[0,.012]],-.23,.412,.13,"#b8532a r0.3"),
   tube([[.034,.075,0],[.062,.07,0],[.066,.04,0],[.036,.022,0]],.005,"#b8532a r0.3",x=-.23,y=.412,z=.13)])
PROPS["radio_library_rug"]=prop([b(3.3,.012,2.9,0,0,0,"#b8532a r0.95",.005),b(3.0,.012,2.6,0,.002,0,"#e8dcc0 r0.95",.005),b(2.8,.012,2.4,0,.004,0,"#1f4a4c r0.95",.005),
   b(2.4,.012,2.0,0,.006,0,"#6b3a24 r0.95",.005),b(2.1,.012,1.7,0,.008,0,"#d08a45 r0.95",.005),b(1.9,.012,1.5,0,.01,0,"#5a3020 r0.95",.005)])

# The card catalog. library_catalog.gd makes its twelve drawers.
q=[hit(1.12,1.24,.46,0,0,0),b(1.12,.6,.44,0,.64,0,W,.008),b(1.16,.03,.5,0,1.235,.0,W,.01),b(1.08,.02,.42,0,.62,0,"#20150e r0.7"),
   b(1.04,.51,.006,0,.695,.2185,"#1c120b r0.9"),b(1.1,.03,.4,0,.16,0,W,.006)]
for x in (-.51,.51):
    for z in (-.18,.18): q.append(b(.045,.64,.045,x,0,z,W,.006))
q+=[b(1.0,.06,.03,0,.57,.19,W,.006)]
for i,(w,c) in enumerate([(.3,"#1f4a4c r0.7"),(.28,"#b8532a r0.7"),(.29,"#d8c49a r0.7")]): q.append(b(w,.035,.2,-.25+.01*i,.19+.035*i,0,c,.004,turn=[0,4*i-4,0]))
PROPS["radio_library_catalog"]=prop(q,script="radio/library_catalog")

# The desk.
q=[hit(1.7,.76,.78,0,0,0),b(1.7,.04,.78,0,.72,0,W,.012),b(1.62,.6,.03,0,.12,.35,W,.006),
   b(.44,.58,.66,-.58,.14,-.02,W,.008),b(.44,.58,.66,.58,.14,-.02,W,.008),b(1.6,.1,.6,0,.04,0,"#20150e r0.7"),
   b(1.5,.4,.012,0,.2,.366,"radio_baffle",.004)]
for i in range(19): q.append(b(.016,.4,.014,-.72+i*.08,.2,.372,W,.004))
q+=[b(.52,.24,.02,.42,.42,.372,W,.006),b(.42,.036,.008,.42,.5,.384,"#0c0907 r0.95"),b(.44,.008,.02,.42,.492,.386,BR),b(.44,.008,.02,.42,.536,.386,BR),b(.3,.055,.005,.42,.558,.384,"#1f4a4c r0.5",.002)]
for x in (-.58,.58):
    for i in range(3): q+=[b(.4,.17,.014,x,.155+i*.185,-.352,WP,.005),b(.12,.014,.02,x,.25+i*.185,-.366,BR,.005)]
q+=[b(.66,.006,.46,.02,.76,0,"#1f4a4c r0.9",.002),b(.66,.004,.03,.02,.7655,-.215,"#6b4227 r0.6"),
    b(.24,.008,.3,-.56,.76,.07,DK,.003),b(.24,.03,.008,-.56,.76,-.08,DK),b(.008,.03,.3,-.68,.76,.07,DK),b(.008,.03,.3,-.44,.76,.07,DK),
    b(.1,.018,.075,.27,.766,-.15,DK,.004),b(.08,.004,.055,.27,.783,-.15,"#6d1f2f r0.95"), # The ink pad.
    lathe([[0,0],[.045,0],[.045,.012],[.04,.016],[.042,.022],[.036,.044],[.02,.056],[.004,.06],[.007,.068],[.0,.072]],-.12,.766,.26,"#d9b46a r0.2 m1"),
    b(.24,.055,.05,.62,.76,-.24,W,.006,turn=[0,180,0]),
    lathe([[0,0],[.036,0],[.04,.01],[.04,.095],[.036,.095],[.034,.012],[0,.012]],.14,.766,-.29,"#e8dcc0 r0.35")]
for i in range(4): q.append(cyl(.007,.15,.135+.008*i,.78,-.295+.006*(i%2),["#d9a441 r0.5","#b8532a r0.5","#1f4a4c r0.5","#1c1a18 r0.5"][i],turn=[6-i*5,0,-8+i*6]))
PROPS["radio_library_desk"]=prop(q,script="radio/library_desk")
OR="#b8532a r0.35"
PROPS["radio_library_desk_lamp"]=prop([lathe([[0,0],[.08,0],[.08,.01],[.02,.022],[.008,.03],[.008,.36],[0,.36]],0,0,0,BR),
  lathe([[.13,.27],[.125,.30],[.09,.365],[.03,.395],[0,.4]],0,0,0,OR,sides=32),lathe([[0,.392],[.085,.36],[.12,.298],[.126,.27]],0,0,0,"#f6e6c0 r0.6 g0.4",sides=32),
  sph(.018,.018,.018,0,.398,0,BR)],script="radio/library_lamp")
PROPS["radio_library_floor_lamp"]=prop([hit(.2,1.5,.2,0,0,0),lathe([[0,0],[.15,0],[.15,.018],[.03,.03],[.012,.05],[0,.05]],0,0,0,"#8a8478 r0.3 m0.85"),
  tube([[0,.04,0],[0,1.35,0],[.03,1.5,0],[.1,1.6,0],[.2,1.64,0],[.3,1.6,0],[.34,1.54,0]],.011,"#8a8478 r0.3 m0.85",sides=10),
  lathe([[.16,1.34],[.155,1.39],[.115,1.48],[.04,1.53],[0,1.54]],.34,0,0,OR,sides=32),lathe([[0,1.53],[.11,1.475],[.15,1.388],[.155,1.34]],.34,0,0,"#f6e6c0 r0.6 g0.4",sides=32)],script="radio/library_lamp")
def frame(w,h,mat,inner): return [b(w,h,.02,0,0,.008,"#20150e r0.6"),b(w-.05,h-.05,.004,0,.025,.019,inner),b(w,.025,.032,0,0,.014,mat,.005),b(w,.025,.032,0,h-.025,.014,mat,.005),b(.025,h,.032,-w/2+.0125,0,.014,mat,.005),b(.025,h,.032,w/2-.0125,0,.014,mat,.005)]
PROPS["radio_library_print"]=prop(frame(.62,.72,BR,"#efe6d0 r0.9"),script="radio/library_print")
PROPS["radio_library_gold"]=prop(frame(.46,.56,BR,"#1d1512 r0.9"),script="radio/library_print")

PROPS["radio_library_easel"]=prop([hit(.5,1.5,.36,0,0,-.02),b(.03,1.5,.03,-.2,0,0,WP,.006,turn=[-5,0,4]),b(.03,1.5,.03,.2,0,0,WP,.006,turn=[-5,0,-4]),b(.03,1.45,.03,0,0,-.17,WP,.006,turn=[8,0,0]),
  b(.5,.03,.07,0,.93,.045,WP,.006),b(.4,.025,.025,0,.4,.055,WP,.005),b(.44,.4,.01,0,.955,.005,"#1f4a4c r0.9",turn=[-5,0,0]),
  b(.46,.085,.03,0,1.4,-.02,"#2a1410 r0.4",.006),b(.47,.095,.02,0,1.395,-.028,BR,.004)],script="radio/library_easel")

PLACES=[]
def shelf(id,x,z,yaw,fill,**k): PLACES.append(P("library_"+id,"radio_library_shelf",x,z,yaw,fill=fill,**k))
for i,x in enumerate((9.9,11.9,13.9)): shelf(f"north_{i+1}",x,3.26,0,i,sign_text=["SPOKEN WORD","REFERENCE ONLY","WEATHER"][i])
for i,x in enumerate((11.2,13.2)):
    shelf(f"row_a_n{i+1}",x,5.42,180,(i+1)%3,sign_text=["EASY LISTENING","DIFFICULT LISTENING"][i]); shelf(f"row_a_s{i+1}",x,5.78,0,(i+2)%3,sign_text=["DANCE","DO NOT DANCE"][i])
    shelf(f"row_b_n{i+1}",x,7.52,180,(i+1)%3,sign_text=["ORGAN","MORE ORGAN"][i])
shelf("row_b_s1",11.2,7.88,0,0,gap=True,sign_text="SHELF 4"); shelf("row_b_s2",13.2,7.88,0,2,sign_text="SHELF 5")
for i in range(4): shelf(f"east_{i+1}",19.66,4.6+2*i,-90,i%3)
PLACES+=[P("library_ladder","radio_library_ladder",19.66,7.6,-90),P("library_rail","radio_library_rail",19.66,7.6,-90),P("library_tin","radio_library_tin",19.66,10.05,-83,2.477)]
for i,sec in enumerate(("lp_1","lp_2","shellac","later")): PLACES.append(P("library_bin_"+sec,"radio_library_bin",11.25+.5*i,10,section=sec))
PLACES+=[P("library_hifi","radio_library_hifi",19.6,13,-90),P("library_floor_lamp","radio_library_floor_lamp",19.45,11.95,180+20,tall=True,energy=1.5,reach=4.5),
 P("library_rug","radio_library_rug",17.2,12.9),P("library_table","radio_library_table",17.35,12.75),
 P("library_chair_1","radio_library_lounge",16.05,12.35,82),P("library_chair_2","radio_library_lounge",16.75,13.95,128),
 P("library_log","document",17.4,12.8,60,.4125,text="radio_library/listening"),
 P("library_desk","radio_library_desk",10.9,12.9,180),P("library_desk_chair","office_chair",10.9,13.72,8),
 P("library_desk_lamp","radio_library_desk_lamp",11.55,13.1,0,.76,energy=1.1,reach=3.2),
 P("library_overdue","document",10.235,12.88,187,.762,text="radio_library/overdue"),
 P("library_rules","document",15.02,3.09,0,1.45,text="radio_library/rules",standing=True,fixed=True),
 P("library_catalog","radio_library_catalog",8.33,12.2,90),P("library_gold","radio_library_gold",8.08,12.2,90,1.5,gold=True),
 P("library_print_1","radio_library_print",8.08,4.4,90,1.25,slug="moth_lagoon"),P("library_print_2","radio_library_print",8.08,5.5,90,1.25,slug="both_lanes"),P("library_print_3","radio_library_print",8.08,6.6,90,1.25,slug="rain_one_note"),
 P("library_plant_1","tall_plant",8.65,7.75),P("library_plant_2","tall_plant",14.6,14.4,40),P("library_plant_3","small_plant",8.33,12.62,0,1.267)]
PLACES+=[P("library_easel","radio_library_easel",9.72,7.62,-68)]
c="#ffd9a8"
LIGHTS=[Lt("library_light_1",11.9,4.35,3.35,(1.5,.25),1.7,7,c),Lt("library_light_2",12.2,6.65,3.35,(1.5,.25),1.7,7,c),
        Lt("library_light_3",11.6,10.9,3.35,(1.5,.25),2.0,8,c),Lt("library_light_4",17.3,9.0,3.35,(1.5,.25),2.0,9,c)]
def V(n,x,z,yaw,pitch=-6,**k): return dict(name="radio_library_"+n,level=52,at=[x,1.67,z],yaw=yaw,pitch=pitch,**k)
def S(n,id): return {"name":"radio_library_"+n,"level":52,"at":[0,0,0],"yaw":0,"pitch":0,"station":f"Generated/Props/{id}/Station"}
VIEWS=[V("easel",8.6,9.3,-30,-10),V("1",8.6,9.6,-80),V("2",12,11.4,12,-14),V("3",9,8.7,-40),V("4",10.6,4.4,-88,-8),V("5",17.2,8.6,-100,2),V("6",15.2,11.2,-125,-14),
 V("7",10.9,11.6,180,-24),V("8",9.9,12.0,95,-10),V("9",11.2,9.1,0,-6),V("10",18.6,13,-90,-36),V("11",9.6,5.5,90,-4),
 S("bin","LibraryBinLp1"),S("shellac","LibraryBinShellac"),S("hifi","LibraryHifi"),S("pad","LibraryDesk"),S("ladder","LibraryLadder")]
