"""Draws the travel agency's map of the world, art/mall/travel_map.webp, from NASA's Blue Marble."""
import pathlib
from PIL import Image, ImageFilter, ImageDraw
import numpy as np
R=str(pathlib.Path(__file__).resolve().parents[2]/'art')+'/'
im=Image.open(R+'textures/museum_blue_marble/color.jpg').convert('RGB').resize((1536,768),Image.LANCZOS)
a=np.asarray(im).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
sea=(b>r+8)&(b>g+2)&(r<60)
m=Image.fromarray((~sea*255).astype('uint8')).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
land=np.asarray(m).astype(float)/255
y=np.linspace(0,1,768)[:,None]
seaC=np.array([88,166,160.]); shade=np.asarray(Image.fromarray((land*255).astype('uint8')).filter(ImageFilter.GaussianBlur(9))).astype(float)/255
out=np.zeros((768,1536,3))
seaI=seaC[None,None,:]*(0.86+0.28*shade[...,None])
# land bands by latitude, softened by brightness
lum=(a.mean(2)/255)
pal=np.array([[232,190,140],[240,214,164],[222,160,120],[240,224,190]],float)
band=np.clip(lum*3.2,0,2.99); i=band.astype(int); f=(band-i)[...,None]
landI=pal[i]*(1-f)+pal[np.minimum(i+1,3)]*f
L=np.clip((land-0.4)/0.2,0,1)[...,None]
out=seaI*(1-L)+landI*L
edge=np.clip(1-np.abs(land-0.5)*5,0,1)[...,None]
out=out*(1-edge*0.55)+np.array([74,34,70.])*edge*0.55
o=Image.fromarray(np.clip(out,0,255).astype('uint8')); d=ImageDraw.Draw(o,'RGBA')
for k in range(1,12): d.line([(k*128,0),(k*128,768)],fill=(74,34,70,40))
for k in range(1,6): d.line([(0,k*128),(1536,k*128)],fill=(74,34,70,40 if k!=3 else 90))
o.save(R+'mall/travel_map.webp',quality=88);
