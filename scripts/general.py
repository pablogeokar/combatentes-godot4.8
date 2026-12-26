"""Field general in campaign dress. Millimetres, Y up, +Z front."""
from math import cos, sin, pi
import numpy as np
import build_sentinel as mesh
from marechal import (officer_face, surface, profile, oval, cord, leaf, insignia,
                      SKIN, BLUSH, SHADE, GOLD, BRONZE, LIGHT, SILVER)

KHAKI, MOSS, FOREST = '887756', '505536', '263426'
LEATHER, TAN, BLACK = '41271e', '865336', '19191b'


def portrait():
    start=len(mesh.vertices)
    officer_face(general=True)
    # Long nasal bridge, nostrils and philtrum above a tight upper lip.
    profile([(894,0,0,116),(896,9,9,117),(901,12,13,119),(910,10,12,115),
             (928,8,9,109),(945,8,6,107),(950,0,0,105)],SKIN,18)
    for s in (-1,1):
        oval((s*11,901,114),(8,6,8),BLUSH)
        oval((s*10,898,120),(4,2,2),'63372c')
        cord([(s*4,897,111),(s*5,890,108),(s*6,884,108)],[2,1.5,.4],'d69772')
        cord([(0,883,107),(s*7,884,108),(s*19,882,104),(s*30,877,99)],
             [2,3,2,0],'9e533f')
        cord([(s*18,901,111),(s*29,892,104),(s*37,878,97),(s*36,870,95)],
             [.1,2.4,2,.1],'d29770')
        for i in range(3):
            cord([(s*(76+i*3),955,64-i*7),(s*(81+i*3),933,55-i*6),
                  (s*(80+i*3),905+i*4,48-i*5)],[4,5,1],('70645d','aaa290','736e68')[i])
    oval((0,876,105),(22,5,4),'bd755a',14)
    cord([(-31,876,99),(-18,880,105),(0,880,109),(18,880,105),(31,876,99)],
         [.2,1.3,1.6,1.3,.2],'562d23')
    cord([(-16,869,101),(0,868,103),(16,869,101)],[0,1.5,0],SHADE)
    cord([(0,858,109),(0,854,109),(0,850,106)],[.1,1.3,.1],'92543e')
    cap()
    pitch,yaw=-.18,-.12
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def cap():
    profile([(961,98,110,4),(991,108,115,3),(1028,141,134,2),
             (1037,138,132,2),(1052,108,102,2),(1059,0,0,2)],KHAKI,40)
    profile([(959,100,112,5),(990,110,117,4)],FOREST,40)
    for y,w,d,h,col in [(960,102,113,3,BRONZE),(988,111,118,4,GOLD),(1031,142,135,3,MOSS)]:
        profile([(y,w,d,4),(y+h,w,d,4)],col,40)
    def visor(t,u):
        return (105*sin(t),970-9*u-12*sin(t)**2,29+(86+50*u)*cos(t))
    rows=[[visor(t,u) for t in np.linspace(-1.47,1.47,33)] for u in (0,.5,1)]
    surface(rows,BLACK,1,True)
    surface(np.array(rows)-[0,6,0],BLACK)
    surface([np.array(rows[-1])-[0,6,0],rows[-1]],LEATHER)
    cord(rows[-1],1.6,TAN)
    # Braided chin cord, visor stitching and laurel wreath.
    for k in (-1,1):
        cord([(110*sin(t),975+5*sin(t)**2+k*2.2*sin(38*t),
               7+118*cos(t)+k*2.2*cos(38*t)) for t in np.linspace(-1.27,1.27,96)],
             2.4,GOLD if k==1 else LIGHT,5)
    cord([np.array(visor(t,.85))+[0,1,0] for t in np.linspace(-1.27,1.27,30)],1,GOLD)
    for s in (-1,1):
        oval((s*104,979,43),(7,8,7),GOLD)
        for j in range(6):
            t=s*(.19+.155*j)
            a=np.array(visor(t,.66))+[0,1,0]
            b=np.array(visor(t+s*.12,.31))+[0,1,0]
            cord([a,(a+b)*.5,b],[.4,2.8,.2],GOLD)
        for j in range(6):
            a=j*.21
            p=(s*48*sin(a),991+38*(1-cos(a)),134-6*sin(a))
            leaf(p,(p[0]+s*15,p[1]+4+j,p[2]),3.6,GOLD)
            leaf(p,(p[0]+s*5,p[1]+13,p[2]),3,LIGHT)
    oval((0,1017,131),(24,26,7),BRONZE,16)
    oval((0,1017,135),(21,23,6),FOREST,16)
    insignia(0,1017,141,20,LIGHT)


