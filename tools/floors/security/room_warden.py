"""Warden Pruitt's office and small apartment: the whole west wing of the top tier.

The office is the north end, the model stands in the middle by the door, and the
apartment is the south end. Things on the curved inner wall are placed with
`hung(i, along)`, where i counts the wall's sides as base.py does.
"""
from base import *
W="pent_walnut"; DARK="#2e1d13 r0.5"; HIDE="#1d4a36 r0.4"; BR="hotel_brass"; LINEN="#e8e0cc r0.9"; PAPER="#ece6d4 r0.9"; BLACK="#161817 r0.35"
S3="security/warden/"
FACE=14.6 # The room's side of the curved wall.
def hung(i,along=0,off=.02): # On side i of the curved wall, `along` metres to the viewer's right.
    a=i*15; yaw=round(degrees(atan2(cos(radians(a)),sin(radians(a)))),3); r=FACE+off
    return r*cos(radians(a))+along*cos(radians(yaw)),r*sin(radians(a))-along*sin(radians(yaw)),yaw
def H3(id,kind,i,along=0,off=.02,y=None,**k):
    x,z,yaw=hung(i,along,off); return P("warden_"+id,"sec_warden_"+kind,x,z,yaw,y=y,**k)
def Q(id,kind,x,z,yaw=0,y=None,**k): return P("warden_"+id,"sec_warden_"+kind,x,z,yaw,y=y,**k)
def beside(x,z,yaw,lx,lz): # A place on a piece of furniture, in its own directions
    c,q=cos(radians(yaw)),sin(radians(yaw)); return x+lx*c+lz*q,z-lx*q+lz*c
def legs(w,d,h,mat,t=.05,y=0): return [b(t,h,t,sx*(w/2-t/2),y,sz*(d/2-t/2),mat,.008) for sx in (-1,1) for sz in (-1,1)]
def panel(w,h): # Walnut panelling with raised fields
    n=max(1,round(w/.96)); step=w/n
    out=[b(w,h,.022,0,0,.011,W),b(w,.14,.04,0,0,.02,DARK),b(w,.05,.05,0,h-.03,.025,DARK),b(w,.012,.058,0,h+.02,.029,BR)]
    out+=[b(.08,h-.2,.034,-w/2+.04+i*(w-.08)/n,.14,.017,W) for i in range(n+1)]
    for i in range(n):
        x=-w/2+step*(i+.5); low=.62 if h>1.4 else 0
        if low: out+=[b(step-.2,low-.06,.03,x,.2,.018,W,.006),b(step-.08,.07,.034,x,.14+low,.017,W),b(step-.2,h-low-.4,.03,x,.27+low,.018,W,.006)]
        else: out+=[b(step-.2,h-.36,.03,x,.2,.018,W,.006)]
    return out
SIDE=2*FACE*tan(pi/24)
def floorboards():
    out=[b(5.25,.006,29.7,-17.225,.002,0,"pent_parquet")]
    pts=[polar(FACE/cos(pi/24),180+7.5+15*i) for i in range(5)] # Corners of the curved wall going north
    x,z=pts[-2]; ex,ez=pts[-1]; t=(-14.85-z)/(ez-z); pts=pts[:-1]+[[x+(ex-x)*t,-14.85]]+[[-14.6,-14.85]]
    zs=[p[1] for p in pts]; mid=(-14.6+pts[-2][0])/2; near,far=max(zs),min(zs); h=near-far
    for sg in (1,-1): # The south end is the same, turned over
        outline=[[p[0]-mid,(near-p[1]) if sg>0 else (p[1]-far)] for p in pts]
        cz=(near-h/2)*sg
        o=prism(outline,.006,mid,.005-h/2,cz,"pent_parquet",turn=[-90,0,0]); out.append(o)
    return out
def drape(): return [b(.12,2.55,.09,x,.02,.05+(.02 if i%2 else 0),"hotel_velvet_green",.04) for i,x in enumerate([-.28+.093*j for j in range(7)])]+[b(.66,.05,.13,0,1.05,.06,BR,.012)]
def pendants():
    out=[]
    for z in (-11.5,-7,-2.4,2.4,7,11.5):
        out+=[b(.4,.05,1.3,-17.2,3.74,z,W,.012),b(.42,.014,1.32,-17.2,3.735,z,BR),*[cyl(.016,1.42,-17.2,3.78,z+q,BR) for q in (-.45,.45)],cyl(.12,.03,-17.2,5.16,z-.45,BR),cyl(.12,.03,-17.2,5.16,z+.45,BR)]
    return out
