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
            depth+=exp(-(x/11)**2)*max(0,990-y)*.51
            depth+=6*exp(-((abs(x)-31)/22)**2-((y-990)/7)**2)
            depth-=4*exp(-((abs(x)-33)/18)**2-((y-973)/9)**2)
            row.append((x,y,depth))
        rows.append(row)
    surface(rows,lambda j,i:(SKIN,1-.35*abs(i-16)/16))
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
