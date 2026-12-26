"""Ceremonial marshal. Dimensions in thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi, exp
import numpy as np
import build_sentinel as mesh

GOLD, LIGHT, BRONZE = 'efb34c', 'ffe19a', 'a56222'
BLUE, NAVY, INK = '213961', '142645', '101422'
RED, SILK = 'a9202b','e74438'
SKIN, BLUSH, SHADE = 'c28a64', 'b67051', '824332'
SILVER, HAIR, ASH = 'e4e1cc','9b9c99','525258'


def surface(rows, col, smooth=1, flip=False):
    mesh.patch(np.asarray(rows)*.001, col, smooth, flip)


def oval(center, size, col, n=10):
    mesh.stud(np.array(center)*.001,np.array(size)*.001,col,n)


def profile(levels, col, n=32, smooth=1):
    surface([[(rx*sin(t),y,cz+rz*cos(t)) for t in np.linspace(0,2*pi,n+1)]
             for y,rx,rz,cz in levels],col,smooth)


def cord(points, radius, col, n=6):
    """Tapered sweep; orient the section consistently through bends."""
    pts = np.asarray(points,float)
    radii = np.broadcast_to(radius,(len(pts),))
    rows = []
    axis = np.eye(3)[np.argmin(abs(pts[1]-pts[0]))]
    for p,t,r in zip(pts,np.gradient(pts,axis=0),radii):
        t /= np.linalg.norm(t)
        axis -= np.dot(axis,t)*t
        axis /= np.linalg.norm(axis)
        b = np.cross(t,axis)
        rows.append([p+r*(cos(a)*axis+sin(a)*b) for a in np.linspace(0,2*pi,n+1)])
    surface(rows,col)


def officer_face(*, general=False, colonel=False, major=False, youthful=False, skin=SKIN):
    """Shared upper face, with a broader jaw and deeper sockets for the General."""
    # Tapered jaw, projected chin and recessed orbital sockets.
    levels = [(839,0,0,61),(841,23,32,59),(847,41,52,48),(857,54,65,38),
              (869,63,72,30),(882,70,78,27),(892,75,80,25),(901,80,83,24),
              (911,84,86,23),(921,87,87,22),(929,87,87,22),(938,87,89,22),
              (946,88,91,22),(960,88,88,21),(973,86,86,19),(996,77,70,17),(1027,0,0,12)]
    if general:
        levels[:6]=[(838,0,0,55),(840,34,40,53),(846,54,58,44),
                    (857,68,70,35),(869,74,77,27),(882,76,80,26)]
    if colonel:
        levels[:6]=[(836,0,0,61),(840,31,39,56),(848,47,54,49),
                    (858,62,68,39),(870,70,75,29),(882,73,79,27)]
    rows=[]
    for y,w,d,c in levels:
        row=[]
        for t in np.linspace(0,2*pi,49):
            x=w*sin(t)
            u=abs(x)
            z=c+d*cos(t)
            if cos(t)>0:
                z+=exp(-((u-46)/21)**2-((y-910)/13)**2)*8
                z-=exp(-((u-35)/22)**2-((y-929)/10)**2)*6
                z+=exp(-((u-32)/28)**2-((y-944)/7)**2)*5
                z+=exp(-((u-10)/25)**2-((y-854)/8)**2)*4
                z-=exp(-((u-14)/22)**2-((y-867)/5)**2)*3
            row.append((x,y,z))
        rows.append(row)
    def complexion(j,i):
        side=abs(sin(i*pi/24))
        color=skin if j>3 else 'b27b5b'
        if colonel and j<5+5*side**4:
            color=('524038','655047','856150','a77658')[min(3,max(0,j-2-int(4*side**4)))]
        return color,1-.12*min(1,side)
    surface(rows,complexion)
    dark_hair=colonel or major or youthful
    oval((0,956,-13),(94,87,96),'392922' if dark_hair else ASH,20)
    locks=('432e25','5c4133','38261f','694b39','372720') if dark_hair else (HAIR,ASH,'747579',HAIR,ASH)
    for s in (-1,1):
        def line(pts,r,c,n=6):
            cord([(x*s,y,z) for x,y,z in pts],r,c,n)
        oval((s*88,915,16),(15,27,17),BLUSH)
        oval((s*93,918,28),(7,15,5),SHADE)
        line([(88,898,27),(98,917,32),(96,932,29),(87,934,24)],[2,4,4,1],skin)
        for i in range(5):
            line([(79,967,58-i*13),(86+i,945,52-i*14),(85+i,919+i*3,44-i*14)],
                 [8,7,1],locks[i])
        # Almond eyes with inset irises, catchlights and folded lids.
        eye = len(mesh.vertices)
        oval((s*36,929,99),(21,9,7),SHADE,14)
        oval((s*36,929,101),(17,7,6),'f1dfba',14)
        oval((s*34,929,107),(6.6,6.8,2.6),'544327' if general or major else '273943',12)
        oval((s*34,929,109),(3.7,4.8,1.5),'0e1017')
        oval((s*34-2,931,110),(1.7,1.7,1),'fffdf6',6)
        line([(15,929,105),(24,933,108),(39,934,108),(51,933,103),(56,931,95)],
             [1,2,2.1,1.8,.2],'502b24')
        line([(17,927,105),(29,923,108),(43,923,106),(53,927,100)],
             [.4,2.1,2.5,.5],'d59975')
        # Wrap the outer corners into the cheeks instead of projecting flat eyes.
        for k in range(eye,len(mesh.vertices)):
            x,y,z=mesh.vertices[k]
            mesh.vertices[k][2]-=.38*(abs(x)-.036)
            normal=mesh.normals[k]
            normal[0]+=.38*s*normal[2]
            normal/=np.linalg.norm(normal)
        if youthful:
            line([(10,943,114),(25,946,115),(44,949,106),(57,947,96),(67,943,86)],
                 [2,4.8,4.5,3,.3],'43281c',8)
            line([(13,945,116),(32,950,112),(55,949,98)],[.4,1.8,0],'79533a')
            continue
        line([(19,922,104),(34,918,105),(48,919,99),(60,924,90)],
             [.2,1.2,1.2,0],SHADE)
        if major:
            line([(10,943,114),(24,945,115),(41,951,107),(56,948,97),(66,943,87)],
                 [3,5,5,4,.3],'36221b',8)
            line([(15,946,115),(36,952,111),(56,950,99)],[.3,2,0],'644331')
        elif colonel:
            line([(8,942,114),(23,944,116),(47,952,104),(65,947,88)],
                 [3,6,5,1],'37231c',8)
            line([(11,945,115),(25,947,118),(48,954,104),(63,950,91)],
                 [.2,2,2,0],'664531')
        elif general:
            line([(9,942,114),(27,946,115),(49,947,104),(66,940,88)],
                 [3,6,5,.3],'433630',8)
            line([(12,943,117),(28,949,118),(50,950,105),(64,943,90)],
                 [.2,2,2,.1],'817669')
        else:
            line([(8,943,114),(21,943,114),(43,950,106),(57,950,96),(69,945,82)],
                 [4,6,6,4,.3],ASH,8)
            line([(10,944,118),(23,945,119),(41,951,111),(57,951,99),(68,947,83)],
                 [1,3.4,3.3,2,0],HAIR)
        line([(5,944,114),(9,952,112),(13,956,109)],[.2,1.1,0],SHADE)
        for i in range(2):
            line([(51,927-i*3,97),(60,928-i*5,89),(68,931-i*7,78)],[.4,1,0],SHADE)
        line([(17,901,112),(27,895,105),(34,882,97),(37,872,91)],
             [.2,1.3,1.1,0],SHADE)


def portrait():
    start = len(mesh.vertices)
    officer_face()
    # Mouth, lower lip and swept moustache.
    oval((0,875,103),(22,4,3),'bc755d',14)
    cord([(-28,876,100),(-15,878,105),(0,879,106),(15,878,105),(28,876,100)],
         [.3,1.4,1.6,1.4,.3],'572d25')
    for s in (-1,1):
        for i,col in enumerate([ASH,'83807b',HAIR,'c6c4b5',SILVER]):
            cord([(s*1,891+i,111),(s*11,888+i*2,113),(s*25,884+i*2,108),
                  (s*39,880+i,101),(s*51,884,96),(s*55,889,92)],
                 [2.4,4,3.8,3,1.8,0],col)
    profile([(897,0,0,115),(899,9,8,115),(904,12,13,115),(911,10,12,113),
             (927,7,8,109),(941,8,6,108),(949,0,0,106)],SKIN,16)
    for s in (-1,1):
        oval((s*10,903,113),(8,6,8),BLUSH)
        oval((s*9,900,120),(4,1.9,1.6),'653729')
    cap()
    pitch=-.18
    rot=np.array([[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rot@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rot@mesh.normals[i]


def insignia(x,y,z,r,col=LIGHT):
    edge=[]
    for i in range(11):
        t=pi*i/5
        d=r*(.46 if i%2 else 1)
        edge.append((x+d*sin(t),y+d*cos(t),z))
    surface([edge,[(x,y,z+r*.42)]*11],col,0,True)


def leaf(a,b,w,col):
    a,b=np.array(a,float),np.array(b,float)
    d=b-a
    p=np.array([-d[1],d[0],0])
    p*=w/np.linalg.norm(p)
    c=(a+b)*.5
    surface([[a,a,a],[c-p,c+[0,0,w*.65],c+p],[b,b,b]],col,.4,True)


def cap():
    profile([(960,96,108,6),(969,101,110,5),(990,107,112,3),(1010,123,119,0),
             (1036,140,129,0),(1044,138,127,0),(1056,111,103,0),(1062,0,0,0)],BLUE,40)
    profile([(960,99,110,6),(965,102,112,5),(990,108,114,4),(993,108,114,4)],INK,40)
    for y,r,d,c,h,col in [(960,100,111,6,3,BRONZE),(989,109,115,4,4,GOLD),
                          (1036,141,130,0,3,LIGHT)]:
        profile([(y,r,d,c),(y+h,r,d,c)],col,40)
    # Curved lacquer visor, twin brass piping and oak leaf embroidery.
    def bill(t,u):
        return (104*sin(t),971-9*u-11*sin(t)**2,34+(82+55*u)*cos(t))
    arc=np.linspace(-1.47,1.47,35)
    rows=[[bill(t,u) for t in arc] for u in (0,.48,1)]
    surface(rows,INK,1,True)
    surface([np.array(row)-[0,5,0] for row in rows],INK)
    surface([np.array(rows[-1])-[0,5,0],rows[-1]],INK)
    cord(rows[-1],1.7,GOLD)
    for s in (-1,1):
        oval((s*100,977,44),(8,8,6),GOLD)
        for j in range(7):
            t=s*(.105+.129*j)
            a=np.array(bill(t,.68))+[0,1,0]
            b=np.array(bill(t+s*.09,.29))+[0,1,0]
            cord([a,(a+b)/2,b],[.6,3,0],GOLD)
            cord([a,np.array(bill(t+s*.12,.77))+[0,1,0]],[2.3,.2],LIGHT)
    for y,col in [(972,BRONZE),(976,LIGHT),(980,GOLD)]:
        cord([(106*sin(a),y+5*sin(a)**2,114*cos(a)+6) for a in np.linspace(-1.25,1.25,34)],2.25,col)
    for s in (-1,1):
        for i in range(4):
            line=[(s*17,1005+i*5,128),(s*(45+i*3),1008+i*6,119),
                  (s*(62+i*6),1016+i*7,108-i*3)]
            cord(line,[3,3,0],GOLD if i%2==0 else LIGHT,5)
        for i in range(4):
            leaf((s*(4+6*i),992+3*i,128),(s*(14+8*i),995+5*i,130),3,GOLD)
    for depth,r,col in [(123,22,BRONZE),(127,20,LIGHT),(130,17,RED)]:
        oval((0,1015,depth),(r,r,5),col,18)
    insignia(0,1015,136,15)


def tunic():
    # Standing collar and folded lapels.
    profile([(799,110,98,0),(842,93,82,0),(845,65,64,0)],NAVY)
    for y,w,d in [(802,111,100),(839,96,86)]:
        profile([(y,w,d,0),(y+4,w-1,d-1,0)],GOLD)
    surface([[(0,682,127)]*2,[(-49,805,114),(49,805,114)]],SILVER)
    surface([[(0,682,131)]*2,[(-13,715,130),(13,715,130)],
             [(-8,784,120),(8,784,120)],[(-17,806,118),(17,806,118)]],INK)
    for s in (-1,1):
        edge=[(0,678,126),(s*66,762,112),(s*54,768,112),(s*92,789,90),(s*64,816,88)]
        inner=[(0,678,126),(s*29,762,124),(s*31,768,124),(s*39,789,120),(s*49,816,108)]
        surface(list(zip(inner,edge)),BLUE,.65,s<0)
        cord(edge,2.2,GOLD)
        cord(inner,2,NAVY)
        for i in range(4):
            a=.21+i*.16
            leaf((s*105*sin(a),812,97*cos(a)),(s*101*sin(a+.14),832,92*cos(a+.14)),5,GOLD)
        for j in range(3):
            x=s*(37+j*5)
            if (s,j) in [(-1,2),(1,0)]:
                continue
            oval((x,643+j*36,106+j*3),(9,9,5),BRONZE)
            oval((x,644+j*36,109+j*3),(7,7,4),LIGHT)
        # Belt stitching and pressed seams below the waist.
        cord([(s*67,578,98),(s*77,480,104),(s*93,371,117)],2,NAVY)
        cord([(s*64,578,99),(s*74,480,105),(s*90,371,118)],1,'495674')
    for y in (580,622):
        profile([(y,149,117,0),(y+3,149,117,0)],BRONZE)
    oval((0,602,119),(36,24,7),GOLD,14)
    oval((0,602,126),(25,19,4),NAVY)
    insignia(0,603,130,16)
    # Silk sash. Vary the projection across the chest, rolling both edges.
    def sash(t,u):
        x=-147+274*t+20*u
        y=810-228*t+24*u
        z=149-70*(x/150)**2+3*cos(2*pi*u)-11*t-65*(1-t)**14
        wrap=max(0,min(1,(654-y)/36))
        z+=wrap*(98*max(0,1-(x/140)**2)**.5-z)
        return x,y,z
    ts=np.linspace(0,1,22)
    for lo,hi,col in [(-1,-.87,RED),(-.87,-.79,LIGHT),(-.79,.79,SILK),(.79,.87,LIGHT),(.87,1,RED)]:
        rows=[[sash(t,u) for u in np.linspace(lo,hi,9 if col==SILK else 2)] for t in ts]
        surface(rows,col,1,True)
        surface(np.array(rows)-[0,0,1],RED)
    for u in (-1,1):
        cord([sash(t,u) for t in ts],2,RED)
    for i in range(3):
        cord([(-142,804,79),(-135,735-i*13,104),(-115,702-i*15,112),
              (-86,687-i*15,120),(-57,693-i*14,121),(-50,712-i*12,113)],
             3.6,(GOLD,BRONZE,LIGHT)[i])
    # Suspended decorations, each with a striped ribbon and struck metal rim.
    for i,col in enumerate((RED,'326387','31736a')):
        x=61+i*32
        z=119-i*10
        oval((x,754,z-10),(14,21,10),NAVY,8)
        for a,b,c in [(-14,-9,col),(-9,-5,SILVER),(-5,5,col),(5,9,SILVER),(9,14,col)]:
            surface([[(x+u*.5,749,z+3-u*.15),(x+u,777,z-u*.15)] for u in (a,b)],c,1,True)
        cord([(x-14,778,z+2),(x+14,778,z-2)],2,GOLD)
        oval((x,748,z+4),(5,6,4),GOLD,8)
        oval((x,731,z+4),(15,15,5),BRONZE,12)
        oval((x,732,z+7),(13,13,4),GOLD if i!=1 else SILVER,12)
        oval((x,732,z+10),(10,10,2),col,10)
        insignia(x,732,z+12,10)


def epaulette(s):
    center=(s*.177,.81,0)
    mesh.rings([(-.012,0,0),(-.011,.077,.081),(.008,.081,.084),
                (.019,.066,.07),(.022,0,0)],BRONZE,center,24)
    mesh.rings([(.016,.072,.076),(.022,.062,.066),(.023,0,0)],NAVY,center,24)
    arc=np.linspace(0,2*pi,27)
    for y,w,c in [(805,80,GOLD),(818,80,LIGHT),(830,65,GOLD)]:
        cord([(s*177+w*sin(a),y,(w+3)*cos(a)) for a in arc],4,c)
    for j,a in enumerate(np.linspace(-2.04,2.04,19)):
        def fringe(y,w):
            return (s*(177+w*cos(a)),y,(w+3)*sin(a))
        end=736+10*cos(2*a)
        cord([fringe(806,74),fringe(793,77),fringe(end+6,82),fringe(end,81)],
             [5,6,5,1],GOLD if j%2 else 'cc8b35')
        cord([fringe(803,78),fringe(795,80)],[6,5],LIGHT)
    edge=[(s*177+r*sin(i*pi/5),834,r*cos(i*pi/5))
          for i in range(11) for r in [49 if i%2==0 else 21]]
    surface([edge,[(s*177,845,0)]*11],LIGHT,0)


def cuff(elbow,wrist):
    for t,u,r,c in [(.58,.92,50,NAVY),(.57,.61,52,GOLD),(.65,.68,51,LIGHT),
                    (.74,.78,51,GOLD),(.9,.97,49,GOLD)]:
        cord([elbow+(wrist-elbow)*k for k in (t,u)],[r,r-1],c,16)


def regalia():
    # Saber guard and pommel follow the sword hand.
    cord([(295,639,140),(311,612,140),(308,562,140),(285,532,141),
          (254,513,140)],[8,6,5,6,8],GOLD,8)
    oval((254,496,140),(21,15,21),GOLD,12)
    oval((251,640,152),(18,17,10),BRONZE)
    insignia(251,640,162,13)


def glove(s):
    x,y,z=(245,587,140) if s>0 else (-174,737,195)
    for j in range(4):
        h=y+23-j*15
        cord([(x+34*s,h,z-6),(x+26*s,h,z+16),(x+8*s,h-1,z+25),
              (x-7*s,h-2,z+24),(x-12*s,h-2,z+20)],
             [9,10,9,8,4],'f4ead5' if j<3 else 'dccfba',8)
    cord([(x-32*s,y+16,z-9),(x-25*s,y+23,z+17),(x-13*s,y+12,z+28),
          (x-9*s,y+7,z+29)],[14,13,10,3],'f4ead5',8)
