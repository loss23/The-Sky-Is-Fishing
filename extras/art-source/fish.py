from common import *
import re
src=pathlib.Path('/home/claude/sky/scripts/kit.gd').read_text()
blk=re.search(r'const FISH.*?\n\]\n',src,re.S)[0]
F=[]
for m in re.finditer(r'\["([^"]+)", (\d+), ([\d.]+), Color\(([^)]*)\), Color\(([^)]*)\), ([\d.]+), [\d.]+, [\d.]+, (\d)',blk):
    F.append((m[1],hexc([float(x) for x in m[4].split(',')]),hexc([float(x) for x in m[5].split(',')]),int(m[7])))
W,H=480,300
def eye(x,y,r=17,mood=''):
    s=f'<circle cx="{x}" cy="{y}" r="{r+3}" fill="#14142e"/><circle cx="{x}" cy="{y}" r="{r}" fill="#fff8e6"/><circle cx="{x-3}" cy="{y+1}" r="{r*.58:.1f}" fill="#14142e"/><circle cx="{x-r*.45:.1f}" cy="{y-r*.4:.1f}" r="{r*.24:.1f}" fill="#fff"/>'
    if mood=='grumpy': s+=f'<path d="M{x-r-9} {y-r+4} L{x+r+8} {y-r-9} L{x+r+6} {y-4} L{x-r-6} {y-2} Z" fill="{{lid}}"/>'
    if mood=='sleepy': s+=f'<path d="M{x-r-4} {y+1} A{r+4} {r+4} 0 0 1 {x+r+4} {y+1} Z" fill="{{lid}}"/>'
    return s
