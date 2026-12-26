"""Major with a dispatch scroll. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord, insignia, GOLD, LIGHT, BRONZE
from coronel import panel

SKIN, FIELD, FOREST = 'ae7250','6f7346','313e2a'
MOSS, INK, HIDE = '495132','191c20','563522'
RED, PAPER = '992a2b','ede0bf'


def portrait():
    start=len(mesh.vertices)
    officer_face(major=True,skin=SKIN)
    profile([(896,0,0,116),(898,9,9,116),(903,12,13,117),
             (911,9,12,113),(929,7,8,109),(947,0,0,109)],SKIN,16)
    oval((0,875,104),(20,4,3),'a65f49',14)
    cord([(-26,877,100),(-12,879,105),(0,878,107),(12,879,105),(26,877,100)],
         [.1,1.3,1.5,1.3,.1],'522c20')
    for s in (-1,1):
        oval((s*10,902,114),(8,6,8),'a96749')
        oval((s*9,899,120),(4,2,2),'51291d')
        for i,c in enumerate(('281911','3e261c','523529','39231b','604232')):
            cord([(s*1,888+i,111),(s*10,886+2*i,113),(s*24,885+i,108),
                  (s*35,882+i,101),(s*43,878,95)],
                 [2,3.5,3,2.4,.2],c)
        cord([(s*77,947,62),(s*81,925,53),(s*78,902,48)],[4,5,1],'483126')
    cap()
    pitch,yaw=-.18,-.26
    rotation=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rotation@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rotation@mesh.normals[i]


def cap():
    profile([(959,97,111,5),(983,104,114,4),(1046,114,120,1),
             (1053,113,120,1),(1057,101,108,1),(1060,0,0,1)],FIELD,40)
    profile([(960,100,112,5),(988,106,116,4)],FOREST,40)
    for y,w,d,h,c in [(959,101,113,4,HIDE),(985,107,117,4,BRONZE),
                      (1045,115,122,6,MOSS),(1051,114,121,2,LIGHT)]:
        profile([(y,w,d,4),(y+h,w,d,4)],c,40)
    for t in np.linspace(pi/4,7*pi/4,7):
        cord([(106*sin(t),988,116*cos(t)+4),(115*sin(t),1049,122*cos(t)+1),
              (99*sin(t),1058,108*cos(t)+1),(0,1061,1)],1.5,MOSS)
    oval((0,1060,1),(11,4,11),FOREST,10)
    arc=np.linspace(-1.46,1.46,35)
    def bill(t,u):
        return (105*sin(t),970-10*u-11*sin(t)**2,30+(86+52*u)*cos(t))
    rows=[[bill(t,u) for t in arc] for u in (0,.5,1)]
    surface(rows,MOSS,1,True)
    surface(np.array(rows)-[0,6,0],INK)
    surface([np.array(rows[-1])-[0,6,0],rows[-1]],HIDE)
    cord([np.array(bill(t,.86))+[0,1,0] for t in arc],1.1,'c3ab70')
    for j,c in enumerate((HIDE,'936036',GOLD)):
        cord([(106*sin(t),973+j*4+6*sin(t)**2,7+116*cos(t)) for t in arc],2.6,c)
    for s in (-1,1):
        oval((s*104,979,37),(7,8,7),GOLD)
        for i in range(4):
            cord([(s*(8+i*6),994+i*2,123),(s*(20+i*7),996+i*4,120-i),
                  (s*(28+i*6),1004+i*5,117-i*2)],[1,3,.3],GOLD)
    oval((0,1017,121),(23,24,6),BRONZE,16)
    oval((0,1017,125),(20,21,5),FOREST,16)
    insignia(0,1017,130,18,LIGHT)


def tunic():
    profile([(483,165,132,0),(497,163,130,0)],HIDE)
    profile([(798,109,98,0),(839,90,80,0),(842,65,63,0)],FOREST)
    profile([(836,94,85,0),(839,92,83,0)],'caad63')
    surface([[(0,691,124)]*2,[(-54,813,107),(54,813,107)]],PAPER)
    surface([[(-6,697,128),(6,697,128)],[(-15,725,126),(15,725,126)],
             [(-8,787,118),(8,787,118)],[(-16,806,112),(16,806,112)]],INK)
    for s in (-1,1):
        outer=[(0,680,126),(s*68,766,111),(s*52,772,114),
               (s*89,788,93),(s*58,817,90)]
        inner=[(0,680,126),(s*30,766,122),(s*32,772,122),
               (s*39,788,116),(s*50,817,103)]
        surface(list(zip(inner,outer)),MOSS,.6,s<0)
        cord(outer,2,'b39859')
        cord(inner,2,FOREST)
        insignia(s*42,821,91,10)
        for i in range(3):
            x=s*(31+5*i)
            y=640+32*i
            oval((x,y,109+i*3),(8,8,5),BRONZE,8)
            oval((x,y+1,112+i*3),(6,6,4),LIGHT,8)
        # Pleated pocket with a pointed flap.
        panel((s*95,687,102),72,74,25,'616641',-s*.47)
        panel((s*95,683,106),17,60,8,FIELD,-s*.47)
        flap=[(s*(95+k),y,110-k*.47) for k,y in [(-36,706),(0,693),(36,706)]]
        surface([flap,[(x,724,z) for x,y,z in flap]],MOSS,1,s<0)
        cord(flap,1.6,'b2a16b')
        oval((s*95,705,112),(6,6,4),GOLD,8)
        cord([(s*62,497,119),(s*55,577,101)],2,MOSS)
    # Ribbon bars and a suspended gilt order.
    for i,c in enumerate(('962f29','eac769','214963','e9deb2','8c2326','285548')):
        panel((69+i*11,764,120-i*5),11,19,19,c,-.45)
    cord([(63,775,124),(132,775,92)],2,GOLD)
    for x,c in [(80,'95272b'),(112,'234966')]:
        z=121-(x-80)*.46
        panel((x,748,z),19,19,14,c,-.45)
        oval((x,736,z+2),(5,6,4),GOLD,8)
        oval((x,726,z+5),(12,12,4),BRONZE,10)
        insignia(x,726,z+9,13)
    # Leather shoulder strap and brass slider.
    path=[(-62,605,111),(-75,663,130),(-88,720,127),(-110,777,103),
          (-130,811,71),(-135,823,12),(-128,800,-65),(-84,708,-99),(-60,598,-108)]
    web=[[(x+k,y,z+k*slope) for k in (-15,0,15)]
         for (x,y,z),slope in zip(path,(.4,.42,.45,.6,.55,0,-.5,-.45,-.4))]
    surface(web,HIDE)
    for i in (0,2):
        cord([row[i] for row in web],1.9,'b08050')
    panel((-99,748,122),40,28,13,BRONZE,.5)
    panel((-99,748,125),28,17,8,HIDE,.5)
    cord([(-117,747,118),(-82,747,135)],2,GOLD)
    panel((0,602,124),62,40,14,BRONZE)
    panel((0,602,128),51,32,7,FOREST)
    insignia(0,602,129,14)


def shoulder(s):
    for y,w,c in [(813,41,FOREST),(821,41,BRONZE),(825,37,MOSS)]:
        rim=[(s*x,y,z) for x,z in [(104,0),(125,w),(221,w),(221,-w),(125,-w),(104,0)]]
        surface([np.array(rim)-[0,10,0],rim,[(s*166,y,0)]*6],c,0,s<0)
    oval((s*122,828,0),(7,5,7),GOLD,8)
    star=[(s*162+r*sin(i*pi/5),828,r*cos(i*pi/5))
          for i in range(11) for r in [24 if i%2==0 else 10]]
    surface([star,[(s*162,837,0)]*11],LIGHT,0)
    for x in (192,205):
        cord([(s*x,809,42),(s*x,828,38),(s*x,828,-38),(s*x,809,-42)],4,GOLD)
    insignia(s*157,815,43,9)


def point(x,y,z):
    """Local frame along the tilted scroll, shared by the fingers and paper."""
    return (x*.995-y*.1,571+x*.1+y*.995,159+z)


def glove(s,elbow,wrist):
    for a,b,r,c in [(.45,.85,53,FOREST),(.44,.49,54,BRONZE),(.54,.58,54,LIGHT),
                    (.70,.74,53,GOLD),(.81,.94,49,HIDE)]:
        cord([elbow+(wrist-elbow)*t for t in (a,b)],[r,r-1],c,16)
    for i in range(4):
        x=s*(103+15*i)
        h=7-3*i
        cord([point(x+5*s,-20,-22),point(x+3*s,-33,1),point(x,-28,27),
              point(x,-10,37),point(x-2*s,h,37),point(x-4*s,h+6,32)],
             [10,11,10,9,8,4],'6d452e' if i<3 else HIDE,8)
        cord([point(x-4,-13,46),point(x+4,-13,46)],.9,'97684a',5)
    cord([point(s*126,16,-30),point(s*113,30,-8),point(s*98,33,12),
          point(s*91,27,24),point(s*90,22,28)],[14,14,12,10,5],'795036',8)


def dispatch():
    # Spiral of parchment with a darker inner face and exposed cut edges.
    def roll(x,t,r):
        return point(x,r*sin(t),r*cos(t))
    angles=np.linspace(-4*pi-.72,-.72,85)
    def sheet(x,t):
        return roll(x,t,32+1.15*(t+.72))
    rows=[[sheet(x,t) for x in (-186,186)] for t in angles]
    surface(rows,PAPER)
    surface([[roll(x,t,30.8+1.15*(t+.72)) for x in (-186,186)]
             for t in angles],'ad8c62',1,True)
    for s in (-1,1):
        cord([sheet(s*186,t) for t in angles],1.8,'d5b984',5)
        for x in (168,175):
            cord([roll(s*x,t,32+1.15*(t+.72)) for t in angles[-43:]],1.2,'a58654',5)
    cord(rows[-1],1.5,'c1a778')
    # Chart lines, route and a compass rose on the visible outer turn.
    def ink(x,t):
        return roll(x,t,26.5+1.15*t)
    for s in (-1,1):
        for j in range(3):
            cord([ink(s*x,-.26+j*.51) for x in (18,85)],.64,'bb9c67',5)
        for x in (27,52,77):
            cord([ink(s*x,t) for t in np.linspace(-.52,1.24,8)],.6,'bda16e',5)
    cord([ink(x,t) for x,t in [(-88,.45),(-74,.23),(-67,.39),(-53,.06),
          (-46,.25),(-35,.12),(-29,.52),(-17,.7)]],1.35,'707952')
    cord([ink(53+13*cos(t),.19+.48*sin(t)) for t in np.linspace(0,2*pi,21)],1,'956742')
    rim=[ink(53+r*sin(i*pi/4),.19+r*cos(i*pi/4)/28)
         for i in range(9) for r in [18 if i%2==0 else 5]]
    surface([rim,[point(53,5,30)]*9],'624831',0,True)
    # Red ribbon and an embossed wax seal.
    cord([point(-15,0,0),point(15,0,0)],33,RED,28)
    for s in (-1,1):
        cord([point(s*12,0,0),point(s*14,0,0)],34,GOLD,28)
        tail=[[(s*x+k,y,z) for k in (-7,7)] for x,y,z in
              [(4,571,193),(10,546,188),(18,525,181)]]
        surface(tail,RED,1,True)
        surface(np.array(tail)-[0,0,1],RED)
    oval((0,571,192),(22,22,7),'791c1c',16)
    oval((0,571,196),(18,18,6),'cf3b2b',16)
    insignia(0,571,202,13,GOLD)