def rug(w,d,a,c,e): return [b(w,.012,d,0,.004,0,a),b(w-.16,.013,d-.16,0,.004,0,c),b(w-.24,.014,d-.24,0,.004,0,a),b(w*.62,.015,d*.6,0,.004,0,e),b(w*.6,.016,d*.57,0,.004,0,a)]
def drawer_fronts(w,rows,z,x=0): # rows of (y, height): the brass pulls and the gaps between drawers
    out=[]
    for y,h in rows: out+=[b(w,h-.02,.016,x,y+.01,z,W,.005),b(.1,.014,.02,x,y+h/2,z+.016,BR,.005)]
    return out
DESK=[s(2.5,.05,1.15,0,.73,0,W,.012),b(2.52,.012,1.17,0,.722,0,BR),b(2.2,.004,.8,0,.779,.04,HIDE),
 *[s(.62,.7,1.0,x,.03,0,W) for x in (-.9,.9)],s(1.2,.6,.03,0,.13,-.42,W),b(2.42,.05,1.06,0,0,0,DARK),
 *drawer_fronts(.54,((.06,.3),(.37,.17)),.505,-.9),*drawer_fronts(.54,((.06,.3),(.37,.17)),.505,.9), # The top ones slide: see the drawers
 b(.62,.012,.44,0,.783,.24,DARK,.006),b(.54,.004,.4,0,.795,.24,"#2f5a44 r0.95"), # the blotter
 b(.3,.03,.24,-.32,.783,-.26,BR,.006),b(.26,.004,.2,-.32,.813,-.26,PAPER), # a tray of paper
 cyl(.07,.1,.28,.783,-.3,BR),*[cyl(.008,.17,.28+dx,.79,-.3+dz,m) for dx,dz,m in ((.01,.01,"#c4452f r0.5"),(-.015,.008,"#d9a93c r0.5"),(.0,-.016,"#20302c r0.5"))]]
def chair(wide,back,seat=.46): # Green leather, buttoned
    w=wide; out=[s(w,.14,.58,0,seat-.14,0,HIDE,.05),b(w,back,.12,0,seat-.02,-.27,HIDE,.05,turn=[-8,0,0])]
    for x in (-1,1): out+=[s(.11,.26,.6,x*(w/2+.03),seat-.06,-.02,HIDE,.045),b(.05,.05,.02,x*(w/2+.03),seat+.06,.285,BR,.008)]
    out+=[sph(.026,.026,.014,x,seat+back*.3+k*.14,-.2-(back*.3+k*.14)*.14+.035,BR,8) for k in range(int(back/.2)) for x in ([-.18,0,.18] if w<.8 else [-.6,-.3,0,.3,.6])]
    return out
def star(h): return [cyl(.05,h,0,.06,0,BR),*[tube([[0,.09,0],[.27*cos(i*2*pi/5),.05,.27*sin(i*2*pi/5)]],.02,W) for i in range(5)],*[sph(.05,.05,.05,.27*cos(i*2*pi/5),0,.27*sin(i*2*pi/5),BLACK,8) for i in range(5)]]
def feet(w,d,h): return [cyl(.04,h,x*(w/2-.03),0,z*(d/2-.04),DARK) for x in (-1,1) for z in (-1,1)]
def cupboard(w,h,d,shelves,back=DARK): # Open-fronted case with shelves
    return [s(w,.09,d,0,0,0,DARK),s(.04,h,d,-w/2+.02,.0,0,W),s(.04,h,d,w/2-.02,0,0,W),s(w,h,.02,0,0,-d/2+.01,back),s(w+.05,.05,d+.04,0,h,0,W,.012),b(w+.055,.01,d+.045,0,h+.045,0,BR),*[s(w-.08,.025,d-.03,0,y,0,W) for y in shelves]]
