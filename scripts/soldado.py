"""Infantry scout. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord
from capitao import helmet
from coronel import panel

SKIN, FIELD, DARK = 'c38965','6f7346','303923'
SAGE, KHAKI, HIDE = '838859','bba375','533523'
TAN, BRASS, IRON = '946140','c2924f','484844'


def portrait():
    start=len(mesh.vertices)
    officer_face(major=True,skin=SKIN)
    profile([(898,0,0,114),(900,9,8,116),(905,11,12,116),
             (913,9,10,112),(929,7,7,109),(946,0,0,108)],SKIN,14)
    for s in (-1,1):
        oval((s*10,904,113),(7,6,8),'b87254',8)
        oval((s*9,901,119),(3.6,1.8,2),'593123',6)
        cord([(s*4,899,110),(s*5,891,107),(s*6,886,107)],[1.8,1.5,.1],'d39972')
        cord([(0,883,107),(s*6,885,107),(s*16,882,104),(s*27,879,100)],
             [1.5,2.6,2,0],'a5634b')
        # Short strokes of field paint along the cheekbones.
        cord([(s*33,913,106),(s*44,910,104),(s*56,906,96),(s*65,901,84)],
             [.4,3,2.8,.1],'485033',5)
        cord([(s*39,904,104),(s*49,901,99),(s*58,897,92)],[.2,2.2,.1],'644630',5)
    oval((0,876,104),(19,4,4),'bb7057',12)
    cord([(-27,879,100),(-14,880,106),(0,880,108),(14,880,106),(27,879,100)],
         [.1,1.2,1.5,1.2,.1],'512e22')
    helmet(netting)
    pitch,yaw=-.18,-.18
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def netting(shell):
    arc=np.linspace(0,2*pi,41)
    surface([[shell(t,j) for t in arc] for j in range(10)],
            lambda j,i:(DARK if j<3 else FIELD,1))
    # Crossed cords meet at the crown and tuck beneath the band.
    for s in (-1,1):
        for t in np.linspace(0,2*pi,16,endpoint=False):
            pts=[shell(t+s*(j-4)*pi/16,j,3) for j in range(4,9)]
            cord(pts,[1.8,1.8,1.7,1.6,1.3],DARK if s<0 else '535939',4)
    cord([shell(t,8,3) for t in arc],1.8,DARK,5)
    front=np.linspace(-.38,.38,9)
    surface([[shell(t,j,2) for t in front] for j in (3,4)],DARK)
    for j in (3,4):
        cord([shell(t,j,3) for t in arc],1.5,'a29b65',5)
    for t in (-.32,.32):
        oval(shell(t,3,4),(4,4,4),BRASS,6)


def tunic():
    # Draped scarf with shallow ridges around the throat.
    rows=[]
    for j,(y,w,d) in enumerate([(779,103,102),(794,124,118),(804,115,110),
            (817,119,117),(822,110,102),(841,107,98),(844,68,66)]):
        rows.append([(w*sin(t),y-12*cos(t)+5*sin(2*t+j*.7),d*cos(t))
                     for t in np.linspace(0,2*pi,29)])
    surface(rows,lambda j,i:([DARK,'696540','535735','848052','565735','827c52',DARK][j],1))
    for j in (1,3,5):
        cord(rows[j],1.7,KHAKI,5)
    profile([(483,165,134,0),(497,165,133,0)],HIDE,24)
    panel((0,602,126),55,37,14,BRASS)
    panel((0,602,129),43,25,6,HIDE)
    panel((0,602,132),27,6,5,KHAKI)
    for y in (650,682,715,748):
        oval((0,y,115),(6,6,4),BRASS,6)
    for s in (-1,1):
        path=[(96,579,96),(103,678,104),(113,758,102),(127,810,74),
              (131,825,12),(126,812,-55),(99,778,-112),(84,608,-121)]
        web=[[(s*(x+k),y,z+k*t) for k in (-17,0,17)]
             for (x,y,z),t in zip(path,(-.4,-.42,-.44,-.5,0,.5,.42,.4))]
        surface(web,HIDE,1,s<0)
        for i in (0,2):
            cord([r[i] for r in web],2.4,TAN,5)
        panel((s*111,749,113),43,29,14,BRASS,-s*.46)
        panel((s*111,749,116),31,18,8,HIDE,-s*.46)
        cord([(s*(111+k),749,119-k*.46) for k in (-18,18)],2,KHAKI)
        for y in (686,701,716):
            oval((s*107,y,105),(3,3,3),DARK,6)
        # Gusseted breast pocket and pointed flap.
        panel((s*53,697,124),69,84,25,'616640',-s*.18)
        panel((s*53,687,128),15,60,9,SAGE,-s*.18)
        flap=[(s*(53+k),y,133-k*.18) for k,y in [(-35,718),(0,702),(35,718)]]
        surface([flap,[(x,740,z) for x,y,z in flap]],DARK,1,s<0)
        cord(flap,1.6,KHAKI)
        oval((s*53,718,135),(6,6,4),BRASS,8)
        # Belt pouch.
        panel((s*99,578,122),69,77,42,HIDE,-s*.35)
        panel((s*99,597,129),71,37,14,TAN,-s*.35)
        panel((s*99,581,134),17,42,10,HIDE,-s*.35)
        oval((s*99,572,137),(6,6,3),BRASS,8)
    # A tiny compass clipped to the left shoulder strap.
    cord([(-114,772,110),(-105,750,127),(-89,726,140)],3,IRON)
    for z,r,c in [(140,20,HIDE),(145,18,BRASS),(149,14,'e2d6ac')]:
        oval((-89,714,z),(r,r,5),c,12)
    cord([(-97,705,154),(-89,714,155),(-81,723,154)],[.2,3,.2],'a53429',5)
    pack()


def pack():
    # Canvas knapsack, folded cover and a rolled blanket.
    profile([(549,0,0,-140),(556,110,59,-140),(580,127,71,-140),(735,123,68,-140),
             (760,100,55,-140),(763,0,0,-140)],'505538',12,.75)
    profile([(686,128,73,-140),(731,130,75,-140),(755,118,71,-140),
             (768,0,0,-140)],SAGE,12,.75)
    cord([(-169,782,-150),(-157,782,-150),(157,782,-150),(169,782,-150)],
         [39,46,46,39],'94865d',16)
    for s in (-1,1):
        oval((s*168,782,-150),(5,41,41),KHAKI,12)
        cord([(s*173,782+r*sin(r*.34),-150+r*cos(r*.34))
              for r in np.linspace(3,38,31)],2,'736644',5)
        cord([(s*x,782,-150) for x in (77,100)],48,HIDE,16)
        panel((s*85,685,-189),22,139,27,HIDE)
        panel((s*85,668,-215),32,23,6,BRASS)
        panel((s*85,668,-220),22,13,5,HIDE)
        oval((s*85,630,-217),(5,5,3),BRASS,6)


def along(x,h,z):
    """Frame following the diagonal of the original prop."""
    rise=0 if x<0 else 20 if x>180 else 15
    return (x-.55*h,636+.66*x+rise+.835*h,181+z)


def gloves(s,elbow,wrist):
    for a,b,r,c in [(.56,.94,51,DARK),(.55,.61,52,SAGE),(.74,.87,51,HIDE),
                    (.86,.94,50,TAN)]:
        cord([elbow+(wrist-elbow)*t for t in (a,b)],[r,r-1],c,12)
    center=-126 if s<0 else 131
    radius=39 if s<0 else 28
    for i in range(4):
        x=center+(i-1.5)*13
        r=radius+8
        cord([along(x,-24,-18),along(x,-r,4),along(x,-r*.74,r*.72),
              along(x,-8,r),along(x,9,r-1),along(x,16,r-7)],
             [10,11,10,9,8,4],'70472f',7)
    x=center-s*24
    cord([along(x,9,-25),along(x,30,-10),along(x-s*7,radius,13),
          along(x-s*13,radius*.72,26),along(x-s*11,radius*.52,32)],
         [13,14,11,9,3],TAN,8)


def equipment():
    # Steel bands, wood detailing and a recessed metal plate.
    for x,w,r,c in [(-237,8,42,DARK),(-183,7,40,HIDE),(-71,8,37,IRON),
                    (42,8,31,DARK),(82,6,30,IRON),(157,8,27,IRON),
                    (241,8,21,'666965'),(292,9,20,DARK)]:
        cord([along(x,0,2),along(x+w,0,2)],r,c,12)
    for h in (-12,0,12):
        cord([along(x,h,z) for x,z in [(-223,37),(-200,38),(-173,36),(-155,33)]],
             [1,2,1,.1],'9a6440',5)
    start=len(mesh.vertices)
    panel((0,0,34),122,51,47,IRON)
    panel((0,1,36),83,22,6,DARK)
    panel((-11,1,39),46,10,5,'77766c')
    for x in (-51,51):
        oval((x,0,36),(5,5,3),BRASS,6)
    a=.583
    rot=np.array([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=rot@mesh.vertices[i]+[-.015,.626,.181]
        mesh.normals[i]=rot@mesh.normals[i]
    panel((-40,577,199),59,71,35,DARK)
    for x in (-55,-40,-25):
        panel((x,566,202),6,37,5,IRON)
