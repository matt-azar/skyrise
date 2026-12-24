"""Makes the sounds of the museum's minerals area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *
def museum_stone(): # A slab of hornfels, struck. C above middle C.
    x=ring(523.25,[(1,1,1.5),(2.756,.35,.5),(5.404,.14,.18),(8.9,.06,.08)],2.2)
    return room(mix(2.2,(0,x,1),(0,decay(band(noise(.04),1500,7000),.02),.25)),.9,.15)
def museum_iron():
    x=ring(180,[(1,1,.35),(2.4,.6,.3),(3.9,.5,.22),(6.7,.25,.12)],.7)
    return mix(.7,(0,x,.6),(0,decay(band(noise(.08),200,1800),.05),.8))
def museum_ratchet(): return mix(.09,(0,ring(2600,METAL,.08),.5),(.012,decay(band(noise(.05),1200,6000),.02),.8))
def museum_scale(): return mix(.9,(0,decay(band(noise(.2),80,500),.12),1),(.05,ring(310,METAL,.8),.35),(.22,ring(300,METAL,.6),.15))
def museum_hinge():
    f=slide(210,330,1.4)+18*np.sin(times(1.4)*31)
    x=sum(sine(f*k,1.4)/k for k in(1,2,3,5))*(.4+.6*np.abs(band(noise(1.4),high=9))*8)
    return shape(mix(1.6,(0,band(x,200,3000),.6),(1.42,decay(band(noise(.15),80,900),.08),1.0)),.12,.05)
def museum_plop(): return room(shape(sine(slide(420,980,.09,1.6),.09),.004,.03),.3,.2)
def museum_scrape(): return shape(band(noise(.32),2200,8000)*(.5+.5*np.sign(sine(95,.32))),.03,.08)
def museum_fizz():
    x=band(noise(1.8),4500,14000)*.25
    return shape(mix(1.8,(0,x,1),*[(1.6*dice.random()**1.3,decay(band(noise(.012),3000,12000),.006),.9*dice.random()) for _ in range(220)]),.02,.9)
def loop_museum_tube(): return seamless(band(sum(sine(120*k,2.6)/k for k in range(1,9)),90,1500)+band(noise(2.6),3000,6000)*.04,.6)
for f in (museum_stone,museum_iron,museum_ratchet,museum_scale,museum_hinge,museum_plop,museum_scrape,museum_fizz,loop_museum_tube): save(f.__name__,f())
