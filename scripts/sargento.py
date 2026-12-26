"""Patrol sergeant. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord, BRONZE
from capitao import helmet
from coronel import panel

SKIN, OLIVE, DARK = 'a4714b','686843','2b3323'
SAGE, KHAKI, OCHRE = '777950','ad9968','e1b95e'
HIDE, TAN, BLACK = '503321','91613c','202121'


def portrait():
    start=len(mesh.vertices)
    officer_face(colonel=True,skin=SKIN)
    profile([(895,0,0,114),(899,10,9,115),(904,14,13,117),
             (915,11,12,112),(931,8,8,109),(946,0,0,108)],SKIN,16)
    oval((0,874,105),(19,4,3),'a65f47',12)
    cord([(-28,876,99),(-14,878,105),(0,878,108),(14,878,105),(28,876,99)],
         [.2,1.5,1.6,1.5,.2],'48261d')
    for s in (-1,1):
        oval((s*11,902,113),(8,6,8),'a76546')
        oval((s*10,899,119),(4,2,2),'52281e')
        for i,c in enumerate(('281911','3b251b','503426','382318','684632')):
            cord([(s,888+i,112),(s*10,887+i*2,114),(s*26,884+i*2,108),
                  (s*38,881+i*2,100),(s*46,872+i,94),(s*48,869+i,90)],
                 [2,4.1,4,3.6,2,0],c)
    helmet(camouflage)
    pitch,yaw=-.18,.24
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def camouflage(shell):
    # Sample the cloth pattern in 3D so it joins at the rear seam and crown.
    arc=np.linspace(0,2*pi,65)
    base=np.array([[shell(t,j) for t in arc] for j in range(10)])
    rows=list(base[:3])
    for j in range(3,9):
        rows.extend(np.linspace(base[j],base[j+1],4,endpoint=False))
    rows.append(base[-1])
    def dye(j,i):
        if j<3:
            return DARK,1
        x,y,z=rows[j][i]/20
        v=sin(x+sin(z*1.6))+cos(y*1.8+sin(x*2))+sin(z-y+x*.6)
        return ('39442b' if v<-.95 else '666c40' if v<.2 else
                '968655' if v<1.2 else '56442f'),1
    surface(rows,dye)
    panel((0,1009,135),56,62,20,DARK)
    for j in range(3):
        cord([(-18,988+j*14,138),(0,998+j*14,138),(18,988+j*14,138)],3.3,OCHRE)


def tunic():
    # Ribbed high collar and folded shirt points.
    profile([(789,113,99,0),(832,93,79,0),(843,68,63,0)],DARK)
    for y,r in [(805,109),(817,102),(829,96)]:
        profile([(y,r,r-13,0),(y+4,r-2,r-15,0)],SAGE)
    profile([(483,165,134,0),(497,165,133,0)],HIDE)
    panel((0,602,125),63,42,18,BRONZE)
    panel((0,602,128),51,30,7,DARK)
    for j in range(3):
        cord([(-12,592+j*8,131),(0,598+j*8,131),(12,592+j*8,131)],1.8,KHAKI)
    for s in (-1,1):
        surface([[(s*56,757,127)]*2,[(s*12,800,110),(s*97,815,84)]],DARK,1,s<0)
        cord([(s*12,800,110),(s*56,757,127),(s*97,815,84)],2,KHAKI)
        # Padded webbing with stitched edges and two-piece brass adjusters.
        path=[(94,579,99),(105,679,103),(113,756,102),(128,805,80),
              (134,822,20),(125,808,-70),(86,713,-102),(65,592,-110)]
        web=[[(s*(x+k),y,z+k*t) for k in (-18,0,18)]
             for (x,y,z),t in zip(path,(-.43,-.42,-.44,-.53,0,.5,.4,.4))]
        surface(web,HIDE,1,s<0)
        for k in (0,2):
            cord([r[k] for r in web],2.6,TAN)
        for x,y in [(115,771),(105,681)]:
            panel((s*x,y,113),44,25,14,BRONZE,-s*.42)
            panel((s*x,y,117),32,15,8,HIDE,-s*.42)
            cord([(s*(x+k),y,119-k*.42) for k in (-19,19)],2,KHAKI)
        for y in (709,724,739):
            oval((s*110,y,106),(3,3,3),BLACK,6)
        # Pleated chest pocket with a flap and snap.
        panel((s*53,701,125),72,88,28,OLIVE,-s*.2)
        panel((s*53,691,129),17,62,8,SAGE,-s*.2)
        panel((s*53,731,133),74,28,11,DARK,-s*.2)
        oval((s*53,725,134),(6,6,4),BRONZE,8)
        for x in (77,116):
            z=136-(x-77)*.43
            panel((s*x,581,z),37,83,48,HIDE,-s*.43)
            panel((s*x,599,z+6),38,36,11,TAN,-s*.43)
            panel((s*x,584,z+9),13,39,6,HIDE,-s*.43)
            oval((s*x,570,z+11),(5,5,3),BRONZE,8)
        # Shoulder loop and button.
        cord([(s*120,811,57),(s*156,826,31),(s*194,818,10)],11,DARK,8)
        oval((s*142,828,43),(7,6,8),BRONZE,8)
    # Identification chain and stamped tags.
    cord([(-63,828,70),(-39,802,110),(-5,783,135),(39,802,110),(63,828,70)],2,'a9a596')
    for x,y in [(-11,770),(2,766)]:
        panel((x,y,141+x*.25),18,34,4,'a5a297')
        for i in range(3):
            panel((x,y-7+i*6,143+x*.25),11,2,3,'575648')


def sleeve(s,shoulder,elbow):
    # Wrap the stripes around the angled sleeve, keeping them on the arm in duels.
    axis=elbow-shoulder
    unit=axis/np.linalg.norm(axis)
    front=np.array([s*.69,0,.72])
    front-=np.dot(front,unit)*unit
    front/=np.linalg.norm(front)
    side=np.cross(unit,front)
    def badge(t,u,h=0):
        return shoulder+axis*t+(72-16*t+h)*(front*cos(u)+side*sin(u))
    levels=[(.04,.49),(.4,.49),(.49,.29),(.56,0)]
    rows=[[badge(t,a) for a in np.linspace(-w,w,11)] for t,w in levels]
    surface(rows,DARK)
    cord(rows[0],1.8,KHAKI)
    for k in (-1,1):
        cord([badge(t,k*w) for t,w in levels],1.8,KHAKI)
    for j in range(3):
        cord([badge(.108+j*.102+abs(a)*.22,a,3) for a in np.linspace(-.36,.36,9)],
             4,OCHRE,6)


def gloves(s,elbow,wrist):
    for t,u,r,c in [(.53,.95,51,DARK),(.53,.58,53,SAGE),(.72,.88,52,HIDE),(.86,.91,51,TAN)]:
        cord([elbow+(wrist-elbow)*v for v in (t,u)],[r,r-1],c,14)
    for j in range(4):
        x=(-145 if s<0 else 90)+15*j
        y=682-.248*x
        cord([(x-8,y-20,167),(x-7,y-34,192),(x-4,y-27,219),
              (x,y-9,228),(x+3,y+7,228),(x+4,y+14,221)],
             [11,12,10,9,8,4],'70482e' if j<3 else '64412b',8)
        cord([(x-4,y-12,237),(x+4,y-14,237)],1,TAN,5)
    x=90*s
    y=682-.248*x
    cord([(x+s*23,y+9,157),(x+18*s,y+29,173),(x+10*s,y+36,192),
          (x,y+30,207),(x-5*s,y+24,212)],[14,14,11,9,4],TAN,8)


def equipment():
    # Raised trim for the original game prop.
    def pt(x,h=0,z=189):
        return (x+.24*h,682-.248*x+.97*h,z)
    for x,r,w,c in [(-311,18,18,BLACK),(-283,17,5,'534e47'),(-228,28,9,DARK),
                    (-176,30,11,'655749'),(-164,34,7,BLACK),(-57,36,9,BLACK),
                    (56,34,10,HIDE),(161,36,14,HIDE)]:
        cord([pt(x),pt(x+w)],r,c,14)
    for x in (-86,-76,29,38):
        cord([pt(x,62),pt(x+6,62)],20,'5c5f51',12)
    for x in (-76,-65,-54,-43):
        cord([pt(x,-18,223),pt(x,18,223)],3,'31362c')
    panel((9,634,210),49,95,38,BLACK)
    for x in (-5,9,23):
        cord([(x,595,211),(x,647,211)],2,'58594f')
    start=len(mesh.vertices)
    panel((9,687,222),85,33,21,'46493f')
    panel((7,687,225),48,11,6,BLACK)
    for x in (-25,41):
        oval((x,686,224),(4,4,3),'959177',8)

    angle=-.243
    rot=np.array([[cos(angle),-sin(angle),0],[sin(angle),cos(angle),0],[0,0,1]])
    pivot=np.array([.009,.687,.189])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)-[0,.007,0]
        mesh.normals[i]=rot@mesh.normals[i]