def books(w,y,depth,z,seed,tall=.27):
    import random
    q=random.Random(seed); x=-w/2; out=[]
    while x<w/2-.05:
        t=q.uniform(.024,.06); h=q.uniform(.68,1)*tall
        if q.random()<.1: x+=q.uniform(.03,.1); continue
        c=q.choice(("#23392f r0.7","#5a2a22 r0.7","#7a5a34 r0.75","#2a3038 r0.7","#8a7a58 r0.8","#3f2a20 r0.7","#1d4a36 r0.7"))
        out.append(b(t-.002,h,depth,x+t/2,y,z,c)); 
        if q.random()<.6: out.append(b(t-.001,.012,.002,x+t/2,y+h*.72,z+depth/2,"#c9a45a r0.4 m0.6"))
        x+=t
    return out
CASE=cupboard(2.3,2.2,.36,(.5,.9,1.3,1.72))+[q for i,y in enumerate((.09,.525,.925,1.325,1.745)) for q in books(2.12 if i!=2 else 1.2,y,.2,-.04,i+3,.3 if i!=4 else .34)]
CASE+=[b(.24,.2,.2,.78,.925,0,"#3a4a44 r0.5",.01),lathe([[0,0],[.06,0],[.02,.03],[.06,.12],[.0,.2]],.95,.925,.02,BR)]
CABINET=[*cupboard(2.0,1.95,.42,(.62,1.05,1.48),"#24382f r0.9"),s(1.92,.5,.38,0,.09,0,W),*drawer_fronts(.6,((.12,.44),),.19,-.63),*drawer_fronts(.6,((.12,.44),),.19,0),*drawer_fronts(.6,((.12,.44),),.19,.63),
 b(1.92,.004,.36,0,.645,0,"#1f4a34 r0.95"),b(1.92,.004,.36,0,1.076,0,"#1f4a34 r0.95"),b(1.1,.15,.02,0,1.78,.2,DARK,.005),b(1.04,.1,.004,0,1.805,.212,BR)]
CONSOLE=[s(2.5,.66,.56,0,0,0,W,.012),b(2.44,.06,.5,0,-.001,.01,DARK),s(2.5,.72,.36,0,.86,-.08,W,.02),s(2.5,.2,.3,0,.66,-.12,W),b(2.42,.02,.22,0,.655,.16,HIDE),
 *[b(.76,.52,.03,x,.96,.102,BLACK,.02) for x in (-.8,0,.8)],*[b(.78,.012,.01,x,.945,.112,BR) for x in (-.8,0,.8)],
 *[cyl(.045,.02,-.2+.1*i,.675,.17,BR) for i in range(5)],*[b(.5,.3,.02,x,.2,.275,W,.006) for x in (-.9,-.3,.3,.9)],*[sph(.03,.03,.03,x,.36,.295,BR,10) for x in (-.68,-.52,.52,.68)],
 b(.5,.04,.02,0,1.49,.105,BR)]
MODEL=[lathe([[0,0],[.34,0],[.36,.05],[.12,.12],[.1,.55],[.3,.66],[.74,.68],[.76,.7],[.76,.74],[0,.74]],0,0,0,W,40),lathe([[.765,0],[.775,.01],[.765,.02]],0,.715,0,BR,40),cyl(1.36,.012,0,.74,0,"#1f3a30 r0.95"),hit(1.3,.72,1.3,0,0,0),hit(1.05,.75,1.05,0,.74,0),b(.34,.05,.004,0,.7,.762,BR)]
SIDETABLE=[lathe([[0,0],[.2,0],[.2,.02],[.03,.05],[.03,.5],[.24,.53],[.25,.56],[0,.56]],0,0,0,W,28),hit(.36,.56,.36,0,0,0)]
SIDEBOARD=[s(1.4,.78,.44,0,.1,0,W,.01),b(1.44,.03,.48,0,.88,0,W,.01),b(1.445,.008,.485,0,.876,0,BR),*feet(1.3,.4,.1),*drawer_fronts(.64,((.14,.7),),.222,-.34),*drawer_fronts(.64,((.14,.7),),.222,.34),
 b(.62,.014,.34,.2,.91,0,"#b9bcb8 r0.2 m1",.006),*[cyl(.075,.09,.36+.09*i,.924,.03*(i%2),"#dfeaea r0.05 a0.35") for i in range(2)]]