def tunic():
    # High service collar and a knotted black tie.
    profile([(799,114,96,0),(843,89,80,0),(845,62,58,0)],FOREST)
    profile([(839,93,84,0),(843,90,82,0)],GOLD)
    surface([[(0,723,124)]*2,[(-52,809,108),(52,809,108)]],'eddfbf')
    surface([[(-13,723,126),(13,723,126)],[(-8,786,118),(8,786,118)],
             [(-16,807,114),(16,807,114)]],BLACK)
    for s in (-1,1):
        outer=[(0,706,125),(s*74,774,106),(s*52,779,111),
               (s*87,792,93),(s*56,817,88)]
        inner=[(0,706,125),(s*29,774,121),(s*32,779,120),
               (s*39,792,116),(s*48,817,102)]
        surface(list(zip(inner,outer)),MOSS,.65,s<0)
        cord(outer,2,'c6ad71')
        cord(inner,2,FOREST)
        insignia(s*35,821,94,10)
        insignia(s*56,821,81,9)
        # Side seams, pressed folds and slash pockets on the skirt.
        cord([(s*73,576,97),(s*90,468,105),(s*122,294,111)],2.3,MOSS)
        cord([(s*68,576,99),(s*85,468,107),(s*117,294,113)],1.7,'aa946a')
        pocket=[(s*91,492,103),(s*147,458,81),(s*145,436,86),(s*88,470,108)]
        surface([[pocket[3],pocket[2]],pocket[:2]],KHAKI,1,s<0)
        cord(pocket,2.5,MOSS)
        oval((s*117,465,99),(6,6,4),GOLD,8)
        for y in (422,490,551):
            oval((s*30,y,130-(y-422)*.12),(7,7,5),BRONZE,8)
    profile([(290,222,131,0),(294,221,131,0)],'ba9650')
    # Stitched belt with a cast clasp and keepers.
    for y in (581,620):
        profile([(y,150,117,0),(y+2,150,117,0)],TAN)
    for x in (-72,72):
        cord([(x,577,102),(x,626,102)],8,LEATHER,8)
    oval((0,602,118),(35,23,8),BRONZE,16)
    oval((0,602,123),(30,19,6),GOLD,16)
    oval((0,602,127),(23,15,4),FOREST,16)
    insignia(0,602,131,14)
    # Two stepped breast pockets and a pair of clasped cloak cords.
    for s in (-1,1):
        def panel(h):
            return [(s*76,h,108),(s*109,h,98),(s*140,h,75)]
        surface([panel(662),panel(730)],'776748',1,s<0)
        flap=[(s*76,715,110),(s*109,701,102),(s*140,715,78)]
        surface([flap,panel(731)],MOSS,1,s<0)
        cord(flap,1.7,'b39d68')
        oval((s*109,712,104),(6,6,4),GOLD,8)
        oval((s*110,796,81),(14,14,7),BRONZE)
        insignia(s*110,796,88,11)
    for j in (0,1):
        cord([(-111,796,86),(-135,774,84),(-140,747-j*12,90),
              (-133,721-j*15,99),(-117,710-j*14,111),(-96,720-j*13,117),
              (-84,751,120),(-90,776,115),(-110,796,86)],3,GOLD if j==0 else BRONZE)
    # Enamel ribbons with suspended orders.
    for i,color in enumerate(('a13125','295272','29705a')):
        x=84+22*i
        z=121-10*i
        for a,b,c in [(-10,-4,color),(-4,0,LIGHT),(0,4,SILVER),(4,10,color)]:
            surface([[(x+u*f,y,z-.45*u*f) for u in (a,b)]
                     for f,y in [(.4,757),(1,767),(1,782)]],c)
        cord([(x-10,783,z+5),(x+10,783,z-4)],2,GOLD)
        oval((x,754,z),(4,6,4),GOLD,8)
        oval((x,741,z+1),(11,12,5),SILVER if i==1 else GOLD,12)
        oval((x,741,z+5),(8,9,3),color,10)
        insignia(x,741,z+8,8)


