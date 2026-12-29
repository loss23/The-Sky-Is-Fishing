from common import *
from icons import p,l,c,hi,K
import fish as FM
W,H=480,300
ink='#14142e'
eye=FM.eye
def fin(d,f): return f'<path d="{d}" fill="{f}" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
def body(L,D,c0,cx=225,cy=155,pts=None):
    n=cx-L; t=cx+L*.72
    q=pts or [(n,cy+4),(n+L*.22,cy-D*.55),(cx-L*.2,cy-D*.96),(cx+L*.25,cy-D*.74),(t,cy-D*.2),(t,cy+D*.2),(cx+L*.25,cy+D*.68),(cx-L*.2,cy+D*.92),(n+L*.22,cy+D*.6)]
    return smooth(q,k=.95),n,t
def base(L,D,c0,st,extra_back='',inside='',front='',tail='fork',er=17,mood='',cy=155,ex=None):
    b,n,t=body(L,D,c0,cy=cy); cx=225
    d=lin('b',[(0,dark(c0,.25),1),(.42,c0,1),(.75,light(c0,.45),1),(1,light(c0,.75),1)])+lin('f',[(0,light(st,.1),1),(1,dark(st,.28),1)])+f'<clipPath id="k"><path d="{b}"/></clipPath>'
    T=t-6; th=max(D*1.05,56)
    s=extra_back
    if tail=='fork': s+=fin(f'M{T} {cy-12} Q{T+40} {cy-th*.6} {T+92} {cy-th} Q{T+62} {cy-10} {T+58} {cy} Q{T+62} {cy+10} {T+92} {cy+th} Q{T+40} {cy+th*.6} {T} {cy+12} Z','url(#f)')
    else: s+=fin(smooth([(T,cy-14),(T+50,cy-th*.7),(T+84,cy-th*.4),(T+90,cy),(T+84,cy+th*.4),(T+50,cy+th*.7),(T,cy+14)],k=.8),'url(#f)')
    s+=f'<path d="{b}" fill="url(#b)" stroke="{ink}" stroke-width="8"/><g clip-path="url(#k)">{inside}<path d="{smooth([(n+12,cy-D*.2),(cx-L*.3,cy-D*.78),(cx+L*.3,cy-D*.55),(cx-L*.2,cy-D*.6)],k=.8)}" fill="#fff" opacity=".3"/></g><path d="{b}" fill="none" stroke="{ink}" stroke-width="8"/>'
    gx=cx-L*.38; s+=f'<path d="M{gx:.0f} {cy-D*.5:.0f} Q{gx+26:.0f} {cy} {gx-2:.0f} {cy+D*.52:.0f}" stroke="{ink}" stroke-width="5" fill="none" opacity=".7" stroke-linecap="round"/>'
    s+=eye(round(ex or n+L*.32),round(cy-D*.2),er,mood).replace('{lid}',dark(c0,.2))
    s+=f'<path d="M{n+5:.0f} {cy+D*.14:.0f} Q{n+L*.12:.0f} {cy+D*.36:.0f} {n+L*.24:.0f} {cy+D*.2:.0f}" stroke="{ink}" stroke-width="6" fill="none" stroke-linecap="round"/>'+front
    return s,d
