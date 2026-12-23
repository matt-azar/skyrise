import sys,os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); sys.path.insert(0,'tools')
from floor_kit import *
FC="food_court/"
TEAL="#1f7f7c r0.35"; PEACH="#eaa888 r0.6"; PLUM="#4a2246 r0.6"; CREAM="#efe4d0 r0.5"; STEEL="steel"; DARK="#1d1f24 r0.4"
COL={"noodles":"#c83c30 r0.35","pizza":"#d89428 r0.35","burgers":"#3c98b8 r0.35","sweets":"#d86c9c r0.35"}
p={}
# seating
st=[]; seats=[]
for i in range(4):
    a=math.radians(45+90*i); x,z=.78*math.sin(a),.78*math.cos(a)
    st+=[tube([[0,.1,0],[x*.6,.1,z*.6],[x,.16,z],[x,.42,z]],.028,"#26282e r0.4 m0.5"),cyl(.36,.07,x,.42,z,[ "#e0785c r0.45","#1f8a86 r0.45"][i%2])]
    seats.append({"at":[rn(x),.49,rn(z)],"yaw":(45+90*i+180)%360,"size":[.4,.6,.4]})
p["food_table"]=prop([cyl(.9,.035,0,.72,0,"#f2e6d6 r0.3",solid=True),cyl(.92,.02,0,.728,0,"chrome"),cyl(.09,.72,0,0,0,"#26282e r0.4 m0.5",solid=True),cyl(.5,.03,0,0,0,"#26282e r0.4 m0.5"),
  b(.09,.1,.12,.06,.755,.05,"chrome",r=.01),b(.075,.012,.09,.06,.85,.05,"#f2e6d6 r0.3"),cyl(.035,.09,-.08,.755,.02,"#f2e6d6 r0.3"),cyl(.035,.09,-.04,.755,-.05,"#26282e r0.4 m0.5")]+st,seats=seats)
bo=[]
for sgn in (-1,1):
    bo+=[s(.5,.42,1.3,sgn*.82,0,0,PLUM),b(.52,.1,1.28,sgn*.8,.4,0,"#1f8a86 r0.4",r=.04),b(.12,.6,1.28,sgn*1.03,.48,0,"#1f8a86 r0.4",r=.05,solid=True),b(.14,.05,1.3,sgn*1.04,1.08,0,PEACH,r=.02)]
    bo+=[b(.012,.46,.02,sgn*.965,.55,q*.32,PLUM) for q in(-1,0,1)]
p["food_booth"]=prop(bo+[s(.72,.04,1.2,0,.73,0,"#f2e6d6 r0.3"),b(.74,.025,1.22,0,.737,0,"chrome"),cyl(.09,.73,0,0,0,"#26282e r0.4 m0.5",solid=True),cyl(.42,.03,0,0,0,"#26282e r0.4 m0.5"),
  b(.09,.1,.12,0,.77,-.5,"chrome",r=.01),cyl(.045,.15,.1,.77,-.5,"#c02828 r0.3"),cyl(.045,.15,-.1,.77,-.5,PEACH)],
  seats=[{"at":[sg*.78,.5,z],"yaw":-90*sg if sg>0 else 90,"size":[.5,.7,.55]} for sg in(-1,1) for z in(-.32,.32)])
p["food_planter"]=prop([s(3,.5,.62,0,0,0,"tile_teal"),b(3.06,.05,.68,0,.5,0,PEACH),b(2.86,.02,.48,0,.53,0,"#2a1c14 r1")],models=[model("pachira_aquatica_01",-.95+2,.5,0,only=["pachira_aquatica_01_bark_a","pachira_aquatica_01_leaves_a"]),model("potted_plant_02",0,.42,0,40),model("pachira_aquatica_01",.9-1.98,.5,.1,only=["pachira_aquatica_01_bark_c","pachira_aquatica_01_leaves_c"])])
p["food_column"]=prop([s(.6,3.6,.6,0,0,0,"tile_teal"),b(.64,.16,.64,0,1.1,0,PEACH),b(.64,.05,.64,0,1.3,0,"#d86c9c r0.4"),b(.66,.12,.66,0,0,0,DARK),b(.7,.3,.7,0,3.3,0,PLUM)])
ring=[]
for r,mat in((1.9,"#ff8fc0 g2.2"),(1.35,"#58e0d8 g2.0")):
    ring.append(tube([[r*math.cos(t*TAU/40),.05,r*math.sin(t*TAU/40)] for t in range(41)] if (TAU:=2*math.pi) else 0,.022,mat,sides=6))
p["food_ring"]=prop([lathe([[0,.1],[1.75,.1],[1.8,.12],[1.8,.3],[0,.3]],0,0,0,"#5a2c54 r0.8",sides=48),lathe([[2.0,.0],[2.12,.0],[2.12,.3],[2.0,.3]],0,0,0,PEACH,sides=48)]+ring)
p["food_fountain"]=prop([lathe([[1.55,0],[1.55,.4],[1.62,.42],[1.62,.48],[1.3,.48],[1.32,.42],[1.32,.02]],0,0,0,"tile_teal",sides=8),s(2.6,.46,2.6,0,0,0,"none"),lathe([[0,.02],[1.4,.02],[1.4,.12],[0,.12]],0,0,0,"tile_grid",sides=8),
  lathe([[0,.1],[.22,.1],[.16,.3],[.1,.6],[.42,.8],[.46,.86],[.4,.86],[.1,.78],[.06,1.0],[0,1.02]],0,0,0,PEACH,sides=24)],script=FC+"fountain")
p["food_table_57"]=prop([cyl(.8,.035,0,.72,0,"#f2e6d6 r0.3",solid=True),cyl(.09,.72,0,0,0,"#26282e r0.4 m0.5",solid=True),cyl(.5,.03,0,0,0,"#26282e r0.4 m0.5"),
  lathe([[.41,.42],[.405,.76],[0,.762]],0,0,0,"#e8d8e0 r0.9",sides=32),
  *[q for sg in(-1,1) for q in(s(.42,.05,.42,sg*.85,.43,0,"#1f8a86 r0.4"),b(.05,.45,.42,sg*1.05,.46,0,"#1f8a86 r0.4",r=.02),*[cyl(.03,.43,sg*.85+dx*.18,0,dz*.18,"chrome") for dx in(-1,1) for dz in(-1,1)],cyl(.17,.012,sg*.29,.762,0,"#f4f2ec r0.3"),b(.015,.004,.17,sg*.29,.762,.12,"chrome"),b(.015,.004,.17,sg*.29,.762,-.12,"chrome"))],
  b(.1,.08,.004,0,.762,-.24,"#f4f2ec",turn=[-12,0,0])],script=FC+"table_57",seats=[{"at":[sg*.82,.48,0],"yaw":90 if sg<0 else -90,"size":[.45,.8,.45]} for sg in(-1,1)])
