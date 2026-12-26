"""Rebuild the single, shared hidden-piece mesh. Run with Python 3 and NumPy."""
import json
import struct
import zlib
from math import cos, sin, pi, exp
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/models/sentinel.glb"
IRON, EDGE, DARK, OAK = "858589", "c2b494", "282629", "433526"
CLOTH, LINING, BRASS = "888855", "50502c", "b38752"
vertices, normals, colors, uv, triangles = [], [], [], [], []


def patch(rows, tint, smooth=.68, flip=False):
    """Join adjacent profile samples, blending smooth and cut-facet normals."""
    p = np.asarray(rows, float)
    h, w = p.shape[:2]
    faces = []
    n = np.zeros_like(p)
    for j in range(h-1):
        for i in range(w-1):
            a, b, c, d = (j,i), (j,i+1), (j+1,i+1), (j+1,i)
            for tri in [(a,b,c), (a,c,d)]:
                if flip:
                    tri = tri[::-1]
                v, r, s = [p[t] for t in tri]
                normal = np.cross(r-v, s-v)
                if np.linalg.norm(normal) < 1e-10:
                    continue
                normal /= np.linalg.norm(normal)
                for k in tri:
                    n[k] += normal
                faces.append((tri, normal))
    if np.allclose(p[:,0], p[:,-1]):
        n[:,0] = n[:,-1] = n[:,0] + n[:,-1]
    cache = {}
    for tri, normal in faces:
        face = []
        for j, i in tri:
            key = (j, i) if smooth == 1 else (j, i, *normal.round(4))
            if key not in cache:
                point = p[j,i]
                ns = n[j,i]
                norm = normal*(1-smooth) + smooth*ns/max(1e-6,np.linalg.norm(ns))
                norm /= max(np.linalg.norm(norm), 1e-6)
                col, value = tint(j,i) if callable(tint) else (tint,1)
                rgb = np.array(list(bytes.fromhex(col)))/255
                cache[key] = len(vertices)
                vertices.append(point)
                normals.append(norm)
                colors.append(np.minimum(1, rgb*value)**1.44)
                x,y,z = point
                uv.append(((x+.62*z)*2.6, (y-.47*z)*2.6))
            face.append(cache[key])
        triangles.append(face)


def rings(profile, color, center=(0,0,0), count=24, smooth=1, angle=0):
    x,y,z = center
    rows = []
    for height, rx, rz in profile:
        row = []
        for a in np.linspace(0, 2*pi, count+1):
            u, v = rx*sin(a), rz*cos(a)
            row.append((x+u*cos(angle)+v*sin(angle), y+height, z+v*cos(angle)-u*sin(angle)))
        rows.append(row)
    patch(rows, color, smooth)


def lathe(profile, color, count=40):
    rings([(h,r,r) for h,r in profile], color, count=count)


def stud(pos, radii, color, count=8):
    rx, ry, rz = radii
    rings([(sin(t)*ry, rx*cos(t), rz*cos(t)) for t in np.linspace(-pi/2,pi/2,5)],
          color, pos, count)


def pedestal(stripe="a62e26"):
    # Tapered cast iron base, recessed team stripe, raised lip and fasteners.
    lathe([(0,0),(0,.351),(.009,.357),(.025,.353)], DARK)
    lathe([(.025,.353),(.026,.354)], "54565b")
    lathe([(.038,.352),(.041,.352)], DARK)
    lathe([(.064,.347),(.065,.347)], DARK)
    lathe([(.069,.346),(.090,.336),(.104,.329)], "54565b")
    lathe([(.026,.354),(.038,.352)], EDGE)
    lathe([(.041,.352),(.064,.347)], stripe)
    lathe([(.065,.347),(.069,.346)], "ccb483")
    lathe([(.104,.329),(.111,.321),(.111,.308)], EDGE)
    lathe([(.111,.308),(.107,.302)], DARK)
    lathe([(.107,.302),(.111,.293),(.111,0)], "45454b")
    for i in range(8):
        # Raised iron buttresses interrupt the inset identification stripe.
        rows = []
        for y,r,span in [(0,.357,.088),(.012,.366,.083),(.092,.344,.058),(.105,.329,.056)]:
            a = (i+.5)*pi/4
            rows.append([(sin(b)*r,y,cos(b)*r) for b in np.linspace(a-span,a+span,4)])
        patch(rows,"54565b",.35)
        for k in (0,-1):
            edge = np.array(rows)[:,k]
            patch(np.stack([edge*[.95,1,.95],edge],axis=1),DARK,.2,k==0)
    for i in range(16):
        a = 2*pi*i/16
        stud((.342*sin(a),.084,.342*cos(a)),(.01,.01,.01), BRASS, 6)
        stud((.269*sin(a),.111,.269*cos(a)),(.007,.004,.007), EDGE, 6)


