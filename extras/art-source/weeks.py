from common import *
from key import scene
W,H=1200,500
b,d=scene(); save('week_1',W,H,f'<svg width="{W}" height="{H}" viewBox="60 60 1160 483" preserveAspectRatio="xMidYMid slice">{b}</svg>',W,d); grain('week_1',3)
def arm(pts,w,col,shade,suck,flip=1):
    """Tapered tentacle along points, suckers on one side."""
    P=[]
    for i in range(len(pts)-1):
        p0,p1,p2,p3=pts[max(i-1,0)],pts[i],pts[i+1],pts[min(i+2,len(pts)-1)]
        for k in range(12):
            t=k/12; P.append(tuple(.5*(2*p1[a]+(p2[a]-p0[a])*t+(2*p0[a]-5*p1[a]+4*p2[a]-p3[a])*t*t+(3*p1[a]-p0[a]-3*p2[a]+p3[a])*t**3) for a in(0,1)))
    P.append(pts[-1]); n=len(P); L=[];R=[];M=[];S=''
    for i,(x,y) in enumerate(P):
        q=P[min(i+1,n-1)]; o=P[max(i-1,0)]; dx,dy=q[0]-o[0],q[1]-o[1]; m=math.hypot(dx,dy) or 1; nx,ny=-dy/m,dx/m; r=w*(1-i/n)**.75+2
        L.append((x+nx*r,y+ny*r)); R.append((x-nx*r,y-ny*r)); M.append((x+nx*r*flip*.15,y+ny*r*flip*.15))
        if i%5==2 and i<n-6: S+=f'<circle cx="{x+nx*r*flip*.58:.1f}" cy="{y+ny*r*flip*.58:.1f}" r="{r*.32:.1f}" fill="{suck}"/><circle cx="{x+nx*r*flip*.58:.1f}" cy="{y+ny*r*flip*.58:.1f}" r="{r*.14:.1f}" fill="{shade}"/>'
    pth=lambda A,B:'M'+' L'.join(f'{x:.1f} {y:.1f}' for x,y in A+B[::-1])+' Z'
    side=L if flip>0 else R
    return f'<path d="{pth(L,R)}" fill="{col}"/><path d="{pth(side,M)}" fill="{shade}"/>'+S
d=lin('s',[(0,'#071f2b',1),(.5,'#17525a',1),(.85,'#6fae8a',1),(1,'#d6e3a0',1)])+lin('w',[(0,'#2f7a70',1),(.35,'#0e3f4a',1),(1,'#051722',1)])+rad('m',[(0,'#f2ffd0',.95),(.3,'#c8f0a8',.35),(1,'#8fd0a0',0)])+lin('hd',[(0,'#1f8a83',1),(.55,'#125a60',1),(1,'#0a3440',1)])+rad('e',[(0,'#fff0a8',1),(.5,'#ffae38',1),(1,'#e3502a',1)])+rad('g',[(0,'#7dffd6',.6),(1,'#7dffd6',0)])+rad('l',[(0,'#ffe2a0',.95),(.35,'#ffae4d',.35),(1,'#ff8a3d',0)])
r=random.Random(12); b=f'<rect width="{W}" height="{H}" fill="url(#s)"/><circle cx="940" cy="130" r="230" fill="url(#m)"/><circle cx="940" cy="130" r="44" fill="#f6ffdc"/>'
for x,y,k,c in((180,96,1.5,'#1c5a62'),(1080,190,1.25,'#3b7f78'),(420,60,1,'#164a55'),(760,70,.9,'#256a6c')): b+=f'<g transform="translate({x} {y}) scale({k})" fill="{c}"><rect x="-110" y="-14" width="220" height="30" rx="15"/><circle cx="-46" cy="-16" r="30"/><circle cx="10" cy="-30" r="42"/><circle cx="58" cy="-12" r="27"/></g>'
b+=f'<path d="{smooth([(-20,320),(-20,262),(120,236),(260,276),(380,318)],k=.9)}" fill="#1f5c60"/><path d="{smooth([(860,320),(980,268),(1100,240),(1220,262),(1220,320)],k=.9)}" fill="#1f5c60"/>'
C,S,K='#16706f','#0b4450','#f2b7a8'
b+=arm([(470,330),(400,220),(300,150),(230,60),(300,24),(344,66),(318,92)],34,'#125c62','#093843',K,1)+arm([(730,330),(800,230),(880,190),(900,90),(836,60),(806,100),(834,122)],33,'#125c62','#093843',K,-1)
b+=f'<circle cx="600" cy="210" r="300" fill="url(#g)"/>'
hd=[(600,40),(700,66),(752,150),(748,240),(716,320),(600,350),(484,320),(452,240),(448,150),(500,66)]
b+=''.join(f'<path d="M{x-9} {y+44} L{x-5+q} {y-34} L{x+7+q} {y-30} L{x+11} {y+40} Z" fill="{c}"/>' for x,y,q,c in((512,54,-16,'#7a5238'),(556,30,-6,'#8d6244'),(604,20,2,'#7a5238'),(650,32,9,'#8d6244'),(692,60,18,'#7a5238')))
b+=f'<path d="{smooth(hd,k=1)}" fill="url(#hd)"/>'
for x,y,q in((540,96,15),(588,76,9),(640,92,18),(690,132,11),(504,144,10),(604,122,12),(668,168,8),(546,150,8)): b+=f'<ellipse cx="{x}" cy="{y}" rx="{q}" ry="{q*.8}" fill="#6fffd0" opacity=".75"/>'
for s in(-1,1):
    x,y=600+s*72,228
    b+=f'<ellipse cx="{x}" cy="{y}" rx="56" ry="52" fill="#062a35"/><ellipse cx="{x}" cy="{y}" rx="46" ry="43" fill="url(#e)"/><rect x="{x-31}" y="{y-7}" width="62" height="17" rx="8.500" fill="#07141c"/><circle cx="{x-16}" cy="{y-18}" r="9" fill="#fffbe8"/>'
    b+=f'<path d="{smooth([(x-s*58,y-6),(x-s*20,y-36),(x+s*40,y-58),(x+s*64,y-46),(x+s*48,y-78),(x-s*10,y-66),(x-s*62,y-30)],k=.9)}" fill="#0f5058"/>'
