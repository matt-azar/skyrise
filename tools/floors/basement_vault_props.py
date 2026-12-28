#!/usr/bin/env python3
"""The props of the bank vault and the fallout shelter (B6). basement_vault.py lays them out.

  tools/floors/basement_vault.py && scripts/generate
"""
import sys,random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from floor_kit import *
from made_things import carton,file_box,fixed,seat,standing_book,stored

BRONZE,STEEL,BRASS="vault_bronze","vault_steel","hotel_brass"
CREAM,BLACK,GREEN="hotel_marble_cream","marble_black","marble_green"
WALNUT="vault_walnut"
GREY,YELLOW,DARK="#6d7a6c r0.5 m0.2","#e2b834 r0.5","#3a423a r0.5 m0.3"
OLIVE,KRAFT,CANVAS="#59654a r0.5 m0.25","#a5835a r0.85","#8b8468 r0.9"
S="basement/vault/"
dice=random.Random(1962)

def thing(name,x=0,y=0,z=0,yaw=0,scale=None,kinds=None,turns=None,turn=None):
    """A model from tools/assets/basement_things.py. `kinds` lets the dice choose, and `turns` throws it."""
    if kinds: name+=dice.choice(kinds)
    return model("basement_"+name,x,y,z,yaw,scale,turn=[dice.uniform(*r) for r in turns] if turns else turn)

def stone(i,w,h,d,x,y,z,material,turn):
    """A broken block. Its corners reach a little further than a box of the same size would."""
    if material=="vault_steel": return b(w,h,d,x,y,z,material,turn=turn)
    kind={"basement_rock":"rock","basement_concrete":"concrete"}.get(material,"marble")
    part,=stored(f"{kind}_{'abcd'[i%4]}",w*1.12,h*1.12,d*1.12,x,y,z,kit="broken_stone")
    return {**part,"turn":[round(t,1) for t in turn]}

def half_ring(side,r,cy,w,h,n=28):
    """One side of a wall with a round hole, as an outline."""
    pts=[[side*w,0],[side*w,h],[0,h],[0,cy+r]]
    for i in range(1,n): a=math.pi*i/n; pts.append([side*r*math.sin(a),cy+r*math.cos(a)])
    return pts+[[0,cy-r],[0,0]]

