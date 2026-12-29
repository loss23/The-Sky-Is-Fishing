from common import *
W,H=1920,1080
def cloud(cx,cy,w,h,seed,fill,extra=''):
    r=random.Random(seed); s=f'<g fill="{fill}" {extra}><rect x="{cx-w/2:.0f}" y="{cy-h*.12:.0f}" width="{w}" height="{h*.42:.0f}" rx="{h*.21:.0f}"/>'
    n=max(5,int(w/95))
    for i in range(n):
        t=(i+.5)/n; rr=h*(.24+.34*math.sin(math.pi*t)**.8)*r.uniform(.8,1.15)
        s+=f'<circle cx="{cx-w/2+w*t:.0f}" cy="{cy-rr*.32:.0f}" r="{rr:.0f}"/>'
    return s+'</g>'
def scene(logo=False):
    d=lin('sky',[(0,'#121238',1),(.3,'#3a2358',1),(.55,'#9a3b62',1),(.8,'#ee7a55',1),(1,'#ffc477',1)])
    d+=lin('sea',[(0,'#d9694f',1),(.12,'#7b3560',1),(.42,'#26224f',1),(1,'#0b1230',1)])
    d+=lin('beast',[(0,'#1b1740',1),(.6,'#2c1f55',1),(1,'#5b2c62',1)])
    d+=lin('gum',[(0,'#4a0f2c',1),(1,'#c23a4a',1)])
    d+=rad('eye',[(0,'#fff3b0',1),(.45,'#ffc53d',1),(1,'#e8622c',1)],cx='.45',cy='.6',r='.65')
    d+=rad('bulb',[(0,'#f4fff8',1),(.35,'#8dffe2',1),(1,'#2fd3b7',1)])
    d+=rad('teal',[(0,'#6dffe0',.75),(.4,'#38d8c0',.22),(1,'#38d8c0',0)])
    d+=rad('warm',[(0,'#ffe2a0',.95),(.3,'#ffae4d',.35),(1,'#ff8a3d',0)])
    d+=rad('sun',[(0,'#fff0c0',1),(.25,'#ffd489',.7),(1,'#ff9a5c',0)])
    d+=lin('c1',[(0,'#f39a78',1),(1,'#8d3c68',1)])+lin('c2',[(0,'#c65a6c',1),(1,'#4c2660',1)])+lin('c3',[(0,'#6b3268',1),(1,'#241b4a',1)])+lin('c0',[(0,'#ffd9a6',1),(1,'#d56a62',1)])
    d+=lin('beam',[(0,'#ffe7a8',0),(1,'#ffe7a8',.55)],1,0)
    b=f'<rect width="{W}" height="{H}" fill="url(#sky)"/>'
    r=random.Random(5)
    for i in range(150):
        y=r.random()**1.6*430; b+=f'<circle cx="{r.random()*W:.0f}" cy="{y:.0f}" r="{r.choice([.9,1.2,1.2,1.9])}" fill="#fff1d6" opacity="{(1-y/470)*r.uniform(.4,1):.2f}"/>'
    b+=f'<circle cx="1290" cy="690" r="420" fill="url(#sun)"/><circle cx="1290" cy="694" r="74" fill="#fff0c4"/>'
    # back clouds
    b+=cloud(1560,250,820,190,2,'url(#c3)')+cloud(130,330,700,210,4,'url(#c3)')+cloud(1620,470,760,120,9,'url(#c2)')
    # ---- the beast
    cx,cy=640,318
    fin=lambda s: smooth([(cx+s*300,cy-30),(cx+s*470,cy-190),(cx+s*510,cy-90),(cx+s*590,cy-60),(cx+s*540,cy+20),(cx+s*580,cy+100),(cx+s*330,cy+110)])
    for s in(-1,1):
        b+=f'<path d="{fin(s)}" fill="#3a2560"/>'
        for a in (-150,-70,20): b+=f'<path d="M{cx+s*330} {cy+30} L{cx+s*520} {cy+a}" stroke="#1b1740" stroke-width="7" opacity=".6" stroke-linecap="round"/>'
    body=[(cx,cy-300),(cx+190,cy-262),(cx+330,cy-130),(cx+392,cy+40),(cx+360,cy+210),(cx+210,cy+318),(cx,cy+345),(cx-210,cy+318),(cx-360,cy+210),(cx-392,cy+40),(cx-330,cy-130),(cx-190,cy-262)]
    b+=f'<path d="{smooth(body,k=1)}" fill="url(#beast)"/>'
    b+=f'<path d="M{cx-30} {cy-300} L{cx+4} {cy-348} L{cx+32} {cy-296} L{cx+76} {cy-332} L{cx+92} {cy-284} Z" fill="#3a2560"/>'
    for i in range(46):
        a=r.random()*math.tau; q=r.uniform(.35,.92); x=cx+math.cos(a)*q*360; y=cy-30+math.sin(a)*q*270
        if y<cy+20: b+=f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r.uniform(4,13):.0f}" fill="#4b3478" opacity=".55"/>'
    # mouth
    top=[(cx-322,cy+92),(cx-190,cy+52),(cx,cy+38),(cx+190,cy+52),(cx+322,cy+92)]
    low=[(cx+300,cy+190),(cx+170,cy+268),(cx,cy+288),(cx-170,cy+268),(cx-300,cy+190)]
    b+=f'<path d="{smooth(top+low,k=.95)}" fill="#1a0820"/><path d="{smooth([(cx-215,cy+232),(cx-90,cy+176),(cx+20,cy+190),(cx+110,cy+172),(cx+215,cy+232),(cx,cy+284)],k=.9)}" fill="url(#gum)"/>'
    def edge(t,arr): 
        i=min(int(t*4),3); f=t*4-i; return arr[i][0]+(arr[i+1][0]-arr[i][0])*f, arr[i][1]+(arr[i+1][1]-arr[i][1])*f
    lr=low[::-1]
    for i in range(12):
        t=.05+.9*i/11; x,y=edge(t,lr); h=[96,62,118,70][i%4]*(.65+.45*math.sin(math.pi*t)); w=20
        b+=f'<path d="M{x-w:.0f} {y+16:.0f} Q{x-w*.5:.0f} {y-h*.5:.0f} {x+3:.0f} {y-h:.0f} Q{x+w*.8:.0f} {y-h*.4:.0f} {x+w:.0f} {y+16:.0f} Z" fill="#fff0cf"/><path d="M{x+4:.0f} {y-h:.0f} Q{x+w*.8:.0f} {y-h*.4:.0f} {x+w:.0f} {y+16:.0f} L{x+6:.0f} {y+16:.0f} Z" fill="#e0a07c" opacity=".7"/>'
    for i in range(11):
        t=.07+.86*i/10; x,y=edge(t,top); h=[64,92,56][i%3]*(.6+.5*math.sin(math.pi*t)); w=16
        b+=f'<path d="M{x-w:.0f} {y+2:.0f} Q{x-w*.6:.0f} {y+h*.5:.0f} {x:.0f} {y+h:.0f} Q{x+w*.7:.0f} {y+h*.4:.0f} {x+w:.0f} {y+2:.0f} Z" fill="#ffe7bd"/>'
    b+=f'<path d="{smooth([(cx-345,cy+100),(cx-190,cy+34),(cx,cy+16),(cx+190,cy+34),(cx+345,cy+100),(cx+190,cy+66),(cx,cy+52),(cx-190,cy+66)],k=.9)}" fill="#41296a"/>'
    b+=f'<path d="{smooth([(cx-330,cy+180),(cx-180,cy+262),(cx,cy+283),(cx+180,cy+262),(cx+330,cy+180),(cx+205,cy+322),(cx,cy+350),(cx-205,cy+322)],k=.9)}" fill="#432a68"/>'
    # eyes, looking down at the boat
    for s in(-1,1):
        ex,ey=cx+s*198,cy-72
        b+=f'<circle cx="{ex}" cy="{ey}" r="96" fill="#140f30"/><circle cx="{ex}" cy="{ey}" r="82" fill="url(#eye)"/><ellipse cx="{ex-s*12}" cy="{ey+30}" rx="25" ry="42" fill="#160a22"/><circle cx="{ex-26}" cy="{ey-26}" r="15" fill="#fffbe8"/><circle cx="{ex+22}" cy="{ey+4}" r="6" fill="#fffbe8" opacity=".8"/>'
        b+=f'<path d="{smooth([(ex-s*112,ey-28),(ex-s*40,ey-74),(ex+s*50,ey-104),(ex+s*112,ey-70),(ex+s*104,ey-116),(ex,ey-134),(ex-s*104,ey-84)],k=.9)}" fill="#2a1d55"/>'
    # lamp on its stalk
    b+=f'<path d="M{cx-6} {cy-150} C{cx+10} {cy-330} {cx+270} {cy-350} {cx+344} {cy-196} C{cx+358} {cy-164} {cx+356} {cy-150} {cx+352} {cy-130}" fill="none" stroke="#2a1d55" stroke-width="17" stroke-linecap="round"/><path d="M{cx-4} {cy-160} C{cx+16} {cy-322} {cx+262} {cy-342} {cx+338} {cy-196}" fill="none" stroke="#59408c" stroke-width="5" stroke-linecap="round"/>'
    b+=f'<circle cx="{cx+352}" cy="{cy-98}" r="230" fill="url(#teal)"/><circle cx="{cx+352}" cy="{cy-98}" r="34" fill="url(#bulb)"/>'
    # clouds it leans out of
    b+=cloud(250,610,760,190,11,'url(#c2)')+cloud(1010,600,720,170,13,'url(#c2)')+cloud(620,668,900,130,17,'url(#c1)')+cloud(90,690,520,120,19,'url(#c1)')
    # hills and lighthouse
    sea=770
    b+=f'<path d="{smooth([(0,sea+6),(0,sea-50),(130,sea-86),(270,sea-40),(420,sea-66),(600,sea-18),(760,sea+6)],k=.9)}" fill="#5a2a5c"/><path d="{smooth([(1380,sea+6),(1480,sea-48),(1600,sea-90),(1730,sea-60),(1920,sea-112),(1925,sea+6)],k=.9)}" fill="#4b2457"/>'
    b+=f'<g><path d="M1590 {sea-84} L1598 {sea-196} L1622 {sea-196} L1630 {sea-84} Z" fill="#ffe9cc"/><path d="M1593 {sea-126} L1595.500 {sea-160} L1624.500 {sea-160} L1627 {sea-126} Z" fill="#d8483f"/><rect x="1594" y="{sea-218}" width="32" height="22" fill="#ffd36b"/><path d="M1588 {sea-218} L1610 {sea-242} L1632 {sea-218} Z" fill="#d8483f"/><path d="M1610 {sea-207} L1100 {sea-330} L1100 {sea-262} Z" fill="url(#beam)"/></g>'
    # sea
    b+=f'<rect y="{sea}" width="{W}" height="{H-sea}" fill="url(#sea)"/>'
    for i in range(120):
        t=r.random()**1.5; y=sea+4+t*(H-sea-10); ln=(14+t*150)*r.uniform(.5,1.2); near=math.exp(-((0-0))); x=r.random()*W
        sun=math.exp(-((x-1290)/(90+t*260))**2); col='#ffd992' if r.random()<sun else r.choice(['#c9576a','#5b3a7c','#3d3a78'])
        b+=f'<rect x="{x-ln/2:.0f}" y="{y:.0f}" width="{ln:.0f}" height="{1.6+t*4:.1f}" rx="{1+t*2:.1f}" fill="{col}" opacity="{.75 if col=="#ffd992" else .45}"/>'
    # hook and its bait, right behind the angler
    hx=770
    b+=f'<path d="M{hx} 330 L{hx} 688" stroke="#fff1d6" stroke-width="2.600" opacity=".9"/><circle cx="{hx}" cy="722" r="95" fill="url(#warm)" opacity=".7"/>'
    b+=f'<circle cx="{hx}" cy="722" r="25" fill="none" stroke="#c98243" stroke-width="22"/><circle cx="{hx}" cy="720" r="25" fill="none" stroke="#ff86a8" stroke-width="15"/>'
    for a in range(9): b+=f'<rect x="-1.500" y="-5" width="3.500" height="9" rx="1.500" transform="translate({hx+25*math.cos(a*.7):.1f} {720+25*math.sin(a*.7):.1f}) rotate({a*57})" fill="{["#fff3a0","#8ff0e0","#ffffff"][a%3]}"/>'
    b+=f'<path d="M{hx} 684 L{hx} 752 A15 15 0 0 1 {hx-30} 752 L{hx-30} 742 l-7 10" fill="none" stroke="#e8eefc" stroke-width="5.500" stroke-linecap="round" stroke-linejoin="round"/>'
    # boat, lantern, angler (back to the beast)
    bx,by=520,850
    b+=f'<ellipse cx="{bx}" cy="{by+34}" rx="250" ry="20" fill="#0b1230" opacity=".55"/><circle cx="{bx-196}" cy="{by-112}" r="200" fill="url(#warm)" opacity=".85"/>'
    b+=f'<path d="M{bx-230} {by-44} Q{bx} {by+6} {bx+190} {by-34} L{bx+158} {by+34} Q{bx-20} {by+52} {bx-150} {by+36} Q{bx-206} {by+8} {bx-230} {by-44} Z" fill="#1f5f6b"/><path d="M{bx-230} {by-44} Q{bx} {by+6} {bx+190} {by-34} L{bx+186} {by-20} Q{bx} {by+22} {bx-222} {by-28} Z" fill="#ffe3b8"/><path d="M{bx-196} {by+6} Q{bx} {by+44} {bx+170} {by+12} L{bx+158} {by+34} Q{bx-20} {by+52} {bx-150} {by+36} Z" fill="#123f52"/>'
    b+=f'<path d="M{bx-196} {by-34} L{bx-196} {by-104}" stroke="#2a1a33" stroke-width="7"/><rect x="{bx-211}" y="{by-138}" width="30" height="36" rx="6" fill="#ffdf8a"/><path d="M{bx-216} {by-138} h40 l-9 -13 h-22 Z M{bx-214} {by-102} h36 v7 h-36 Z" fill="#2a1a33"/>'
    ax,ay=bx+40,by-30
    b+=f'<path d="M{ax-46} {ay+14} Q{ax-54} {ay-66} {ax-22} {ay-98} L{ax+24} {ay-98} Q{ax+54} {ay-62} {ax+48} {ay+14} Z" fill="#ffc22e"/><path d="M{ax+24} {ay-98} Q{ax+54} {ay-62} {ax+48} {ay+14} L{ax+14} {ay+14} Q{ax+28} {ay-50} {ax+6} {ay-98} Z" fill="#d9822b"/>'
    b+=f'<circle cx="{ax-2}" cy="{ay-120}" r="29" fill="#f6b98d"/><circle cx="{ax-29}" cy="{ay-117}" r="7" fill="#ea9c74"/><circle cx="{ax-15}" cy="{ay-124}" r="3.600" fill="#1a1030"/><path d="M{ax-20} {ay-107} q7 6 14 2" stroke="#8a3d3d" stroke-width="3" fill="none" stroke-linecap="round"/>'
    b+=f'<path d="M{ax-54} {ay-132} Q{ax-6} {ay-146} {ax+52} {ay-122} Q{ax+46} {ay-108} {ax+30} {ay-116} Q{ax-10} {ay-134} {ax-54} {ay-124} Z" fill="#ffcf4a"/><path d="M{ax-32} {ay-136} Q{ax-28} {ay-174} {ax+2} {ay-174} Q{ax+32} {ay-172} {ax+32} {ay-128} Q{ax} {ay-142} {ax-32} {ay-136} Z" fill="#ffc22e"/><path d="M{ax+2} {ay-174} Q{ax+32} {ay-172} {ax+32} {ay-128} L{ax+14} {ay-133} Q{ax+18} {ay-160} {ax+2} {ay-174} Z" fill="#d9822b"/>'
    b+=f'<path d="M{ax-20} {ay-72} Q{ax-54} {ay-48} {ax-82} {ay-60}" stroke="#f0ae22" stroke-width="22" fill="none" stroke-linecap="round"/><circle cx="{ax-86}" cy="{ay-62}" r="11" fill="#f6b98d"/>'
    b+=f'<path d="M{ax-70} {ay-50} L{ax-300} {ay-232}" stroke="#2a1a33" stroke-width="6" stroke-linecap="round"/><path d="M{ax-300} {ay-232} Q{ax-376} {ay-80} {ax-400} {ay+40}" stroke="#fff1d6" stroke-width="2" fill="none"/>'
    fx,fy=ax-400,ay+44
    b+=f'<ellipse cx="{fx}" cy="{fy+6}" rx="46" ry="8" fill="none" stroke="#ffd992" stroke-width="2.500" opacity=".8"/><ellipse cx="{fx}" cy="{fy+6}" rx="24" ry="4" fill="none" stroke="#ffd992" stroke-width="2" opacity=".8"/><circle cx="{fx}" cy="{fy}" r="9" fill="#ff4b3a"/><path d="M{fx-9} {fy} a9 9 0 0 0 18 0 Z" fill="#fff"/>'
    for i in range(7): b+=f'<rect x="{bx-250+i*22+r.randint(-10,10)}" y="{by+52+i*9}" width="{170-i*16}" height="4" rx="2" fill="#ffbf66" opacity="{.6-i*.07:.2f}"/>'
    if logo: b+=LOGO
    return b,d