TUBES=[b(.86,.3,.03,0,1.22,.015,W,.008),*[cyl(.05,1.0,-.3+.2*i,1.44,.06,BR) for i in range(4)],*[b(.12,.03,.04,-.3+.2*i,2.2,.045,BR,.006) for i in range(4)],*[cyl(.09,.025,-.3+.2*i,1.42,.06,BR) for i in range(4)],b(.8,.05,.05,0,2.42,.06,BR,.02)]
CHESS=[lathe([[0,0],[.24,0],[.24,.03],[.05,.08],[.05,.6],[.2,.66],[0,.66]],0,0,0,W,28),s(.72,.04,.62,0,.66,0,W,.01),b(.52,.006,.52,0,.6945,0,DARK),
 *[b(.057,.0025,.057,(f-3.5)*.058,.6985,(3.5-r)*.058,"#d9c49a r0.4" if (f+r)%2 else "#4a2a1a r0.4") for f in range(8) for r in range(8)],hit(.4,.66,.4,0,0,0),
 b(.09,.16,.01,-.29,.7,-.33,W,.004),b(.012,.13,.13,.33,.7,-.2,BR,.004)]
STAND=[lathe([[0,0],[.2,0],[.2,.02],[.03,.06],[.018,.1],[.018,1.02],[.2,1.05],[.2,1.07],[0,1.07]],0,0,0,BR,28),hit(.34,1.6,.34,0,0,0),
 *[tube([[.17*cos(i*pi/9),1.07,.17*sin(i*pi/9)],[.17*cos(i*pi/9),1.36,.17*sin(i*pi/9)],[.13*cos(i*pi/9),1.48,.13*sin(i*pi/9)],[0,1.54,0]],.0028,BR,sides=5) for i in range(18)],
 *[lathe([[.168,0],[.174,0],[.174,.008],[.168,.008]],0,y,0,BR,28) for y in (1.07,1.22,1.36)],lathe([[0,0],[.012,0],[.02,.02],[.008,.05],[0,.055]],0,1.53,0,BR),b(.11,.05,.004,0,1.085,.178,BR)]
BED=[s(1.24,.3,2.05,0,.1,0,W,.01),s(1.16,.16,1.98,0,.4,0,LINEN,.06),b(1.2,.05,1.45,0,.53,.27,"hotel_velvet_green",.02),b(1.22,.04,.3,0,.56,-.42,LINEN,.018),b(.62,.12,.38,.05,.55,-.76,LINEN,.055),
 *[b(.012,.32,1.45,x*.606,.24,.27,"hotel_velvet_green") for x in (-1,1)],
 *[s(1.24,h,.05,0,.1,z,W,.02) for h,z in ((.95,-1.03),(.6,1.03))],*[lathe([[0,0],[.035,0],[.035,h],[.02,h+.02],[.04,h+.05],[0,h+.09]],x*.61,0,z,BR,14) for x in (-1,1) for h,z in ((1.1,-1.03),(.74,1.03))]]
NIGHT=[s(.44,.5,.38,0,.1,0,W,.01),b(.48,.03,.42,0,.6,0,W,.01),*feet(.42,.36,.1),*drawer_fronts(.38,((.12,.24),),.192)]
BASIN=[s(.6,.74,.42,0,0,-.02,W,.01),b(.52,.6,.016,0,.08,.195,W,.005),sph(.03,.03,.03,.2,.4,.21,BR,10),s(.7,.05,.52,0,.74,0,"museum_marble",.012),b(.7,.22,.02,0,.79,-.25,"museum_marble"),
 lathe([[.19,.03],[.2,.05],[.17,.052],[.1,.012],[0,.008]],0,.772,.04,"white_gloss",28),cyl(.03,.006,0,.782,.04,"chrome"),
 lathe([[.29,0],[.31,0],[.31,.02],[.29,.02]],0,1.62,-.22,BR,36,turn=[90,0,0]),cyl(.58,.012,0,1.625,-.225,"chrome",turn=[90,0,0]),
 b(.09,.03,.06,.26,.79,.0,"#dcd2b0 r0.6",.012),cyl(.06,.1,-.27,.79,-.1,"#dfeaea r0.05 a0.4"),b(.012,.17,.01,-.27,.79,-.1,"#3f6b4a r0.5",turn=[0,0,9]),
 b(.4,.34,.02,.0,.32,.225,LINEN),tube([[-.24,.67,.21],[-.24,.67,.25],[.24,.67,.25],[.24,.67,.21]],.007,BR)]
