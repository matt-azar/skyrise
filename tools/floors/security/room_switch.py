"""The switch room, southeast on the second tier (level 48), where the camera lines come in."""
from base import *
from floor_kit import *
import random
from room_tapes import STEEL,PALE,BLACK,IVORY,AMBER,BR,OAK,DARK,WALL,behind
PROPS={}; CASE="#33433e r0.5"
r=random.Random(48)

# The patch bay: lines come in above, cells hang below, patch_bay.gd does the rest.
q=[s(2.5,.8,.5,0,0,0,STEEL,.01),b(2.54,.04,.62,0,.8,.03,"#26312e r0.4",.008),s(2.5,1.42,.2,0,.84,-.15,CASE,.01),b(2.4,1.3,.012,0,.9,-.045,"#1a2220 r0.5"),
   b(1.66,.17,.004,-.3,1.76,-.038,"#22302d r0.45"),b(1.66,.17,.004,-.3,1.05,-.038,"#22302d r0.45"),b(1.66,.012,.008,-.3,1.95,-.036,BR),b(1.66,.012,.008,-.3,1.02,-.036,BR),
   b(.56,.42,.05,.87,1.6,-.025,"#26312e r0.4",.02),b(.52,.4,.03,.87,1.06,-.03,"#26312e r0.4",.012)]
for x in (-.82,0,.82): q+=[b(.74,.62,.012,x,.1,.252,PALE,.004),b(.14,.014,.022,x,.64,.262,BR,.004)]
for i in range(8):
    x=-1.0+i*.2
    for y in (1.86,1.22): q+=[cyl(.05,.012,x,y-.006,-.034,BR,turn=[90,0,0]),cyl(.024,.004,x,y-.002,-.027,"#050706 r0.6",turn=[90,0,0])]
PROPS["sec_switch_patch"]=prop(q,script="security/switch/patch_bay")

# A rack of relays.
q=[s(.86,2.3,.5,0,0,0,CASE,.008),b(.8,2.1,.01,0,.12,.25,"#111716 r0.5"),b(.9,.06,.54,0,2.3,0,IRON)]
for j in range(9):
    y=.18+j*.2; q.append(b(.78,.012,.03,0,y,.262,"#8d968f r0.4 m0.6"))
    for i in range(12):
        x=-.33+i*.06
        if (i*7+j*5)%11==0: continue
        q+=[b(.044,.1,.04,x,y+.03,.272,r.choice(("#3a463f r0.4","#3a463f r0.4","#8a7a55 r0.4","#22302d r0.4")),),b(.03,.02,.004,x,y+.05,.294,BR)]
PROPS["sec_switch_rack"]=prop(q,script="security/switch/relays")

# The fuse board and the cabinet of spares.
q=[s(1.0,.86,.4,0,0,.0,STEEL,.01),b(1.04,.03,.44,0,.86,0,"#26312e r0.4",.006),b(.44,.46,.012,.24,.08,.202,PALE,.004),b(.44,.46,.012,-.24,.08,.202,PALE,.004),
   b(.02,.05,.02,.06,.32,.212,BR),b(.02,.05,.02,-.06,.32,.212,BR),b(.94,.22,.006,0,.6,.2,"#111716 r0.8"),
   s(1.0,1.0,.1,0,1.02,-.15,"#1b2422 r0.45",.01),b(.94,.94,.01,0,1.05,-.1,"#3b3027 r0.6"),b(.6,.07,.006,0,1.92,-.094,IVORY)]
