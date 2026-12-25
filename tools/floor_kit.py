"""Short names for writing a floor's data from Python, for floors with many props.

  sys.path.insert(0, "tools"); from floor_kit import *
  wprops("food_court", {"stool": prop([cyl(.4, .05, 0, .7, 0, "wood")])})
  wfloor("food_court", 3.6, rooms, walls, props, lights)
  stop(3, "Food Court", "food_court"); views([...], "food_")

It writes data/props/<name>.json, data/floors/<id>.json, a stop in data/building.json and
views in data/views.json. Then run scripts/generate. The JSON is what counts: edit it freely.
"""
import json,re,sys,math
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def rn(v): 
    v=round(v,4); return int(v) if v==int(v) else v
def b(w,h,d,x,y,z,mat,r=None,turn=None,solid=False,**k):
    o={"size":[rn(w),rn(h),rn(d)],"at":[rn(x),rn(y),rn(z)],"material":mat}
    if r: o["radius"]=r
    if turn: o["turn"]=turn
    if not solid: o["solid"]=False
    o.update(k); return o
def s(*a,**k): return b(*a,solid=True,**k)
def hit(w,h,d,x,y,z): return b(w,h,d,x,y,z,"none",solid=True)
def cyl(dia,h,x,y,z,mat,solid=False,turn=None): return b(dia,h,dia,x,y,z,mat,solid=solid,turn=turn,shape="cylinder")
def lathe(pts,x,y,z,mat,sides=24,solid=False,turn=None):
    w=2*max(p[0] for p in pts); h=max(p[1] for p in pts)
    o=b(w,h,w,x,y,z,mat,solid=solid,turn=turn,shape="lathe",points=[[rn(p[0]),rn(p[1])] for p in pts])
    if sides!=24:o["sides"]=sides
    return o
def sph(w,h,d,x,y,z,mat,sides=20): 
    o=b(w,h,d,x,y,z,mat,shape="sphere")
    if sides!=20:o["sides"]=sides
    return o
def tube(pts,rad,mat,x=0,y=0,z=0,sides=8):
    xs=[p[0] for p in pts];ys=[p[1] for p in pts];zs=[p[2] for p in pts]
    return b(max(.01,2*max(map(abs,xs))),max(.01,max(ys)),max(.01,2*max(map(abs,zs))),x,y,z,mat,r=rad,shape="tube",points=[[rn(c) for c in p] for p in pts],sides=sides)
def prism(pts,depth,x,y,z,mat,turn=None,solid=False):
    xs=[p[0] for p in pts];ys=[p[1] for p in pts]
    return b(2*max(map(abs,xs)),max(ys),depth,x,y,z,mat,turn=turn,solid=solid,shape="prism",points=[[rn(c) for c in p] for p in pts])
def model(name,x=0,y=0,z=0,yaw=0,scale=None,only=None,turn=None):
    o={"scene":f"res://art/models/{name}/{name}.gltf","at":[rn(x),rn(y),rn(z)]}
    if yaw or turn:o["turn"]=turn or [0,yaw,0]
    if scale:o["scale"]=scale
    if only:o["only"]=only
    return o
def prop(boxes=None,models=None,script=None,merge=None,**k):
    o={}
    if merge is None: merge = bool(boxes) and sum(1 for q in boxes if q["material"]!="none")>3
    if merge:o["merge"]=True
    if script:o["script"]=f"res://game/props/{script}.gd"
    if models:o["models"]=models
    o.update(k)
    o["boxes"]=boxes or []
    return o
def wprops(name,props,apart=False): # apart: moves boxes that share a plane, which flickers, a little apart
    if apart:
        sys.path.insert(0,str(R/'tools/floors'))
        from apart import mend
        for q in props.values(): mend(q)
    L=['{','  "$schema": "../schema/props.schema.json",','  "props": {']
    it=list(props.items())
    for i,(k,v) in enumerate(it):
        head={a:c for a,c in v.items() if a!='boxes'}
        L.append(f'    "{k}": {{'+''.join(f'{json.dumps(a)}: {json.dumps(c)}, ' for a,c in head.items())+'"boxes": [')
        for j,q in enumerate(v['boxes']): L.append('      '+json.dumps(q)+(',' if j<len(v['boxes'])-1 else ''))
        L.append('    ]}'+(',' if i<len(it)-1 else ''))
    L+=['  }','}']
    (R/'data/props').mkdir(exist_ok=True); (R/f'data/props/{name}.json').write_text('\n'.join(L)+'\n')
def wfloor(id,height,rooms,walls,props,lights,baseboard=None,light_detail=None,faint_light=None,**more): # more: wells, stairs, landings and rails
    L=['{','  "$schema": "../schema/floor.schema.json",',f'  "id": "{id}",',f'  "height": {height},']
    if light_detail:L.append(f'  "light_detail": {light_detail},')
    if faint_light:L.append(f'  "faint_light": {json.dumps(faint_light)},')
    if baseboard:L.append(f'  "baseboard": "{baseboard}",')
    lists=[("rooms",rooms),("walls",walls),("props",props),("lights",lights)]+list(more.items())
    for n,l in lists:
        ids=[q['id'] for q in l]; assert len(ids)==len(set(ids)),[q for q in ids if ids.count(q)>1]
        L.append(f'  "{n}": ['); L+=['    '+json.dumps(q)+(',' if i<len(l)-1 else '') for i,q in enumerate(l)]; L.append('  ]'+(',' if n!=lists[-1][0] else ''))
    (R/f'data/floors/{id}.json').write_text('\n'.join(L+['}'])+'\n')
