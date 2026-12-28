"""The tape archive: the whole west wing on the second tier (level 48).

Playback desks stand at the windows across from the door, last night's tapes beside the
door, the old stacks fill the south and a rolling ladder serves the long south wall.
"""
from base import *
from made_things import carton,file_box,made,standing_book,stored
from floor_kit import *
from math import cos,sin,radians,degrees,atan2
import random
DARK="#1b2422 r0.6"; STEEL="#4a5f57 r0.5"; PALE="#8fa79a r0.5"; BLACK="#151817 r0.4"; IVORY="#d9d0b6 r0.5"; AMBER="#e0a040 r0.5"
BR="#b08d57 r0.35 m0.9"; OAK="office80_oak"; WALL=14.6 # The back of the cells' wall.
def behind(a,depth): # Center of something `depth` deep with its back to the cells' wall, and its yaw
    return (*polar(WALL+depth/2+.01,a),90-a)
PROPS={}

# Playback desk. player.gd makes the reels, the dial and the picture.
q=[s(2.0,.1,.62,0,0,-.05,BLACK),s(2.0,.62,.76,0,.1,-.02,STEEL,.012),s(2.06,.05,.86,0,.72,.0,"#26312e r0.4",.01),
   s(1.0,.78,.5,0,.92,-.17,"#2c3936 r0.5",.03),b(.92,.6,.03,0,1.045,.075,BLACK,.012),b(.9,.15,.44,0,.77,-.18,BLACK),
   s(.46,.94,.42,-.76,.77,-.2,"#33433e r0.5",.012),b(.41,.84,.012,-.76,.82,.012,"#202a28 r0.45",.004),
   s(.46,.94,.42,.76,.77,-.2,"#33433e r0.5",.012),b(.41,.84,.012,.76,.82,.012,"#202a28 r0.45",.004),
   cyl(.29,.02,0,.77,.27,BLACK),b(.42,.012,.07,-.72,.77,.27,"#0b0f0e r0.4"),b(.46,.02,.11,-.72,.765,.27,BR,.004),
   b(.3,.05,.008,-.76,1.6,.02,BLACK),b(.34,.012,.012,.76,1.02,.02,BR)]
for x in (-.62,0,.62): q+=[b(.56,.52,.012,x,.15,.362,PALE,.004),b(.12,.014,.02,x,.6,.372,BR,.004)]
for i in range(7): q.append(b(.3,.008,.006,.76,.86+i*.02,.02,BLACK))
PROPS["sec_tapes_player"]=prop(q,script="security/tapes/player")

# Pigeonholes. `rack.gd` fills them, and has the same rows and columns.
def pigeonholes(rows,cols,top,base): 
    w=cols*.33+.05; y0=base; h=rows*.4+.04
    q=[hit(w,y0+h+.06,.34,0,0,0),b(w,h,.02,0,y0,-.155,"#141a19 r0.7"),b(w+.04,.06,.38,0,y0+h,0,IRON,.006),b(w,.1,.3,0,0,0,BLACK)]
    for i in range(cols+1): q.append(b(.02,h,.32,-w/2+.025+i*.33,y0,0,IRON))
    for j in range(rows+1): q.append(b(w,.03,.34,0,y0+j*.4,0,IRON))
    for x in ((-w/4,w/4) if base>.4 else ()): q+=[b(w/2-.02,base-.12,.33,x,.1,0,STEEL,.006),b(.1,.014,.02,x*.4,base-.14,.172,BR,.004)]
    if top: q+=[b(w-.3,.2,.03,0,y0+h+.08,.02,BLACK,.004)]
    return q
PROPS["sec_tapes_rack"]=prop(pigeonholes(5,10,True,.18),script="security/tapes/rack")
PROPS["sec_tapes_lost"]=prop(pigeonholes(1,6,False,.98),script="security/tapes/rack")

