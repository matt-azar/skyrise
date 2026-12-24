"""The guards' classroom on the third tier (level 49), north-east: rows of desks
before a screen, the Observation Examination, slides, a blackboard and a register."""
from base import *
WD="#7a4e2e r0.45"; DWD="#54331e r0.4"; DGRN="#24423a r0.4"; GRN="#3f6b5c r0.45"; STEEL="#9aa09c r0.4 m0.7"; BLK="#1a1c1b r0.45"; CRM="#d8cfb4 r0.5"; CARD="#b08a58 r0.9"
T="security/training/"
def disc(d,t,x,y,z,mat): return cyl(d,t,x,y-t/2,z,mat,turn=[90,0,0])
# The desk's front is +z and its owner sits behind it, facing the same way.
def pupil(lid):
    o=[hit(.66,.76,.46,0,0,0),b(.64,.012,.44,0,.652,0,DWD),*[b(.02,.09,.44,x,.652,0,DWD) for x in (-.31,.31)],*[b(.64,.09,.02,0,.652,z,DWD) for z in (-.21,.21)],
       *[tube([[0,.65,.18],[0,.02,.2],[0,.012,-.2],[0,.65,-.18]],.013,DGRN,x) for x in (-.29,.29)],tube([[-.29,.3,.19],[.29,.3,.19]],.01,DGRN,sides=6),
       # the chair
       hit(.4,.44,.38,0,0,-.62),hit(.4,.42,.05,0,.44,-.82),b(.4,.022,.38,0,.43,-.6,WD,.01),b(.38,.15,.02,0,.68,-.81,WD,.008,turn=[-6,0,0]),b(.38,.06,.02,0,.55,-.8,WD,.008,turn=[-6,0,0]),
       *[tube([[0,0,.18],[0,.43,.15],[0,.43,-.16],[0,0,-.2]],.012,DGRN,x,0,-.6) for x in (-.18,.18)],*[tube([[0,.43,-.17],[0,.84,-.225]],.012,DGRN,x,0,-.6) for x in (-.18,.18)]]
    if not lid: o+=[b(.66,.022,.46,0,.742,0,"#8a6038 r0.4",.005)]
    return o
SEATS=[{"at":[0,.455,-.58],"yaw":0,"size":[.42,.95,.42]}]
SCREEN=[b(2.76,.09,.1,0,2.84,.03,GRN,.02),b(2.72,1.72,.02,0,1.12,.02,"#d5d2c4 r0.95"),b(2.76,.03,.035,0,1.1,.028,STEEL),*[b(.08,1.72,.008,x,1.12,.047,"#15191a r0.9") for x in (-1.32,1.32)],*[b(2.72,.05,.008,0,y,.047,"#15191a r0.9") for y in (1.12,2.79)],cyl(.02,.1,0,1.0,.03,BLK),*[b(.05,.12,.1,x,2.86,.0,"security_iron") for x in (-1.2,1.2)]]
CONSOLE=[s(1.05,.05,.46,0,.92,0,WD,.008),s(.99,.9,.36,0,.02,-.02,DWD,.006),b(.95,.7,.012,0,.1,.166,WD,.005),b(.95,.7,.012,0,.1,-.205,WD,.005),b(.7,.09,.004,0,.6,-.213,"#24423a r0.4"),b(.58,.012,.24,-.08,.97,.09,"#2b3a36 r0.4 m0.3",.004),b(.26,.012,.2,.36,.962,.06,BLK,.004),
 *[b(.27,.02,.008,.36,.962,z,STEEL) for z in (-.045,.165)],b(.66,.05,.02,-.02,1.0,-.2,"#e6dcbc r0.6",turn=[-14,0,0]),disc(.12,.012,0,.5,.176,"brass"),disc(.05,.016,0,.5,.18,GRN),cyl(.022,.02,-.34,.975,.02,"#a03a2a r0.3 g0.7"),*[cyl(.03,.02,-.02+.09*i,.975,.02,BLK) for i in range(3)]]
