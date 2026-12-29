from common import *
K='#14142e'; A=f'stroke="{K}" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"'
def p(d,f,ex=''): return f'<path d="{d}" fill="{f}" {A} {ex}/>'
def l(d,c,w): return f'<path d="{d}" fill="none" stroke="{K}" stroke-width="{w+9}" stroke-linecap="round" stroke-linejoin="round"/><path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def c(x,y,r,f): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" {A}/>'
def hi(d,w=6,o=.5): return f'<path d="{d}" fill="none" stroke="#fff" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'
I={}
I['up_line']=l('M150 128 q28 14 10 34','#ffcf4a',5)+p('M46 46 H146 V66 H46 Z','#c98243')+p('M58 66 H134 V126 H58 Z','#ff7a59')+''.join(f'<path d="M60 {y} L132 {y-9}" stroke="{K}" stroke-width="4" opacity=".45"/>' for y in(82,96,110,122))+p('M46 126 H146 V146 H46 Z','#c98243')
I['up_reel']=l('M96 96 L156 132','#dfe6f5',9)+c(160,138,13,'#d8483f')+c(92,90,52,'#e8b04a')+c(92,90,32,'#8a5a2c')+c(92,90,11,'#ffe08a')+''.join(f'<circle cx="{92+42*math.cos(a):.0f}" cy="{90+42*math.sin(a):.0f}" r="4.500" fill="{K}"/>' for a in [k*math.tau/8 for k in range(8)])+hi('M56 72 q10 -20 30 -23')
I['up_lure']=l('M96 24 V46','#dfe6f5',5)+p('M60 104 Q58 48 96 44 Q134 48 132 104 Q126 134 96 140 Q66 134 60 104 Z','#34d6bf')+p('M60 104 Q96 120 132 104 Q126 134 96 140 Q66 134 60 104 Z','#fff1d6')+c(96,82,15,'#fff8e6')+f'<circle cx="96" cy="82" r="7" fill="{K}"/>'+l('M96 142 V158 A14 14 0 0 0 124 158 V150','#eef3ff',6)+l('M96 158 A14 14 0 0 1 68 158 V150','#eef3ff',6)+hi('M72 82 q2 -20 14 -26')
I['up_rod']=l('M36 160 L158 34','#4aa7a0',8)+l('M36 160 L70 124','#c98243',16)+l('M158 34 q14 60 -4 100','#fff1d6',3)+c(84,124,15,'#e8b04a')+c(153,142,11,'#ff4b3a')
I['up_knife']=p('M88 104 L150 34 Q168 52 152 80 L112 126 Z','#dfe8f8')+hi('M104 104 L146 56',6,.9)+p('M88 104 L112 126 L66 168 Q44 168 38 148 Z','#d8483f')+c(62,146,6,'#ffcf4a')+c(80,130,6,'#ffcf4a')
I['up_boots']=p('M96 40 H136 V108 Q168 114 170 142 V154 H92 Z','#ffc22e')+p('M40 50 H82 V118 Q116 124 118 152 V164 H36 Z','#ffcf4a')+p('M36 48 H86 V68 H36 Z','#fff1d6')+p('M34 152 H120 V168 H34 Z','#8a5a2c')+hi('M50 82 V130')
I['up_coat']=p('M68 40 L38 66 L26 132 L52 138 L58 108 V164 H134 V108 L140 138 L166 132 L154 66 L124 40 Z','#ffc22e')+p('M68 40 Q96 74 124 40 L112 30 H80 Z','#e08a22')+f'<path d="M96 66 V162" stroke="{K}" stroke-width="6"/>'+''.join(f'<circle cx="108" cy="{y}" r="5" fill="{K}"/>' for y in(86,110,134))+hi('M50 76 L42 114')
I['up_lunch']=l('M66 66 Q66 34 96 34 Q126 34 126 66','#dfe6f5',8)+p('M30 66 H162 V152 Q162 160 154 160 H38 Q30 160 30 152 Z','#e0524a')+p('M30 66 H162 V94 H30 Z','#ff7a68')+p('M82 84 H110 V108 H82 Z','#ffcf4a')+p('M56 130 Q80 108 108 130 L126 118 V146 L108 134 Q80 154 56 130 Z','#fff1d6')
I['up_motor']=p('M56 40 Q58 28 74 28 H124 Q142 30 142 48 V84 H56 Z','#ff7a59')+p('M56 62 H142 V76 H56 Z','#fff1d6')+l('M58 52 L24 42','#57607f',9)+p('M84 86 H114 V146 H84 Z','#57607f')+p('M72 142 H126 V158 H72 Z','#3f4766')+p('M126 150 Q158 122 162 140 Q160 150 134 152 Q160 156 160 168 Q150 184 126 158 Z','#e8b04a')+hi('M72 44 h24')
fl='M96 24 Q140 66 132 104 Q124 134 96 134 Q66 134 60 102 Q58 78 78 62 Q80 80 90 82 Q104 60 96 24 Z'
I['up_pit']=p(fl,'#ff7a2f')+f'<path d="M98 70 Q120 94 112 114 Q104 126 92 124 Q76 118 82 98 Q92 104 98 70 Z" fill="#ffe08a"/>'+''.join(f'<ellipse cx="{x}" cy="{y}" rx="21" ry="15" fill="{f}" {A}/>' for x,y,f in((40,136,'#7b809c'),(152,136,'#7b809c'),(66,150,'#9aa0bb'),(126,150,'#9aa0bb'),(96,156,'#8a90ab')))
I['food']=p('M30 98 Q66 48 122 80 L160 54 Q152 98 160 140 L122 114 Q66 148 30 98 Z','#ffc53d')+c(62,92,7,'#14142e')+f'<path d="M86 78 Q96 98 86 116 M106 84 q6 14 0 26" stroke="{K}" stroke-width="5" fill="none"/>'
I['warm']=p(fl.replace('134','160').replace('132 104','138 112').replace('60 102','54 114'),'#ff7a2f')+'<path d="M98 82 Q124 112 114 136 Q104 150 90 146 Q72 138 80 114 Q92 118 98 82 Z" fill="#ffe08a"/>'
I['health']=p('M96 160 Q26 112 32 72 Q40 36 74 42 Q90 46 96 62 Q102 46 118 42 Q152 36 160 72 Q166 112 96 160 Z','#ff5f6a')+hi('M52 78 q2 -18 20 -20',9,.6)
def lantern(on): 
    g='<circle cx="96" cy="100" r="86" fill="url(#g)"/>' if on else ''
    return g+l('M66 58 Q66 24 96 24 Q126 24 126 58','#57607f' if not on else '#e8b04a',6)+p('M60 64 H132 L140 148 H52 Z','#ffdf8a' if on else '#2b3558')+(p('M96 82 Q118 106 108 128 Q96 138 84 128 Q76 108 96 82 Z','#ff8a3d') if on else '')+p('M56 50 H136 V68 H56 Z','#d8483f' if on else '#414b70')+p('M46 146 H146 V164 H46 Z','#d8483f' if on else '#414b70')
