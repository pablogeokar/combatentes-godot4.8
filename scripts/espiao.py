"""Masked spy. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi, exp
import numpy as np
import build_sentinel as mesh
from marechal import surface, oval, profile, cord
from coronel import panel

INK, NAVY, SLATE = '101622','233147','3c516a'
STEEL, SILVER, TEAL = '758ca0','c6d4d7','39767b'
HIDE, TAN, BRASS = '462d26','855439','ca934d'
SKIN, SHADE = 'ae704f','713e2d'


def portrait():
    start=len(mesh.vertices)
    hood()
    oval((0,958,61),(98,102,102),INK,20)
    # Exposed strip of skin with a raised brow ridge and a tapered nose bridge.
    rows=[]
    for y,w,z in [(928,68,158),(948,79,168),(960,80,172),(970,81,171),
                  (981,81,173),(990,78,176),(1003,73,172),(1026,54,158),(1042,28,132)]:
        row=[]
        for x in np.linspace(-w,w,33):
            depth=z-42*(x/80)**2
            depth+=exp(-(x/11)**2)*min(30,max(0,990-y))*.51
            depth+=6*exp(-((abs(x)-31)/22)**2-((y-990)/7)**2)
            depth-=4*exp(-((abs(x)-33)/18)**2-((y-973)/9)**2)
            row.append((x,y,depth))
        rows.append(row)
    surface(rows,lambda j,i:(INK if j>6 else SKIN,1-.35*abs(i-16)/16))
    for s in (-1,1):
        def line(points,r,c):
            cord([(s*x,y,z) for x,y,z in points],r,c)
        eye=len(mesh.vertices)
        oval((s*32,973,164),(21,9,6),SHADE,14)
        oval((s*32,973,166),(18,7,5),'f1e3c9',14)
        oval((s*30,973,171),(7,7,2.5),'274848',12)
        oval((s*30,973,173),(4,4.5,1.5),'0a131b',10)
        oval((s*30-2,976,174),(1.8,1.8,1),'fffefa',6)
        line([(12,972,169),(23,977,172),(38,979,171),(51,976,165),(56,975,160)],
             [.3,2,2.5,1.6,.2],'422722')
        line([(14,971,169),(28,966,171),(42,966,168),(52,972,163)],
             [.5,2,2,.2],'ca8966')
        for i in range(eye,len(mesh.vertices)):
            mesh.vertices[i][2]-=.42*(abs(mesh.vertices[i][0])-.032)
            n=mesh.normals[i]
            n[0]+=.42*s*n[2]
            n/=np.linalg.norm(n)
        line([(8,984,178),(19,987,178),(39,994,170),(54,994,155),(63,991,147)],
             [3,5,5,3,0],'241b1d')
        line([(20,962,171),(37,959,164),(52,964,154),(61,969,147)],
             [.2,1.2,1,0],SHADE)
        line([(6,984,176),(9,995,177),(13,1001,171)],[.2,1.3,0],SHADE)
    mask()
    pitch=-.12
    rot=np.array([[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def hood():
    # Mirrored loft from the back of the hood to the peaked opening.
    outer=mesh.loop([(0,1116,-7),(32,1099,-14),(63,1063,-20),(87,1021,-25),
                     (113,981,-17),(119,950,-8),(106,919,0),(76,896,22),
                     (38,878,39),(0,873,48)])
    rim=mesh.loop([(0,1069,129),(30,1046,149),(53,1018,168),(67,990,177),
                   (87,963,180),(92,945,174),(80,927,163),(62,913,167),
                   (31,899,176),(0,883,181)])
    back=np.array([0,977,-142])
    rows=[np.tile(back,(len(rim),1)),outer*.43+back*.57-[0,0,43],
          outer*.78+back*.22-[0,0,44],outer]
    for t in (.27,.53,.77,.92,1.0):
        row=outer*(1-t)+rim*t
        row[:,0]*=1+.1*sin(pi*t)
        row[:,1]+=sin(pi*t)*(12+5*np.cos(np.arange(len(row))*pi/1.5))
        rows.append(row)
    surface(rows,lambda j,i:(SLATE,.91+.09*cos(i*2.1+j*.55)),.8,True)
    inside=rim*.88+np.array([0,966,156])*.12
    surface([rim,inside,inside-[0,0,65]],INK,1,True)
    cord(rim,3.8,STEEL)
    cord(inside,2,TEAL)
    for i in (2,5,7,11,13,16):
        oval(rim[i]+[0,0,3],(3.5,3.5,3.5),BRASS,8)
    for i in (0,3,15):
        cord([r[i] for r in rows[1:]],1.6,NAVY)


def mask():
    rows=[]
    for y,w,z,fold in [(864,55,126,9),(888,69,165,12),(908,78,186,8),
                       (917,81,181,12),(927,82,189,10),(939,83,186,6),
                       (949,83,192,7),(960,81,195,-9)]:
        row=[]
        for u in np.linspace(-1,1,25):
            row.append((u*w,y+fold*abs(u),z-48*u*u-13*abs(u)))
        rows.append(row)
    surface(rows,lambda j,i:([INK,NAVY,SLATE,NAVY,SLATE,NAVY,NAVY,INK][j],1))
    cord(rows[-1],2.4,INK)
    cord(rows[4],1.4,'55657a')
    for s in (-1,1):
        for j in range(3):
            cord([(s*16,938-j*9,184),(s*34,941-j*9,176),(s*52,943-j*9,160)],
                 [1,2,1],INK,5)


def emblem(x,y,z,r):
    # An almond-shaped silver clasp around a teal iris.
    for s in (-1,1):
        cord([(x+r*t,y+s*r*.47*(1-t*t),z-3*t*t) for t in np.linspace(-1,1,11)],
             2.4,SILVER,5)
    oval((x,y,z),(r*.36,r*.38,4),TEAL,10)
    oval((x,y,z+3),(r*.14,r*.31,3),INK,8)
    oval((x-3,y+3,z+6),(1.7,1.7,1),SILVER,6)


def tunic():
    # Cowl converging below the face, with layered folds at the shoulders.
    rows=[]
    for j,(h,w,d,c) in enumerate([(772,129,113,1),(790,147,128,3),(798,136,119,6),
          (815,142,130,9),(823,128,116,11),(844,128,122,15),(855,110,115,18),
          (878,109,126,23),(898,96,122,26),(901,62,88,33)]):
        row=[]
        for t in np.linspace(0,2*pi,41):
            y=h+10*sin(t*2+j*.9)-max(0,cos(t))**6*(26-j*2)
            row.append((w*sin(t),y,c+d*cos(t)))
        rows.append(row)
    surface(rows,lambda j,i:([INK,SLATE,NAVY,SLATE,INK,NAVY,SLATE,NAVY,INK,INK][j],1))
    for j,c in [(1,STEEL),(3,TEAL),(5,INK),(7,STEEL)]:
        cord(rows[j],2,c)
    profile([(440,167,135,0),(457,165,133,0)],INK)
    profile([(454,167,135,0),(458,166,134,0)],TEAL)
    # Fitted skirt seams and two crossed belts under the clasp.
    for s in (-1,1):
        cord([(s*88,451,111),(s*70,522,105),(s*58,583,101)],2,STEEL)
        cord([(s*82,452,114),(s*65,521,108),(s*53,582,103)],2,INK)
        for j in range(3):
            y=643+j*34
            cord([(0,y,119),(s*50,y+8,111),(s*87,y+16,101),(s*120,y+22,85)],4,INK)
        path=[(-101,606,95),(-70,644,119),(0,706,133),(74,763,124),
              (129,799,82),(145,817,16),(132,804,-67)]
        web=[[(s*(x+u),y-u*.48,z-u*x*.004+6*s) for u in (-14,0,14)]
             for x,y,z in path]
        surface(web,HIDE,1,s<0)
        for k in (0,2):
            cord([p[k] for p in web],2,TAN)
        panel((s*105,586,116),62,80,42,HIDE,-s*.46)
        panel((s*105,604,122),64,38,10,'714632',-s*.46)
        panel((s*105,589,128),16,44,9,INK,-s*.46)
        oval((s*105,575,130),(6,6,4),BRASS,8)
        for j in range(3):
            oval((s*(82+j*10),771+j*7,119-j*6+6*s),(4,4,4),BRASS,6)
    profile([(577,151,118,0),(628,150,118,0)],INK)
    for y in (579,623):
        profile([(y,152,120,0),(y+3,152,120,0)],STEEL)
    panel((0,602,129),61,41,15,STEEL)
    panel((0,602,133),51,32,8,INK)
    panel((0,602,137),29,6,6,BRASS)
    oval((0,710,138),(38,32,8),STEEL,16)
    oval((0,710,143),(35,29,8),INK,16)
    emblem(0,710,152,29)


def glove(s,elbow,wrist):
    # Layered leather vambraces with two bands and a silver rim.
    for t,u,r,c in [(.39,.95,53,INK),(.38,.43,55,STEEL),(.46,.58,54,HIDE),
                    (.69,.82,52,HIDE),(.87,.91,51,TEAL),(.92,.98,50,INK)]:
        cord([elbow+(wrist-elbow)*v for v in (t,u)],[r,r-1],c,16)
    if s>0:
        for j in range(4):
            x=160+j*16
            cord([(x,509,111),(x,492,143),(x,467,140),(x,450,125),(x,454,106)],
                 [11,11,10,9,4],INK,8)
            oval((x,489,151),(6,9,3),SLATE,8)
        cord([(154,516,119),(148,499,138),(158,485,149),(170,481,151)],
             [13,14,10,4],NAVY,8)
    else:
        for j in range(4):
            d=-22+15*j
            cord([grip(d,-31,-21),grip(d,-34,3),grip(d,-22,20),
                  grip(d,0,28),grip(d,17,22),grip(d,23,9)],
                 [10,11,10,9,8,4],INK,8)
            oval(grip(d,-19,29),(6,7,3),SLATE,8)
        cord([grip(21,25,-19),grip(26,31,4),grip(15,24,23),
              grip(5,13,32),grip(0,8,33)],[14,13,12,10,4],NAVY,8)


def grip(d,h,z):
    return (9+.755*d-.656*h,632+.656*d+.755*h,208+z)


def dagger():
    # Wrapped grip, flared quillons and a faceted two-tone blade.
    cord([grip(-99,0,0),grip(81,0,0)],16,HIDE,12)
    for d in range(-91,72,13):
        cord([grip(d,0,0),grip(d+4,0,0)],17.5,TAN,10)
    for d in (-96,64):
        cord([grip(d,0,0),grip(d+9,0,0)],19,STEEL,12)
    oval(grip(-101,0,0),(19,19,19),STEEL,12)
    oval(grip(-101,0,15),(10,10,5),TEAL)
    for s in (-1,1):
        cord([grip(81,0,0),grip(81,28*s,0),grip(88,48*s,0),grip(99,59*s,0)],
             [13,9,6,2],SILVER,8)
    oval(grip(81,0,0),(21,21,17),INK,12)
    oval(grip(81,0,14),(15,15,6),BRASS,10)
    oval(grip(81,0,19),(10,10,5),TEAL,10)
    rows=[]
    for d,w in [(88,16),(106,28),(130,25),(244,15),(304,7),(337,0)]:
        rows.append([grip(d,w*h,w*z) for h,z in [(1,0),(.7,.2),(.11,.46),
                     (0,.4),(-.11,.46),(-.7,.2),(-1,0),(-.7,-.2),(0,-.45),(.7,-.2),(1,0)]])
    colors=[SILVER,'e2ecef','97b5ca',TEAL,'7095ad',STEEL,SILVER,STEEL,SLATE,STEEL,SILVER]
    surface(rows,lambda j,i:(colors[i],1),.2)
