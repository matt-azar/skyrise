"""The night watchman's room, northeast on the second tier (level 48), and the six key
boxes of the round, on the ends of the walls between cells."""
from base import *
from floor_kit import *
import random
from room_tapes import STEEL,PALE,BLACK,IVORY,AMBER,BR,OAK,DARK,WALL,behind
PROPS={}; CASE="#33433e r0.5"; BLANKET="#6b3a2a r0.95"
r=random.Random(310)

# The board: a hook for the clock, and the paper discs of other nights.
q=[b(1.9,.92,.03,0,1.02,.015,OAK,.01),b(1.8,.82,.008,0,1.07,.031,"#3d5a4e r0.95"),b(.34,.42,.012,-.7,1.22,.037,"#1b2422 r0.6",.006),
   tube([[0,.02,.03],[0,.0,.075],[0,.03,.085]],.007,BR,x=-.7,y=1.55,z=0),b(.7,.07,.01,.2,1.83,.037,BLACK,.003)]
PROPS["sec_watch_board"]=prop(q,script="security/watch/board")
PROPS["sec_watch_key"]=prop([b(.14,.26,.05,0,0,.025,"#26312e r0.4",.01),b(.11,.05,.004,0,.195,.051,IVORY),cyl(.05,.008,0,.105,.054,BR,turn=[90,0,0]),b(.12,.02,.07,0,.262,.03,"#1b2422 r0.5",.006)],script="security/watch/key_box")

# The cot. The pillow is at -x. cot.gd lets one lie down.
q=[s(1.92,.1,.76,0,.24,0,BLACK),b(1.94,.14,.8,0,.34,0,"#d8d3c2 r0.9",.05),b(1.3,.05,.86,.3,.445,0,BLANKET,.024),b(1.31,.012,.862,.3,.46,0,"#8a7a55 r0.95",.005),b(.14,.045,.85,-.36,.455,0,"#d8d3c2 r0.9",.02),
   b(.38,.12,.58,-.72,.45,0,"#e8e4d6 r0.95",.055)]
q[3]=b(.1,.052,.862,.6,.445,0,"#8a7a55 r0.95",.022)
for x,h in ((-.98,.86),(.98,.62)):
    q+=[tube([[0,0,-.38],[0,h,-.38],[0,h+.05,-.33],[0,h+.05,.33],[0,h,.38],[0,0,.38]],.016,IRON,x=x),*[cyl(.012,h-.25,x,.28,z,IRON) for z in (-.2,0,.2)]]
PROPS["sec_watch_cot"]=prop(q,script="security/watch/cot",seats=[{"at":[-.05,.5,.12],"yaw":0,"size":[.6,.8,.7]},{"at":[.6,.5,.12],"yaw":0,"size":[.6,.8,.7]}])

# The counter with a sink, and what stands on it.
q=[s(2.0,.84,.56,0,0,0,STEEL,.008),b(1.96,.08,.5,0,0,0,BLACK),*[b(.62,.6,.012,x,.14,.282,PALE,.004) for x in (-.65,0,.65)],*[b(.1,.014,.022,x,.66,.292,BR,.004) for x in (-.65,0,.65)],
   b(2.04,.035,.17,0,.84,-.215,"#c9c4b0 r0.35",.004),b(2.04,.035,.09,0,.84,.255,"#c9c4b0 r0.35",.004),b(1.45,.035,.34,-.295,.84,.04,"#c9c4b0 r0.35",.004),b(.14,.035,.34,.95,.84,.04,"#c9c4b0 r0.35",.004),
   b(.44,.004,.34,.655,.846,.04,"#8d968f r0.3 m0.7"),b(.4,.004,.3,.655,.851,.04,"#4d5652 r0.3 m0.7"),cyl(.05,.003,.655,.855,.04,BLACK),
   b(2.0,.42,.02,0,.875,-.28,"#c9c4b0 r0.4"),b(1.1,.03,.2,-.4,1.52,-.18,OAK,.005),*[b(.02,.12,.16,x,1.4,-.19,IRON) for x in (-.8,0)]]
for i,c in enumerate(("#2f5a4c r0.35","#e8e2cc r0.35",AMBER)): q+=[lathe([[0,0],[.036,0],[.04,.01],[.04,.09],[.036,.09],[.034,.012],[0,.012]],-.75+i*.11,1.55,-.17,c)]
for i,(c,h) in enumerate((("#6f2d22 r0.4 m0.2",.16),("#2f5a4c r0.4 m0.2",.13),("#d9d0b6 r0.4 m0.2",.18))): q+=[cyl(.1,h,-.3+i*.12,1.55,-.17,c),b(.07,.05,.002,-.3+i*.12,1.58,-.118,IVORY)]
PROPS["sec_watch_counter"]=prop(q,script="tap")
q=[b(.34,.09,.32,0,0,0,"#d9d0b6 r0.35",.015),cyl(.23,.012,0,.088,-.01,"#1b1e1d r0.6"),b(.3,.05,.004,0,.02,.161,"#26312e r0.4")]
PROPS["sec_watch_hotplate"]=prop(q,script="security/watch/hot_plate")