def boots(spread=.166):
    for sign in [-1,1]:
        # Layered soles, toe caps and shafts.
        x = spread*sign
        boot = (x,.111,.066)
        rings([(0,0,0),(0,.054,.094),(.019,.054,.094),(.022,.048,.088)],
              DARK,boot,12,.5,sign*.19)
        rings([(.021,.051,.089),(.042,.05,.086),(.059,.045,.079),(.072,.036,.058),
               (.076,0,0)],"5c5353",boot,12,.75,sign*.19)
        rings([(0,.046,.057),(.07,.046,.054),(.19,.058,.062)],DARK,
              (x,.15,.027),12)
        rings([(0,.048,.060),(.012,.048,.058)],OAK,(x,.189,.027),12)

        for y in [.141,.152]:
            rings([(0,.052,.089),(.004,.052,.089)],IRON,(x,y,.066),12,.65,sign*.19)


# Pleated lining behind the open front.
def fold(a):
    return .088*cos(14*a+.35) + .064*cos(22*a-.3) + .025*cos(8*a)


def lining():
    rows = []
    for y,r in [(.155,.19),(.17,.19),(.47,.149),(.81,.117),(.895,.066)]:
        rows.append([(r*sin(a)*(1+fold(a)),y+.009*cos(9*a),r*cos(a)*(1+fold(a)))
                     for a in np.linspace(0,2*pi,65)])
    patch(rows,LINING,.44)


# Two open half shells, each with an independent metal hem and front band.
def cloak(mantle):
    if mantle:
        levels = [(0,.205,.189),(.16,.198,.182),(.55,.17,.151),
                  (.82,.14,.133),(1,.079,.081)]
    else:
        levels = [(0,.278,.212),(.12,.263,.202),(.34,.215,.184),
                  (.62,.19,.159),(.87,.159,.13),(1,.106,.09)]
    for side in [-1,1]:
        rows = []
        for t,rx,rz in levels:
            row = []
            for u in np.linspace(0,1,37):
                gap = .23 if mantle else .29-.21*t
                a = gap+(pi-gap)*u
                wave = fold(a+.08*t)*(1-t)*(.6 if mantle else 1)
                if mantle:
                    bottom = .687+.103*min(1,u*2.8)-.018*cos(5*a)
                    y = bottom + (.924-bottom)*t
                else:
                    bottom = .205+.096*exp(-u*15)+.083*sin(pi*u)**4+.012*cos(7*a)
                    y = bottom + (.865-bottom)*t
                row.append((side*rx*sin(a)*(1+wave),y,rz*cos(a)*(1+wave)+(.014 if mantle else 0)))
            rows.append(row)
        p = np.array(rows)
        def dye(j,i):
            light = .85+.13*cos(i*1.17)+.07*sin(i*2.42+j)
            return CLOTH, light*(1 if mantle else .96)
        patch(p,dye,.35,side<0)
        patch(p*[.984,1,.984],LINING,.5,side>0)
        # Follow the garment contours exactly rather than using flat strips.
        hem = p[0].copy()
        hem[:,1] += .003
        hem[:,[0,2]] *= 1.012
        rim = hem.copy()
        rim[:,1] -= .027
        rim[:,[0,2]] *= 1.025
        low = rim*.86 + hem*.14
        high = rim*.13 + hem*.87
        patch([rim,low,high,hem], lambda j,i: (EDGE if j in (0,3) else IRON,1),.45,side<0)
        patch([rim*[.98,1,.98],hem*[.98,1,.98]], DARK,.45,side>0)
        patch([rim*[.954,1,.954],rim], DARK,.45,side<0)
        front = p[:,0].copy()
        front[:,2] += .002
        inner = front.copy()
        inner[:,0] -= side*(.012 if mantle else .017)
        inner[:,2] += .001
        inner[0,1] -= .023
        front[0,1] -= .023
        patch(np.stack([inner,front],axis=1),IRON,.5,side<0)
        patch(np.stack([inner,inner+[side*.003,0,.001]],axis=1),EDGE,.5,side<0)
        for i in [1,5,10,16,24,31]:
            stud((hem[i]+rim[i])*.5,(.004,)*3,BRASS,5)