G={}
def F(i): return FM.F[i][1],FM.F[i][2]
a,b=F(25); G[25]=base(165,40,a,b,inside=f'<path d="M60 150 H420" stroke="{b}" stroke-width="12" opacity=".8"/>',front=fin('M190 160 Q230 60 330 40 Q318 74 300 92 Q316 92 326 100 Q290 118 280 130 Q290 136 292 144 Q240 170 190 160 Z',light(a,.45)))
a,b=F(26); G[26]=base(178,66,a,b,extra_back=fin('M96 116 Q120 34 200 38 Q300 50 356 132 L330 150 Q200 80 110 130 Z','url(#f)'),inside=''.join(f'<circle cx="{120+i*31%230}" cy="{110+(i*47)%80}" r="{5+i%4}" fill="{b}" opacity=".85"/>' for i in range(26)))
a,b=F(27); G[27]=base(180,76,a,b,extra_back=fin('M210 90 L236 34 L262 92 Z',b)+fin('M206 220 L238 272 L258 214 Z',b)+''.join(fin(f'M{290+q*24} {104+q*6} l10 -18 l8 22 Z',b) for q in range(3)),inside=f'<path d="M238 70 L196 146 H232 L206 240 L296 122 H254 L284 70 Z" fill="{b}" opacity=".9"/>')
a,b=F(28); G[28]=base(158,48,a,b,cy=180,extra_back=fin('M140 150 Q136 30 190 26 Q300 26 330 158 Q240 120 140 150 Z','url(#f)')+''.join(f'<path d="M{168+q*30} 140 Q{170+q*30} 80 {186+q*24} {40+q*7}" stroke="{ink}" stroke-width="4" opacity=".5" fill="none"/>' for q in range(5))+fin('M78 176 L4 168 L78 190 Z',dark(a,.1)),ex=122,er=14,inside=''.join(f'<path d="M{190+q*30} 120 v110" stroke="{b}" stroke-width="7" opacity=".5"/>' for q in range(5)))
a,b=F(29); G[29]=base(150,80,a,b,tail='round',extra_back=fin(smooth([(150,96),(190,44),(270,52),(320,120),(230,120)],k=.8),'url(#f)'),inside=''.join(f'<path d="M{x} 60 q24 90 0 190 h{w} q24 -90 0 -190 Z" fill="{b}" stroke="{ink}" stroke-width="7"/>' for x,w in((138,30),(214,34),(296,24))),front=f'<g transform="translate(128 78) rotate(-12)"><path d="M-46 14 Q0 -4 46 14 Q30 26 0 24 Q-30 26 -46 14 Z" fill="#1c2b5a" stroke="{ink}" stroke-width="6"/><path d="M-40 12 Q-44 -30 0 -34 Q44 -30 40 12 Q0 -4 -40 12 Z" fill="#fff8ee" stroke="{ink}" stroke-width="6"/><circle cx="0" cy="-6" r="8" fill="#ffcf4a" stroke="{ink}" stroke-width="4"/></g>')
def jelly(a,b):
    s='<circle cx="240" cy="130" r="140" fill="url(#g)"/>'
    for i,x in enumerate((160,188,214,240,266,292,320)): s+=f'<path d="M{x} 140 q{-18 if i%2 else 18} 40 0 78 t0 {50+i%3*14}" stroke="{ink}" stroke-width="13" fill="none" stroke-linecap="round"/><path d="M{x} 140 q{-18 if i%2 else 18} 40 0 78 t0 {50+i%3*14}" stroke="{b if i%2 else a}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    s+=f'<path d="M126 148 Q120 34 240 30 Q360 34 354 148 Q330 168 308 148 Q286 170 262 150 Q240 170 218 150 Q194 170 172 148 Q150 168 126 148 Z" fill="url(#j)" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/>'+''.join(f'<path d="M240 36 Q{240+q*70} 60 {240+q*80} 146" stroke="#fff" stroke-width="5" fill="none" opacity=".45"/>' for q in(-1,-.4,.4,1))+eye(206,112,13)+eye(268,112,13)+f'<path d="M226 134 q12 10 24 0" stroke="{ink}" stroke-width="5" fill="none" stroke-linecap="round"/>'
    return s,lin('j',[(0,light(a,.45),1),(1,a,1)])+rad('g',[(0,a,.5),(1,a,0)])
