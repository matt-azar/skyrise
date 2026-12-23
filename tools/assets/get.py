#!/usr/bin/env python3
"""Fetches CC0 textures and models by name, made smaller, and records each in docs/assets.csv.

  tools/assets/get.py velvet=ph:velour_velvet   A Poly Haven texture, as art/textures/velvet/
  tools/assets/get.py maple=WoodFloor051        An ambientCG texture
  tools/assets/get.py croissant                 A Poly Haven model
  tools/assets/get.py croissant@512             The same with textures of at most 512 pixels

Needs Pillow. For a texture, add a material in art/materials/ yourself.
"""
import sys,io,json,zipfile,urllib.request,csv
from pathlib import Path
from PIL import Image
R=Path(__file__).resolve().parents[2]
def get(u): return urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"asset-fetch/1.0"}),timeout=120).read()
def save(b,p,q=82):
    im=Image.open(io.BytesIO(b)).convert('RGB'); im.thumbnail((1024,1024)); im.save(p,quality=q,optimize=True)
def row(path,desc,src,auth):
    t=R/'docs/assets.csv'; rows={r['path']:r for r in csv.DictReader(t.open())}
    rows[path]=dict(path=path,description=desc,source=src,author=auth,licence='CC0')
    with t.open('w',newline='') as f:
        w=csv.DictWriter(f,["path","description","source","author","licence"],lineterminator="\n"); w.writeheader(); w.writerows(rows.values())
def tex(name,asset):
    d=R/'art/textures'/name; d.mkdir(parents=True,exist_ok=True)
    if asset.startswith('ph:'):
        a=asset[3:]; f=json.loads(get(f"https://api.polyhaven.com/files/{a}"))
        for o,t in(("color","Diffuse"),("normal","nor_gl"),("arm","arm")): save(get(f[t]["1k"]["jpg"]["url"]),d/f"{o}.jpg")
        auth=" and ".join(json.loads(get(f"https://api.polyhaven.com/info/{a}"))["authors"]); row(f"art/textures/{name}/",a,f"https://polyhaven.com/a/{a}",auth)
    else:
        z=zipfile.ZipFile(io.BytesIO(get(f"https://ambientcg.com/get?file={asset}_1K-JPG.zip"))); m={"Color":"color","NormalGL":"normal","Roughness":"roughness","Metalness":"metalness"}
        for n in z.namelist():
            k=Path(n).stem.split("_")[-1]
            if n.endswith('.jpg') and k in m: save(z.read(n),d/f"{m[k]}.jpg")
        row(f"art/textures/{name}/",asset,f"https://ambientcg.com/view?id={asset}","Lennart Demes")
    print(name,sum(p.stat().st_size for p in d.glob('*.jpg'))//1024,'KB')
def model(a,maxtex=1024):
    e=json.loads(get(f"https://api.polyhaven.com/files/{a}"))["gltf"]["1k"]["gltf"]; d=R/'art/models'/a
    for p,f in [(f"{a}.gltf",e),*e["include"].items()]:
        t=(d/p).resolve(); assert t.is_relative_to(d.resolve()); t.parent.mkdir(parents=True,exist_ok=True); b=get(f["url"])
        if p.endswith('.jpg'): 
            im=Image.open(io.BytesIO(b)); im.thumbnail((maxtex,maxtex)); im.save(t,quality=82,optimize=True)
        else: t.write_bytes(b)
    auth=" and ".join(json.loads(get(f"https://api.polyhaven.com/info/{a}"))["authors"]); row(f"art/models/{a}/",a,f"https://polyhaven.com/a/{a}",auth)
    print(a,sum(p.stat().st_size for p in d.rglob('*') if p.is_file())//1024,'KB')
for x in sys.argv[1:]:
    if '=' in x: tex(*x.split('=',1))
    elif '@' in x: model(x.split('@')[0],int(x.split('@')[1]))
    else: model(x)