BOARD=[b(2.6,1.2,.02,0,1.02,.018,"#1f3029 r0.95"),b(2.74,.07,.05,0,.955,.03,WD,.01),b(2.74,.07,.05,0,2.215,.03,WD,.01),*[b(.07,1.3,.05,x,.96,.03,WD,.01) for x in (-1.335,1.335)],b(2.6,.02,.1,0,.945,.08,WD,.006),b(2.6,.025,.012,0,.95,.128,WD),b(.16,.04,.05,.9,.965,.08,"#6b4a30 r0.9",.01),b(.16,.015,.052,.9,.962,.08,"#c9c6b8 r1"),
 *[cyl(.013,.06,.3+i*.09,.965,.08,m,turn=[0,0,90]) for i,m in enumerate(("#e9ebe2 r1","#f0c860 r1","#ea9a86 r1"))]]
PROJ=[hit(.46,.95,.6,0,0,0),*[b(.46,.02,.6,0,y,0,WD,.006) for y in (.3,.88)],*[cyl(.022,.88,x,.03,z,STEEL) for x in (-.2,.2) for z in (-.27,.27)],*[cyl(.05,.03,x,0,z,BLK) for x in (-.2,.2) for z in (-.27,.27)],
 b(.3,.17,.36,0,.92,0,"#8f9c92 r0.4",.02),b(.31,.02,.37,0,1.0,0,BLK,.004),b(.24,.05,.02,0,.945,.18,BLK),*[b(.2,.006,.004,0,.95+.014*i,.192,STEEL) for i in range(3)],cyl(.075,.09,.0,.975,-.21,BLK,turn=[90,0,0]),*[cyl(.03,.02,x,.9,z,BLK) for x in (-.12,.12) for z in (-.14,.14)],
 b(.05,.05,.02,.155,1.0,.04,"#a5402c r0.4",.004),*[b(.32,.05,.24,0,.32+.055*i,0,m,.004) for i,m in enumerate((CARD,"#3f6b5c r0.7","#a5604a r0.7"))],tube([[.1,.9,.19],[.18,.5,.31],[.1,.01,.36],[.0,.008,.8]],.006,BLK)]
PROJ=[q for q in PROJ if not (q.get("shape")=="tube")]+[tube([[.1,.93,.18],[.18,.5,.31],[.1,.01,.34]],.006,BLK)]
TEACH=[s(1.5,.045,.72,0,.735,-.02,WD,.01),s(.44,.7,.6,.48,.03,-.02,DWD,.006),b(.42,.012,.5,-.42,.779,.06,"#24423a r0.6"),b(.46,.014,.324,-.42,.7805,.06,"#8c3526 r0.7",.004),b(1.02,.4,.02,-.24,.33,-.32,DWD),*[s(.05,.735,.05,-.7,0,z,DWD) for z in (-.33,.29)],
 *[q for y in (.1,.33) for q in (b(.4,.2,.014,.48,y,.285,WD,.005),b(.1,.016,.02,.48,y+.13,.297,"brass",.005))],b(.22,.03,.3,.05,.78,-.1,"#efe8d2 r0.8",turn=[0,8,0]),b(.21,.02,.29,.05,.81,-.1,"#e6dcbc r0.8",turn=[0,-5,0]),
 sph(.075,.068,.075,.2,.78,.2,"#9a3322 r0.3"),cyl(.004,.02,.2,.843,.2,"#4a3018 r0.8"),b(.03,.02,.8,.66,.78,-.05,WD,.008),cyl(.11,.01,-.62,.78,-.24,GRN),cyl(.06,.16,-.62,.79,-.24,STEEL),*[cyl(.007,.15,-.62+.012*i,.84,-.24+.008*(i%3),m,turn=[4*i-6,0,7-4*i]) for i,m in enumerate(("#e0a040 r0.5","#a03a2a r0.5","#25356b r0.5","#e0a040 r0.5"))]]
