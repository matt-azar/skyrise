"""The shell of the security floor: the round tower the elevator comes up in, four
tiers of cells around it, bridges, stairs and the rooms behind the cells.

Angles count from east (+x) toward south (+z). Cell 0 is east and cell 12 west;
both are passages to the wings, on every tier.
"""
from floor_kit import *
from math import cos,sin,tan,radians,pi,sqrt,degrees,atan2
G="security_green"; C="security_cream"; F="security_floor"; IRON="security_iron"; CEIL="security_ceiling"
H=3.75; TOP=5.2; TIERS=4; SIDES=24
TOWER=5.0; GALLERY=10.6; FRONT=12.4; BACK=14.5
STAIR_X=18.35; HALL=4.6; FOOT=2.9 # The flights run from z = FOOT to -FOOT, which leaves 1.6 m at both ends
def polar(r,a): return [r*cos(radians(a)),r*sin(radians(a))]
def side(r,i,n): # The two ends of side i of a ring with n sides, r to their middles
    c=r/cos(pi/n); return polar(c,(i-.5)*360/n),polar(c,(i+.5)*360/n)
def facing(a): return round(degrees(atan2(-cos(radians(a)),-sin(radians(a)))),3) # yaw toward the middle
def tall(t): return TOP if t==TIERS-1 else H
def rnd(p): return [rn(v) for v in p]
def window(id,at,w,h,sill): return {"id":id,"kind":"window","at":at,"width":w,"height":h,"sill":sill}

