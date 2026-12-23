"""Makes the sounds of the museum's lab area. Run it to make them again."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from synth import *

def loop_museum_lab_pick():
    hits=[(i*.075+dice.random()*.02, decay(band(noise(.05),1800,9000),.012)+.5*ring(dice.uniform(2600,3400),GLASS,.05)[:len(noise(.05))], .5+.5*dice.random()) for i in range(24)]
    return seamless(mix(2.0,*hits)+band(noise(2.0),900,4000)*.03,.15)
def loop_museum_lab_brush(): return seamless(band(noise(2.4),1800,7500)*(.35+.65*np.abs(sine(1.25,2.4))),.3)
def loop_museum_lab_air(): return seamless(band(noise(2.0),900,9000)*(.8+.2*band(noise(2.0),high=20)*4),.4)
def museum_lab_scrape(): return shape(band(noise(.22),2400,6000)*.6+sine(slide(3100,2600,.22),.22)*.18,.01,.12)
def museum_lab_done(): return room(mix(1.6,(0,ring(880,BELL,1.2),.5),(.16,ring(1318,BELL,1.3),.5)),.9,.3)
def museum_lab_stone(): return mix(.5,(0,decay(band(noise(.3),80,700),.09),1),(.06,decay(band(noise(.3),500,3000),.07),.4))
def museum_lab_arm(): return shape(sine(slide(520,760,.5)+sine(23,.5)*60,.5)*.12+band(noise(.5),1500,4000)*.12,.08,.2)
def museum_lab_hoist(): return mix(2.7,*[(i*.085,decay(ring(dice.uniform(900,1500),BELL,.1)[:len(noise(.08))]+band(noise(.08),600,4000),.03),.6) for i in range(30)])
def museum_lab_stir(): return shape(band(noise(2.2),300,2400)*(.4+.6*np.abs(sine(1.8,2.2)))+mix(2.2,*[(i*.28+.1,ring(1900,GLASS,.15),.25) for i in range(7)]),.1,.3)
def museum_lab_pour(): return shape(band(noise(1.2),200,1400)*(.6+.4*sine(9,1.2)),.15,.5)
def loop_museum_lab_compressor():
    n=2.0; x=band(noise(n),60,900)*(.5+.5*np.sign(sine(14,n)))+sine(56,n)*.35+sine(112,n)*.15
    return seamless(x,.3)
def museum_lab_hiss(): return decay(band(noise(1.8),1500,11000),.7,.02)
def loop_museum_lab_fan(): return seamless(band(noise(3.0),90,700)+sine(118,3.0)*.1,.5)
def museum_lab_sash(): return shape(band(noise(.6),300,2200)*(.6+.4*sine(31,.6)),.05,.12)
def museum_lab_drawer(): return mix(.6,(0,shape(band(noise(.45),150,1500),.08,.1),.6),(.42,decay(band(noise(.12),100,900),.05),1))
def museum_lab_tap(): return mix(.4,(0,ring(2300,BELL,.25),.4),(0,decay(band(noise(.08),500,6000),.02),.9))

ALL=[(k,v) for k,v in list(globals().items()) if 'museum_lab' in k and callable(v)]
if __name__=="__main__":
    for k,v in ALL: save(k,v())
