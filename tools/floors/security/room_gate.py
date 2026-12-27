"""The gatehouse, in the foot of the tower: a ring about 3 m wide around the
elevator, with a door to the south and one to the north. Both stay clear.
"""
from base import *
from made_things import carton,file_box,made,standing_book,stored
BR="hotel_brass"; W="office80_oak"; DW="#3a2a1e r0.5"; BAKE="#1c1a18 r0.22"
S1="security/gate/"; INSIDE=TOWER-.12
def wall_at(i,along=0,off=.0): # On side i of the tower's wall, `along` metres to the viewer's right
    a=i*30; yaw=facing(a); x,z=polar(INSIDE-off,a); return x+along*cos(radians(yaw)),z-along*sin(radians(yaw)),yaw
def G1(id,kind,i,along=0,off=0,y=None,**k):
    x,z,yaw=wall_at(i,along,off); return P("gate_"+id,kind if not kind.startswith(".") else "sec_gate_"+kind[1:],x,z,yaw,y=y,**k)
COUNTER=[s(2.0,.98,.5,0,.06,0,G,.0),b(2.02,.08,.46,0,0,0,"security_iron"),s(2.12,.045,.62,0,1.04,0,DW,.012),b(2.125,.01,.625,0,1.035,0,BR),*[b(.56,.6,.02,x,.26,.255,W,.008) for x in (-.65,0,.65)],*[b(.62,.66,.012,x,.23,.252,DW) for x in (-.65,0,.65)],
 b(1.9,.03,.36,0,.5,-.2,DW),b(1.2,.09,.012,0,.9,.256,BR)]
COUNTER[0]=s(2.0,.98,.4,0,.06,.05,"security_green")
STOOL=[cyl(.36,.05,0,.62,0,"#1d4a36 r0.4"),cyl(.37,.012,0,.612,0,BR),*[tube([[.14*cos(a),.62,.14*sin(a)],[.2*cos(a),0,.2*sin(a)]],.014,DW) for a in (pi/4,3*pi/4,5*pi/4,7*pi/4)],lathe([[.17,0],[.18,0],[.18,.014],[.17,.014]],0,.22,0,BR,24),hit(.3,.62,.3,0,0,0)]
RACK=[b(2.04,1.0,.03,0,1.05,.015,DW,.008),b(2.06,.03,.1,0,2.05,.05,DW,.008),b(2.06,.03,.1,0,1.03,.05,DW,.008)]
PHONE=[b(.26,.5,.03,0,1.2,.015,DW,.01),b(.21,.29,.1,0,1.29,.08,BAKE,.025),b(.17,.02,.03,0,1.585,.1,BAKE,.008),*[b(.018,.05,.04,x,1.575,.12,BAKE,.006) for x in (-.05,.05)]]
DIAGRAM=[b(2.3,1.86,.05,0,.72,.025,DW,.012),b(2.24,1.8,.012,0,.75,.05,BR),b(2.2,.05,.09,0,.68,.05,DW,.01)]
BENCH=[s(1.5,.05,.38,0,.42,.0,W,.01),*[s(.05,.42,.34,x,0,0,"security_iron") for x in (-.6,.6)],b(1.5,.1,.03,0,.7,-.17,W,.01),b(1.5,.1,.03,0,.56,-.17,W,.01),*[b(.04,.4,.03,x,.42,-.18,"security_iron") for x in (-.6,.6)]]
HEATER=[s(.5,.05,.2,0,0,0,"security_iron"),s(.5,.42,.03,0,.05,-.07,"#7a8a80 r0.3 m0.5"),*[s(.03,.42,.16,x,.05,0,"security_iron") for x in (-.24,.24)],*[tube([[-.23,y,.07],[.23,y,.07]],.003,"chrome") for y in (.1,.18,.26,.34,.42)],b(.54,.02,.2,0,.47,0,"security_iron")]
BELL=[b(.16,.34,.03,0,1.95,.015,DW,.01),tube([[0,2.22,.03],[0,2.26,.12],[0,2.24,.24]],.014,BR),b(.05,.05,.03,0,2.0,.03,BR)]
MAT=[b(1.5,.012,.9,0,0,0,"#2c2a24 r1"),b(1.4,.014,.8,0,0,0,"#4a5a44 r1")]
HOOKS=[b(.9,.1,.025,0,1.72,.012,DW,.006),*[tube([[x,1.76,.02],[x,1.75,.09],[x,1.8,.11]],.007,BR) for x in (-.33,-.11,.11,.33)]]
SIDE=2*INSIDE*tan(pi/12)
DADO=[b(SIDE,1.12,.008,0,0,.004,"#2f5446 r0.5"),b(SIDE,.03,.011,0,1.12,.0055,"#c99a3e r0.5"),b(SIDE,.1,.016,0,0,.008,"#1c2a26 r0.5")]
BUCKETS=[b(1.0,.08,.03,0,1.3,.015,DW,.006),*[q for x in (-.3,0,.3) for q in (tube([[x,1.34,.02],[x,1.33,.1],[x,1.36,.12]],.007,"security_iron"),tube([[x-.1,1.12,.12],[x-.07,1.27,.12],[x,1.335,.12],[x+.07,1.27,.12],[x+.1,1.12,.12]],.004,"security_iron"),
 lathe([[0,0],[.075,0],[.108,.22],[.1,.22],[.098,.19],[0,.19]],x,.9,.12,"#9a2f22 r0.4",20),cyl(.19,.004,x,1.088,.12,"#c8b07c r1"))]]
