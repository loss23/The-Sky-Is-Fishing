import math,random,subprocess,pathlib
OUT=pathlib.Path('/home/claude/sky/art'); OUT.mkdir(exist_ok=True)
def hexc(c): return '#%02x%02x%02x'%tuple(max(0,min(255,round(x*255))) for x in c)
def rgb(h): return tuple(int(h[i:i+2],16)/255 for i in (1,3,5))
def mix(a,b,t):
    a=rgb(a) if isinstance(a,str) else a; b=rgb(b) if isinstance(b,str) else b
    return hexc([x+(y-x)*t for x,y in zip(a,b)])
def dark(c,t): return mix(c,'#0d1430',t)
def light(c,t): return mix(c,'#fff6e0',t)
def smooth(pts,closed=True,k=.5):
    """Catmull-Rom through points as a bezier path."""
    n=len(pts); g=lambda i: pts[i%n] if closed else pts[max(0,min(n-1,i))]
    d='M%.1f %.1f'%pts[0]
    for i in range(n if closed else n-1):
        p0,p1,p2,p3=g(i-1),g(i),g(i+1),g(i+2)
        d+=' C%.1f %.1f %.1f %.1f %.1f %.1f'%(p1[0]+(p2[0]-p0[0])*k/3,p1[1]+(p2[1]-p0[1])*k/3,p2[0]-(p3[0]-p1[0])*k/3,p2[1]-(p3[1]-p1[1])*k/3,p2[0],p2[1])
    return d+(' Z' if closed else '')
def save(name,w,h,body,out_w=None,defs=''):
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 {w} {h}" width="{w}" height="{h}"><defs>{defs}</defs>{body}</svg>'
    p=pathlib.Path(name+'.svg'); p.write_text(svg)
    subprocess.run(['rsvg-convert','-w',str(out_w or w),'-o',str(OUT/(name+'.png')),str(p)],check=True)
def lin(i,stops,x2=0,y2=1): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">'+''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o,c,a in stops)+'</linearGradient>'
def rad(i,stops,**k):
    at=' '.join(f'{a}="{v}"' for a,v in k.items())
    return f'<radialGradient id="{i}" {at}>'+''.join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o,c,a in stops)+'</radialGradient>'
def grain(name,amount=5,seed=3):
    from PIL import Image; import numpy as np
    p=OUT/(name+'.png'); im=Image.open(p); a=np.asarray(im).astype(float)
    n=np.random.default_rng(seed).normal(0,amount,a.shape[:2])[...,None]
    a[...,:3]=np.clip(a[...,:3]+n,0,255); Image.fromarray(a.astype('uint8'),im.mode).save(p)