TCHAIR=[hit(.46,.45,.44,0,0,0),hit(.44,.5,.06,0,.45,-.22),b(.46,.05,.44,0,.42,0,DWD,.015),*[cyl(.035,.42,x,0,z,DWD) for x in (-.19,.19) for z in (-.18,.18)],*[b(.035,.52,.03,x,.45,-.215,DWD,.008,turn=[-5,0,0]) for x in (-.19,-.095,0,.095,.19)],b(.46,.08,.035,0,.93,-.255,DWD,.012,turn=[-5,0,0])]
HONOR=[b(1.2,1.03,.03,0,-.515,0,DWD,.01),b(1.26,.06,.06,0,.5,.01,WD,.01),b(1.26,.05,.05,0,-.54,.01,WD,.01),prism([[-.3,0],[.3,0],[.2,.09],[0,.15],[-.2,.09]],.03,0,.555,.01,WD)]
VIG=[s(.6,.04,.5,0,.87,.04,WD,.008),*[s(.05,.87,.05,x,0,z,DWD) for x in (-.25,.25) for z in (-.16,.24)],s(.42,.6,.24,0,.91,0,"#5d7f8a r0.45",.02),b(.36,.22,.01,0,1.08,.122,"#141a18 r0.4",.008),disc(.11,.012,0,1.375,.122,BLK),b(.28,.045,.006,0,1.445,.121,"#e6dcbc r0.6"),b(.12,.02,.12,0,.91,.24,BLK,.006)]
VIG=[q for q in VIG]
HOOKS=[b(2.0,.12,.025,0,1.6,.012,WD,.006),*[tube([[0,0,0],[0,-.02,.05],[0,.03,.075]],.007,"brass",x,1.66,.025,sides=6) for x in (-.85,-.51,-.17,.17,.51,.85)],
 # two coats and a cap
 *[q for x,m in ((-.51,"#26352f r0.95"),(.17,"#2c3140 r0.95")) for q in (lathe([[.13,0],[.15,.02],[.12,.5],[.13,.72],[.06,.84],[.02,.87]],x,.76,.1,m,16),b(.09,.6,.08,x-.17,.86,.1,m,.03,turn=[0,0,-5]),b(.09,.6,.08,x+.17,.86,.1,m,.03,turn=[0,0,5]),*[sph(.014,.014,.008,x,1.0+.12*i,.225,"brass",8) for i in range(4)])],
 lathe([[.1,0],[.12,.01],[.125,.05],[.1,.075],[0,.08]],.85,1.68,.11,"#26352f r0.9",20),lathe([[.02,0],[.14,.004],[.14,.01],[.0,.012]],.85,1.675,.15,BLK,20)]
CUPB=[s(1.1,1.9,.02,0,0,-.2,DWD),*[s(.03,1.9,.42,x,0,0,WD) for x in (-.55,.55)],*[b(1.08,.025,.4,0,y,-.01,DWD,solid=True) for y in (.06,.5,.95,1.4)],s(1.16,.04,.46,0,1.88,0,WD,.008),b(1.1,.06,.4,0,0,0,DWD),
 *[b(.055,.24+.02*(i%3),.2,-.45+i*.06,.975,-.04,m,.004) for i,m in enumerate(("#8c3526 r0.7","#3f6b5c r0.7","#c9b27a r0.7","#2d4d66 r0.7","#8c3526 r0.7","#6b4a30 r0.7","#3f6b5c r0.7"))],
 *[b(.3,.05,.24,.25,.525+.052*i,-.02,m,.004) for i,m in enumerate(("#e6dcbc r0.8","#c9b27a r0.8","#e6dcbc r0.8"))],b(.36,.24,.28,-.25,.525,-.02,CARD,.006),*[cyl(.07,.1,.05+i*.11,.975,-.02,m) for i,m in enumerate(("#e9ebe2 r0.9","#f0c860 r0.9","#ea9a86 r0.9","#e9ebe2 r0.9"))],
 *[b(.22,.012,.3,-.3+.04*(i%2),1.427+i*.014,0,"#efe8d2 r0.8") for i in range(6)],sph(.2,.2,.2,.2,1.47,0,"#7fa595 r0.3"),cyl(.12,.03,.2,1.425,0,DWD),b(.4,.3,.3,.2,.085,0,"#7f8f84 r0.8",.006),b(.36,.26,.28,-.28,.085,0,CARD,.006),*[cyl(.045,1.1,-.3+i*.12,1.965,-.02+.03*i,"#e6dcbc r0.8",turn=[0,80,90]) for i in range(0)],b(.5,.22,.3,-.2,1.92,0,CARD,.006),b(.36,.14,.28,.3,1.92,0,"#a5604a r0.8",.006)]