# The hood is lofted from the rear seam to an angular, recessed opening.
def loop(half):
    return np.array(half + [(-x,y,z) for x,y,z in half[-2::-1]])


def hood(cloth=CLOTH):
    silhouette = loop([(0,1.116,-.006),(.039,1.096,-.013),(.07,1.032,-.014),
                       (.113,.968,-.009),(.105,.943,0),(.079,.921,.028),
                       (.037,.906,.055),(0,.891,.074)])
    opening = loop([(0,1.062,.099),(.034,1.029,.134),(.056,.989,.165),
                    (.09,.951,.185),(.076,.936,.191),(.054,.927,.189),
                    (.024,.92,.185),(0,.895,.178)])
    silhouette[:,0] *= 1.06
    opening[:,0] *= 1.06
    back = np.array([0,.989,-.147])
    ridge = silhouette*.54+opening*.46
    ridge[:,1] += .013
    ridge[:,0] *= 1.08
    rear = silhouette*.77+back*.23
    rear[:,2] -= .059
    border = np.array([0,.968,.15])
    inside = opening*.78+border*.22
    inside[:,2] += .005
    patch([np.tile(back,(len(rear),1)),rear,silhouette,ridge,opening],
          lambda j,i: (cloth, .71+.21*cos(i*1.56)+j*.032),.46,True)
    patch([opening,inside*.84+opening*.16,inside],lambda j,i: (EDGE if j==2 else IRON,1),.33,True)
    recess = inside*.84 + border*.16 - [0,0,.05]
    patch([inside,recess], "292916",.4,True)
    patch([recess,np.tile([0,.974,.11],(len(recess),1))],"070705",1,True)
    for i in [1,3,11,13]:
        stud((inside[i]+opening[i])*.5,(.0035,)*3,BRASS,6)


def sentinel():
    pedestal()
    boots()
    lining()
    cloak(False)
    cloak(True)
    hood()
    # Fill the collar where the rolled hood meets the shoulder yoke.
    rings([(.837,.05,.088),(.891,.077,.102),(.926,.082,.105),(.942,.061,.09)],
          LINING,(0,0,.054),18)
    # Folded hood lining down to the fastening.
    for side in [-1,1]:
        patch([[(0,.874,.20),(.022*side,.875,.178),(.074*side,.914,.15)],
               [(0,.9,.181),(.028*side,.913,.18),(.075*side,.934,.185)]],LINING,.6,side<0)
    # Collar clasp and embroidered point.
    patch([[(-.001,.615,.206),(.001,.615,.206)],[(-.012,.628,.207),(.012,.628,.207)],
           [(-.014,.862,.188),(.014,.862,.188)]], "58552e",.7)
    rings([(.843,0,0),(.843,.057,.024),(.879,.057,.024),(.879,0,0)],DARK,
          (0,0,.185),4,0,pi/4)
    rings([(.848,0,0),(.848,.052,.024),(.875,.052,.024),(.875,0,0)],EDGE,
          (0,0,.189),4,0,pi/4)
    stud((0,.862,.208),(.015,.015,.008),IRON)
    stud((0,.862,.215),(.008,.008,.005),DARK)
    for side in [-1,1]:
        stud((side*.029,.862,.207),(.0035,)*3,BRASS,6)