# The old stacks: five shelves of reels in cans, seen from their spines.
def stack(seed,sides):
    r=random.Random(seed); q=[hit(1.98,2.36,.36*sides,0,0,0)]; d=.36*sides
    paints=("#2f3a37 r0.55","#59695f r0.55","#8a7a55 r0.6","#6b3a2a r0.6")
    for x in (-.975,.975): q+=[b(.03,2.34,.04,x,0,d/2-.02,IRON),b(.03,2.34,.04,x,0,-d/2+.02,IRON),b(.012,.03,d-.06,x,2.28,0,IRON),b(.012,.03,d-.06,x,1.2,0,IRON)]
    for j in range(6): q.append(b(1.94,.025,d,0,.08+j*.44,0,IRON))
    for side in ((1,-1) if sides==2 else (1,)):
        for j in range(5):
            x=-.95; y=.105+j*.44
            while x<.9:
                w=r.choice((.038,.038,.052,.07))
                if r.random()<.045: x+=r.uniform(.05,.16); continue
                h=r.choice((.3,.3,.33)); z=side*(d/2-.165)+r.uniform(-.008,.008)
                if x+w>.95: break
                q.append(b(w-.003,h,.29,x+w/2,y,z,r.choice(paints)))
                if r.random()<.85: q.append(b(w-.012,.09,.002,x+w/2,y+h*.55,z+side*.1455,IVORY if r.random()<.86 else AMBER))
                x+=w
        q+=[b(.5,.1,.012,0,2.305,side*(d/2+.004),BLACK,.003)]
    return q
for name,seed,sides in (("a",3,2),("b",8,2)): PROPS["sec_tapes_stack_"+name]=prop(stack(seed,sides),script="security/tapes/stack")
for name,seed in (("c",14),("d",21)): PROPS["sec_tapes_wall_"+name]=prop(stack(seed,1),script="security/tapes/stack")

# The ladder and its rail.
a=degrees(atan2(.45,2.35))
def lz(y): return .74-(y-.05)*.45/2.35
q=[hit(.46,2.2,.3,0,.02,.54)]
for x in (-.225,.225):
    q+=[b(.03,2.42,.06,x,.015,.515,IRON,.006,turn=[-a,0,0]),cyl(.09,.026,x*1.13,.032,.76,BLACK,turn=[0,0,90]),
        tube([[0,0,.05],[0,.05,.03],[0,.075,0],[0,.05,-.03],[0,.02,-.03]],.007,BR,x=x,y=2.33,z=.27)]
for i in range(8):
    y=.27+i*.275; q+=[b(.44,.022,.1,0,y,lz(y),STEEL,.005),b(.4,.004,.02,0,y+.021,lz(y)+.034,AMBER)]
PROPS["sec_tapes_ladder"]=prop(q,script="security/tapes/ladder")
q=[tube([[-5,0,0],[5,0,0]],.013,BR,y=2.40,z=.27)]
for x in (-4.95,-3,-1,1,3,4.95): q+=[b(.03,.06,.012,x,2.37,.19,BR,.003),b(.016,.016,.08,x,2.392,.23,BR)]
PROPS["sec_tapes_rail"]=prop(q)

# Benches under the windows. All have the same steel body.
def bench(w,d=.72,h=.8):
    q=[s(w,.045,d,0,h-.045,0,"#5c4a35 r0.55",.006),b(w-.1,.05,d-.12,0,h-.1,0,STEEL)]
    for x in (-w/2+.05,w/2-.05):
        for z in (-d/2+.06,d/2-.06): q.append(b(.045,h-.05,.045,x,0,z,STEEL))
    q+=[b(w-.1,.02,d-.14,0,.2,0,STEEL),hit(w-.04,h-.05,d-.1,0,0,-.02)]
    return q
