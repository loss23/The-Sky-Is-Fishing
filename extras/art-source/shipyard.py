"""Icons for what the shipwrights sell."""
import pathlib
from common import save, OUT
ink='#14142e'
p=lambda d,f,w=7: f'<path d="{d}" fill="{f}" stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
l=lambda d,s,w=8: f'<path d="{d}" stroke="{ink}" stroke-width="{w+9}" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="{d}" stroke="{s}" stroke-width="{w}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
c=lambda x,y,r,f,w=7: f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" stroke="{ink}" stroke-width="{w}"/>'
hi=lambda d,w=7,o=.6: f'<path d="{d}" stroke="#fff" stroke-width="{w}" opacity="{o}" fill="none" stroke-linecap="round"/>'
I={}
I['plate']=p('M30 50 L118 24 L118 120 L30 146 Z','#57607f')+p('M74 70 L164 44 L164 142 L74 168 Z','#8d97b3')+''.join(f'<circle cx="{x}" cy="{y}" r="6" fill="#e6ecf8" stroke="{ink}" stroke-width="3"/>' for x,y in((90,80),(148,63),(90,152),(148,130),(90,116),(148,97)))+hi('M100 96 L134 86')
I['guns']=p('M22 92 Q20 62 48 58 L150 38 L158 82 L60 112 Q28 118 22 92 Z','#3b425e')+p('M146 32 L166 28 L176 82 L156 88 Z','#ffcf4a')+p('M78 52 L92 49 L102 100 L88 104 Z','#ffcf4a')+c(22,92,10,'#3b425e')+p('M42 112 H128 L140 140 H34 Z','#d8483f')+c(56,148,22,'#a8683c')+c(118,148,22,'#a8683c')+c(56,148,6,'#ffcf4a',4)+c(118,148,6,'#ffcf4a',4)
I['loader']=p('M36 44 Q74 32 112 44 Q128 100 112 158 Q74 170 36 158 Q20 100 36 44 Z','#b9742c')+p('M29 68 Q74 80 119 68 V84 Q74 96 29 84 Z','#57607f')+p('M29 120 Q74 132 119 120 V136 Q74 148 29 136 Z','#57607f')+l('M74 40 Q80 16 106 20','#fff1d6',5)+c(110,20,9,'#ff9a3d',4)+c(144,146,24,'#3b425e')+c(154,106,20,'#3b425e')+hi('M136 136 q4 -6 10 -6',5)
I['ram']=p('M22 56 H62 V140 H22 Z','#57607f')+p('M62 48 Q120 64 146 82 L172 98 L146 114 Q120 132 62 148 Z','#ffcf4a')+p('M80 50 L94 55 V141 L80 146 Z','#c98a2a')+hi('M106 78 L140 92')
I['pump']=p('M44 164 V150 H60 V66 H108 V150 H124 V164 Z','#ffcf4a')+p('M52 54 H116 V72 H52 Z','#c98a2a')+l('M84 50 V28 L28 46','#8d97b3',8)+c(26,48,12,'#d8483f')+l('M108 96 H144 V112','#8d97b3',12)+p('M144 128 Q162 152 144 162 Q126 152 144 128 Z','#5fc4f0',6)+hi('M72 84 V136')
I['sails']=l('M96 18 V174','#a8683c',9)+p('M34 36 H158 Q176 90 154 138 H38 Q16 90 34 36 Z','#fff8e6')+p('M28 66 H164 Q170 88 166 104 H26 Q22 88 28 66 Z','#d8483f')+l('M26 34 H166','#a8683c',8)+hi('M50 52 H80',6,.9)
I['trawl']=l('M34 28 L50 166 M158 28 L142 166','#a8683c',8)+'<path d="M38 52 Q96 84 154 52 L142 150 Q96 172 50 150 Z" fill="#1f6f78" opacity=".55"/>'+''.join(f'<path d="M{40+i*3} {62+i*22} Q96 {92+i*20} {152-i*3} {62+i*22}" stroke="#8fe3d0" stroke-width="5" fill="none"/>' for i in range(5))+''.join(f'<path d="M{56+i*20} {66-abs(i-2)*-1} L{62+i*17} 156" stroke="#8fe3d0" stroke-width="5"/>' for i in range(5))+''.join(c(x,y,11,f,5) for x,y,f in((44,52,'#ff9a3d'),(70,64,'#fff8e6'),(96,68,'#ff9a3d'),(122,64,'#fff8e6'),(148,52,'#ff9a3d')))
I['ice']=p('M24 40 L150 24 L168 56 L30 74 Z','#fff8e6')+''.join(p(f'M{x} {y} l24 -8 l12 20 l-22 10 Z','#d9f6ff',5) for x,y in((38,80),(74,70),(112,76)))+p('M24 92 H168 V164 H24 Z','#5fb4d8')+p('M24 92 H168 V108 H24 Z','#fff8e6')+p('M84 100 H108 V124 H84 Z','#ffcf4a',5)+hi('M38 124 V150')
I['nest']=l('M96 14 V178','#a8683c',10)+p('M100 18 L156 34 L100 52 Z','#d8483f')+p('M36 74 H156 L138 146 H54 Z','#b9742c')+p('M32 66 H160 V84 H32 Z','#ffcf4a')+p('M46 116 H146 L142 130 H50 Z','#ffcf4a')+hi('M60 94 L66 110')
I['lamp']='<path d="M120 60 L190 20 V160 L120 116 Z" fill="#fff0a8" opacity=".75"/>'+l('M70 106 V160','#8d97b3',10)+p('M36 158 H104 V174 H36 Z','#57607f')+p('M30 72 Q30 56 46 54 L112 40 V132 L46 118 Q30 116 30 100 Z','#ffcf4a')+f'<ellipse cx="114" cy="86" rx="16" ry="47" fill="#fffbe2" stroke="{ink}" stroke-width="7"/>'+hi('M50 70 L88 62')
I['beds']=p('M18 40 H34 V160 H18 Z','#a8683c')+p('M158 84 H174 V160 H158 Z','#a8683c')+p('M30 112 H162 V144 H30 Z','#b9742c')+p('M34 88 H160 V116 H34 Z','#fff8e6')+p('M72 82 H162 V126 H72 Z','#d8483f')+p('M102 82 H132 V126 H102 Z','#34b6d6')+c(52,82,1,'#fff')+p('M32 88 Q30 66 52 68 Q76 66 74 88 Q52 98 32 88 Z','#ffffff')
for n,q in I.items(): save('up_'+n,192,192,q,128)