WARDROBE=[s(.04,2.05,.58,-.73,.05,0,W),s(.04,2.05,.58,.73,.05,0,W),s(1.5,2.05,.02,0,.05,-.28,DARK),s(1.5,.12,.58,0,0,0,W),s(1.56,.08,.64,0,2.1,0,W,.015),b(1.565,.01,.645,0,2.175,0,BR),b(1.44,.02,.5,0,1.86,0,W),cyl(.026,1.44,0,.99,0,BR,turn=[0,0,90]),
 b(.42,.18,.32,-.4,1.88,-.02,"#6a4a30 r0.7",.02),cyl(.32,.1,.38,1.88,0,"#2b3a34 r0.8"),*[b(.1,.09,.27,-.5+.13*i,.12,.05,BLACK,.03) for i in range(4)]]
SCREEN=[q for i in range(4) for q in (lambda x,t:[s(.6,1.72,.03,x,.06,0 if i%2 else .09,W,.006),b(.5,1.5,.034,x,.17,0 if i%2 else .09,"hotel_velvet_green"),b(.6,.02,.045,x,1.78,0 if i%2 else .09,BR),b(.05,.06,.05,x,0,0 if i%2 else .09,DARK)])(-.93+.62*i,0)]
SOFA=chair(1.7,.44,.44)+feet(1.7,.56,.3)
ROUND=[lathe([[0,0],[.26,0],[.26,.03],[.05,.08],[.04,.66],[.44,.69],[.45,.73],[0,.73]],0,0,0,W,32),hit(.6,.72,.6,0,0,0),cyl(.3,.012,0,.73,.12,"white_gloss"),b(.02,.006,.18,-.2,.731,.12,"chrome"),b(.02,.006,.18,.2,.731,.12,"chrome"),
 b(.1,.03,.05,.07,.742,.07,"#d9b98a r0.9",.008),lathe([[0,0],[.022,.0],[.03,.02],[.014,.06],[0,.07]],-.07,.742,.1,"#a8b04a r0.5",14)]