q=bench(1.7)
q+=[b(.62,.012,.34,-.34,.8,.04,"#7f8f86 r0.4",.004),b(.56,.012,.05,-.34,.812,.08,"#c9c9c0 r0.3 m0.8",.003), # the splicing block
    b(.006,.016,.05,-.34,.824,.08,BLACK),cyl(.26,.02,-.68,.812,-.19,"#8d968f r0.35 m0.6"),cyl(.26,.02,.0,.812,-.19,"#8d968f r0.35 m0.6"),
    cyl(.2,.024,-.68,.814,-.19,"#3a2a20 r0.4"),cyl(.12,.024,.0,.814,-.19,"#3a2a20 r0.4"),
    b(.12,.05,.09,-.02,.8,.24,AMBER,.01),cyl(.07,.03,.12,.8,.22,"#e8e2cc r0.5"), # tape dispenser
    b(.34,.13,.26,.55,.8,-.17,"#33433e r0.5",.01),b(.3,.02,.22,.55,.92,-.17,"#0d1110 r0.6")] # the bin of trims
r=random.Random(5)
for i in range(9): q.append(b(.012,.1+r.random()*.1,.002,.43+i*.03,.9,-.2+r.random()*.08,"#3a2a20 r0.35",turn=[r.uniform(-14,14),0,r.uniform(-16,16)]))
PROPS["sec_tapes_splicer"]=prop(q,script="security/tapes/splicer")
q=bench(1.7)
q+=[s(.52,.2,.42,-.5,.8,-.05,"#6f2d22 r0.45",.02),b(.44,.02,.34,-.5,1.0,-.05,"#242b29 r0.6",.004),b(.36,.05,.006,-.5,.9,.162,IVORY,.002), # the eraser
    s(.66,.14,.42,.4,.8,-.05,"#33433e r0.5",.014),b(.6,.012,.36,.4,.94,-.05,"#9aa39c r0.35 m0.5",.003),b(.2,.04,.006,.4,.86,.162,IVORY,.002)] # the rewinder
PROPS["sec_tapes_machines"]=prop(q,script="security/tapes/machines")
q=bench(1.3)
q+=[b(.26,.05,.22,-.3,.8,.06,"#243c36 r0.35",.012),b(.05,.05,.26,-.3,.83,.12,"#d9d0b6 r0.4",.012,turn=[-12,0,0]),cyl(.05,.02,-.41,.8,-.18,AMBER),cyl(.05,.02,-.35,.8,-.2,"#22302d r0.4"),cyl(.05,.02,-.29,.8,-.18,"#7a2a22 r0.4"),
    b(.3,.012,.22,.36,.8,.02,"#33433e r0.5",.004)]
PROPS["sec_tapes_labeler"]=prop(q,script="security/tapes/labeler")

# The card index. index.gd makes the drawers.
q=[hit(.86,1.16,.46,0,0,0),b(.86,.58,.44,0,.56,0,OAK,.008),b(.9,.03,.5,0,1.13,0,OAK,.01),b(.8,.5,.006,0,.6,.2185,"#1c120b r0.9"),b(.84,.03,.4,0,.16,0,OAK,.006)]
for x in (-.38,.38):
    for z in (-.18,.18): q.append(b(.045,.56,.045,x,0,z,OAK,.006))
PROPS["sec_tapes_index"]=prop(q,script="security/tapes/index")

# A trolley of tapes that came back, the reading corner and small things.
q=[hit(.5,.86,.8,0,0,0)]
for y in (.2,.5,.8): q.append(b(.5,.025,.8,0,y,0,STEEL))
for x in (-.23,.23):
    for z in (-.37,.37): q+=[b(.025,.9,.025,x,.06,z,IRON),cyl(.06,.02,x,.02,z,BLACK,turn=[0,0,90])]
r=random.Random(9)
for y in (.225,.525):
    z=-.34
    while z<.3: w=r.choice((.04,.05,.07)); q+=[b(.3,.3 if y<.5 else .25,w-.004,0,y,z+w/2,r.choice(("#2f3a37 r0.55","#59695f r0.55","#8a7a55 r0.6"))),b(.002,.08,w-.012,.151,y+.14,z+w/2,IVORY)]; z+=w
