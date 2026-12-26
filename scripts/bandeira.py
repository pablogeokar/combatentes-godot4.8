"""Fortress and double-sided embroidered standard for the flag miniature."""
from math import sin, cos, pi
import numpy as np
from build_sentinel import rings, patch, stud

GOLD, LIGHT, BRASS = "edb850", "ffe19a", "a36b2c"
DARK, NAVY, WOOD = "352e2a", "17273b", "613c27"
STONE = ["94836c","ab977a","a48e73","b09c80"]
X = -.156


def brick(x,y,z,w,h,d,col):
    # Bevel the top and bottom, leaving mortar visible between stones.
    b = min(.005,h*.24,d*.22,w*.22)
    patch([[(x+i*rw/2,y+dy,z+k*rd/2) for i,k in [(1,1),(1,-1),(-1,-1),(-1,1),(1,1)]]
           for dy,rw,rd in [
        (0,0,0),(0,w-b,d-b),(b,w,d),(h-b,w,d),(h,w-b,d-b),(h,0,0)]],
        col,0)


def keep():
    brick(0,.11,0,.473,.025,.473,"625544")
    brick(0,.134,0,.447,.013,.447,BRASS)
    brick(0,.146,0,.395,.151,.395,"594d41")
    for j in range(3):
        y = .146+.049*j
        r = .219-.005*j
        for s in (-1,1):
            for axis in (0,1):
                n = 4+(j+axis)%2
                width = (2*r-.054*axis)/n
                for i in range(n):
                    p = (i-(n-1)/2)*width
                    a = s*(r-.014)
                    col = STONE[(i+2*j+axis)%4]
                    if axis:
                        brick(a,y,p,.028,.048,width-.002,col)
                    else:
                        brick(p,y,a,width-.002,.048,.028,col)
    brick(0,.292,0,.44,.021,.44,"cfb991")
    for s in (-1,1):
        for i in (-1,0,1):
            brick(.159*i,.312,.161*s,.098,.059,.092,"b19d83")
            brick(.159*i,.37,.161*s,.105,.012,.099,"d8bf97")
        brick(.16*s,.312,0,.092,.059,.098,"baa688")
    # Arched portcullis on the front and back.
    for s in (-1,1):
        z = s*.222
        brick(0,.143,z,.112,.088,.012,DARK)
        stud((0,.229,z),(.055,.054,.008),DARK,16)
        for i in range(-2,3):
            brick(.019*i,.145,s*.231,.008,.128-.007*i*i,.009,BRASS)
        for y in (.178,.222):
            brick(0,y,s*.235,.106,.009,.008,GOLD)
        for k in (-1,1):
            brick(k*.06,.144,z,.021,.085,.033,"dfc79e")
        for i in range(9):
            angles = np.linspace(i*pi/9+.014,(i+1)*pi/9-.014,3)
            patch([[(r*cos(a),.229+r*sin(a),s*d) for a in angles]
                   for r,d in [(.05,.218),(.05,.241),(.071,.241),(.071,.211)]],
                  GOLD if i==4 else "dfc79e",0,s>0)


def pole():
    def turn(profile,color,n=16):
        rings([(h,r,r) for h,r in profile],color,(X,0,0),n)
    turn([(.311,.025),(1.066,.015)],WOOD)
    for y,r in [(.314,.042),(.37,.033),(.61,.026),(.648,.026),(.819,.024),(1.012,.023),(1.05,.028)]:
        turn([(y,r*.7),(y+.004,r),(y+.018,r),(y+.022,r*.68)],GOLD)
    turn([(1.071,.016),(1.088,.039),(1.162,0)],GOLD,6)
    stud((X,1.092,.031),(.012,.014,.007),NAVY)


def build(section=lambda name: None):
    section("Fortaleza")
    keep()
    section("Mastro")
    pole()
    tassels()
    section("Seda e galões")
    cloth()
    section("Brasão alado")
    crest()