# Two-way radio on its table.
PROPS["sec_watch_table"]=prop([s(1.0,.04,.6,0,.7,0,OAK,.008),b(.92,.08,.52,0,.62,0,OAK),*[b(.05,.62,.05,x,0,z,OAK) for x in (-.44,.44) for z in (-.24,.24)],b(.9,.02,.46,0,.2,0,OAK),hit(.94,.68,.54,0,0,0),
   *[b(.2+.02*(i%2),.03,.26,-.25,.22+i*.031,0,c,.004,turn=[0,i*5-6,0]) for i,c in enumerate(("#6f2d22 r0.7","#8a7a55 r0.7","#2f5a4c r0.7"))]])
q=[b(.56,.26,.3,0,0,-.05,CASE,.015),b(.52,.22,.008,0,.02,.1,"#1b2422 r0.45",.004),b(.2,.16,.004,-.14,.05,.105,"#0d1110 r0.8"),*[b(.19,.006,.006,-.14,.06+i*.018,.108,"#59695f r0.4") for i in range(9)],
   cyl(.008,.7,.24,.26,-.12,"#8d968f r0.3 m0.8")]
PROPS["sec_watch_radio"]=prop(q,script="security/watch/radio")

# Key cabinet. keys.gd hangs the keys and the door.
q=[b(.8,.7,.02,0,1.12,.012,"#1b2422 r0.7"),*[b(.02,.7,.11,x,1.12,.055,STEEL) for x in (-.39,.39)],*[b(.8,.02,.11,0,y,.055,STEEL) for y in (1.12,1.8)]]
PROPS["sec_watch_keys"]=prop(q,script="security/watch/keys")

# The desk. Its drawer is locked.
q=[s(1.6,.045,.75,0,.715,0,OAK,.008),b(1.52,.035,.65,0,.59,0,OAK),b(.03,.1,.65,-.75,.62,0,OAK),b(.86,.1,.02,-.33,.62,.31,OAK),*[b(.05,.7,.05,-.74,0,z,OAK) for z in (-.32,.32)],
   s(.42,.58,.65,.54,.02,0,OAK,.006),*[b(.38,.25,.012,.54,.05+i*.27,.327,"office80_oak",.004) for i in range(2)],*[b(.1,.012,.02,.54,.18+i*.27,.337,BR,.003) for i in range(2)],hit(1.1,.7,.62,-.2,0,-.03),
   b(.6,.004,.42,-.2,.76,.05,"#2f5a4c r0.9")]
PROPS["sec_watch_desk"]=prop(q,script="security/watch/desk")
PROPS["sec_watch_nightstand"]=prop([hit(.42,.55,.38,0,0,0),b(.42,.43,.38,0,.1,0,OAK,.008),b(.46,.025,.42,0,.53,0,OAK,.008),*[b(.04,.11,.04,x,0,z,OAK,.01) for x in (-.18,.18) for z in (-.16,.16)],
    b(.36,.13,.014,0,.375,.192,"office80_oak",.004),b(.36,.23,.014,0,.12,.192,"office80_oak",.004),b(.27,.15,.008,0,.16,.201,OAK,.003),sph(.028,.028,.024,0,.44,.208,BR,12),sph(.022,.022,.02,.14,.25,.208,BR,12)])
PROPS["sec_watch_alarm"]=prop([lathe([[0,0],[.055,0],[.06,.008],[.06,.045],[.055,.05],[0,.05]],0,.045,.0,"#2f5a4c r0.3",sides=32,turn=[90,0,0]),*[sph(.035,.03,.035,x,.128,0,BR) for x in (-.026,.026)],*[cyl(.01,.03,x,0,0,BR) for x in (-.03,.03)]],script="security/watch/alarm")
# Coat hooks: a raincoat, a cap, boots, a flashlight.
q=[b(1.3,.12,.025,0,1.66,.014,OAK,.006)]
for i in range(5): q.append(tube([[0,0,.02],[0,-.02+.02,.06],[0,.04,.075]],.007,BR,x=-.5+i*.25,y=1.69,z=0))
PROPS["sec_watch_coats"]=prop(q,[model("basement_coat_olive",-.38,1.72,.075),model("basement_guard_cap_green",.25,1.66,.13),model("basement_boots_black",-.43,0,.16)],script="security/watch/coats")
PROPS["sec_watch_rug"]=prop([b(3.0,.01,2.1,0,0,0,"#3d5a4e r0.98",.004),b(2.8,.01,1.9,0,.002,0,"#8a7a55 r0.98",.004),b(2.6,.01,1.7,0,.004,0,"#4a3a30 r0.98",.004)])