I['lantern_on']=lantern(1); I['lantern_off']=lantern(0)
I['coin']=c(96,96,62,'#ffcf4a')+'<circle cx="96" cy="96" r="44" fill="none" stroke="#c98a22" stroke-width="7"/><path d="M66 96 Q84 72 108 88 L124 76 V116 L108 104 Q84 120 66 96 Z" fill="#c98a22"/>'+hi('M52 78 q8 -20 26 -26',7,.8)
if __name__=='__main__':
    for n,b in I.items(): save(n,192,192,b,128,rad('g',[(0,'#ffd36b',.9),(1,'#ffb03d',0)]))
    from key import scene
    # app icon: the face, big and simple
    b,d=scene(); save('icon_big',1024,1024,f'<svg x="0" y="0" width="1024" height="1024" viewBox="285 70 710 710" preserveAspectRatio="xMidYMin slice">{b}</svg>',1024,d)
    from PIL import Image,ImageDraw
    im=Image.open(OUT/'icon_big.png').convert('RGBA').resize((512,512),Image.LANCZOS); m=Image.new('L',(2048,2048),0); ImageDraw.Draw(m).rounded_rectangle((0,0,2047,2047),420,fill=255); im.putalpha(m.resize((512,512),Image.LANCZOS)); im.save(OUT/'icon.png'); (OUT/'icon_big.png').unlink()
    sh=Image.new('RGB',(8*140,3*150),'#22315a')
    for i,n in enumerate(list(I)+['icon']):
        q=Image.open(OUT/f'{n}.png').resize((124,124)); sh.paste(q,(i%8*140+8,i//8*150+8),q)
    sh.save('icons_sheet.png')