G[30]=jelly(*F(30))
a,b=F(31); G[31]=base(120,92,a,b,cy=152,extra_back=fin('M170 90 Q210 20 330 8 Q286 70 292 120 Z','url(#f)')+fin('M170 214 Q210 284 330 294 Q286 232 292 184 Z','url(#f)'),inside=''.join(f'<path d="M{150+q*44} 40 Q{176+q*44} 150 {150+q*44} 260" stroke="{b}" stroke-width="{16-q*2}" fill="none"/>' for q in range(4))+''.join(f'<circle cx="{172+q*44}" cy="{120+(q%2)*50}" r="8" fill="#ff7d8a"/>' for q in range(3)))
def horse(a,b):
    path='M236 96 C270 120 284 160 262 196 C246 224 214 226 214 252 C214 276 250 278 252 258'
    s=fin('M270 130 Q322 132 316 180 Q290 196 268 178 Z',b)+f'<path d="{path}" stroke="{ink}" stroke-width="66" fill="none" stroke-linecap="round" stroke-dasharray="118 400"/><path d="{path}" stroke="{ink}" stroke-width="34" fill="none" stroke-linecap="round"/><path d="{path}" stroke="{a}" stroke-width="51" fill="none" stroke-linecap="round" stroke-dasharray="118 400"/><path d="{path}" stroke="{a}" stroke-width="20" fill="none" stroke-linecap="round"/>'+f'<path d="{path}" stroke="{b}" stroke-width="48" fill="none" stroke-dasharray="7 17 7 17 7 17 7 17 7 400" opacity=".8"/>'
    s+=fin('M206 44 l8 -32 l14 24 l14 -28 l10 30 l24 -18 l-6 34 Z',b)+f'<path d="M150 104 L112 98 Q104 110 112 118 L156 124 Q180 140 214 132 Q258 126 254 84 Q246 44 206 44 Q168 48 160 90 Z" fill="{a}" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/>'+eye(198,82,16)+f'<circle cx="222" cy="108" r="9" fill="{b}" opacity=".7"/>'
    s+=f'<path d="M286 60 h70 q-2 44 -35 46 q-33 -2 -35 -46 Z M356 68 q22 0 18 16 q-6 12 -24 10" fill="#fff8ee" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/><path d="M310 46 q8 -10 0 -20 M332 46 q8 -10 0 -20" stroke="#fff" stroke-width="5" fill="none" opacity=".7" stroke-linecap="round"/>'
    return s,''
G[32]=horse(*F(32))
def squid(a,b):
    s=''
    for i in range(8):
        y=110+i*13; e=70+(i%3)*12; pth=f'M210 {150+(i-3.5)*7:.0f} Q150 {y-10+(i%2)*24} {e} {y+(i-4)*9:.0f}'
        s+=f'<path d="{pth}" stroke="{ink}" stroke-width="20" fill="none" stroke-linecap="round"/><path d="{pth}" stroke="{light(a,.15)}" stroke-width="11" fill="none" stroke-linecap="round"/>'
        if i%2==0: s+=f'<circle cx="{e}" cy="{y+(i-4)*9:.0f}" r="26" fill="url(#g)"/><circle cx="{e}" cy="{y+(i-4)*9:.0f}" r="10" fill="{b}" stroke="{ink}" stroke-width="4"/>'
    s+=fin('M330 150 Q372 70 440 92 Q420 130 452 152 Q420 176 440 214 Q372 232 330 154 Z',light(a,.12))
    s+=f'<path d="M196 152 Q196 96 260 96 Q350 100 432 152 Q350 206 260 210 Q196 208 196 152 Z" fill="url(#q)" stroke="{ink}" stroke-width="8"/>'+''.join(f'<circle cx="{x}" cy="{y}" r="6" fill="{b}"/>' for x,y in((290,122),(326,136),(300,184),(352,158),(270,186)))+eye(234,142,22)
    return s,lin('q',[(0,light(a,.25),1),(1,dark(a,.15),1)])+rad('g',[(0,b,.9),(1,b,0)])