STACK=[hit(.44,.95,.5,0,0,0)]
for i in range(4): STACK+=[b(.4,.022,.38,0,.43+.09*i,.02*i,WD,.01),b(.38,.13,.02,0,.68+.09*i,-.2+.02*i,WD,.008,turn=[-6,0,0]),*[tube([[0,0 if i==0 else .35,.18],[0,.43,.15],[0,.43,-.16],[0,.8,-.21]],.01,DGRN,x,.09*i,.02*i,sides=6) for x in (-.18,.18)]]
STACK+=[cyl(.02,.43,x,0,-.17,DGRN) for x in (-.18,.18)]
MODEL=[hit(.5,1.0,.5,0,0,0),b(.5,.03,.5,0,.72,0,WD,.006),*[cyl(.03,.72,x,0,z,DWD) for x in (-.2,.2) for z in (-.2,.2)],lathe([[0,0],[.13,0],[.13,.02],[.03,.04],[.02,.1],[.02,.16],[0,.16]],0,.75,0,"brass"),
 sph(.34,.34,.34,0,.88,0,"#efe9da r0.2",28)]
PIPES=[*[cyl(.05,3.0,0,.0,0,CRM,turn=[0,0,90]) for i in range(0)]]
RAD=[hit(1.2,.72,.16,0,0,.02),*[b(.07,.62,.12,-.52+i*.095,.1,.02,CRM,.03) for i in range(12)],tube([[-.56,.18,0],[.56,.18,0]],.02,CRM,0,0,.02),tube([[-.56,.6,0],[.56,.6,0]],.02,CRM,0,0,.02),*[b(.04,.1,.1,x,0,.02,CRM) for x in (-.5,.5)],cyl(.04,.05,.6,.17,.02,"#a03a2a r0.4",turn=[0,0,90])]
PROPS={"sec_training_desk":prop(pupil(True),script=T+"desk",seats=SEATS),"sec_training_desk_plain":prop(pupil(False),seats=SEATS),"sec_training_screen":prop(SCREEN,script=T+"screen"),
 "sec_training_console":prop(CONSOLE,script=T+"console"),"sec_training_blackboard":prop(BOARD,script=T+"blackboard"),"sec_training_projector":prop(PROJ,script=T+"projector"),
 "sec_training_teacher":prop(TEACH,script=T+"teacher"),"sec_training_chair":prop(TCHAIR,seats=[{"at":[0,.475,.02],"yaw":0,"size":[.48,1.0,.48]}]),
 "sec_training_honors":prop(HONOR,script=T+"honors"),"sec_training_vigilance":prop(VIG,script=T+"vigilance"),"sec_training_hooks":prop(HOOKS),"sec_training_cupboard":prop(CUPB,script=T+"cupboard"),
 "sec_training_stack":prop(STACK),"sec_training_eye":prop(MODEL,script=T+"eye_model"),"sec_training_radiator":prop(RAD),"sec_training_paper":prop([],script=T+"paper"),
 "sec_training_print":prop([],script="security/workshop/print"),"sec_training_sign":prop([],script="security/workshop/sign")}
def out(i,along=0,off=.12):
    a=i*15; x,z=polar(BACK+off,a); return x-along*sin(radians(a)),z+along*cos(radians(a)),facing(a)+180
def doc(id,text,x,z,y,yaw=0,standing=False,fixed=False):
    st={"text":"security_training/"+text}
    if standing: st["standing"]=True
    if fixed: st["fixed"]=True
    return P("training_"+id,"document",x,z,yaw,y,**st)