def fishy(i,name,c,st):
    # nose points left
    P={'Pond Minnow':(170,38),'Sunny Gill':(140,86),'Pinstripe Perch':(158,64),'Grumpy Bass':(168,74),'Ember Carp':(162,78),'Moon Koi':(172,64),'Fog Ghost':(165,58),'Blood Snapper':(158,84),'Glass Sturgeon':(190,48),'The Mayor':(165,82),'Lantern Trout':(172,58),'Frost Pike':(196,44),'Wreck Grouper':(160,92),'Berry Bream':(140,88),'Old Coin-Eye':(172,84),'Spring Salmon':(176,60),'Idol Fish':(148,88),'Pirate Perch':(158,72)}
    L,D=P[name]; cx,cy=225,158 if name!='The Mayor' else 172
    nose=cx-L; tail=cx+L*.72
    top=[(nose,cy+4),(nose+L*.22,cy-D*.55),(cx-L*.2,cy-D*.96),(cx+L*.25,cy-D*.74),(tail,cy-D*.2)]
    bot=[(tail,cy+D*.2),(cx+L*.25,cy+D*.68),(cx-L*.2,cy+D*.92),(nose+L*.22,cy+D*.6)]
    body=smooth(top+bot,k=.95)
    trim=mix(st,c,.25) if mix(st,c,.25)!=c else dark(c,.2)
    d=lin('b',[(0,dark(c,.22),1),(.42,c,1),(.75,light(c,.45),1),(1,light(c,.72),1)])+f'<clipPath id="k"><path d="{body}"/></clipPath>'+lin('f',[(0,light(trim,.12),1),(1,dark(trim,.28),1)])
    ink='#14142e'; s=''
    T=tail-6; tw=78; th=max(D*1.02,52)
    s+=f'<path d="{smooth([(T,cy),(T+tw*.6,cy-th*.75),(T+tw,cy-th),(T+tw*.72,cy),(T+tw,cy+th),(T+tw*.6,cy+th*.75)],k=.7)}" fill="url(#f)" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
    for q in(-.62,-.3,.3,.62): s+=f'<path d="M{T+16:.0f} {cy+q*14:.0f} L{T+tw*.74:.0f} {cy+q*th:.0f}" stroke="{dark(trim,.45)}" stroke-width="3.500" stroke-linecap="round"/>'
    # dorsal: spiky or soft
    y0=cy-D*.86
    if name in('Pinstripe Perch','Grumpy Bass','Blood Snapper','Wreck Grouper','Frost Pike'):
        x0=cx-L*.35 if name!='Frost Pike' else cx+L*.18; n=6; pts=f'M{x0} {y0+20}'
        for q in range(n): pts+=f' L{x0+q*24+10:.0f} {y0-36+abs(q-1.5)*7:.0f} L{x0+q*24+22:.0f} {y0-4+q*4:.0f}'
        s+=f'<path d="{pts} L{x0+n*24} {y0+34} Z" fill="url(#f)" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
    else:
        s+=f'<path d="{smooth([(cx-L*.4,y0+22),(cx-L*.18,y0-34),(cx+L*.14,y0-30),(cx+L*.42,y0+18),(cx,y0+34)],k=.8)}" fill="url(#f)" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
    s+=f'<path d="M{cx+L*.05:.0f} {cy+D*.66:.0f} L{cx+L*.3:.0f} {cy+D*.98+14:.0f} L{cx+L*.42:.0f} {cy+D*.4:.0f} Z" fill="url(#f)" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
    s+=f'<path d="{body}" fill="url(#b)" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/><g clip-path="url(#k)">'
    r=random.Random(i)
    if name in('Pinstripe Perch','Sunny Gill','Berry Bream','Idol Fish','Pirate Perch'):
        for q in range(5): x=cx-L*.28+q*L*.22; s+=f'<path d="M{x:.0f} {cy-D} q16 {D*.8:.0f} -4 {D*1.5:.0f} l{-17} 0 q18 {-D*.8:.0f} 2 {-D*1.5:.0f} Z" fill="{st}" opacity=".85"/>'
    elif name in('Ember Carp','Moon Koi'):
        for (x,y,a,bb) in((cx-L*.42,cy-D*.6,48,36),(cx+4,cy-D*.45,58,44),(cx+L*.42,cy-D*.1,40,38),(cx-L*.1,cy+D*.4,28,18)): s+=f'<path d="{smooth([(x+a*math.cos(t)*r.uniform(.75,1.15),y+bb*math.sin(t)*r.uniform(.75,1.15)) for t in [k*math.tau/9 for k in range(9)]],k=.95)}" fill="{st}"/>'
    elif name in('Spring Salmon','Lantern Trout','Grumpy Bass','Wreck Grouper','Blood Snapper','Frost Pike'):
        for q in range(34): x=r.uniform(cx-L*.3,tail); y=cy-D*.75+r.random()**1.4*D*1.1; s+=f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r.uniform(3,8):.1f}" fill="{st}" opacity=".8"/>'
    elif name=='Glass Sturgeon':
        s+=f'<path d="M{cx-L*.4} {cy} L{tail} {cy}" stroke="#fff" stroke-width="6" opacity=".8"/>'
        for q in range(9): x=cx-L*.3+q*26; s+=f'<path d="M{x} {cy-D*.6:.0f} Q{x+16} {cy} {x} {cy+D*.6:.0f}" stroke="#fff" stroke-width="4" fill="none" opacity=".7"/>'
    elif name=='Fog Ghost':
        for q in range(3): s+=f'<path d="M{cx-L*.35} {cy-D*.4+q*26:.0f} q40 -18 80 0 t80 0 t80 0" stroke="#fff" stroke-width="9" fill="none" opacity=".6" stroke-linecap="round"/>'
    else:
        s+=f'<path d="M{nose} {cy-D*.05:.0f} Q{cx} {cy-D*.35:.0f} {tail} {cy}" stroke="{st}" stroke-width="{D*.2:.0f}" fill="none" opacity=".75"/>'
    # scales
    if name not in('Glass Sturgeon','Fog Ghost'):
        for a in range(9):
            for q in range(6):
                x=cx-L*.18+a*22+(q%2)*11; y=cy-D*.55+q*D*.24
                s+=f'<path d="M{x:.0f} {y:.0f} a10 10 0 0 1 0 17" stroke="{ink}" stroke-width="2.500" fill="none" opacity=".16"/>'
    s+=f'<path d="{smooth([(nose+12,cy-D*.2),(cx-L*.3,cy-D*.78),(cx+L*.3,cy-D*.55),(cx-L*.2,cy-D*.62)],k=.8)}" fill="#fff" opacity=".28"/></g><path d="{body}" fill="none" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/>'
    gx=cx-L*.36
    s+=f'<path d="M{gx:.0f} {cy-D*.52:.0f} Q{gx+26:.0f} {cy} {gx-2:.0f} {cy+D*.55:.0f}" stroke="{ink}" stroke-width="5" fill="none" stroke-linecap="round" opacity=".75"/>'
    s+=f'<path d="{smooth([(gx+30,cy+D*.14),(gx+84,cy+D*.06),(gx+92,cy+D*.42),(gx+44,cy+D*.44)],k=.8)}" fill="url(#f)" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/>'
    ex=nose+L*.33; ey=cy-D*.2; er=max(13,min(21,D*.24))
    mood='grumpy' if name in('Grumpy Bass','Wreck Grouper','Blood Snapper') else 'sleepy' if name in('Moon Koi','The Mayor','Fog Ghost') else ''
    if name=='Old Coin-Eye':
        s+=f'<circle cx="{ex}" cy="{ey}" r="30" fill="{ink}"/><circle cx="{ex}" cy="{ey}" r="26" fill="#ffcf4a"/><circle cx="{ex}" cy="{ey}" r="18" fill="none" stroke="#b9791e" stroke-width="4"/><circle cx="{ex}" cy="{ey}" r="8" fill="#14142e"/><path d="M{ex-16} {ey-16} a22 22 0 0 1 14 -7" stroke="#fff6d0" stroke-width="5" fill="none" stroke-linecap="round"/>'
    elif name=='Pirate Perch':
        s+=f'<path d="M{nose+20:.0f} {cy-D*.62:.0f} L{gx+30:.0f} {cy+D*.1:.0f}" stroke="{ink}" stroke-width="7"/><path d="M{ex-22} {ey-14} Q{ex} {ey-22} {ex+22} {ey-10} Q{ex+18} {ey+22} {ex} {ey+22} Q{ex-20} {ey+20} {ex-22} {ey-14} Z" fill="{ink}"/><path d="{smooth([(nose+34,cy-D*.62),(cx-L*.3,cy-D*1.12),(cx+4,cy-D*1.02),(cx+20,cy-D*.78),(cx-L*.34,cy-D*.72)],k=.8)}" fill="#e0524a" stroke="{ink}" stroke-width="7"/><circle cx="{cx-L*.3:.0f}" cy="{cy-D*.9:.0f}" r="6" fill="#fff"/><circle cx="{cx-L*.06:.0f}" cy="{cy-D*.9:.0f}" r="6" fill="#fff"/>'
    elif name=='Idol Fish':
        s+=f'<circle cx="{ex}" cy="{ey}" r="27" fill="{ink}"/><circle cx="{ex}" cy="{ey}" r="22" fill="#ffcf4a"/><path d="M{ex-13} {ey} h26" stroke="{ink}" stroke-width="7" stroke-linecap="round"/><path d="M{cx-L*.5:.0f} {cy-D*.78:.0f} l10 -34 l18 20 l16 -30 l16 30 l20 -18 l4 36 Z" fill="#ffcf4a" stroke="{ink}" stroke-width="7" stroke-linejoin="round"/>'
    else: s+=eye(round(ex),round(ey),round(er),mood).replace('{lid}',dark(c,.2))
    # mouth
    if mood=='grumpy': s+=f'<path d="M{nose+4:.0f} {cy+D*.3:.0f} Q{nose+L*.16:.0f} {cy+D*.1:.0f} {nose+L*.27:.0f} {cy+D*.34:.0f}" stroke="{ink}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    elif name=='Frost Pike': s+=f'<path d="M{nose+2:.0f} {cy+8} L{nose+L*.3:.0f} {cy+14}" stroke="{ink}" stroke-width="6" stroke-linecap="round"/>'+''.join(f'<path d="M{nose+10+q*13:.0f} {cy+9+q*1.5:.0f} l5 10 l5 -9 Z" fill="#fff" stroke="{ink}" stroke-width="2"/>' for q in range(4))
    else: s+=f'<path d="M{nose+5:.0f} {cy+D*.12:.0f} Q{nose+L*.12:.0f} {cy+D*.34:.0f} {nose+L*.24:.0f} {cy+D*.2:.0f}" stroke="{ink}" stroke-width="6" fill="none" stroke-linecap="round"/>'
    if name in('Ember Carp','Glass Sturgeon','Moon Koi'):
        for q in(0,16): s+=f'<path d="M{nose+18+q} {cy+D*.32:.0f} q-10 18 -2 32" stroke="{ink}" stroke-width="5" fill="none" stroke-linecap="round"/>'
    if name=='The Mayor':
        hx,hy=cx-L*.36,cy-D*.8
        s+=f'<g transform="translate({hx:.0f} {hy:.0f}) rotate(-14)"><path d="M-34 2 L-30 -62 Q0 -72 30 -62 L34 2 Z" fill="#1c1c3a" stroke="{ink}" stroke-width="6"/><path d="M-33 -6 L-32 -22 Q0 -14 32 -22 L33 -6 Z" fill="#d8483f"/><path d="M-54 6 Q0 -10 54 6 Q50 18 0 12 Q-50 18 -54 6 Z" fill="#1c1c3a" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/></g>'
        s+=f'<path d="M{nose+12:.0f} {cy+D*.06:.0f} q22 -14 34 2 q14 -14 34 4 q-22 12 -34 2 q-16 12 -34 -8" fill="#fff1d6" stroke="{ink}" stroke-width="4"/>'
    if name=='Lantern Trout': s=f'<circle cx="{cx}" cy="{cy}" r="142" fill="url(#g)"/>'+s; d+=rad('g',[(0,'#ffd36b',.55),(1,'#ffd36b',0)])
    if name in('Fog Ghost','Glass Sturgeon'): s=f'<g opacity=".93">{s}</g>'
    return s,d
