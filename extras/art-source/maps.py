from common import *
W,H=960,400
def base(top,mid,low,sea1,sea2,sun,sx,sy,sr):
    d=lin('s',[(0,top,1),(.6,mid,1),(1,low,1)])+lin('w',[(0,sea1,1),(1,sea2,1)])+rad('u',[(0,sun,.9),(1,sun,0)])
    return d,f'<rect width="{W}" height="{H}" fill="url(#s)"/><circle cx="{sx}" cy="{sy}" r="{sr*4}" fill="url(#u)"/><circle cx="{sx}" cy="{sy}" r="{sr}" fill="{sun}"/>'
def sea(c,seed,y=270):
    r=random.Random(seed); s=f'<rect y="{y}" width="{W}" height="{H-y}" fill="url(#w)"/>'
    for i in range(60):
        t=r.random(); ln=20+t*90; s+=f'<rect x="{r.uniform(-20,W):.0f}" y="{y+5+t*(H-y-8):.0f}" width="{ln:.0f}" height="{1.5+t*3:.1f}" rx="2" fill="{c}" opacity="{r.uniform(.25,.6):.2f}"/>'
    return s
def hill(pts,f): return f'<path d="{smooth(pts,k=.9)}" fill="{f}"/>'
def pine(x,y,h,a,b,snow=None):
    s=f'<rect x="{x-h*.03:.1f}" y="{y-h*.18:.1f}" width="{h*.06:.1f}" height="{h*.2:.1f}" fill="#4a2f2a"/>'
    for k in range(4):
        w=h*(.27-.05*k); yy=y-h*(.12+.2*k); t=yy-h*.33
        s+=f'<path d="M{x-w:.0f} {yy:.0f} Q{x} {yy+h*.05:.0f} {x+w:.0f} {yy:.0f} L{x} {t:.0f} Z" fill="{a}"/><path d="M{x+w*.1:.0f} {yy+h*.02:.0f} L{x+w:.0f} {yy:.0f} L{x} {t:.0f} Z" fill="{b}"/>'
        if snow: s+=f'<path d="M{x-w*.55:.0f} {yy-h*.13:.0f} Q{x-w*.2:.0f} {yy-h*.07:.0f} {x} {yy-h*.12:.0f} Q{x+w*.3:.0f} {yy-h*.06:.0f} {x+w*.55:.0f} {yy-h*.13:.0f} L{x} {t:.0f} Z" fill="{snow}"/>'
    return s
def lighthouse(x,y,k,red='#d8483f'):
    return f'<g transform="translate({x} {y}) scale({k})"><path d="M-22 0 L-14 -120 H14 L22 0 Z" fill="#fff1dc"/><path d="M-19.600 -36 L-17.200 -68 H17.200 L19.600 -36 Z M-15.800 -92 L-14 -120 H14 L15.800 -92 Z" fill="{red}"/><path d="M4 0 L2 -120 H14 L22 0 Z" fill="#1c1c3a" opacity=".16"/><rect x="-18" y="-126" width="36" height="7" fill="#2a2440"/><rect x="-11" y="-146" width="22" height="20" fill="#ffd36b"/><path d="M-18 -146 L0 -166 L18 -146 Z" fill="{red}"/></g>'