for i in range(8):
    x=-.33+(i%4)*.22; y=1.28+(1-i//4)*.32
    q+=[b(.12,.2,.03,x,y,-.09,"#d9d5c8 r0.25",.008),b(.05,.02,.03,x,y+.165,-.07,BR),b(.05,.02,.03,x,y+.015,-.07,BR)]
PROPS["sec_switch_fuses"]=prop(q,script="security/switch/fuses")

# The fan in its round housing. fan.gd makes the blades.
q=[lathe([[.62,0],[.7,.02],[.7,.2],[.62,.22],[.62,0]],0,1.95,.1,IRON,sides=40,turn=[90,0,0]),cyl(1.24,.02,0,1.95,.012,"#080c0b r0.9",turn=[90,0,0]),
   b(1.5,.06,.06,0,1.2,.05,IRON),b(1.5,.06,.06,0,2.68,.05,IRON),*[b(.06,1.54,.06,x,1.2,.05,IRON) for x in (-.74,.74)],
   b(.16,.26,.09,1.06,1.3,.05,"#33433e r0.45",.01),cyl(.025,1.9,1.06,1.56,.03,"#8d968f r0.4 m0.6"),hit(1.6,1.6,.2,0,1.2,.05)]
q[0]["at"]=[0,1.85,.1]; q[1]["at"]=[0,1.94,.014]
for i in range(11):
    x=-.55+i*.11; h=2*(.64**2-x*x)**.5; q.append(b(.008,h,.008,x,1.95-h/2,.215,"#8d968f r0.35 m0.7"))
for d in (.42,.84): q.append(tube([[d/2*cos(radians(a)),1.95+d/2*sin(radians(a)),.22] for a in range(0,361,15)],.004,"#8d968f r0.35 m0.7"))
PROPS["sec_switch_fan"]=prop(q,script="security/switch/fan")

# Desk and telephone.
q=[s(1.6,.045,.72,0,.715,0,OAK,.008),b(1.5,.1,.6,0,.62,0,OAK),s(.4,.6,.62,.55,.03,0,OAK,.006),*[b(.05,.7,.05,-.74,0,z,OAK) for z in (-.3,.3)],hit(1.5,.7,.6,0,0,-.03)]
for i in range(3): q+=[b(.36,.17,.012,.55,.06+i*.19,.312,"office80_oak",.004),b(.1,.012,.02,.55,.155+i*.19,.322,BR,.003)]
PROPS["sec_switch_desk"]=prop(q,script="security/switch/desk")
q=[b(.24,.05,.2,0,0,0,"#17191a r0.25",.02),b(.2,.05,.13,0,.045,-.03,"#17191a r0.25",.018),b(.03,.035,.05,-.075,.085,-.03,"#17191a r0.25",.008),b(.03,.035,.05,.075,.085,-.03,"#17191a r0.25",.008),
   b(.1,.012,.03,0,.02,.1,IVORY,.002),tube([[-.1,.02,-.02],[-.15,.008,.02],[-.2,.006,-.04],[-.17,.006,-.12],[-.05,.006,-.16]],.005,BLACK)]
PROPS["sec_switch_phone"]=prop(q,script="security/switch/phone")

# An oscilloscope on its own trolley.
q=[hit(.5,1.2,.55,0,0,0),b(.5,.025,.55,0,.75,0,STEEL),b(.5,.025,.55,0,.2,0,STEEL)]
for x in (-.23,.23):
    for z in (-.25,.25): q+=[b(.025,.72,.025,x,.06,z,IRON),cyl(.06,.02,x,.02,z,BLACK,turn=[0,0,90])]
q+=[b(.46,.36,.46,0,.775,0,CASE,.015),b(.43,.33,.01,0,.79,.23,"#22302d r0.45"),lathe([[.09,0],[.108,.0],[.108,.02],[.09,.02],[.09,0]],-.08,.97,.24,BLACK,sides=32,turn=[90,0,0]),
    b(.34,.18,.4,0,.225,0,"#5c4a35 r0.5",.01),b(.12,.02,.03,0,.41,0,BLACK,.004)]
PROPS["sec_switch_scope"]=prop(q,script="security/switch/scope")

# The loom table in the middle: cords laid out to be combed and tied.
q=[s(2.2,.05,.95,0,.8,0,OAK,.008),b(2.06,.08,.82,0,.72,0,OAK),b(2.0,.025,.8,0,.2,0,OAK),hit(2.1,.75,.85,0,0,0),*[b(.07,.72,.07,x,0,z,OAK) for x in (-1.0,1.0) for z in (-.38,.38)]]
for i in range(9):
    z=-.16+i*.026; e=.34*((i-4)/4); q.append(tube([[-.95,.012,e],[-.6,.012,z+.1],[.5,.012,z+.1],[.72,.012,z*2.6+.1],[.98,.012,z*3.4]],.008,("#7a2a22 r0.5","#c9b98a r0.5","#2f5a4c r0.5","#33506b r0.5","#e0a040 r0.5")[i%5],y=.85,sides=6))
q+=[b(.03,.03,.3,x,.85,.05,BLACK,.006) for x in (-.5,-.1,.3)]+[cyl(.012,.05,x,.85,z,BR) for x in (-.6,.5) for z in (-.1,.22)]
q+=[b(.36,.1,.24,-.75,.225,0,STEEL,.008),b(.4,.14,.3,.1,.225,0,"#5c4a35 r0.6",.008),cyl(.24,.1,.75,.225,.05,"#22302d r0.6"),b(.16,.04,.05,.8,.85,-.33,"#a03020 r0.4",.01),cyl(.09,.06,.55,.85,-.34,IVORY)]
PROPS["sec_switch_loom"]=prop(q,script="security/switch/loom")
# Trays of cable under the ceiling, in the room's own coordinates.
q=[]; COL=("#22302d r0.6","#6f2d22 r0.6","#8a7a55 r0.6","#1b1e1d r0.6")
def tray(x0,z0,x1,z1):
    l=abs(x1-x0)+abs(z1-z0); ax=abs(x1-x0)>abs(z1-z0); cx,cz=(x0+x1)/2,(z0+z1)/2
    def B(w,h,d,o,y,c): q.append(b(w,h,d,cx,y,cz+o,c) if ax else b(d,h,w,cx+o,y,cz,c))
    for o in (-.17,.17): B(l,.06,.015,o,3.2,IRON)
    for i in range(6): B(l-.05,.028,.028,-.12+i*.048,3.22,COL[i%4])
    n=int(l/.6)
    for i in range(n+1):
        o=-l/2+i*l/n; q.append(b(.02,.012,.34,cx+o,3.2,cz,IRON) if ax else b(.34,.012,.02,cx,3.2,cz+o,IRON))
    for i in (0,n//2,n): 
        o=-l/2+.1+(l-.2)*i/n
        for e in (-.17,.17): q.append(b(.012,.5,.012,*((cx+o,3.25,cz+e) if ax else (cx+e,3.25,cz+o)),IRON))
tray(19.5,5.0,19.5,14.2); tray(13.0,14.45,19.68,14.45)
for i in range(8): q.append(b(.028,1.0,.028,19.72,2.2,8.55+i*.09,COL[i%4]))
for x in (15.6,16.6,17.6,18.6): q+=[b(.028,.9,.028,x+e,2.34,14.5,COL[j]) for j,e in enumerate((-.1,-.05,0,.05))]
PROPS["sec_switch_trays"]=prop(q)

# Spare parts at the narrow end.
def drum(x,z,d,w,c): return [cyl(d,.03,x,0,z,OAK),cyl(d,.03,x,w,z,OAK),cyl(d*.72,w-.03,x,.03,z,c),hit(d*.8,w+.03,d*.8,x,0,z),cyl(.08,.004,x,w+.03,z,BLACK)]
PROPS["sec_switch_drums"]=prop(drum(-.4,0,.8,.5,"#22302d r0.6")+drum(.45,.1,.62,.4,"#6f2d22 r0.6"),seats=[{"at":[-.4,.53,0],"yaw":0,"size":[.6,.8,.6]}])
q=[hit(.5,1.5,.8,0,0,0)]
for x in (-.22,.22): q+=[b(.035,1.62,.06,x,0,.2,AMBER,turn=[-13,0,0]),b(.03,1.5,.04,x,0,-.22,AMBER,turn=[12,0,0])]
for i in range(4): q.append(b(.42,.025,.12,0,.32+i*.33,.31-i*.075,"#8d968f r0.4 m0.6",.004))
q.append(b(.46,.03,.3,0,1.56,0,AMBER,.006)); PROPS["sec_switch_steps"]=prop(q)

def S(id,kind,x,z,yaw=0,y=None,**k): return P("switch_"+id,kind,x,z,yaw,y,**k)
dx,dz,dy=behind(31.5,.72)
def ondesk(along,out): # A spot on the desk
    a=radians(dy); return dx+along*cos(a)+out*sin(a),dz-along*sin(a)+out*cos(a)
PLACES=on(1,S("patch","sec_switch_patch",19.58,9.2,-90),*[S(f"rack_{i+1}","sec_switch_rack",18.6-i,14.58,180,number=i+1,sings=i==1) for i in range(4)],
  S("fuses","sec_switch_fuses",18.4,4.9,0),S("fan","sec_switch_fan",12.3,14.85,180),
  S("desk","sec_switch_desk",dx,dz,dy),S("phone","sec_switch_phone",*ondesk(-.42,-.05),dy+12,.76),S("lamp","sec_tapes_lamp",*ondesk(.6,-.18),dy,.76),
  S("numbers","document",*ondesk(-.08,.05),dy+6,.763,text="security_switch/numbers"),S("log","document",*ondesk(.25,.08),dy-5,.763,text="security_switch/log"),
  S("stool","sec_tapes_stool",*ondesk(-.1,.85),dy),S("scope","sec_switch_scope",19.55,6.75,-90),S("trays","sec_switch_trays",0,0),
  S("loom","sec_switch_loom",15.9,9.9,75),S("loom_stool","sec_tapes_stool",14.95,10.2,-105),S("poster","sec_tapes_print",19.84,13.4,-90,1.2,picture="security/tapes_poster_looking",width=.7,height=.97),S("drums","sec_switch_drums",9.0,14.3,180),S("steps","sec_switch_steps",14.2,14.35,180),S("crates","sec_tapes_crates",6.1,14.0,82),
  S("chart","sec_tapes_print",*polar(14.62,45),45,1.15,picture="security/switch_chart",width=1.1,height=.8),
  S("warning","sec_tapes_print",17.2,4.69,0,1.35,picture="security/switch_warning",width=.42,height=.56),
  S("files","sec_tapes_files",*behind(52,.6)),S("bin","waste_bin",*ondesk(-1.05,.1),dy),S("clock","wall_clock",19.84,12.3,-90,2.3))
LIGHTS=on(1,Lt("switch_nook_light",10.2,13.6,H-.03,(1.2,.3),.6,5,"#dff0e8"),Lt("switch_patch_light",18.7,9.2,2.75,(.2,.2),.5,3,"#ffd9a0",panel=False))
VIEWS=[V("switch_door",48,15.9,5.4,-160,-6),V("switch_patch",48,17.6,9.2,-90,-6),V("switch_racks",48,16.8,11.6,180,-4),V("switch_fuses",48,18.0,6.7,0,-14),V("switch_fan",48,12.6,12.6,175,4),
  V("switch_desk",48,14.9,9.0,55,-22),V("switch_nook",48,12.2,12.6,115,-8),V("switch_back",48,12.4,11.2,-75,-6),
  V("switch_use",48,17.6,9.2,-90,-6,station="Generated/Props/SwitchPatch/Station",use=True),V("switch_phone_use",48,14.9,9.0,55,-22,station="Generated/Props/SwitchPhone/Station",use=True)]
