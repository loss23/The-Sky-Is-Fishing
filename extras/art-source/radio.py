"""The icon for the Pocket Radio."""
from common import save
from shipyard import p, l, c, hi, ink
s=l('M132 60 L166 18','#c3cad9',6)+c(168,16,7,'#e6ecf8',5)+l('M58 62 V40 Q58 30 70 30 H118 Q130 30 130 40 V62','#a8683c',8)
s+=p('M22 66 Q22 54 34 54 H158 Q170 54 170 66 V152 Q170 166 156 166 H36 Q22 166 22 152 Z','#d8483f')+p('M22 146 H170 V152 Q170 166 156 166 H36 Q22 166 22 152 Z','#fff1d6')
s+=c(70,104,34,'#fff1d6')+c(70,104,24,'#3b2a3a',5)+''.join(f'<path d="M{52+abs(i)*4} {104+i*9} H{88-abs(i)*4}" stroke="#ffcf4a" stroke-width="4" stroke-linecap="round"/>' for i in(-1,0,1))
s+=p('M114 70 H158 V92 H114 Z','#ffe08a',6)+f'<path d="M130 72 V90" stroke="#d8483f" stroke-width="5"/>'+c(124,118,11,'#ffcf4a',5)+c(150,118,11,'#ffcf4a',5)+hi('M32 74 V120',6,.45)
save('tool_9',192,192,s,128)