PIGEON=[b(1.3,.9,.02,0,.95,.01,DW),*[b(.02,.9,.26,-.64+.32*i,.95,.13,W) for i in range(5)],*[b(1.3,.02,.26,0,.95+.29*i,.13,W) for i in range(4)],
 *carton(.2,.14,.18,-.48,.971,.13,seed=2),*stored("carton_print",.16,.18,.18,.16,1.551,.13),*file_box(.2,.14,.18,.48,1.261,.13,0,"green"),
 *[b(w,h,.18,x,y,.13,c,.006) for x,y,w,h,c in ((-.16,1.26,.24,.05,"#e8e0cc r0.9"),(-.16,1.31,.2,.04,"#c8b48a r0.9"),(.48,.97,.26,.03,"#dcd2b8 r0.9"),(-.48,1.55,.24,.03,"#efe8d6 r0.9"))],
 *[q for i,c in enumerate(("red","blue","gray","brown","green")) for q in standing_book(.034+.006*(i%3),.2+.013*(i*2%3),.16,.06+.043*i,.981,.16,c,"plain" if i%2 else "bands")]]
SCALE=[s(.42,.07,.5,0,0,.05,"#d8d2c0 r0.35",.02),b(.3,.012,.34,0,.07,.1,"#1c1a18 r0.9"),lathe([[0,0],[.06,0],[.04,.05],[.035,1.1],[0,1.1]],0,.06,-.14,"#d8d2c0 r0.35",20),hit(.12,1.3,.12,0,0,-.14),
 cyl(.34,.09,0,1.17,-.14,"#d8d2c0 r0.35",turn=[90,0,0]),cyl(.3,.012,0,1.21+.0,-.094,"#f4efe0 r0.4",turn=[90,0,0]),*[b(.004,.02,.002,.125*sin(i*pi/12),1.33+.125*cos(i*pi/12)-.01-.116+.0,-.086,BAKE,turn=[0,0,-15*i]) for i in ()]]
