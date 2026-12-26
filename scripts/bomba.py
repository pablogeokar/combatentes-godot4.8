"""Armoured spherical playing piece, Y up and front facing +Z."""
from math import sin, cos, pi
import numpy as np
from build_sentinel import patch, lathe, rings, stud

STEEL, SLATE, BLACK = "414c5c", "2e3746", "171a22"
RIM, BRONZE, GOLD = "8996a1", "976335", "edba69"
CENTER = np.array([0, .484, 0])


def circle(count):
    return np.arange(count) * (2*pi/count)


def stand():
    # Chamfered housing inset inside the shared team pedestal.
    for lo, hi, r, t, color in [
        (.109,.122,.301,.301,BLACK), (.122,.129,.301,.292,BRONZE),
        (.129,.18,.292,.273,SLATE), (.18,.19,.273,.269,RIM),
        (.19,.199,.269,.255,STEEL), (.199,.199,.255,0,SLATE)
    ]:
        rings([(lo,r,r),(hi,t,t)],color,count=8,smooth=0,angle=pi/8)
    for a in circle(8)+pi/8:
        x,z = .229*sin(a),.229*cos(a)
        rings([(.198,.018,.018),(.206,.015,.015),(.206,0,0)],GOLD,
              (x,0,z),6,0)
    for profile,color in [
        ([(.198,.181),(.207,.181),(.218,.167)],BLACK),
        ([(.218,.167),(.225,.167),(.229,.156)],GOLD),
        ([(.229,.156),(.249,.156),(.269,.174)],STEEL),
        ([(.269,.174),(.281,.174),(.285,.145)],BRONZE)
    ]:
        lathe(profile,color,32)


def shell():
    lathe([(.484+.251*sin(t),.251*cos(t))
           for t in np.linspace(-pi/2,pi/2,33)],BLACK)
    for side in (-1,1):
        for i,a in enumerate(circle(8)):
            # Each curved armour plate has a bevel on all four edges.
            angles = np.linspace(a-pi/8+.012,a+pi/8-.012,7)
            rows = []
            for j,h in enumerate([.236,.259,.42,.59,.77,.94,1.1,1.27,1.3]):
                row = []
                for k,t in enumerate(angles):
                    r = .252 if j in (0,8) or k in (0,6) else .259
                    row.append(CENTER+r*np.array([sin(t)*cos(h),side*sin(h),cos(t)*cos(h)]))
                rows.append(row)
            patch(rows,STEEL if i%2==0 else "374151",1,side<0)
    lathe([(.422,.243),(.43,.265),(.538,.265),(.546,.243)],BLACK)
    for h in (.432,.536):
        lathe([(h-.009,.256),(h-.005,.27),(h+.005,.27),(h+.009,.256)],BRONZE)
        lathe([(h-.002,.271),(h+.002,.271)],GOLD)
    for a in circle(20):
        patch([[(.267*sin(t),y,.267*cos(t)) for t in np.linspace(a+d,a+d+.157,4)]
               for y,d in zip(np.linspace(.442,.526,5),np.linspace(0,.169,5))],"f6b42d",1)


def radial(axis, profile, color, count=10, smooth=1):
    """Turn a decorative profile about a radius of the shell."""
    x = np.cross(axis,[0,0,1] if abs(axis[2]) < .95 else [0,1,0])
    x /= np.linalg.norm(x)
    z = np.cross(x,axis)
    angles = np.linspace(0,2*pi,count+1)[:,None]
    rim = x*np.sin(angles)+z*np.cos(angles)
    patch([CENTER+axis*d+rim*r for d,r in profile],color,smooth)


def pins():
    for h,n,offset in [(0,1,0),(.82,8,0),(1.57,8,pi/8),(2.29,8,0)]:
        for a in circle(n)+offset:
            u = np.array([sin(a)*sin(h),cos(h),cos(a)*sin(h)])
            radial(u,[(.245,.054),(.26,.054),(.266,.046)],BLACK)
            radial(u,[(.266,.046),(.273,.046),(.278,.038),(.278,.026)],GOLD,8,0)
            radial(u,[(.276,.03),(.287,.03),(.29,.023)],SLATE)
            radial(u,[(.289,.023),(.32,.022),(.327,.026),(.334,.021),(.334,0)],RIM)
            radial(u,[(.334,.015),(.336,.012),(.336,0)],BRONZE,8)
    for a in circle(16)+pi/16:
        for y in (.4,.568):
            stud((.243*sin(a),y,.243*cos(a)),(.009,)*3,GOLD,6)


def build(section=lambda name: None):
    section("Suporte")
    stand()
    section("Blindagem")
    shell()
    section("Pinos e rebites")
    pins()
    section("Visor e grade")
    lens = np.array([0.,0.,1.])
    radial(lens,[(.249,.076),(.271,.076),(.283,.065)],BLACK,24)
    radial(lens,[(.28,.067),(.288,.061),(.288,.048)],GOLD,24)
    radial(lens,[(.288,.049),(.285,.041)],SLATE,24)
    radial(lens,[(.284,.042),(.294,.037),(.3,.028),(.303,0)],
           lambda j,i: (["711522","be2227","fc432c","ff8c46"][j],1),24)
    stud((-.012,.5,.302),(.009,.005,.003),"ffdfaf")
    for i in range(-4,5):
        x = i*.021
        patch([[(x+.006*sin(a),y,z+.004*cos(a)) for a in np.linspace(0,2*pi,9)]
               for y,z in [(.132,.265),(.136,.265),(.17,.253),(.175,.25)]],BLACK,1)
    for s in (-1,1):
        stud((s*.092,.153,.259),(.009,.009,.006),GOLD,8)
