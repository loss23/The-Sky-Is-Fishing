from icons import *
G={}
def rod(c1,grip,extra=''): return l('M36 160 L158 34',c1,9)+l('M36 160 L70 124',grip,16)+l('M158 34 q14 60 -4 100','#fff1d6',3)+c(84,124,16,'#e8b04a')+c(84,124,6,'#8a5a2c')+c(153,142,11,'#ff4b3a')+extra
G['rod_1']=rod('#34a0c4','#c98243',l('M52 60 q26 -30 60 -26 M98 24 l16 10 l-12 14','#8fe0ff',6))
G['rod_2']=rod('#7b859c','#3f4766',c(116,78,9,'#c3cad9')+c(136,57,8,'#c3cad9'))
G['rod_3']=rod('#dbe8ff','#6b8fd6',''.join(l(f'M{40+i*14} {52+i*16} h{30-i*4}','#bfe0ff',5) for i in range(3)))
star=lambda x,y,r:p('M'+' L'.join(f'{x+math.cos(a*math.pi/5-math.pi/2)*(r if a%2==0 else r*.45):.0f} {y+math.sin(a*math.pi/5-math.pi/2)*(r if a%2==0 else r*.45):.0f}' for a in range(10))+' Z','#fff3a0')
G['rod_4']=rod('#ffc53d','#b0472f',star(54,56,24)+star(98,38,13))
hook=l('M96 142 V158 A14 14 0 0 0 124 158 V150','#eef3ff',6)+l('M96 158 A14 14 0 0 1 68 158 V150','#eef3ff',6)
ring=l('M96 22 V42','#dfe6f5',5)
def e(x,y,r=12): return c(x,y,r,'#fff8e6')+f'<circle cx="{x}" cy="{y}" r="{r*.5}" fill="{K}"/>'
G['lure_1']=ring+p('M96 42 Q140 76 96 140 Q52 76 96 42 Z','#d3deef')+hi('M84 70 Q76 90 90 114',7,.9)+c(96,84,8,'#d8483f')+hook
G['lure_2']='<circle cx="96" cy="92" r="80" fill="url(#t)"/>'+ring+''.join(p(f'M{96-w} {y} a{w} 13 0 0 1 {2*w} 0 a{w} 13 0 0 1 {-2*w} 0 Z',f) for y,w,f in((128,20,'#3ccf9a'),(110,27,'#5fe8b0'),(90,31,'#7dffc8')))+p('M66 66 a30 28 0 0 1 60 0 a30 24 0 0 1 -60 0 Z','#7dffc8')+e(84,62)+e(108,62)+hook
G['lure_3']=ring+p('M48 118 Q22 128 30 152 Q50 156 66 138 Z','#5fae3f')+p('M144 118 Q170 128 162 152 Q142 156 126 138 Z','#5fae3f')+p('M44 98 Q44 56 96 56 Q148 56 148 98 Q148 142 96 142 Q44 142 44 98 Z','#7cc64f')+p('M62 116 Q96 140 130 116 Q124 140 96 140 Q68 140 62 116 Z','#e9f7b8')+c(68,58,19,'#7cc64f')+c(124,58,19,'#7cc64f')+e(68,56,12)+e(124,56,12)+f'<path d="M66 98 Q96 114 126 98" stroke="{K}" stroke-width="6" fill="none" stroke-linecap="round"/>'
G['lure_4']=l('M96 24 V36','#dfe6f5',6)+p('M96 34 Q138 40 140 96 L156 130 H36 L52 96 Q54 40 96 34 Z','#ff9a3d')+p('M36 128 H156 V142 H36 Z','#d86a1f')+c(96,152,12,'#8a5a2c')+p('M66 104 Q84 84 104 90 L112 72 L120 94 Q132 98 136 106 Q100 118 66 104 Z','#7b859c')+l('M58 72 L134 118','#d8483f',7)
G['lure_5']=ring+p('M90 74 Q38 44 30 84 Q36 112 88 102 Z','#e3c8ff')+p('M102 74 Q154 44 162 84 Q156 112 104 102 Z','#e3c8ff')+p('M78 84 Q78 62 96 62 Q114 62 114 84 L108 138 H84 Z','#a45fe0')+f'<path d="M81 100 H111 M83 116 H109" stroke="{K}" stroke-width="6"/>'+p('M76 62 L74 38 L87 50 L96 34 L105 50 L118 38 L116 62 Z','#ffcf4a')+hook
W='<path d="M14 146 q14 -12 28 0 t28 0 t28 0 t28 0 t28 0 t28 0 V178 H14 Z" fill="#3fb6c9" stroke="#14142e" stroke-width="7" stroke-linejoin="round"/>'
G['boat_1']=p('M44 112 Q26 54 52 34 Q78 22 82 46 Q82 58 68 56 Q58 58 66 84 Q76 104 92 100 Z','#ffffff')+p('M52 40 L24 52 L54 56 Z','#ff8f2e')+c(62,42,5,K)+p('M30 104 Q60 128 96 104 Q134 74 170 88 Q170 142 130 154 H60 Q34 142 30 104 Z','#ffffff')+p('M84 116 Q112 84 152 100 Q140 136 98 134 Z','#ffd3e0')+W
G['boat_2']=p('M84 92 L104 58 H128 L120 92 Z','#9fd8ff')+p('M12 96 Q80 84 166 88 L158 146 H58 Q30 134 12 96 Z','#e0322c')+p('M22 108 Q90 98 163 104 L161 118 Q90 112 32 122 Z','#ffffff')+p('M160 74 H180 V116 H160 Z','#3f4766')+W+''.join(hi(f'M{150+i*8} {140-i*4} l22 -{8+i*4}',5,.9) for i in range(2))
G['boat_3']=l('M126 82 V24','#8a5a2c',6)+l('M126 28 L166 78','#8a5a2c',4)+p('M46 50 H106 V100 H46 Z','#fff1d6')+p('M38 38 H114 V52 H38 Z','#d8483f')+p('M56 62 H72 V80 H56 Z','#ffd36b')+p('M80 62 H96 V80 H80 Z','#ffd36b')+p('M84 16 H98 V38 H84 Z','#d8483f')+p('M14 84 L36 98 H176 L162 152 H40 Q20 128 14 84 Z','#24406f')+c(70,122,9,'#fff1d6')+c(100,122,9,'#fff1d6')+c(130,122,9,'#fff1d6')+W
G['boat_4']=c(140,66,40,'#57607f')+f'<circle cx="140" cy="66" r="28" fill="#dfe8f8"/>'+l('M120 46 L160 86 M160 46 L120 86','#57607f',5)+p('M20 112 Q26 92 60 92 H70 L82 68 H104 L112 92 H168 V116 H20 Z','#ffb927')+p('M80 88 L88 74 H100 L104 88 Z','#9fd8ff')+p('M14 114 H176 Q190 134 172 148 H20 Q4 134 14 114 Z','#2b2f42')+''.join(hi(f'M{34+i*28} 124 v14',5,.35) for i in range(5))+'<path d="M10 164 q20 -12 40 0 t40 0 t40 0 t40 0" stroke="#3fb6c9" stroke-width="9" fill="none" stroke-linecap="round"/>'
G['store_boat']=p('M92 28 L92 100 H36 Z','#fff1d6')+p('M102 42 L102 100 H150 Z','#ffcf4a')+l('M97 24 V112','#8a5a2c',5)+p('M22 108 H172 L150 146 H46 Z','#e0524a')+W
G['coin']=I['coin']
for n,b in G.items(): save(n,192,192,b,128,rad('t',[(0,'#7dffc8',.7),(1,'#7dffc8',0)])+rad('g',[(0,'#fff',0),(1,'#fff',0)]))
from PIL import Image
sh=Image.new('RGB',(8*150,2*160),'#22315a')
for i,n in enumerate(G):
    q=Image.open(OUT/f'{n}.png').resize((140,140)); sh.paste(q,(i%8*150+5,i//8*160+8),q)
sh.save('goods_sheet.png')
