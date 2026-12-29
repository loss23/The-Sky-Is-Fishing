from icons import *
G={}
G['up_basket']=l('M50 74 Q50 26 96 26 Q142 26 142 74','#c98243',9)+p('M30 72 H162 L146 162 H46 Z','#d99a56')+''.join(f'<path d="M{34+i*2} {92+i*22} H{158-i*2}" stroke="{K}" stroke-width="5" opacity=".5"/>' for i in range(3))+''.join(f'<path d="M{54+i*21} 76 L{60+i*18} 160" stroke="{K}" stroke-width="5" opacity=".35"/>' for i in range(5))+p('M26 62 H166 V80 H26 Z','#b9783a')+hi('M48 98 l4 40',6,.4)
G['chowder']=''.join(f'<path d="M{x} 62 q-12 -14 0 -26 q12 -12 0 -24" stroke="#fff" stroke-width="7" fill="none" opacity=".75" stroke-linecap="round"/>' for x in(70,98,126))+p('M24 84 H168 Q166 140 126 154 H66 Q26 140 24 84 Z','#d8483f')+p('M20 78 Q96 58 172 78 Q170 96 96 98 Q22 96 20 78 Z','#ffe9b8')+c(74,82,7,'#ff9a3d')+c(112,84,6,'#7cc64f')+c(94,78,5,'#ff9a3d')+p('M62 152 H130 V166 H62 Z','#a83428')+hi('M44 106 q6 22 22 32',7,.4)
G['grilled']=l('M22 160 L170 34','#a8713c',7)+p('M40 120 Q44 72 104 62 Q140 58 150 74 L176 62 L168 92 L174 116 L148 104 Q130 142 82 146 Q46 146 40 120 Z','#e39a4a')+''.join(f'<path d="M{70+i*24} {80-i*3} l-10 48" stroke="#7a4320" stroke-width="8" stroke-linecap="round"/>' for i in range(4))+c(62,108,6,K)+hi('M70 74 q22 -8 40 -6',6,.5)
G['kit']=p('M66 54 V34 H126 V54 H112 V46 H80 V54 Z','#c3cad9')+p('M24 54 H168 V156 H24 Z','#fff8ee')+p('M24 54 H168 V74 H24 Z','#e3dccd')+p('M96 140 Q58 114 62 94 Q68 78 84 86 Q92 90 96 98 Q100 90 108 86 Q124 78 130 94 Q134 114 96 140 Z','#ff5f6a')+hi('M36 86 V140',6,.8)
G['crab']=''.join(l(f'M{96+s*42} {112+i*12} L{96+s*78} {104+i*20} L{96+s*84} {124+i*18}','#e0522e',6) for s in(-1,1) for i in range(3))+''.join(l(f'M{96+s*44} 92 Q{96+s*74} 82 {96+s*66} 56','#ff7a45',9)+p(f'M{96+s*66} 60 Q{96+s*40} 50 {96+s*46} 24 L{96+s*62} 38 L{96+s*72} 18 Q{96+s*94} 40 {96+s*66} 60 Z','#ff7a45') for s in(-1,1))+p('M40 112 Q44 74 96 72 Q148 74 152 112 Q146 148 96 150 Q46 148 40 112 Z','#ff7a45')+''.join(l(f'M{96+s*16} 76 V58','#ff7a45',5)+c(96+s*16,54,9,'#fff8e6')+f'<circle cx="{96+s*16}" cy="54" r="4" fill="{K}"/>' for s in(-1,1))+f'<path d="M80 126 Q96 138 112 126" stroke="{K}" stroke-width="5" fill="none" stroke-linecap="round"/>'+hi('M58 96 q10 -12 28 -12',6,.5)
G['prize']='<circle cx="96" cy="104" r="80" fill="url(#g)"/>'+l('M96 8 V50','#dfe6f5',4)+p('M40 82 H152 V160 H40 Z','#7b5fd0')+p('M32 62 H160 V88 H32 Z','#9a7ff0')+p('M84 62 H108 V160 H84 Z','#ffcf4a')+p('M96 62 Q60 66 58 44 Q66 28 96 60 Q126 28 134 44 Q132 66 96 62 Z','#ffcf4a')+hi('M50 98 V144',6,.4)
for n,b in G.items(): save(n,192,192,b,128,rad('g',[(0,'#ffe9a0',.8),(1,'#ffe9a0',0)]))
# the studio badge, drawn with the same sums as intro.gd, to look at
W,H=1280,720; mx,my=W/2,H*.4; R=H*.19
pt=lambda r,i:(mx+r*math.cos(math.tau*(i+.5)/8-math.pi/2),my+r*math.sin(math.tau*(i+.5)/8-math.pi/2))
poly=lambda r:' '.join('%.1f,%.1f'%pt(r,i) for i in range(8))
inn=R*.86*math.cos(math.pi/8); low=R*.86*math.sin(math.pi/8)
water=' '.join(f'{mx-inn+2*inn*i/16:.1f},{my+R*.2+math.sin(i*.9)*R*.022:.1f}' for i in range(17))+f' {mx+inn},{my+low} {mx+low},{my+inn} {mx-low},{my+inn} {mx-inn},{my+low}'
ex,ey=mx,my-R*.12; th=R*.055
b=f'<rect width="{W}" height="{H}" fill="#050d1a"/>'+''.join(f'<polygon points="{poly(R*q)}" fill="none" stroke="#52d6c7" stroke-width="{w}" opacity="{o}"/>' for q,w,o in((1.35,4,.28),(1.75,3,.17),(2.15,2.5,.08)))
b+=f'<polygon points="{poly(R*.86)}" fill="#123347"/><polygon points="{water}" fill="#52d6c7"/><polygon points="{poly(R)}" fill="none" stroke="#fff5de" stroke-width="{R*.085}" stroke-linejoin="round"/>'
b+=f'<path d="M{mx} {my-R*.86} V{ey}" stroke="#fff" stroke-width="2.2"/><path d="M{ex} {ey} V{ey+R*.38} A{R*.14} {R*.14} 0 0 1 {ex-R*.28} {ey+R*.38} V{ey+R*.24} L{ex-R*.2} {ey+R*.31}" stroke="#fff5de" stroke-width="{th}" fill="none" stroke-linecap="round"/><circle cx="{ex}" cy="{ey-R*.04}" r="{R*.045}" fill="none" stroke="#fff5de" stroke-width="{th*.6}"/>'
b+=f'<text x="{mx+8}" y="{H*.77}" font-family="DejaVu Sans" font-weight="bold" font-size="{H*.095}" letter-spacing="{H*.095*.24}" text-anchor="middle" fill="#fff5de">OCTAGON</text><text x="{mx}" y="{H*.84}" font-family="DejaVu Sans" font-weight="bold" font-size="{H*.026}" text-anchor="middle" fill="#52d6c7">PRESENTS</text>'
pathlib.Path('octagon.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">{b}</svg>')
subprocess.run(['rsvg-convert','-o','octagon.png','octagon.svg'],check=True)
from PIL import Image
sh=Image.new('RGB',(1280,880),'#22315a'); sh.paste(Image.open('octagon.png').convert('RGB'),(0,0))
for i,n in enumerate(G): q=Image.open(OUT/f'{n}.png'); sh.paste(q,(20+i*150,740),q)
sh.save('bag_sheet.png')