# Tileable grain shared by the cloth and weathered hardware.
def grain_png():
    size = 256
    rng = np.random.default_rng(1944)
    value = np.full((size,size), 238.)
    for freq,weight in [(8,9),(32,6),(64,5),(256,10)]:
        field = rng.normal(size=(freq,freq))
        x = np.arange(size)*freq/size
        a, b = x.astype(int), (x.astype(int)+1)%freq
        t = x-a
        samples = field[:,a]*(1-t)+field[:,b]*t
        value += weight*(samples[a]*(1-t[:,None])+samples[b]*t[:,None])
    def chunk(tag,data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
    scan = b"".join(b"\0"+row.tobytes() for row in value.clip(0,255).astype("u1"))
    header = struct.pack(">IIBBBBB",size,size,8,0,0,0,0)
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",header)+chunk(b"IDAT",zlib.compress(scan))+chunk(b"IEND",b"")


def take_mesh():
    result = tuple(list(a) for a in (vertices, normals, colors, uv, triangles))
    for a in (vertices, normals, colors, uv, triangles):
        a.clear()
    return result


def export(out, models, joints=None):
    data = bytearray()
    views, accessors = [], []
    def append(blob):
        views.append(dict(buffer=0,byteOffset=len(data),byteLength=len(blob)))
        data.extend(blob)
        data.extend(bytes(-len(data)%4))
        return len(views)-1
    def attribute(array, kind="VEC3", bounds=False):
        index = kind == "SCALAR"
        vals = np.array(array,dtype="<u2" if index else "<f4")
        item = dict(bufferView=append(vals.tobytes()), componentType=5123 if index else 5126,
                    count=len(vals),type=kind)
        if bounds:
            item.update(min=vals.min(axis=0).tolist(),max=vals.max(axis=0).tolist())
        accessors.append(item)
        return len(accessors)-1
    nodes, meshes = [], []
    for name, center, (vertices,normals,colors,uv,triangles) in models:
        assert len(vertices)<65536 and np.isfinite(normals).all()
        print(name,len(vertices),"vertices,",len(triangles),"triangles")
        attrs = dict(POSITION=attribute(vertices, bounds=True),NORMAL=attribute(normals),
                     COLOR_0=attribute(colors),TEXCOORD_0=attribute(uv,"VEC2"))
        if joints and name in joints:
            attrs["TEXCOORD_1"] = attribute(joints[name], "VEC2")
        primitive = dict(attributes=attrs,indices=attribute(np.ravel(triangles),"SCALAR"),material=0)
        node = dict(name=name, mesh=len(meshes))
        if center:
            node["translation"] = center
        nodes.append(node)
        meshes.append(dict(name=name, primitives=[primitive]))
    image = append(grain_png())
    pbr = dict(baseColorTexture=dict(index=0),metallicFactor=.12,roughnessFactor=.78)
    gltf = dict(asset=dict(version="2.0"),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],
                nodes=nodes, meshes=meshes,
                materials=[dict(name="Oliva",pbrMetallicRoughness=pbr)],
                textures=[dict(source=0)],images=[dict(bufferView=image,mimeType="image/png")],
                accessors=accessors,bufferViews=views,buffers=[dict(byteLength=len(data))])
    text = json.dumps(gltf,separators=(',',':')).encode()
    text += b' '*(-len(text)%4)
    out.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(text)+len(data),len(text),b"JSON")
                    +text+struct.pack("<I4s",len(data),b"BIN\0")+data)


if __name__ == "__main__":
    sentinel()
    export(OUT, [("Sentinela", None, take_mesh())])