G[33]=squid(*F(33))
def gulper(a,b):
    path='M190 150 C260 70 310 90 330 160 C346 214 392 206 420 150'
    s=f'<path d="{path}" stroke="{ink}" stroke-width="46" fill="none" stroke-linecap="round"/><path d="{path}" stroke="{light(a,.18)}" stroke-width="32" fill="none" stroke-linecap="round"/><path d="{path}" stroke="{b}" stroke-width="6" fill="none" stroke-dasharray="4 26" stroke-linecap="round"/><circle cx="420" cy="150" r="34" fill="url(#g)"/><circle cx="422" cy="148" r="12" fill="{b}" stroke="{ink}" stroke-width="5"/>'
    s+=f'<path d="M214 118 Q150 62 44 96 Q92 130 60 140 Q30 230 120 252 Q210 246 226 176 Z" fill="{light(a,.12)}" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/><path d="M52 104 Q130 120 200 146 Q176 226 116 236 Q56 218 74 146 Q92 132 52 104 Z" fill="{dark(b,.45)}" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/>'+''.join(f'<path d="M{78+q*18} {111+q*6} l6 16 l8 -12 Z" fill="#fff" stroke="{ink}" stroke-width="3"/>' for q in range(6))+eye(150,92,13)
    return s,rad('g',[(0,b,.9),(1,b,0)])
G[34]=gulper(*F(34))
def nautilus(a,b):
    s=''.join(f'<path d="M150 {186+i*7} Q104 {190+i*12} {66+i*6} {168+i*20}" stroke="{ink}" stroke-width="17" fill="none" stroke-linecap="round"/><path d="M150 {186+i*7} Q104 {190+i*12} {66+i*6} {168+i*20}" stroke="{light(a,.3)}" stroke-width="8" fill="none" stroke-linecap="round"/>' for i in range(6))
    s+=f'<circle cx="256" cy="146" r="116" fill="{light(a,.35)}" stroke="{ink}" stroke-width="8"/><g clip-path="url(#k)">'+''.join(f'<path d="M256 146 Q{256+90*math.cos(t):.0f} {146+90*math.sin(t):.0f} {256+130*math.cos(t+.5):.0f} {146+130*math.sin(t+.5):.0f}" stroke="{b}" stroke-width="20" fill="none"/>' for t in [k*math.tau/11 for k in range(1,10)])+f'</g><path d="M256 146 m0 -14 a14 14 0 1 1 -14 14 a30 30 0 1 0 30 -34 a56 56 0 1 0 56 56" stroke="{ink}" stroke-width="6" fill="none" opacity=".55"/>'
    for q in range(12): t=q*math.tau/12; s+=f'<rect x="-9" y="-128" width="18" height="16" rx="3" transform="translate(256 146) rotate({q*30})" fill="#e8b04a" stroke="{ink}" stroke-width="4"/>'
    s+=f'<path d="M142 142 Q196 150 196 226 Q170 240 146 226 Q124 186 142 142 Z" fill="{light(a,.5)}" stroke="{ink}" stroke-width="7"/>'+eye(168,176,15)
    return s,'<clipPath id="k"><circle cx="256" cy="146" r="112"/></clipPath>'