def shoulder(s):
    # Tapered boards with inset cloth, gilt trim and three rank stars.
    for y,w,c in [(815,43,BRONZE),(823,42,GOLD),(827,37,FOREST)]:
        outline=[(s*x,y,z) for x,z in [(101,0),(125,w),(224,w),(224,-w),(125,-w),(101,0)]]
        surface([np.array(outline)-[0,10,0],outline,[(s*170,y,0)]*6],c,0,s<0)
    for x in (140,171,202):
        edge=[(s*x+r*sin(t*pi/5),829,r*cos(t*pi/5))
              for t in range(11) for r in [16 if t%2==0 else 7]]
        surface([edge,[(s*x,837,0)]*11],LIGHT,0)
    for x in (135,167,199):
        insignia(s*x,816,44,8)


def glove(s,elbow,wrist):
    for a,b,r,c in [(.51,.88,51,FOREST),(.51,.56,53,GOLD),(.63,.67,52,BRONZE),
                    (.75,.8,51,GOLD),(.87,.99,49,LEATHER)]:
        cord([elbow+(wrist-elbow)*u for u in (a,b)],[r,r-1],c,16)
    x,y,z=(-175,562,144) if s<0 else (84,680,191)
    if s>0:
        cord([(90,687,201),(73,703,199),(61,701,191),(55,695,184)],
             [14,14,11,6],'68452e',8)
    for i in range(4):
        h=y+23-14*i
        cord([(x+31*s,h,z+12),(x+22*s,h,z+34),(x-4*s,h-2,z+43),
              (x-19*s,h-3,z+36),(x-22*s,h-5,z+30)],
             [10,10,9,8,4],'583928',8)
    if s>0:
        return
    cord([(x-24*s,y+20,z+14),(x-31*s,y+22,z+31),(x-16*s,y+10,z+43),
          (x-12*s,y+5,z+43)],[13,12,10,4],'68452e',8)


def optics():
    for s in (-1,1):
        x=s*45
        mesh.rings([(.638,0,0),(.638,.043,.043),(.667,.043,.043),(.67,.038,.038)],
                   FOREST,(x*.001,0,.152),20)
        for y,r,c in [(641,44,BRONZE),(664,44,GOLD),(678,38,MOSS),(725,34,MOSS),
                      (740,32,BRONZE),(754,31,BLACK)]:
            z=152-(y-641)*.21
            cord([(x,y,z),(x,y+5,z-1)],r,c,20)
        oval((x,759,128),(29,5,29),BLACK,12)
        oval((x,762,128),(23,4,23),'23505a',12)
        oval((x-6,765,135),(10,2,6),'71aaab',8)
        for i in range(7):
            a=(i-3)*.35
            cord([(x+37*sin(a),682,144+37*cos(a)),(x+32*sin(a),722,135+32*cos(a))],
                 1.5,'454342',5)
        cord([(s*72,743,129),(s*83,791,115),(s*102,817,80),(s*100,815,38)],6,LEATHER)
    cord([(-28,706,152),(28,706,152)],10,BLACK)
    oval((0,708,162),(12,13,9),BRONZE)
    oval((0,708,168),(8,8,5),BLACK)
