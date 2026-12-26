"""Colonel in field uniform. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import (officer_face, surface, oval, profile, cord, insignia,
                      GOLD, BRONZE, LIGHT, SKIN, BLUSH, SHADE)

NAVY, BLUE, INK = '192d48','274469','101926'
FIELD, MOSS, EDGE = '596044','333c2b','889066'
HIDE, TAN, DARK = '553423','99613e','211f1e'


def portrait():
    start=len(mesh.vertices)
    officer_face(colonel=True)
    profile([(897,0,0,116),(899,10,9,116),(905,13,14,116),
             (912,10,12,113),(931,7,9,109),(945,0,0,109)],SKIN,16)
    for s in (-1,1):
        oval((s*11,903,114),(8,6,8),BLUSH)
        oval((s*10,900,120),(4,2,2),'63372c')
        cord([(s*4,898,111),(s*5,893,107),(s*8,886,107)],[2,1.6,.2],'d59872')
        cord([(0,883,107),(s*8,885,108),(s*20,882,104),(s*30,879,99)],
             [2,3,2,0],'a05b46')
        cord([(s*70,919,77),(s*74,905,65),(s*66,888,60),(s*59,879,65)],
             [1,4,3,0],'694b3d')
    oval((0,877,105),(21,4,4),'b56d52',14)
    cord([(-30,879,99),(-16,881,106),(0,881,109),(16,881,106),(30,879,99)],
         [.2,1.2,1.5,1.2,.2],'542d23')
    cord([(-16,870,102),(0,869,104),(16,870,102)],[0,1.7,0],SHADE)
    # Padded field headset and slender microphone boom.
    oval((-95,919,14),(17,34,29),DARK,14)
    oval((-106,919,15),(11,27,22),MOSS,12)
    oval((-114,919,15),(5,18,14),FIELD)
    cord([(-103,906,29),(-96,894,62),(-78,883,91),(-52,880,115)],3.1,INK)
    oval((-48,880,117),(13,7,7),DARK)
    beret()
    pitch,yaw=-.18,.10
    rot=np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def beret():
    profile([(960,98,110,5),(966,100,112,5),(984,102,113,4)],INK)
    profile([(963,100,112,5),(966,101,113,5)],'624433')
    # Off-centre crown, gathered into folds above the left temple.
    rows=[]
    for y,w,d,x0,sag in [(974,98,110,0,0),(977,116,115,-11,28),
            (983,134,121,-22,34),(999,143,126,-25,28),(1022,137,123,-25,19),
            (1043,115,105,-22,9),(1057,80,74,-18,4),(1064,37,32,-15,1),(1065,0,0,-14,0)]:
        row=[]
        for t in np.linspace(0,2*pi,57):
            fold=max(0,-sin(t))**2
            r=1+.003*sag*fold*cos(8*t+.027*y)
            row.append((x0+w*sin(t)*r,y-sag*fold+3*fold*sin(t*5),5+d*cos(t)*r))
        rows.append(row)
    surface(rows,lambda j,i:(NAVY if j<3 else BLUE,.92+.07*cos(i*12*pi/56+j*.42)))
    oval((44,1005,117),(32,35,11),INK,20)
    oval((44,1005,125),(26,29,7),BRONZE,16)
    oval((44,1005,129),(23,26,6),NAVY,16)
    insignia(44,1008,135,20)
    for s in (-1,1):
        for i in range(3):
            cord([(44+s*18,999+i*6,128),(44+s*(33+i*3),1003+i*7,120-s*5),
                  (44+s*(42+i*4),1007+i*8,110-s*11)],[3,3,0],GOLD)
    cord([(31,989,134),(44,986,135),(57,989,134)],2,GOLD)


def panel(center,w,h,d,color,slope=0):
    """Chamfered rectangular fitting with a sloping front."""
    x,y,z=center
    r=min(4,w/4,h/4)
    u,v=w/2,h/2
    path=[(-u+r,-v),(u-r,-v),(u,-v+r),(u,v-r),(u-r,v),
          (-u+r,v),(-u,v-r),(-u,-v+r),(-u+r,-v)]
    surface([[(x+a*k,y+b*k,z+c+a*k*slope) for a,b in path]
             for k,c in [(0,-d),(1,-d),(1,-2),(.94,0),(0,0)]],color,.15)


def tunic():
    # Folded neck wrap with a low scoop under the chin.
    rows=[]
    for y,w,d in [(788,114,100),(799,123,113),(805,119,109),(812,115,108),
                  (824,119,116),(830,112,106),(842,115,109),(853,108,99),(854,73,65)]:
        row=[]
        for a in np.linspace(0,2*pi,35):
            t=(y-788)/66
            row.append((w*sin(a),y-15*t*cos(a)+6*sin(2*a+t*5),d*cos(a)))
        rows.append(row)
    surface(rows,lambda j,i:([MOSS,FIELD,MOSS,MOSS,FIELD,MOSS,FIELD,EDGE,MOSS][j],1))
    for i in (1,4,7):
        cord(rows[i],1.6,'9b9866')
    for s in (-1,1):
        # Broad webbing, outer stitching, adjustable brass sliders.
        path=[(98,580,95),(102,674,101),(113,759,99),(124,807,75),
              (130,821,22),(122,813,-78)]
        web=[[(s*(x+k),y,z-k*.42) for k in (-16,0,16)] for x,y,z in path]
        surface(web,HIDE,1,s<0)
        for i in (0,2):
            cord([row[i] for row in web],2,TAN)
        panel((s*113,764,111),39,23,13,BRONZE,-s*.42)
        panel((s*113,764,114),28,13,7,HIDE,-s*.42)
        panel((s*56,697,127),66,69,29,FIELD,-s*.18)
        panel((s*56,719,133),70,23,10,MOSS,-s*.18)
        for k in (-1,1):
            cord([(s*(56+k*8),666,128-k*1.4),(s*(56+k*8),708,128-k*1.4)],1.8,EDGE)
        oval((s*56,716,134),(5,5,3),GOLD,8)
        panel((s*100,583,123),61,69,39,HIDE,-s*.38)
        panel((s*100,601,130),64,31,12,TAN,-s*.38)
        panel((s*100,587,134),15,41,10,HIDE,-s*.38)
        oval((s*100,578,136),(5,5,3),GOLD,8)
    for y in (647,686,725,764):
        oval((0,y,117),(7,7,5),BRONZE,8)
        oval((0,y,120),(5,5,3),LIGHT,8)
    panel((0,602,125),58,39,12,BRONZE)
    panel((0,602,128),49,30,7,MOSS)
    insignia(0,602,129,14)
    for i,c in enumerate(('962f29','ce983b','254867','a0372c','ddd2ac','37644b')):
        panel((-83+11*i,751,123+i*1.6),11,18,18,c,.15)
    cord([(-89,762,123),(-22,762,133)],2,GOLD)
    radio()


def radio():
    panel((119,739,150),70,112,56,DARK)
    panel((119,739,154),61,102,8,MOSS)
    panel((119,767,157),48,19,6,INK)
    panel((115,767,159),32,12,4,'709483')
    oval((138,768,159),(3,3,2),'e88d36',8)
    for y in range(714,753,7):
        panel((119,y,157),44,4,5,DARK)
    panel((119,697,159),76,15,20,HIDE)
    for x in (103,119,135):
        oval((x,698,160),(3,3,2),BRONZE,6)
    cord([(102,791,128),(102,808,128)],10,DARK,10)
    cord([(102,805,128),(102,809,128)],11,BRONZE,10)
    cord([(140,790,124),(144,826,124),(162,1016,124)],[6,5,3],INK,10)
    cord([(140,790,124),(143,812,124)],9,DARK)
    for y in (814,822,830):
        cord([(144,y,124),(144,y+3,124)],6,'54524a')
    oval((162,1016,124),(4,6,4),DARK,8)
    cord([(98,789,114),(75,794,119),(49,784,132),(6,780,135),
          (-44,786,128),(-94,806,99),(-116,855,50),(-109,891,27)],3,DARK)


def shoulder(s):
    for y,w,c in [(815,42,HIDE),(821,42,BRONZE),(825,39,MOSS)]:
        rim=[(s*x,y,z) for x,z in [(104,0),(124,w),(219,w),(219,-w),(124,-w),(104,0)]]
        surface([np.array(rim)-[0,9,0],rim,[(s*166,y,0)]*6],c,0,s<0)
    for x in (147,187):
        star=[(s*x+r*sin(i*pi/5),828,r*cos(i*pi/5))
              for i in range(11) for r in [18 if i%2==0 else 8]]
        surface([star,[(s*x,836,0)]*11],LIGHT,0)
        insignia(s*x,816,44,8)
    for z in (-31,31):
        cord([(s*125,827,z),(s*213,827,z)],2,EDGE)
    oval((s*119,828,0),(6,4,6),GOLD,8)


def sleeve(s):
    # Sewn shield and field chevrons on the upper arm.
    def badge(y,u):
        return (s*(218+u+(725-y)*.32),y,74-u*.59+(725-y)*.31)
    surface([[badge(y,k*w) for k in (-1,1)] for y,w in
             [(676,0),(697,25),(745,25)]],MOSS,1,s<0)
    cord([badge(y,u) for y,u in [(676,0),(697,-25),(745,-25),(745,25),(697,25),(676,0)]],2,TAN)
    for y in (695,709):
        cord([badge(y+12,-17),badge(y,0),badge(y+12,17)],3,'d5b975')


def glove(s,elbow,wrist):
    for t,u,r,c in [(.57,.95,51,HIDE),(.57,.62,52,TAN),(.71,.82,52,DARK),(.9,.97,49,TAN)]:
        cord([elbow+(wrist-elbow)*k for k in (t,u)],[r,r-1],c,16)
    # Fingers lie along the sloped stock, curving around its lower edge.
    for i in range(4):
        x=(-170 if s<0 else 94)+i*14
        y=592-.448*x
        cord([(x-14,y-28,179),(x-11,y-27,210),(x-5,y-14,227),
              (x,y+4,229),(x+3,y+12,223)],[10,10,9,8,4],
             '65432d' if i%2 else '725038',8)
    x=-124 if s<0 else 93
    y=592-.448*x
    cord([(x,y+14,168),(x-s*7,y+29,186),(x-s*18,y+26,202),
          (x-s*25,y+19,215)],[14,14,11,5],HIDE,8)


def equipment():
    # Contrasting trim on the carried prop, in its local frame.
    def point(x,y=0,z=196):
        return (x+.409*y,592-.448*x+.913*y,z)
    for x,r,w,c in [(-304,18,17,DARK),(-281,17,5,'635d51'),(-205,18,10,DARK),
                    (-182,33,8,'625c4c'),(-115,39,8,DARK),(-38,37,6,DARK),
                    (65,38,11,DARK),(187,28,8,HIDE),(208,29,13,DARK)]:
        cord([point(x),point(x+w)],r,c,12)
    for x in range(-100,-43,10):
        cord([point(x,-21,225),point(x,21,225)],3,'41423b')
    for x in (-153,-144,-62,-54):
        cord([point(x,70),point(x+5,70)],22,'59594f',12)
    for x in (1,14,27):
        cord([(x,518,215),(x,557,215)],2,'6e6958')