for i in range(3): q+=[cyl(.27,.03,.0+i*.012,.825+i*.031,.12-i*.01,"#8d968f r0.35 m0.6"),b(.09,.001,.05,.03,.8555+i*.031,.14,IVORY)]
PROPS["sec_tapes_trolley"]=prop(q,script="security/tapes/stack")
q=[s(1.7,.045,.95,0,.75,0,OAK,.008),b(1.56,.09,.81,0,.66,0,OAK),hit(1.5,.7,.8,0,0,0)] # The sorting table
for x in (-.76,.76):
    for z in (-.39,.39): q.append(b(.06,.7,.06,x,0,z,OAK,.008))
for i,(x,z,n) in enumerate(((-.6,-.22,5),(-.27,-.2,3),(-.5,.2,1))):
    for j in range(n): q+=[cyl(.27,.028,x+.006*(j%3),.795+j*.03,z-.005*(j%2),"#8d968f r0.35 m0.6"),b(.1,.001,.05,x+.03,.8235+j*.03,z+.05,IVORY)]
for i in range(7): q.append(b(.26,.27,.045,.2+i*.004,.795,-.3+i*.051,r.choice(("#2f3a37 r0.55","#59695f r0.55","#8a7a55 r0.6","#6b3a2a r0.6"))))
q+=[b(.32,.02,.24,.6,.795,.24,"#33433e r0.5",.004),b(.21,.004,.16,.6,.815,.24,IVORY),cyl(.012,.15,.42,.81,.24,"#a03020 r0.5",turn=[90,0,20])]
PROPS["sec_tapes_sorting"]=prop(q,script="security/tapes/stack")
q=[] # Shipping cases, piled where the rooms run out.
for x,y,z,w,h,c in ((-.42,0,-.1,.8,.6,STEEL),(.42,0,0,.78,.5,"#5c4a35 r0.6"),(-.36,.6,-.12,.7,.5,"#5c4a35 r0.6"),(.4,.5,-.04,.72,.62,"#33433e r0.5"),(0,1.13,-.12,.8,.45,STEEL)):
    q+=[hit(w,h,.6,x,y,z),*file_box(w,h,.6,x,y+.0005,z,0,"brown" if c.startswith("#5c") else "green" if c==STEEL else "gray")]
PROPS["sec_tapes_crates"]=prop(q)
PROPS["sec_tapes_files"]=prop([s(.46,1.32,.6,0,0,0,STEEL,.008),*[z for i in range(4) for z in (b(.42,.3,.012,0,.05+i*.315,.302,PALE,.004),b(.12,.014,.024,0,.25+i*.315,.315,BR,.004),b(.09,.035,.004,0,.29+i*.315,.309,IVORY))]],script="security/tapes/files")
PROPS["sec_tapes_armchair"]=prop([hit(.74,.4,.7,0,0,0),hit(.7,.5,.14,0,.4,-.3),b(.62,.16,.6,0,.24,.04,"#5a6b45 r0.9",.05),b(.62,.56,.14,0,.36,-.27,"#5a6b45 r0.9",.05,turn=[-10,0,0]),
   *[b(.07,.32,.62,x,.26,0,"#5a6b45 r0.9",.03) for x in (-.34,.34)],*[cyl(.04,.25,x,0,z,OAK) for x in (-.29,.29) for z in (-.26,.26)]],seats=[{"at":[0,.41,.05],"yaw":0,"size":[.72,.95,.72]}])
PROPS["sec_tapes_side_table"]=prop([hit(.5,.5,.5,0,0,0),cyl(.52,.025,0,.48,0,OAK),cyl(.05,.46,0,.02,0,IRON),cyl(.32,.02,0,0,0,IRON),
   lathe([[0,0],[.034,0],[.038,.01],[.038,.085],[.034,.085],[.032,.012],[0,.012]],-.14,.505,.1,"#e8e2cc r0.35"),cyl(.066,.002,-.14,.57,.1,"#5a3c22 r0.2")])