def silk(u,v,depth=0):
    # Fixed hoist, with a deeper rolling fold towards the free edge.
    wave = 8*u+.85*v
    return (X+.012+.478*u+.012*u*sin(5*v),
            .652+.378*v-.061*u+.024*sin(8*u)*(.65+.35*v)+.01*u*sin(6*v),
            (.047+.024*u)*(sin(wave)-sin(.85*v)*(1-u)**6)+.013*u*sin(14*u-3*v)+depth)


def cloth():
    for s in (-1,1):
        def panel(a,b,c,d,color,n,m):
            patch([[silk(u,v,s*.002) for u in np.linspace(a,b,n+1)]
                   for v in np.linspace(c,d,m+1)],color,1,s<0)
        panel(.06396,.93604,.078,.922,"384d35",36,14)
        for k in (0,1):
            for a,b,col in [(0,.032,GOLD),(.032,.063,NAVY),(.063,.078,LIGHT)]:
                c,d = (a,b) if not k else (1-b,1-a)
                panel(0,1,c,d,col,40,1)
                panel(a*.82 if not k else 1-b*.82,b*.82 if not k else 1-a*.82,
                      .078,.922,col,2,14)
    for v in (0,1):
        patch([[silk(u,v,t) for u in np.linspace(0,1,41)] for t in [-.002,.002]],
              GOLD,1,v==0)
    patch([[silk(1,v,t) for v in np.linspace(0,1,21)] for t in [-.002,.002]],GOLD,1)


def crest():
    for s in (-1,1):
        for w in (-1,1):
            for i in range(4):
                def feather(t,h):
                    y = .337+i*.082+.072*h
                    u = .5+w*(.099+t*(.128+i*.043+.032*h))
                    return silk(u,y+.14*t**1.6+.01*t*i,s*.005)
                patch([[feather(t,h) for t in np.linspace(0,1,13)]
                       for h in (0,.24,1)],lambda j,k: ([BRASS,GOLD,LIGHT][j],1),1,s*w<0)
        for scale,col,z in [(1,GOLD,.008),(.86,NAVY,.011)]:
            profile = [(0,-.284),(.068,-.23),(.123,-.136),(.145,-.044),(.15,.178)]
            patch([[silk(.5+scale*r*t,.5+scale*(y+.052*(1-abs(t))*max(0,y)/.178),s*z)
                    for t in np.linspace(-1,1,17)] for r,y in profile],col,1,s<0)
        # Faceted five-point star, mirrored on the reverse.
        for i in range(10):
            edge = []
            for k in (i,i+1):
                r = .111 if k%2==0 else .049
                edge.append(silk(.5+r*sin(k*pi/5),.5+1.24*r*cos(k*pi/5),s*.017))
            patch([edge,[silk(.5,.5,s*.03)]*2],LIGHT if i%2==0 else GOLD,0,s>0)
        for u in (.126,.874):
            for v in (.166,.834):
                patch([[silk(u+x,v+y,s*.006) for x in (-r,r)]
                       for r,y in [(0,-.044),(.033,0),(0,.044)]],GOLD,0,s<0)


def tassels():
    for s in (-1,1):
        x,y,z = X-.071-.022*s,.775-.046*s,.029*s
        patch([[(X+(x-X)*(1-(1-t)**4)+.006*sin(a),
                 1.06+(y-1.06)*t,z*t+.006*cos(a))
                for a in np.linspace(0,2*pi,9)] for t in np.linspace(1,0,19)],GOLD,1)
        stud((x,y,z),(.017,.021,.017),GOLD)
        rings([(-.104,0,0),(-.102,.026,.026),(-.093,.024,.024),(-.02,.012,.012)],
              lambda j,i: (GOLD if i%2 else BRASS,1),(x,y,z),16)
        rings([(-.031,.016,.016),(-.018,.016,.016),(-.014,.011,.011)],NAVY,(x,y,z),12)
