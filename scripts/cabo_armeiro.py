"""Workshop corporal. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord
from coronel import panel
from capitao import helmet

SKIN, SAND, CANVAS = 'bd8460','b1996e','897653'
HIDE, TAN, DARK = '52311f','97603a','282521'
BRASS, LIGHT, RED = 'c58c42','efd39b','a63229'
STEEL, IRON, EDGE = '9fa8aa','505a5d','d5d8ca'


def portrait():
    start=len(mesh.vertices)
    officer_face(youthful=True,skin=SKIN)
    profile([(897,0,0,113),(900,10,7,115),(905,12,12,116),
             (915,9,11,111),(932,7,8,109),(946,0,0,108)],SKIN,16)
    for s in (-1,1):
        oval((s*10,903,113),(8,6,8),'ad6848')
        oval((s*9,900,119),(3.5,1.8,2),'673724')
        cord([(s*4,898,110),(s*5,891,108),(s*7,886,107)],[2,1.5,.2],'cf926e')
        cord([(0,883,107),(s*7,885,108),(s*18,883,104),(s*26,880,100)],
             [1.5,2.6,2,0],'98533e')
        cord([(s*18,920,105),(s*34,917,105),(s*52,919,98)],[0,1,0],'93563e')
        for x,y,z in [(32,909,106),(39,906,105),(45,910,103),(50,907,100)]:
            oval((s*x,y,z),(1.3,1.1,1.1),'8c5035',6)
    oval((0,877,104),(19,4,4),'b87156',14)
    cord([(-27,880,100),(-12,880,106),(0,880,108),(12,880,106),(27,880,100)],
         [.3,1.2,1.6,1.2,.3],'582d20')
    helmet(goggles)
    pitch,yaw=-.18,.1
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def goggles(shell):
    arc=np.linspace(0,2*pi,49)
    surface([[shell(t,j) for t in arc] for j in range(10)],
            lambda j,i:(HIDE if j<3 else CANVAS,1))
    surface([[shell(t,j,5) for t in arc] for j in (4,5)],HIDE)
    for j in (4,5):
        cord([shell(t,j,6) for t in arc],2,TAN)
    cord([(-17,1015,139),(0,1020,142),(17,1015,139)],6,BRASS,8)
    for s in (-1,1):
        x=s*49
        panel((s*95,1014,107),23,31,34,HIDE,-s*.8)
        cord([(s*99,998,94),(s*99,1030,94)],4,BRASS)
        # Recessed glass, rubber eye cups and turned brass rims.
        def ring(levels,color):
            surface([[(x+r*cos(a),1014+r*sin(a),z-s*.22*r*cos(a)) for a in arc]
                     for r,z in levels],color)
        ring([(0,79),(40,83),(46,103),(46,127),(42,135)],DARK)
        ring([(43,126),(44,134),(41,143),(36,144),(33,138)],BRASS)
        ring([(36,143),(34,143),(32,139)],LIGHT)
        ring([(34,137),(28,141),(17,144),(0,145)],
             lambda j,i:('24516a' if sin(i*pi/24)>0 else '326c79',.88+j*.04))
        for a in np.linspace(0,2*pi,8,endpoint=False):
            oval((x+39*cos(a),1014+39*sin(a),144-s*8.6*cos(a)),(2,2,2),LIGHT,6)
        for k in (-9,2):
            cord([(x+k-10,1008,146-s*.22*(k-10)),(x+k+7,1030,145-s*.22*(k+7))],
                 [2.5,1.5],'a7d1d0')


def tunic():
    profile([(792,108,97,0),(837,84,76,0),(840,66,63,0)],'4c5037')
    profile([(828,91,82,0),(832,89,80,0)],CANVAS)
    profile([(483,165,134,0),(497,165,133,0)],HIDE)
    for s in (-1,1):
        # Folded canvas collar and double stitched suspenders.
        lapel=[(s*53,762,129),(s*97,801,96),(s*51,824,91),(s*9,799,113)]
        surface([[lapel[0],lapel[1]],[lapel[3],lapel[2]]],CANVAS,1,s<0)
        cord(lapel+[lapel[0]],1.8,LIGHT)
        oval((s*54,778,122),(5,5,3),BRASS,8)
        path=[(98,576,92),(103,671,103),(111,763,101),(128,810,72),
              (137,820,10),(121,805,-69),(85,718,-99),(68,589,-110)]
        web=[[(s*(x+k),y,z+k*t) for k in (-17,0,17)]
             for (x,y,z),t in zip(path,(-.41,-.4,-.48,-.5,0,.54,.44,.42))]
        surface(web,HIDE,1,s<0)
        for k in (0,2):
            cord([r[k] for r in web],2.5,TAN)
        panel((s*111,755,111),43,29,12,BRASS,-s*.45)
        panel((s*111,755,114),32,18,8,HIDE,-s*.45)
        cord([(s*(111+k),755,116-k*.45) for k in (-19,19)],2,LIGHT)
        for y in (716,731,780):
            oval((s*110,y,106),(3,3,3),DARK,6)
        # Bellows pouches and leather keepers.
        x=s*86
        panel((x,577,120),62,77,37,HIDE,-s*.3)
        panel((x,578,126),55,67,12,'78472b',-s*.3)
        panel((x,598,132),63,32,12,TAN,-s*.3)
        panel((x,583,137),15,40,8,HIDE,-s*.3)
        oval((x,574,140),(6,6,3),BRASS,8)
    for y in (648,684,720,756):
        oval((0,y,117),(6,6,4),BRASS,8)
    panel((0,602,125),64,43,14,BRASS)
    panel((0,602,129),54,34,8,DARK)
    for j in (0,1):
        cord([(-15,592+j*10,132),(0,600+j*10,132),(15,592+j*10,132)],2,LIGHT)
    # A small pencil, steel punches and a leather tool roll.
    for i,c in enumerate((STEEL,RED,BRASS)):
        x=34+16*i
        y=754-i*6
        cord([(x,681,129),(x,y,129)],5,c,8)
        cord([(x,y-6,129),(x,y+1,129)],6,DARK,8)
        oval((x,y,129),(5,4,5),EDGE,8)
    panel((53,682,135),69,73,28,HIDE,-.12)
    for x in (31,53,75):
        panel((x,685,141),20,62,14,TAN,-.12)
        oval((x,660,143),(3,3,2),BRASS,6)
    panel((-54,689,125),68,81,28,CANVAS,.18)
    panel((-54,720,130),74,27,12,HIDE,.18)
    oval((-54,714,132),(6,6,4),BRASS,8)
    panel((-54,678,129),17,50,9,SAND,.18)
    panel((-53,748,122),63,15,13,DARK,.14)
    for x in (-67,-53,-39):
        panel((x,748,127),8,6,8,LIGHT,.14)


def sleeve(s,shoulder,elbow):
    axis=elbow-shoulder
    unit=axis/np.linalg.norm(axis)
    front=np.array([s*.65,0,.76])
    front-=np.dot(front,unit)*unit
    front/=np.linalg.norm(front)
    side=np.cross(unit,front)
    def badge(t,u,h=0):
        return shoulder+axis*t+(72-16*t+h)*(front*cos(u)+side*sin(u))
    levels=[(.06,.45),(.38,.45),(.55,0)]
    rows=[[badge(t,a) for a in np.linspace(-w,w,11)] for t,w in levels]
    surface(rows,'444930')
    cord(rows[0],2,TAN)
    for k in (-1,1):
        cord([badge(t,k*w) for t,w in levels],2,TAN)
    for j in range(2):
        cord([badge(.15+j*.13+abs(a)*.27,a,3) for a in np.linspace(-.35,.35,9)],4,LIGHT)


def gloves(s,elbow,wrist):
    for a,b,r,c in [(.54,.92,52,HIDE),(.53,.59,53,TAN),(.73,.83,51,DARK),
                    (.9,.97,49,TAN)]:
        cord([elbow+(wrist-elbow)*t for t in (a,b)],[r,r-1],c,14)
    x,y,z=(-164,580,180) if s<0 else (131,606,193)
    for j in range(4):
        h=y+22-15*j
        w=34 if s<0 else 42
        cord([(x+s*w,h,z-15),(x+s*w,h,z+7),(x+s*22,h,z+25),
              (x,h-1,z+30),(x-s*15,h-2,z+27),(x-s*20,h-4,z+19)],
             [10,11,10,9,8,4],'70432b',8)
        cord([(x+s*23,h-4,z+33),(x+s*23,h+4,z+33)],1,TAN,5)
    cord([(x-s*27,y+12,z-17),(x-s*33,y+27,z+8),(x-s*25,y+28,z+27),
          (x-s*10,y+15,z+35),(x-s*6,y+10,z+33)],[14,13,12,10,4],TAN,8)


def wrench():
    # Bevelled chrome spanner and a recessed handle.
    panel((-164,650,190),32,236,20,STEEL)
    panel((-164,680,192),21,133,6,IRON)
    panel((-164,680,194),14,126,4,'88959b')
    for s in (-1,1):
        cord([(-164+s*14,548,189),(-164+s*14,757,189)],1.5,EDGE)
    for y in (638,646,654):
        panel((-164,y,196),11,3,3,IRON)
    arc=np.linspace(0,2*pi,25)
    for (r,z),(r2,z2),c in [((24,169),(24,190),IRON),((24,190),(21,194),EDGE),
                             ((21,194),(13,194),STEEL),((13,194),(11,190),DARK),
                             ((11,190),(11,169),IRON),((11,169),(24,169),STEEL)]:
        surface([[(-164+a*cos(t),519+a*sin(t),b) for t in arc]
                 for a,b in [(r,z),(r2,z2)]],c)
    # Each half of the open jaw has a planar face and a darker cut edge.
    for s in (-1,1):
        levels=[(744,0,14),(761,0,29),(777,0,44),(787,15,47),
                (799,24,47),(823,24,38),(832,24,27)]
        def jaw(z):
            return [[(-164+s*x,y,z) for x in (lo,hi)] for y,lo,hi in levels]
        surface(jaw(192),STEEL,1,s<0)
        surface(jaw(168),IRON,1,s>0)
        for k in (0,1):
            edge=[row[k] for row in jaw(192)]
            surface([edge,np.array(edge)-[0,0,24]],IRON,1,(s>0)==(k==1))
            cord(edge[2:] if k==0 else edge,1.7,EDGE)
        surface([jaw(192)[-1],jaw(168)[-1]],EDGE,1,s<0)


def pliers():
    for s in (-1,1):
        cord([(131+s*26,561,193),(131+s*25,586,193),(131+s*19,648,193),
              (131+s*13,684,193),(131+s*11,694,193)],
             [10,12,11,10,13],RED,12)
        oval((131+s*26,561,193),(10,7,10),DARK,8)
        for h in (650,659,668):
            x=131+s*(19-(h-648)*.17)
            cord([(x,h,193),(x,h+3,193)],11.5,'662523',10)
        cord([(131+s*11,694,193),(131+s*7,713,193),(131-s*12,746,193),
              (131-s*17,781,193)],[9,12,11,5],STEEL,8)
        cord([(131+s*7,745,202),(131+s*13,779,197)],2,EDGE)
    for z,r,c in [(199,21,IRON),(205,18,STEEL),(210,10,DARK),(214,7,BRASS)]:
        oval((131,720,z),(r,r,6),c,14)
    cord([(127,717,220),(135,723,220)],1.5,HIDE)
