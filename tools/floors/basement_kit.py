"""What all sections of the basement share: the core around the elevator and the
stairs between sections. Import it from a section's layout script:

  from basement_kit import *     # also everything in tools/floor_kit.py

Each section is one floor. Two stairs join each section to the next one down: one
beside the elevator and one far away in the north wall, at z = -30. Both sections
must keep the 3.2 m wide, 6.7 m deep space behind those doors free of rooms.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from floor_kit import *
from floor_kit import lathe as _lathe

def thing(name,x=0,y=0,z=0,yaw=0,scale=None,turn=None):
    """A model from tools/assets/basement_things.py."""
    return model("basement_"+name,x,y,z,yaw,scale,turn=turn)

def lathe(pts,*args,**named):
    """floor_kit's lathe. Its outside is drawn only if the outline runs upward there, so this turns the others round."""
    up=sum((a[0]+c[0])*(c[1]-a[1]) for a,c in zip(pts,pts[1:]))
    return _lathe(pts if up>=0 else pts[::-1],*args,**named)
NORTH=-30.0
# The lowest level of the section above, the top level of the one below, where the
# stair beside the elevator is, and where the one in the north wall is.
LINKS=[
    dict(above=-2,below=-3,near=-4.6,far=38),
    dict(above=-3,below=-4,near=4.6,far=-38),
    dict(above=-5,below=-6,near=-4.6,far=30),
    dict(above=-6,below=-7,near=4.6,far=-30),
    dict(above=-7,below=-8,near=-4.6,far=38),
]
def links_on(level): return [l for l in LINKS if level in (l['above'],l['below'])]
def basement_core(level,mat,height,storey=0,north=-5.5):
    """The walls around the elevator on one level, with the doors to its stairs."""
    gaps=[gap("elevator",8,1.2,2.2)]+[gap(f"stair_{l['above']*-1}",8+l['near'],1.2,2.2) for l in links_on(level)]
    n=f"core{storey}" if storey else "core"
    return on(storey,wall(n+"_south",[-8,1.3],[8,1.3],mat,sorted(gaps,key=lambda g:g['at']),height=height),
        wall(n+"_west",[-8,north],[-8,1.3],mat,height=height),wall(n+"_east",[8,north],[8,1.3],mat,height=height),wall(n+"_north",[-8,north],[8,north],mat,height=height))
def far_gaps(level,west):
    """Openings for the far stairs on this level, for a wall along z = -30 that starts at x = west."""
    return [gap(f"far_{l['above']*-1}",l['far']-west,1.2,2.2) for l in links_on(level)]
def basement_stairs(level,storey=0,**style):
    """The stairs to other sections. style: wall, step, trim and door, as materials."""
    made=[]
    for l in links_on(level):
        down=l['above']==level
        for name,x,z in (("near",l['near'],1.2),("far",l['far'],NORTH-.1)):
            made+=on(storey,P(f"stair_{name}_{-l['above']}","basement_stair",x,z,y=None if down else 4,leads_to=l['below'] if down else l['above'],**style))
    return made
def basement_floor(id,height,rooms,walls,props,lights,**more):
    """Writes data/floors/<id>.json as wfloor does, marked as underground."""
    wfloor(id,height,rooms,walls,props,lights,**more)
    p=R/f'data/floors/{id}.json'; t=p.read_text()
    p.write_text(t.replace(f'  "height": {height},\n',f'  "height": {height},\n  "underground": true,\n  "walls_hide": true,\n',1))