TRUNK=[s(.9,.42,.5,0,.03,0,"#3a2a1e r0.7",.02),b(.92,.02,.52,0,.3,0,BR),*[b(.03,.44,.52,x,.025,0,"#6a4a30 r0.6",.004) for x in (-.3,.3)],b(.08,.07,.02,0,.27,.255,BR,.005),*[b(.05,.05,.05,x*.44,y,z*.24,BR,.01) for x in (-1,1) for z in (-1,1) for y in (.03,.41)]]
CLOCKPLATE=[b(.5,.16,.012,0,0,.006,BR),b(.48,.14,.014,0,.01,.007,DARK)]
seat=lambda y,w=.56,**k: [{"at":[0,y,.02],"size":[w,1.0,.62],**k}]
PROPS={
 "sec_warden_floor":prop(floorboards()),"sec_warden_panel":prop(panel(SIDE+.012,2.5)),"sec_warden_panel_flat":prop(panel(3.84,2.5)),"sec_warden_panel_door":prop(panel(1.12,2.5)),
 "sec_warden_dado":prop(panel(29.6,.84)),"sec_warden_drape":prop(drape()),"sec_warden_pendants":prop(pendants()),
 "sec_warden_rug":prop(rug(4.2,3.4,"#1b3f31 r0.97","#b08d57 r0.97","#5a2a22 r0.97")),"sec_warden_rug_small":prop(rug(2.4,1.7,"#5a2a22 r0.97","#b08d57 r0.97","#1b3f31 r0.97")),
 "sec_warden_desk":prop(DESK),"sec_warden_drawer":prop([],script=S3+"drawer"),
 "sec_warden_chair":prop(chair(.6,.78,.5)+star(.34),seats=seat(.51)),"sec_warden_low_chair":prop(chair(.54,.42,.38)+feet(.54,.5,.26),seats=seat(.39)),
 "sec_warden_armchair":prop(chair(.66,.62,.44)+feet(.66,.56,.32),seats=seat(.45,.62)),"sec_warden_sofa":prop(SOFA,seats=[{"at":[x,.45,.02],"size":[.8,1.0,.62]} for x in (-.42,.42)]),
 "sec_warden_side_chair":prop([s(.44,.07,.44,0,.4,0,HIDE,.03),*legs(.44,.44,.4,W,.04),b(.42,.12,.03,0,.78,-.2,W,.012),b(.04,.5,.03,-.18,.42,-.2,W,.01),b(.04,.5,.03,.18,.42,-.2,W,.01),b(.3,.26,.02,0,.48,-.2,HIDE,.008)],seats=seat(.47,.5)),
 "sec_warden_safe":prop([],script=S3+"safe"),"sec_warden_portrait":prop([],script=S3+"portrait"),
 "sec_warden_model":prop(MODEL,script=S3+"model"),"sec_warden_screens":prop(CONSOLE,script=S3+"screens"),"sec_warden_typewriter":prop([],script=S3+"typewriter"),
 "sec_warden_dictation":prop([b(.26,.07,.3,0,0,0,"#4a5a50 r0.4 m0.4",.012),b(.24,.03,.12,0,.07,-.07,BLACK,.008),cyl(.05,.08,-.09,.07,.09,BLACK),b(.1,.012,.06,.05,.07,.09,PAPER),b(.2,.03,.16,.27,0,.02,W,.006)],script=S3+"dictation"),
 "sec_warden_cabinet":prop(CABINET,script=S3+"cabinet"),"sec_warden_books":prop(CASE,script=S3+"books"),"sec_warden_tubes":prop(TUBES,script=S3+"tubes"),
 "sec_warden_bird":prop(STAND,script=S3+"bird"),"sec_warden_chess":prop(CHESS,script=S3+"chess"),"sec_warden_sideboard":prop(SIDEBOARD,script=S3+"decanter"),
 "sec_warden_side_table":prop(SIDETABLE),"sec_warden_bed":prop(BED,script=S3+"bed"),"sec_warden_nightstand":prop(NIGHT),"sec_warden_music_box":prop([],script=S3+"music_box"),
 "sec_warden_basin":prop(BASIN,script="tap"),"sec_warden_wardrobe":prop(WARDROBE,script=S3+"wardrobe"),"sec_warden_screen":prop(SCREEN),
 "sec_warden_supper":prop(ROUND,script=S3+"supper"),"sec_warden_trunk":prop(TRUNK),"sec_warden_lamp":prop([lathe([[0,0],[.08,0],[.08,.015],[.02,.03],[.012,.06],[.012,.36],[0,.36]],0,0,0,BR),lathe([[.14,0],[.08,.17],[.078,.17],[.136,0]],0,.3,0,"#e3cc98 r0.8 g0.5")],script="museum/office/lamp"),
}
dx,dz,dy=-16.75,-9,90
def desk(id,kind,lx,lz,y=.783,turn=0,**k): x,z=beside(dx,dz,dy,lx,lz); return P("warden_"+id,kind,x,z,dy+turn,y=y,**k)
PLACES=on(3,Q("floor","floor",0,0),Q("dado","dado",-19.85,0,90),Q("pendants","pendants",0,0),
 *[Q(f"drape_{i}","drape",-19.83,-13.5+3*i,90,y=.88) for i in range(10)],
 *[H3(f"panel_{i}","panel",i,off=0) for i in (7,8,9,10,11,13,14,15,16,17)],H3("panel_door_a","panel_door",12,-1.34,0),H3("panel_door_b","panel_door",12,1.34,0),
 *[Q(f"panel_{n}_{i}","panel_flat",-17.93+3.84*i,sg*14.85,yaw) for n,sg,yaw in (("north",-1,0),("south",1,180)) for i in range(4)],
 # The office
 Q("rug","rug",-16.2,-9,90),Q("desk","desk",dx,dz,dy),
 desk("drawer_left","sec_warden_drawer",-.9,.505,.55,text="security_warden/orders",title="top drawer"),desk("drawer_right","sec_warden_drawer",.9,.505,.55,text="security_warden/wardens",title="top drawer"),
 desk("note","document",.0,.25,.8,8,text="security_warden/safe_note"),desk("yesterday","document",-.32,-.26,.818,0,text="security_warden/yesterday"),
 desk("typewriter","sec_warden_typewriter",-.86,.22),desk("dictation","sec_warden_dictation",.72,.22),desk("desk_lamp","office80_banker_lamp",.42,-.3),
 Q("chair","chair",-15.55,-9,-90),Q("visitor_chair","low_chair",-18.75,-9.0,90),
 Q("screens","screens",-17.9,-14.5),Q("cabinet","cabinet",-15.0,-14.58),P("warden_register","document",-13.72,-14.80,y=1.5,text="security_warden/register",standing=True),
 Q("books","books",-12.1,-14.62),
 Q("armchair","armchair",-9.5,-13.75,-55),Q("reading_table","side_table",-8.75,-14.3),P("warden_reading_lamp","museum_off_floor_lamp",-10.4,-14.45),
 H3("sideboard","sideboard",16,.35,.3),
 H3("safe","safe",15,0,.02),*[H3("portrait_"+n,"portrait",i,a,.045,y=1.62,sitter=k) for n,i,a,k in (("quarry",15,-.8,1),("temperley",15,-1.44,3),("hale",15,.8,0),("winterset",15,1.44,4),("ashlorne",14,-.9,2),("pruitt",13,.2,5))],
 H3("tubes","tubes",14,.75,.045),
 Q("bird","bird",-19.2,-6.1,90),
 Q("chess","chess",-18.7,-3.0),Q("chess_chair_white","side_chair",-18.7,-2.2,180),Q("chess_chair_black","side_chair",-18.7,-3.8),
 P("warden_plant_1","tall_plant",-19.3,-13.4),
 # The middle
 Q("model","model",-17.35,3.0,90),H3("sofa","sofa",11,-.1,.42),P("warden_clock","wall_clock",-14.64,0,-90,y=2.95),P("warden_plant_2","tall_plant",-14.55,6.2),
 # The apartment
 Q("screen","screen",-18.45,6.3),H3("sampler","portrait",10,0,.045,y=1.62,sitter=7),H3("view","portrait",9,0,.045,y=1.62,sitter=6),
 Q("bedside_rug","rug_small",-16.7,12.7,90),Q("bed","bed",-18.75,13.7,180),Q("nightstand","nightstand",-17.72,14.52,180),
 Q("night_drawer","drawer",-17.72,14.52-.192,180,y=.24,wide=.38,tall=.24,title="nightstand",text="security_warden/bedside"),
 Q("night_lamp","lamp",-17.6,14.6,180,y=.63),Q("music_box","music_box",-17.84,14.48,180,y=.63),
 Q("wardrobe","wardrobe",-15.9,14.5,180),Q("basin","basin",-14.2,14.55,180),
 Q("supper","supper",-12.3,11.7,-45),Q("supper_chair","side_chair",*beside(-12.3,11.7,-45,0,.75),135),
 Q("window_chair","armchair",-18.7,8.9,60),Q("window_table","side_table",-19.2,8.05),
 Q("trunk","trunk",-9.6,14.45,180),P("warden_plant_3","tall_plant",-7.6,14.2),P("warden_plant_4","tall_plant",-6.9,-14.35))
