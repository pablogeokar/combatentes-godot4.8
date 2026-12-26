"""Lieutenant in service dress. Thousandths of a board square, Y up, +Z front."""
from math import sin, cos, pi
import numpy as np
import build_sentinel as mesh
from marechal import officer_face, surface, oval, profile, cord, insignia, GOLD, LIGHT, BRONZE
from coronel import panel

SKIN, OLIVE, DARK = 'c68b63','62643e','303825'
INK, HIDE, TAN = '16191f','502e20','99633a'
CREAM, SCARLET = 'f0e6ca','87282a'


def portrait():
    start=len(mesh.vertices)
    officer_face(youthful=True,skin=SKIN)
    profile([(897,0,0,115),(900,8,7,115),(904,10,12,116),
             (912,8,11,113),(931,6,7,109),(945,0,0,108)],SKIN,16)
    for s in (-1,1):
        oval((s*9,903,113),(7,5,7),'b97756')
        oval((s*9,900,119),(3,1.8,2),'683728')
        cord([(s*4,898,110),(s*5,890,107),(s*7,886,107)],[2,1.5,.2],'d69974')
        cord([(0,883,107),(s*6,885,107),(s*16,882,104),(s*27,881,100)],
             [1.5,2.6,2,0],'a3614d')
        for i in range(3):
            cord([(s*(71+3*i),961,70-i*6),(s*(80+i*2),940,55-i*6),
                  (s*(78+i*2),913+i*4,50-i*6)],[4,5,0],('754b32','4b2f21','36251c')[i])
    oval((0,877,104),(18,4,4),'be765e',14)
    cord([(-27,881,100),(-13,880,105),(0,880,108),(13,880,105),(27,881,100)],
         [.2,1.2,1.5,1.2,.2],'5a3024')
    cord([(-13,870,101),(0,869,103),(13,870,101)],[0,1.2,0],'96513c')
    cap()
    pitch=-.18
    rotation=np.array([[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot=np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i]=pivot+rotation@(mesh.vertices[i]-pivot)
        mesh.normals[i]=rotation@mesh.normals[i]


def cap():
    profile([(960,96,109,6),(991,107,114,4),(1027,140,131,2),
             (1036,140,131,2),(1053,110,103,2),(1061,0,0,2)],OLIVE,40)
    profile([(958,99,111,6),(991,109,116,4)],INK,40)
    for y,w,d,h,c in [(958,101,113,3,HIDE),(988,110,118,4,SCARLET),
                      (1031,141,132,5,DARK),(1036,141,132,2,'cfab63')]:
        profile([(y,w,d,5),(y+h,w,d,5)],c,40)
    for t in np.linspace(pi/4,7*pi/4,7):
        cord([(109*sin(t),990,116*cos(t)+4),(141*sin(t),1033,132*cos(t)+2)],1.4,DARK)
    def visor(t,u):
        return (105*sin(t),971-9*u-11*sin(t)**2,31+(85+52*u)*cos(t))
    arc=np.linspace(-1.46,1.46,36)
    rows=[[visor(t,u) for t in arc] for u in (0,.55,1)]
    surface(rows,INK,1,True)
    surface(np.array(rows)-[0,6,0],INK)
    surface([np.array(rows[-1])-[0,6,0],rows[-1]],HIDE)
    cord(rows[-1],1.5,GOLD)
    cord([np.array(visor(t,.85))+[0,1,0] for t in arc],1,'777360')
    for y,r,c in [(976,5,TAN),(979,2,GOLD),(973,1.5,BRONZE)]:
        cord([(108*sin(t),y+5*sin(t)**2,8+116*cos(t)) for t in arc],r,c)
    for s in (-1,1):
        oval((s*106,980,38),(7,8,7),GOLD)
        for i in range(3):
            cord([(s*18,1003+i*5,131),(s*(35+i*4),1004+i*6,125),
                  (s*(48+i*6),1009+i*7,116)],[2,3,0],GOLD)
    oval((0,1015,130),(23,24,6),BRONZE,16)
    oval((0,1015,134),(20,21,6),DARK,16)
    insignia(0,1015,140,18,LIGHT)


def tunic():
    # Standing collar, pressed shirt and tapered tie.
    profile([(798,108,97,0),(838,91,81,0),(842,61,60,0)],DARK)
    profile([(833,96,86,0),(838,93,83,0)],SCARLET)
    profile([(838,93,83,0),(840,92,82,0)],GOLD)
    surface([[(0,680,125)]*2,[(-51,811,110),(51,811,110)]],CREAM)
    surface([[(0,685,130)]*2,[(-14,714,128),(14,714,128)],
             [(-9,785,119),(9,785,119)],[(-17,806,115),(17,806,115)]],INK)
    panel((0,749,126),26,5,6,GOLD)
    for s in (-1,1):
        outer=[(0,672,127),(s*65,758,114),(s*49,764,115),
               (s*86,787,95),(s*58,816,91)]
        inner=[(0,672,127),(s*29,758,124),(s*31,764,123),
               (s*40,787,117),(s*48,816,106)]
        surface(list(zip(inner,outer)),'424c30',.65,s<0)
        cord(outer,2.3,'b6995b')
        cord(inner,2,DARK)
        panel((s*47,820,91),22,7,6,GOLD,-s*.45)
        for i in range(3):
            x=s*(31+6*i)
            y=640+32*i
            oval((x,y,109+i*3),(8,8,5),BRONZE,8)
            oval((x,y+1,112+i*3),(6,6,4),LIGHT,8)
        # Box pleat and scalloped pocket flap.
        panel((s*97,690,103),65,74,26,'555a36',-s*.47)
        panel((s*97,683,107),16,56,9,OLIVE,-s*.47)
        flap=[(s*(97+k),y,111-k*.47) for k,y in
              [(-33,705),(-14,706),(0,696),(14,706),(33,705)]]
        surface([flap,[(x,728,z) for x,y,z in flap]],DARK,1,s<0)
        cord(flap,1.7,'ada470')
        oval((s*97,707,113),(6,6,4),GOLD,8)
        cord([(s*77,440,116),(s*64,506,108),(s*57,578,98)],2,DARK)
        cord([(s*73,440,118),(s*60,506,110),(s*53,578,100)],1.4,'89865b')
        # Leather belt keepers.
        panel((s*77,602,106),16,54,12,HIDE,-s*.45)
        oval((s*77,618,108),(4,4,3),BRONZE,8)
    for y in (581,620):
        profile([(y,149,117,0),(y+2,149,117,0)],TAN)
    profile([(430,165,133,0),(444,164,132,0)],DARK)
    profile([(444,164,132,0),(447,163,131,0)],'bd975a')
    panel((0,602,125),63,43,14,BRONZE)
    panel((0,602,129),54,34,8,GOLD)
    panel((0,602,132),44,26,7,DARK)
    insignia(0,602,133,13)
    decorations()


def decorations():
    # Striped service ribbon and suspended enamel medal.
    for i,c in enumerate((SCARLET,'e2aa42',CREAM,'21405a',CREAM,'e2aa42',SCARLET)):
        panel((72+i*8,770,122-i*4),8,18,16,c,-.5)
    cord([(67,781,125),(125,781,96)],2,GOLD)
    panel((96,751,113),23,21,10,SCARLET,-.47)
    panel((96,751,115),7,21,5,CREAM,-.47)
    oval((96,741,115),(5,6,4),GOLD,8)
    oval((96,727,117),(14,14,5),BRONZE,12)
    oval((96,727,120),(11,11,4),'223746',12)
    insignia(96,727,124,10)
    # Two draped cords linking the shoulder clasp to the lapel.
    for i,c in enumerate((GOLD,'c49447')):
        arc=[]
        for t in np.linspace(0,1,20):
            arc.append((-148+86*t-12*sin(pi*t),799-30*t-(59+18*i)*sin(pi*t),
                        75+43*t+21*sin(pi*t)))
        cord(arc,3.3,c)
    for x,y,z in [(-146,798,75),(-64,769,118)]:
        oval((x,y,z),(11,11,6),BRONZE)
        insignia(x,y,z+5,9)


def shoulder(s):
    for y,w,c in [(814,40,DARK),(821,41,SCARLET),(826,37,DARK)]:
        edge=[(s*x,y,z) for x,z in [(105,0),(126,w),(218,w),(218,-w),(126,-w),(105,0)]]
        surface([np.array(edge)-[0,9,0],edge,[(s*167,y,0)]*6],c,0,s<0)
    oval((s*126,828,0),(7,4,7),GOLD,8)
    for z in (-32,32):
        cord([(s*127,827,z),(s*213,827,z)],1.6,GOLD)
    cord([(s*179,808,42),(s*179,829,38),(s*179,829,-38),(s*179,808,-42)],7,GOLD,8)


def glove(s,elbow,wrist):
    for t,u,r,c in [(.53,.92,51,DARK),(.52,.57,53,GOLD),(.65,.69,52,'b39960'),
                    (.81,.85,50,SCARLET),(.86,.94,50,HIDE)]:
        cord([elbow+(wrist-elbow)*v for v in (t,u)],[r,r-1],c,16)
    if s<0:
        for i in range(4):
            x=-224+i*16
            cord([(x,508,85),(x,491,104),(x,468,99),(x,454,83),(x,458,69)],
                 [10,11,10,9,4],'65412c',8)
            cord([(x-4,492,114),(x+4,492,114)],1,'b38459',5)
        cord([(-172,513,82),(-163,500,99),(-171,484,107),(-183,484,108)],
             [13,14,10,4],'75472c',8)
    else:
        for i in range(4):
            y=599-i*15
            cord([(227,y,125),(232,y,145),(220,y,163),(201,y,171),
                  (186,y-1,165),(181,y-4,156)],[10,11,10,9,8,4],'70452c',8)
        cord([(165,584,134),(172,598,156),(183,601,170),(195,590,174),
              (198,584,173)],[14,13,11,9,4],'875637',8)


def sabre():
    # Diamond section with a polished ridge and a swept point.
    def blade(t):
        return np.array([207+29*t+24*t**3,641+401*t,140-30*t])
    sections=[]
    for t in (0,.08,.36,.62,.8,.92,.97,1):
        w=np.interp(t,[0,.8,.95,1],[18,12,7,0])
        sections.append([blade(t)+[x*w,0,z*w] for x,z in
                         [(-1,0),(-.74,.22),(0,.43),(.74,.22),(1,0),
                          (.74,-.22),(0,-.43),(-.74,-.22),(-1,0)]])
    colors=['eef0dd','aab6b9','72818a','f1f0db','94a0a3','62717b','99acb1','d7dace','eef0dd']
    surface(sections,lambda j,i:(colors[i],1),.15)
    cord([(207,491,140),(207,642,140)],16,HIDE,12)
    for y in range(503,631,11):
        cord([(207,y,140),(207,y+3,140)],17,BRONZE,12)
    oval((207,495,140),(21,18,21),GOLD,12)
    oval((207,494,156),(11,10,7),DARK)
    insignia(207,494,163,8)
    # Curved knuckle guard, quillon and inset badge.
    cord([(147,626,140),(160,637,140),(207,642,140),(251,637,140),
          (264,621,140),(270,594,140),(264,551,140),(246,526,140),(211,507,140)],
         [5,9,13,10,8,6,6,7,9],GOLD,10)
    oval((146,626,140),(10,10,10),BRONZE)
    cord([(246,635,141),(251,606,160),(252,568,164),(241,533,154),(210,508,142)],
         [6,4,4,4,6],BRONZE,8)
    oval((207,638,142),(32,15,26),BRONZE,14)
    oval((207,637,163),(17,16,6),GOLD,12)
    oval((207,637,167),(13,12,4),DARK,12)
    insignia(207,637,171,11)
    cord([(207,645,140),(209,666,138)],[21,18],GOLD,10)