PROPS={"sec_gate_dado":prop(DADO),"sec_gate_buckets":prop(BUCKETS),"sec_gate_pigeonholes":prop(PIGEON),"sec_gate_scale":prop(SCALE,script=S1+"scale"),
 "sec_gate_counter":prop(COUNTER),"sec_gate_stool":prop(STOOL,seats=[{"at":[0,.67,0],"size":[.4,1.1,.4]}]),"sec_gate_book":prop([],script=S1+"book"),"sec_gate_intercom":prop([],script=S1+"intercom"),
 "sec_gate_keys":prop(RACK,script=S1+"keys"),"sec_gate_phone":prop(PHONE,script=S1+"phone"),"sec_gate_diagram":prop(DIAGRAM,script=S1+"diagram"),"sec_gate_bench":prop(BENCH,seats=[{"at":[x,.47,.02],"size":[.7,1.0,.4]} for x in (-.37,.37)]),
 "sec_gate_heater":prop(HEATER,script=S1+"heater"),"sec_gate_bell":prop(BELL,script=S1+"bell"),"sec_gate_mat":prop(MAT),"sec_gate_hooks":prop(HOOKS,[model("basement_coat_navy",-.33,1.8,.09),model("basement_guard_cap_navy",.11,1.71,.13)]),
 "sec_gate_frame":prop([b(.7,.88,.02,0,-.44,.008,"security_iron",.006),*[cyl(.03,.012,x,y-.006,.02,BR,turn=[90,0,0]) for x in (-.325,.325) for y in (-.41,.41)]])}
cx,cyaw=3.4,-90
def top(id,kind,lx,lz,turn=0,y=1.085,**k): # On the counter: +x is the visitor's right, +z their side
    return P("gate_"+id,kind,cx-lz,lx,cyaw+turn,y=y,**k)
PLACES=[*[G1(f"dado_{i}",".dado",i) for i in range(12) if i not in (3,9)],G1("buckets",".buckets",4),G1("pigeonholes",".pigeonholes",10,.1,y=-.37),G1("scale",".scale",2,.35,.25),
 G1("slogan_south","sec_workshop_sign",3,0,.012,2.93,text="SOMEBODY IS LOOKING AFTER YOU.",width=1.5,height=.4,letters=.085),G1("slogan_north","sec_workshop_sign",9,0,.012,2.93,text="PLEASE SHOW YOUR PASS.",width=1.5,height=.4,letters=.085),
 P("gate_counter","sec_gate_counter",cx,0,cyaw),P("gate_stool","sec_gate_stool",4.3,.35,-90),top("book","sec_gate_book",.05,.03),top("intercom","sec_gate_intercom",-.62,.0),top("desk_bell","desk_bell",.72,.12),
 top("post","document",.6,-.14,186,text="security_gate/post"),top("counter_lamp","office80_banker_lamp",-.93,-.12,20),
 G1("keys",".keys",1),G1("keys_notice","document",1,0,.012,.92,text="security_gate/keys",standing=True,fixed=True),G1("phone",".phone",11,.1),G1("heater",".heater",0,-1.0,.25),
 G1("diagram",".diagram",5),G1("bench",".bench",6,0,.25),G1("rules_frame",".frame",7,-.3,0,1.55),G1("rules","document",7,-.3,.024,1.55,text="security_gate/rules",standing=True,fixed=True),
 G1("hooks",".hooks",7,.62),G1("umbrellas","hotel_umbrella_stand",8,-.2,.35),P("gate_bell","sec_gate_bell",-1.7,-.2,-90),P("gate_clock","wall_clock",1.71,-.2,90,y=2.6),
 P("gate_mat_south","sec_gate_mat",0,4.2),P("gate_mat_north","sec_gate_mat",0,-4.2)]
LIGHTS=[Lt("gate_counter_glow",3.6,0,2.4,(.3,.3),.6,3.2,"#ffcf94",panel=False),Lt("gate_diagram_glow",-3.0,1.75,2.7,(.3,.3),.6,3.0,"#ffe2b8",panel=False)]
VIEWS=[V("gate_counter",47,1.9,2.4,-50,-10),V("gate_guard",47,4.4,.5,95,-18),V("gate_diagram",47,-2.0,1.0,112,-2),V("gate_west",47,-1.95,2.4,35,-4),V("gate_north",47,-2.6,-2.9,-80,-6),V("gate_south",47,-2.2,-1.9,178,-6),V("gate_keys",47,2.6,1.6,-120,2),V("gate_phone",47,2.9,-1.7,-55,-4),V("gate_book",47,2.65,.1,-90,-42)]
