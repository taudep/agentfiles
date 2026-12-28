#!/usr/bin/env python3
"""Worked examples: the first three taude.xyz HN covers, drawn with scripts/deco.py.

Each cover is one motif that carries the post's finding, plus one off-note detail (the joke):
  tower  "AI Took the Breaks Out of Programming": every window lit except one.
  lift   "Pick a Model That Works and Stop There": an elevator dial stopped at floor 3.
  llama  "Skip Ollama": a llama whose lead has been cut.
Run: python3 examples.py [outdir]   (default ./out)
"""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / "scripts"))
from deco import *
OUT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "out")
def tower():
    s=rays(CX,640,31,DEEP,NAVY)+hairline()
    # held-back skyline, one continuous street
    for x,w,h in [(60,110,150),(170,80,230),(250,110,180),(360,70,270)]:
        for X in (x,W-x-w):
            s+=rect(X,H-h,w,h,MID)+rect(X+w*.25,H-h-22,w*.5,22,MID)
    tiers=[(186,630,440,8,4),(142,440,280,6,4),(98,280,176,4,3),(54,176,128,2,1)]
    
    for hw,b,t,cols,rows in tiers:
        s+=rect(CX-hw,t,hw,b-t,TEAL)+rect(CX,t,hw,b-t,TEAL_DARK)
        g=2*hw/cols
        for c in range(cols+1):                       # fins run past each setback
            x=CX-hw+g*c; s+=rect(x-2.5,t-12,5,b-t+12,AMBER)
        s+=rect(CX-hw-7,t-5,hw*2+14,7,AMBER)
        rh=(b-t-8)/rows
        for r in range(rows):
            for c in range(cols):
                dark=(hw==142 and r==1 and c==4)
                x=CX-hw+g*c+g*.24; y=t+10+rh*r
                s+=rect(x,y,g*.52,rh*.72,DEEP if dark else CREAM)
    for hw,b,t in [(34,123,108),(22,108,94),(12,94,80)]: s+=rect(CX-hw,t,hw*2,b-t,AMBER)
    s+=poly([(CX-6,80),(CX+6,80),(CX+1.5,36),(CX-1.5,36)],CREAM)
    save(OUT / "breaks-tower", s)

def lift():
    s=rays(CX,415,37,NAVY,DEEP,-20,200)+rect(0,447,W,183,NAVY)+hairline()
    cx,cy=CX,415
    s+=wedge(cx,cy,0,345,0,180,AMBER)+wedge(cx,cy,0,335,0,180,DEEP)
    n=11; st=180/n
    for i in range(n):
        a1=180-i*st; a0=a1-st; hit=(i==2)
        s+=wedge(cx,cy,150,322,a0+.8,a1-.8,CREAM if hit else (TEAL if i%2 else MID))
        x,y=pt(cx,cy,272,(a0+a1)/2)
        s+=f'<text x="{x:.1f}" y="{y+17:.1f}" text-anchor="middle" font-family="Futura" font-weight="500" font-size="48" fill="{ORANGE if hit else CREAM}">{i+1}</text>'
    for k,(r,c) in enumerate([(138,AMBER),(128,NAVY),(96,AMBER),(90,DEEP)]): s+=wedge(cx,cy,0,r,0,180,c)
    a=180-2.5*st; tip=pt(cx,cy,228,a); l=pt(cx,cy,17,a+90); r=pt(cx,cy,17,a-90)
    s+=poly([l,tip,r],ORANGE)+f'<circle cx="{cx}" cy="{cy}" r="30" fill="{ORANGE}"/><circle cx="{cx}" cy="{cy}" r="13" fill="{CREAM}"/>'
    # lintel and doors
    for hw,y,h,c in [(400,415,14,AMBER),(370,429,12,TEAL),(340,441,10,AMBER)]: s+=rect(cx-hw,y,hw*2,h,c)
    s+=f'<path d="M{cx-30} 415a30 30 0 0 1 60 0z" fill="{ORANGE}"/><circle cx="{cx}" cy="{cy}" r="13" fill="{CREAM}"/>'
    s+=rect(cx-300,451,600,179,AMBER)+rect(cx-286,463,572,167,DEEP)
    s+=rect(cx-34,463,68,167,CREAM)
    for sg in(-1,1):
        x0=cx+sg*34; x1=cx+sg*286
        s+=rect(min(x0,x1),463,252,167,TEAL)
        for k in range(1,8):
            s+=poly([(x0,463+k*40),(x0,463+k*40-10),(x1,463+k*40-136),(x1,463+k*40-126)],AMBER,'clip-path="url(#d)"')
    s=f'<defs><clipPath id="d"><rect x="{cx-286}" y="463" width="572" height="167"/></clipPath></defs>'+s
    save(OUT / "pick-a-model-lift", s)