G[35]=nautilus(*F(35))
a,b=F(36); s,d=base(180,76,a,b,tail='round',mood='sleepy',extra_back='<circle cx="230" cy="155" r="145" fill="url(#g)"/>'+fin('M170 92 L200 34 L236 92 Z','url(#f)')+fin('M270 104 Q300 50 326 116 Z','url(#f)')+fin('M196 214 Q200 278 236 280 Q250 240 238 212 Z','url(#f)')+fin('M276 204 Q290 256 318 252 Q322 220 306 194 Z','url(#f)'),inside=''.join(f'<path d="M{140+i%9*26} {96+i//9*26} a13 13 0 0 1 0 24" stroke="{b}" stroke-width="5" fill="none" opacity=".8"/>' for i in range(45))); G[36]=(f'<g opacity=".94">{s}</g>',d+rad('g',[(0,'#bfe6ff',.55),(1,'#bfe6ff',0)]))
a,b=F(37); G[37]=base(176,86,a,b,cy=172,mood='grumpy',extra_back=''.join(fin(f'M{170+q*34} {100+q*3} l12 -44 l24 46 Z',b) for q in range(5)),inside=f'<path d="M40 176 Q220 130 400 176" stroke="{b}" stroke-width="14" fill="none"/>'+''.join(f'<circle cx="{170+q*30}" cy="206" r="9" fill="{b}" stroke="{ink}" stroke-width="4"/>' for q in range(5)),front=f'<g transform="translate(146 88) rotate(-10)"><path d="M-74 18 Q-40 -36 0 -40 Q40 -36 74 18 Q30 2 0 4 Q-30 2 -74 18 Z" fill="#1c2b5a" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/><path d="M-66 14 Q-34 -6 0 -4 Q34 -6 66 14" stroke="#ffcf4a" stroke-width="7" fill="none"/><circle cx="0" cy="-20" r="10" fill="#ffcf4a" stroke="{ink}" stroke-width="4"/></g><g transform="translate(208 196)"><path d="M-10 0 L10 0 L6 24 L-6 24 Z" fill="#4aa7d8" stroke="{ink}" stroke-width="4"/><circle cy="34" r="13" fill="#ffcf4a" stroke="{ink}" stroke-width="5"/></g>')
for i,(s,d) in G.items(): save(f'fish_{i}',W,H,s,360,d)
# gear
I={}
I['up_tank']=p('M66 52 Q66 32 86 32 H106 Q126 32 126 52 V156 Q126 168 114 168 H78 Q66 168 66 156 Z','#ffcf4a')+p('M66 74 H126 V92 H66 Z','#fff8e6')+p('M66 126 H126 V142 H66 Z','#fff8e6')+l('M96 30 V16 H132 Q156 18 156 52 V74','#57607f',8)+c(156,86,16,'#d8483f')+hi('M80 60 V148',7,.6)
I['up_suit']=c(96,92,64,'#d9913c')+p('M40 134 H152 L164 170 H28 Z','#b9742c')+c(96,90,38,'#8fe3f0')+'<path d="M72 90 H120 M96 66 V114" stroke="#14142e" stroke-width="7"/>'+hi('M74 74 q8 -14 22 -16',7,.8)+c(34,92,14,'#ffcf4a')+c(158,92,14,'#ffcf4a')+''.join(f'<circle cx="{x}" cy="152" r="5" fill="#14142e"/>' for x in(56,96,136))
I['up_fins']=p('M50 30 H84 L90 74 L104 160 Q66 178 30 160 L46 74 Z','#34b6d6')+p('M108 30 H142 L148 74 L162 160 Q124 178 88 160 L104 74 Z','#4fd0ec')+''.join(f'<path d="M{x} 92 L{x+q*13} 154" stroke="#14142e" stroke-width="5"/>' for x in(67,125) for q in(-1,0,1))+p('M46 26 H88 V46 H46 Z','#1c3f6a')+p('M104 26 H146 V46 H104 Z','#1c3f6a')
I['up_spear']=l('M34 158 L150 42','#c3cad9',9)+p('M136 34 L172 20 L158 56 L146 46 Z','#eef3ff')+p('M28 138 L54 164 L86 132 L60 106 Z','#d8483f')+p('M62 142 L74 178 L94 170 L80 126 Z','#57607f')+l('M100 92 Q150 110 142 160','#fff1d6',4)+c(142,164,8,'#ffcf4a')
for n,q in I.items(): save(n,192,192,q,128)
from maps import base as sky_,sea,hill,cloud,lighthouse,boat
MW,MH=960,400
def deep():
    d,b=sky_('#17477e','#5fb4d8','#d5f0ea','#1f8fb4','#06263f','#fff6cf',742,62,22)
    b+=cloud(150,56,.8,'#ffffff',.85)+cloud(430,44,.6,'#ffffff',.8)+cloud(890,70,.7,'#ffffff',.8)
    b+=hill([(560,140),(610,112),(680,104),(760,124),(800,140)],'#4f8f86')+hill([(860,140),(900,118),(980,122),(980,140)],'#5f9c94')+'<rect y="134" width="960" height="266" fill="url(#deep)"/><path d="M0 134 q30 -8 60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0 t60 0" stroke="#e9fff6" stroke-width="5" fill="none"/>'
    b+=''.join(f'<path d="M{x} 136 L{x+w} 136 L{x+w-90} 400 L{x-150} 400 Z" fill="#bff4ff" opacity=".1"/>' for x,w in((260,50),(400,80),(560,40),(720,70)))
    b+=hill([(-20,420),(-20,330),(110,316),(240,346),(380,330),(520,372),(700,356),(860,330),(980,344),(980,420)],'#123f56')+hill([(-20,420),(-20,366),(160,356),(330,380),(560,392),(780,372),(980,380),(980,420)],'#0b2c40')
    b+=f'<g transform="translate(250 330) rotate(-14)"><path d="M-70 -20 Q0 8 78 -22 L60 24 Q0 36 -52 24 Z" fill="#3a2f35"/><path d="M-10 -8 L6 -84 M6 -62 L40 -40" stroke="#3a2f35" stroke-width="7"/></g>'
    for x,h,c_ in((60,90,'#3f8f4a'),(84,120,'#2f7a44'),(112,76,'#4c9f50'),(880,110,'#2f7a44'),(910,84,'#3f8f4a')): b+=f'<path d="M{x} 372 q-16 -{h*.3:.0f} 0 -{h*.5:.0f} t0 -{h*.5:.0f}" stroke="{c_}" stroke-width="11" fill="none" stroke-linecap="round"/>'
    for x,y,c_ in((160,352,'#ff7d8a'),(330,362,'#ffb35c'),(430,366,'#c98bff'),(820,350,'#ff7d8a')): b+=''.join(f'<path d="M{x} {y} q{q*6} -12 {q*11} -{28-abs(q)*4}" stroke="{c_}" stroke-width="7" fill="none" stroke-linecap="round"/>' for q in(-2,-1,0,1,2))
    b+='<circle cx="660" cy="312" r="130" fill="url(#glow)"/>'+lighthouse(660,376,.72,'#3f7f8c')
    b+=''.join(f'<circle cx="{x}" cy="{y}" r="9" fill="#2c2550"/><circle cx="{x-6}" cy="{y-12}" r="4" fill="#7dffd6"/>' for x,y in((590,290),(728,278),(604,342),(736,336),(690,240)))
    b+='<g transform="translate(470 236) rotate(24)"><path d="M-10 -6 Q30 -26 76 -10 L110 -24 L106 0 L112 20 L76 8 Q30 20 -10 8 Z" fill="#ffc22e"/><circle cx="-18" cy="0" r="17" fill="#d9913c"/><circle cx="-24" cy="-1" r="9" fill="#8fe3f0"/><rect x="14" y="-26" width="42" height="15" rx="7" fill="#d8483f"/><path d="M-4 4 L-58 12" stroke="#dfe8f8" stroke-width="5"/></g>'+''.join(f'<circle cx="{x}" cy="{y}" r="{q}" fill="none" stroke="#e9fff6" stroke-width="3" opacity=".8"/>' for x,y,q in((440,196,7),(452,170,5),(436,150,4)))
    b+=''.join(f'<path d="M{x} {y} q12 -9 26 0 l9 -7 v14 l-9 -7 q-14 9 -26 0 Z" fill="{c_}"/>' for x,y,c_ in((330,220,'#ff9a3d'),(366,240,'#ff9a3d'),(344,258,'#ff9a3d'),(780,220,'#7dc8ff'),(812,240,'#7dc8ff'),(180,220,'#ffcf4a')))
    return d+lin('deep',[(0,'#2fa3c0',1),(.45,'#125a80',1),(1,'#051d33',1)])+rad('glow',[(0,'#ffe9a8',.8),(1,'#ffe9a8',0)]),b+boat(420,132,.9,'#24406f')
d,b=deep(); save('map_3',MW,MH,b,MW,d); grain('map_3',3)
from PIL import Image
sh=Image.new('RGB',(1300,1190),'#22405a')
for k,i in enumerate(G): q=Image.open(OUT/f'fish_{i}.png').convert('RGBA'); q.thumbnail((250,160)); sh.paste(q,(k%5*258+8,k//5*170+6),q)
for k,n in enumerate(I): q=Image.open(OUT/f'{n}.png').resize((110,110)); sh.paste(q,(790+k*122,360),q)
q=Image.open(OUT/'map_3.png').convert('RGB'); sh.paste(q,(8,530)); sh.save('deep_sheet.png')