LOGO=''
def logo_svg(x,y,s=1):
    f='font-family="Anton" text-anchor="start"'
    o=f'<g transform="translate({x} {y}) scale({s})">'
    for dx,dy,col,st in ((7,9,'#0b1230','stroke="#0b1230" stroke-width="22" stroke-linejoin="round"'),(0,0,'#0b1230','stroke="#0b1230" stroke-width="16" stroke-linejoin="round"'),(0,0,None,'')):
        a=col or '#fff1d6'; c=col or 'url(#lg)'
        o+=f'<g transform="translate({dx} {dy})" {st}><text {f} x="0" y="86" font-size="86" letter-spacing="3" fill="{a}">THE SKY IS</text><text {f} x="0" y="236" font-size="158" letter-spacing="4" fill="{c}">FISHING</text></g>'
    # a hook hangs beside the short line
    o+='<path d="M452 -60 L452 58 A20 20 0 0 1 412 58 L412 46 l-9 13" fill="none" stroke="#0b1230" stroke-width="20" stroke-linecap="round" stroke-linejoin="round"/><path d="M452 -60 L452 58 A20 20 0 0 1 412 58 L412 46 l-9 13" fill="none" stroke="#eef3ff" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>'
    return o+'</g>'
LG=lin('lg',[(0,'#ffe08a',1),(.5,'#ffa63f',1),(1,'#ff5f4a',1)])
if __name__=='__main__':
    b,d=scene(); save('title',W,H,b,W,d); grain('title',4)
    save('logo',560,330,logo_svg(24,76),1120,LG)
    save('splash',W,H,b+logo_svg(1120,240,1.18),W,d+LG); grain('splash',4)
