#!/usr/bin/env python3
"""The Vault and the Shelter (B6): a bank that failed in 1929, and next to it the
shelter somebody built in 1962. They meet at the breach.

  tools/floors/basement_vault.py && scripts/generate
"""
from basement_kit import *
import basement_vault_props

L=-6
BANK,STONE,STEEL="vault_bank_wall","vault_bank_floor","vault_steel"
SHELTER,CLEAN,PLANT,FLOOR="vault_shelter_wall","vault_shelter_wall_clean","vault_shelter_wall_plant","vault_shelter_floor"
PLASTER,GREY="hotel_plaster","#a3a596 r0.9"
WOOD="vault_walnut"
WARM,COOL,GOLD="#ffe6c6","#e6ecda","#ffdaac"
S,N,E,W=180,0,270,90 # A prop on the south wall faces north, and so on.

def W_(id,a,c,mat,*openings,height=2.7,t=None):
    """A wall whose openings are given by where they are on the plan: (kind, id, place, width, height)."""
    start=a[0] if a[1]==c[1] else a[1]
    made=[{"id":o[1],"kind":o[0],"at":rn(o[2]-start),"width":o[3] if len(o)>3 else .95,"height":o[4] if len(o)>4 else 2.1} for o in openings]
    return wall(id,a,c,mat,sorted(made,key=lambda o:o["at"]),thickness=t,height=height)
def doc(id,text,x,z,yaw=0,y=None,standing=False,fixed=False):
    more={**({"standing":True} if standing else {}),**({"fixed":True} if fixed or standing else {})}
    return P(id,"document",x,z,yaw,y,text="basement_vault/"+text,**more)
def poster(id,index,x,z,yaw,y=1.55,**k): return P(id,"vault_picture",x,z,yaw,y,index=index,**k)
def sign(id,text,x,z,yaw,y,letter=.12,**k): return P(id,"vault_level_sign",x,z,yaw,y,text=text,letter=letter,**k)

rooms=[
    room("vestibule",[-8,1.3,8,14],STONE,PLASTER,4.6),
    room("hall",[-30,1.3,-8,17.3],STONE,PLASTER,6.6),
    room("bookkeeping",[-30,-9,-19,1.3],"hotel_parquet",PLASTER,3.4),
    room("manager",[-19,-9,-8,1.3],"hotel_parquet",PLASTER,3.4),
    room("booths",[-30,17.3,-8,23.5],STONE,PLASTER,3.2),
    room("guardroom",[-8,14,0,22],"hotel_parquet",PLASTER,3.2),
    room("vault_foyer",[-37,7,-30,15],STONE,STEEL,3.2),
    room("boxes_new",[-46,6,-37,16],STONE,STEEL,3.2),
    room("boxes_old",[-46,-4,-37,6],STONE,STEEL,3.2),
    room("cash_cage",[-46,16,-37,24],STONE,STEEL,3.2),
    room("breach",[-44,-11.4,-39,-4],"basement_floor","basement_rock",2.8),
    room("gallery",[-46,-14,46,-11.4],FLOOR,GREY,2.5),
    room("water_store",[-46,-30,-26,-14],"basement_floor",GREY,3.4),
    room("ration_store",[-26,-30,-10,-14],"basement_floor",GREY,3.0),
    room("air_plant",[-10,-30,6,-14],"basement_floor",GREY,4.6),
    room("generator_room",[6,-30,16,-14],"basement_floor",GREY,4.6),
    room("dorm_north",[16,-30,46,-14],FLOOR,GREY,2.7),
    room("command",[8,-11.4,20,-1],FLOOR,GREY,3.2),
    room("intake",[8,-1,20,8],FLOOR,GREY,2.7),
    room("b_street",[20,-11.4,22.6,14],FLOOR,GREY,2.5),
    room("sickbay",[22.6,-11.4,33,-1.2],FLOOR,GREY,2.7),
    room("classroom",[33,-11.4,46,-1.2],FLOOR,GREY,2.7),
    room("a_street",[22.6,-1.2,46,1.2],FLOOR,GREY,2.5),
    room("dorm_south",[22.6,1.2,46,14],FLOOR,GREY,2.7),
    room("airlock",[8,8,13.5,14],FLOOR,GREY,2.7),
    room("showers",[13.5,8,20,14],FLOOR,GREY,2.7),
    room("rec_room",[8,14,20,21],FLOOR,GREY,2.7),
    room("chapel",[8,21,15,26],FLOOR,GREY,2.7),
    room("latrines",[15,21,20,26],FLOOR,GREY,2.7),
    room("canteen",[20,14,36,26],FLOOR,GREY,3.0),
    room("kitchen",[36,14,46,26],FLOOR,GREY,3.0),
    room("surface_lock",[0,14,8,24],FLOOR,GREY,5.5),
]
walls=[
    *basement_core(L,BANK,4.6),
    # The bank
    W_("vestibule_west",[-8,1.3],[-8,17.3],BANK,("gap","way",11,3.8,3.4),height=6.6),
    W_("vestibule_east",[8,1.3],[8,14],BANK,("gap","blast_way",11,1.98,2.4),height=4.6),
    W_("vestibule_south",[-8,14],[0,14],BANK,("door","guard_door",-4),height=4.6),
    W_("vestibule_south_b",[0,13.93],[8,13.93],BANK,height=4.6,t=.14),
    W_("hall_north",[-30,1.3],[-8,1.3],BANK,("door","books_door",-24),("door","manager_door",-13),height=6.6),
    W_("hall_south",[-30,17.3],[-8,17.3],BANK,("gap","booths_way",-19,2.4,2.6),("gap","booths_way_b",-10,1.4,2.4),height=6.6),
    W_("hall_west",[-30,1.3],[-30,17.3],BANK,("gap","vault_way",11,4.3,3.98),height=6.6),
    W_("tellers_end",[-9.7,4.8],[-8,4.8],BANK,height=2.6),
    W_("tellers_start",[-30,4.8],[-29,4.8],BANK,height=2.6),
    W_("books_west",[-30,-9],[-30,1.3],BANK,height=3.4),
    W_("books_north",[-30,-9],[-8,-9],BANK,height=3.4),
    W_("books_east",[-19,-9],[-19,1.3],BANK,height=3.4),
    W_("manager_east",[-8,-9],[-8,-5.5],BANK,height=3.4),
    W_("booths_west",[-30,17.3],[-30,23.5],BANK,height=3.2),
    W_("booths_south",[-30,23.5],[-8,23.5],BANK,height=3.2),
    W_("booths_east",[-8,17.3],[-8,23.5],BANK,("door","guard_side_door",18.7),height=3.2),
    W_("booths_front",[-30,20],[-8,20],WOOD,*[("gap",f"booth_{i+1}",-28.9+i*2.2,.94,2.12) for i in range(10)],height=3.2,t=.12),
    *[W_(f"booth_wall_{i+1}",[rn(-27.8+i*2.2),20],[rn(-27.8+i*2.2),23.5],WOOD,height=3.2,t=.1) for i in range(9)],
    W_("guard_west",[-8,14],[-8,17.3],BANK,height=6.6),
    W_("guard_south",[-8,22],[0,22],BANK,height=3.2),
    W_("guard_east",[-.07,14],[-.07,22],BANK,height=3.2,t=.14),
    # Behind the great door
    W_("foyer_inside",[-31.2,7],[-31.2,15],STEEL,("gap","vault_way_in",11,4.2,3.1),height=3.2,t=.12),
    W_("foyer_north",[-37,7],[-30,7],STEEL,height=3.2),
    W_("foyer_south",[-37,15],[-30,15],STEEL,height=3.2),
    W_("boxes_east",[-37,-4],[-37,24],STEEL,("gap","day_gate",11,4.5,2.62),height=3.2),
    W_("boxes_west",[-46,-4],[-46,24],STEEL,height=3.2),
    W_("boxes_between",[-46,6],[-37,6],STEEL,("gap","old_way",-41.5,1.6,2.4),height=3.2),
    W_("cage_wall",[-46,16],[-37,16],STEEL,("door","cage_door",-41.5),height=3.2),
    W_("cage_south",[-46,24],[-37,24],STEEL,height=3.2),
    W_("boxes_north",[-46,-4],[-37,-4],STEEL,("gap","breach_in",-41.5,2.2,2.2),height=3.2,t=.3),
    W_("breach_west",[-44,-11.4],[-44,-4],"basement_rock",height=2.8),
    W_("breach_east",[-39,-11.4],[-39,-4],"basement_rock",height=2.8),
    # The shelter
    W_("north_wall",[-46,-30],[46,-30],SHELTER,*[("gap",f"far_{-l['above']}",l["far"],1.2,2.2) for l in links_on(L)],height=4.6),
    W_("west_wall",[-46,-30],[-46,-11.4],SHELTER,height=3.4),
    W_("gallery_north",[-46,-14],[46,-14],SHELTER,("door","water_door",-36),("door","ration_door",-18),("door","air_door",-2),("door","generator_door",13),("door","dorm_door_a",22),("door","dorm_door_b",40),height=4.6),
    W_("gallery_south",[-46,-11.4],[46,-11.4],SHELTER,("gap","breach_out",-41.5,2.2,2.2),("door","command_door",14),("gap","b_street_way",21.3,2.3,2.2),("door","sickbay_door",27),("door","class_door",42),height=3.2),
    W_("east_wall",[46,-30],[46,26],SHELTER,height=3.0),
    W_("stores_wall",[-26,-30],[-26,-14],SHELTER,("door","stores_door",-26),height=3.4),
    W_("air_west",[-10,-30],[-10,-14],PLANT,height=4.6),
    W_("air_east",[6,-30],[6,-14],PLANT,("door","plant_door",-20),height=4.6),
    W_("dorm_west",[16,-30],[16,-14],SHELTER,("door","dorm_side_door",-27),height=4.6),
    W_("shelter_edge",[8.17,-11.4],[8.17,14],SHELTER,("gap","blast_way_in",11,1.98,2.4),height=3.2,t=.12),
    W_("command_south",[8,-1],[20,-1],SHELTER,("door","command_side_door",11),height=3.2),
    W_("b_street_west",[20,-11.4],[20,14],SHELTER,("gap","intake_way",3,2.0,2.2),("door","showers_door",12.5),height=3.2),
    W_("b_street_east",[22.6,-11.4],[22.6,14],SHELTER,("gap","a_street_way",0,2.0,2.2),("door","dorm_end_door",10),height=2.7),
    W_("a_street_north",[22.6,-1.2],[46,-1.2],SHELTER,("door","sickbay_side_door",28),("door","class_side_door",37),height=2.7),
    W_("a_street_south",[22.6,1.2],[46,1.2],SHELTER,("door","dorm_south_door_a",28),("door","dorm_south_door_b",41),height=2.7),
    W_("sickbay_class",[33,-11.4],[33,-1.2],CLEAN,height=2.7),
    W_("intake_south",[8,8],[20,8],SHELTER,("gap","showers_way",16.7,1.4,2.2),height=2.7),
    W_("airlock_east",[13.5,8],[13.5,14],CLEAN,("gap","airlock_way",11,1.5,2.2),height=2.7),
    W_("south_street",[0,14.07],[8,14.07],SHELTER,height=5.5,t=.14),
    W_("rec_north",[8,14],[20,14],SHELTER,height=2.7),
    W_("canteen_north",[20,14],[46,14],SHELTER,("gap","canteen_way",21.3,1.8,2.2),("door","canteen_dorm_door",30),height=3.0),
    W_("rec_west",[8,14],[8,26],SHELTER,("door","surface_door",17.5),height=5.5),
    W_("rec_south",[8,21],[20,21],SHELTER,("gap","chapel_way",11,1.6,2.2),("door","latrine_door",18),height=2.7),
    W_("canteen_west",[20,14],[20,26],SHELTER,("gap","rec_way",17,1.8,2.2),height=3.0),
    W_("chapel_east",[15,21],[15,26],SHELTER,height=2.7),
    W_("south_wall",[8,26],[46,26],SHELTER,height=3.0),
    W_("kitchen_wall",[36,14],[36,26],CLEAN,("gap","hatch_way",18.5,3.0,2.2),("door","kitchen_door",23.5),height=3.0),
    W_("surface_west",[.07,14],[.07,24],SHELTER,height=5.5,t=.14),
    W_("surface_south",[0,24],[8,24],SHELTER,height=5.5),
]

