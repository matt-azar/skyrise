"""The rooms, walls and monitor speakers of the radio station."""
from floor_kit import *
C="radio_cream"; W="radio_walnut"; B="radio_baffle"
H=3.4
ROOMS=[
 room("lobby",[-8,1.3,8,15],"radio_carpet","ceiling"),
 room("control",[-20,-5,-8,4],"radio_carpet","ceiling",3.1),
 room("live_room",[-20,4,-8,15],"wood","ceiling"),
 room("library",[8,3,20,15],"radio_carpet","ceiling"),
 room("transmitter",[8,-5,20,3],"tile","ceiling"),
 room("newsroom",[-20,-15,-4,-5],"radio_carpet","ceiling"),
 room("drama",[-4,-15,12,-5],"wood","ceiling"),
 room("break_room",[12,-15,20,-5],"tile","ceiling"),
]
def window(id,at,w,h,sill): return {"id":id,"kind":"window","at":at,"width":w,"height":h,"sill":sill}
# Windows of 2.6 every 3 meters, narrower where a wall between two rooms meets the outside.
def outside(cuts):
    made=[]
    for n in range(13):
        west,east=n*3+.7,n*3+3.3
        for cut in cuts:
            if west-.35<cut+20<east+.35:
                for part,(a,c) in enumerate(((west,cut+20-.35),(cut+20+.35,east))):
                    if c-a>.6: made.append(window(f"window_{n+1}_{part+1}",round((a+c)/2,3),round(c-a,3),2.1,.6))
                break
        else: made.append(window(f"window_{n+1}",n*3+2,2.6,2.1,.6))
    return made
WALLS=[
 wall("facade_north",[-20,-15],[20,-15],C,outside((-4,12)),thickness=.3),
 wall("facade_south",[-20,15],[20,15],C,outside((-8,8)),thickness=.3),
 wall("facade_west",[-20,-15],[-20,15],C,thickness=.3),
 wall("facade_east",[20,-15],[20,15],C,thickness=.3),
 *core(W),
 wall("lobby_west",[-8,1.3],[-8,15],W,[door("control",1.6),door("live",9.2)]),
 wall("lobby_east",[8,1.3],[8,15],W,[gap("library",8.2,2.4,2.5)]),
 wall("glass_wall",[-20,4],[-8,4],B,[window("glass",5.5,5.0,1.3,.95),door("side",10.6)]),
 wall("library_back",[8,3],[20,3],C,[door("transmitter",9)]),
 wall("north_west",[-20,-5],[-8.15,-5],C,[door("news",7)]),
 wall("north_east",[8.15,-5],[20,-5],C,[door("drama",1.85),door("break",8.85)]),
 wall("news_side",[-4,-15],[-4,-5],C,[door("drama",7.6)]),
 wall("drama_side",[12,-15],[12,-5],C,[door("break",3)]),
]
PROPS={
 "radio_air":prop([],script="radio/air"),
 "radio_monitor":prop([b(.3,.44,.26,0,0,0,"radio_walnut",.012),cyl(.19,.02,0,.1,.13,"#1a1614 r0.8",turn=[90,0,0]),cyl(.07,.02,0,.33,.13,"#c9b48a r0.4 m0.4",turn=[90,0,0]),b(.05,.12,.12,0,.16,-.17,"metal_dark"),
  *[lathe([[r,0],[r+.014,0],[r+.01,.014],[r+.003,.014],[r,0]],0,y,z,m,32,turn=[90,0,0]) for r,y,z,m in ((.094,.103,.14,"chrome"),(.032,.333,.14,"chrome"))],
  lathe([[0,.012],[.022,.008],[.03,0],[0,0]],0,.104,.15,"#2c2826 r0.5",24,turn=[90,0,0]),
  *[b(.004,.004,.004,x,y,.132,"chrome",.001) for x in (-.125,.125) for y in (.015,.42)],b(.07,.016,.004,0,.045,.132,"#c9b48a r0.4 m0.4",.001),
  *[cyl(.035,.012,x,-.012,0,"#1a1614 r0.8") for x in (-.11,.11)]],script="radio/monitor"),
}
PLACES=[P("air","radio_air",-14,-1),
 P("monitor_lobby_w","radio_monitor",-7.7,6.6,90,2.6),P("monitor_lobby_e","radio_monitor",7.7,12.5,-90,2.6),
 P("monitor_control","radio_monitor",-19.7,-1,90,2.45),
 P("monitor_live","radio_monitor",-14,14.7,180,2.75),
 P("monitor_library","radio_monitor",19.7,9,-90,2.6),
 P("monitor_transmitter","radio_monitor",14,-4.75,0,2.6),
 P("monitor_news","radio_monitor",-19.7,-10,90,2.6),
 P("monitor_drama","radio_monitor",4,-5.25,180,2.6),
 P("monitor_break","radio_monitor",19.7,-10,-90,2.6)]
LIGHTS=[]
VIEWS=[]
