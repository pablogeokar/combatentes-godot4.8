"""Generate the playable GLB gallery with Python 3 and NumPy."""
from math import pi, sin, cos
import numpy as np
import build_sentinel as mesh
import marechal
import general
from build_sentinel import (patch, rings, stud, lathe, pedestal, boots, hood,
                            IRON, EDGE, DARK, OAK, BRASS, CLOTH, LINING)

NAMES = ["Espiao", "Soldado", "CaboArmeiro", "Sargento", "Tenente", "Capitao",
         "Major", "Coronel", "General", "Marechal", "Bomba", "Bandeira"]
NAVY, BLUE, GOLD, BLACK = "283748", "2964ab", "efbe60", "171820"
SAND, HIDE, BROWN, RED = "b1996e", "634834", "644927", "9e342a"
FIELD, MOSS, GREY, WHITE = "6f7346", "424b32", "aeb7b9", "e5dbc4"
COATS = [NAVY, FIELD, SAND, "676641", "62643e", MOSS, FIELD, "535836", "817052", NAVY]


def rod(a,b,r,color,end=None,n=8):
    """Tapered sleeve, shaft or barrel along an arbitrary axis."""
    a,b = np.array(a),np.array(b)
    y = b-a
    y = y / np.linalg.norm(y)
    x = np.cross(y,[0,0,1] if abs(y[2]) < .95 else [1,0,0])
    x /= np.linalg.norm(x)
    z = np.cross(x,y)
    arc = np.linspace(0,2*pi,n+1)[:,None]
    ring = x*np.sin(arc) + z*np.cos(arc)
    lo,hi = a+ring*r,b+ring*(r if end is None else end)
    patch([lo,hi],color,1)
    patch([lo*0+a,lo],color,0)
    patch([hi,hi*0+b],color,0)


def block(p,w,h,d,color):
    rings([(-h/2,0,0),(-h/2,w*.707,d*.707),(h/2,w*.707,d*.707),
           (h/2,0,0)],color,p,4,0,pi/4)


def gem(x,y,z,r,color=GOLD):
    stud((x,y,z),(r,r,r*.52),color,6)


def band(y,rx,rz,h,color):
    rings([(y-h/2,rx,rz),(y+h/2,rx,rz)],color,count=20)


def star(x,y,z,r,color=GOLD):
    edge = [(x+r*k*sin(i*pi/5), y+r*k*cos(i*pi/5), z)
            for i in range(11) for k in [1 if i%2==0 else .47]]
    patch([edge,[(x,y,z+.008)]*11],color,0,True)


