"""Posters and stickers, drawn by prints.py here."""
from floor_kit import *
def poster(id,picture,x,z,yaw,across=.6,y=1.68): return P("decor_"+id,"radio_print",x,z,yaw,y,picture=picture,across=across)
def sticker(id,picture,x,z,yaw,y,across=.15): return P("decor_"+id,"radio_print",x,z,yaw,y,picture=picture,across=across)
PROPS={"radio_print":prop([],script="radio/decor")}
PLACES=[
 # Lobby and live room side
 poster("lobby_quartet","quartet",-7.92,11.6,90,.58),poster("lobby_islanders","islanders",7.92,11.55,-90,.62),
 # Control room
 poster("control_overnight","overnight",-11.75,-4.92,0),poster("control_tower","tower",-8.72,-4.92,0,.56),poster("control_telephone","telephone",-19.84,2.35,90,.64),
 # Newsroom
 poster("news_mostly","news",-4.08,-9.2,-90,.7),poster("news_dial","dial",-4.08,-6.0,-90,.6),poster("news_equipment","equipment",-19.84,-13.3,90,.56,1.8),
 # Drama studio
 poster("drama_plays","drama",-3.92,-8.65,90,.62),poster("drama_mic","mic",11.92,-9.72,-90,.56),poster("drama_rain","rain",11.92,-7.47,-90,.56),
 # Transmitter and break room
 poster("transmitter_tower","tower",18.6,2.92,180,.62),poster("break_tarrow","tarrow",12.08,-11.02,90,.52,1.75),
 sticker("rack_freq","freq",-16.086,-4.62,90,1.5),sticker("rack_ivy","ivy",-16.086,-4.56,90,1.36,.13),sticker("rack_stay","stay_up",-16.086,-4.7,90,1.24,.14),
 sticker("rack_dead","dead_air",-16.086,-4.58,90,1.1,.13),
 sticker("locker_moths","moths",14.275,-5.34,90,1.45,.16),sticker("locker_far","far_out",14.275,-5.3,90,1.3,.15),
 sticker("vending_line","line_4",18.12,-5.45,-90,1.4,.18),sticker("vending_louder","louder",18.12,-5.5,-90,1.24,.16),
 sticker("cabinet_dead","dead_air",-19.55,-7.995,180,1.05,.16),
 sticker("tx_freq","freq",11.806,2.62,90,1.6,.18),sticker("tx_far","far_out",11.806,2.56,90,1.44,.16),
]
LIGHTS=[]
VIEWS=[{"name":f"radio_decor_{i}","level":52,"at":[x,1.67,z],"yaw":yaw,"pitch":-4} for i,(x,z,yaw) in enumerate([
 (-5.4,12.6,60),(-12.2,-2.4,-25),(-6.6,-8.4,-80),(9.6,-7.4,-65),(15.4,-8.5,40),(17.2,0.4,195),(-15.0,-3.3,40)],1)]