ROOMS=[]; WALLS=[]; WELLS=[]; STAIRS=[]; DECKS=[]; RAILS=[]; PLACES=[]; LIGHTS=[]; VIEWS=[]
# Rooms in the wings: storey, id, rect, floor. The east ones open off the stairs.
WING=["security_lino"]*3+["pent_parquet"] # The floor of each west room
WEST=["intake","tapes","workshop","warden"]
EAST={(0,"s"):"break_room",(0,"n"):"lockers",(1,"s"):"switch_room",(1,"n"):"watch_room",(2,"n"):"training"}
for t in range(TIERS):
    h=tall(t); hh=None if h==H else h
    n=f"t{t+1}_"
    ground=F if t==0 else F
    ROOMS+=on(t,room(n+"south",[-14.6,1.3,14.6,15],ground,CEIL,hh),room(n+"north",[-14.6,-15,14.6,-1.6],ground,CEIL,hh),
      room(n+"west",[-14.6,-1.6,-1.6,1.3],ground,CEIL,hh),room(n+"east",[1.6,-1.6,14.6,1.3],ground,CEIL,hh),
      room(WEST[t],[-20,-15,-14.6,15],WING[t],CEIL,hh),room(n+"stairs",[14.6,-HALL,20,HALL],ground,CEIL,hh))
    for z,span in (("s",[14.6,HALL,20,15]),("n",[14.6,-15,20,-HALL])):
        if (t,z) in EAST: ROOMS+=on(t,room(EAST[t,z],span,"security_lino",CEIL,hh))
    west_windows=(2.2,.8,.9,2.0)
    WALLS+=on(t,wall(n+"facade_north",[-20,-15],[20,-15],C,thickness=.3,height=h),wall(n+"facade_south",[-20,15],[20,15],C,thickness=.3,height=h),
      wall(n+"facade_west",[-20,-15],[-20,15],C,windows=west_windows if t in (1,3) else None,thickness=.3,height=h),
      wall(n+"facade_east",[20,-15],[20,15],C,thickness=.3,height=h),
      wall(n+"shaft_south",[-1.6,1.3],[1.6,1.3],G,[gap("elevator",1.6,1.2,2.2)],height=h),wall(n+"shaft_west",[-1.6,-1.6],[-1.6,1.3],G,height=h),
      wall(n+"shaft_east",[1.6,-1.6],[1.6,1.3],G,height=h),wall(n+"shaft_north",[-1.6,-1.6],[1.6,-1.6],G,height=h))
    for z,sg in (("s",1),("n",-1)):
        doors=[door(EAST[t,z],2.1)] if (t,z) in EAST else None
        WALLS+=on(t,wall(n+"stairs_"+z,[13.8,sg*HALL],[20,sg*HALL],C,doors,height=h))
    for i in range(SIDES):
        a,c=side(BACK,i,SIDES); length=2*BACK*tan(pi/SIDES)
        WALLS+=on(t,wall(f"{n}back_{i}",rnd(a),rnd(c),G,[gap("way",rn(length/2),1.5,2.4)] if i in (0,12) else None,height=h))
        inner=polar(FRONT/cos(pi/SIDES),(i+.5)*15); outer=polar((BACK+.02)/cos(pi/SIDES),(i+.5)*15)
        WALLS+=on(t,wall(f"{n}rib_{i}",rnd(inner),rnd(outer),G,thickness=.16,height=h))
        if i not in (0,12): PLACES+=on(t,P(f"cell_{t+1}_{i:02d}","sec_cell",*polar((FRONT+BACK)/2,i*15),facing(i*15)))
        else: PLACES+=on(t,P(f"passage_{t+1}_{i:02d}","sec_passage",*polar(FRONT,i*15),facing(i*15)))
    # The wings' own floor, up to the round wall
    def wing(id,mat,first,last,ends): DECKS.extend(on(t,deck(n+id,mat,[rnd(polar((BACK+.06)/cos(pi/SIDES),(i+.5)*15)) for i in range(first,last)]+ends,y=.004,thickness=.012)))
    if t<3: wing("floor_w","security_lino",6,18,[[-14.62,-14.85],[-14.62,14.85]][::1])
    if (t,"s") in EAST: wing("floor_s","security_lino",1,6,[[2.0,14.85],[14.62,14.85],[14.62,HALL]])
    if (t,"n") in EAST: wing("floor_n","security_lino",18,23,[[14.62,-HALL],[14.62,-14.85],[2.0,-14.85]])
    # The tower
    for i in range(12):
        a,c=side(TOWER,i,12); length=2*TOWER*tan(pi/12); mid=rn(length/2)
        way=[gap("way",mid,1.7,2.4)] if i==3 or (t==0 and i==9) else None
        if t==0: WALLS+=on(t,wall(f"{n}tower_{i}",rnd(a),rnd(c),G,way or ([window("slit",mid,1.5,.5,1.75)] if i%2==0 else None),thickness=.24,height=h))
        elif t<3: WALLS+=on(t,wall(f"{n}tower_{i}",rnd(a),rnd(c),G if t==1 else "#40504a r0.5 m0.2",way or [window("glass",mid,2.3,2.3 if t==2 else 1.5,.85 if t==2 else 1.2)],thickness=.12,height=h))
        elif i!=3: RAILS+=on(t,rail(f"{n}tower_rail_{i}",rnd(a),rnd(c),IRON))
    if t:
        DECKS+=on(t,deck(n+"tower",F,ring=(3.3,TOWER+.117,12),y=.004,thickness=.3),deck(n+"gallery",F,ring=(GALLERY,BACK+.097,SIDES),y=.004,thickness=.3),
          deck(n+"bridge",F,[[-1,TOWER+.05],[1,TOWER+.05],[1,GALLERY+.03],[-1,GALLERY+.03]],y=.002,thickness=.22))
        for i in range(SIDES):
            a,c=side(GALLERY+.07,i,SIDES)
            if i!=6: RAILS+=on(t,rail(f"{n}rail_{i}",rnd(a),rnd(c),IRON))
            else: RAILS+=on(t,rail(f"{n}rail_6a",[1.0,rn(a[1])],rnd(a),IRON),rail(f"{n}rail_6b",rnd(c),[-1.0,rn(c[1])],IRON))
        for x in (-1,1): RAILS+=on(t,rail(n+("bridge_w" if x<0 else "bridge_e"),[x*.96,TOWER+.1],[x*.96,GALLERY+.07],IRON))
        RAILS+=on(t,rail(n+"well_side",[STAIR_X-.82,2.4],[STAIR_X-.82,-FOOT],IRON))
        if t==TIERS-1: RAILS+=on(t,rail(n+"well_end",[STAIR_X-.82,2.4],[19.8,2.4],IRON))
        WELLS+=[well(f"stairs_{t}",[STAIR_X-.8,-FOOT,STAIR_X+.8,2.4],t-1,t,IRON)]
        STAIRS+=on(t-1,stairs(f"stairs_{t}",STAIR_X,FOOT,0,1.5,4.0,2*FOOT,"security_iron",rail=IRON))
    # Lights: cool ones over the galleries, warmer in the tower and the wings
    for i in range(12):
        x,z=polar(11.5,i*30+7.5); LIGHTS+=on(t,Lt(f"{n}ring_{i}",x,z,h-.12,(.5,.16),1.0,6.0 if h==H else 7.5,"#cfe6df"))
    for i,(x,z) in enumerate(((3.3,0),(-3.3,0),(0,3.2),(0,-3.4))):
        LIGHTS+=on(t,Lt(f"{n}tower_light_{i}",x,z,H-.08 if t<3 else 3.2,(.6,.6),.8 if t in (1,2) else 1.0,5.0,"#ffd9a0",panel=t<3))
    for i,z in enumerate((-11.5,-7,-2.4,2.4,7,11.5)):
        LIGHTS+=on(t,Lt(f"{n}west_light_{i}",-17.2,z,h-.03,(.3,1.2),1.0 if h==H else 1.4,6.5 if h==H else 8.0,"#ffeccc"))
    LIGHTS+=on(t,Lt(n+"stair_light",16.2,0,h-.03,(1.2,.3),1.0 if h==H else 1.4,6.5 if h==H else 8.0,"#dff0e8"))
    for z,sg in (("s",1),("n",-1)):
        if (t,z) in EAST: LIGHTS+=on(t,Lt(f"{n}east_{z}_1",16.8,sg*8,H-.03,(1.2,.3),.8,6.5,"#ffeccc"),Lt(f"{n}east_{z}_2",14.6,sg*12.2,H-.03,(1.2,.3),.8,6.5,"#ffeccc"))