PROPS["sec_watch_cards"]=prop([*[b(.063,.0019,.09,.1+[0,.0006,-.0005][i%3],i*.002,[.0004,-.0006,0][i%3],"#e8e2d0 r0.6") for i in range(8)],b(.063,.0012,.09,.1,.016,0,"#efe8d4 r0.5",.001),
    b(.054,.0006,.081,.1,.0172,0,"#8a2f24 r0.5"),b(.042,.0004,.069,.1,.0178,0,"#efe8d4 r0.5"),b(.037,.0004,.064,.1,.0182,0,"#8a2f24 r0.5"),b(.018,.0004,.018,.1,.0186,0,"#d9b25a r0.4 m0.5",None,[0,45,0])],script="security/watch/cards")
def W(id,kind,x,z,yaw=0,y=None,**k): return P("watch_"+id,kind,x,z,yaw,y,**k)
dx,dz,dy=behind(328.5,.75)
def ondesk(along,out):
    a=radians(dy); return dx+along*cos(a)+out*sin(a),dz-along*sin(a)+out*cos(a)
def at(p,a,out): return p[0]+out*cos(radians(a)),p[1]+out*sin(radians(a))
NORTH=-14.84
PLACES=on(1,W("board","sec_watch_board",*polar(14.61,315),90-315),W("cot","sec_watch_cot",19.4,-12.7,-90),W("nightstand","sec_watch_nightstand",19.6,-11.4,-90),
  W("alarm","sec_watch_alarm",19.58,-11.3,-80,.55),W("lamp_cot","sec_tapes_lamp",19.65,-11.5,-90,.55),
  W("counter","sec_watch_counter",16.4,-14.55,0,spout=[.655,1.12,.02],fall=.25),W("hotplate","sec_watch_hotplate",15.75,-14.52,0,.875),
  W("table","sec_watch_table",19.5,-8.9,-90),W("radio","sec_watch_radio",19.5,-8.9,-90,.74),W("keys","sec_watch_keys",13.4,NORTH,0),
  W("desk","sec_watch_desk",dx,dz,dy),W("lamp","sec_tapes_lamp",*ondesk(.6,-.2),dy,.76),W("log","document",*ondesk(-.2,.06),dy+3,.766,text="security_watch/log"),W("round","document",*ondesk(-.6,.05),dy-8,.763,text="security_watch/round"),
  W("card_table","sec_watch_table",16.9,-9.4,90),W("cards","sec_watch_cards",16.9,-9.4,90,.743),W("card_chair_1","office80_oak_chair",17.55,-9.4,90),W("card_chair_2","office80_oak_chair",16.25,-9.4,-90),W("slogan","sec_tapes_print",11.6,NORTH,0,1.1,picture="security/tapes_poster_looking",width=.7,height=.97),W("chair","office80_oak_chair",*ondesk(-.25,.72),dy),W("coats","sec_watch_coats",18.3,-4.69,180),
  W("armchair","sec_tapes_armchair",19.3,-6.4,-70),W("rug","sec_watch_rug",16.9,-9.4,90),W("side","sec_tapes_side_table",19.55,-7.35,0),W("crossword","document",19.42,-7.3,-80,.508,text="security_watch/crossword"),
  W("calendar","sec_tapes_print",19.84,-10.3,-90,1.35,picture="security/watch_calendar",width=.42,height=.56),
  W("poster","sec_tapes_print",*polar(14.64,297),90-300,1.1,picture="security/watch_poster",width=.75,height=1.05),
  W("files","sec_tapes_files",*behind(303.3,.6)),W("crates","sec_tapes_crates",6.9,-14.0,90),W("clock","wall_clock",16.4,NORTH,0,2.35),W("bin","waste_bin",*ondesk(-1.05,.15),dy))
ROUND=((0,82.5),(0,262.5),(1,187.5),(2,7.5),(2,277.5),(3,97.5)) # Storey, and the angle of the wall's end
for i,(t,a) in enumerate(ROUND): PLACES+=on(t,W(f"key_{i+1}","sec_watch_key",*polar(12.42,a),facing(a),1.3,number=i+1))
LIGHTS=on(1,Lt("watch_nook_light",10.6,-13.4,H-.03,(1.2,.3),.6,5,"#ffeccc"),Lt("watch_board_light",11.2,-11.2,2.9,(.2,.2),.5,3.2,"#ffd9a0",panel=False))
VIEWS=[V("watch_door",48,15.9,-5.4,20,-8),V("watch_board",48,11.5,-11.5,135,-4),V("watch_cot",48,17.2,-11.6,-105,-20),V("watch_counter",48,16.2,-12.9,0,-16),V("watch_radio",48,18.0,-8.7,-95,-22),
  V("watch_keys",48,13.4,-13.2,0,-8),V("watch_desk",48,14.6,-8.4,120,-24),V("watch_coats",48,17.6,-6.9,-160,-6),V("watch_back",48,12.4,-11.6,-130,-6),V("watch_key",47,1.5,11.3,186,-6),V("watch_cards",48,16.9,-8.3,0,-42),
  V("watch_use",48,11.5,-11.5,135,-4,station="Generated/Props/WatchBoard/Station",use=True),V("watch_lying",48,17.2,-12.2,-105,-20,station="Generated/Props/WatchCot/Station",use=True)]