def llama():
    s=rays(CX,250,48,DEEP,NAVY,0,360)+hairline()
    for r,c in [(198,AMBER),(190,DEEP),(180,TEAL),(128,AMBER)]: s+=f'<circle cx="{CX}" cy="240" r="{r}" fill="{c}"/>'
    for i in range(24): s+=wedge(CX,240,128,180,i*15,i*15+7.5,AMBER)
    # stepped shoulders
    for hw,y,c in [(330,560,TEAL),(270,520,TEAL_DARK),(210,480,TEAL)]:
        s+=rect(CX-hw,y,hw*2,H-y,c)+rect(CX-hw,y,hw*2,6,AMBER)
    # neck, with scalloped wool
    neck=[(CX-78,260),(CX+78,260),(CX+128,630),(CX-128,630)]
    s+=f'<defs><clipPath id="n">{poly(neck,"#fff")}</clipPath></defs>'+poly(neck,CREAM)
    g=""
    for r in range(13):
        for c in range(-5,6):
            x=CX+c*44+(22 if r%2 else 0); y=300+r*27
            g+=f'<path d="M{x-22} {y}a22 22 0 0 0 44 0" fill="{CREAM}" stroke="{NAVY}" stroke-width="3"/>'
    s+=f'<g clip-path="url(#n)">{g}</g>'
    # ears
    for sg in(-1,1):
        def e(dx,dy): return f'{CX+sg*dx} {dy}'
        s+=f'<path d="M{e(30,150)}C{e(34,90)} {e(52,55)} {e(84,38)}C{e(100,80)} {e(96,125)} {e(76,168)}Z" fill="{CREAM}"/>'
        s+=f'<path d="M{e(48,142)}C{e(52,102)} {e(62,78)} {e(80,62)}C{e(87,92)} {e(82,122)} {e(70,152)}Z" fill="{ORANGE}"/>'
    # head: stepped fringe, face, muzzle
    s+=f'<path d="M{CX-88} 190C{CX-88} 120 {CX+88} 120 {CX+88} 190L{CX+70} 300C{CX+62} 352 {CX-62} 352 {CX-70} 300Z" fill="{CREAM}" stroke="{NAVY}" stroke-width="4"/>'
    for i,(dx,l) in enumerate([(0,64),(18,54),(36,42),(54,28)]):
        for sg in((1,) if dx==0 else(-1,1)):
            s+=rect(CX+sg*dx-8,132+dx*.18,16,l,AMBER if i%2==0 else ORANGE)
    for sg in(-1,1):
        x=CX+sg*50
        s+=f'<path d="M{x-21} 222h42a21 21 0 0 1 -42 0z" fill="{NAVY}"/><circle cx="{x-4}" cy="229" r="4" fill="{CREAM}"/>'
        s+=line(x-26,221,x+26,221,NAVY,6)
        for k in(-16,0,16): s+=line(x+k,221,x+k*1.35+sg*3,209,NAVY,3)
    s+=f'<ellipse cx="{CX}" cy="294" rx="50" ry="40" fill="{SAND}"/>'
    s+=poly([(CX-19,272),(CX+19,272),(CX,292)],NAVY)+line(CX,290,CX,306,NAVY,4)
    s+=f'<path d="M{CX-24} 304q24 18 48 0" fill="none" stroke="{NAVY}" stroke-width="4"/>'
    # collar and the cut lead: the one joke
    s+=poly([(CX-97,392),(CX+97,392),(CX+101,424),(CX-101,424)],ORANGE)+line(CX-97,392,CX+97,392,AMBER,4)+line(CX-101,424,CX+101,424,AMBER,4)
    s+=f'<circle cx="{CX}" cy="430" r="15" fill="none" stroke="{AMBER}" stroke-width="7"/>'
    s+=rect(CX-7,443,14,62,ORANGE)
    for k in(-6,0,6): s+=line(CX+k,503,CX+k*2.1,520,ORANGE,4)
    save(OUT / "skip-ollama-llama", s)
if __name__ == "__main__":
    tower(); lift(); llama()