# The hole between tower and galleries. The decks hide its stepped edge.
T=3.4
for id,r in (("void_e",[T,-T,13,T]),("void_w",[-13,-T,-T,T]),("void_s",[-11,T,11,8]),("void_n",[-11,-8,11,-T]),("void_s2",[-7.5,8,7.5,11.5]),("void_n2",[-7.5,-11.5,7.5,-8])):
    WELLS.append(well(id,r,0,TIERS-1,"none"))

# One cell. Its origin is the middle of its floor and it opens toward the tower (+z).
f=1.05; k=-.95; half=1.6
def bars(x0,x1,n): return [cyl(.028,2.86,x0+(x1-x0)*i/(n-1),.02,f,IRON) for i in range(n)]
CELL=[b(3.3,.9,.2,0,2.85,f,G),b(3.3,.05,.24,0,2.83,f,IRON),b(1.2,.34,.03,0,3.06,f+.115,IRON),  # lintel and sign plate
  *bars(-1.52,-.72,7),*bars(.72,1.52,7),
  *[b(.86,.05,.05,x,y,f,IRON) for x in (-1.12,1.12) for y in (.0,1.25,2.3)],
  b(.07,2.85,.07,-.68,0,f,IRON),b(.07,2.85,.07,.68,0,f,IRON),
  hit(.92,2.8,.08,-1.13,0,f),hit(.92,2.8,.08,1.13,0,f),
  # the bank: a steel case with twelve deep-set tubes. spot() in screen_wall.gd says where the glass is, for the wall of screens
  s(2.96,3.01,.34,0,.0,k+.2,"#1b2422 r0.6"),
  b(2.96,.07,.42,0,3.01,k+.24,IRON),b(2.96,.62,.5,0,0,k+.28,"#33433e r0.55"),b(2.8,.04,.3,0,.63,k+.46,"#26312e r0.4"),
  *[b(.9,.555,.06,x,y,k+.38,"#0c1110 r0.35",.03) for x in (-.94,0,.94) for y in (.73,1.3,1.87,2.44)],
  *[cyl(.045,.02,-1.2+i*.12,.675,k+.52,"#c9c2ae r0.4") for i in range(4)],
  *[b(.05,.02,.05,.75+i*.11,.67,k+.5,c) for i,c in enumerate(("#8c2f22 r0.5","#c9c2ae r0.5","#c9c2ae r0.5","#3f6b4a r0.5"))]]
STOOL=[cyl(.36,.05,.95,.43,.35,"#2c2a26 r0.6"),cyl(.05,.43,.95,0,.35,IRON),cyl(.34,.03,.95,0,.35,IRON),hit(.3,.45,.3,.95,0,.35)]
PASSAGE=[b(3.3,.9,.2,0,2.85,0,G),b(3.3,.05,.24,0,2.83,0,IRON),b(1.6,.34,.03,0,3.06,.115,IRON)]
def inlay():
    made=[]
    for i in range(24):
        a=(i+.5)*15; x,z=polar(8.9,a); made.append(b(6.6,.004,.05,x,.002,z,"security_iron",turn=[0,-a,0]))
    for r,w in ((5.7,.12),(8.2,.05),(11.9,.12)):
        for i in range(48):
            x,z=polar(r,i*7.5); made.append(b(2*r*tan(pi/48)+.004,.004,w,x,.003,z,"brass",turn=[0,90-i*7.5,0]))
    return made
PROPS={"sec_cell":prop(CELL+STOOL,seats=[{"at":[.95,.49,.35],"yaw":180,"size":[.42,.9,.42]}]),
 "sec_passage":prop(PASSAGE),"sec_inlay":prop(inlay()),
 "sec_net":prop([],script="security/net"),"sec_wall":prop([],script="security/screen_wall")}
PLACES+=[P("net","sec_net",3.2,-3.0),P("wall","sec_wall",0,0),P("inlay","sec_inlay",0,0)]
def V(name,level,x,z,yaw,pitch=0,y=1.67,**k): return {"name":"security_"+name,"level":level,"at":[x,y,z],"yaw":yaw,"pitch":pitch,**k}
VIEWS+=[V("arrival",47,0,3.4,180,8),V("yard",47,9.5,6.5,55,22),V("gallery",49,11.5,3.0,70,-6),V("eye",49,0,3.6,180,-4),V("top",50,-7.9,-8.2,-135,-28),
 V("cell",48,0,11.6,180,0),V("stairs",48,16,3.6,-20,-10),V("bridge",48,0,10.9,0,-8)]