PROPS["sec_tapes_stool"]=prop([hit(.34,.6,.34,0,0,0),cyl(.36,.05,0,.58,0,"#2c2a26 r0.6"),cyl(.05,.56,0,.02,0,IRON),cyl(.4,.025,0,0,0,IRON),cyl(.3,.015,0,.2,0,IRON)],seats=[{"at":[0,.63,0],"yaw":180,"size":[.4,.75,.4]}])
PROPS["sec_tapes_lamp"]=prop([lathe([[0,0],[.075,0],[.075,.012],[.012,.03],[.009,.32],[0,.32]],0,0,0,BR),lathe([[.12,.27],[.105,.33],[.04,.38],[0,.385]],0,0,0,"#2f5a4c r0.3",sides=32),lathe([[0,.375],[.095,.325],[.114,.27]],0,0,0,"#f6e6c0 r0.6 g0.4",sides=32)],script="security/tapes/lamp")
PROPS["sec_tapes_print"]=prop([],script="security/tapes/print")
q=[b(.3,.42,.12,0,0,0,"#33433e r0.5",.012),b(.26,.3,.006,0,.1,.061,"#0d1110 r0.4"),cyl(.17,.01,0,.2,.064,"#d9d0b6 r0.6",turn=[90,0,0]),b(.12,.04,.006,0,.04,.062,BR,.002)]
q+=[lathe([[r,0],[r+.0016,0],[r+.0016,.001],[r,.001],[r,0]],0,.2045,.0702,"#7a98a8 r0.6",36,turn=[90,0,0]) for r in (.03,.048,.066)]
q+=[b(.0012,.15,.0008,0,.13,.0695,"#7a98a8 r0.6",None,[0,0,a]) for a in (0,45,90,135)]
q+=[cyl(.014,.014,0,.198,.076,BR,turn=[90,0,0]),tube([[.1,.0,0],[.035,.022,0]],.0018,"chrome",0,.215,.078,6),cyl(.008,.006,.035,.233,.076,"#a8202a r0.4",turn=[90,0,0]),
   lathe([[.084,0],[.093,0],[.092,.008],[.086,.01],[.084,.004],[.084,0]],0,.2,.072,BR,36,turn=[90,0,0])]
PROPS["sec_tapes_hygro"]=prop(q,script="security/tapes/hygro")

def T(id,kind,x,z,yaw=0,y=None,**k): return P("tapes_"+id,kind,x,z,yaw,y,**k)
SOUTH=14.67; PRINT="security/"
PLACES=[T("player_1","sec_tapes_player",-19.4,-1.3,90),T("player_2","sec_tapes_player",-19.4,1.3,90,preloaded="lobby"),
  T("stool_1","sec_tapes_stool",-18.45,0,-90),
  T("rack","sec_tapes_rack",*behind(195,.36)),T("index","sec_tapes_index",*behind(162,.5)),
  T("labeler","sec_tapes_labeler",-19.42,-4.3,90),T("splicer","sec_tapes_splicer",-19.42,-6.7,90),T("machines","sec_tapes_machines",-19.42,-9.3,90),
  T("lamp_splicer","sec_tapes_lamp",-19.5,-7.35,90,.8),T("lamp_index","sec_tapes_lamp",*polar(14.86,163.6),-74,1.16),
  T("sorting","sec_tapes_sorting",-15.9,-7.6,80),T("sort_stool","sec_tapes_stool",-15.0,-8.0,90),
  T("crates_s","sec_tapes_crates",-6.9,14.0,-90),T("crates_n","sec_tapes_crates",-6.9,-14.0,-90),
  T("files_1","sec_tapes_files",*behind(148.2-3.3,.6)),T("files_2","sec_tapes_files",*behind(148.2-5.2,.6)),T("files_3","sec_tapes_files",*behind(148.2-7.1,.6)),
  T("clock","wall_clock",-14.6,0,-90,2.65),
  T("trolley","sec_tapes_trolley",-16.6,-11.2,70),
  T("chair","sec_tapes_armchair",-9.3,-13.9,-35),T("table","sec_tapes_side_table",-10.1,-14.4,0),T("lamp_chair","sec_tapes_lamp",-10.15,-14.52,20,.505),
  T("lost","sec_tapes_lost",-8.4,14.66,180,lost=True),T("ladder","sec_tapes_ladder",-14.8,SOUTH,180),T("rail","sec_tapes_rail",-14.8,SOUTH,180),
  T("hygro","sec_tapes_hygro",*polar(14.68,214),-124,1.35)]
