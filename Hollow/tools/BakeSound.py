"""Generate original mono 24 kHz samples. Only needed to change the sound design."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
ROOT = Path(__file__).resolve().parents[1] / "assets" / "sound"
ROOT.mkdir(exist_ok=True, parents=True)
rng = np.random.default_rng(411)
RATE = 24000

def render(name, seconds, fn, loop=False):
    global t, n
    t = np.arange(round(seconds*RATE))/RATE
    n = len(t)
    a = fn()
    if loop:
        k = int(.16*RATE)
        b = np.linspace(0,1,k)
        a[:k] = a[:k]*b+a[-k:]*(1-b)
        a = a[:-k]
    else:
        a *= np.clip(t/.004,0,1)*np.clip((seconds-t)/.043,0,1)
    a = np.tanh(.39*a/max(.001,a.std()))
    (ROOT / (name+".pcm")).write_bytes((a*28800).astype('<i2').tobytes())

def band(l,h):
    return sosfilt(butter(3,[l,h],fs=RATE,btype='bandpass',output='sos'),rng.normal(size=n))
def wave(hz):
    return np.sin(2*np.pi*t*hz)
def sweep(hz):
    return np.sin(2*np.pi*np.cumsum(hz)/RATE)
def decay(time,rate):
    return np.where(t>=time,np.exp(np.minimum(0,(time-t)*rate)),0)
def knocks():
    a = 0
    for p in (0,.18,.57):
        a += decay(p,16)*(wave(89)+.62*wave(157)+.24*wave(281)+band(70,480)*3)+band(230,3200)*decay(p,75)
    return a
def cry():
    # Unstable glottal source with three moving vowel resonances.
    f = 312+227*np.exp(-((t-.27)/.3)**2)+37*wave(7.7)+15*wave(14.5)+band(5,67)*61
    phase = np.cumsum(2*np.pi*f/RATE)
    a = band(580,5100)*.32
    for j in range(1,14):
        a += np.sin(phase*j+np.sin(phase*.48)*.31)*(.4*np.exp(-((f*j-950)/312)**2)+.34*np.exp(-((f*j-2400)/461)**2)+.18/j)
    return a*np.exp(-t*1.35)*np.clip(t*57,0,1)
def scrape():
    base = 1253+wave(4.2)*131+wave(29)*9+band(7,150)*125
    return (sweep(base)+.48*sweep(base*1.416)+band(1200,8200))*(.62+.33*wave(22))*np.exp(-1.79*t)
def shatter():
    a = band(1200,9300)*decay(0,14)
    for i in range(47):
        a += wave(rng.uniform(1070,7700))*decay(rng.uniform(0,.63),rng.uniform(10,53))*.25
    return a
def flames():
    a = band(55,401)*.8
    for i in range(90):
        a += decay(rng.uniform(.02,5.9),rng.uniform(53,590))*band(770,6300)
    return a
def whisper():
    return (band(800,1750)+band(3900,6000)*(.63+.45*wave(4.2)))*sum(np.exp(-((t-p)/w)**2) for p,w in [(.2,.15),(.47,.09),(.84,.24),(1.36,.18)])
render('cry',2.2,cry)
render('metal',1.8,scrape)
render('blow',1.9,lambda: sweep(39+126*np.exp(-t*17))*np.exp(-t*3.1)+band(45,355)*decay(0,11))
render('plates',1.35,shatter)
render('whisper',1.73,whisper)
render('knock',1.51,knocks)
render('flame',6,flames,True)
render('drip',5.6,lambda:sum(sweep(602+1134*np.clip((t-x)*16,0,1))*decay(x,33)+band(1920,4230)*decay(x+.015,83) for x in [.2,1.3,1.52,4.6]),True)
render('current',3.,lambda:wave(50)+.53*wave(100)+.27*wave(300)+.36*band(1200,4430)*(wave(50)**12),True)
render('pipes',7,lambda:band(46,114)+.062*wave(45)+.023*wave(90.16)+.086*band(440,860),True)
render('breath',4.26,lambda:(band(103,510)+.17*band(737,2450)+.051*sweep(67+3*wave(3.21)))*(.17+.71*wave(.24)**4+.24*wave(.24)),True)
render('board',.79,lambda:(sweep(236+42*wave(2.2)+27*wave(17))+.53*sweep(401+46*wave(2.2))+band(110,720))*np.sin(t*4)**2)
for tag,f in [('wood',124),('stone',173),('stride',63)]:
    render(tag,.54,lambda:(wave(f)+band(80,400)*3)*decay(.035,16)+band(272,2830)*(.64*decay(0,28)+.27*decay(.114,17)))