# stalls
def counter(c): return prop([s(4,1.0,.7,0,0,0,"tile_grid"),b(4.04,.3,.02,0,.55,.36,c),b(4.04,.05,.02,0,.42,.36,PEACH),b(4.1,.05,.8,0,1.0,0,"#f2e6d6 r0.25",r=.015),b(4,.1,.62,0,0,.02,DARK),
   *[q for x in(-1.9,1.9) for q in(cyl(.03,.5,x,1.05,.1,"chrome"),)]])
for k,c in COL.items(): p["food_counter_"+k]=counter(c)
p["food_shelf_hot"]=prop([b(1.6,.02,.4,0,0,0,STEEL),b(1.6,.05,.36,0,.5,0,STEEL,r=.01),b(1.4,.012,.1,0,.488,0,"#ff8a40 g3"),*[b(.02,.5,.34,x,.01,0,STEEL) for x in(-.79,.79)],b(1.6,.09,.01,0,.51,.19,DARK)],script=FC+"food_shelf")
p["food_menu"]=prop([b(3.6,.66,.08,0,.06,0,DARK),b(3.5,.58,.01,0,.1,.036,"#fff2dc g1.1"),*[cyl(.02,.6,x,.7,0,DARK) for x in(-1.5,1.5)]],script=FC+"menu_board")
p["food_neon"]=prop([b(4.4,.62,.03,0,.05,0,"#1a1420 r0.3"),b(4.46,.03,.05,0,.03,0,"chrome"),b(4.46,.03,.05,0,.67,0,"chrome")],script=FC+"neon_sign")
p["food_shelf_wall"]=prop([b(2.4,.03,.3,0,0,0,STEEL),b(2.4,.03,.3,0,.4,0,STEEL),*[b(.02,.45,.28,x,-.02,0,STEEL) for x in(-1.1,1.1)],*[cyl(.13,.2,-1+i*.18,.03,0,["#c83c30 r0.5","#e8d8b0 r0.6","#3c98b8 r0.5","#58884a r0.5"][i%4]) for i in range(11)],*[b(.22,.18,.2,-.9+i*.3,.43,0,["#d8c8a8 r0.9","#b88858 r0.9","#e8e0d0 r0.8"][i%3]) for i in range(7)]])
p["food_worktop"]=prop([s(2.4,.05,.7,0,.87,0,STEEL),b(2.4,.03,.6,0,.25,0,STEEL),*[cyl(.04,.87,x,0,z,STEEL) for x in(-1.15,1.15) for z in(-.3,.3)],b(2.4,.1,.02,0,.92,-.34,STEEL),hit(2.4,.9,.7,0,0,0),
   b(.5,.03,.32,-.6,.92,0,"#e8e4d8 r0.7"),cyl(.22,.14,.35,.92,-.05,STEEL),cyl(.16,.2,.75,.92,-.08,STEEL),*[b(.4,.22,.4,-.8+i*.55,.28,0,["#d8c8a8 r0.9","#b88858 r0.9","#8a9aa0 r0.6"][i%3]) for i in range(4)]])
p["food_pots"]=prop([s(1.6,.9,.75,0,0,0,STEEL),b(1.6,.4,.03,0,.9,-.36,STEEL),*[cyl(.3,.02,x,.9,z,DARK) for x in(-.5,0,.5) for z in(-.15,.18)],*[b(.04,.04,.03,-.6+i*.24,.78,.38,DARK) for i in range(6)],
   lathe([[0,0],[.17,0],[.18,.02],[.18,.3],[.19,.31],[.17,.31],[.17,.24],[0,.24]],-.5,.92,.05,STEEL),cyl(.33,.01,-.5,1.155,.05,"#b8702a r0.1"),tube([[-.5,1.16,.1],[-.42,1.4,.2]],.008,"chrome"),
   *[lathe([[0,0],[.15,0],[.155,.01],[.155,.09],[.14,.09],[.14,.02],[0,.02]],.05,.92+.1*i,0,"#c89858 r0.8") for i in range(3)],lathe([[0,.0],[.155,0],[.15,.03],[.03,.06],[.03,.08],[0,.08]],.05,1.22,0,"#b88848 r0.8"),
   lathe([[0,0],[.08,0],[.17,.08],[.18,.12],[.165,.12],[.08,.02],[0,.02]],.55,.92,.1,DARK),tube([[.55,1.02,.26],[.6,1.05,.5]],.014,"wood")])