def eel(name,c,st):
    ink='#14142e'; path='M112 132 C160 60 214 70 226 142 C238 216 306 230 330 166 C346 122 384 116 418 142'
    s=f'<path d="M150 88 C190 46 238 74 246 138 C256 196 296 206 312 160 C330 100 384 92 424 136" stroke="{ink}" stroke-width="22" fill="none" stroke-linecap="round"/><path d="M150 88 C190 46 238 74 246 138 C256 196 296 206 312 160 C330 100 384 92 424 136" stroke="{st}" stroke-width="10" fill="none" stroke-linecap="round"/>'
    s+=f'<path d="{path}" stroke="{ink}" stroke-width="64" fill="none" stroke-linecap="round"/><path d="{path}" stroke="{c}" stroke-width="49" fill="none" stroke-linecap="round"/><path d="{path}" stroke="{light(c,.45)}" stroke-width="16" fill="none" stroke-linecap="round" transform="translate(0 13)"/>'
    s+=f'<path d="{path}" stroke="{st}" stroke-width="47" fill="none" stroke-dasharray="11 25" stroke-dashoffset="-66" opacity=".8"/>'
    s+=f'<ellipse cx="112" cy="138" rx="50" ry="42" transform="rotate(-14 112 138)" fill="{c}" stroke="{ink}" stroke-width="8"/><ellipse cx="106" cy="160" rx="32" ry="14" fill="{light(c,.45)}" opacity=".6"/><path d="M72 154 Q100 174 130 156" stroke="{ink}" stroke-width="6" fill="none" stroke-linecap="round"/>'+eye(106,126,15)
    if name=='Volt Eel':
        for x,y,a in((196,46,10),(286,252,-20),(384,78,20),(60,70,-10)): s+=f'<path transform="translate({x} {y}) rotate({a})" d="M4 -24 L-12 4 L0 4 L-6 26 L14 -4 L2 -4 Z" fill="#fff27a" stroke="{ink}" stroke-width="5" stroke-linejoin="round"/>'
    if name=='Trench Lurker':
        s+=f'<path d="M112 100 C110 50 70 40 48 62" stroke="{ink}" stroke-width="8" fill="none"/><circle cx="46" cy="70" r="40" fill="url(#g)"/><circle cx="46" cy="70" r="11" fill="#c8fff2" stroke="{ink}" stroke-width="4"/>'+''.join(f'<path d="M{78+q*14} {157+[2,7,8,3][q]} l5 13 l6 -12 Z" fill="#fff" stroke="{ink}" stroke-width="2.500"/>' for q in range(4))
    return s,rad('g',[(0,'#6dffe0',.95),(1,'#6dffe0',0)])
