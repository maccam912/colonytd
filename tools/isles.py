"""Paint the archipelago. Run from the project root with Pillow and numpy installed."""
from PIL import Image, ImageDraw
import numpy as np
import json, random
from pathlib import Path

# Each pair of digits gives a column (hexadecimal), then a row.
# Each string is a continuous road ending in the common lighthouse.
roads = [
    ['04 24 22 52 55 85 83 b3'],
    ['02 32 35 65 62 92 95 b5'],
    ['05 25 21 61 64 94 92 b2'],
    ['02 42 45 85 83 b3','06 26 25 45 85 83 b3'],
    ['01 31 35 75 72 a2 a4 b4','06 16 13 33 35 75 72 a2 a4 b4'],
    ['05 45 42 82 85 b5','01 21 22 42 82 85 b5'],
    ['03 33 31 81 85 b5','06 56 53 83 85 b5'],
    ['01 51 55 95 92 b2','06 36 33 53 55 95 92 b2'],
    ['06 36 31 71 74 a4 a6 b6','01 11 13 33 31 71 74 a4 a6 b6'],
    ['02 22 25 65 61 91 94 b4','06 46 45 65 61 91 94 b4'],
    ['01 31 34 74 72 b2','06 96 92 b2'],
    ['01 41 43 83 85 b5','06 66 63 83 85 b5','03 83 85 b5'],
    ['01 21 24 54 51 a1 a5 b5','06 76 71 a1 a5 b5'],
    ['05 35 32 82 86 b6','01 51 52 82 86 b6'],
    ['02 62 65 a5 a3 b3','06 26 24 64 65 a5 a3 b3'],
    ['01 31 33 73 76 a6 a4 b4','06 56 53 73 76 a6 a4 b4','80 82 a2 a4 b4'],
    ['06 46 41 81 84 b4','02 22 23 43 41 81 84 b4'],
    ['03 23 21 61 65 a5 a2 b2','06 46 44 64 65 a5 a2 b2'],
    ['01 21 25 75 72 b2','04 54 55 75 72 b2','37 36 96 92 b2'],
    ['02 42 45 95 91 b1','06 26 24 44 45 95 91 b1','60 63 93 91 b1'],
    ['06 36 32 62 65 b5','01 11 14 34 32 62 65 b5','90 92 a2 a5 b5'],
    ['01 41 44 74 72 a2 a6 b6','06 26 24 74 72 a2 a6 b6','67 66 86 82 a2 a6 b6'],
    ['02 22 26 66 61 a1 a4 b4','05 45 46 66 61 a1 a4 b4','30 31 61 a1 a4 b4'],
    ['01 31 33 83 85 b5','06 56 53 83 85 b5','70 71 a1 a5 b5']
]
# grass shadow, grass, sun, tip, deep fir, fir, accent flower
palettes = [
 '358766 6bab59 91bf5b bdda68 164758 26715a fff3b5',
 '98614c c68746 e7a650 fed66d 613a4d a54339 ffe6ad',
 '267370 469575 78af78 abd489 1c4654 246969 fd9a91',
 '497796 73a7b4 a3cad0 eaf4ed 243d5b 38607a fcf9ef',
 '67517b 956786 bd8992 edb48b 303453 69456b ffe0b4',
 '415882 59729a 738dac a7c7c9 212853 4a4f84 ffcb60'
]
def rgb(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)])
def shade(h,s): return tuple(np.clip(rgb(h)*s,0,255).astype(int))
def paint(n):
    rng=random.Random(7882+n)
    rand, choice = rng.randint, rng.choice
    routes = []
    for line in roads[n]:
        pts=[]
        for p in line.split():
            a,b=int(p[0],16),int(p[1])
            if pts:
                x,y=pts[-1]
                assert a==x or b==y
                while x!=a or y!=b:
                    x+=(a>x)-(a<x)
                    y+=(b>y)-(b<y)
                    pts.append((x,y))
            else: pts.append((a,b))
        assert len(set(pts))==len(pts)
        routes.append(pts)
    path=set().union(*routes)
    assert len({r[-1] for r in routes})==1
    cells={}
    shore=[]
    for y in range(8):
        for x in range(13):
            rim=(x==0 or x==12)+(y==0 or y==7)
            if (x,y) in path: kind='road'
            elif rim==2 or (rim and rand(0,4)<(3 if x in (0,12) else 2)): continue
            elif rand(0,100)<(14 if min(abs(x-i)+abs(y-j) for i,j in path)<=1 else 38):
                kind=choice(['fir','fir','rock'])
            else: kind='land'
            cells[x,y]=kind
    for kind in ['fir','rock']:
        while list(cells.values()).count(kind)<4:
            p=choice([p for p,v in cells.items() if v=='land'])
            cells[p]=kind
    for x,y in list(cells):
        if cells[x,y]=='land' and any((x+dx,y+dy) not in cells for dx,dy in [(1,0),(0,1),(-1,0),(0,-1)]):
            cells[x,y]='shore'
    # Signed distance field. Ragged scalloped coast with exposed rock strata.
    W,H=720,480
    Y,X=np.mgrid[0:H,0:W]
    land=np.full((H,W),500.)
    track=land.copy()
    for x,y in cells:
        cx,cy=x*48+72,y*48+72
        a=np.s_[cy-48:cy+49,cx-48:cx+49]
        dx,dy=X[a]-cx,Y[a]-cy
        land[a]=np.minimum(land[a],(abs(dx)**4+abs(dy)**4)**.25-26)
        if cells[x,y]=='road': track[a]=np.minimum(track[a],np.hypot(dx,dy)-15)
    for way in routes:
        for (x,y),(i,j) in zip(way,way[1:]):
            for t in [12,24,36]:
                cx,cy=72+48*x+(i-x)*t,72+48*y+(j-y)*t
                a=np.s_[cy-24:cy+25,cx-24:cx+25]
                track[a]=np.minimum(track[a],np.hypot(X[a]-cx,Y[a]-cy)-15)
    ng=np.random.default_rng(n)
    def noise(size):
        r=Image.fromarray(ng.integers(0,255,(H//size,W//size),dtype=np.uint8))
        return np.array(r.resize((W,H),Image.Resampling.BILINEAR))/127.-1
    tex=noise(13)*2+noise(5)+noise(2)*.65
    inside=(land<1)
    for offset in (2,4,6,8):
        valid=inside.copy()
        for axis in (0,1):
            valid &= np.roll(inside,offset,axis=axis) & np.roll(inside,-offset,axis=axis)
        land[valid]=np.minimum(land[valid],-offset*1.55)
    land+=tex*2+noise(25)*3
    track+=tex*.8
    out=np.zeros((H,W,4),dtype=np.uint8)
    def put(mask,h,alpha=255): out[mask,:3]=rgb(h);out[mask,3]=alpha
    pal=palettes[n//4].split()
    put(land<29,'2eb1b0',80)
    put(land<20,'35c9bf',115)
    put(land<16,'a4e7d3',220)
    put(land<13,'63c6bb')
    for k,c in [(13,'1b3b51'),(10,'375169'),(8,'6e7983'),(5,'997d68'),(3,'ebc384'),(1,'fada96')]:
        put(np.roll(land,k,axis=0)<0,c)
    put(land<0,pal[0]); put(land<-3,pal[1])
    put((land<-5)&(tex+noise(36)>-.7),pal[2])
    put((land<-6)&(tex>1.75),pal[3])
    put(track<3,'997357');put(track<1,'cb9863');put(track<0,'e2b474')
    put((track<-2)&(tex>.05),'ecc484')
    img=Image.fromarray(out)
    d=ImageDraw.Draw(img)
    for _ in range(6300):
        x,y=rand(20,W-20),rand(20,H-20)
        if track[y,x]<0:
            col=choice(['#daab70','#c58d5c','#f7d89a'])
            d.line((x,y,x+rand(1,4),y),col)
            if rand(0,4)==0:d.line((x+1,y-1,x+4,y-1),'#f2cc90')
        elif land[y,x]<-3:
            c='#'+choice(pal[1:4])
            d.line((x,y,x+rand(1,4),y),c)
            if rand(0,8)==0:
                d.line((x,y,x-1,y-2),'#'+pal[0])
                d.line((x+1,y,x+2,y-3),'#'+pal[1])
                if rand(0,3)==0: d.rectangle((x-1,y-3,x,y-2),'#'+choice([pal[6],'ffe67a','ff9d71']))
        elif 14<land[y,x]<27:
            d.line((x,y,x+rand(1,6),y),'#91e6da')
    # clumps of evergreen and basalt. Keep the middle visible for resource taps.
    for (i,j),kind in cells.items():
        x,y=72+i*48,72+j*48
        if kind not in ('fir','rock'): continue
        d.ellipse((x-21,y-6,x+22,y+16),shade(pal[0],.85))
        def pine(x,y,s):
            d.rectangle((x-2,y-13,x+2,y),'#5a3d37')
            for h,w in [(6,13),(14,10),(21,7)]:
                a,b=int(w*s),y-int(h*s)
                for u,c in [(0,'#'+pal[4]),(-4,'#'+pal[5])]:
                    d.polygon([(x-a,b+u),(x-a+3,b+u-2),(x,b-a-5+u),(x+a,b+u-1),(x+3,b+u-2),(x,b+u+1)],c)
                d.polygon([(x-a+2,b-5),(x,b-a-8),(x-1,b-9)],shade(pal[5],1.37))
                if n//4==3:d.polygon([(x-a+2,b-5),(x,b-a-10),(x+a-3,b-8),(x,b-12)],'#d2eeee')
        if kind=='fir':
            pine(x-6,y+5,1.14);pine(x+10,y+12,.87);pine(x-12,y+16,.65)
        else:
            for xx,yy,a in [(x+4,y+4,16),(x-10,y+10,10),(x+11,y+13,7)]:
                b=a//2
                d.polygon([(xx-a,yy-3),(xx-b,yy-a-3),(xx+3,yy-a-5),(xx+a,yy-b),(xx+a-1,yy),(xx,yy+4)],'#3f495b')
                d.polygon([(xx-a+2,yy-4),(xx-b,yy-a-2),(xx+3,yy-a-4),(xx+b,yy-b),(xx+3,yy+1)],'#778998')
                d.polygon([(xx-a+1,yy-4),(xx-b,yy-a-3),(xx+3,yy-a-4),(xx+2,yy-a+1),(xx-b,yy-b)],'#c4d5c8')
    img.save('assets/isles/%02d.png'%n)
    return dict(tiles={str(y*13+x):k for (x,y),k in cells.items()},paths=[[y*13+x for x,y in r] for r in routes])
if __name__=='__main__':
    maps=[paint(i) for i in range(len(roads))]
    Path('scripts/chart.gd').write_text('# Painted by tools/isles.py\nextends RefCounted\nconst MAPS = [\n'+',\n'.join(json.dumps(m) for m in maps)+'\n]\n')