def boat(x,y,k,c): return f'<g transform="translate({x} {y}) scale({k})"><path d="M-60 -14 Q0 4 54 -12 L42 14 Q0 22 -42 14 Z" fill="{c}"/><path d="M-60 -14 Q0 4 54 -12 L52 -6 Q0 10 -56 -8 Z" fill="#fff1d6"/><path d="M-6 0 Q-10 -34 6 -36 Q22 -34 20 0 Z" fill="#ffc22e"/><circle cx="7" cy="-44" r="9" fill="#f6b98d"/><path d="M-8 -46 Q8 -52 24 -45 Q20 -62 8 -62 Q-4 -62 -8 -46 Z" fill="#ffcf4a"/><path d="M-4 -22 L-54 -58" stroke="#2a1a33" stroke-width="3"/><path d="M-54 -58 Q-70 -30 -74 6" stroke="#fff" stroke-width="1.300" fill="none"/></g>'
def dock(x,y,n,c): return ''.join(f'<rect x="{x+i*26}" y="{y}" width="23" height="7" fill="{c}"/>'+(f'<rect x="{x+i*26+8}" y="{y+5}" width="6" height="26" fill="{dark(c,.4)}"/>' if i%2 else '') for i in range(n))
def cloud(x,y,k,c,o=1): return f'<g transform="translate({x} {y}) scale({k})" fill="{c}" opacity="{o}"><rect x="-90" y="-16" width="180" height="32" rx="16"/><circle cx="-40" cy="-18" r="30"/><circle cx="8" cy="-32" r="42"/><circle cx="50" cy="-14" r="27"/></g>'
def pines():
    d,b=base('#33508f','#e58a72','#ffd195','#4a8fa0','#123a52','#fff0c0',700,205,34)
    b+=cloud(190,86,1.1,'#ffdcb8')+cloud(520,62,.7,'#f7b79c')+cloud(880,110,.9,'#f3a58f')
    b+=hill([(-20,280),(-20,200),(130,160),(300,215),(470,180),(640,232),(980,190),(980,280)],'#7d6a94')+sea('#ffe3b0',1)
    b+=hill([(150,300),(190,262),(300,232),(430,226),(560,250),(620,300),(400,318)],'#e6bf85')+hill([(196,276),(300,234),(430,226),(548,254),(590,284),(380,290)],'#5f9a4c')
    for x,y,h in((236,272,120),(276,256,160),(322,246,132),(500,254,136),(540,268,104)): b+=pine(x,y,h,'#2f6b4e','#1f4d42')
    return d,b+lighthouse(412,240,.98)+dock(585,292,7,'#a3714a')+boat(820,338,1.05,'#1f6b73')
def frost():
    d,b=base('#12264f','#4d86a8','#c9ecf0','#3e86a6','#0d2d50','#f4fbff',215,92,24)
    b+=''.join(f'<path d="{smooth(p_,closed=False,k=1)}" fill="none" stroke="{c}" stroke-width="{w}" opacity=".3" stroke-linecap="round"/>' for p_,c,w in(([(330,120),(470,62),(640,104),(800,44),(980,82)],'#7dffcf',46),([(380,150),(540,96),(700,134),(980,60)],'#8fd0ff',28)))
    r=random.Random(8); b+=''.join(f'<circle cx="{r.uniform(0,W):.0f}" cy="{r.uniform(0,120):.0f}" r="1.300" fill="#fff" opacity=".8"/>' for _ in range(50))
    for x,w,h in((90,150,120),(230,170,86),(780,220,130),(910,160,96)): b+=f'<path d="M{x-w/2} 280 L{x-w*.1} {280-h} L{x+w*.12} {280-h*.8} L{x+w/2} 280 Z" fill="#7fa6c4"/><path d="M{x-w*.26} {280-h*.6} L{x-w*.1} {280-h} L{x+w*.12} {280-h*.8} L{x+w*.24} {280-h*.52} L{x+w*.06} {280-h*.6} L{x-w*.08} {280-h*.48} Z" fill="#f4fbff"/>'
    b+=sea('#d9f6ff',2)+hill([(300,304),(340,262),(440,232),(570,226),(690,250),(750,304),(520,320)],'#dbeaf6')+hill([(330,280),(440,234),(570,228),(690,254),(724,284),(520,276)],'#ffffff')
    for x,y,h in((378,270,120),(420,252,158),(470,246,124),(640,252,146),(682,266,108)): b+=pine(x,y,h,'#4c7f86','#2f5f70','#f7fcff')
    b+=lighthouse(556,240,.98)
    for x,y,k in((150,322,1),(860,306,.8),(60,372,.7)): b+=f'<g transform="translate({x} {y}) scale({k})"><path d="M-62 12 L-44 -34 L-12 -66 L18 -40 L34 -50 L60 12 Z" fill="#eefaff"/><path d="M-12 -66 L18 -40 L34 -50 L60 12 L6 12 Z" fill="#a9d6ec"/><path d="M-70 12 H68 L50 30 H-50 Z" fill="#6fc3dc" opacity=".55"/></g>'
    b+=boat(300,362,1.05,'#c2483f')+''.join(f'<circle cx="{r.uniform(0,W):.0f}" cy="{r.uniform(0,H):.0f}" r="{r.uniform(1.5,4):.1f}" fill="#fff" opacity="{r.uniform(.5,.95):.2f}"/>' for _ in range(130))
    return d,b