def ray(name,c,st):
    ink='#14142e'; body=smooth([(240,44),(292,84),(424,150),(330,182),(262,226),(240,232),(218,226),(150,182),(56,150),(188,84)],k=.8)
    s=f'<path d="M240 214 C244 250 262 262 296 280" stroke="{ink}" stroke-width="17" fill="none" stroke-linecap="round"/><path d="M240 214 C244 250 262 262 294 279" stroke="{dark(c,.15)}" stroke-width="7" fill="none" stroke-linecap="round"/><path d="{body}" fill="url(#b)" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/><g clip-path="url(#k)">'
    r=random.Random(4)
    if name=='Disco Ray':
        cols=[st,'#ffe27a','#ffffff','#ff8ad0','#8f7bff']
        for a in range(17):
            for q in range(10): s+=f'<rect x="{60+a*22}" y="{52+q*19}" width="18" height="15" rx="3" fill="{r.choice(cols)}" opacity="{r.uniform(.15,.75):.2f}"/>'
    else:
        for q in range(26): s+=f'<circle cx="{r.uniform(90,390):.0f}" cy="{r.uniform(90,200):.0f}" r="{r.uniform(5,12):.0f}" fill="{st}" opacity=".7"/>'
    s+=f'<path d="{smooth([(240,54),(280,92),(262,190),(240,214),(218,190),(200,92)],k=.9)}" fill="{light(c,.35)}" opacity=".6"/></g><path d="{body}" fill="none" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/>'
    s+=eye(216,96,13)+eye(264,96,13)+f'<path d="M226 124 Q240 134 254 124" stroke="{ink}" stroke-width="5" fill="none" stroke-linecap="round"/>'
    return s,lin('b',[(0,light(c,.2),1),(1,dark(c,.2),1)])+f'<clipPath id="k"><path d="{body}"/></clipPath>'
