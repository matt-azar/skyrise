"""The lamp deck, on top of the tower: the great searchlight on its ring rail,
and what the lamp watch keeps up there. Everything stands along the railing.
"""
from base import *
from made_things import carton,file_box,made,standing_book,stored
BR="hotel_brass"; GRAY="#5d6b66 r0.5 m0.3"; WOOD="#8a8272 r0.95"; CANVAS="#7c8a7c r0.98"
S4="security/lamp/"; RING=3.9; HIGH=3.5
def out(a,r=4.3): # At angle `a`, with +Z toward the middle
    x,z=polar(r,a); return x,z,facing(a)
def rail_ring():
    made=[]
    for i in range(24):
        a=(i+.5)*15; x,z=polar(RING,a)
        made+=[b(2*(RING+.05)*tan(pi/24)+.01,.05,.09,x,HIGH,z,"security_iron",turn=[0,90-a,0]),b(2*(RING+.05)*tan(pi/24)+.01,.012,.03,x,HIGH-.012,z,BR,turn=[0,90-a,0])]
    for i in range(8):
        x,z=polar(RING,i*45+22.5); made+=[cyl(.035,5.2-HIGH-.05,x,HIGH+.05,z,"security_iron"),cyl(.16,.025,x,5.175,z,"security_iron"),cyl(.09,.05,x,HIGH+.05,z,"security_iron")]
    return made
DESK=[s(.5,.86,.36,0,0,-.05,GRAY,.02),b(.54,.05,.4,0,0,-.05,"security_iron"),s(.62,.06,.46,0,.86,-.03,"security_iron",.015),b(.56,.02,.36,0,.915,-.03,"#1f2b28 r0.5",.006,turn=[14,0,0]),b(.3,.07,.01,0,.66,.133,BR),
 *[cyl(.035,.02,-.2+.1*i,.935,-.11,c) for i,c in enumerate(("#fff1cf r0.2 g0.5","#e09030 r0.2 g0.4","#b8281c r0.2 g0.4","#2f9a55 r0.2 g0.4","#3a63c8 r0.2 g0.4"))],
 b(.02,.05,.5,.27,1.3,-.05,"#c9b27a r0.5",.004),tube([[.24,.9,-.1],[.24,1.6,-.1]],.012,"security_iron"),b(.08,.02,.06,.24,1.6,-.1,BR)]
DESK=DESK[:-3]
SIREN=[s(.34,.05,.34,0,0,0,"security_iron"),*[tube([[sx*.15,.04,sz*.15],[sx*.05,.78,sz*.05]],.018,"security_iron") for sx in (-1,1) for sz in (-1,1)],s(.24,.05,.24,0,.76,0,"security_iron"),hit(.3,1.0,.3,0,0,0),
 cyl(.3,.24,0,.86,-.02,"#a33a26 r0.45 m0.2",turn=[90,0,0]),lathe([[.05,0],[.1,.06],[.2,.2],[.205,.21],[.19,.205],[.05,.05]],0,.98,-.26,"#a33a26 r0.45 m0.2",28,turn=[-90,0,0]),*[b(2*sqrt(.0169-y*y),.013,.004,0,.973+y,.1015,"#241210 r0.8") for y in (-.09,-.06,-.03,0,.03,.06,.09)],cyl(.07,.012,0,.974,.102,BR,turn=[90,0,0]),
 sph(.24,.22,.12,0,.985,-.33,"#8a94a0 r1",14),sph(.13,.12,.16,.05,1.025,-.42,"#8a94a0 r1",12),b(.12,.05,.004,0,.78,.123,BR)]
GLASSES=[lathe([[0,0],[.2,0],[.2,.02],[.05,.06],[.032,.1],[.028,1.3],[.045,1.34],[0,1.36]],0,0,0,GRAY,20),hit(.28,1.36,.28,0,0,0)]
CHAIR=[*[b(.045,.42,.05,x,0,z,WOOD,.008) for x in (-.3,.3) for z in (-.24,.26)],*[b(.05,.66,.05,x,0,-.24,WOOD,.008) for x in (-.3,.3)],*[b(.07,.03,.62,x,.62,.0,WOOD,.01) for x in (-.31,.31)],*[b(.045,.22,.045,x,.41,.24,WOOD,.008) for x in (-.3,.3)],
 *[b(.56,.022,.075,0,.4-.01*i,-.2+.09*i*1,WOOD,.006) for i in range(6)][::-1],*[b(.085,.66,.02,-.21+.105*i,.42,-.3,WOOD,.006,turn=[-14,0,0]) for i in range(5)],b(.52,.035,.5,.0,.425,.02,CANVAS,.015,turn=[2,0,1.5]),b(.6,.04,.03,0,1.0,-.36,WOOD,.008),hit(.6,.44,.56,0,0,0)]