def palm(x,y,h,lean):
    tx,ty=x+lean,y-h; s=f'<path d="M{x-7} {y} Q{x+lean*.2:.0f} {y-h*.55:.0f} {tx-4:.0f} {ty:.0f} L{tx+4:.0f} {ty:.0f} Q{x+lean*.2+13:.0f} {y-h*.5:.0f} {x+8} {y} Z" fill="#b07a4c"/>'
    for a,ln in((-168,62),(-142,66),(-110,52),(-70,52),(-38,66),(-12,62),(14,48),(166,48)):
        q=math.radians(a); ex,ey=tx+math.cos(q)*ln,ty+math.sin(q)*ln*.7+20; mx,my=tx+math.cos(q)*ln*.55,ty+math.sin(q)*ln*.8-9
        s+=f'<path d="M{tx} {ty} Q{mx:.0f} {my-7:.0f} {ex:.0f} {ey:.0f} Q{mx:.0f} {my+14:.0f} {tx} {ty} Z" fill="{"#2f9a5c" if a%4==0 else "#46b765"}"/>'
    return s+f'<circle cx="{tx-5}" cy="{ty+6}" r="6" fill="#7a4a2c"/><circle cx="{tx+6}" cy="{ty+8}" r="6" fill="#8d5a34"/>'
def coral():
    d,b=base('#1f8fc4','#7fd8dc','#fff0c4','#35cfc4','#0a7a92','#fffbe0',740,92,32)
    b+=cloud(170,92,1.25,'#ffffff')+cloud(470,58,.75,'#ffffff',.85)+cloud(900,150,.8,'#ffffff',.9)
    b+=hill([(-20,280),(-20,236),(100,214),(240,244),(300,280)],'#4fb7a6')+hill([(690,280),(780,232),(880,212),(980,238),(980,280)],'#4fb7a6')+sea('#e9fff6',3)
    b+=f'<path d="{smooth([(200,312),(300,276),(470,262),(640,274),(740,312),(470,346)],k=.9)}" fill="#9df0dc" opacity=".75"/>'+hill([(250,304),(300,264),(400,240),(520,236),(630,256),(690,304),(470,320)],'#fbe3ae')+hill([(312,270),(400,242),(520,238),(612,262),(470,272)],'#7cc152')
    b+=palm(340,268,120,-32)+palm(400,250,150,24)+lighthouse(482,250,.95,'#ff6f5e')+palm(574,258,138,30)+palm(618,270,98,46)+dock(650,298,6,'#c08a58')
    for x,y,c_ in((110,340,'#ff7d8a'),(150,354,'#ffb35c'),(850,346,'#ff7d8a'),(806,364,'#c98bff'),(60,372,'#ffb35c')):
        b+=''.join(f'<path d="M{x} {y+16} q{q*7} -12 {q*11} -{26-abs(q)*4}" stroke="{c_}" stroke-width="7" fill="none" stroke-linecap="round" opacity=".85"/>' for q in(-2,-1,0,1,2))
    return d,b+boat(300,366,1.05,'#ff7a59')
if __name__=='__main__':
    from PIL import Image
    sh=Image.new('RGB',(W,H*3+20))
    for i,f in enumerate((pines,frost,coral)):
        d,b=f(); save(f'map_{i}',W,H,b,W,d); grain(f'map_{i}',3); sh.paste(Image.open(OUT/f'map_{i}.png').convert('RGB'),(0,i*(H+10)))
    sh.save('maps_sheet.png')