N=-14.85; E=19.85; S=-4.7
DESKS=[(12.3,-10.1,0),(13.7,-10.1,"IVY"),(18.0,-10.1,"p2"),(19.2,-10.1,1),(13.7,-8.4,2),(18.0,-8.4,3),(19.2,-8.4,4),(14.2,-6.7,"p3"),(18.0,-6.7,5),(19.2,-6.7,0)]
def poster(id,index,x,z,yaw,remark,y=1.75,w=.56): return P("training_"+id,"sec_training_print",x,z,yaw,y,sheet="res://art/textures/security/training_posters.png",index=index,width=w,height=round(w*724/512,3),remark=remark)
PLACES=on(2,
 P("training_screen","sec_training_screen",15.9,N),P("training_console","sec_training_console",15.9,-12.2),P("training_blackboard","sec_training_blackboard",12.6,N),
 P("training_projector","sec_training_projector",15.9,-8.6),P("training_teacher","sec_training_teacher",12.7,-12.35),P("training_teacher_chair","sec_training_chair",12.6,-13.05),
 P("training_honors","sec_training_honors",18.5,N+.02,0,1.85),P("training_clock","wall_clock",15.9,N+.03,0,3.25),
 *[P(f"training_desk_{i+1}","sec_training_desk" if isinstance(k,int) else "sec_training_desk_plain",x,z,180,**({"inside":k} if isinstance(k,int) else {})) for i,(x,z,k) in enumerate(DESKS)],
 P("training_paper_ivy","sec_training_paper",13.7,-10.08,0,.766,text="security_training/exam_ivy"),P("training_paper_reeves","sec_training_paper",18.0,-10.06,8,.766,text="security_training/exam_reeves"),P("training_paper_cat","sec_training_paper",14.2,-6.66,-14,.766,text="security_training/exam_blank"),
 P("training_vigilance","sec_training_vigilance",E-.28,-12.6,-90),P("training_eye","sec_training_eye",10.4,-14.4),P("training_cupboard","sec_training_cupboard",9.2,N+.23),P("training_stack","sec_training_stack",8.1,-14.45,20),
 P("training_hooks","sec_training_hooks",18.2,S,180),P("training_radiator","sec_training_radiator",E-.1,-11.35,-90),P("training_bin","waste_bin",17.35,-14.5),P("training_bin_door","waste_bin",16.95,S-.3),
 poster("poster_slogan",0,*[E,-5.9],-90,"SOMEBODY IS LOOKING AFTER YOU. One of the windows is a different color today."),poster("poster_posture",1,E,-7.5,-90,"The chair has a back. So do you."),poster("poster_tea",2,E,-9.1,-90,"Twenty inches. There is a string in one of the desks."),
 poster("poster_blink",3,*out(22,0,.11)[:2],out(22)[2],"Step 2 is the one people forget."),poster("poster_slogan_b",0,*out(21,.0,.11)[:2],out(21)[2],"There is no such thing as too many of these. Office order 12."),
 P("training_name","sec_training_sign",18.2,S,180,2.2,text="SILENCE.  IT IS LISTENING TOO.",width=1.7,height=.17,letters=.085),P("training_course","sec_training_sign",12.6,N,0,2.62,text="TRAINING OFFICE",width=1.5,height=.2,letters=.12),
 P("training_vig_name","sec_training_sign",E,-12.6,-90,1.98,text="VIGILANCE TESTER",width=.9,height=.12,letters=.06),
 doc("syllabus","syllabus",12.66,-12.42,.832,8),doc("notice","notice",14.4,S,1.6,180,True,True),doc("roll_note","roll_note",15.42,-12.12,.974,-12),doc("eye_card","eye_card",10.4,N+.01,1.62,0,True,True),
)
LIGHTS=on(2,Lt("training_board_light",12.6,-13.6,3.3,(1.6,.06),.6,3.2,"#ffeccc",panel=False),Lt("training_front_light",10.2,-13.4,3.72,(1.2,.3),.7,5,"#ffeccc"),Lt("training_back_light",18.6,-6.2,3.72,(1.2,.3),.6,5,"#ffeccc"))
G_="Generated/Props/Training"
VIEWS=[V("training_door",49,16.0,-5.2,8,-6),V("training_front",49,14.6,-11.2,40,-6),V("training_rows",49,16.4,-13.6,170,-14),V("training_east",49,16.6,-9.4,-100,-8),V("training_pocket",49,12.0,-11.3,60,-10),V("training_desk",49,13.75,-9.2,-3,-34),
 V("training_teacher",49,12.7,-11.3,5,-30),V("training_curve",49,17.2,-12.2,120,-8),
 V("training_use_exam",49,0,0,0,0,fov=36,station=G_+"Console/Station",use=True),V("training_use_slides",49,0,0,0,0,fov=34,station=G_+"Projector/Station",use=True),V("training_use_board",49,0,0,0,0,fov=52,station=G_+"Blackboard/Station",use=True),V("training_use_register",49,0,0,0,0,fov=44,station=G_+"Teacher/Station",use=True)]