def puffer(c,st):
    ink='#14142e'; s=''; cx,cy,R=230,168,92
    for q in range(20):
        a=q*math.tau/20+.1; x,y=cx+math.cos(a)*R*1.06,cy+math.sin(a)*R*.98; X,Y=cx+math.cos(a)*(R+32),cy+math.sin(a)*(R+28); px,py=-math.sin(a)*12,math.cos(a)*12
        s+=f'<path d="M{x+px:.0f} {y+py:.0f} L{X:.0f} {Y:.0f} L{x-px:.0f} {y-py:.0f} Z" fill="{light(c,.3)}" stroke="{ink}" stroke-width="6" stroke-linejoin="round"/>'
    s+=f'<path d="{smooth([(318,168),(384,120),(402,140),(376,170),(402,200),(384,218)],k=.7)}" fill="{st}" stroke="{ink}" stroke-width="7"/><path d="M236 78 C240 44 270 34 292 50" stroke="{ink}" stroke-width="13" fill="none" stroke-linecap="round"/><path d="M236 78 C240 44 270 34 292 50" stroke="#ead9b0" stroke-width="6" fill="none" stroke-linecap="round"/><circle cx="298" cy="52" r="44" fill="url(#g)"/>'
    s+='<path d="M298 28 l6 14 l15 -5 l-7 14 l14 8 l-15 4 l1 16 l-12 -11 l-12 10 l3 -16 l-15 -4 l14 -8 l-6 -14 l13 6 Z" fill="#fff3a0" stroke="#ff7a2f" stroke-width="4" stroke-linejoin="round"/>'
    s+=f'<ellipse cx="{cx}" cy="{cy}" rx="{R+8}" ry="{R}" fill="url(#b)" stroke="{ink}" stroke-width="8"/><path d="M{cx-60} {cy-52} Q{cx-10} {cy-88} {cx+44} {cy-64}" stroke="#fff" stroke-width="12" opacity=".35" fill="none" stroke-linecap="round"/>'
    for x,y,r in((262,120,13),(292,150,10),(250,206,9),(300,196,12),(214,112,9)): s+=f'<circle cx="{x}" cy="{y}" r="{r}" fill="{st}" opacity=".6"/>'
    s+=eye(164,146,21)+eye(224,146,21)+f'<ellipse cx="190" cy="196" rx="17" ry="13" fill="#5a1020" stroke="{ink}" stroke-width="6"/><path d="{smooth([(282,164),(318,158),(312,196),(284,190)],k=.8)}" fill="{st}" stroke="{ink}" stroke-width="6"/>'
    return s,lin('b',[(0,c,1),(.6,light(c,.15),1),(1,light(c,.75),1)])+rad('g',[(0,'#ffd36b',.95),(1,'#ff8a3d',0)])