LIGHTS=on(3,Lt("warden_reading",-9.6,-13.2,2.6,(.4,.4),.8,4.5,"#ffcf94",panel=False),Lt("warden_wall",-11.6,-11.4,3.3,(.6,.6),1.1,6,"#ffdcae",panel=False),Lt("warden_far",-11.4,11.6,3.3,(.6,.6),1.0,6,"#ffdcae",panel=False),Lt("warden_bedside",-17.7,13.6,2.0,(.3,.3),.5,3.5,"#ffc987",panel=False))
VIEWS=[V("warden_office",50,-14.6,-5.0,42,-6),V("warden_desk",50,-14.7,-9.0,90,-16),V("warden_wall",50,-13.2,-12.6,-112,-4),V("warden_north",50,-15.8,-10.9,12,-6),V("warden_corner",50,-12.6,-12.0,-75,-8),
 V("warden_middle",50,-15.3,-.6,150,-12),V("warden_apartment",50,-14.4,7.6,160,-10),V("warden_supper",50,-15.6,9.8,-125,-6),V("warden_bed",50,-16.2,11.2,145,-22),V("warden_chess",50,-17.2,-1.4,42,-28),
 V("warden_safe",50,-11.7,-11.1,-122,0),V("warden_cabinet",50,-15,-13.0,0,-8),V("warden_typing",50,-15.9,-8.2,75,-38)]