def stop(level,name,floor,storey=0):
    p=R/'data/building.json'; t=p.read_text(); d=json.loads(t); ss=[q for q in d['stops'] if q['level']!=level]+[{"level":level,"label":str(level),"name":name,"floor":floor,**({"storey":storey} if storey else {})}]
    ss.sort(key=lambda q:q['level'])
    body=',\n'.join('    { "level": %d, "label": "%s", "name": "%s", "floor": "%s"%s }'%(q['level'],q['label'],q['name'],q['floor'],''.join(', "%s": %s'%(k,q[k]) for k in ("storey","lift") if k in q)) for q in ss)
    p.write_text(re.sub(r'"stops": \[.*?\n  \]',lambda m:'"stops": [\n'+body+'\n  ]',t,flags=re.S))
def views(list_,prefix):
    p=R/'data/views.json'; t=p.read_text()
    lines=[l for l in t.split('\n')]
    i=lines.index('  ],'); # end of shots
    head=[l for l in lines[1:i] if f'"name": "{prefix}' not in l]
    head=[lines[0]]+head
    if not head[-1].endswith(','): head[-1]+=','
    new=['    '+json.dumps(v).replace('{','{ ',1)[:-1]+' }' for v in list_]
    p.write_text('\n'.join(head+[',\n'.join(new)]+lines[i:]))
def P(id,kind,x,z,yaw=0,y=None,rep=None,scale=None,vary=None,**st):
    o={"id":id,"kind":kind,"at":[rn(x),rn(z)]}
    if y is not None:o["y"]=rn(y)
    if yaw:o["yaw"]=yaw
    if vary:o["yaw_vary"]=vary
    if scale:o["scale"]=scale
    if st:o["set"]=st
    if rep:o["repeat"]={"count":[rep[0],rep[1]],"step":[rn(rep[2]),rn(rep[3])]}
    return o
def Lt(id,x,z,y,size=(1.2,.3),e=1,r=6,c=None,mat=None,rep=None,panel=True,spot=None,pitch=None,yaw=None):
    o={"id":id,"at":[rn(x),rn(z)],"y":rn(y),"size":list(size),"energy":e,"range":r}
    if c:o["color"]=c
    if mat:o["material"]=mat
    if not panel:o["panel"]=False
    if spot:o["spot"]=spot
    if pitch is not None:o["pitch"]=pitch
    if yaw is not None:o["yaw"]=yaw
    if rep:o["repeat"]={"count":[rep[0],rep[1]],"step":[rn(rep[2]),rn(rep[3])]}
    return o
def room(id,rect,floor,ceiling,height=None):
    o={"id":id,"rect":rect,"floor":floor,"ceiling":ceiling}
    if height:o["height"]=height
    return o
def wall(id,a,c,mat,openings=None,windows=None,thickness=None,height=None):
    o={"id":id,"from":a,"to":c,"material":mat}
    if thickness:o["thickness"]=thickness
    if height:o["height"]=height
    if windows:o["windows"]=dict(zip(("width","gap","sill","height"),windows))
    if openings:o["openings"]=openings
    return o
def on(storey,*items):
    """Puts rooms, walls, props, lights or stairs on a storey: on(1, room(...), *core("plaster"))."""
    return [{**i,"storey":storey} for i in items] if storey else list(items)
def well(id,rect,a,c,mat): return {"id":id,"rect":rect,"from":a,"to":c,"material":mat}
def stairs(id,x,z,yaw,width,rise,run,mat,y=None,**k): # k: runner, rails, rail, panel
    o={"id":id,"at":[rn(x),rn(z)],"yaw":yaw,"width":width,"rise":rise,"run":run,"material":mat}
    if y:o["y"]=y
    return {**o,**k}
def landing(id,rect,y,mat): return {"id":id,"rect":rect,"y":y,"material":mat}
def rail(id,a,c,mat,**k): return {"id":id,"from":a,"to":c,"material":mat,**k}
def deck(id,mat,points=None,ring=None,y=None,thickness=None): # ring: (inner, outer, sides) around the elevator
    o={"id":id,"material":mat}
    if points:o["points"]=[[rn(c) for c in p] for p in points]
    if ring:o["ring"]={"at":[0,0],"inner":ring[0],"outer":ring[1],"sides":ring[2]}
    if y is not None:o["y"]=rn(y)
    if thickness:o["thickness"]=thickness
    return o
def gap(id,at,w,h): return {"id":id,"kind":"gap","at":at,"width":w,"height":h}
def door(id,at,w=.95,h=2.1): return {"id":id,"kind":"door","at":at,"width":w,"height":h}
def core(mat,h=2.2):
    return [wall("core_south",[-8,1.3],[8,1.3],mat,[gap("elevator",8,1.2,2.2)]),wall("core_west",[-8,-5],[-8,1.3],mat),wall("core_east",[8,-5],[8,1.3],mat),wall("core_north",[-8,-5],[8,-5],mat)]
def arc(cx,cy,r,a0,a1,n): return [[cx+r*math.cos(math.radians(a0+(a1-a0)*i/n)),cy+r*math.sin(math.radians(a0+(a1-a0)*i/n))] for i in range(n+1)]