CRATE=[hit(.58,.46,.42,0,0,0),*stored("crate_gray",.58,.46,.42,0,0,0)]
BOARD=[*[s(.05,1.25,.05,x,0,0,GRAY,.01) for x in (-.36,.36)],*[b(.05,.03,.34,x,0,0,GRAY) for x in (-.36,.36)],s(.84,.5,.1,0,.82,0,GRAY,.015),b(.78,.44,.012,0,.85,.05,"#17302a r0.6"),
 *[cyl(.05,.72,x,1.3,-.02,"security_iron") for x in (-.24,0,.24)][:0],b(.84,.05,.12,0,1.32,0,"security_iron",.01),*[cyl(.13,.05,x,1.37,0,"security_iron") for x in (-.27,0,.27)],hit(.84,1.3,.12,0,0,0),b(.2,.05,.004,0,1.245,.058,BR)]
LOCKER=[s(.72,.03,.42,0,.06,0,GRAY),s(.03,.86,.42,-.345,.06,0,GRAY),s(.03,.86,.42,.345,.06,0,GRAY),s(.72,.86,.02,0,.06,-.2,GRAY),s(.76,.03,.46,0,.92,0,GRAY,.006),b(.66,.02,.36,0,.48,0,GRAY),*[b(.05,.06,.05,x,0,z,"security_iron") for x in (-.33,.33) for z in (-.17,.17)],
 *[sph(.11,.13,.11,-.2+.17*i,.53,.02,"#e8eeee r0.05 a0.5",14) for i in range(3)],*[cyl(.05,.05,-.2+.17*i,.5,.02,BR) for i in range(3)],
 cyl(.14,.2,-.2,.09,0,"#a33a26 r0.4 m0.4"),cyl(.12,.16,-.02,.09,.03,"#c79a34 r0.4 m0.4"),b(.2,.06,.2,.2,.09,0,"#d8cfb4 r1",.02),b(.18,.05,.18,.2,.15,.01,"#8a94a0 r1",.02)]
PROPS={"sec_lamp_rail":prop(rail_ring()),"sec_lamp_light":prop(DESK,script=S4+"light"),"sec_lamp_siren":prop(SIREN,script=S4+"siren"),"sec_lamp_glasses":prop(GLASSES,script=S4+"glasses"),
 "sec_lamp_chair":prop(CHAIR,seats=[{"at":[0,.46,.04],"size":[.6,1.0,.6]}]),"sec_lamp_crate":prop(CRATE,script=S4+"tea"),"sec_lamp_board":prop(BOARD,script=S4+"signals"),"sec_lamp_locker":prop(LOCKER,script="hinged")}
def L4(id,kind,a,r=4.3,turn=0,**k):
    x,z,yaw=out(a,r); return P("lamp_"+id,"sec_lamp_"+kind,x,z,round(yaw+turn,3),**k)
def near(a,r,lx,lz): # Beside something placed by `out`
    x,z,yaw=out(a,r); c,q=cos(radians(yaw)),sin(radians(yaw)); return x+lx*c+lz*q,z-lx*q+lz*c,yaw
def paper(id,a,r,lx,lz,y,turn,text,**k):
    x,z,yaw=near(a,r,lx,lz); return P("lamp_"+id,"document",x,z,round(yaw+turn,3),y=y,text="security_lamp/"+text,**k)
PLACES=on(3,P("lamp_rail","sec_lamp_rail",0,0),L4("light","light",42,4.25),L4("glasses","glasses",0,4.4),L4("siren","siren",-42,4.25),
 L4("chair","chair",-90,4.1,180),L4("crate","crate",-104,4.25),L4("board","board",180,4.4),L4("locker","locker",140,4.3,door=[.66,.82,.02],at=[0,.49,.215],material="#5d6b66 r0.5",title="lamp locker"),
 paper("log",-104,4.25,-.1,.04,.462,12,"log"),paper("siren_tag",-42,4.25,.0,.172,.6,0,"siren",standing=True),paper("code",180,4.4,0,.068,1.0,0,"code",standing=True))
LIGHTS=on(3,Lt("lamp_desk_glow",3.0,2.7,2.2,(.3,.3),.4,2.6,"#ffd9a0",panel=False))
VIEWS=[V("lamp_deck",50,2.3,-.9,-155,4),V("lamp_north",50,3.0,-1.6,60,-4),V("lamp_west",50,-1.9,2.9,75,-4),V("lamp_light",50,1.9,1.9,-135,6),V("lamp_board",50,-2.7,0,90,-8),V("lamp_from_gallery",50,-2.2,11.4,-10,2),V("lamp_siren",50,1.9,-2.0,-45,-20),
 {**V("lamp_use",50,1.9,1.9,-135,0),"station":"Generated/Props/LampLight/Station","use":True}]
