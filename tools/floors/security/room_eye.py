"""Inside the tower: the Eye with its watch desk on level 49, and the print room
under it on level 48.
"""
from base import *
E="security/eye/"; STEEL="#33433e r0.55"; DARK="#141a1a r0.45"; BR="hotel_brass"
TOPY=.76
def case(x,y,z,w,h,d,yaw,pitch,mat=DARK): # A box whose front is just behind a screen at x, y, z
    a,q=radians(yaw),radians(pitch); n=(sin(a)*cos(q),-sin(q),cos(a)*cos(q)); k=d/2+.004
    return b(w,h,d,x-n[0]*k,y-n[1]*k-h/2,z-n[2]*k,mat,.02,turn=[pitch,yaw,0])
SMALL=[(sd*(.86+(i%2)*.4),TOPY+.19+(i//2)*.33,-.13+(.86+(i%2)*.4-.6)*.5,-sd*degrees(.5)) for sd in (-1,1) for i in range(4)]
def wing(sd): # The desk's turned ends
    return [b(1.1,.045,.72,sd*1.22,TOPY-.045,.14,"walnut",.008,turn=[0,-sd*28.6,0]),b(.46,.7,.56,sd*1.36,0,.2,STEEL,.01,turn=[0,-sd*28.6,0]),
      *[b(.4,.2,.012,sd*(1.36-.137),.06+.215*i,.2+.25,"#3d4f49 r0.5",.004,turn=[0,-sd*28.6,0]) for i in range(3)],hit(.8,.76,.7,sd*1.28,0,.16)]
DESK=[b(1.7,.045,.78,0,TOPY-.045,.08,"walnut",.008),b(1.6,.5,.03,0,.2,-.22,STEEL),*wing(-1),*wing(1),hit(1.7,.05,.78,0,TOPY-.05,.08),hit(1.7,.7,.08,0,0,-.24),
  case(0,TOPY+.43,-.13,1.2,.78,.16,0,-6),*[case(x,y,z,.42,.28,.2,yaw,-6) for x,y,z,yaw in SMALL],
  b(.34,.012,.13,0,TOPY,.28,"#1c2322 r0.6",.004),*[b(.022,.008,.022,-.13+.026*i,TOPY+.012,.24+.028*j,"#c9c2ae r0.6",.003) for i in range(11) for j in range(3)],
  b(.2,.04,.16,.42,TOPY,.26,"#26312e r0.5",.01),*[cyl(.026,.012,.36+.04*i,TOPY+.04,.23+.05*j,("#8c2a20 r0.4","#c9c2ae r0.5","#3f6b4a r0.5","#e0a040 r0.4 g0.4")[(i+j*2)%4]) for i in range(4) for j in range(2)],
  b(.24,.006,.32,-.46,TOPY,.26,"#e9e1c8 r0.9",turn=[0,9,0])]
BOARD=[b(1.9,.62,.03,0,1.18,.015,"#23302d r0.5",.01),*[b(.12,.4,.02,-.6+.3*i,1.24,.04,"#e6dcc0 r0.5") for i in range(5)],*[b(.05,.03,.05,-.6+.3*i,1.265,.07,BR) for i in range(5)],
  *[b(.05,.03,.04,-.6+.3*i,1.44,.065,BR) for i in range(5)],b(1.96,.03,.05,0,1.8,.025,BR,.006),b(1.96,.03,.05,0,1.15,.025,BR,.006)]
MIC=[cyl(.13,.03,0,0,0,"security_iron"),cyl(.018,.28,0,.03,0,BR),cyl(.05,.09,0,.3,0,BR,turn=[75,0,0]),cyl(.034,.02,.03,.03,.035,"#8c2a20 r0.4")]
CORK=[b(2.62,1.12,.02,0,.99,.012,"walnut",.008),b(2.5,1.0,.014,0,1.05,.024,"#7d6444 r1")]
LINE=[tube([[-1.0,1.965,0],[-.5,1.93,0],[0,1.92,0],[.5,1.93,0],[1.0,1.965,0]],.0025,"#d8d2c0 r0.9"),*[p for x in (-1,1) for p in (cyl(.03,1.98,x,.02,0,"security_iron"),cyl(.3,.02,x,0,0,"security_iron"))],hit(.12,2,.12,-1,0,0),hit(.12,2,.12,1,0,0)]
PRINTER=[s(.56,.44,.46,0,0,0,STEEL,.02),b(.5,.02,.4,0,.44,0,"#26312e r0.5",.006),b(.34,.03,.012,0,.29,.231,"#070a0a r0.8"),b(.3,.012,.2,0,.272,.33,"#26312e r0.5",.004),b(.16,.05,.004,-.14,.37,.231,"#0b2a1c r0.3 g0.6"),
  *[b(.012,.1,.004,.06+.03*i,.12,.231,"#101514 r0.8") for i in range(6)]]
from room_intake import legs
TABLE=[s(1.5,.04,.66,0,.72,0,"walnut",.008),*legs(1.44,.6,.72,"security_iron"),b(1.52,.016,.68,0,.732,0,STEEL,.006),b(1.4,.03,.5,0,.2,0,"security_iron")]
LIGHTBOX=[s(.62,.09,.44,0,0,0,STEEL,.01),b(.54,.006,.36,0,.09,0,"#fff4dc r0.4 g1.1"),*[b(.035,.002,.3,-.18+.06*i,.0965,0,"#2a1f18 r0.3") for i in range(4)],cyl(.06,.045,.17,.097,.06,BR),b(.03,.02,.008,.26,.035,.221,"#a8482a r0.35",.003),b(.6,.008,.012,0,.082,.214,"chrome",.003),b(.6,.008,.012,0,.082,-.214,"chrome",.003),tube([[.2,.04,-.22],[.22,.02,-.3],[.34,.008,-.32]],.005,"#15120f r0.4")]
PROPS={"sec_eye_desk":prop(DESK,script=E+"desk"),"sec_eye_switches":prop(BOARD,script=E+"switches"),"sec_eye_microphone":prop(MIC,script=E+"microphone"),
 "sec_eye_cork":prop(CORK,script=E+"pinboard"),"sec_eye_line":prop(LINE,script=E+"drying_line"),"sec_eye_printer":prop(PRINTER,script=E+"printer"),
 "sec_eye_table":prop(TABLE),"sec_eye_lightbox":prop(LIGHTBOX)}
def doc(id,x,z,y,yaw,text,standing=False):
    return P("eye_"+id,"document",x,z,yaw,y=y,text="security_eye/"+text,**({"standing":True} if standing else {}))
PLACES=[*on(2,P("eye_desk","sec_eye_desk",0,-3.95),P("eye_chair_1","office_chair",0,-3.05,180),P("eye_chair_2","office_chair",-1.5,-2.75,150),P("eye_switches","sec_eye_switches",0,-1.68,180),
  P("eye_microphone","sec_eye_microphone",.68,-3.72,y=TOPY),doc("orders",-.46,-3.69,TOPY+.007,9,"orders"),P("eye_lamp","desk_lamp",-.72,-3.95,30,y=TOPY)),
 *on(1,P("eye_cork","sec_eye_cork",0,-1.68,180),P("eye_line","sec_eye_line",0,-3.95),P("eye_table_1","sec_eye_table",3.3,-1.2,-90),P("eye_printer","sec_eye_printer",3.3,-1.5,-90,y=.76),
  P("eye_table_2","sec_eye_table",-3.3,-1.2,90),P("eye_lightbox","sec_eye_lightbox",-3.3,-1.0,90,y=.76),doc("unexplained",-3.2,-1.62,.767,80,"unexplained"),P("eye_stool_1","office_chair",-2.55,-1.1,-90),P("eye_lamp_2","desk_lamp",-3.45,-.62,90,y=.76),
  doc("notice",1.703,-.5,1.55,90,"prints",True),P("eye_plant","tall_plant",3.4,2.0))]
LIGHTS=[]
VIEWS=[V("eye_desk",49,.0,-2.0,0,-8),V("eye_side",49,3.4,-2.2,60,-10),V("eye_switches",49,0,-2.9,180,-6),V("eye_prints",48,2.9,-3.2,55,-6),V("eye_cork",48,0,-3.6,180,-4),V("eye_table",48,2.0,.9,-60,-14),
 {**V("eye_use",49,0,-2.2,0,0),"station":"Generated/Props/EyeDesk/Station","use":True}]