for i in range(7): x=528+i*24; b+=arm([(x,272),(x+(-6 if i%2 else 7),312),(x+(8 if i%2 else -8),356)],13,'#1a7a78' if i%2 else '#136468','#0b4450','#1a7a78')
sea=322
b+=f'<rect y="{sea}" width="{W}" height="{H-sea}" fill="url(#w)"/>'
for i in range(6): b+=f'<ellipse cx="600" cy="{sea+22+i*5}" rx="{190+i*62}" ry="{13+i*9}" fill="none" stroke="#c6f5dc" stroke-width="{3.4-i*.35:.1f}" stroke-dasharray="{140+i*40} {36+i*14}" stroke-dashoffset="{i*70}" opacity="{.7-i*.09:.2f}"/>'
for i in range(80):
    t=r.random(); ln=18+t*110; x=r.uniform(-20,W); g=math.exp(-((x-940)/(70+t*150))**2); b+=f'<rect x="{x:.0f}" y="{sea+6+t*(H-sea-10):.0f}" width="{ln:.0f}" height="{1.5+t*3.5:.1f}" rx="2" fill="{"#e2ffc0" if r.random()<g else "#3f9a90"}" opacity=".45"/>'
b+=arm([(318,452),(250,380),(140,330),(96,220),(160,160),(214,206),(180,240)],44,C,S,K,1)+arm([(892,452),(960,400),(1070,360),(1110,250),(1046,196),(994,240),(1030,270)],42,C,S,K,-1)
for x in(322,888): b+=f'<ellipse cx="{x}" cy="474" rx="92" ry="17" fill="#0a3743"/><ellipse cx="{x}" cy="472" rx="92" ry="15" fill="none" stroke="#c6f5dc" stroke-width="4" opacity=".7"/>'
bx,by=606,452
b+=f'<circle cx="{bx-74}" cy="{by-52}" r="110" fill="url(#l)"/><path d="M{bx-96} {by-18} Q{bx} {by+6} {bx+88} {by-14} L{bx+72} {by+20} Q{bx} {by+30} {bx-66} {by+20} Z" fill="#d8483f"/><path d="M{bx-96} {by-18} Q{bx} {by+6} {bx+88} {by-14} L{bx+85} {by-6} Q{bx} {by+14} {bx-92} {by-10} Z" fill="#ffe3b8"/>'
b+=f'<path d="M{bx-74} {by-12} V{by-42}" stroke="#2a1a33" stroke-width="4"/><rect x="{bx-82}" y="{by-60}" width="16" height="19" rx="3" fill="#ffdf8a"/><path d="M{bx-85} {by-60} h22 l-5 -8 h-12 Z" fill="#2a1a33"/>'
for ox,c1,c2 in((-14,'#ffc22e','#d9822b'),(40,'#4aa7d8','#2b6fa0')):
    x=bx+ox; b+=f'<path d="M{x-17} {by-2} Q{x-20} {by-32} {x-8} {by-42} H{x+8} Q{x+20} {by-30} {x+17} {by-2} Z" fill="{c1}"/><circle cx="{x}" cy="{by-50}" r="11" fill="#e59d72"/><path d="M{x-20} {by-54} Q{x} {by-62} {x+20} {by-54} Q{x+17} {by-48} {x} {by-54} Q{x-16} {by-48} {x-20} {by-54} Z M{x-12} {by-56} Q{x-11} {by-72} {x} {by-72} Q{x+11} {by-72} {x+12} {by-56} Z" fill="{c1}"/><path d="M{x+2} {by-72} Q{x+11} {by-72} {x+12} {by-56} L{x+5} {by-58} Z" fill="{c2}"/>'
b+=f'<path d="M{bx+52} {by-24} L{bx+104} {by-92}" stroke="#2a1a33" stroke-width="4" stroke-linecap="round"/><path d="M{bx+104} {by-92} Q{bx+90} {by-170} {bx+40} {by-190}" stroke="#fff" stroke-width="1.800" fill="none"/>'
save('week_2',W,H,b,W,d); grain('week_2',3)
