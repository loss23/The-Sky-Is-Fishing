from icons import *
W,H=1200,500
d=lin('s',[(0,'#0b1030',1),(.55,'#2d3a78',1),(.85,'#8d8fc4',1),(1,'#d9c6dc',1)])+lin('w',[(0,'#4a5698',1),(.4,'#1e2a5c',1),(1,'#0a1030',1)])+rad('m',[(0,'#f4f7ff',.9),(.3,'#b9c6f5',.3),(1,'#8fa0e0',0)])+lin('b',[(0,'#33427c',1),(1,'#141b40',1)])+rad('l',[(0,'#ffe2a0',.95),(.35,'#ffae4d',.35),(1,'#ff8a3d',0)])
r=random.Random(5); b=f'<rect width="{W}" height="{H}" fill="url(#s)"/>'
for i in range(90): b+=f'<circle cx="{r.uniform(0,W):.0f}" cy="{r.uniform(0,250):.0f}" r="{r.uniform(.6,2):.1f}" fill="#fff" opacity="{r.uniform(.3,.9):.2f}"/>'
b+='<circle cx="250" cy="110" r="190" fill="url(#m)"/><circle cx="250" cy="110" r="46" fill="#f4f7ff"/><circle cx="236" cy="98" r="9" fill="#d3dbf5"/><circle cx="266" cy="122" r="13" fill="#d9e0f7"/>'
for x,y,k,c_ in((90,170,1.2,'#46549a'),(430,70,.9,'#3b4a8c'),(1090,90,1.3,'#4a579c'),(620,190,1,'#5c68a8')): b+=f'<g transform="translate({x} {y}) scale({k})" fill="{c_}" opacity=".8"><rect x="-110" y="-14" width="220" height="30" rx="15"/><circle cx="-46" cy="-16" r="30"/><circle cx="10" cy="-30" r="42"/><circle cx="58" cy="-12" r="27"/></g>'
sea=340
b+=f'<path d="{smooth([(-20,sea+4),(-20,300),(120,282),(270,312),(360,sea+4)],k=.9)}" fill="#26336a"/>'
b+=f'<rect y="{sea}" width="{W}" height="{H-sea}" fill="url(#w)"/>'
for i in range(80):
    t=r.random(); ln=18+t*110; x=r.uniform(-20,W); g=math.exp(-((x-250)/(60+t*130))**2); b+=f'<rect x="{x:.0f}" y="{sea+5+t*(H-sea-10):.0f}" width="{ln:.0f}" height="{1.5+t*3.5:.1f}" rx="2" fill="{"#eef2ff" if r.random()<g else "#6b7bc0"}" opacity=".45"/>'
# legs, body, neck, head
for x0,x1,x2,y2 in((800,836,790,430),(850,884,872,404)):
    b+=f'<path d="M{x0} 236 L{x1} 318 L{x2} {y2}" stroke="#c98a3c" stroke-width="13" fill="none" stroke-linejoin="round" stroke-linecap="round"/><circle cx="{x1}" cy="318" r="10" fill="#a56c2c"/>'
    for j in range(3): b+=f'<ellipse cx="{x2}" cy="{y2}" rx="{30+j*26}" ry="{6+j*5}" fill="none" stroke="#dfe6ff" stroke-width="{3-j*.7:.1f}" opacity="{.8-j*.22:.2f}"/>'