def boot(c,st):
    ink='#14142e'; c='#8a5a3c'
    s=f'<path d="M168 40 L262 40 Q268 110 262 158 Q318 172 350 200 Q364 214 360 240 L166 240 Q156 130 168 40 Z" fill="url(#b)" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/><path d="M160 236 H364 V262 H160 Z" fill="#3b2430" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/><path d="M160 34 H270 V66 H160 Z" fill="{light(c,.2)}" stroke="{ink}" stroke-width="8" stroke-linejoin="round"/>'
    for q in range(4): s+=f'<path d="M226 {92+q*24} L268 {84+q*24}" stroke="{ink}" stroke-width="10" stroke-linecap="round"/><path d="M226 {92+q*24} L268 {84+q*24}" stroke="#ffe3b8" stroke-width="4" stroke-linecap="round"/>'
    s+=f'<path d="M330 236 Q300 206 268 204" stroke="{ink}" stroke-width="5" fill="none"/><path d="M150 52 q-36 20 -30 64 q4 34 -18 52" stroke="{ink}" stroke-width="15" fill="none" stroke-linecap="round"/><path d="M150 52 q-36 20 -30 64 q4 34 -18 52" stroke="#4fae6a" stroke-width="7" fill="none" stroke-linecap="round"/>'
    for x,y,r in((390,190,9),(406,160,6),(388,136,5)): s+=f'<circle cx="{x}" cy="{y}" r="{r}" fill="#9fe6ff" stroke="{ink}" stroke-width="4"/>'
    return s,lin('b',[(0,light(c,.1),1),(1,dark(c,.3),1)])
if __name__=='__main__':
    for i,(n,c,st,sh) in enumerate(F):
        s,d=[lambda:fishy(i,n,c,st),lambda:boot(c,st),lambda:puffer(c,st),lambda:eel(n,c,st),lambda:ray(n,c,st)][sh]()
        save(f'fish_{i}',W,H,s,360,d)
    from PIL import Image,ImageDraw,ImageFont
    sheet=Image.new('RGB',(6*300,5*220),'#22315a'); dr=ImageDraw.Draw(sheet)
    for i,f in enumerate(F):
        im=Image.open(OUT/f'fish_{i}.png').resize((280,175)); x,y=i%6*300+10,i//6*220+8; sheet.paste(im,(x,y),im); dr.text((x+90,y+180),f[0],fill='#fff')
    sheet.save('fish_sheet.png'); print(len(F))