SIGNS=("1951-54","1955-58","1959-61","1962-64","1965-67","1968-70")
for j,z in enumerate((6.2,8.4,10.6)):
    for i,x in enumerate((-18.8,-16.8)): PLACES.append(T(f"row_{j+1}{'ab'[i]}","sec_tapes_stack_"+"ab"[(i+j)%2],x,z,0,sign_text=SIGNS[j*2+i]))
for i,(x,t) in enumerate(((-18.8,"UNSORTED"),(-16.8,"DUPLICATES"),(-14.8,"WATER DAMAGE"),(-12.8,"FIRE DAMAGE"),(-10.8,"SENT FOR REPAIR"))): PLACES.append(T(f"south_{i+1}","sec_tapes_wall_"+"cd"[i%2],x,SOUTH,180,sign_text=t))
for i,(x,t) in enumerate(((-18.8,"1971"),(-16.8,"1972"),(-14.8,"1973"),(-12.8,"THIS YEAR"))): PLACES.append(T(f"north_{i+1}","sec_tapes_wall_"+"dc"[i%2],x,-SOUTH,0,sign_text=t))
PLACES+=[T("poster","sec_tapes_print",*polar(14.62,152),-60,1.05,picture=PRINT+"tapes_poster_looking",width=.9,height=1.25),
  T("rules","sec_tapes_print",*polar(14.62,226.5),90-226.5,1.2,picture=PRINT+"tapes_poster_thirty",width=.7,height=.95),
  T("table_2","sec_tapes_side_table",-19.4,0,180),T("sheet_player","document",-19.32,.06,80,.508,text="security_tapes/how_to"),
  T("sheet_table","document",-9.98,-14.22,-20,.508,text="security_tapes/chair_notes"),
  T("sheet_machines","document",-19.3,-9.27,90,.803,text="security_tapes/eraser"),
  T("sheet_labeler","document",-19.4,-4.66,90,.815,text="security_tapes/label_rules"),
  T("sheet_lost","document",-8.0,14.6,170,1.482,text="security_tapes/lost"),
  T("bin","waste_bin",-18.3,-5.5,40)]
PLACES=on(1,*PLACES)
LIGHTS=on(1,Lt("tapes_lost_light",-8.4,13.9,2.6,(.2,.2),.35,3.0,"#ffb45a",panel=False),Lt("tapes_chair_light",-9.9,-13.9,2.7,(.2,.2),.5,3.6,"#ffd9a0",panel=False),
  Lt("tapes_south_light",-12.6,12.9,H-.03,(.3,1.2),.8,5.5,"#ffeccc"),Lt("tapes_north_light",-12.6,-12.9,H-.03,(.3,1.2),.8,5.5,"#ffeccc"))
VIEWS=[V("tapes_door",48,-14.9,0,90,-6),V("tapes_player",48,-17.7,-1.3,90,-10),V("tapes_rack",48,-16.4,-4.4,-75,-6),V("tapes_stacks",48,-15.0,12.6,60,-8),
  V("tapes_ladder",48,-18.9,12.3,-125,-4),V("tapes_lost",48,-9.6,13.2,-130,-8),V("tapes_benches",48,-17.0,-3.6,45,-18),V("tapes_machines",48,-17.9,-9.3,90,-28),
  V("tapes_north",48,-15.2,-9.0,10,-8),V("tapes_corner",48,-12.4,-12.9,-60,-12),V("tapes_index",48,-16.2,3.2,-120,-14),V("tapes_labels",48,-18.55,-4.3,90,-42),
  V("tapes_use",48,-17.7,1.3,90,-10,station="Generated/Props/TapesPlayer2/Station",use=True)]