b+=f'<path d="{smooth([(700,196),(740,140),(840,122),(950,160),(1060,250),(940,246),(830,268),(740,250)],k=1)}" fill="url(#b)"/>'
b+='<path d="M770 150 Q900 130 1090 276 Q960 262 850 240 Q790 210 770 150 Z" fill="#101638"/><path d="M800 164 Q910 160 1040 254" stroke="#3c4c8c" stroke-width="5" fill="none"/><path d="M810 188 Q900 194 990 246" stroke="#3c4c8c" stroke-width="5" fill="none"/>'
b+='<path d="M740 190 C650 200 640 130 690 104 C740 78 720 30 660 44" stroke="#27336a" stroke-width="42" fill="none" stroke-linecap="round"/><path d="M726 206 C650 206 628 128 682 98" stroke="#b9c6ea" stroke-width="13" fill="none" stroke-linecap="round"/>'
for k in range(5): b+=f'<path d="M{704+k*12} {212+k*4} L{714+k*12} {212+k*4} L{704+k*10} {276-k*4} Z" fill="#b9c6ea"/>'
b+='<path d="M690 26 Q770 14 830 60 Q770 40 696 48 Z" fill="#0c1130"/><path d="M688 34 Q760 40 800 86 Q744 58 690 56 Z" fill="#0c1130"/>'
b+='<ellipse cx="664" cy="48" rx="42" ry="33" fill="#27336a"/><path d="M632 34 L470 92 L634 64 Z" fill="#ffc04a"/><path d="M634 64 L478 96 L640 76 Z" fill="#c9822c"/><circle cx="652" cy="40" r="52" fill="url(#m)"/><circle cx="652" cy="40" r="19" fill="#f4f7ff"/><circle cx="645" cy="43" r="8" fill="#0a0d24"/>'
# boat with two anglers
bx,by=360,452
b+=f'<circle cx="{bx-74}" cy="{by-52}" r="110" fill="url(#l)"/><path d="M{bx-96} {by-18} Q{bx} {by+6} {bx+88} {by-14} L{bx+72} {by+20} Q{bx} {by+30} {bx-66} {by+20} Z" fill="#d8483f"/><path d="M{bx-96} {by-18} Q{bx} {by+6} {bx+88} {by-14} L{bx+85} {by-6} Q{bx} {by+14} {bx-92} {by-10} Z" fill="#ffe3b8"/><path d="M{bx-74} {by-12} V{by-42}" stroke="#2a1a33" stroke-width="4"/><rect x="{bx-82}" y="{by-60}" width="16" height="19" rx="3" fill="#ffdf8a"/><path d="M{bx-85} {by-60} h22 l-5 -8 h-12 Z" fill="#2a1a33"/>'
for ox,c1 in((-14,'#ffc22e'),(40,'#4aa7d8')):
    x=bx+ox; b+=f'<path d="M{x-17} {by-2} Q{x-20} {by-32} {x-8} {by-42} H{x+8} Q{x+20} {by-30} {x+17} {by-2} Z" fill="{c1}"/><circle cx="{x}" cy="{by-50}" r="11" fill="#e59d72"/><path d="M{x-20} {by-54} Q{x} {by-62} {x+20} {by-54} Q{x+17} {by-48} {x} {by-54} Q{x-16} {by-48} {x-20} {by-54} Z M{x-12} {by-56} Q{x-11} {by-72} {x} {by-72} Q{x+11} {by-72} {x+12} {by-56} Z" fill="{c1}"/>'
b+=f'<path d="M{bx+52} {by-24} L{bx+104} {by-92}" stroke="#2a1a33" stroke-width="4" stroke-linecap="round"/><path d="M{bx+104} {by-92} Q{bx+150} {by-250} 476 94" stroke="#fff" stroke-width="1.8" fill="none"/>'
save('week_3',W,H,b,W,d); grain('week_3',3)
hook=l('M96 142 V158 A14 14 0 0 0 124 158 V150','#eef3ff',6)+l('M96 158 A14 14 0 0 1 68 158 V150','#eef3ff',6); ring=l('M96 14 V34','#dfe6f5',5)
G={}
G['call_1']='<circle cx="96" cy="88" r="84" fill="url(#t)"/>'+ring+p('M88 66 Q30 28 20 74 Q30 108 88 94 Z','#ffe9a8')+p('M104 66 Q162 28 172 74 Q162 108 104 94 Z','#ffe9a8')+p('M96 34 Q124 52 118 96 L104 142 H88 L74 96 Q68 52 96 34 Z','#5b4a9c')+p('M102 58 L78 94 H94 L86 124 L116 84 H100 L110 58 Z','#ffd23f')+hook
G['call_2']='<circle cx="96" cy="88" r="84" fill="url(#u)"/>'+ring+p('M96 30 Q142 38 142 92 L154 122 H38 L50 92 Q50 38 96 30 Z','#2fa59a')+p('M36 120 H156 V136 H36 Z','#1b6f70')+c(96,146,12,'#c98a3c')+l('M66 58 Q74 84 60 108 Q86 96 84 72','#7dffd6',7)+l('M122 60 Q112 80 126 104','#7dffd6',7)+c(97,84,7,'#0e3f4a')+hook
G['call_3']='<circle cx="96" cy="88" r="84" fill="url(#v)"/>'+ring+p('M96 34 Q136 60 126 104 Q118 126 100 132 L124 152 Q96 146 68 152 L92 132 Q74 126 66 104 Q56 60 96 34 Z','#dfe7f8')+p('M96 34 Q136 60 126 104 Q118 126 100 132 Q112 84 96 34 Z','#a9b8de')+c(86,68,12,'#ffffff')+f'<circle cx="86" cy="68" r="5" fill="{K}"/>'+hi('M80 94 Q88 102 80 112',5,.8)
for n,q in G.items(): save(n,192,192,q,128,rad('t',[(0,'#ffe27a',.75),(1,'#ffe27a',0)])+rad('u',[(0,'#7dffd6',.6),(1,'#7dffd6',0)])+rad('v',[(0,'#dfe8ff',.75),(1,'#dfe8ff',0)]))
from PIL import Image
sh=Image.new('RGB',(1200,660),'#22315a'); sh.paste(Image.open(OUT/'week_3.png').convert('RGB'),(0,0))
for i,n in enumerate(G): q=Image.open(OUT/f'{n}.png').resize((150,150)); sh.paste(q,(20+i*170,505),q)
sh.save('heron_sheet.png')
