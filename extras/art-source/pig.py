from common import *
from goods import W as WAVE,p,l,c,hi,K
W,H=720,640; ink='#14142e'; cx=360
A=f'stroke="{ink}" stroke-width="9" stroke-linejoin="round" stroke-linecap="round"'
d=lin('b',[(0,'#ffb3c4',1),(.55,'#ff8fa8',1),(1,'#d95a7c',1)])+rad('g',[(0,'#ffd36b',.75),(1,'#ffb03d',0)])+lin('au',[(0,'#fff0a0',1),(.5,'#ffc53d',1),(1,'#d98a1f',1)])
P=lambda D,f,e='':f'<path d="{D}" fill="{f}" {A} {e}/>'
def coin(x,y,r,t=1): return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r*t}" fill="url(#au)" stroke="{ink}" stroke-width="5"/><ellipse cx="{x}" cy="{y}" rx="{r*.66}" ry="{r*.66*t}" fill="none" stroke="#c98a22" stroke-width="4"/>'
R=random.Random(4); b=f'<circle cx="{cx}" cy="330" r="330" fill="url(#g)"/>'
b+=P(f'M{cx+205} 330 q70 -20 60 -62 q-10 -36 -42 -20 q-26 18 4 40 q40 20 66 -20','none').replace('fill="none"','fill="none"').replace('stroke-width="9"','stroke-width="22"')+f'<path d="M{cx+205} 330 q70 -20 60 -62 q-10 -36 -42 -20 q-26 18 4 40 q40 20 66 -20" fill="none" stroke="#ff8fa8" stroke-width="10" stroke-linecap="round"/>'
b+=P(f'M{cx-150} 470 L{cx-154} 566 H{cx-74} L{cx-76} 480 Z','url(#b)')+P(f'M{cx-158} 552 H{cx-70} V578 H{cx-158} Z','#6b2c3e')+P(f'M{cx+96} 480 L{cx+104} 580 H{cx+136} L{cx+142} 470 Z','#9a6a3f')+P(f'M{cx+98} 500 H{cx+142} V520 H{cx+97} Z','url(#au)')
b+=P(smooth([(cx,196),(cx+150,222),(cx+232,330),(cx+206,450),(cx+110,512),(cx,524),(cx-110,512),(cx-206,450),(cx-232,330),(cx-150,222)],k=.56),'url(#b)')
b+=f'<path d="M{cx-190} 290 Q{cx-160} 232 {cx-104} 222" stroke="#fff" stroke-width="17" stroke-linecap="round" fill="none" opacity=".65"/>'
b+=f'<path d="M{cx+150} 260 l-22 34 l30 16 l-24 40 l26 18 M{cx-178} 400 l28 -10 l4 30 l30 -4" stroke="#ffe08a" stroke-width="6" fill="none" stroke-linejoin="round" stroke-linecap="round"/>'
for s in(-1,1): b+=P(f'M{cx+s*96} 262 L{cx+s*168} 176 Q{cx+s*184} 238 {cx+s*150} 296 Z','#ff8fa8')+f'<path d="M{cx+s*122} 254 L{cx+s*156} 212 Q{cx+s*160} 246 {cx+s*142} 276 Z" fill="#d95a7c"/>'
# beard, snout, tusks
b+=P(f'M{cx-126} 372 Q{cx-150} 450 {cx-110} 500 L{cx-88} 470 L{cx-66} 540 L{cx-34} 492 L{cx} 574 L{cx+34} 492 L{cx+66} 540 L{cx+88} 470 L{cx+110} 500 Q{cx+150} 450 {cx+126} 372 Q{cx} 440 {cx-126} 372 Z','#33201f')
for x,y in((cx-66,500),(cx+66,500),(cx,534)): b+=coin(x,y,12)
b+=P(smooth([(cx,330),(cx+74,346),(cx+82,388),(cx,414),(cx-82,388),(cx-74,346)],k=.6),'#ff9fb5')
for s in(-1,1): b+=f'<ellipse cx="{cx+s*30}" cy="370" rx="12" ry="19" fill="#6b1f33"/>'
b+=P(f'M{cx-88} 404 Q{cx-96} 436 {cx-78} 448 Q{cx-62} 436 {cx-62} 412 Z','#fff6e0')+P(f'M{cx+88} 404 Q{cx+96} 436 {cx+78} 448 Q{cx+62} 436 {cx+62} 412 Z','url(#au)')
# eye, brow, patch
b+=f'<circle cx="{cx-72}" cy="300" r="33" fill="#fff8e6" {A}/><circle cx="{cx-64}" cy="305" r="14" fill="{ink}"/><circle cx="{cx-70}" cy="298" r="5" fill="#fff"/>'+P(f'M{cx-118} 262 L{cx-30} 286 L{cx-34} 304 L{cx-116} 284 Z','#33201f')
b+=f'<path d="M{cx-150} 238 Q{cx} 250 {cx+186} 330" stroke="{ink}" stroke-width="13" fill="none"/>'+P(f'M{cx+34} 268 Q{cx+76} 254 {cx+116} 284 Q{cx+112} 336 {cx+74} 340 Q{cx+36} 330 {cx+34} 268 Z','#22203a')
b+=f'<path d="M{cx+62} 288 l26 30 m0 -30 l-26 30" stroke="#ffcf4a" stroke-width="7" stroke-linecap="round"/>'
# hat
b+=P(f'M{cx-96} 208 Q{cx-86} 104 {cx} 92 Q{cx+86} 104 {cx+96} 208 Z','#2a2440')+P(f'M{cx-212} 176 Q{cx-120} 236 {cx} 214 Q{cx+120} 236 {cx+212} 176 Q{cx+190} 262 {cx} 262 Q{cx-190} 262 {cx-212} 176 Z','#2a2440')+f'<path d="M{cx-204} 188 Q{cx-120} 242 {cx} 224 Q{cx+120} 242 {cx+204} 188" stroke="#ffcf4a" stroke-width="9" fill="none" stroke-linecap="round"/>'
b+=f'<path d="M{cx-34} 186 l68 -34 m-68 0 l68 34" stroke="#fff6e0" stroke-width="11" stroke-linecap="round"/><circle cx="{cx}" cy="150" r="27" fill="#fff6e0"/><rect x="{cx-14}" y="168" width="28" height="19" rx="5" fill="#fff6e0"/><circle cx="{cx-10}" cy="150" r="7" fill="{ink}"/><circle cx="{cx+10}" cy="150" r="7" fill="{ink}"/><path d="M{cx-5} 176 v10 M{cx+5} 176 v10" stroke="{ink}" stroke-width="3"/>'
b+=coin(cx+4,52,34)+f'<path d="M{cx-34} 96 Q{cx} 84 {cx+40} 96" stroke="{ink}" stroke-width="12" stroke-linecap="round"/>'
for i in range(46):
    x=R.uniform(60,660); y=R.uniform(572,622)-26*math.exp(-((x-cx)/150)**2)*0; b+=coin(round(x),round(y),R.randint(17,24),.5)
for x,y,r,t in((74,150,22,.8),(640,120,26,.6),(120,60,15,.9),(668,260,17,1),(52,300,18,.55),(590,44,16,.75)): b+=coin(x,y,r,t)
save('oinkbeard',W,H,b,W,d)
g=l('M126 82 V24','#d98a1f',6)+l('M126 28 L166 78','#d98a1f',4)+p('M46 50 H106 V100 H46 Z','#ffe08a')+p('M38 38 H114 V52 H38 Z','#ffc53d')+p('M56 62 H72 V80 H56 Z','#fff6d0')+p('M80 62 H96 V80 H80 Z','#fff6d0')+p('M50 38 L56 18 L72 36 Z','#ff8fa8')+p('M84 36 L100 18 L104 38 Z','#ff8fa8')+p('M14 84 L36 98 H176 L162 152 H40 Q20 128 14 84 Z','#ffc53d')+hi('M46 110 H150',7,.7)+c(24,104,14,'#ff8fa8')+f'<circle cx="20" cy="104" r="3" fill="{K}"/><circle cx="28" cy="104" r="3" fill="{K}"/>'+c(80,128,9,'#fff6d0')+c(110,128,9,'#fff6d0')+c(140,128,9,'#fff6d0')+WAVE
save('boat_5',192,192,g,128)