DESK=dict(columns=[-.68,.68],rows=3,front_size=[.44,.195],depth=.55,top=.6,face=.38)
FILES=dict(columns=[0],rows=4,front_size=[.46,.29],depth=.46,top=1.17,face=.24)
vestibule=[
    P("vestibule_seal","vault_seal",0,7.6),
    P("vestibule_light","vault_chandelier",0,7.6,y=2.3),
    *[P(f"vestibule_pilaster_{i}","vault_pilaster",x,z,yaw) for i,(x,z,yaw) in enumerate([(-7.5,1.4,0),(-2.4,1.4,0),(2.4,1.4,0),(5.9,1.4,0),(-7,13.9,180),(-1.6,13.9,180),(2.6,13.86,180),(7.2,13.86,180),(7.9,4,270),(7.9,8.6,270),(-7.9,4,90),(-7.9,8.2,90)])],
    P("vestibule_way","vault_way",-8,11,90),
    sign("vestibule_way_sign","CORN & HARBOR TRUST",-7.79,11,90,3.62,.2,bank=True),
    doc("vestibule_cornerstone","cornerstone",-7.85,6.1,90,1.6,True),
    doc("vestibule_closed","closed",-7.88,2.6,90,1.6,True),
    P("vestibule_night","vault_night_chute",7.1,1.4,0,1.3),
    P("vestibule_bench","vault_bench",4.9,13.5,180),
    P("vestibule_bench_b","vault_bench",7.5,6.3,270),
    P("vestibule_palm","tall_plant",-7.3,13.2),
    P("vestibule_blast_door","vault_blast_door",8.09,11,270),
    sign("vestibule_shelter_sign","FALLOUT SHELTER",7.88,11,270,2.95,.26),
    poster("vestibule_poster",0,7.88,9.25,270,1.6),
    P("vestibule_torch","basement_torch",7.88,12.8,270,1.4),
    P("vestibule_emergency","basement_emergency",-5.4,13.9,180,2.4),
    P("vestibule_sconces","vault_sconce",-7.9,3.3,90,2.3),P("vestibule_sconce_b","vault_sconce",-7.9,7.1,90,2.3),
]
hall=[
    P("hall_vault","vault_door",-30+.02,11,90),
    P("hall_mural","vault_picture",-29.88,11,90,5.15,file="mural.jpg",across=1,down=1,width=7.0,height=1.64,frame="vault_bronze"),
    sign("hall_vault_sign","SAFE  DEPOSIT  VAULT",-29.82,11,90,3.87,.24,bank=True,paint_only=True),
    P("hall_coffers","vault_coffers",-19,9.3),P("hall_laylights","vault_laylights",-19,9.3),
    P("hall_cornice_n","vault_cornice",-19,1.4,0,5.62),P("hall_cornice_s","vault_cornice",-19,17.2,180,5.62),
    P("hall_columns","vault_column",-24.9,7.4,rep=(3,2,5.9,7.4)),
    *[P(f"hall_teller_{i+1}","vault_teller",-28+2*i,4.8,number=i+1) for i in range(9)],
    P("hall_teller_gate","vault_teller_gate",-10.35,4.8),
    P("hall_seal","vault_seal",-20,11.1),
    P("hall_clock","vault_clock_desk",-16,7.5),P("hall_check_desk","vault_check_desk",-21.9,7.5),
    P("hall_benches","vault_bench",-25.5,16.8,180,rep=(2,1,3.4,0)),
    P("hall_rug","hotel_rug",-14.6,14.9),P("hall_chair_a","hotel_armchair",-15.7,15.6,160),P("hall_chair_b","hotel_armchair",-13.4,15.6,200),
    P("hall_ticker_stand","hotel_console",-14.55,16.95,180,holds=""),P("hall_ticker","vault_ticker",-14.55,16.92,180,.84),
    poster("hall_poster",5,-16.6,17.18,180,1.75,width=.8,height=1.1,frame="vault_bronze"),
    doc("hall_rates","rates",-8.75,4.92,0,1.6,True),
    P("hall_palm_a","tall_plant",-29.2,16.5),P("hall_palm_b","tall_plant",-8.8,16.4),P("hall_palm_c","tall_plant",-29.2,6.0),
    *[P(f"hall_sconce_{i}","vault_sconce",x,17.2,180,2.7) for i,x in enumerate((-28.9,-21.8,-12))],
    *[P(f"hall_sconce_w{i}","vault_sconce",-29.9,z,90,2.7) for i,z in enumerate((6.6,15.6))],
    P("hall_emergency","basement_emergency",-20.8,17.2,180,2.5),P("hall_emergency_b","basement_emergency",-17,1.4,0,2.5),
    P("hall_torch","basement_torch",-11.3,17.2,180,1.4),
    sign("hall_booths_sign","COUPON ROOMS",-19,17.18,180,2.85,.16,bank=True),
    # Behind the windows
    P("tellers_desk_a","vault_teller_desk",-28,1.78),P("tellers_desk_b","vault_teller_desk",-20.5,1.78),P("tellers_desk_c","vault_teller_desk",-17.5,1.78),P("tellers_desk_d","vault_teller_desk",-10,1.78),
    *[P(f"tellers_stool_{i+1}","vault_stool",-28+2*i+(.25 if i%3==1 else 0),3.95,0) for i in range(9)],
    P("tellers_coins","vault_coin_counter",-28.35,1.8,y=.97),P("tellers_bags","vault_money_bags",-26.2,1.8),
    P("tellers_adding","vault_adding",-20.95,1.84,y=.97),P("tellers_checks","vault_check_writer",-20.05,1.84,y=.97),
    P("tellers_tube","vault_tube",-15.6,1.4,title="Window 7"),P("tellers_alarm","vault_alarm",-15.35,4.46,180,.86),
    P("tellers_lamp","hotel_bankers_lamp",-17.9,1.7,y=.97),P("tellers_stamp","rubber_stamp",-17.0,1.85,y=.97),
    P("tellers_key","vault_key",-9.75,1.9,20,.97,box_number=801,hangs=False),P("tellers_bin","waste_bin",-19,1.8),
    sign("tellers_sign","TELLERS",-11.2,4.92,0,2.37,.13,bank=True,paint_only=True),
]
books=[
    P("books_ledgers","vault_ledger_shelf",-28.6,-8.7,rep=(4,1,2.4,0)),
    *[P(f"books_desk_{i}","vault_high_desk",x,z,180) for i,(x,z) in enumerate([(-27.6,-5.8),(-24.5,-5.8),(-21.4,-5.8),(-27.6,-3.0)])],
    *[P(f"books_stool_{i}","vault_stool",x,z,0) for i,(x,z) in enumerate([(-27.6,-6.55),(-24.5,-6.55),(-21.4,-6.55),(-27.6,-3.75)])],
    doc("books_ledger","ledger",-24.5,-5.8,180,1.12),
    P("books_table","vault_teller_desk",-20,.86,180),doc("books_register","register",-20.3,.9,180,.975),P("books_lamp","hotel_bankers_lamp",-19.6,.9,180,.97),
    P("books_tube","vault_tube",-19.15,-1.6,270,title="Main office"),
    P("books_files_a","hotel_file_cabinet",-29.6,-1.3,90,**FILES,holds=["cards","cards","pens","cards"],titles=["1 - 100","101 - 200","201 - 300","301 - 400"]),
    P("books_files_b","hotel_file_cabinet",-29.6,-.7,90,**FILES,holds=["cards","buttons","","cards"],titles=["401 - 600","601 - 800","801 - 940","Closed"]),
    P("books_stove","vault_stove",-29.3,.5,90,prompt="Open the stove",noise="greenhouse_creak",size=[.7,.9,.7],at=[0,.45,0],says=["Ledgers, mostly. They burned slowly.","Still warm. It is a big building."]),
    P("books_light","vault_dome_light",-24.5,-4,y=3.4),P("books_emergency","basement_emergency",-22.4,1.2,180,2.4),
]
manager=[
    P("manager_rug","hotel_rug",-13.5,-4.6),
    P("manager_desk","hotel_manager_desk",-13.5,-6,180,**DESK,holds=["pens","doc:basement_vault/memo","","cards","gloves","buttons"]),
    P("manager_chair","hotel_desk_chair",-13.5,-6.85,0),P("manager_lamp","hotel_bankers_lamp",-12.8,-6.1,180,.78),
    P("manager_chair_a","hotel_armchair",-14.4,-3.9,165),P("manager_chair_b","hotel_armchair",-12.6,-3.9,195),
    P("manager_books_a","hotel_bookcase",-16.9,-8.7),P("manager_books_b","hotel_bookcase",-10.1,-8.7),
    P("manager_picture","hotel_painting",-13.5,-8.9,0,1.95,work="twilight",long=1.6),
    P("manager_bust","hotel_bust",-18.5,-.1,120),P("manager_coats","hotel_coat_stand",-8.7,.7,200),
    P("manager_console","hotel_console",-18.7,-4.5,90,holds="matches"),P("manager_key","vault_key",-18.66,-4.75,80,.845,box_number=62,hangs=False),
    sign("manager_plate","PRESIDENT",-12,1.42,0,1.6,.07,bank=True),
    P("manager_light","vault_dome_light",-13.5,-4,y=3.4),P("manager_emergency","basement_emergency",-15,1.2,180,2.4),
]
booths=[
    *[P(f"booths_desk_{i+1}","vault_booth_desk",rn(-28.9+i*2.2),23.13,180) for i in range(10) if i!=6],
    *[P(f"booths_chair_{i+1}","hotel_desk_chair",rn(-28.9+i*2.2+(.15 if i%2 else -.1)),22.35,[0,12,-10][i%3]) for i in range(10) if i!=6],
    *[P(f"booths_lamp_{i+1}","vault_booth_lamp",rn(-29.45+i*2.2),23.2,180,.79,title="reading lamp",glow_size=[.22,.012,.09],glow_at=[0,.328,.1],light_at=[0,.27,.14],reach=2.6,energy=1.1,is_on=i in (0,2,4,8)) for i in range(10) if i!=6],
    *[sign(f"booths_number_{i+1}",str(i+1),rn(-28.9+i*2.2),19.92,180,2.32,.13,bank=True) for i in range(10)],
    P("booths_seven","vault_booth_seven",-15.7,20,180),
    P("booths_coupons","vault_coupons",-24.4,23.08,180,.795),
    P("booths_key","vault_key",-21.9,23.05,150,.795,box_number=219,hangs=False),
    doc("booths_scrap","booth",-19.95,23.05,170,.795),
    doc("booths_rules","coupon_rules",-14.6,17.42,0,1.6,True),
    P("booths_bench","vault_bench",-24.6,17.75),P("booths_bin","waste_bin",-28.9,17.8),
    P("booths_emergency","basement_emergency",-12.8,17.4,0,2.5),P("booths_lights","vault_dome_light",-26,18.65,y=3.2,rep=(4,1,5,0)),
]
KEYS=[0,113,207,334,512,733,940]
guard=[
    P("guard_board","vault_key_board",-5,21.9,180,1.25),
    *[P(f"guard_key_{k}","vault_key",rn(-5-(-.5+(i%6)*.2)),21.865,180,rn(1.25+.45-(i//6)*.26),box_number=k) for i,k in enumerate(KEYS)],
    P("guard_hats","vault_hat_pegs",-.15,17.2,270,1.7),
    P("guard_desk","vault_teller_desk",-7.55,15.6,90),doc("guard_book","pike",-7.5,15.75,90,.975),P("guard_lamp","hotel_bankers_lamp",-7.6,15.1,90,.97),P("guard_stool","vault_stool",-6.75,15.6,270),
    P("guard_stove","vault_stove",-.8,21.2,220,prompt="Open the stove",noise="greenhouse_creak",size=[.7,.9,.7],at=[0,.45,0],says=["A coffee pot, and nine years of grounds.","Somebody has laid a fire, and not lit it."]),
    P("guard_lockers","vault_locker",-2.6,21.65,180),P("guard_bench","vault_bench",-.5,19.4,270),
    P("guard_torches","basement_torch",-6.6,21.9,180,1.4),P("guard_light","vault_dome_light",-4,18,y=3.2),P("guard_emergency","basement_emergency",-6.2,14.1,0,2.4),
    sign("guard_sign","GUARD",-2.9,13.87,180,1.7,.1,bank=True),
]
BOX=dict(columns=14,rows=14)
NICKEL,OLD="#b4b2aa","#a8843f"
vault=[
    P("foyer_ribs_n","vault_steel_ribs",-34,7.1,0),P("foyer_ribs_s","vault_steel_ribs",-34,14.9,180),
    P("foyer_gate","vault_day_gate",-37,11,90),
    P("foyer_table","vault_check_desk",-34.4,13.9),
    P("boxes_a","vault_boxes",-45.9,8.5,90,first=401,**BOX,metal=NICKEL),P("boxes_b","vault_boxes",-45.9,12.9,90,first=597,**BOX,metal=NICKEL),
    P("boxes_c","vault_boxes",-44.1,15.9,180,first=793,columns=11,rows=14,metal=NICKEL),
    P("boxes_d","vault_boxes",-39,6.1,0,first=947,columns=12,rows=14,metal=NICKEL),
    P("boxes_guard_a","vault_guard_lock",-37.1,14.4,270,1.45),P("boxes_guard_b","vault_guard_lock",-37.1,5.2,270,1.45),
    P("boxes_table_a","vault_view_table",-41.5,11,90),
    P("boxes_old_a","vault_boxes",-45.9,-1.8,90,first=1,**BOX,metal=OLD),P("boxes_old_b","vault_boxes",-45.9,3.0,90,first=197,**BOX,metal=OLD),
    P("boxes_old_c","vault_boxes",-37.1,1.2,270,first=2001,columns=14,rows=6,box_width=.42,box_height=.32,metal=OLD),
    P("boxes_table_b","vault_view_table",-41.5,2.2),
    P("boxes_lights","vault_dome_light",-41.5,8.6,y=3.2,rep=(1,2,0,4.6)),P("boxes_lights_b","vault_dome_light",-41.5,-1.6,y=3.2,rep=(1,2,0,4.8)),
    P("foyer_light","vault_dome_light",-34,11,y=3.2),
    sign("boxes_sign_new","401 - 940",-41.5,6.14,0,2.62,.14,bank=True),sign("boxes_sign_old","1 - 400",-41.5,5.86,180,2.62,.14,bank=True),
    P("boxes_emergency","basement_emergency",-38.4,15.9,180,2.5),P("boxes_emergency_b","basement_emergency",-37.1,-3,270,2.5),
    P("cage_shelf","vault_strong_shelf",-44.6,23.6,180,rep=(3,1,2.6,0)),P("cage_table","vault_coin_table",-41.5,19.8),
    P("cage_night","vault_night_chute",-45.85,18.6,90,1.1,is_box=True),
    P("cage_bags","vault_money_bags",-37.5,18.5,270),P("cage_bags_b","vault_money_bags",-37.5,20.2,262),
    P("cage_dollars","vault_two_dollars",-41.2,19.8,15,.91,prompt="Count the money",noise="hotel_coin",size=[.32,.1,.24],at=[0,.03,0],says=["Two dollars. That is what was left to divide.","Still two dollars.","Two. It is good to be sure."]),
    P("cage_lamp","vault_lantern",-42.2,19.7,y=.91,title="lantern",glow_size=[.07,.13,.07],glow_at=[0,.15,0],light_at=[0,.18,.12],hold_size=[.24,.4,.24],hold_at=[0,.18,0]),
    P("cage_light","vault_dome_light",-41.5,20,y=3.2),P("cage_emergency","basement_emergency",-39.6,16.1,0,2.5),
]
breach=[
    P("breach_edge_a","vault_breach",-41.5,-4),P("breach_edge_b","vault_breach",-41.5,-11.4),
    P("breach_rock_w","vault_rock_wall",-43.9,-7.7,90,scale=.86),P("breach_rock_e","vault_rock_wall",-39.1,-7.7,270,scale=.86),
    P("breach_rubble_a","vault_rubble",-43.1,-10.2,70),P("breach_rubble_b","vault_rubble",-39.9,-5.4,100),P("breach_rubble_c","vault_rubble",-38.3,-3.35,10,scale=.8),
    P("breach_tools","vault_digging",-39.55,-8.6,270),
    P("breach_box","vault_crates",-43.2,-7.2,90),P("breach_lantern","vault_lantern",-43.2,-7.5,60,.98,title="lantern",is_on=True,glow_size=[.07,.13,.07],glow_at=[0,.15,0],light_at=[0,.3,0],reach=6.5,energy=1.7,hold_size=[.24,.4,.24],hold_at=[0,.18,0]),
    doc("breach_note","dial_note",-43.0,-6.8,100,.51),
    doc("breach_yee","yee",-39.6,-11.52,180,1.55,True),
]
gallery=[
    P("gallery_bays","vault_gallery_bay",-43,-12.7,rep=(15,1,6,0)),
    *[P(f"gallery_dynamo_{i}","vault_dynamo_lamp",x,z,yaw,2.0) for i,(x,z,yaw) in enumerate([(-33,-13.9,0),(-15,-13.9,0),(3,-11.5,180),(26,-13.9,0),(38,-11.5,180)])],
    *[P(f"gallery_emergency_{i}","basement_emergency",x,-11.5,180,2.05) for i,x in enumerate((-28,-10,8.5,32))],
    poster("gallery_poster_a",1,-22,-11.52,180,1.5),poster("gallery_poster_b",2,-6,-11.52,180,1.5),poster("gallery_poster_c",3,9.5,-13.88,0,1.5),poster("gallery_poster_d",4,31.5,-13.88,0,1.5),
    P("gallery_benches","vault_long_bench",-24.6,-11.68,180,rep=(2,1,15,0)),P("gallery_bench_b","vault_long_bench",30.8,-11.68,180),
    *[sign(f"gallery_sign_{i}",t,x,-13.88,0,2.27,.1) for i,(t,x) in enumerate([("WATER",-36),("RATIONS",-18),("AIR",-2),("POWER",13),("BUNKS 1 - 144",21.5),("BUNKS 1 - 144",40)])],
    *[sign(f"gallery_sign_s{i}",t,x,-11.52,180,2.27,.1) for i,(t,x) in enumerate([("COMMAND",14),("SICKBAY",27),("SCHOOL",42),("THE YEES' HOLE",-41.5)])],
    sign("gallery_arrow","B STREET   >",19.0,-11.52,180,1.75,.1,paint_only=True),
    P("gallery_torch","basement_torch",20.0-.6,-13.9,0,1.4),P("gallery_torch_b","basement_torch",-38.6,-11.5,180,1.4),
    P("gallery_cot","vault_cot",44.9,-12.9,180,says="The far end. You can hear the whole corridor breathe."),
]
stores=[
    P("water_drums","vault_drums",-44.3,-28.6,rep=(6,4,2.42,3.3)),
    P("water_low","vault_drums_low",-27.2,-21.5,90,rep=(1,2,0,2.6)),
    P("water_tap","vault_drum_tap",-33.2,-14.75,180),P("water_cups","vault_cups",-34.15,-14.4,180,1.2,what="cup",size=[.24,.3,.2],at=[.04,.12,0]),
    P("water_shelf","vault_plank_shelf",-34.15,-14.1,180,1.17),
    sign("water_sign","DRINKING WATER\nONE CUP. THEN ONE MORE.",-31.5,-14.12,180,1.8,.09),
    P("water_emergency","basement_emergency",-34.9,-14.1,180,2.5),P("water_dynamo","vault_dynamo_lamp",-26.1,-18,270,2.3),
    P("water_lamp_front","vault_cage_lamp",-32.6,-17,90,3.4),P("water_lamps","vault_cage_lamp",-40.5,-27,y=3.4,rep=(2,4,8.5,3.3)),
    P("ration_racks","vault_ration_rack",-22.6,-28.7,rep=(4,4,3.1,2.8)),
    P("ration_table","vault_mess_table",-22.6,-15.2),
    P("ration_crackers","vault_cracker_tins",-23.3,-15.1,y=.75,what="crackers",size=[.56,.36,.4],at=[0,.18,0]),
    P("ration_candy","vault_candy_tin",-22.5,-15.0,y=.75,what="candy",size=[.18,.16,.18],at=[0,.07,0]),
    P("ration_cups","vault_cups",-21.9,-15.2,y=.75,what="cup",size=[.24,.3,.2],at=[.04,.12,0]),
    doc("ration_rules","ration_sign",-19.6,-14.12,180,1.55,True),
    P("ration_crates","vault_crates",-11,-16,250),P("ration_crates_b","vault_crates",-12.4,-14.8,180),
    P("ration_lamps","vault_cage_lamp",-21,-27.3,y=3.0,rep=(2,4,6.2,2.8)),
    P("ration_emergency","basement_emergency",-16.4,-14.1,180,2.4),
]
plant=[
    P("air_blower","vault_blower",-2,-22),doc("air_card","crank_card",-9.88,-21.2,90,1.6,True),
    P("air_filters","vault_filter",-8.6,-28.4,rep=(3,1,2.2,0)),P("air_filter_b","vault_filter",4.4,-28.4),
    P("air_duct","vault_duct",-1.9,-22.1,0,4.3),P("air_duct_b","vault_duct",-3.2,-27.4,90,4.36,scale=.9),
    P("air_desk","vault_steel_desk",-9.4,-17.6,90),P("air_chair","vault_folding_chair",-8.5,-17.6,270),
    doc("air_log","air_log",-9.35,-17.5,90,.765),P("air_lantern","vault_lantern",-9.5,-18.1,90,.76,title="lantern",is_on=True,glow_size=[.07,.13,.07],glow_at=[0,.15,0],light_at=[0,.3,.1],reach=5,energy=1.1,hold_size=[.24,.4,.24],hold_at=[0,.18,0]),
    P("air_cot","vault_cot",-9.3,-24.6,0,says="The blanket is folded the way a careful person folds it. It is warm."),
    P("air_phone","vault_phone",-9.9,-16.2,90,1.5,extension=2),P("air_bin","waste_bin",-9.6,-19.2),
    P("air_dynamo_a","vault_dynamo_lamp",-6,-14.1,180,2.8,energy=2.2,reach=11),P("air_dynamo_b","vault_dynamo_lamp",5.9,-24,270,2.8,energy=2.2,reach=11),
    P("air_emergency","basement_emergency",-3.6,-14.1,180,2.5),P("air_poster","vault_picture",2.5,-14.12,180,1.55,index=2),
    P("air_lamps","vault_cage_lamp",-6,-18,y=4.6,rep=(2,2,8,7)),
    P("power_generator","vault_generator",11,-22),doc("power_card","generator_card",9.0,-14.12,180,1.55,True),
    P("power_drums","vault_drums_low",8,-29,0),P("power_bench","workbench",15.3,-22.5,270),P("power_key","vault_key",15.3,-22.9,60,.93,box_number=455,hangs=False),
    P("power_phone","vault_phone",10.6,-14.1,180,1.5,extension=3),P("power_dynamo","vault_dynamo_lamp",6.1,-24.5,90,2.8,energy=2.2,reach=11),
    P("power_duct","vault_duct",11,-26.5,0,4.3,scale=.8),P("power_torch","basement_torch",14.6,-14.1,180,1.4),P("power_emergency","basement_emergency",6.1,-17,90,2.5),
    P("power_lamps","vault_cage_lamp",11,-25.5,90,4.6,rep=(1,2,0,7)),
]
north_runs=[(x,z) for z in (-28.3,-24.9,-21.5) for x in (19.4,25.8,34.2,42.4)]
dorms=[
    *[P(f"north_bunks_{i}","vault_bunks",x,z,0,first=1+i*12) for i,(x,z) in enumerate(north_runs)],
    P("north_lockers","vault_locker_row",26.2,-14.35,180,rep=(2,1,1.85,0)),P("north_lockers_b","vault_locker_row",34.6,-14.35,180,rep=(2,1,1.85,0)),
    P("north_table","vault_mess_table",30,-17.3),P("north_table_bench","vault_mess_bench",30,-18.0,0),P("north_table_bench_b","vault_mess_bench",30,-16.6,180),
    P("north_wash","vault_washline",42.4,-17.6),P("north_phone","vault_phone",24.3,-14.1,180,1.5,extension=6),
    P("north_toys","vault_toys",37.5,-18,30,prompt="Wind the truck",noise="penthouse_clock_wind",size=[1.0,.3,.4],at=[0,.1,.05],says=["It goes a little way, and stops at the same place.","It goes to the same place."]),
    poster("north_poster",2,45.88,-17,270,1.5),poster("north_poster_b",3,16.12,-18,90,1.5),
    P("north_dynamo_a","vault_dynamo_lamp",16.1,-20,90,2.2),P("north_dynamo_b","vault_dynamo_lamp",45.9,-23,270,2.2),
    P("north_emergency","basement_emergency",31.2,-14.1,180,2.3),P("north_emergency_b","basement_emergency",37,-29.9,0,2.3),
    P("north_lamps","vault_cage_lamp",22.6,-26.6,y=2.7,rep=(3,3,8.2,3.9)),
    sign("north_sign","1 - 72\nLIGHTS OUT AT TEN",19.4,-14.12,180,1.7,.1),
    *[P(f"south_bunks_{i}","vault_bunks",x,z,0,first=145+i*12) for i,(x,z) in enumerate([(x,z) for z in (4.3,7.9,11.5) for x in (27.2,33.8,40.6)])],
    P("south_key","vault_key",26.72,3.56,30,.575,box_number=148,hangs=False),
    P("south_lockers","vault_locker_row",33,1.55,0,rep=(3,1,1.85,0)),P("south_lockers_b","vault_locker_row",37,13.65,180,rep=(3,1,1.85,0)),
    P("south_crib","vault_crib",45.4,3.2,270),P("south_wash","vault_washline",44.6,8.5,90),
    doc("south_names","wall_names",22.72,6.2,90,1.55,True),doc("south_list","bunks",22.72,4.0,90,1.5,True),
    P("south_emergency","basement_emergency",30.2,1.3,0,2.3),P("south_emergency_b","basement_emergency",22.7,11.8,90,2.3),P("south_dynamo","vault_dynamo_lamp",45.9,11.6,270,2.2),
    P("south_lamp_door","vault_cage_lamp",24,6,y=2.7),P("south_lamps","vault_cage_lamp",30.5,4.3,90,2.7,rep=(2,3,6.7,3.6)),
    poster("south_poster",1,45.88,6.2,270,1.5),
]
command=[
    P("command_plot","vault_plot",14,-6.2),P("command_map","vault_plot_map",14,-6.2,0,.905,file="plot.jpg",across=1,down=1,width=2.95,height=1.97,flat=True),
    P("command_pieces","vault_plot_pieces",14.2,-6.1,0,.915,prompt="Move a marker",noise="penthouse_chess",size=[1.8,.12,1.3],at=[0,.06,.1],says=["It was exactly there already.","The red one is this building. It always is.","You put it back. It looked wrong."]),
    P("command_radio_desk","vault_steel_desk",8.72,-7.5,90),P("command_radio","vault_radio",8.6,-7.5,90,.76),P("command_radio_chair","vault_folding_chair",9.65,-7.5,270),
    doc("command_card","radio_card",8.85,-6.92,90,.765),
    P("command_desk_b","vault_steel_desk",8.72,-4.4,90),P("command_chair_b","vault_folding_chair",9.6,-4.4,270),doc("command_letter","roll",8.8,-4.5,90,.765),
    P("command_alert","vault_alert",19.88,-6.2,270,1.55),P("command_phone","vault_phone",19.9,-8,270,1.5,extension=1),
    P("command_clock_row","vault_clock_row",15.6,-1.1,180,1.95),*[P(f"command_clock_{i}","wall_clock",15.6+.9-i*.6,-1.13,180,2.1,scale=.95) for i in range(4)],
    *[sign(f"command_clock_name_{i}",t,15.6+.9-i*.6,-1.14,180,1.75,.055,paint_only=True) for i,t in enumerate(["HERE","THERE","ABOVE","AFTER"])],
    P("command_files","hotel_file_cabinet",19.6,-2.2,270,**FILES,holds=["cards","cards","","pens"],titles=["Tenants","Tins","Rumors","Ink"]),
    P("command_files_b","hotel_file_cabinet",19.6,-2.8,270,**FILES,holds=["cards","keys","buttons","cards"],titles=["Up","Down","Lost","Found"]),
    P("command_map_wall","vault_picture",11,-11.28,0,1.65,file="plot.jpg",across=1,down=1,width=1.9,height=1.27,frame="metal_dark"),
    poster("command_poster",4,17,-11.28,0,1.6),
    P("command_chairs","vault_folding_chair",12.6,-8.1,0,rep=(2,1,2.8,0)),
    P("command_emergency","basement_emergency",12.6,-11.3,0,2.5),P("command_dynamo","vault_dynamo_lamp",18.6,-1.1,180,2.6),
    P("command_lamps","vault_cage_lamp",14,-8.2,90,3.2,rep=(1,2,0,4)),
]
entry=[
    P("entry_shoes","vault_shoe_bin",12.9,13.2,270,prompt="Look for your size",noise="rustle",size=[1.1,.6,.7],at=[0,.3,0],says=["Forty pairs. They went on without them.","One pair is wet.","These would fit you. Better not."]),
    doc("entry_sign","shower_sign",11.6,13.88,180,1.5,True),
    poster("entry_poster",3,8.25,9.2,90,1.5),P("entry_bench","vault_long_bench",9.5,13.6,180),P("entry_emergency","basement_emergency",12.6,8.1,0,2.3),
    P("showers_a","vault_shower",14.5,13.88,180),P("showers_b","vault_shower",15.8,13.88,180),P("showers_c","vault_shower",17.1,13.88,180),
    P("showers_stalls","vault_shower_stall",15.15,13.35,rep=(3,1,1.3,0)),
    P("showers_bench","vault_long_bench",14.7,8.35),P("showers_emergency","basement_emergency",19.9,9.6,270,2.3),
    P("intake_desk","vault_steel_desk",14.2,1.6,180),P("intake_chair","vault_folding_chair",14.2,.7,0),
    P("intake_days","vault_day_counter",13.6,-.9,0,1.75),P("intake_phone","vault_phone",8.24,4.9,90,1.5,extension=7),
    P("intake_shelf","vault_locker_row",18.9,-.65,0,scale=.95),P("intake_geiger","vault_geiger",8.24,2.6,90,1.15),
    P("intake_benches","vault_long_bench",10.4,5.0,0,rep=(2,2,2.4,1.5)),
    poster("intake_poster",0,8.25,6.5,90,1.55),poster("intake_poster_b",1,19.88,6.4,270,1.55),P("intake_stamp","rubber_stamp",14.7,1.6,180,.76),
    P("intake_torch","basement_torch",19.9,.6,270,1.4),P("intake_emergency","basement_emergency",12,7.9,180,2.3),P("intake_dynamo","vault_dynamo_lamp",8.24,.2,90,2.2),
    P("intake_lamps","vault_cage_lamp",11.5,2.6,y=2.7,rep=(2,1,5,0)),
]
streets=[
    poster("street_poster_a",1,20.12,-5,90,1.5),poster("street_poster_b",4,22.48,7,270,1.5),
    sign("street_sign_b","B STREET",21.3,-9.6,0,2.24,.12,two_sided=True,hangs=.1),sign("street_sign_a","A STREET",24.4,0,270,2.24,.12,two_sided=True,hangs=.1),
    P("street_bench","vault_long_bench",20.35,-2.6,90),P("street_bench_b","vault_long_bench",32.4,.85,180),
    P("street_emergency","basement_emergency",20.1,5.5,90,2.1),P("street_emergency_b","basement_emergency",45.9,0,270,2.1),P("street_emergency_c","basement_emergency",20.1,-8,90,2.1),
    P("street_dynamo_a","vault_dynamo_lamp",22.5,3.8,270,2.05),P("street_dynamo_b","vault_dynamo_lamp",34.6,-1.1,0,2.05),
    *[sign(f"street_sign_{i}",t,x,z,yaw,2.25,.09) for i,(t,x,z,yaw) in enumerate([("BUNKS 145 - 252",28,1.08,180),("BUNKS 145 - 252",41,1.08,180),("SICKBAY",28,-1.08,0),("SCHOOL",37,-1.08,0),("WASH",20.12,12.5,90),("BUNKS",22.48,10,270)])],
    poster("street_poster_c",3,44,-1.08,0,1.5),P("street_plant_no","waste_bin",45.6,.7),
]
sick=[
    *[P(f"sick_cot_{i}","vault_cot",23.75,z,90,says=t) for i,(z,t) in enumerate([(-10.2,"Clean, tight sheets. Somebody still does this."),(-8.0,"The ceiling has been counted. There is a pencil mark every tenth tile."),(-5.8,"")])],
    P("sick_curtains","vault_curtain",24.2,-9.1,0,rep=(1,2,0,2.2)),
    P("sick_couch","vault_couch",30.6,-9.6,0,high=.74,wide=.68,says="The paper crackles. A door, somewhere, decides against it."),
    P("sick_medicine","vault_medicine",32.7,-7.6,270),P("sick_medicine_b","vault_medicine",32.7,-6.6,270),
    doc("sick_chart","eye_chart",32.88,-9.9,270,1.55,True),P("sick_lightbox","vault_lightbox",32.88,-4.9,270,1.3,title="light box",glow_size=[.8,.5,.004],glow_at=[0,.31,.092],light_at=[0,.3,.4],reach=3.5,hold_size=[.9,.6,.14],hold_at=[0,.3,.06],color="#dcecf4"),
    P("sick_desk","vault_steel_desk",31.2,-1.8,180),P("sick_chair","vault_folding_chair",31.2,-2.7,0),doc("sick_book","sick_book",31.1,-1.85,180,.765),
    P("sick_stethoscope","vault_stethoscope",29.7,-1.3,180,1.6),P("sick_sink","hotel_sink",25.4,-1.6,180),
    P("sick_phone","vault_phone",26.6,-1.3,180,1.5,extension=5),P("sick_emergency","basement_emergency",29.6,-11.3,0,2.3),P("sick_lamps","vault_cage_lamp",26,-6.4,90,2.7,rep=(2,1,4.4,0)),
    P("sick_dynamo","vault_dynamo_lamp",22.7,-3,90,2.2),
]
school=[
    P("class_lecture","vault_lecture",40.3,-6.3,90,throw=7.0),
    *[P(f"class_desk_{i}","vault_school_desk",x,z,270) for i,(x,z) in enumerate([(x,z) for x in (35.9,37.7,39.5) for z in (-9.4,-7.9,-4.7,-3.2)])],
    *[P(f"class_chair_{i}","vault_folding_chair",rn(x+.62),z,270) for i,(x,z) in enumerate([(x,z) for x in (35.9,37.7,39.5) for z in (-9.4,-7.9,-4.7,-3.2)])],
    P("class_key","vault_key",39.45,-9.3,70,.71,box_number=608,hangs=False),doc("class_essay","essay",37.65,-4.7,270,.712),
    doc("class_board","lesson",33.14,-9.3,90,1.5,True),P("class_books","vault_book_rack",45.7,-7.5,270,prompt="Look along the shelf",noise="rustle",size=[1.2,1.3,.36],at=[0,.65,0],says=["Readers, all the same. In every one somebody has drawn a window.","The atlas falls open at the sea."]),
    poster("class_poster",1,33.13,-2.6,90,1.5),poster("class_poster_b",0,45.88,-4,270,1.5),P("class_toys","vault_toys",44.6,-2.3,200,prompt="Straighten the blocks",noise="penthouse_chess",size=[1.0,.3,.4],at=[0,.1,.05],says=["They spell nothing. Then you see they do: UP."]),
    P("class_emergency","basement_emergency",39.4,-11.3,0,2.3),P("class_lamps","vault_cage_lamp",37.7,-8.6,0,2.7,rep=(2,2,5,4.6)),P("class_dynamo","vault_dynamo_lamp",45.9,-9.6,270,2.2),
]
common=[
    P("rec_piano","hotel_ball_piano",16.4,14.6,0),
    P("rec_table","vault_checkers_table",12.2,17.6),P("rec_checkers","vault_checkers",12.2,17.6,0,.74),P("rec_chair_a","vault_folding_chair",12.2,18.35,180),P("rec_chair_b","vault_folding_chair",12.2,16.85,0),
    P("rec_books","vault_book_rack",9.4,20.7,180,prompt="Look along the shelf",noise="rustle",size=[1.2,1.3,.36],at=[0,.65,0],says=["Westerns, and one book on keeping bees.","Every last page has been read more than the rest."]),
    P("rec_benches","vault_long_bench",15.6,17.2,0,rep=(1,2,0,1.0)),P("rec_toys","vault_toys",18.7,19.3,300,prompt="Roll the ball",noise="hotel_knock",size=[1.0,.3,.4],at=[0,.1,.05],says=["It rolls to the wall, and comes most of the way back."]),
    poster("rec_poster",3,14.6,20.88,180,1.5),poster("rec_poster_b",1,8.12,15.4,90,1.5),doc("rec_inspector","inspector",9.3,14.12,0,1.5,True),
    P("rec_emergency","basement_emergency",13.2,20.9,180,2.3),P("rec_dynamo","vault_dynamo_lamp",19.9,19.8,270,2.2),P("rec_lamps","vault_cage_lamp",12.2,17.6,y=2.7,rep=(2,1,4.6,0)),
    P("chapel_cross","vault_cross",11.5,25.88,180,1.35),P("chapel_altar","vault_checkers_table",11.5,25.3,180),P("chapel_candles","vault_candles",11.5,25.3,180,.74),
    P("chapel_lectern","vault_lectern",9.4,25.1,150),doc("chapel_hymns","hymns",9.36,25.05,150,1.16),
    *[P(f"chapel_chair_{i}","vault_folding_chair",x,z,0) for i,(x,z) in enumerate([(x,z) for z in (22.7,23.7) for x in (9.3,9.95,12.7,13.35)])],
    P("chapel_chair_hot","vault_hot_chair",14.0,23.7,0),P("chapel_key","vault_key",13.38,22.74,30,.465,box_number=301,hangs=False),
    sign("chapel_sign","QUIET ROOM",11,20.88,180,2.35,.09),
    P("wash_toilets","hotel_toilet",15.6,25.5,180,rep=(3,1,1.5,0)),P("wash_stalls","vault_shower_stall",16.35,25.3,rep=(2,1,1.5,0)),
    P("wash_sink","hotel_sink",19.65,22.8,270),P("wash_sink_b","hotel_sink",19.65,23.8,270),P("wash_emergency","basement_emergency",16.2,21.1,0,2.3),
    P("wash_bin","waste_bin",15.4,21.5),
]
canteen=[
    P("canteen_tables","vault_mess_table",24.6,18.4,rep=(3,3,3.6,2.8)),P("canteen_benches","vault_mess_bench",24.6,17.75,0,rep=(3,3,3.6,2.8)),P("canteen_benches_b","vault_mess_bench",24.6,19.05,180,rep=(3,3,3.6,2.8)),
    doc("canteen_menu","menu",35.88,21.4,270,1.6,True),poster("canteen_poster",0,20.12,21,90,1.6),poster("canteen_poster_b",1,28,25.88,180,1.6),
    P("canteen_vents","vault_vent",24,25.9,180,2.6,rep=(2,1,8,0)),P("canteen_emergency","basement_emergency",26,14.1,0,2.5),P("canteen_dynamo","vault_dynamo_lamp",20.1,23.5,90,2.4),
    P("canteen_lamps","vault_cage_lamp",24.6,18.4,90,3.0,rep=(3,2,3.6,4.6)),
    P("canteen_hatch","vault_hatch_counter",36,18.5,90),
    P("kitchen_range","vault_range",41,14.6),P("kitchen_range_b","vault_counter",42.6,14.5),P("kitchen_counter","vault_counter",39.2,14.5),doc("kitchen_card","range_card",41.8,14.12,0,1.5,True),
    P("kitchen_sink","vault_sink",45.5,18.4,270),P("kitchen_sink_counter","vault_counter",45.55,20.2,270),P("kitchen_pans","vault_pans",42.8,14.12,0,2.1),
    P("kitchen_island","vault_counter",41.2,18.6),P("kitchen_island_b","vault_counter",41.2,19.25,180),P("kitchen_key","vault_key",40.7,18.7,25,.94,box_number=417,hangs=False),
    P("kitchen_tins","vault_cracker_tins",41.6,18.9,8,.94,what="crackers",size=[.56,.36,.4],at=[0,.18,0]),
    P("kitchen_rack","vault_ration_rack",41.6,25.5,180,rep=(2,1,3.0,0)),P("kitchen_phone","vault_phone",37.5,14.1,0,1.5,extension=4),P("kitchen_emergency","basement_emergency",45.9,23,270,2.5),
    P("kitchen_lamps","vault_cage_lamp",41,17,90,3.0,rep=(1,2,0,4.6)),P("kitchen_crates","vault_crates",37,25.4,190),
]
surface=[
    P("surface_scope","vault_periscope",4,18.4),P("surface_door","vault_escape_door",2.4,14.24,0),P("surface_ladder","vault_shaft",6.5,14.2,0,prompt="Try the ladder",noise="hotel_knock",size=[.6,2.0,.3],at=[0,1.1,.15],says=["Seventeen rungs. The last one is worn, and the hatch above it is not.","Cold air, and a smell of rain that has not fallen."]),
    P("surface_board","vault_outside",4,23.88,180,1.65),P("surface_phone","vault_phone",.16,17.2,90,1.5,extension=8),
    doc("surface_sign","hatch_sign",4.1,14.16,0,1.7,True),doc("surface_letter","letter_up",1.05,23.2,200,.765),P("surface_desk","vault_steel_desk",1.2,23.4,180),P("surface_chair","vault_folding_chair",1.2,22.5,0),
    P("surface_bench","vault_long_bench",7.6,21.5,270),poster("surface_poster",4,7.88,19.6,270,1.6),P("surface_emergency","basement_emergency",.15,21.2,90,2.5),P("surface_dynamo","vault_dynamo_lamp",7.88,15.4,270,2.7),
    P("surface_lamp","vault_cage_lamp",4,20,y=5.5),P("surface_torch","basement_torch",7.88,18.6,270,1.4),
]
more=[
    # Bookkeeping, the president and the guard
    P("books_desk_4","vault_high_desk",-24.5,-3.0,180),P("books_desk_5","vault_high_desk",-21.4,-3.0,180),P("books_stool_4","vault_stool",-24.5,-3.75),P("books_stool_5","vault_stool",-21.4,-3.75),
    P("books_counter","vault_teller_desk",-27.95,.8,180,rep=(2,1,1.95,0)),*[P(f"books_paper_{i}","vault_paper_stack",x,z,yaw,y) for i,(x,z,yaw,y) in enumerate([(-28.4,.8,10,.97),(-27.5,.75,80,.97),(-26.0,.85,170,.97),(-25.5,.8,95,.97),(-20.9,.85,5,.97),(-27.6,-1.9,30,0),(-29.4,-2.4,0,0),(-29.35,-2.75,70,0)])],
    P("books_rack","hotel_coat_stand",-19.6,-.4,120),P("books_clock","wall_clock",-24.5,-8.45,0,3.05,scale=.9),
    P("manager_table","vault_checkers_table",-10,-2.6,15),P("manager_chair_c","hotel_armchair",-10.9,-2.1,120),P("manager_chair_d","hotel_armchair",-9.1,-3.2,300),P("manager_table_lamp","hotel_bankers_lamp",-10,-2.6,40,.74),
    P("manager_stove","vault_stove",-18.4,-7.9,60,prompt="Open the stove",noise="greenhouse_creak",size=[.7,.9,.7],at=[0,.45,0],says=["One drawer's worth of ash, and a corner that says ...DO NOT WORRY."]),
    P("manager_palm","tall_plant",-8.6,-8.4),P("manager_palm_b","tall_plant",-18.5,-2.6),P("manager_files","hotel_file_cabinet",-8.4,-5.6,270,**FILES,holds=["cards","gloves","cards","plates"],titles=["Friends","Loans","Friends' loans","1929"]),
    P("manager_picture_b","hotel_painting",-18.9,-6,90,1.9,work="venice",long=1.1),P("manager_cabinet","vault_teller_desk",-16.4,.85,180),P("manager_paper","vault_paper_stack",-16.8,.8,12,.97),
    P("guard_table","vault_checkers_table",-4,18.2,8),P("guard_chair_a","hotel_desk_chair",-4.75,18.3,80),P("guard_chair_b","hotel_desk_chair",-3.2,18.0,270),P("guard_ledgers","vault_paper_stack",-4.1,18.1,40,.74),
    P("guard_rug","hotel_rug",-4,18.2,0),P("guard_cupboard","hotel_bookcase",-7.7,20.6,90),
    # The cage and the box rooms
    P("cage_shelf_w","vault_strong_shelf",-45.6,21.6,90),P("cage_shelf_e","vault_strong_shelf",-37.5,22.4,270),P("cage_bags_c","vault_money_bags",-43.4,17.0),P("cage_crates","vault_crates",-45.2,16.8,80),P("cage_stool","vault_stool",-41.3,20.7,180),
    P("boxes_stool_a","vault_stool",-42.3,10.4,90),P("boxes_stool_b","vault_stool",-40.7,11.7,270),P("boxes_stool_c","vault_stool",-41.0,3.1,180),P("foyer_bench","vault_bench",-33.6,7.6),
    # Stores and plant
    P("ration_front","vault_crates",-14.8,-16.4,170,rep=(1,2,0,2.2)),P("ration_wall","vault_ration_rack",-10.45,-20.4,270,rep=(1,3,0,3.1)),P("water_crates","vault_crates",-26.8,-28.2,90),
    P("air_pipes","vault_pipes",-9.9,-26,90,prompt="Turn the valve",noise="aquarium_valve",size=[1.4,.6,.4],at=[-.2,1.25,.2],says=["Something moves off along the pipe, and does not arrive.","The needle goes to 40, thinks, and comes back."]),P("air_pipes_b","vault_pipes",5.9,-27,270,prompt="Turn the valve",noise="aquarium_valve",size=[1.4,.6,.4],at=[-.2,1.25,.2],says=["It was already open. It was already open the last time, too."]),
    P("air_tank","vault_tank",-1.8,-29.2),P("air_tools","vault_tools",3.2,-14.1,180,1.1),P("air_bench","workbench",3.2,-14.7,180),P("air_drums","vault_drums_low",4.9,-23.0,90),P("air_seat","vault_folding_chair",.6,-21.4,200),P("air_filters_c","vault_filter",1.6,-28.6),
    P("power_tank","vault_tank",14.0,-29.1),P("power_pipes","vault_pipes",15.9,-18.5,270,prompt="Turn the valve",noise="aquarium_valve",size=[1.4,.6,.4],at=[-.2,1.25,.2],says=["Fuel, or water, or something in between.","Quarter turn. The big tank gives one knock."]),P("power_pipes_b","vault_pipes",6.1,-27,90,prompt="Turn the valve",noise="aquarium_valve",size=[1.4,.6,.4],at=[-.2,1.25,.2],says=["Stiff. Then not."]),
    P("power_tools","vault_tools",15.9,-22.5,270,1.35),P("power_rack","vault_ration_rack",8.2,-14.45,180),P("power_crates","vault_crates",7.0,-22.6,90),P("power_drums_b","vault_drums",11.2,-29.2),P("power_seat","vault_folding_chair",9.2,-20.6,140),
    # The rooms people lived in
    P("airlock_suits","vault_suits",11.6,8.1,0,prompt="Feel a sleeve",noise="rustle",size=[3.0,1.4,.4],at=[0,1.1,.15],says=["Stiff, and cold.","This one is damp to the elbow.","Five suits. The sign-out sheet says six."]),
    P("intake_desk_b","vault_steel_desk",16.4,1.6,180),P("intake_chair_b","vault_folding_chair",16.4,.7,0),P("intake_paper","vault_paper_stack",16.8,1.55,20,.76),P("intake_lockers","vault_locker_row",16.95,-.65,0,scale=.95),P("intake_crates","vault_crates",9.1,7.2,185),P("intake_bench_c","vault_long_bench",17.0,5.2,0,rep=(1,2,0,1.5)),
    P("command_desk_c","vault_steel_desk",11.4,-2.0,180),P("command_paper","vault_paper_stack",8.7,-3.9,100,.76),P("command_chairs_b","vault_folding_chair",12.6,-4.3,180,rep=(2,1,2.8,0)),P("command_lamp","vault_booth_lamp",8.55,-8.25,90,.76,title="desk lamp",is_on=True,glow_size=[.22,.012,.09],glow_at=[0,.328,.1],light_at=[0,.27,.14],reach=3.5,energy=1.2),P("command_rack","vault_book_rack",16.4,-11.1,0,prompt="Look along the shelf",noise="rustle",size=[1.2,1.3,.36],at=[0,.65,0],says=["Civil defense manuals, one to ten. Number seven is missing.","A telephone book for a city with this one's name."]),
    P("sick_screen","vault_screen",29.0,-8.6,90),P("sick_trolley","vault_trolley",29.3,-10.6,0),P("sick_trolley_b","vault_trolley",25.4,-6.9,90),P("sick_stool","vault_stool",30.6,-8.2,180),P("sick_cots","vault_cot",27.6,-10.2,0,says="Made up for somebody who is expected."),P("sick_crib","vault_crib",23.3,-4.3,90),P("sick_benches","vault_long_bench",28.9,-4.6,90),P("sick_mirror","vault_mirror_shelf",25.4,-1.3,180,1.35),
    P("class_benches","vault_long_bench",44.9,-9.6,270),P("class_lockers","vault_locker_row",43.6,-1.55,180),
    P("rec_table_b","vault_mess_table",16.2,19.6),P("rec_bench_c","vault_mess_bench",16.2,18.95),P("rec_bench_d","vault_mess_bench",16.2,20.2,180),P("rec_rug","hotel_rug",12.2,17.6),P("rec_chairs","hotel_armchair",9.0,18.7,70),P("rec_chairs_b","hotel_armchair",9.2,16.3,110),
    P("wash_mirror","vault_mirror_shelf",19.88,22.8,270,1.35),P("wash_mirror_b","vault_mirror_shelf",19.88,23.8,270,1.35),
    P("canteen_rack","vault_ration_rack",21.7,25.55,180,rep=(2,1,3.1,0)),P("canteen_trolley","vault_trolley",34.8,21.9,90),P("canteen_toys","vault_toys",33.6,25.2,200,prompt="Wind the truck",noise="penthouse_clock_wind",size=[1.0,.3,.4],at=[0,.1,.05],says=["It goes under the table and is quiet about it."]),
    P("kitchen_table","vault_mess_table",41.2,22.3),P("kitchen_benches","vault_mess_bench",41.2,21.6),P("kitchen_benches_b","vault_mess_bench",41.2,23.0,180),P("kitchen_trolley","vault_trolley",38.0,20.6,0),P("kitchen_paper","vault_paper_stack",42.9,14.55,8,.94),
    P("surface_crates","vault_crates",7.4,23.2,200),P("surface_suits","vault_suits",.16,19.0,90,prompt="Feel a sleeve",noise="rustle",size=[3.0,1.4,.4],at=[0,1.1,.15],says=["Rain in the creases. Fresh."]),P("surface_locker","vault_locker_row",5.6,23.7,180),
]
props=[*more,*basement_stairs(L),*vestibule,*hall,*books,*manager,*booths,*guard,*vault,*breach,*gallery,*stores,*plant,*dorms,*command,*entry,*streets,*sick,*school,*common,*canteen,*surface]

def cage(id,x,z,y,e,r,c=COOL,rep=None,turn=False): return Lt(id,x,z,y-.07,(.12,1.2) if not turn else (1.2,.12),e,r,c,rep=rep)
lights=[
    Lt("vestibule_glow",0,7.6,2.9,e=1.7,r=9.5,c=WARM,panel=False),Lt("vestibule_side",0,2.9,3.9,(.8,.12),.7,5.5,WARM,panel=False),
    Lt("hall_laylight",-26.7,9.3,6.1,e=1.7,r=9.5,c=WARM,panel=False,rep=(3,1,6.6,0)),
    Lt("hall_vault_spot",-23.6,11,5.9,e=5.5,r=10,c=GOLD,panel=False,spot=36,pitch=-32,yaw=90),
    Lt("hall_west_sconces",-29.5,6.6,2.9,e=.5,r=3.4,c=GOLD,panel=False,rep=(1,2,0,9)),
    Lt("hall_south_sconces",-28.9,16.7,2.9,e=.5,r=3.4,c=GOLD,panel=False,rep=(3,1,8.4,0)),
    Lt("tellers_light",-26,3.0,3.2,(.9,.1),.8,5,GOLD,rep=(3,1,6.5,0)),
    Lt("books_glow",-24.5,-4,3.1,e=1.2,r=7,c=WARM,panel=False),Lt("manager_glow",-13.5,-4.4,3.1,e=1.2,r=7,c=GOLD,panel=False),
    Lt("booths_glow",-26,18.65,2.95,e=.65,r=4.6,c=WARM,panel=False,rep=(4,1,5,0)),
    Lt("guard_glow",-4,18,2.95,e=1.1,r=6.5,c=GOLD,panel=False),
    Lt("foyer_glow",-34,11,2.95,e=1.1,r=6.5,c=WARM,panel=False),
    Lt("boxes_glow",-41.5,8.6,2.95,e=1.0,r=6,c=WARM,panel=False,rep=(1,2,0,4.6)),Lt("boxes_old_glow",-41.5,-1.6,2.95,e=.75,r=5.5,c=GOLD,panel=False,rep=(1,2,0,4.8)),
    Lt("cage_glow",-41.5,20,2.95,e=1.1,r=7,c=WARM,panel=False),
    *[Lt(f"gallery_{i}",x,-12.7,2.44,(1.2,.12),.75,5.2,COOL) for i,x in enumerate((-40,-28,-16,-4,8,20,26,38))],
    cage("water",-40.5,-27,3.4,.9,6.5,rep=(2,2,8.5,6.6)),Lt("water_front",-32.6,-17,3.33,(1.2,.12),.8,5.5,COOL),cage("ration",-21,-24.5,3.0,.95,6.5,rep=(2,2,6.2,5.6)),
    cage("air",-6,-18,4.6,1.5,9.5,rep=(2,2,8,7)),Lt("power",11,-25.5,4.53,(1.2,.12),1.5,9.5,COOL,rep=(1,2,0,7)),
    cage("north",22.6,-26.6,2.7,.8,6,rep=(3,2,8.2,7.8)),Lt("south",30.5,4.3,2.63,(1.2,.12),.8,5.5,COOL,rep=(2,3,6.7,3.6)),
    Lt("south_door",24,6,2.63,(.12,1.2),.6,5,COOL),Lt("command_l",14,-8.2,3.13,(1.2,.12),1.15,7.5,COOL,rep=(1,2,0,4)),cage("intake_l",11.5,2.6,2.7,.95,7,rep=(2,1,5,0)),
    Lt("b_street_l",21.3,-5,2.44,(.12,1.2),.65,5,COOL,rep=(1,3,0,7)),Lt("a_street_l",26.5,0,2.44,(1.2,.12),.65,5,COOL,rep=(3,1,7.8,0)),
    Lt("sick_l",26,-6.4,2.63,(1.2,.12),1.15,7,"#e6f0ea",rep=(2,1,4.4,0)),cage("class_l",37.7,-8.6,2.7,.6,5,rep=(2,2,5,4.6)),
    Lt("airlock_l",10.8,11,2.63,(1.2,.12),.75,5,"#ffd87a"),Lt("showers_l",16.7,11,2.63,(1.2,.12),.9,5,"#e6f0ea"),
    cage("rec_l",12.2,17.6,2.7,.7,5.5,WARM,rep=(2,1,4.6,0)),Lt("chapel_l",11.5,23,2.63,(.5,.12),.4,4.5,GOLD),Lt("wash_l",17.5,23.4,2.63,(1.2,.12),.75,4.5,COOL),
    Lt("canteen_l",24.6,18.4,2.93,(1.2,.12),.75,6,COOL,rep=(3,2,3.6,4.6)),Lt("kitchen_l",41,17,2.93,(1.2,.12),1.1,7,"#e6f0ea",rep=(1,2,0,4.6)),
    cage("surface_l",4,20,5.5,1.1,8.5),
]
if __name__=="__main__":
    basement_vault_props.write()
    basement_floor("basement_vault",2.7,rooms,walls,props,lights)
    v=lambda name,x,y,z,yaw,pitch=0: {"name":"basement_vault_"+name,"level":L,"at":[x,y,z],"yaw":yaw,"pitch":pitch}
    H=1.67
    views([v("a_vestibule",3.6,H,12.6,25),v("a_shelter_door",-3,H,8,-70),v("b_hall",-9,H,11,90,4),v("b_door",-23.5,H,11.6,95),v("b_tellers",-14,H,9.5,35),v("b_hall_back",-28.8,2.2,15.6,-60,4),v("b_dial",-28.6,1.7,10.6,95),
        v("b_behind",-10,H,3.2,85,-8),v("c_books",-20,H,.4,35),v("c_manager",-17.6,H,.4,-30),v("c_booths",-9,H,18.4,95),v("c_booth",-24.6,H,21.2,180,-20),v("c_guard",-1,H,14.8,150),
        v("d_foyer",-32,H,9.2,115),v("d_boxes",-38,H,14.8,60),v("d_boxes_old",-38.4,H,5,45),v("d_cage",-38,H,16.8,140),v("d_breach",-41.5,H,1,0),v("d_breach_back",-41.8,H,-12.4,180),
        v("e_gallery",-44.6,H,-12.4,-90),v("e_gallery_b",9,H,-12.6,-90),v("f_water",-28,H,-15.5,55),v("f_ration",-11.4,H,-15.4,60),v("f_air",4.6,H,-15,40,4),v("f_air_desk",-6,H,-19.6,55),v("f_power",7.2,H,-15.6,-30),
        v("g_dorm",17.4,H,-16.6,-60),v("g_dorm_south",24,H,2.4,-140),v("g_dorm_aisle",30.5,H,2.6,180),v("h_command",19,H,-2,55),v("h_radio",10.6,H,-6.2,60,-8),v("h_intake",19.4,H,7,50),v("h_airlock",13,H,8.8,130),v("h_showers",19,H,9,130),
        v("i_b_street",21.3,H,13,0),v("i_a_street",23.2,H,0,-90),v("i_sick",32,H,-2,50),v("i_class",44.6,H,-2.2,65),v("i_class_board",41.8,H,-6.6,90),
        v("j_rec",19.2,H,20.2,45),v("j_chapel",11,H,21.6,180),v("j_wash",19,H,21.6,150),v("j_canteen",21,H,25,-50),v("j_kitchen",37.2,H,24.4,-45),v("j_surface",7,H,22.6,35,6)],"basement_vault_")
    p=R/"data/views.json"; t=p.read_text()
    route={"name":"basement_vault","level":L,"seconds":24,"path":[[0,1.67,3,180],[-6,1.67,11,90],[-22,1.67,11,90],[-19,1.67,14,-60],[0,1.67,11,-90],[10.5,1.67,11,-90],[16.7,1.67,9,0],[16.7,1.67,3,-90],[21.3,1.67,2,0],[21.3,1.67,-12.7,90],[-41.5,1.67,-12.7,180],[-41.5,1.67,0,180],[-41.5,1.67,4,150]]}
    line="    "+json.dumps(route)
    lines=[l for l in t.split("\n") if '"name": "basement_vault", "level"' not in l]
    i=next(i for i,l in enumerate(lines) if '"routes"' in l)
    lines.insert(i+1,line+",")
    p.write_text("\n".join(lines)); json.loads(p.read_text())