def head(rank):
    if rank==9:
        general.portrait()
        return
    if rank==10:
        marechal.portrait()
        return
    start = len(mesh.vertices)
    skin = ["ae704f","c38965","bd8460","a4714b","c68b63","af7655",
            "ae7250","aa7855","b38766","b38869"][rank-1]
    hair = GREY if rank >= 9 else "3a2a22"
    if rank == 1:
        hood("37465a")
        stud((0,.917,.043),(.102,.11,.105),NAVY,14)
        stud((0,.978,.164),(.053,.022,.015),skin,12)
        for s in [-1,1]:
            stud((s*.022,.974,.18),(.012,.004,.003),WHITE)
            gem(s*.022,.974,.184,.004,BLACK)
            rod((s*.006,.98,.181),(s*.035,.989,.174),.004,BLACK)
        stud((0,.927,.158),(.069,.036,.034),NAVY,12)
        for h in [.939,.95]:
            rod((-.043,h,.182),(.043,h+.006,.182),.005,BLACK)
    else:
        rings([(.842,.036,.052),(.861,.057,.069),(.887,.076,.082),
               (.922,.089,.088),(.958,.09,.084),(1,.085,.078),(1.034,0,0)],
              skin,(0,0,.024),14,.48)
        stud((0,.962,-.013),(.094,.088,.098),hair,12)
        for side in [-1,1]:
            x = side*.037
            stud((side*.088,.915,.018),(.014,.028,.016),skin)
            stud((x,.93,.104),(.017,.0055,.005),"e0c8aa")
            gem(x,.931,.11,.0056,BLACK)
            rod((x*.43,.943,.113),(x*1.57,.95,.091),.0065,hair,.004)
            if rank in [2,3,4,6]:
                rod((side*.086,.979,.053),(side*.064,.857,.062),.009,HIDE)
            rod((x*.51,.936,.111),(x*1.48,.936,.102),.0025,"573f30")
            rod((x*.62,.925,.109),(x*1.32,.923,.102),.002,"80553d")
        rod((0,.938,.104),(0,.901,.119),.007,skin,.014)
        rod((-.024,.881,.101),(.024,.881,.101),.0035,"64372a")
        if rank in [4,7]:
            for sign in [-1,1]:
                rod((0,.894,.109),(sign*.04,.884,.096),.009,hair,.004)
    if rank in [2,3,4,6]:
        helmet = {2:FIELD,3:"897957",4:"77774d",6:MOSS}[rank]
        def camo(j,i):
            return ([MOSS,"81734c",FIELD,"99905d"][(i//3+j//2+i%2)%4],1)
        rings([(.964,0,0),(.964,.122,.133),(.979,.119,.132),(.995,.111,.122),
               (1.041,.102,.11),(1.077,.067,.074),(1.087,.025,.03),(1.089,0,0)],
              camo if rank==4 else helmet,count=20,smooth=.66)
        band(.968,.123,.135,.009,DARK)
        if rank == 3:
            band(1.014,.113,.124,.033,HIDE)
            for s in [-1,1]:
                for z,r,c in [(.104,.046,DARK),(.119,.04,EDGE),(.13,.033,"324458")]:
                    rod((s*.049,1.016,z),(s*.049,1.016,z+.012),r,c,n=12)
                rod((s*.049-.015,1.006,.143),(s*.049+.01,1.034,.144),.003,WHITE)
        if rank == 4:
            band(.991,.115,.126,.017,MOSS)
            block((0,1.01,.125),.049,.056,.021,DARK)
        if rank == 6:
            for x in [-.015,.015]:
                rod((x,.989,.127),(x,1.044,.111),.007,WHITE)
    elif rank == 8:
        band(.974,.096,.10,.025,BLACK)
        stud((-.026,1.007,0),(.148,.061,.118),NAVY,16)
        block((.045,1.014,.103),.043,.046,.012,BLACK)
        star(.045,1.014,.111,.021)
    elif rank != 1:
        color = COATS[rank-1]
        peaked = rank != 7
        rings([(.96,.093,.094),(.989,.103,.105),(1.036,.142 if peaked else .109,.132 if peaked else .11),
               (1.054,.112,.103),(1.061,0,0)],color,count=20)
        band(.976,.103,.106,.027,DARK if peaked else MOSS)
        stud((0,.962,.088),(.105,.013,.081),BLACK if peaked else FIELD,16)
        band(.989,.106,.108,.011,GOLD if rank>=9 else HIDE)
        star(0,1.017,.123 if peaked else .111,.024)
    # A slight upward gaze for the oblique game camera.
    pitch = -.18 if rank != 1 else -.075
    yaw = {2:-.18,3:.1,4:.24,6:.2,7:-.26,8:.1,9:-.12}.get(rank,0)
    rot = np.array([[cos(yaw),0,sin(yaw)],[0,1,0],[-sin(yaw),0,cos(yaw)]]) @ np.array(
        [[1,0,0],[0,cos(pitch),-sin(pitch)],[0,sin(pitch),cos(pitch)]])
    pivot = np.array([0,.91,.01])
    for i in range(start,len(mesh.vertices)):
        mesh.vertices[i] = pivot + rot @ (mesh.vertices[i]-pivot)
        mesh.normals[i] = rot @ mesh.normals[i]


def coat(rank,cloth):
    boots(.115)
    for s in [-1,1]:
        rod((s*.115,.29,.022),(s*.078,.557,0),.054,cloth,.08,12)
        rod((s*.115,.306,.022),(s*.113,.34,.022),.061,OAK,.065,12)
        rod((s*.103,.36,.019),(s*.103,.394,.018),.068,cloth,.06)
    # Flared tunic and fitted upper chest.
    hem = {1:.44,5:.43,7:.44,9:.278,10:.356}.get(rank,.483)
    width = {9:.223,10:.207}.get(rank,.162)
    rings([(hem,0,0),(hem,width,.129),(.563,.146,.106),(.626,.138,.104),
           (.764,.169,.115),(.806,.159,.091),(.84,.087,.063),(.84,0,0)],
          cloth,count=18,smooth=.65)
    trim = BRASS if rank==10 else MOSS if rank==9 else OAK
    band(hem+.007,width+.001,.131,.014,trim)
    rod((0,hem+.012,.131),(0,.579,.109),.004,trim)
    for s in [-1,1]:
        for h in [.523,.559]:
            if rank!=9 and h > hem:
                gem(s*.021,h,.116,.005,BRASS)
        if rank==10:
            rod((s*.115,.49,.094),(s*.124,.41,.099),.009,trim)
            rod((s*.11,.479,.096),(s*.116,.453,.1),.011,cloth)
        # Boot straps and gaiter buckles.
        for h in [.254,.294]:
            rings([(0,.054,.058),(.012,.054,.058)],OAK,(s*.115,h,.027),12)
            block((s*.14,h+.006,.08),.019,.013,.008,BRASS)
    band(.602,.148,.116,.05,OAK)
    if rank<9:
        block((0,.602,.118),.055,.039,.012,BRASS)
    rod((0,.797,0),(0,.894,0),.071,cloth,.062)
    if rank in [1,8,9,10]:
        # Wind-swept pleats and edging of the short mantle or officer's cloak.
        rows = []
        for t,w in [(0,.268),(.12,.248),(.55,.199),(.92,.197),(1,.075)]:
            row = []
            for a in np.linspace(-1.44,1.44,34):
                ripple = 1+.08*cos(15*a+.25*t)
                y0 = (.32 if rank in [1,10] else .44)+.054*cos(5*a)
                row.append((w*sin(a)*ripple,y0+(.835-y0)*t,
                            -.066-(.17-.117*t)*cos(a)*ripple))
            rows.append(row)
        patch(rows,cloth,.34,True)
        patch(rows,LINING if rank!=10 else "713331",.35)
        patch([np.array(rows[0])-[0,.013,0],rows[0]],GOLD if rank==10 else IRON,.55,True)
    if rank==9:
        general.tunic()
        return
    if rank==10:
        marechal.tunic()
        return
    if rank in [5,7]:
        patch([[(-.001,.675,.124),(.001,.675,.124)],[(-.076,.827,.085),(.076,.827,.085)]],WHITE,.35)
        rod((0,.704,.124),(0,.823,.1),.009,DARK,.018)
        for s in [-1,1]:
            rod((s*.085,.816,.086),(0,.677,.125),.024,cloth,.008)
            for j in range(3):
                gem(s*.037,.642+j*.036,.111,.006)
            block((s*.098,.709,.094),.067,.043,.016,cloth)
            gem(s*.095,.718,.105,.006)
        for i,c in enumerate([RED,GOLD,BLUE,WHITE,RED][:max(2,rank-5)]):
            block((.056+i*.014,.765,.113),.013,.024,.015,c)
        if rank>=7:
            for x in [.066,.108]:
                star(x,.724,.116,.019)
    else:
        for s in [-1,1]:
            rod((s*.122,.796,.069),(s*.091,.621,.086),.025,HIDE)
            block((s*.108,.731,.101),.045,.024,.016,BRASS)
            block((s*.095,.587,.109),.07,.066,.035,HIDE)
            gem(s*.095,.596,.128,.006)
        for i in range(3):
            gem(0,.657+.046*i,.113,.007,BRASS)
    if rank in [2,3,6,8]:
        for s in [-1,1]:
            block((s*.053,.703,.112),.065,.065,.013,cloth)
            block((s*.053,.729,.121),.071,.016,.009,MOSS if rank!=3 else HIDE)
            gem(s*.053,.724,.128,.005,BRASS)
            rod((s*.118,.777,.078),(s*.127,.806,-.08),.024,HIDE)
    if rank in [1,6,8]:
        for i in range(3):
            band(.817+i*.02,.116-i*.006,.111-i*.004,.024,BLACK if rank==1 else MOSS)
        rings([(.864,.106,.106),(.873,.085,.09),(.852,.063,.066)],NAVY if rank==1 else FIELD)
        for j in range(2):
            band(.823+.021*j,.117-.006*j,.112-.004*j,.006,NAVY if rank==1 else FIELD)
    if rank == 4:
        for y in [.646,.69,.734]:
            block((0,y,.127),.211,.039,.03,FIELD)
    if rank==8:
        block((.119,.741,.125),.07,.116,.048,DARK)
        rod((.132,.786,.122),(.151,1.022,.127),.006,BLACK)
        for y in [.723,.741,.759]:
            block((.119,y,.153),.046,.005,.008,IRON)


def arms(rank,cloth):
    poses = {
        1: ((.016,.63,.18),(.184,.49,.124)),
        2: ((-.125,.553,.164),(.138,.732,.164)),
        3: ((-.158,.58,.17),(.132,.606,.164)),
        4: ((-.118,.688,.172),(.118,.667,.169)),
        5: ((-.199,.49,.066),(.193,.575,.128)),
        6: ((-.19,.5,.108),(.174,.849,.17)),
        7: ((-.129,.574,.136),(.129,.574,.136)),
        8: ((-.144,.643,.169),(.122,.531,.14)),
        9: ((-.175,.562,.144),(.084,.68,.191)),
        10: ((-.173,.739,.162),(.236,.587,.132))}
    # UV2.x identifies the arm that carries each rigid accessory in combat.
    joints = [(0, 0)] * len(mesh.vertices)
    def mark(side):
        joints.extend([(.25 if side < 0 else .75, 0)] * (len(mesh.vertices) - len(joints)))

    for s,hand in zip([-1,1],poses[rank]):
        shoulder = np.array([s*.162,.756,0])
        elbow = np.array([s*.222,.601,.061])
        if rank==6 and s==1:
            elbow = np.array([.224,.647,.156])
        if rank in (1,4,8,9) and hand[1]>.63:
            elbow[2] = .122
        wrist = elbow*.12+np.array(hand)*.88
        stud(shoulder,(.071,.071,.078),cloth,10)
        rod(shoulder,elbow,.07,cloth,.054,12)
        stud(elbow,(.055,.054,.055),cloth)
        rod(elbow,wrist,.054,cloth,.042,10)
        rod(elbow*.16+wrist*.84,wrist,.047,GOLD if rank==10 else HIDE,.046)
        stud(hand,(.044,.046,.042),OAK if rank<10 else WHITE)
        stud(np.array(hand)+[-s*.017,.025,.016],(.021,.026,.02),HIDE if rank<10 else WHITE)
        if rank==9:
            general.glove(s,elbow*1000,wrist*1000)
        if rank==10:
            marechal.glove(s)
            marechal.cuff(elbow*1000,wrist*1000)
        mark(s)
        if rank==10:
            marechal.epaulette(s)
        elif rank==9:
            general.shoulder(s)
        elif rank>=5:
            block((s*.155,.821,0),.114,.016,.066,MOSS)
            for j in range(1+(rank-5)%3):
                block((s*(.188-j*.023),.833,0),.01,.007,.058,GOLD)
        elif rank==4:
            for j in range(3):
                for k in [-1,1]:
                    rod((s*.25,.704+j*.023,.026),(s*.237,.72+j*.023,.026+k*.034),.007,GOLD)
        joints.extend([(0, 0)] * (len(mesh.vertices) - len(joints)))
    if rank==1:
        rod((-.065,.568,.208),(.071,.686,.208),.016,OAK)
        rod((.043,.716,.207),(.102,.657,.207),.011,IRON)
        rod((.071,.686,.208),(.244,.878,.208),.027,GREY,0,4)
    elif rank==2:
        rod((-.237,.479,.181),(.094,.699,.181),.037,HIDE,.023)
        rod((.012,.666,.183),(.284,.844,.183),.021,DARK,.014)
        rod((.275,.84,.184),(.305,.859,.184),.018,IRON)
        block((-.04,.577,.177),.061,.072,.035,DARK)
        rod((-.219,.491,.184),(-.069,.591,.184),.044,HIDE,.034,4)
        rod((.038,.676,.186),(.165,.759,.186),.029,HIDE,.023)
        rod((.247,.82,.184),(.257,.827,.184),.021,IRON)
    elif rank==3:
        rod((-.164,.527,.18),(-.164,.766,.18),.016,IRON)
        for s in [-1,1]:
            rod((-.164,.766,.18),(-.164+s*.031,.792,.18),.015,GREY)
            rod((-.164+s*.031,.792,.18),(-.164+s*.031,.83,.18),.014,GREY)
        mark(-1)
        for s in [-1,1]:
            rod((.131+s*.022,.567,.193),(.131,.72,.193),.012,RED)
            rod((.131,.72,.193),(.131+s*.017,.778,.193),.012,IRON,.007)
        gem(.131,.72,.206,.014,GREY)
    elif rank==4:
        rod((-.23,.739,.189),(.174,.639,.189),.026,DARK,.034)
        rod((-.314,.76,.189),(-.205,.734,.189),.015,IRON)
        block((.009,.634,.19),.049,.095,.036,BLACK)
        rod((-.166,.732,.189),(-.039,.699,.189),.032,IRON,.034)
        rod((-.061,.756,.189),(.06,.726,.189),.017,DARK)
        block((0,.712,.189),.025,.061,.026,BLACK)
    elif rank in (5,10):
        x = .254 if rank==10 else .207
        rod((x,.49,.14),(x,.637,.14),.016,HIDE)
        rod((x-.067,.639,.14),(x+.067,.639,.14),.012,GOLD)
        rod((x,.643,.14),(x+.053,1.042,.11),.021,GREY,.003,4)
        if rank==10:
            marechal.regalia()
        mark(1)
        if rank==10:
            rod((-.174,.691,.195),(-.174,.871,.195),.02,NAVY)
            for y in [763,798,833]:
                marechal.insignia(-174,y,215,12)
            for h in [.69,.721,.854,.873]:
                rod((-.174,h,.195),(-.174,h+.011,.195),.023,GOLD)
    elif rank==6:
        block((.179,.84,.19),.067,.145,.049,BLACK)
        rod((.199,.898,.19),(.224,1.091,.18),.007,DARK)
        for y in [.852,.869,.886]:
            block((.179,y,.218),.047,.005,.007,IRON)
    elif rank==7:
        rod((-.179,.553,.159),(.176,.589,.159),.032,WHITE)
        rod((-.015,.57,.159),(.005,.572,.159),.033,RED)
    elif rank==8:
        rod((-.189,.677,.196),(.213,.497,.196),.031,DARK,.023)
        rod((-.311,.729,.197),(-.18,.675,.196),.015,IRON)
        rod((-.121,.658,.196),(.073,.571,.196),.036,IRON)
        block((.014,.558,.196),.043,.107,.038,DARK)
        rod((-.126,.725,.196),(-.021,.678,.196),.019,DARK)
        block((-.072,.666,.196),.023,.064,.029,BLACK)
    elif rank==9:
        rod((-.173,.113,.146),(-.173,.58,.146),.013,OAK)
        stud((-.173,.600,.146),(.028,.024,.028),BRASS)
        general.insignia(-173,601,173,15)
        for y in [.116,.49,.511,.583]:
            rod((-.173,y,.146),(-.173,y+.01,.146),.016,GOLD)

    mark(-1 if rank in (1,9,10) else 1)
    if rank == 9:
        for s in [-1,1]:
            rod((s*.045,.66,.148),(s*.041,.757,.128),.038,BLACK,.028)
            rod((s*.045,.639,.152),(s*.045,.67,.146),.042,IRON)
        general.optics()
        joints.extend([(.5,0)] * (len(mesh.vertices) - len(joints)))
    return joints


def bomb():
    rings([(.111,0,0),(.111,.358,.358),(.171,.32,.32),(.195,.304,.304),(.195,0,0)],
          "515159",count=4,smooth=0,angle=pi/4)
    for s in [-1,1]:
        for t in [-1,1]:
            stud((s*.188,.194,t*.188),(.02,.017,.02),BRASS)
    lathe([(.193,.136),(.24,.136),(.263,.105)],IRON)
    center = np.array([0,.484,0])
    stud(center,(.255,)*3,"52535a",28)
    band(.484,.26,.26,.102,DARK)
    for y in [.433,.535]:
        band(y,.262,.262,.011,IRON)
    for a in np.linspace(0,2*pi,18,endpoint=False):
        patch([[(.262*sin(t),y,.262*cos(t)) for t in np.linspace(a+shift,a+shift+.166,4)]
               for y,shift in [(.443,0),(.525,.183)]],"e4ac3a",.8)
        for y in [.402,.566]:
            stud((.241*sin(a),y,.241*cos(a)),(.011,)*3,IRON,6)
    for h,n in [(0,1),(.82,6),(1.57,8),(2.22,5)]:
        for a in np.linspace(0,2*pi,n,endpoint=False):
            u = np.array([sin(a)*sin(h),cos(h),cos(a)*sin(h)])
            rod(center+u*.248,center+u*.27,.041,DARK)
            rod(center+u*.27,center+u*.337,.024,GREY,.02)
    for x in [-.19,.19]:
        block((x,.141,.232),.046,.054,.032,DARK)
        gem(x,.147,.249,.009,GREY)
    for i in [-1,0,1]:
        gem(.035*i,.158,.235,.011,"ff5934")


def flag():
    for j in range(3):
        r = .34-j*.025
        y = .111+j*.063
        rings([(0,0,0),(0,r,r),(.053,r-.014,r-.014),(.062,r-.024,r-.024),(.062,0,0)],
              ["756957","998971","baa883"][j],(0,y,0),4,0,pi/4)
    for s in [-1,1]:
        for t in [-1,1]:
            block((s*.135,.326,t*.135),.114,.064,.114,SAND)
    x = -.156
    rod((x,.21,0),(x,1.062,0),.021,OAK,.015)
    for y in [.356,.657,1.033]:
        rod((x,y,0),(x,y+.025,0),.026,GOLD)
    rod((x,1.063,0),(x,1.154,0),.038,GOLD,0,5)
    def silk(u,v):
        return (x+u*.493,.647+.374*v-.077*u+.029*sin(8*u+v),
                .065*sin(u*8+v*.6)+.012*u*cos(v*5))
    for l,h,col in [(0,.047,GOLD),(.047,.953,"434f34"),(.953,1,GOLD)]:
        cloth = [[silk(u,v) for u in np.linspace(0,1,28)] for v in np.linspace(l,h,7)]
        for flip in [True,False]:
            patch(cloth,col,.9,flip)
    for s in [-1,1]:
        # Embroidered shield and outstretched wings follow the folds on both faces.
        def relief(u,v):
            return np.array(silk(u,v))+[0,0,s*.004]
        for wing in [-1,1]:
            for i in range(3):
                patch([[relief(.5+wing*.096,.45+i*.07),relief(.5+wing*(.236+i*.037),.52+i*.086)],
                       [relief(.5+wing*.096,.505+i*.07),relief(.5+wing*(.23+i*.04),.583+i*.086)]],
                      GOLD,.5,wing*s<0)
        for scale,color,offset in [(1,GOLD,.009),(.8,NAVY,.014),(.5,GOLD,.02)]:
            patch([[relief(.5+w*scale*u,.5+v*scale)+[0,0,s*offset] for u in np.linspace(-1,1,9)]
                   for w,v in [(.001,-.247),(.115,-.075),(.12,.162)]],color,.8,s<0)


def generate():
    models = []
    joints = {}
    for i,name in enumerate(NAMES):
        pedestal(BLUE)
        if name == "Bomba":
            bomb()
        elif name == "Bandeira":
            flag()
        else:
            coat(i+1,COATS[i])
            head(i+1)
            joints[name] = arms(i+1,COATS[i])
        models.append((name,[(i%4-1.5)*.95,0,(i//4-1)*1.5],mesh.take_mesh()))
    mesh.export(mesh.OUT.with_name("army.glb"),models,joints)


if __name__ == "__main__":
    generate()