p["food_hood"]=prop([prism([[-1,0],[1,0],[.7,.45],[-.7,.45]],.9,0,0,0,STEEL),b(2.0,.08,.92,0,-.08,0,STEEL),b(.6,1.0,.5,0,.45,-.1,STEEL),b(1.2,.01,.2,0,-.085,0,"#fff2dc g2")])
p["food_burger_line"]=prop([s(2.7,.05,.8,.35,.875,0,STEEL),b(2.7,.7,.7,.35,.15,0,STEEL),hit(2.7,.92,.8,.35,0,0),b(1.5,.01,.2,0,.924,-.1,DARK),cyl(.3,.012,0,.925,.12,"wood"),s(.7,.06,.6,1.3,.92,0,DARK),b(.72,.12,.02,1.3,.95,-.3,STEEL),cyl(.02,.45,-.13,.92,-.21,"chrome"),cyl(.02,.45,.13,.92,-.21,"chrome"),b(2.7,.25,.02,.35,.92,-.39,STEEL),
   *[cyl(.11,.014,1.1+.2*(i%3),.98,-.12+.22*(i//3),"#4a2816 r0.75") for i in range(6)]],script=FC+"burger_line")
p["food_pizza_oven"]=prop([s(1.1,.92,.8,-.85,0,0,STEEL),b(1,.02,.7,-.85,.915,0,"wood"),s(1.1,1.0,.8,.6,0,0,STEEL),b(1.1,.35,.75,.6,1.3,-.02,STEEL,solid=True),b(1.1,.3,.05,.6,1,-.37,DARK),*[b(.12,.3,.75,x,1,-.02,STEEL) for x in(.11,1.09)],b(.85,.02,.74,.6,1.0,0,"#8a6a50 r0.95"),b(1.0,.08,.02,.6,1.45,.36,DARK),*[cyl(.04,.02,.3+.2*i,1.48,.37,"chrome",turn=[90,0,0]) for i in range(4)],
   *[cyl(.13,.07,-1.3+.18*i,.935,-.28,STEEL) for i in range(6)],*[cyl(.115,.012,-1.3+.18*i,1.0,-.28,c) for i,c in enumerate(["#b83018","#f4dc90","#a02818","#c8b49a","#1c1a1c","#3c8a30"])]],script=FC+"pizza_oven")
p["food_soft_serve"]=prop([s(.8,.9,.7,0,0,0,"#f4eef0 r0.3"),b(.82,.03,.72,0,.89,0,STEEL),s(.5,.85,.42,0,.92,-.06,STEEL),b(.46,.3,.02,0,1.42,.155,"#d86c9c r0.3"),b(.44,.04,.2,0,1.3,.2,STEEL),cyl(.03,.06,0,1.24,.24,"chrome"),cyl(.03,.05,-.13,1.25,.24,"chrome"),cyl(.03,.05,.13,1.25,.24,"chrome"),*[b(.02,.12,.03,x,1.33,.31,DARK) for x in(-.13,0,.13)],b(.44,.02,.2,0,.92,.24,DARK),
   *[lathe([[0,0],[.034,.115],[.038,.128]],.32,.95+.03*i,-.1,"#d8a050 r0.8") for i in range(6)]],script=FC+"soft_serve")
p["food_soda"]=prop([s(2.2,.95,.75,0,0,0,"tile_grid"),b(2.24,.05,.8,0,.95,.0,"#f2e6d6 r0.25",r=.015),b(2.2,.3,.02,0,.5,.38,TEAL),s(1.1,.85,.4,0,1.0,-.12,DARK),b(1.1,.4,.32,0,1.45,.0,STEEL,r=.02),b(1.12,.22,.04,0,1.86,.1,"#fff2dc g1.6"),b(1.0,.02,.24,0,1.145,.17,STEEL),b(1.0,.13,.24,0,1.0,.17,DARK),
   *[cyl(.08,.45,-.85+.13*i,1.0,-.1,"#f4f2ec r0.6") for i in range(2)],b(.14,.16,.2,.75,1.0,0,"chrome",r=.01),lathe([[0,0],[.05,0],[.05,.12],[.045,.12],[.045,.01],[0,.01]],.95,1.0,.1,"glass"),*[tube([[.95+.008*(i-3),1.0,.1],[.95+.018*(i-3),1.2,.1+.01*(i%3)]],.003,["#e8503a","#f4f2ec","#58b8d8"][i%3]) for i in range(7)]],script=FC+"soda_machine")
p["food_kiosk"]=prop([s(.5,1.75,.1,0,.05,0,CREAM),b(.56,.04,.36,0,0,0,DARK,r=.01),b(.46,.8,.02,0,.9,.055,DARK),b(.52,.2,.12,0,1.78,0,"#e8503a r0.35",r=.02),b(.14,.02,.06,.1,.72,.07,DARK),b(.12,.1,.05,-.1,.68,.07,DARK,r=.01)],script=FC+"order_kiosk")
p["food_board"]=prop([b(1.96,.78,.12,0,.02,0,DARK,r=.02),*[cyl(.02,.2,x,.8,0,DARK) for x in(-.8,.8)]],script=FC+"order_board")
p["food_gumballs"]=prop([lathe([[0,0],[.16,0],[.17,.03],[.05,.08],[.04,.7],[.11,.76],[0,.76]],0,0,0,"#c02828 r0.25"),b(.26,.24,.26,0,.76,0,"#c02828 r0.25",r=.03),sph(.36,.36,.36,0,.99,0,"#ffffff r0.02 a0.15"),lathe([[0,0],[.11,0],[.12,.03],[.03,.07],[0,.08]],0,1.33,0,"#c02828 r0.25"),b(.07,.05,.04,0,.79,.13,"chrome",r=.008),hit(.34,1.35,.34,0,0,0)],script=FC+"gumballs")
p["food_photo_booth"]=prop([s(1.7,.06,.95,0,0,0,DARK),s(1.7,2.0,.04,0,.05,-.46,PLUM),s(.05,2.0,.92,.83,.05,0,PLUM),s(.2,2.0,.92,-.75,.05,0,PLUM),s(.65,2.0,.04,-.5,.05,.46,PLUM),b(1.7,.3,.96,0,1.95,0,"#e0785c r0.4"),b(1.5,.2,.02,0,2.0,.49,"#fff2dc g1.4"),b(.02,.5,.6,-.645,1.12,0,"#10141c r0.1"),b(.02,.05,.6,-.64,1.68,0,"#fff6e0 g3"),cyl(.32,.06,.42,.52,0,DARK,solid=True),cyl(.05,.5,.42,.05,0,"chrome"),b(.12,.2,.04,.3,.7,.5,"chrome"),b(.03,1.35,.9,.8,.55,0,"#d8a040 r0.9"),
   *[b(.1,.38,.01,-.66+.13*i,1.1,.486,"#f4f2ec") for i in range(4)],*[b(.08,.075,.012,-.66+.13*i,1.115+.09*j,.486,["#3a4048","#50463e","#3c4a44"][(i+j)%3]) for i in range(4) for j in range(4)]],script=FC+"photo_booth")
p["food_rocket"]=prop([s(.9,.22,1.5,0,0,0,"#2a3a6a r0.4"),b(.94,.04,1.54,0,.2,0,"#f0c030 r0.4"),cyl(.12,.3,0,.22,0,DARK),b(.2,.3,.16,.3,.24,-.6,"#c02828 r0.4",r=.02)],script=FC+"rocket_ride")
p["food_pager"]=prop([cyl(.15,.03,0,0,0,DARK)],script=FC+"pager")
p["food_intercom"]=prop([b(.16,.05,.16,0,0,.02,"#3a3e44 r0.5",r=.01)],script=FC+"intercom")
p["food_muzak"]=prop([b(.42,.2,.2,0,0,0,"#5a3a28 r0.5",r=.01),b(.4,.18,.005,0,.01,.1,"#b8b4a8 r0.4"),b(.18,.05,.006,-.08,.12,.101,"#e8c070 g0.8")],script=FC+"muzak")
p["food_fortunes"]=prop([lathe([[0,0],[.1,0],[.11,.02],[.11,.17],[.08,.21],[.085,.23]],0,0,0,"#ffffff r0.03 a0.2")],script=FC+"fortune_jar")
p["food_breakers"]=prop([b(.36,.75,.1,0,1.05,0,"#6a7078 r0.5 m0.4"),b(.3,.62,.01,0,1.1,.052,"#c8c8c0 r0.6")],script=FC+"breaker_panel")
p["food_cake_box"]=prop([],script=FC+"cake_box")
p["food_cat"]=prop([],script=FC+"lucky_cat")
p["food_fryer"]=prop([s(.6,.84,.75,0,0,0,STEEL),*[b(.1,.13,.75,x,.8,0,STEEL) for x in(-.25,.25)],b(.6,.13,.12,0,.8,.32,STEEL),b(.6,.13,.12,0,.8,-.32,STEEL),b(.6,.4,.05,0,.9,-.36,STEEL)],script=FC+"fryer")
p["food_cctv"]=prop([b(.52,.42,.4,0,.01,0,"#2a2c30 r0.5",r=.03),b(.44,.34,.02,0,.06,.2,"#0c0c0e r0.3")],script=FC+"cctv")
p["food_snack"]=prop([],script=FC+"snack")
p["food_case"]=prop([s(1.6,.5,.7,0,0,0,"tile_grid"),b(1.6,.04,.7,0,.5,0,STEEL),b(1.6,.02,.6,0,.85,-.02,"glass"),b(1.6,.02,.6,0,1.2,-.05,STEEL),s(1.6,.72,.015,0,.52,.34,"glass"),*[b(.02,.7,.66,x,.52,0,STEEL) for x in(-.79,.79)],b(1.4,.012,.05,0,1.18,.15,"#fff2dc g3")])
p["food_register"]=prop([],models=[model("CashRegister_01")])
p["food_coffee"]=prop([],models=[model("CoffeeCart_01")])
p["food_bin"]=prop([s(.55,1.25,.5,0,0,0,TEAL),b(.57,.04,.52,0,1.25,0,PEACH),b(.4,.24,.02,0,.89,.245,DARK),*[b(.4,.015,.3,0,1.3+.022*i,0,"#6a3a3c r0.5") for i in range(6)]],script="waste_bin")
p["food_sink"]=prop([s(1.4,.06,.65,0,.86,0,STEEL) if 0 else hit(1.4,.92,.65,0,0,0),b(1.4,.05,.12,0,.87,.265,STEEL),b(1.4,.05,.16,0,.87,-.245,STEEL),b(.3,.05,.4,-.55,.87,.02,STEEL),b(.3,.05,.4,.55,.87,.02,STEEL),b(.8,.02,.4,0,.62,.02,STEEL),b(.8,.27,.02,0,.62,.22,STEEL),b(.8,.27,.02,0,.62,-.18,STEEL),b(.02,.27,.4,-.4,.62,.02,STEEL),b(.02,.27,.4,.4,.62,.02,STEEL),*[cyl(.04,.87,x,0,z,STEEL) for x in(-.65,.65) for z in(-.28,.28)],b(1.4,.35,.02,0,.92,-.32,STEEL)],script="tap")
p["food_fridge"]=prop([s(.05,1.9,.7,-.425,.1,0,STEEL),s(.05,1.9,.7,.425,.1,0,STEEL),s(.9,1.9,.04,0,.1,-.33,STEEL),b(.9,.1,.7,0,2.0,0,STEEL),b(.9,.1,.7,0,.0,0,DARK),*[b(.8,.02,.6,0,.12+.45*i,0,"#c8ccd0 r0.3 m0.5") for i in range(4)],b(.5,.02,.06,0,1.97,.1,"#eaf6ff g2"),*[cyl(.08,.22,-.3+.12*i,.59,0,["#f4f2ec r0.4","#c83c30 r0.4","#58884a r0.4"][i%3]) for i in range(6)],*[b(.3,.16,.4,-.2+.4*i,1.04,0,"#d8d4c8 r0.6") for i in range(2)],*[sph(.12,.12,.12,-.28+.14*i,1.49,0,["#c83020 r0.4","#e8c040 r0.5","#58983a r0.5"][i%3]) for i in range(5)]],script="hinged")
p["food_locker"]=prop([s(.02,1.8,.45,-.19,0,0,PEACH),s(.02,1.8,.45,.19,0,0,PEACH),s(.4,1.8,.02,0,0,-.22,PEACH),b(.4,.02,.45,0,1.8,0,PEACH),b(.4,.08,.45,0,0,0,DARK),b(.36,.02,.4,0,1.45,0,PEACH),b(.2,.5,.1,.0,.75,-.05,["#3c98b8 r0.9"][0],r=.04)],script="hinged")
p["food_rack"]=prop([*[b(1.5,.03,.5,0,.15+.5*i,0,STEEL) for i in range(4)],*[cyl(.035,1.9,x,0,z,STEEL) for x in(-.73,.73) for z in(-.23,.23)],hit(1.5,1.9,.5,0,0,0),*[b(.34,.28+.04*((i*3)%4),.36,-.55+.37*(i%4),.18+.5*(i//4),0,["#d8c8a8 r0.9","#b88858 r0.9","#e8e8e4 r0.7","#7aa0b0 r0.7"][(i*7)%4]) for i in range(11) if i!=5]])
p["food_corkboard"]=prop([b(1.6,1.0,.03,0,0,0,"#b8885a r0.95"),b(1.66,.04,.05,0,-.03,0,"wood"),b(1.66,.04,.05,0,.99,0,"wood"),b(.04,1.0,.05,-.81,0,0,"wood"),b(.04,1.0,.05,.81,0,0,"wood")])
p["food_office_desk"]=prop([],models=[model("metal_office_desk")])
json.loads  # keep
wprops("food_court",p)
W="tile_grid"; H="#e2bda4 r0.85"
rooms=[room("hall",[-20,1.3,20,15],"terrazzo","#6a3a62 r0.9"),room("noodles",[-20,-5,-14,1.3],"tile","ceiling",3.2),room("pizza",[-14,-5,-8,1.3],"tile","ceiling",3.2),room("burgers",[8,-5,14,1.3],"tile","ceiling",3.2),room("sweets",[14,-5,20,1.3],"tile","ceiling",3.2),
 room("kitchen",[-20,-15,-11,-5],"tile","ceiling",3.0),room("party_room",[-11,-15,-4,-5],"arcade_carpet","#6a3a62 r0.9",3.0),room("staff",[-4,-15,2,-5],"tile","ceiling",3.0),room("restroom",[2,-15,8,-7.4],"tile_grid","ceiling",2.8),room("back_hall",[2,-7.4,20,-5],"tile","ceiling",3.0),room("office",[8,-15,14,-7.4],"carpet","ceiling",3.0),room("freezer",[14,-15,20,-7.4],"steel","steel",2.8)]
walls=[wall("facade_south",[-20,15],[20,15],H,windows=(3.6,.5,.35,2.7),thickness=.3),wall("facade_west",[-20,1.3],[-20,15],H,windows=(3.4,.7,.35,2.7),thickness=.3),wall("facade_east",[20,1.3],[20,15],H,windows=(3.4,.7,.35,2.7),thickness=.3),
 wall("stall_west",[-20,-15],[-20,1.3],W,thickness=.3),wall("stall_east",[20,-15],[20,1.3],W,thickness=.3),wall("back_north",[-20,-15],[20,-15],W,thickness=.3)]+core("tile_teal")+[
 wall("front_west",[-20,1.3],[-8,1.3],PLUM,[gap("noodles",3,5.3,2.9),gap("pizza",9,5.3,2.9)]),wall("front_east",[8,1.3],[20,1.3],PLUM,[gap("burgers",3,5.3,2.9),gap("sweets",9,5.3,2.9)]),
 wall("between_west",[-14,-5],[-14,1.3],W),wall("between_east",[14,-5],[14,1.3],W),
 wall("behind_west",[-20,-5],[-8,-5],W,[door("noodles",1.2),door("pizza",10.8)]),wall("behind_east",[8,-5],[20,-5],W,[door("burgers",1.2),door("sweets",10.8)]),
 wall("kitchen_side",[-11,-15],[-11,-5],"#efe4d0 r0.7",[door("door",7.4)]),wall("party_side",[-4,-15],[-4,-5],"#efe4d0 r0.7",[door("door",7.4)]),wall("staff_side",[2,-15],[2,-5],"#cdb48c r0.8",[gap("way",8.8,1.6,2.3)]),wall("restroom_front",[2,-7.4],[8,-7.4],W,[door("door",1.4)]),wall("restroom_side",[8,-15],[8,-7.4],W),wall("party_lining",[-10.94,-14.8],[-4.06,-14.8],PLUM,thickness=.1),wall("staff_lining",[-3.94,-14.8],[1.94,-14.8],"#cdb48c r0.8",thickness=.1),wall("office_lining",[8.06,-14.8],[13.94,-14.8],"#b8a890 r0.85",thickness=.1),wall("office_lining_w",[8.12,-14.75],[8.12,-7.5],"#b8a890 r0.85",thickness=.1),wall("freezer_lining",[14.06,-14.8],[19.9,-14.8],STEEL,thickness=.1),wall("freezer_lining_e",[19.8,-14.75],[19.8,-7.5],STEEL,thickness=.1),wall("freezer_lining_w",[14.12,-14.75],[14.12,-7.5],STEEL,thickness=.1),
 wall("office_front",[8,-7.4],[14,-7.4],W,[door("door",1.6),{"id":"glass","kind":"window","at":4.1,"width":2.2,"height":1.2,"sill":1.0}]),wall("freezer_front",[14,-7.4],[20,-7.4],STEEL,[door("door",3)]),wall("office_side",[14,-15],[14,-7.4],"#b8a890 r0.85")]
pr=[P("fountain","food_fountain",0,8.4),P("order_board","food_board",0,5.6,y=2.62),P("kiosks","food_kiosk",-2.6,4.6,180,rep=(2,1,5.2,0)),
 P("soda","food_soda",4.6,1.85),P("bin_soda_a","food_bin",3.0,1.75),P("bin_soda_b","food_bin",6.2,1.75),
 P("photo_booth","food_photo_booth",-3.6,2.0),P("rocket","food_rocket",-6.8,2.6,155),P("gumballs","food_gumballs",-5.3,1.8),
 P("tables_west_a","food_table",-16.6,6.0,rep=(3,2,3.4,3.3),vary=20),P("tables_east_a","food_table",9.8,6.0,rep=(3,2,3.4,3.3),vary=20),
 P("booths_west","food_booth",-17.8,13.9,rep=(5,1,2.45,0)),P("booths_east","food_booth",5.6,13.9,rep=(4,1,2.45,0)),
 P("table_57","food_table_57",17.9,12.9),
 P("planter_w","food_planter",-5.6,7.8,90),P("planter_e","food_planter",5.6,7.8,90),P("planter_s","food_planter",0,14.3),
 P("columns","food_column",-7.4,4.2,rep=(2,2,14.8,7.4)),
 P("ring_fountain","food_ring",0,8.4,y=3.3),P("rings_west","food_ring",-13.2,7.7,y=3.3),P("rings_east","food_ring",13.2,7.7,y=3.3),
 P("bin_west","food_bin",-8.4,11.6,180),P("bin_east","food_bin",8.4,11.6,180)]
def stall(k,cx,passing):
    # `passing` is the side with the way in
    c=cx-passing*.6
    L=[P(k+"_counter","food_counter_"+k,c,.75),P(k+"_shelf","food_shelf_hot",c+.9,.72,y=1.05,stall=k),P(k+"_register","food_register",c-1.3,.75,y=1.05),P(k+"_sign","food_neon",cx,1.42,y=2.92,stall=k),P(k+"_menu","food_menu",cx,-.4,y=2.05,stall=k)]
    return L
pr+=stall("noodles",-17,1)+stall("pizza",-11,1)+stall("burgers",11,-1)+stall("sweets",17,-1)
pr+=[P("noodle_range","food_pots",-16.6,-4.5),P("noodle_hood","food_hood",-16.6,-4.4,y=2.15),P("noodle_top","food_worktop",-19.4,-2.2,90),P("noodle_wall_shelf","food_shelf_wall",-19.7,-2.2,90,y=1.5),P("noodle_sink","food_sink",-14.45,-2.4,-90),
 P("cat","food_cat",-17.82,.8,y=1.05),P("fortunes","food_fortunes",-18.25,.98,y=1.05),
 P("pizza_oven","food_pizza_oven",-11.6,-4.5),P("pizza_hood","food_hood",-11.2,-4.4,y=2.15),P("pizza_top","food_worktop",-13.5,-1.9,90),P("pizza_wall_shelf","food_shelf_wall",-13.75,-1.9,90,y=1.5),P("pizza_fridge","food_fridge",-8.5,-2,-90,door=[.9,1.8,.04],at=[0,1.05,.37],title="the fridge"),
 P("pager","food_pager",-12.1,.8,y=1.05),
 P("burger_line","food_burger_line",11.4,-4.5),P("burger_hood","food_hood",12.6,-4.4,y=2.15),P("fryer","food_fryer",13.5,-2.4,-90),P("burger_top","food_worktop",8.55,-1.6,90),P("burger_wall_shelf","food_shelf_wall",8.25,-1.6,90,y=1.5),P("sauce_note","document",8.2,-.1,90,y=1.4,standing=True,text="food_court/recipe"),
 P("soft_serve","food_soft_serve",15.4,-4.5),P("sweets_case","food_case",17.2,-4.5),P("croissants","food_snack",17.2,-4.5,y=.87,dish="croissant"),P("cakes","food_snack",17.2,-4.5,y=.54,dish="cake"),P("coffee","food_coffee",19.2,-1.8,-90),P("sweets_sink","food_sink",14.5,-2.0,90),
 P("comments","document",12.4,.62,12,y=1.056,text="food_court/comment_good"),P("comments_odd","document",15.3,.7,-8,y=1.056,text="food_court/comment_odd")]
# back
pr+=[P("island","food_worktop",-16.6,-9.8,rep=(2,1,2.42,0)),P("kitchen_range","food_pots",-18.6,-14.4,rep=(2,1,1.7,0)),P("kitchen_hoods","food_hood",-17.8,-14.3,y=2.1),P("kitchen_sinks","food_sink",-15.2,-14.5,rep=(2,1,1.5,0)),
 P("kitchen_fridges","food_fridge",-11.55,-14.0,-90,rep=(1,3,0,1.0),door=[.9,1.8,.04],at=[0,1.05,.37],title="the fridge"),P("kitchen_racks","food_rack",-19.5,-11.5,90,rep=(1,2,0,2.0)),P("kitchen_top","food_worktop",-14.6,-5.55,180),P("kitchen_wall_shelf","food_shelf_wall",-14.6,-5.25,180,y=1.5),P("cake_order","document",-16.3,-9.8,15,y=.925,text="food_court/cake_order"),
 P("party_table","food_party_table",-7.5,-10.6,place="on the party table",card=""),P("party_chairs_w","food_party_chair",-8.6,-12.2,90,rep=(1,4,0,1.0),vary=14),P("party_chairs_e","food_party_chair",-6.4,-12.2,-90,rep=(1,4,0,1.0),vary=14),P("party_head","food_party_chair",-7.2,-8.2,150),
 P("party_banner","food_words",-7.5,-14.74,y=2.0,text="HAPPY BIRTHDAY IVY",font="round",color="#f0b040",height=.42,glow=1.0),P("party_bunting","food_bunting",-7.5,-14.7,y=2.55),P("party_bunting_s","food_bunting",-7.5,-5.12,180,y=2.55),
 P("balloons_a","food_balloons",-9.9,-14.1,count=6),P("balloons_b","food_balloons",-5.0,-14.1,count=5),P("party_gift_table","food_stand",-10.3,-9.8),P("gift_a","food_present",-10.3,-9.8,20,y=.755,says="Something soft."),P("gift_b","food_present",-10.2,-8.9,-15,paper="#d86c9c r0.4",ribbon="#f4f2ec r0.4",size=[.4,.34,.4],says="It ticks once."),P("gift_c","food_present",-10.35,-10.75,40,paper="#1f8a86 r0.4",size=[.26,.5,.26],says="Empty, and heavier than it looks."),P("gift_d","food_present",-10.28,-9.83,-30,y=.955,paper="#f0b040 r0.4",ribbon="#c83c30 r0.4",size=[.18,.12,.14],says="One mitten, by the sound of it. Left."),P("party_card","document",-7.75,-8.95,-12,y=.752,text="food_court/invitation"),
 P("lockers","food_locker",-3.6,-14.48,rep=(7,1,.42,0),door=[.38,1.7,.02],at=[0,.94,.235],material=PEACH,title="the locker"),P("staff_table","food_table",-1.6,-10.4),P("staff_sofa","sofa",1.35,-10.6,-90),P("corkboard","food_corkboard",.4,-5.1,180,y=1.1),P("schedule","document",.75,-5.13,180,y=1.6,standing=True,text="food_court/schedule"),P("lost","document",0,-5.13,180,y=1.55,standing=True,text="food_court/lost"),
 P("breakers","food_breakers",-1.8,-5.13,180),P("staff_top","food_worktop",.55,-14.35),P("staff_microwave","microwave",1.2,-14.4,y=.92),P("wet_floor_sign","wet_floor_sign",5.4,-10.2,yaw=30),
 P("toilets","food_toilet",7.45,-14.0,-90,rep=(1,3,0,1.3)),P("cubicles","food_cubicle",6.85,-14.0,-90,rep=(1,3,0,1.3),door=[.7,1.8,.03],at=[0,1.1,.75],material="#1f8a86 r0.4",title="the door",angle=-80),P("restroom_sinks","food_basin",2.45,-13.4,90,rep=(1,3,0,1.2)),P("mirror","food_mirror",2.12,-12.2,90,y=1.2),P("dryer","food_dryer",2.1,-9.9,90,y=1.15),P("restroom_bin","food_bin",2.4,-9.0,90),
 P("sign_restroom","food_words",3.4,-7.29,y=2.4,text="RESTROOM",font="sign",color="#58e0d8",height=.16),P("sign_freezer","food_words",17,-7.29,y=2.4,text="FREEZER",font="sign",color="#a0d8ff",height=.16),P("sign_party","food_words",-3.9,-7.6,90,y=2.4,text="PARTY ROOM",font="round",color="#c8286e",height=.2,glow=1.0),
 P("office_desk","food_office_desk",11.2,-13.2,180),P("office_chair","office_chair",11.2,-14.1,180),P("cctv","food_cctv",11.75,-13.15,180,y=.79),P("intercom","food_intercom",10.9,-13.3,180,y=.79),P("muzak","food_muzak",13.5,-11.4,-90,y=1.32),P("muzak_cabinet","cabinet",13.55,-11.4,-90),
 P("inspection","document",9.2,-14.73,0,y=1.6,standing=True,fixed=True,text="food_court/inspection"),P("office_cabinets","cabinet",8.55,-11.6,90,rep=(1,2,0,.95)),P("office_plant","tall_plant",13.3,-8.2),P("clock","wall_clock",11.2,-14.73,y=2.2),P("office_armchair","armchair",9.2,-8.6,140),
 P("freezer_racks","food_rack",14.6,-13.6,90,rep=(1,3,0,1.8)),P("freezer_racks_e","food_rack",19.35,-13.6,-90,rep=(1,3,0,1.8)),P("freezer_racks_n","food_rack",17,-14.4),P("cake_box","food_cake_box",17.0,-13.2,y=.755),P("cake_stool","food_stand",17.0,-13.2),
 P("corner_plants","tall_plant",19.2,14.2),P("corridor_crates","food_crates",4.6,-5.4,180),P("corridor_crates_b","food_crates",15.0,-7.05,rep=(1,1,0,0)),P("corridor_rack","food_rack",13.2,-5.35,180),P("mop","food_mop",7.4,-7.0,20),P("corridor_board","food_corkboard",6.4,-5.1,180,y=1.1),P("comments_board","document",6.1,-5.13,180,y=1.6,standing=True,text="food_court/comment_odd"),
 P("staff_picture","picture",-3.9,-11.4,90),P("wall_bands","food_bands",0,1.42),P("sign_level","food_words",-4.4,1.48,y=3.12,text="Food Court",font="script",color="#ff78b4",height=.56,glow=1.35),P("sign_level_e","food_words",4.6,1.48,y=3.12,text="Open Late",font="script",color="#40e0d4",height=.56,glow=1.35)]
p["round_stand"]=0; del p["round_stand"]
WARM="#ffd2a0"
L=[Lt("party_light",-7.5,-10,2.6,e=1.5,r=8,c="#ffb8a0",panel=False),Lt("restroom_light",4.6,-11.2,2.78,(1.2,.3),e=1.3,r=7,c="#eef4ff"),Lt("ring_fountain",0,8.4,3.0,e=2.0,r=8,c="#ff9cc8",panel=False),Lt("rings_west",-13.2,7.7,3.0,e=2.2,r=8.5,c="#ffa8b8",panel=False),Lt("rings_east",13.2,7.7,3.0,e=2.2,r=8.5,c="#ffa8b8",panel=False),
 Lt("hall_spots",-16.6,4.2,3.58,(.22,.22),e=1.3,r=6,c=WARM,rep=(8,1,4.74,0)),Lt("booth_spots",-16.6,13.2,3.58,(.22,.22),e=1.1,r=6,c=WARM,rep=(8,1,4.74,0)),
 Lt("stall_lights",-17,-1.8,3.18,(1.2,.6),e=1.6,r=7,c="#fff0dc",rep=(2,1,6,0)),Lt("stall_lights_east",11,-1.8,3.18,(1.2,.6),e=1.6,r=7,c="#fff0dc",rep=(2,1,6,0)),
 Lt("kitchen_lights",-15.4,-12.4,2.98,(1.2,.6),e=1.4,r=8,c="#eef4ff",rep=(1,2,0,4.6)),Lt("staff_light",-1,-10,2.98,(1.2,.6),e=1.4,r=8,c="#eef4ff"),Lt("back_hall_light",6.5,-6.2,2.98,(1.2,.3),e=1.0,r=7,c="#eef4ff",rep=(2,1,9,0)),Lt("office_light",11,-11.2,2.98,(1.2,.6),e=1.3,r=7,c="#fff0dc"),Lt("freezer_light",17,-11.2,2.78,(1.2,.3),e=1.2,r=7,c="#bfe0ff")]
p["food_crates"]=prop([*[q for i,(x,y,t) in enumerate([(0,0,6),(0,.32,-4),(0,.64,9),(.55,0,-10),(.55,.32,3)]) for q in (b(.48,.3,.36,x,y,0,["#c83c30 r0.5","#3c98b8 r0.5","#1f8a86 r0.5"][i%3],turn=[0,t,0],r=.02),b(.42,.01,.3,x,y+.296,0,"#1d1f24 r0.8",turn=[0,t,0]))],hit(1.05,.9,.4,.25,0,0)])
p["food_mop"]=prop([lathe([[0,0],[.15,0],[.18,.3],[.17,.3],[.14,.05],[0,.05]],0,0,0,"#e8c030 r0.5"),cyl(.32,.01,0,.2,0,"#5a6460 r0.1"),tube([[.05,.1,0],[-.35,1.45,-.12]],.014,"wood"),b(.2,.14,.1,.1,.3,0,"#e8c030 r0.5"),hit(.36,.35,.36,0,0,0)])
p["food_words"]=prop([],script="glow_words")
p["food_balloons"]=prop([cyl(.12,.05,0,0,0,"#f0b040 r0.4 m0.4")],script=FC+"balloons")
p["food_present"]=prop([],script=FC+"present")
CH=[s(.4,.04,.4,0,.42,0,"#d86c9c r0.4"),b(.4,.36,.03,0,.5,-.19,"#d86c9c r0.4",r=.012,turn=[-6,0,0]),*[cyl(.025,.42,x,0,z,"chrome") for x in(-.17,.17) for z in(-.17,.17)]]
p["food_party_chair"]=prop(CH,seats=[{"at":[0,.47,0],"size":[.45,.85,.45]}])
hats=[]
for i in range(4):
    for sg in(-1,1):
        z=-1.6+i*1.0
        hats+=[cyl(.2,.01,sg*.38,.752,z,"#f4f2ec r0.5"),cyl(.07,.1,sg*.2,.752,z+.17,["#58b8d8 r0.4","#f0b040 r0.4","#d86c9c r0.4"][(i+(sg>0))%3])]
        if (i,sg)!=(3,1): hats.append(lathe([[0,.0],[.055,0],[.0,.15]],sg*.38,.765,z,["#f0b040 r0.5","#1f8a86 r0.5","#c83c30 r0.5","#8a5ab0 r0.5"][(i*2+(sg>0))%4]))
p["food_party_table"]=prop([s(1.15,.04,4.4,0,.71,0,"#d86c9c r0.8"),*[b(.004,.16,4.4,sg*.575,.59,0,"#d86c9c r0.8") for sg in(-1,1)],*[b(1.15,.16,.004,0,.59,sg*2.2,"#d86c9c r0.8") for sg in(-1,1)],b(.3,.004,4.4,0,.75,0,"#f4f2ec r0.8"),hit(1.0,.7,4.2,0,0,0),*[s(.06,.71,.06,x,0,z,"chrome") for x in(-.45,.45) for z in(-1.9,1.9)]]+hats,script=FC+"table_57")
p["food_bunting"]=prop([tube([[-3.2+.2*i,.12*((i%8-4)/4)**2,0] for i in range(33)],.006,"#f4f2ec")]+[prism([[-.09,0],[.09,0],[0,-.2]] if 0 else [[0,0],[.09,.2],[-.09,.2]],.004,-3.1+.2*i,.12*(((i+.5)%8-4)/4)**2-.2,.004,["#d86c9c r0.8","#58b8d8 r0.8","#f0b040 r0.8","#1f8a86 r0.8"][i%4]) for i in range(32)])
WHT="#f0eee8 r0.15"
p["food_toilet"]=prop([lathe([[0,0],[.11,0],[.1,.12],[.13,.25],[.19,.36],[.2,.4],[.15,.4],[.12,.28],[.05,.2],[0,.19]],0,0,.14,WHT),b(.4,.34,.17,0,.4,-.2,WHT,r=.02),b(.42,.03,.19,0,.74,-.2,WHT,r=.01),cyl(.05,.012,0,.77,-.2,"chrome"),b(.2,.38,.25,0,0,-.12,WHT,r=.03),hit(.4,.4,.7,0,0,0),cyl(.1,.1,.45,.6,.1,"#f4f2ec",turn=[0,0,90])],script="toilet",seats=[{"at":[0,.42,.14],"size":[.42,.45,.45]}])
p["food_cubicle"]=prop([s(.03,1.9,1.55,.64,.15,.0,"#1f8a86 r0.4"),s(.27,1.9,.03,.5,.15,.75,"#1f8a86 r0.4"),s(.27,1.9,.03,-.5,.15,.75,"#1f8a86 r0.4"),b(1.3,.04,.04,0,2.03,.75,"chrome"),*[cyl(.03,.15,x,0,.75,"chrome") for x in(-.6,.6)]],script="hinged")
p["food_basin"]=prop([lathe([[0,.62],[.1,.62],[.2,.72],[.25,.86],[.25,.88],[.21,.88],[.16,.76],[.05,.7],[0,.7]],0,0,.06,WHT),b(.52,.05,.12,0,.83,-.16,WHT,r=.015),cyl(.16,.62,0,0,-.05,WHT),hit(.5,.88,.45,0,0,0)],script="tap",spout=0) if 0 else prop([lathe([[0,.62],[.1,.62],[.2,.72],[.25,.86],[.25,.88],[.21,.88],[.16,.76],[.05,.7],[0,.7]],0,0,.06,WHT),b(.52,.05,.12,0,.83,-.16,WHT,r=.015),cyl(.16,.62,0,0,-.05,WHT),hit(.5,.88,.45,0,0,0)],script="tap")
p["food_mirror"]=prop([b(3.6,.9,.02,0,0,0,"#c8d0d4 r0.03 m1"),b(3.66,.04,.03,0,-.03,0,"chrome"),b(3.66,.04,.03,0,.9,0,"chrome")])
p["food_dryer"]=prop([b(.3,.26,.18,0,0,.09,"#e8e6e0 r0.25",r=.03),cyl(.07,.05,0,-.04,.12,"chrome"),cyl(.05,.02,0,.13,.18,"chrome",turn=[90,0,0])],script="hand_dryer")
bands=[]
for y,h_,c in((2.62,.1,"#eaa888 r0.6"),(2.76,.05,"#d86c9c r0.5"),(2.85,.03,"#f0b040 r0.5")): bands.append(b(16,h_,.02,0,y-.2 if 0 else y-1.6,0,c))
p["food_bands"]=prop([b(6.9,h_,.02,sx*4.45,y,0,c) for y,h_,c in((1.02,.12,PEACH),(1.18,.05,"#d86c9c r0.5"),(1.27,.03,"#f0b040 r0.5")) for sx in(-1,1)])
p["food_stand"]=prop([cyl(.5,.75,0,0,0,STEEL,solid=True),cyl(.56,.02,0,.735,0,STEEL)])
for q in pr:
    if q["kind"]=="round_stand": q["kind"]="food_stand"
wprops("food_court",p)
wfloor("food_court",3.6,rooms,walls,pr,L,baseboard="tile_teal")
stop(3,"Food Court","food_court")
def V(n,x,z,yaw,pitch=-4,y=1.67,**k): return {"name":"food_"+n,"level":3,"at":[x,y,z],"yaw":yaw,"pitch":pitch,**k}
views([V("arrival",0,2.6,180),V("west",-3.5,12,65),V("east",3.5,12.3,-60),V("noodles",-15.5,5.2,15),V("sweets",15.6,5.4,-15),V("burger_line",11.5,-2.6,10,-14),V("pizza",-11.2,-2,10,-12),V("elevator_wall",.4,6.4,20,-6),V("elevator_wall_e",.5,5.6,-40,-8),V("table_57",15.3,10.2,-140,-12),V("kitchen",-11.8,-6,45,-8),V("staff",1.4,-6,35,-8),V("party",-5,-6.2,30,-10),V("restroom",3.2,-8.2,-30,-10),V("back_hall",2.6,-6.2,-90,-4),V("office",9,-8.3,-25,-10),V("freezer",17,-8,0,-10),V("fountain",2.6,5.6,140,-16),V("hot_shelf",-15.6,2.6,20,-12)],"food_")