def bank():
    P={}
    # The wall around the great door. The door itself is the script's.
    cy=1.56
    ring=lambda r,z,mat,t:tube([[ (r)*math.sin(math.tau*i/64),1.8+(r)*math.cos(math.tau*i/64),0] for i in range(65)],t,mat,0,cy-1.8,z,sides=8)
    P["vault_door"]=prop([*[prism(half_ring(k,1.45,cy,2.2,4.0),.5,0,0,-.25,STEEL) for k in (-1,1)],*[prism(half_ring(k,1.32,cy,2.2,4.0),.72,0,0,-.86,STEEL) for k in (-1,1)],
        ring(1.62,.02,BRONZE,.045),*[b(.34,4.0,.12,k*2.03,0,.06,BRONZE) for k in (-1,1)],*[b(.2,3.4,.05,k*2.03,.3,.13,STEEL) for k in (-1,1)],
        b(4.6,.5,.16,0,3.62,.08,BRONZE),b(4.8,.08,.24,0,4.1,.08,BRONZE),*[cyl(.09,.05,-1.95+i*.3,3.42,.02,BRONZE,turn=[90,0,0]) for i in range(14)],
        *[cyl(.1,.04,k*1.78,.35+i*.42,.01,BRONZE,turn=[90,0,0]) for i in range(8) for k in (-1,1) if abs(.35+i*.42-cy)>1.05],
        hit(1.2,4.0,1.2,-1.6,0,-.6),hit(1.2,4.0,1.2,1.6,0,-.6),hit(2.0,1.05,1.2,0,2.95,-.6)],script=S+"door",merge=True)
    bars=lambda x0,x1,y,h,z,n:[b(.014,h,.014,x0+(x1-x0)*(i+.5)/n,y,z,BRONZE) for i in range(n)]
    P["vault_teller"]=prop([hit(2.0,2.5,.6,0,0,-.05),b(2.0,1.04,.5,0,0,-.08,CREAM),b(2.0,.18,.54,0,0,-.08,BLACK),b(1.5,.6,.03,0,.28,.18,GREEN),b(2.0,.05,.66,0,1.04,-.04,BLACK),b(.44,.02,.16,0,1.09,.16,BRONZE),
        *[b(.09,1.35,.1,k*.48,1.09,0,BRONZE) for k in (-1,1)],*[b(.05,1.35,.1,k*.975,1.09,0,BRONZE) for k in (-1,1)],b(2.0,.1,.14,0,2.1,0,BRONZE),b(2.0,.34,.1,0,2.2,0,BRONZE),b(2.04,.06,.2,0,2.54,0,BRONZE),
        *bars(-.95,-.52,1.09,1.02,0,6),*bars(.52,.95,1.09,1.02,0,6),*[b(.44,.014,.014,k*.735,y,0,BRONZE) for k in (-1,1) for y in (1.32,1.62,1.92)],*bars(-.42,.42,1.52,.58,-.02,9),b(.86,.02,.02,0,1.52,-.02,BRONZE),
        cyl(.09,.012,.3,1.09,.17,WALNUT),lathe([[0,0],[.036,0],[.034,.02],[.016,.036],[0,.04]],.3,1.102,.17,BRASS)],script=S+"teller",merge=True)
    P["vault_teller_gate"]=prop([hit(.1,2.5,.6,-.6,0,-.05),b(.1,2.5,.14,-.6,0,0,BRONZE),b(1.3,.34,.1,0,2.2,0,BRONZE),b(1.3,.06,.2,0,2.54,0,BRONZE)],merge=True)
    P["vault_column"]=prop([lathe([[.58,0],[.58,.22],[.5,.26],[.52,.32],[.46,.4],[.42,.42]],0,0,0,BLACK,32,solid=True),
        lathe([[.415,.4],[.415,1.2],[.36,5.45]],0,0,0,CREAM,24),*[b(.03,4.8,.02,.405*math.sin(math.tau*i/12),.55,.405*math.cos(math.tau*i/12),"#bba78a r0.35",turn=[0,360*i/12,0]) for i in range(12)],
        lathe([[.37,5.42],[.41,5.46],[.38,5.52],[.4,5.6],[.52,5.92],[.6,5.96]],0,0,0,BRONZE,24),b(1.15,.12,1.15,0,5.94,0,BRONZE)],merge=True)
    beams=[b(.34,.55,15.4,-11+i*2.2,6.05,0,"hotel_plaster") for i in range(11)]+[b(22,.5,.34,0,6.1,-7.7+i*2.2,"hotel_plaster") for i in range(8)]
    beams+=[b(.12,.05,15.4,-11+i*2.2,6.02,0,BRONZE) for i in range(11)]+[b(22,.05,.12,0,6.07,-7.7+i*2.2,BRONZE) for i in range(8)]
    beams+=[lathe([[0,0],[.1,.02],[.24,.1],[.3,.16]],-9.9+i*2.2,6.42,-6.6+j*2.2,BRONZE,12) for i in range(10) for j in range(7) if not(j in (2,3,4) and i%3==1) ]
    P["vault_coffers"]=prop(beams,merge=True)
    P["vault_cornice"]=prop([b(22,.32,.3,0,0,.15,"hotel_plaster"),b(22,.08,.4,0,.32,.2,"hotel_plaster"),b(22,.05,.32,0,-.05,.16,BRONZE)],merge=True)
    # Two rings, an ear of corn and an anchor, set in the floor.
    P["vault_seal"]=prop([lathe([[1.5,0],[1.5,.004],[1.44,.004],[1.44,0]],0,0,0,BRASS,48),lathe([[0,.002],[1.44,.002]],0,0,0,GREEN,48),lathe([[1.1,0],[1.1,.005],[1.06,.005],[1.06,0]],0,0,0,BRASS,48),
        *[b(.05,.004,.24,1.27*math.sin(math.tau*i/24),.001,1.27*math.cos(math.tau*i/24),BRASS,turn=[0,360*i/24,0]) for i in range(24)],
        *[b(.09,.004,.13,-.42+(j%3-1)*.1,.001,-.42+j//3*.15,"#d9a531 r0.4 m0.3") for j in range(18)],b(.05,.004,.5,-.42,.001,.66,"#4a6a34 r0.5"),
        b(.08,.004,1.1,.4,.001,.05,BRASS),b(.5,.004,.08,.4,.001,-.28,BRASS),*[b(.08,.004,.42,.4+k*.22,.001,.5,BRASS,turn=[0,-k*50,0]) for k in (-1,1)],lathe([[.12,0],[.12,.004],[.07,.004],[.07,0]],.4,.001,-.58,BRASS,24)],merge=True)
    P["vault_pilaster"]=prop([s(.62,.4,.2,0,0,.1,BLACK),b(.5,3.7,.14,0,.4,.07,CREAM),*[b(.03,3.5,.012,-.18+i*.09,.5,.142,"#bba78a r0.35") for i in range(5)],b(.62,.3,.2,0,4.1,.1,BRONZE),b(.7,.2,.24,0,4.4,.12,"hotel_plaster")],merge=True)
    P["vault_way"]=prop([*[b(.246,3.5,.34,k*2.02,0,0,BRONZE,solid=True) for k in (-1,1)],b(4.7,.424,.36,0,3.397,0,BRONZE),b(4.9,.08,.46,0,3.82,0,BRONZE),*[b(.12,3.1,.38,k*2.02,.2,0,"#4a3320 r0.4 m0.6") for k in (-1,1)]],merge=True)
    P["vault_laylights"]=prop([b(2.0,.03,2.0,-9.9+i*2.2,6.54,-6.6+j*2.2,"vault_laylight") for i in (1,4,7) for j in (2,3,4)],merge=True)
    P["vault_check_desk"]=prop([b(1.8,.06,.95,0,1.05,0,BLACK,solid=True),*[b(.16,1.05,.7,k*.72,0,0,CREAM,solid=True) for k in (-1,1)],b(1.3,.5,.05,0,.5,0,BRONZE,solid=True),b(1.84,.04,.99,0,1.02,0,BRONZE),b(1.5,.2,.03,0,1.11,0,BRONZE),
        *[b(.24,.004,.16,x,1.112,z,"#efe6cc r0.8") for x in (-.5,.05,.55) for z in (-.28,.28)],*[lathe([[.03,0],[.034,.03],[.02,.045],[.018,.045]],x,1.11,z,"#16171a r0.2") for x in (-.26,.32) for z in (-.24,.24)],*[tube([[0,0,0],[.02,.07,.03],[.04,.15,.07]],.004,"#7a1c1c r0.3",x,1.13,z) for x in (-.26,.32) for z in (-.24,.24)]],merge=True)
    P["vault_clock_desk"]=prop([*P["vault_check_desk"]["boxes"],cyl(.12,.95,0,1.1,0,BRONZE),lathe([[.16,0],[.16,.04],[.08,.1],[.06,.2]],0,1.11,0,BRONZE),b(.4,.42,.4,0,2.21,0,BRONZE),b(.46,.04,.46,0,2.19,0,BRONZE),b(.46,.04,.46,0,2.61,0,BRONZE),lathe([[.16,0],[.1,.08],[.02,.12],[.0,.2]],0,2.64,0,BRONZE)],script=S+"bank_clock",merge=True)
    P["vault_pen"]=prop([],script=S+"gadget")
    P["vault_bench"]=prop([hit(1.8,.49,.5,0,0,0),*fixed("stone_bench",0,0,0)],merge=True,seats=[{"at":[x,.49,0],"size":[.8,.9,.5]} for x in (-.45,.45)])
    P["vault_chandelier"]=prop([cyl(.03,1.3,0,1.0,0,BRONZE),lathe([[0,.0],[.1,.02],[.42,.18],[.62,.42],[.6,.46],[.4,.24],[0,.08]],0,0,0,"#f6e2b4 r0.4 g0.9",32),lathe([[.6,.4],[.66,.42],[.66,.5],[.6,.52]],0,0,0,BRONZE,32),lathe([[0,-0.0],[.05,.02],[.04,.05]],0,-.02,0,BRONZE),*[tube([[.6*math.sin(a),.48,.6*math.cos(a)],[.3*math.sin(a),.8,.3*math.cos(a)],[0,1.05,0]],.01,BRONZE) for a in (0,2.09,4.19)]],merge=True)
    P["vault_dome_light"]=prop([lathe([[0,-.0],[.2,.03],[.3,.12],[.3,.16],[0,.16]],0,-.16,0,"#f6e2b4 r0.4 g0.7",24),lathe([[.29,0],[.33,0],[.33,.05],[.29,.05]],0,-.05,0,BRONZE,24)],merge=True)
    P["vault_sconce"]=prop([b(.12,.36,.04,0,-.18,.02,BRONZE,r=.01),tube([[0,-.06,.03],[0,-.08,.12],[0,.02,.14]],.012,BRONZE),lathe([[.03,0],[.09,.05],[.1,.16],[.09,.16],[.03,.04]],0,.0,.14,"#f6e2b4 r0.4 g0.9",16)],merge=True)
    P["vault_booth_desk"]=prop([b(1.7,.05,.6,0,.74,0,WALNUT,r=.008,solid=True),b(1.72,.02,.02,0,.755,.3,BRASS),b(1.7,.2,.03,0,.79,-.28,WALNUT),b(1.74,.035,.055,0,.99,-.28,WALNUT,r=.012),
        *[b(.05,.74,.56,k*.82,0,0,WALNUT,solid=True) for k in (-1,1)],*[q for k in (-1,1) for q in (b(.08,.05,.6,k*.82,0,0,WALNUT,r=.012),b(.012,.52,.4,k*.851,.12,0,WALNUT,r=.005))],
        b(1.59,.09,.03,0,.65,.24,WALNUT),*[q for k in (-.4,.4) for q in (b(.56,.065,.015,k,.662,.26,WALNUT,r=.004),sph(.03,.03,.025,k,.68,.272,BRASS,sides=10))],b(1.59,.3,.025,0,.3,-.25,WALNUT),b(1.2,.004,.42,-.05,.79,.04,"hotel_velvet_green")],merge=True)
    P["vault_booth_lamp"]=prop([lathe([[.08,0],[.08,.015],[.02,.03],[.012,.05],[.012,.3]],0,0,0,BRASS),tube([[0,.3,0],[0,.36,.03],[0,.36,.1]],.01,BRASS),b(.26,.05,.13,0,.33,.1,"#0f4a34 r0.2",r=.02)],script=S+"switch_lamp",merge=True)
    P["vault_booth_seven"]=prop([],script=S+"booth_seven")
    P["vault_coupons"]=prop([],script=S+"coupons")
    P["vault_night_chute"]=prop([],script=S+"night_deposit")
    P["vault_adding"]=prop([],script=S+"adding_machine")
    P["vault_coin_counter"]=prop([],script=S+"coin_counter")
    P["vault_check_writer"]=prop([],script=S+"check_writer")
    P["vault_tube"]=prop([],script=S+"tube")
    P["vault_alarm"]=prop([],script=S+"alarm")
    P["vault_ticker"]=prop([],script=S+"ticker")
    P["vault_hat_pegs"]=prop([],script=S+"hat_pegs")
    P["vault_stethoscope"]=prop([],script=S+"stethoscope")
    P["vault_key"]=prop([],script=S+"key")
    P["vault_guard_lock"]=prop([],script=S+"guard_lock")
    P["vault_boxes"]=prop([],script=S+"box_wall")
    P["vault_gadget"]=prop([],script=S+"gadget")
    P["vault_picture"]=prop([],script=S+"picture")
    # Behind the tellers.
    P["vault_teller_desk"]=prop([b(1.9,.05,.62,0,.92,0,WALNUT,solid=True),*[b(.44,.92,.56,k*.72,0,0,WALNUT,solid=True) for k in (-1,1)],*[b(.38,.2,.012,k*.72,.1+i*.25,.285,"walnut") for k in (-1,1) for i in range(3)],*[sph(.025,.025,.025,k*.72,.19+i*.25,.3,BRASS,10) for k in (-1,1) for i in range(3)]],merge=True)
    P["vault_stool"]=prop([lathe([[.17,.72],[.18,.75],[.16,.78],[0,.785]],0,0,0,"leather",24,solid=True),cyl(.05,.72,0,0,0,BRASS),lathe([[.2,0],[.2,.02],[.05,.05]],0,0,0,BRASS),lathe([[.16,.26],[.17,.27],[.16,.28],[.15,.27],[.16,.26]],0,0,0,BRASS)],merge=True,seats=[{"at":[0,.78,0],"size":[.4,1.0,.4]}])
    P["vault_money_bags"]=prop([hit(1.0,.4,.5,0,0,0)],[thing("money_bag_"+c,x,y,z,yaw=a) for x,y,z,c,a in [(-.34,0,.05,"pale",10),(-.02,0,-.04,"dark",130),(.32,0,.06,"pale",-35),(-.16,.27,0,"dark",25),(.16,.26,.03,"pale",-110)]],merge=True)
    books=[]
    for sh in range(6):
        x=-1.05
        while x<1.0:
            w=dice.uniform(.05,.1); h=dice.uniform(.26,.36); books+=standing_book(w-.005,h,.26,x+w/2,.14+sh*.42,.0,dice.choice(["red","green","brown","blue"]),"bands"); x+=w
            if dice.random()<.06: x+=.12
    P["vault_ledger_shelf"]=prop([hit(2.2,2.7,.36,0,0,0),b(2.2,2.7,.03,0,0,-.17,WALNUT),*[b(.04,2.7,.36,k*1.09,0,0,WALNUT) for k in (-1,1)],*[b(2.2,.03,.34,0,.11+i*.42,0,WALNUT) for i in range(7)],b(2.24,.1,.4,0,2.68,0,WALNUT),*books],merge=True,lods=True)
    P["vault_high_desk"]=prop([b(1.6,.04,.7,0,1.05,0,WALNUT,turn=[14,0,0],solid=True),*[hit(.06,1.0,.06,x,0,z) for x in (-.72,.72) for z in (-.28,.28)],
        *[lathe([[.03,0],[.02,.03],[.025,.14],[.038,.19],[.022,.23],[.034,.6],[.022,.82],[.038,.86],[.03,.9],[.03,1.0 if z<0 else .96]],x,0,z,WALNUT) for x in (-.72,.72) for z in (-.28,.28)],
        *[b(.035,.04,.56,x,.19,0,WALNUT) for x in (-.72,.72)],*[b(.04,.1,.56,x,.9,0,WALNUT) for x in (-.72,.72)],b(1.44,.1,.03,0,.9,-.28,WALNUT),b(1.44,.04,.04,0,.2,0,WALNUT),
        b(1.5,.04,.04,0,.25,.28,BRASS),b(1.6,.04,.16,0,1.17,-.36,WALNUT,r=.012),b(.7,.03,.42,0,1.09,.02,"#e9dfc4 r0.9",turn=[14,0,0]),b(.72,.015,.44,0,1.075,.02,"#6a2a22 r0.7",turn=[14,0,0])],merge=True)
    P["vault_view_table"]=prop([b(1.9,.06,.9,0,.98,0,BLACK,solid=True),b(1.96,.05,.96,0,.94,0,BRONZE),*[b(.12,.94,.6,k*.7,0,0,BRONZE,solid=True) for k in (-1,1)],b(1.3,.05,.05,0,.2,0,BRONZE),*[b(.03,.22,.9,x,1.04,0,"#cfe0e0 r0.1 a0.25") for x in (0,)]],merge=True)
    grille=[b(.03,2.4,.03,-2.2+i*.2,.1,0,BRONZE) for i in range(23) if not 1.45<-2.2+i*.2+2.2<2.95]
    P["vault_day_gate"]=prop([hit(1.42,2.6,.08,-1.51,0,0),hit(1.42,2.6,.08,1.51,0,0),*grille,*[b(1.42,.08,.06,k*1.51,y,0,BRONZE) for k in (-1,1) for y in (.04,1.2,2.45)],b(4.44,.1,.08,0,2.5,0,BRONZE),*[b(.07,2.55,.08,k*.8,0,0,BRONZE) for k in (-1,1)],*[b(.07,2.55,.08,k*2.2,0,0,BRONZE) for k in (-1,1)]],merge=True)
    P["vault_strong_shelf"]=prop([hit(2.4,2.1,.6,0,0,0),*[b(2.4,.04,.6,0,.1+i*.62,0,"vault_steel") for i in range(4)],*[b(.05,2.1,.05,x,0,z,"vault_steel") for x in (-1.17,1.17) for z in (-.27,.27)],
        *[q for i,m in enumerate(("","","brown","","brown","")) for q in (file_box(.42,.2,.32,-.9+(i%4)*.6,.14+(i//4)*.62,0,tone=m) if m else stored("strong_box",.42,.2,.32,-.9+(i%4)*.6,.14+(i//4)*.62,0))],*[b(.18,.08,.09,-1.0+i*.21,1.38,.08*(i%2),"#9aa487 r0.9") for i in range(9)],*[b(.18,.08,.09,-.9+i*.21,1.46,.06*(i%2),"#8a9478 r0.9") for i in range(5)]],merge=True)
    P["vault_coin_table"]=prop([b(1.8,.05,.8,0,.86,0,"vault_steel",r=.008,solid=True),*[b(1.8,.025,.025,0,.91,z,"vault_steel",r=.01) for z in (-.387,.387)],*[b(.025,.025,.75,x,.91,0,"vault_steel",r=.01) for x in (-.887,.887)],
        *[q for x in (-.82,.82) for z in (-.34,.34) for q in (b(.06,.82,.06,x,.04,z,"vault_steel",r=.006,solid=True),cyl(.075,.04,x,0,z,DARK))],
        *[b(1.62,.08,.02,0,.78,z,"vault_steel") for z in (-.35,.35)],*[b(.02,.08,.7,x,.78,0,"vault_steel") for x in (-.83,.83)],b(.5,.075,.015,-.35,.782,.362,GREY,r=.004),cyl(.012,.14,-.35,.82,.385,"chrome",turn=[0,0,90]),
        b(1.7,.03,.7,0,.25,0,"vault_steel",r=.008),*[tube([[x,.3,-.34],[x,.8,.34]],.008,DARK) for x in (-.82,.82)]],merge=True)
    P["vault_two_dollars"]=prop([b(.3,.02,.2,0,0,0,"hotel_velvet_green",r=.004),*[cyl(.038,.003,k*.03,.021,0,"#d8dad6 r0.25 m1") for k in (-1,1)]],script=S+"gadget",merge=True)
    P["vault_key_board"]=prop([b(1.3,.62,.03,0,0,.015,WALNUT),b(1.36,.04,.05,0,.6,.025,BRASS),b(1.36,.04,.05,0,-.02,.025,BRASS),*[b(.05,.02,.004,-.5+i*.2,.14+j*.26,.032,"#e8dfc4 r0.6") for i in range(6) for j in (0,1)]],merge=True)
    P["vault_stove"]=prop([lathe([[.26,.08],[.32,.14],[.3,.7],[.36,.76],[.2,.86],[.0,.88]],0,0,0,"#1c1d1e r0.5 m0.5",20,solid=True),cyl(.16,2.4,0,.86,0,"#1c1d1e r0.5 m0.5"),*[b(.05,.1,.05,.2*math.sin(a),0,.2*math.cos(a),"#1c1d1e r0.5 m0.5") for a in (.8,2.4,3.9,5.5)],b(.2,.16,.03,0,.3,.31,"#2a2b2c r0.5 m0.5"),b(.14,.02,.01,0,.35,.33,"#ff7a30 r0.6 g1.4")],script=S+"gadget",merge=True)
    P["vault_locker"]=prop([b(1.2,1.95,.5,0,0,0,"#3d4a40 r0.5 m0.3",solid=True),*[b(.37,1.8,.012,-.39+i*.39,.08,.252,"#465549 r0.45 m0.3") for i in range(3)],*[b(.2,.012,.006,-.39+i*.39,1.6+j*.05,.26,"#1a1f1b r0.8") for i in range(3) for j in range(4)],*[b(.02,.1,.02,-.25+i*.39,1.0,.265,"chrome") for i in range(3)]],merge=True)
    P["vault_locker_door"]=prop([],script="hinged")
    P["vault_steel_ribs"]=prop([b(.16,3.2,.1,-3.3+i*1.65,0,.05,STEEL) for i in range(5)]+[cyl(.05,.03,-3.3+i*1.65,.2+j*.4,.11,BRONZE,turn=[90,0,0]) for i in range(5) for j in range(8)],merge=True)
    return P

def shelter():
    P={}
    P["vault_blast_door"]=prop([hit(.3,2.6,.3,-.95,0,0),hit(.3,2.6,.3,.95,0,0),b(.22,2.4,.32,-.88,0,0,DARK),b(.22,2.4,.32,.88,0,0,DARK),b(1.98,.22,.32,0,2.2,0,DARK),*[b(.1,.1,.012,k*.88,.1+i*.3,.165*z,YELLOW,turn=[0,0,45]) for k in (-1,1) for i in range(8) for z in (-1,1)]],script=S+"blast_door",merge=True)
    P["vault_shower"]=prop([],script=S+"shower")
    P["vault_shower_stall"]=prop([hit(.06,2.0,1.1,0,0,0),b(.045,1.72,1.04,0,.22,0,"#b9c2b4 r0.35 m0.2"),*[b(.065,.03,1.06,0,y,0,"chrome",r=.008) for y in (.2,1.93)],b(.058,.02,1.04,0,1.08,0,"chrome"),
        *[q for z in (-.52,.52) for q in (b(.055,2.0,.055,0,.02,z,"chrome",r=.022),sph(.075,.06,.075,0,2.0,z,"chrome",sides=12),cyl(.11,.025,0,0,z,"chrome"))],*[cyl(.012,.075,0,y,z,"chrome",turn=[0,0,90]) for y in (.45,1.75) for z in (-.49,.49)]],merge=True)
    P["vault_geiger"]=prop([],script=S+"geiger")
    P["vault_dynamo_lamp"]=prop([],script=S+"dynamo_lamp")
    P["vault_day_counter"]=prop([],script=S+"day_counter")
    P["vault_phone"]=prop([],script=S+"phone")
    P["vault_radio"]=prop([],script=S+"radio")
    P["vault_alert"]=prop([],script=S+"alert_panel")
    P["vault_outside"]=prop([],script=S+"outside_board")
    P["vault_periscope"]=prop([],script=S+"periscope")
    P["vault_checkers"]=prop([],script=S+"checkers")
    P["vault_lecture"]=prop([],script=S+"lecture")
    P["vault_candles"]=prop([],script=S+"candle")
    P["vault_blower"]=prop([hit(1.5,1.7,.7,0,0,-.05),lathe([[0,.0],[.5,.0],[.56,.06],[.56,.42],[.5,.48],[.28,.48],[.26,.42]],0,.84,.0,GREY,36,turn=[90,0,0]),b(1.3,.5,.6,0,0,-.05,DARK,r=.02),b(.5,.9,.4,.55,1.1,-.12,GREY,r=.03),cyl(.42,3.0,.55,1.7,-.12,GREY),
        *[cyl(.46,.05,.55,2.0+i*.7,-.12,DARK) for i in range(4)],b(1.0,.5,.4,-.45,2.1,0,GREY,r=.02),b(.8,.3,.02,-.43,2.2,.2,"#101210 r0.9"),*[b(.8,.02,.03,-.43,2.22+i*.05,.21,DARK) for i in range(6)],b(1.6,.06,.9,0,0,.1,"basement_plate")],script=S+"blower",merge=True)
    P["vault_generator"]=prop([hit(2.4,1.3,.9,-.05,0,0),b(2.4,.14,.8,-.05,0,0,DARK),b(2.2,.24,.6,-.05,.14,0,DARK)],script=S+"generator",merge=True)
    drum=lambda x,y,z:fixed("drum",x,y,z)
    P["vault_drums"]=prop([hit(2.4,1.76,1.2,0,0,0),*[p for i in range(4) for j in range(2) for k in range(2) for p in drum(-.9+i*.6,k*.88,-.3+j*.6)],*[b(.3,.16,.006,-.9+i*.6,.36+k*.88,.585,"#d8d0a8 r0.7") for i in range(4) for k in range(2)]],merge=True)
    P["vault_drums_low"]=prop([hit(2.4,.88,1.2,0,0,0),*[p for i in range(4) for j in range(2) for p in drum(-.9+i*.6,0,-.3+j*.6)]],merge=True)
    P["vault_drum_tap"]=prop([hit(.6,1.2,.6,0,0,0),*drum(0,.3,0),*[b(.08,.3,.6,k*.2,0,0,"wood") for k in (-1,1)],b(.34,.2,.006,0,.75,.285,"#d8d0a8 r0.7")],script=S+"drum_tap",merge=True)
    tins=[]
    for sh in range(4):
        x=-1.35
        while x<1.3:
            if dice.random()<.12: x+=.3; continue
            for k in range(1 if dice.random()<.4 else 2): tins.append(thing("ration_",x+.13,.13+sh*.58+k*.241,dice.uniform(-.03,.03),kinds=("olive","olive","kraft")))
            x+=.27
    P["vault_ration_rack"]=prop([hit(2.9,2.4,.6,0,0,0),*[b(2.9,.03,.56,0,.1+i*.58,0,DARK) for i in range(5)],*[b(.05,2.45,.05,x,0,z,DARK) for x in (-1.42,1.42) for z in (-.26,.26)]],tins,merge=True)
    P["vault_crates"]=prop([hit(1.3,1.0,.8,0,0,0)],[thing("crate_pine",-.32),thing("crate_dark",.32,0,.02,180),thing("crate_pine",-.1,.48,-.02,4)],merge=True)
    P["vault_cracker_tins"]=prop([hit(.56,.36,.36,0,0,0)],[*[thing("cracker_tin",-.18+i*.18,0,.07-.19*j,yaw=(i*7+j*5)%9-4) for i in range(3) for j in range(2)],thing("cracker_tin",-.09,.172,-.02,yaw=7),thing("cracker_tin",.1,.172,.03,yaw=-12)],script=S+"rations",merge=True)
    P["vault_candy_tin"]=prop(models=[thing("candy_tin")],script=S+"rations",merge=True)
    P["vault_cups"]=prop(models=[thing("paper_cups")],script=S+"rations",merge=True)
    # Bunks: a frame of pipe, canvas, a grey blanket each.
    def bunk_run(n,long=1.95):
        o,beds=[],[]
        for u in range(n):
            x=(u-(n-1)/2)*.98; o+=[b(.045,2.2,.045,x+k*.4,0,z,DARK) for k in (-1,1) for z in (-long/2,long/2)]
            for t,h in enumerate((.42,1.12,1.82)):
                o+=[b(.76,.03,long,x,h-.03,0,DARK),]
                beds.append(thing("bedding_",x,h-.005,0,yaw=-90,scale=.94,kinds=("gray","gray","olive")))
                o.append(b(.76,.16,long,x,h-.05,0,"none",solid=True)) # Low enough for a head on the pillow.
        return o,beds
    for n in (4,1): P["vault_bunks"+("" if n==4 else "_one")]=prop(*bunk_run(n),script=S+"bunks",merge=True)
    cot=lambda:[b(.7,.34,1.9,0,.2,0,"none",solid=True),*[b(.04,.5,.04,x,0,z,"#c9ccc4 r0.4 m0.3") for x in (-.33,.33) for z in (-.92,.92)],*[tube([[-.33,.5,0],[-.33,.95,0],[.33,.95,0],[.33,.5,0]],.018,"#c9ccc4 r0.4 m0.3",0,0,z) for z in (-.92,)],b(.7,.05,1.88,0,.38,0,"#c9ccc4 r0.4 m0.3"),]
    P["vault_cot"]=prop(cot(),[thing("bedding_gray",0,.425,0,yaw=-90,scale=.93)],script=S+"lie_down",merge=True)
    P["vault_crib"]=prop([hit(.62,.9,1.1,0,0,0)],[model("hospital_crib")],merge=True)
    P["vault_curtain"]=prop([tube([[-1.3,2.2,0],[1.3,2.2,0]],.015,"chrome"),*[tube([[-1.27+i*.068,.34+.006*(i%3),.02*(-1)**i*(1.5-i%4*.2)],[-1.27+i*.068,1.2,.02*(-1)**i],[-1.27+i*.066,2.13,.014*(-1)**i],[-1.27+i*.066,2.185,0]],.041,"#7d8a78 r0.95",sides=8) for i in range(19)],hit(1.4,1.9,.05,-.6,.3,0)],merge=True)
    P["vault_locker_row"]=prop([b(1.8,1.85,.45,0,0,0,GREY,solid=True),*[b(.42,.84,.012,-.675+i*.45,.06+j*.9,.227,"#76846f r0.45 m0.2") for i in range(4) for j in range(2)],*[b(.05,.05,.02,-.53+i*.45,.45+j*.9,.24,"chrome") for i in range(4) for j in range(2)],*[b(.12,.05,.004,-.7+i*.45,.75+j*.9,.235,YELLOW) for i in range(4) for j in range(2)]],merge=True)
    P["vault_folding_chair"]=prop([hit(.42,.46,.4,0,0,0),hit(.42,.2,.04,0,.68,-.22),*seat("folding_gray")],merge=True,seats=[{"at":[0,.46,0],"size":[.46,.95,.46]}])
    P["vault_hot_chair"]=prop(P["vault_folding_chair"]["boxes"],script=S+"hot_chair",merge=True,seats=[{"at":[0,.46,0],"size":[.46,.95,.46]}])
    P["vault_school_desk"]=prop([b(.62,.03,.45,0,.68,.0,"maple",r=.012,solid=True),b(.56,.12,.4,0,.56,0,GREY,r=.015),b(.5,.075,.012,0,.58,.2,DARK),b(.2,.012,.014,0,.63,.21,"chrome",r=.004),b(.5,.008,.014,0,.71,-.17,DARK,r=.003),*[tube([[x,0,-.18],[x,.56,-.14]],.013,DARK) for x in (-.26,.26)],*[tube([[x,0,.2],[x,.56,.14]],.013,DARK) for x in (-.26,.26)],
        *[tube([[x,.17,-.17],[x,.17,.18]],.01,DARK) for x in (-.26,.26)],tube([[-.26,.17,-.17],[.26,.17,-.17]],.01,DARK),*[cyl(.034,.014,x,0,z,"#1c1c1c r0.8") for x in (-.26,.26) for z in (-.18,.2)],b(.16,.004,.21,.1,.711,.02,"#efe6cc r0.8",turn=[0,8,0]),tube([[0,0,0],[.12,0,.03]],.004,YELLOW,-.2,.714,.08)],merge=True)
    P["vault_mess_table"]=prop([b(2.4,.04,.8,0,.71,0,"#a9b09c r0.4",solid=True),b(2.44,.03,.84,0,.695,0,DARK),*[b(.05,.7,.6,k*.95,0,0,DARK,solid=True) for k in (-1,1)],b(1.9,.05,.05,0,.2,0,DARK)],[*[thing("mess_tray",x,.75,z,yaw=0 if z>0 else 180) for x in (-.8,0,.8) for z in (-.24,.24)],*[thing("mug_"+c,x+.26,.75,z*.8,yaw=i*70) for i,(x,z,c) in enumerate(((-.8,-.22,"white"),(-.8,.22,"green"),(0,-.22,"white"),(0,.22,"white"),(.8,-.22,"green"),(.8,.22,"white")))]],merge=True)
    P["vault_mess_bench"]=prop([hit(2.3,.46,.28,0,0,0),*fixed("bench_mess",0,0,0)],merge=True,seats=[{"at":[x,.46,0],"size":[.7,.9,.3]} for x in (-.78,0,.78)])
    P["vault_steel_desk"]=prop([b(1.6,.035,.75,0,.722,0,"#8b9484 r0.4 m0.1",r=.012,solid=True),b(1.62,.012,.77,0,.714,0,"chrome",r=.005),*[b(.42,.65,.68,k*.56,.065,0,GREY,r=.012,solid=True) for k in (-1,1)],*[q for k in (-1,1) for x in (-.17,.17) for z in (-.29,.29) for q in (cyl(.035,.065,k*.56+x,0,z,DARK),cyl(.05,.012,k*.56+x,0,z,"chrome"))],
        *[b(.36,.185,.014,k*.56,.08+i*.21,.344,"#76846f r0.45 m0.2",r=.006) for k in (-1,1) for i in range(3)],*[q for k in (-1,1) for i in range(3) for q in (b(.12,.018,.022,k*.56,.2+i*.21,.362,"chrome",r=.007),b(.07,.032,.004,k*.56,.138+i*.21,.353,"#e9e4d4 r0.7"))],b(.68,.07,.018,0,.64,.33,"#76846f r0.45 m0.2",r=.006),b(.12,.014,.02,0,.668,.345,"chrome",r=.005),b(.7,.5,.02,0,.2,-.3,GREY)],merge=True)
    P["vault_plot"]=prop([hit(3.1,.9,2.1,0,0,0),b(3.1,.06,2.1,0,.84,0,DARK,r=.01),*[q for x in (-1.4,0,1.4) for z in (-.9,.9) for q in (b(.1,.8,.1,x,.04,z,DARK,r=.012),b(.14,.04,.14,x,0,z,BRONZE,r=.008))],
        *[b(2.82,.12,.03,0,.72,z,DARK) for z in (-.9,.9)],*[b(.03,.12,1.8,x,.72,0,DARK) for x in (-1.4,1.4)],*[b(2.8,.05,.05,0,.18,z,DARK,r=.01) for z in (-.9,.9)],*[b(.05,.05,1.8,x,.18,0,DARK,r=.01) for x in (-1.4,0,1.4)],
        b(3.0,.03,.06,0,.9,1.02,YELLOW,r=.008),b(3.0,.03,.06,0,.9,-1.02,YELLOW,r=.008),*[b(.04,.03,1.98,x,.9,0,DARK,r=.008) for x in (-1.52,1.52)],
        *[cyl(.014,3.0,0,.77,z,BRASS,turn=[0,0,90]) for z in (-1.08,1.08)],*[b(.03,.03,.05,x,.755,z,BRASS) for x in (-1.4,0,1.4) for z in (-1.06,1.06)]],merge=True)
    P["vault_plot_map"]=prop([],script=S+"picture")
    P["vault_plot_pieces"]=prop([*[lathe([[.03,0],[.03,.01],[.008,.02],[.006,.06],[.016,.075],[0,.09]],x,0,z,m,12) for x,z,m in [(0,0,"#c23a2c r0.4"),(.35,-.3,YELLOW),(-.3,.25,YELLOW),(.12,.5,"#eae4d0 r0.5"),(.15,.5,"#eae4d0 r0.5")]],tube([[-.9,.01,.7],[-.2,.02,.2]],.008,"wood"),b(.16,.012,.02,-.17,0,.18,"wood",turn=[0,35,0])],script=S+"gadget",merge=True)
    P["vault_clock_row"]=prop([b(2.6,.5,.04,0,0,.02,GREY,r=.01),b(2.6,.08,.05,0,.42,.025,YELLOW),*[b(2.66,.035,.07,0,y,.033,DARK,r=.012) for y in (-.02,.495)],*[b(.035,.52,.07,x,-.01,.033,DARK,r=.012) for x in (-1.32,1.32)],
        *[b(.012,.4,.008,x,.02,.044,DARK) for x in (-.6,0,.6)],*[q for x in (-.9,-.3,.3,.9) for q in (b(.24,.055,.008,x,.012,.045,BRASS,r=.003),b(.21,.033,.004,x,.023,.05,"#e9dfc4 r0.9"))],*[cyl(.016,.012,x,y,.045,BRASS,turn=[90,0,0]) for x in (-1.25,1.25) for y in (.05,.38)]],merge=True)
    P["vault_filter"]=prop([cyl(.7,1.5,0,.2,0,GREY,solid=True),*[cyl(.75,.05,0,y,0,DARK) for y in (.2,.9,1.65)],cyl(.3,2.9,0,1.7,0,GREY),b(.3,.2,.01,0,1.2,.35,YELLOW),*[b(.08,.2,.08,.25*math.sin(a),0,.25*math.cos(a),DARK) for a in (.8,2.4,3.9,5.5)]],merge=True)
    P["vault_duct"]=prop([b(12.0,.7,.9,0,-.7,0,GREY),*[b(.06,.78,.98,-6+i*2.0,-.74,0,DARK) for i in range(7)],*[b(.7,.02,.5,-5+i*2.5,-.71,0,"#101210 r0.9") for i in range(5)]],merge=True)
    P["vault_vent"]=prop([b(.6,.4,.05,0,-.2,.025,GREY,r=.01),*[b(.5,.02,.03,0,-.16+i*.055,.055,DARK,turn=[30,0,0]) for i in range(6)]],merge=True)
    # Six meters of the long corridor: a frame, pipes, and a line to follow.
    hazard=lambda x:[*[b(.1,.14,.004,x,.12+i*.3,z,"#1c1e1e r0.6",turn=[0,0,35]) for i in range(8) for z in ()]]
    P["vault_gallery_bay"]=prop([s(.24,2.5,.14,0,0,-1.23,DARK),s(.24,2.5,.14,0,0,1.23,DARK),b(.24,.18,2.5,0,2.32,0,DARK),*[b(.26,.1,.15,0,.5+i*.34,k*1.23,YELLOW) for i in range(3) for k in (-1,1)],
        tube([[-3,2.2,-.86],[3,2.2,-.86]],.07,"#8f8a72 r0.6"),tube([[-3,2.26,-.64],[3,2.26,-.64]],.045,"#7a3a30 r0.6"),tube([[-3,2.24,.9],[3,2.24,.9]],.055,GREY),tube([[-3,2.3,.74],[3,2.3,.74]],.02,DARK),*[b(.05,.2,.5,x,2.3,-.75,DARK) for x in (-1.5,1.5)],b(6.0,.003,.09,0,0,.0,YELLOW)],merge=True)
    P["vault_long_bench"]=prop([hit(2.0,.47,.32,0,0,0),*fixed("bench_trestle",0,0,0)],merge=True,seats=[{"at":[x,.47,0],"size":[.85,.9,.36]} for x in (-.5,.5)])
    P["vault_cage_lamp"]=prop([b(.34,.05,1.36,0,-.05,0,DARK),*[tube([[-.15,-.05,z],[-.12,-.16,z],[.12,-.16,z],[.15,-.05,z]],.006,DARK) for z in (-.6,-.3,0,.3,.6)]],merge=True)
    P["vault_range"]=prop([hit(.9,.9,.7,0,0,0)],[model("shelter_range",only=["shelter_range"])],script=S+"range",merge=True)
    P["vault_sink"]=prop([b(1.2,.81,.6,0,.09,-.01,"#c9ccc4 r0.3 m0.1",solid=True),b(1.14,.09,.52,0,0,-.04,DARK),b(.7,.02,.42,0,.901,.02,"#7e877c r0.3 m0.5"),b(1.2,.24,.03,0,.9,-.3,"#c9ccc4 r0.3 m0.1",r=.008),b(1.24,.03,.66,0,.885,0,"chrome",r=.01),
        *[q for k in (-1,1) for q in (b(.55,.62,.018,k*.29,.13,.297,"#d3d6ce r0.3 m0.1",r=.006),b(.018,.13,.022,k*.07,.5,.315,"chrome",r=.006),*[b(.04,.05,.012,k*.558,y,.308,"chrome") for y in (.19,.66)])],
        *[b(.3,.008,.006,0,.8+i*.022,.292,DARK) for i in range(3)]],script="tap",merge=True)
    P["vault_counter"]=prop([b(2.0,.9,.62,0,0,0,"#8b9484 r0.4 m0.1",solid=True),b(2.04,.04,.66,0,.9,0,"steel"),*[b(.46,.7,.012,-.75+i*.5,.1,.312,"#9aa393 r0.4 m0.1") for i in range(4)],*[b(.1,.015,.02,-.75+i*.5,.74,.325,"chrome") for i in range(4)]],merge=True)
    P["vault_hatch_counter"]=prop([b(3.0,1.0,.4,0,0,0,"none",solid=True),b(3.0,.05,.5,0,1.0,0,"steel",r=.012,solid=True),b(3.02,.02,.02,0,1.035,.25,"chrome",r=.008),b(3.0,.05,.02,0,.95,.24,"steel"),
        *[q for x in (-1.3,-.45,.45,1.3) for q in (b(.04,.3,.03,x,.7,.215,DARK),tube([[x,.72,.215],[x,.98,.45]],.012,DARK))],*[cyl(.025,3.0,0,.86,.47,"chrome",turn=[0,0,90])],*[b(.03,.03,.24,x,.845,.34,DARK) for x in (-1.45,0,1.45)]],merge=True)
    P["vault_pans"]=prop([tube([[-.7,0,.1],[.7,0,.1]],.012,"chrome")],[thing("pan",-.55+i*.36,.005,.115,scale=k) for i,k in enumerate((1,1.22,.92,1.13))],merge=True)
    P["vault_couch"]=prop([hit(.7,.72,1.9,0,0,0)],[model("examination_couch")],script=S+"lie_down",merge=True)
    P["vault_medicine"]=prop([b(.9,1.8,.36,0,0,0,"none",solid=True),b(.9,1.8,.03,0,0,-.165,"#c9ccc4 r0.35 m0.1"),*[b(.03,1.8,.36,k*.435,0,0,"#c9ccc4 r0.35 m0.1") for k in (-1,1)],*[b(.86,.02,.33,0,.06+i*.43,0,"#c9ccc4 r0.35 m0.1") for i in range(5)],],[thing("medicine_",-.34+(i%7)*.11,.08+(i//7)*.43,.03*((i*3)%4),yaw=(i*53)%60-30,kinds=("amber","green","white","red")) for i in range(26)],script="hinged",merge=True)
    P["vault_lightbox"]=prop([b(.9,.6,.09,0,0,.045,GREY,r=.01),b(.3,.4,.004,-.2,.1,.099,"#26333a r0.3"),b(.3,.4,.004,.2,.1,.099,"#26333a r0.3"),
        *[b(.34,.016,.016,x,y,.096,"chrome",r=.004) for x in (-.2,.2) for y in (.088,.502)],*[b(.016,.4,.016,x+k*.16,.1,.096,"chrome",r=.004) for x in (-.2,.2) for k in (-1,1)],
        *[b(.05,.028,.018,x,.49,.103,"chrome",r=.005) for x in (-.2,.2)],*[cyl(.035,.018,x,.045,.095,DARK,turn=[90,0,0]) for x in (.32,.39)],*[cyl(.014,.008,x,y,.093,"chrome",turn=[90,0,0]) for x in (-.42,.42) for y in (.035,.565)],
        *[b(.12,.006,.004,-.28,.03+i*.014,.092,"#1c211c r0.8") for i in range(4)]],script=S+"switch_lamp",merge=True)
    P["vault_cross"]=prop([b(.09,.9,.04,0,0,.02,"wood",r=.012),b(.5,.09,.046,0,.55,.023,"wood",r=.012),*[b(.1,.035,.05,0,y,.025,BRASS,r=.006) for y in (-.004,.868)],*[b(.035,.1,.056,x,.545,.028,BRASS,r=.006) for x in (-.236,.236)],cyl(.03,.012,0,.595,.05,BRASS,turn=[90,0,0])],merge=True)
    P["vault_lectern"]=prop([b(.5,.035,.4,0,1.08,0,"wood",r=.008,turn=[18,0,0],solid=True),b(.5,.03,.022,0,1.035,.198,"wood",r=.008,turn=[18,0,0]),hit(.1,1.05,.1,0,0,0),
        lathe([[.075,0],[.05,.04],[.062,.1],[.03,.17],[.045,.3],[.028,.7],[.04,.86],[.026,.92],[.055,1.0],[.07,1.04]],0,.05,0,"wood"),b(.3,.06,.22,0,1.035,0,"wood",r=.012),
        *[b(.5,.05,.08,0,0,0,"wood",r=.018,turn=[0,a,0]) for a in (45,-45)],*[sph(.08,.035,.08,.17*k,0,.17*j,"wood",sides=10) for k in (-1,1) for j in (-1,1)]],merge=True)
    P["vault_shaft"]=prop([*[b(.05,5.4,.05,k*.24,0,.1,"#8b938a r0.5 m0.5") for k in (-1,1)],*[b(.46,.03,.03,0,.3+i*.3,.1,"#8b938a r0.5 m0.5") for i in range(17)],hit(.6,2.4,.2,0,0,.1)],script=S+"gadget",merge=True)
    P["vault_escape_door"]=prop([hit(1.3,2.2,.2,0,0,0),b(1.3,2.2,.16,0,0,0,DARK,r=.02),b(1.06,1.96,.1,0,.12,.06,GREY,r=.03),*[b(.3,.05,.05,.36,.4+i*.55,.14,"#c23a2c r0.45",turn=[0,0,20]) for i in range(3)],*[cyl(.07,.3,-.55,.45+i*1.1,.1,DARK) for i in (0,1)],*[b(.02,1.9,.006,x,.15,.112,"#58665a r0.9",turn=[0,0,1]) for x in (-.3,.05)],b(.3,.004,.12,.3,0,.4,"wood"),b(.1,.02,.06,.46,0,.4,"#4c3a22 r1")],script=S+"hatch",merge=True)
    P["vault_scope"]=prop([],script=S+"periscope")
    P["vault_rubble"]=prop([*[stone(i,dice.uniform(.18,.5),dice.uniform(.1,.34),dice.uniform(.18,.45),dice.uniform(-1.0,1.0)*(1-i/40),dice.uniform(-.05,.28)*(1-i/34),dice.uniform(-.6,.6)*(1-i/40),dice.choice([CREAM,"basement_concrete","basement_rock","basement_concrete"]),turn=[dice.uniform(-30,30),dice.uniform(0,90),dice.uniform(-30,30)]) for i in range(26)],hit(1.7,.45,.9,0,0,0)],merge=True,lods=True)
    # The hole's ragged edge, 2.2 m wide and 2.2 high: broken marble one side, broken block the other.
    edge=[]
    for i in range(30):
        t=i/29; 
        if t<.36: x,y=-1.1,2.2*t/.36
        elif t<.64: x,y=-1.1+2.2*(t-.36)/.28,2.2
        else: x,y=1.1,2.2*(1-(t-.64)/.36)
        edge.append(stone(i,dice.uniform(.18,.38),dice.uniform(.16,.34),dice.uniform(.24,.46),x+dice.uniform(-.05,.05),max(0,y-.12+dice.uniform(-.05,.05)),dice.uniform(-.06,.06),dice.choice([CREAM,"basement_concrete","basement_concrete","vault_steel"]),turn=[dice.uniform(-25,25),dice.uniform(-25,25),dice.uniform(-35,35)]))
    P["vault_breach"]=prop(edge,merge=True,lods=True)
    for i in range(5): dice.uniform(0,1),dice.uniform(0,1) # What the lumps in the bucket used to take from the dice.
    P["vault_digging"]=prop([sph(.27,.11,.27,-.45,.215,.15,"basement_concrete"),*[b(.07,.05,.08,-.45+x,.25,.15+z,"basement_concrete",.012,turn=[20+i*17,i*50,0]) for i,(x,z) in enumerate(((-.05,.03),(.04,-.04),(.03,.06)))]],
        [thing("pickaxe",.12,.0,.0,12,1.2,turn=[-7,0,-5]),thing("spade",.52,.0,.02,-14,turn=[-6,0,4]),thing("fire_bucket",-.45,0,.15,30)],merge=True)
    P["vault_lantern"]=prop([lathe([[.036,.09],[.047,.108],[.054,.135],[.053,.16],[.043,.19],[.036,.206]],0,0,0,"glass",16)],[thing("lantern_yellow")],script=S+"switch_lamp",merge=True)
    P["vault_rock_wall"]=prop([*[stone(i,dice.uniform(.5,1.1),dice.uniform(.4,.9),dice.uniform(.25,.5),-3.3+(i%8)*.94,(i//8)*.62-.1,dice.uniform(-.05,.06),"basement_rock",turn=[dice.uniform(-14,14),dice.uniform(-14,14),dice.uniform(-20,20)]) for i in range(32)]],merge=True,lods=True)
    P["vault_toys"]=prop(models=[thing("toys")],script=S+"gadget",merge=True)
    P["vault_washline"]=prop([tube([[-2.2,2.1,0],[0,2.02,0],[2.2,2.1,0]],.004,"#d9d5c4 r0.8")],[thing("washing",0,2.02)],merge=True)
    P["vault_shoe_bin"]=prop([b(1.1,.5,.6,0,0,0,"none",solid=True),*[b(1.1,.46,.022,0,.04,k*.282,GREY) for k in (-1,1)],*[b(.022,.46,.56,k*.53,.04,0,GREY) for k in (-1,1)],*[b(1.14,.03,.04,0,y,k*.285,DARK,r=.012) for k in (-1,1) for y in (.06,.48)],*[b(.04,.03,.6,k*.535,y,0,DARK,r=.012) for k in (-1,1) for y in (.06,.48)],
        *[b(.05,.51,.05,x,0,z,DARK,r=.012) for x in (-.535,.535) for z in (-.285,.285)],b(.36,.11,.006,0,.25,.296,"#e9dfc4 r0.8"),*[b(.22,.012,.003,0,y,.3,"#2a2a2a r0.8") for y in (.32,.285)],b(1.04,.1,.54,0,.02,0,DARK),],[thing("shoes_",dice.uniform(-.4,.4),.12+i*.014,dice.uniform(-.13,.13),kinds=("black","brown","brown","black"),turns=[(-25,25),(0,360),(-20,20)]) for i in range(18)],script=S+"gadget",merge=True)
    P["vault_checkers_table"]=prop([b(.8,.035,.8,0,.705,0,"maple",r=.01,solid=True),*[b(.66,.075,.022,0,.63,z,"maple") for z in (-.33,.33)],*[b(.022,.075,.66,x,.63,0,"maple") for x in (-.33,.33)],
        *[q for x in (-.33,.33) for z in (-.33,.33) for q in (hit(.05,.7,.05,x,0,z),b(.055,.09,.055,x,.62,z,DARK,r=.008),lathe([[.018,0],[.014,.02],[.017,.12],[.03,.45],[.02,.52],[.03,.56],[.026,.62]],x,0,z,DARK))],
        *[b(.66,.025,.025,0,.14,0,DARK,turn=[0,a,0]) for a in (45,-45)]],merge=True)
    P["vault_book_rack"]=prop([hit(1.2,1.3,.32,0,0,0),*[b(1.2,.03,.3,0,.08+i*.4,0,"maple") for i in range(4)],*[b(.03,1.32,.32,k*.6,0,0,"maple") for k in (-1,1)],*[q for i in range(70) if dice.random()>.08 for q in standing_book(.037,dice.uniform(.18,.27),.2,-.54+(i%26)*.041,.11+(i//26)*.4,0,dice.choice(["green","red","buff"]),("plain","bands")[i%3==0])]],script=S+"gadget",merge=True,lods=True)
    P["vault_urinal_partition"]=prop([s(.04,1.7,1.4,0,.2,0,"#a9b09c r0.4")],merge=False)
    P["vault_plank_shelf"]=prop([b(1.2,.03,.3,0,0,.15,GREY,r=.008),b(1.2,.04,.015,0,.015,.295,DARK,r=.005),*[q for k in (-1,1) for q in (b(.035,.24,.015,k*.5,-.24,.008,DARK),b(.035,.015,.25,k*.5,-.015,.125,DARK),tube([[k*.5,-.22,.02],[k*.5,-.02,.23]],.01,DARK))],
        *[cyl(.014,.008,k*.5,y,.018,"chrome",turn=[90,0,0]) for k in (-1,1) for y in (-.2,-.06)]],merge=True)
    P["vault_level_sign"]=prop([],script=S+"sign")
    # Ten suits on hooks, waiting. One is wet.
    suit=lambda x,m,l:[b(.44,.62,.16,x,1.02,.13,m,r=.05),*[b(.16,l,.13,x+k*.1,1.04-l,.13,m,r=.04) for k in (-1,1)],*[b(.12,.6,.11,x+k*.27,1.0,.13,m,r=.04,turn=[0,0,k*7]) for k in (-1,1)],b(.28,.32,.22,x,1.6,.14,m,r=.07),b(.2,.13,.02,x,1.68,.245,"#1c2624 r0.1 m0.2"),lathe([[.05,0],[.055,.08],[.03,.09]],x,1.54,.25,"#1c1e1e r0.6",12,turn=[90,0,0]),*[b(.13,.1,.26,x+k*.1,0,.16,"#1c1e1e r0.5",r=.03) for k in (-1,1)]]
    P["vault_suits"]=prop([hit(3.0,1.9,.3,0,0,.15),b(3.1,.1,.03,0,1.95,.015,"wood")],[thing("suit_"+("yellow","ochre","yellow")[i%3],-1.2+i*.6,.05,.01,yaw=(0,5,-4,3,-6)[i]) for i in range(5)],script=S+"gadget",merge=True)
    P["vault_trolley"]=prop([hit(.7,.86,.45,0,0,0),*[b(.7,.02,.45,0,y,0,"#c9ccc4 r0.3 m0.3") for y in (.22,.82)],*[b(.025,.84,.025,x,.04,z,"chrome") for x in (-.33,.33) for z in (-.2,.2)],lathe([[.0,0],[.1,.0],[.14,.05],[.135,.05],[.09,.01]],-.18,.84,0,"#e6e8e2 r0.2"),b(.2,.05,.12,.12,.84,-.05,"#e6e8e2 r0.3")],[thing("medicine_"+c,.02+i*.09,.84,.13,yaw=i*25-20) for i,c in enumerate(("amber","green","white"))],merge=True)
    P["vault_screen"]=prop([hit(1.6,1.7,.1,0,0,0),*[b(.5,1.36,.008,-.54+i*.54,.26,.02*(-1)**i,"#a9b7a4 r0.95",turn=[0,(-1)**i*9,0]) for i in range(3)],*[b(.54,.025,.025,-.54+i*.54,y,.02*(-1)**i,"#c9ccc4 r0.4 m0.3",r=.01,turn=[0,(-1)**i*9,0]) for i in range(3) for y in (.24,1.615)],
        *[q for i in range(4) for x in (-.81+i*.54,) for q in (cyl(.025,1.66,x,.06,0,"#c9ccc4 r0.4 m0.3"),sph(.045,.045,.045,x,1.7,0,"chrome",sides=10),b(.035,.03,.3,x,.04,0,"#c9ccc4 r0.4 m0.3",r=.012),*[sph(.05,.05,.05,x,0,z,"#1c1c1c r0.8",sides=8) for z in (-.14,.14)])]],merge=True)
    P["vault_pipes"]=prop([*[tube([[-3,y,.12],[3,y,.12]],r,m) for y,r,m in ((2.5,.09,GREY),(2.26,.06,"#7a3a30 r0.6"),(2.08,.04,"#8f8a72 r0.6"))],tube([[-1.2,2.26,.12],[-1.2,.9,.12],[-1.2,.9,.3]],.045,"#7a3a30 r0.6"),tube([[.9,2.5,.12],[.9,.0,.12]],.07,GREY),*[b(.05,.62,.1,x,2.0,.06,DARK) for x in (-2.4,0,2.4)],
        *[lathe([[.15,0],[.17,.012],[.15,.024],[.135,.012],[.15,0]],x,y,z,"#c23a2c r0.4",20,turn=[90,0,0]) for x,y,z in ((-1.2,1.2,.2),(.9,1.3,.22))],*[b(.3,.02,.02,x,y-.01,z+.01,"#c23a2c r0.4",turn=[0,0,a]) for x,y,z in ((-1.2,1.2,.2),(.9,1.3,.22)) for a in (20,110)],cyl(.18,.05,.9,1.75,.2,"#e8e2cc r0.4",turn=[90,0,0])],script=S+"gadget",merge=True)
    P["vault_tank"]=prop([hit(2.6,1.9,1.2,0,0,0),*fixed("tank",0,0,0),b(.9,.3,.01,0,.65,.606,YELLOW)],merge=True)
    P["vault_tools"]=prop([*stored("toolboard",1.8,.95,.1,0,.03,0,kit="works_things")],merge=True)
    P["vault_paper_stack"]=prop([q for i in range(9) for h,y,x,a,m in ((.006+.012*(i%3),sum(.006+.012*(j%3) for j in range(i)),.02*((i*7)%3-1),((i*37)%17)-8,["#e9dfc4 r0.9","#dccfae r0.9","#efe6cf r0.9"][i%3]),)
        for q in ([b(.23,.0016,.3,x,y+k*.003,0,m if k%2 else "#cbbd97 r0.9",turn=[0,a+(k*5)%3-1,0]) for k in range(max(2,round(h/.003)))]+([b(.236,.003,.306,x,y+h-.003,0,["#9a6a3c r0.8","#6f7a58 r0.8"][i%2],turn=[0,a,0])] if i%4==2 else []))]
        +[tube([[-.13,0,0],[-.125,.108,0],[.125,.108,0],[.13,0,0]],.0025,"#7a3a30 r0.8")],merge=True)
    P["vault_mirror_shelf"]=prop([b(.5,.7,.02,0,.3,.01,"#b8c4c2 r0.05 m0.8"),*[b(.54,.028,.035,0,y,.018,"chrome",r=.01) for y in (.278,.99)],*[b(.028,.71,.035,x,.29,.018,"chrome",r=.01) for x in (-.258,.258)],
        b(.54,.02,.14,0,.22,.07,"chrome",r=.008),cyl(.008,.52,0,.27,.135,"chrome",turn=[0,0,90]),*[cyl(.007,.04,x,.232,.134,"chrome") for x in (-.25,.25)],*[tube([[x,.16,.008],[x,.215,.11]],.008,"chrome") for x in (-.2,.2)],
        lathe([[.022,0],[.028,.005],[.028,.075],[.03,.082]],-.15,.24,.07,"#c9d8dc r0.15"),tube([[0,0,0],[.015,.11,.02]],.005,"#c23a2c r0.4",-.15,.25,.07),b(.085,.025,.055,.12,.24,.07,"#e9dfc4 r0.5",r=.012)],merge=True)
    # Half a tennis table on its own legs, with the other half folded up behind it.
    green,line,leg="#1f4a3a r0.45","#e6e4d8 r0.5","#30352f r0.45 m0.5"
    P["vault_table_tennis"]=prop([b(1.525,.022,1.37,0,.738,.805,green,solid=True),*[b(.02,.0024,1.37,k*.7525,.7588,.805,line) for k in (-1,1)],b(1.485,.0024,.02,0,.7588,1.48,line),
        *[b(.03,.05,1.3,k*.72,.688,.805,leg) for k in (-1,0,1)],*[b(1.47,.05,.03,0,.688,z,leg) for z in (.16,1.45)],
        *[tube([[k*.62,.7,1.3],[k*.62,.05,1.36]],.016,leg) for k in (-1,1)],*[tube([[k*.62,.7,.3],[k*.62,.05,.24]],.016,leg) for k in (-1,1)],*[tube([[-.62,.2,z],[.62,.2,z]],.011,leg) for z in (.255,1.345)],
        *[tube([[k*.62,.62,1.3],[k*.62,.62,.32]],.009,leg) for k in (-1,1)],*[cyl(.06,.022,k*.62-.011,.03,z,"#1a1b1a r0.7",turn=[0,0,90]) for k in (-1,1) for z in (.24,1.36)],hit(1.3,.7,.05,0,0,1.33),hit(1.3,.7,.05,0,0,.27),
        b(1.525,1.37,.022,0,.765,.108,green,solid=True),*[b(.02,1.37,.0024,k*.7525,.765,.1204,line) for k in (-1,1)],b(1.485,.02,.0024,0,2.115,.1204,line),b(.003,1.33,.002,0,.77,.1202,line),
        *[b(.03,2.1,.03,k*.6,.03,.078,leg) for k in (-1,1)],*[tube([[k*.6,1.7,.09],[k*.6,1.72,.0]],.012,leg) for k in (-1,1)],*[cyl(.03,.12,k*.66-.06,.735,.112,"#8b938a r0.35 m0.7",turn=[0,0,90]) for k in (-1,1)],
        b(1.0,.15,.018,0,2.15,.11,line,r=.004),b(1.03,.18,.012,0,2.135,.104,leg)],script=S+"table_tennis",merge=True,moves=True)
    # A board with chutes bent from ration tins, and jam jars to catch the marbles.
    ply,frame="maple","#7a5a38 r0.75"
    jar=lambda x:[lathe([[0,0],[.046,0],[.052,.008],[.052,.088],[.044,.098],[.044,.114],[.041,.114],[.041,.097],[.049,.086],[.049,.01],[0,.006]],x,.502,.085,"glass",18),
        lathe([[.044,.1],[.047,.1],[.047,.106],[.044,.106]],x,.502,.085,"#b9bdb2 r0.35 m0.7",18)]
    P["vault_marble_run"]=prop([b(1.7,1.56,.018,0,.46,.012,ply),*[b(.045,1.62,.05,k*.845,.43,.025,frame) for k in (-1,1)],b(1.735,.045,.05,0,2.03,.025,frame),b(1.735,.03,.15,0,.47,.075,frame),b(1.735,.036,.02,0,.469,.155,frame),
        *[b(.05,.47,.05,k*.8,0,.03,frame) for k in (-1,1)],hit(1.74,1.62,.12,0,.43,.06),hit(1.74,.43,.05,0,0,.03),*[q for x in (-.6,-.3,0,.3,.6) for q in jar(x)],
        # A patch of paint behind each jar, in the color of its marble.
        *[b(.17,.2,.0016,x,.5,.0218,m,turn=[0,0,a]) for x,m,a in ((-.6,"#5d86ae r0.8",1),(-.3,"#b5655c r0.8",-2),(0,"#dcb765 r0.8",1),(.3,"#6f9c7c r0.8",2),(.6,"#927aa6 r0.8",-1))],
        # A shaded lamp on an arm over the board. Its light is the script's.
        tube([[0,2.07,.03],[0,2.2,.05],[0,2.23,.2],[0,2.2,.32]],.009,"#30352f r0.45 m0.5"),lathe([[.09,0],[.095,0],[.06,.05],[.025,.075],[0,.078],[0,.07],[.055,.045]],0,2.11,.34,"#1f4a3a r0.4",24,turn=[12,0,0]),
        # The tin the marbles start from.
        lathe([[.018,0],[.02,0],[.045,.05],[.045,.12],[.043,.12],[.043,.051],[.018,.004]],-.5,1.88,.085,"#6d7350 r0.5 m0.3",20),lathe([[.0445,.09],[.047,.093],[.0445,.096]],-.5,1.88,.085,"#a9aea2 r0.35 m0.7",20),*[sph(.028,.028,.028,-.5+x,1.98,.085+z,m,12) for x,z,m in ((-.018,.01,"#2f6fae r0.08 m0.1"),(.016,.014,"#b8322a r0.08 m0.1"),(0,-.02,"#e0a92a r0.08 m0.1"))],
        b(.02,.05,.06,-.5,1.93,.03,"#a9aea2 r0.35 m0.7"),
        b(.36,.17,.002,.585,1.83,.0225,"#e9e2cc r0.85",turn=[0,0,-1.5]),*[cyl(.012,.006,.585+k*.165,1.99,.0235,"#c23a2c r0.4",turn=[90,0,0]) for k in (-1,1)]],script=S+"marble_run",merge=True,moves=True)
    return P

def write():
    props={**bank(),**shelter()}
    for k in ("vault_pen","vault_scope"): props.pop(k)
    wprops("vault",props,apart=True)
if __name__=="__main__": write()
