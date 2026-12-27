"""Generate the playable GLB gallery with Python 3 and NumPy."""
from math import pi, sin, cos
import numpy as np
import build_sentinel as mesh
import marechal
import general
import coronel
import major
import capitao
import tenente
import sargento
import cabo_armeiro
import soldado
import espiao
import bomba
import bandeira
from build_sentinel import (patch, rings, stud, lathe, pedestal, boots,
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
    if rank==2:
        soldado.portrait()
        return
    if rank==3:
        cabo_armeiro.portrait()
        return
    if rank==4:
        sargento.portrait()
        return
    if rank==5:
        tenente.portrait()
        return
    if rank==6:
        capitao.portrait()
        return
    if rank==7:
        major.portrait()
        return
    if rank==8:
        coronel.portrait()
        return
    if rank==9:
        general.portrait()
        return
    if rank==10:
        marechal.portrait()
        return
    espiao.portrait()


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
        patch(rows,espiao.INK if rank==1 else LINING if rank!=10 else "713331",.35)
        patch([np.array(rows[0])-[0,.013,0],rows[0]],espiao.TEAL if rank==1 else GOLD if rank==10 else IRON,.55,True)
    if rank==8:
        coronel.tunic()
        return
    if rank==9:
        general.tunic()
        return
    if rank==10:
        marechal.tunic()
        return
    if rank==6:
        capitao.tunic()
        return
    if rank==7:
        major.tunic()
        return
    if rank==2:
        soldado.tunic()
        return
    if rank==3:
        cabo_armeiro.tunic()
        return
    if rank==4:
        sargento.tunic()
        return
    if rank==5:
        tenente.tunic()
        return
    espiao.tunic()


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
    def mark(side, weapon=False):
        # A separate rigid grip allows wrist rotation without bending blades.
        group = .95 if weapon else (.25 if side < 0 else .75)
        joints.extend([(group, 1)] * (len(mesh.vertices) - len(joints)))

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
        stud(hand,(.044,.046,.042),espiao.INK if rank==1 else OAK if rank<10 else WHITE)
        stud(np.array(hand)+[-s*.017,.025,.016],(.021,.026,.02),espiao.NAVY if rank==1 else HIDE if rank<10 else WHITE)
        if rank==1:
            espiao.glove(s,elbow*1000,wrist*1000)
        if rank==2:
            soldado.gloves(s,elbow*1000,wrist*1000)
        if rank==3:
            cabo_armeiro.sleeve(s,shoulder*1000,elbow*1000)
            cabo_armeiro.gloves(s,elbow*1000,wrist*1000)
        if rank==4:
            sargento.sleeve(s,shoulder*1000,elbow*1000)
            sargento.gloves(s,elbow*1000,wrist*1000)
        if rank==5:
            tenente.glove(s,elbow*1000,wrist*1000)
        if rank==6:
            capitao.sleeve(s)
            capitao.gloves(s,elbow*1000,wrist*1000)
        if rank==7:
            major.glove(s,elbow*1000,wrist*1000)
        if rank==8:
            coronel.sleeve(s)
            coronel.glove(s,elbow*1000,wrist*1000)
        if rank==9:
            general.glove(s,elbow*1000,wrist*1000)
        if rank==10:
            marechal.glove(s)
            marechal.cuff(elbow*1000,wrist*1000)
        # Blend from the shoulder socket to the fully animated glove.
        for vertex in mesh.vertices[len(joints):]:
            weight = np.clip((np.linalg.norm(vertex-shoulder)-.04)/.145,0,1)
            joints.append((.25 if s < 0 else .75, weight))
        if rank==10:
            marechal.epaulette(s)
        elif rank==9:
            general.shoulder(s)
        elif rank==8:
            coronel.shoulder(s)
        elif rank==7:
            major.shoulder(s)
        elif rank==6:
            capitao.shoulder(s)
        elif rank==5:
            tenente.shoulder(s)
        joints.extend([(0, 0)] * (len(mesh.vertices) - len(joints)))
    if rank==1:
        espiao.dagger()
    elif rank==2:
        rod((-.237,.479,.181),(.094,.699,.181),.037,HIDE,.023)
        rod((.012,.666,.183),(.284,.844,.183),.021,DARK,.014)
        rod((.275,.84,.184),(.305,.859,.184),.018,IRON)
        soldado.equipment()
        rod((-.219,.491,.184),(-.069,.591,.184),.044,HIDE,.034,4)
        rod((.038,.676,.186),(.165,.759,.186),.029,HIDE,.023)
        rod((.247,.82,.184),(.257,.827,.184),.021,IRON)
    elif rank==3:
        cabo_armeiro.wrench()
        mark(-1, weapon=True)
        cabo_armeiro.pliers()
    elif rank==4:
        rod((-.23,.739,.189),(.174,.639,.189),.026,DARK,.034)
        rod((-.314,.76,.189),(-.205,.734,.189),.015,IRON)
        sargento.equipment()
        rod((-.166,.732,.189),(-.039,.699,.189),.032,"54594d",.034)
        rod((-.061,.756,.189),(.06,.726,.189),.017,DARK)
        block((0,.712,.189),.025,.061,.026,BLACK)
    elif rank==5:
        tenente.sabre()
    elif rank==10:
        x = .254
        rod((x,.49,.14),(x,.637,.14),.016,HIDE)
        rod((x-.067,.639,.14),(x+.067,.639,.14),.012,GOLD)
        rod((x,.643,.14),(x+.053,1.042,.11),.021,GREY,.003,4)
        marechal.regalia()
        mark(1, weapon=True)
        rod((-.174,.691,.195),(-.174,.871,.195),.02,NAVY)
        for y in [763,798,833]:
            marechal.insignia(-174,y,215,12)
        for h in [.69,.721,.854,.873]:
            rod((-.174,h,.195),(-.174,h+.011,.195),.023,GOLD)
    elif rank==6:
        capitao.handset()
    elif rank==7:
        major.dispatch()
    elif rank==8:
        rod((-.189,.677,.196),(.213,.497,.196),.031,DARK,.023)
        rod((-.311,.729,.197),(-.18,.675,.196),.015,IRON)
        rod((-.121,.658,.196),(.073,.571,.196),.036,"495047")
        coronel.panel((14,558,215),43,107,38,DARK)
        coronel.equipment()
        rod((-.126,.725,.196),(-.021,.678,.196),.019,DARK)
        block((-.072,.666,.196),.023,.064,.029,BLACK)
    elif rank==9:
        rod((-.173,.113,.146),(-.173,.58,.146),.013,OAK)
        stud((-.173,.600,.146),(.028,.024,.028),BRASS)
        general.insignia(-173,601,173,15)
        for y in [.116,.49,.511,.583]:
            rod((-.173,y,.146),(-.173,y+.01,.146),.016,GOLD)

    mark(-1 if rank in (1,9,10) else 1, weapon=rank in (1,5,9))
    if rank == 9:
        for s in [-1,1]:
            rod((s*.045,.66,.148),(s*.041,.757,.128),.038,BLACK,.028)
            rod((s*.045,.639,.152),(s*.045,.67,.146),.042,IRON)
        general.optics()
        joints.extend([(.5,1)] * (len(mesh.vertices) - len(joints)))
    return joints


def generate():
    models = []
    joints = {}
    for i,name in enumerate(NAMES):
        pedestal(BLUE)
        if name == "Bomba":
            bomba.build()
        elif name == "Bandeira":
            bandeira.build()
        else:
            coat(i+1,COATS[i])
            neck = len(mesh.vertices)
            head(i+1)
            end = len(mesh.vertices)
            joints[name] = arms(i+1,COATS[i])
            joints[name][neck:end] = [(.625,1)] * (end-neck)
        models.append((name,[(i%4-1.5)*.95,0,(i//4-1)*1.5],mesh.take_mesh()))
    mesh.export(mesh.OUT.with_name("army.glb"),models,joints)


if __name__ == "__main__":
    generate()
