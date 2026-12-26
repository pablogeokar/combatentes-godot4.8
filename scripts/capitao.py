"""Field captain. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord, insignia, GOLD, BRONZE
from coronel import panel

SKIN, OLIVE, DARK = 'af7655','525b38','272e20'
SAGE, KHAKI, IVORY = '72794b','b7a16b','f3e8cc'
HIDE, TAN, BLACK = '553521','93613d','181a1d'


def portrait():
    start=len(mesh.vertices)
    officer_face(major=True,skin=SKIN)
    profile([(898,0,0,114),(900,10,8,115),(906,12,12,116),
             (916,9,11,111),(930,7,7,109),(945,0,0,109)],SKIN,16)
    # Slightly parted lips as he speaks into the handset.
    oval((0,880,105),(21,5,3),'49261f',14)
    oval((0,875,105),(16,3,3),'a95e47',12)
    cord([(-23,880,101),(-10,882,107),(0,882,108),(10,882,107),(23,880,101)],
         [.2,1.3,1.5,1.3,.2],'dab29a')
    for s in (-1,1):
        oval((s*10,904,113),(8,6,8),'a56449')
        oval((s*10,901,119),(4,2,2),'512920')
        cord([(s*4,899,110),(s*5,891,107),(s*7,886,107)],[2,1.5,.1],'c7805a')
        cord([(0,885,107),(s*7,886,107),(s*16,884,104),(s*26,879,100)],
             [1.6,2.3,1.6,0],'864133')
        cord([(s*78,948,63),(s*81,929,55),(s*79,911,47)],[4,5,1],'39271f')
    helmet()
    pitch,yaw=-.18,.2
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def helmet(cover=None):
    # Low rear skirt and a raised brow over the eyes.
    levels=[(949,96,103),(950,126,139),(958,127,140),(970,119,131),
            (997,115,124),(1028,105,114),(1052,89,96),(1072,64,70),
            (1085,34,37),(1089,0,0)]
    def shell(t,j,offset=0):
        y,w,d=levels[j]
        return ((w+offset)*sin(t),y+max(0,1-j/6)*16*cos(t),3+(d+offset)*cos(t))
    if cover:
        cover(shell)
    else:
        surface([[shell(t,j) for t in np.linspace(0,2*pi,49)] for j in range(len(levels))],
                lambda j,i: (DARK if j<3 else OLIVE,1))
    for j,c in [(1,BLACK),(2,'777750')]:
        cord([shell(t,j) for t in np.linspace(0,2*pi,49)],2,c)
    for t in np.linspace(pi/4,7*pi/4,7):
        cord([shell(t,j,1) for j in range(3,10)],1.5,'676e45')
    arc=np.linspace(.36,2*pi-.36,40)
    surface([[shell(t,j,2) for t in arc] for j in (3,4)],DARK)
    for s in (-1,1):
        if not cover:
            # Paired ivory bars on the curved shell.
            for w,c,d in [(8,DARK,2),(5,IVORY,4)]:
                surface([[(s*15+k,y,z+d) for k in (-w,w)] for y,z in
                         [(983,133),(1005,127),(1035,117),(1040,114)]],c)
        for a in (.63,1.15,1.9,2.5):
            cord([shell(s*a,j,4) for j in (3,4)],4,SAGE)
        oval((s*111,984,47),(7,8,7),BRONZE,8)
        strap=[(s*96,954,58),(s*85,922,65),(s*75,894,69),
               (s*59,866,74),(s*34,845,78),(0,839,81)]
        surface([[(x+s*k,y,z-k*.48) for k in (-8,8)] for x,y,z in strap],HIDE,1,s>0)
        cord(strap,4,TAN)
        panel((s*73,891,74),19,16,10,BRONZE,-s*.5)
        panel((s*73,891,77),12,9,6,HIDE,-s*.5)


def tunic():
    # Folded scarf with tucked ends.
    rows=[]
    for i,(y,w,d) in enumerate([(788,108,100),(800,124,108),(805,121,102),
             (819,120,117),(825,115,108),(840,113,112),(848,106,99),(848,66,60)]):
        row=[]
        for t in np.linspace(0,2*pi,41):
            row.append((w*sin(t),y-2*i*cos(t)+7*sin(2*t+.67*i),d*cos(t)))
        rows.append(row)
    surface(rows,lambda j,i:([DARK,OLIVE,DARK,SAGE,OLIVE,SAGE,KHAKI,OLIVE][j],1))
    for j in (1,3,5):
        cord(rows[j],1.7,'989761')
    # A knot and a folded end over the left breast.
    tail=[[(-81,747,112),(-62,753,124),(-46,748,122)],
          [(-69,772,119),(-52,775,130),(-35,771,122)],
          [(-74,799,108),(-57,802,120),(-36,796,117)]]
    surface(tail,OLIVE)
    for k in (0,2):
        cord([row[k] for row in tail],1.7,KHAKI)
    cord([(-73,749,117),(-60,777,126),(-62,795,115)],[.2,2,1],SAGE)
    oval((-58,798,106),(28,17,16),OLIVE,12)
    cord([(-78,803,116),(-58,797,123),(-38,795,117)],2,SAGE)
    profile([(483,166,134,0),(497,165,133,0)],HIDE)
    panel((0,602,126),59,41,15,BRONZE)
    panel((0,602,129),48,30,7,DARK)
    insignia(0,602,130,14,GOLD)
    for y in (646,682,718,754):
        oval((0,y,115),(7,7,5),DARK,8)
        oval((0,y,118),(5,5,4),BRONZE,8)
    for s in (-1,1):
        # Field pockets and centre pleats.
        panel((s*54,695,121),65,82,24,'5c6340',-s*.18)
        panel((s*54,690,125),15,66,8,SAGE,-s*.18)
        flap=[(s*(54+k),y,130-k*.18) for k,y in [(-34,715),(0,701),(34,715)]]
        surface([flap,[(x,737,z) for x,y,z in flap]],DARK,1,s<0)
        cord(flap,1.6,'949264')
        oval((s*54,715,133),(6,6,4),GOLD,8)
        # Leather harness passes over the shoulders and around the back.
        path=[(94,578,96),(102,669,101),(111,762,99),(127,810,70),
              (133,821,9),(120,803,-74),(86,719,-101),(61,603,-111)]
        web=[[(s*(x+k),y,z+k*t) for k in (-17,0,17)]
             for (x,y,z),t in zip(path,(-.4,-.4,-.44,-.55,0,.52,.42,.4))]
        surface(web,HIDE,1,s<0)
        for i in (0,2):
            cord([r[i] for r in web],2.4,TAN)
        for y in (693,710,727,744):
            oval((s*108,y,103),(3,3,3),BLACK,6)
        for x,y in [(103,666),(114,769)]:
            panel((s*x,y,110),43,24,13,BRONZE,-s*.44)
            panel((s*x,y,113),31,14,8,HIDE,-s*.44)
            cord([(s*(x+k),y,115-k*.44) for k in (-19,19)],2,GOLD)
        # Bellows pouches with turn locks.
        for w,h,d,z,c in [(69,82,48,123,HIDE),(62,73,9,128,'74472d'),
                          (70,34,10,134,TAN),(18,43,7,139,HIDE)]:
            panel((s*101,587+(19 if h==34 else 0),z),w,h,d,c,-s*.34)
        oval((s*101,576,142),(7,7,4),BRONZE,8)
        cord([(s*(101+k),576,146-k*.34) for k in (-5,5)],2,GOLD)
    for i,c in enumerate(('9c3527','ceb064','2d5169','e4d8b1','913124','657747')):
        panel((26+i*10,761,123-i*2),10,18,15,c,-.2)
    cord([(21,772,125),(82,772,113)],1.7,BRONZE)


def shoulder(s):
    for y,w,c in [(816,40,HIDE),(823,40,KHAKI),(827,37,DARK)]:
        edge=[(s*x,y,z) for x,z in [(103,0),(127,w),(215,w),(215,-w),(127,-w),(103,0)]]
        surface([np.array(edge)-[0,9,0],edge,[(s*165,y,0)]*6],c,0,s<0)
    oval((s*122,829,0),(7,4,7),GOLD,8)
    for x in (159,185):
        cord([(s*x,811,41),(s*x,830,38),(s*x,830,-38),(s*x,811,-41)],5,GOLD,8)


def sleeve(s):
    # Curved signal corps patch and lightning emblem.
    if s>0:
        return
    axis=np.array([-60,-155,61],float)
    tangent=axis/np.linalg.norm(axis)
    front=np.array([-.65,0,.76])
    front-=tangent*np.dot(tangent,front)
    front/=np.linalg.norm(front)
    side=np.cross(tangent,front)
    def badge(y,u,h=0):
        t=(768-y)/155
        center=np.array([-162,756,0])+t*axis
        return center+(72-16*t+h)*(front*cos(u/70)+side*sin(u/70))
    surface([[badge(y,k*w) for k in np.linspace(-1,1,7)] for y,w in
             [(674,0),(696,25),(747,25)]],DARK,1,True)
    cord([badge(y,u) for y,u in [(674,0),(685,-13),(696,-25),(747,-25),(747,-12),(747,0),(747,12),(747,25),(696,25),(685,13),(674,0)]],2,KHAKI)
    bolt=[(737,10),(712,-9),(714,7),(688,-10)]
    for a,b in zip(bolt,bolt[1:]):
        cord([badge(*a,4),badge(*b,4)],3,GOLD)
    for p in bolt[1:3]:
        oval(badge(*p,4),(3,3,3),GOLD,6)


def gloves(s,elbow,wrist):
    for a,b,r,c in [(.65,.95,50,DARK),(.64,.68,51,KHAKI),(.76,.86,51,HIDE),
                    (.91,.97,49,TAN)]:
        cord([elbow+(wrist-elbow)*t for t in (a,b)],[r,r-1],c,14)
    if s>0:
        for i in range(4):
            y=856-i*15
            cord([(199,y,158),(216,y,181),(217,y,207),(211,y,223),
                  (199,y-2,228),(190,y-3,226)],[10,11,10,9,8,4],'704832',8)
        cord([(151,852,160),(139,857,184),(137,863,211),
              (145,863,224),(151,859,226)],[14,13,11,9,3],TAN,8)
    else:
        for i in range(4):
            x=-216+i*16
            cord([(x,516,131),(x,499,146),(x,475,139),(x,464,124),(x,468,112)],
                 [10,11,10,9,5],'664330',8)
            cord([(x-5,500,156),(x+5,500,156)],1,TAN,5)
        cord([(-161,521,124),(-152,510,138),(-162,495,149),(-174,491,148)],
             [12,14,11,4],TAN,8)


def handset():
    # Rubber case, inset face and protected aerial.
    panel((177,843,221),74,147,59,BLACK)
    panel((177,843,224),65,136,8,'353b35')
    panel((177,884,227),54,39,7,BLACK)
    for y in range(871,900,6):
        panel((177,y,229),44,3,4,'747568')
    panel((177,848,227),39,21,7,BLACK)
    panel((177,848,229),32,15,4,'7ca78c')
    for i in range(4):
        panel((166+4*i,844+i,230),2,3+i*2,2,DARK)
    for x in (159,171,183):
        for y in (791,803,815,827):
            panel((x,y,228),8,7,5,BLACK)
            panel((x,y+1,230),4,1.5,3,KHAKI)
    oval((199,857,228),(3,3,2),'ef6f29',8)
    cord([(159,913,191),(159,930,191)],11,BLACK,12)
    cord([(159,927,191),(159,931,191)],11,TAN,12)
    cord([(159,931,191),(159,932,191)],[10,.1],BLACK,12)
    cord([(198,910,191),(201,935,191),(223,1088,180)],[7,6,4],BLACK,10)
    cord([(198,912,191),(201,935,191)],10,'353b35',10)
    for y in (933,940,947):
        cord([(201,y,191),(201,y+3,191)],8,'565850',8)
    oval((223,1088,180),(5,6,5),BLACK,8)
    # Short loop at the base follows the handset during combat.
    cord([(152,778,191),(143,761,186),(149,742,174),(165,733,165),
          (181,742,171),(190,757,182),(189,779,193)],3,BLACK)
