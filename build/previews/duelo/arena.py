import bpy,math
from math import sin,cos,pi,tau
from mathutils import Vector,Matrix
sc=bpy.context.scene
wood='683a24'; dark='361f19';gold='cc914b';edge='e5bb70'; ink='222624'; green='354337'; paper='d6b57f';red='932e23'
v=[];f=[];c=[];uv=[]
M=Matrix.Identity(4)
def at(x=0,y=0,z=0,r=0):
 global M
 M=Matrix.Translation((x,y,z))@Matrix.Rotation(r,4,'Z')
def face(points,col,tex=None):
 start=len(v)
 v.extend([M@Vector(p) for p in points])
 f.append(tuple(range(start,len(v))))
 c.extend([tuple((q/255)**2.2 for q in bytes.fromhex(col))+(1,)]*len(points))
 uv.extend(tex or [(0,0)]*len(points))
def box(x,y,z,w,d,h,col,b=.012):
 b=min(b,w*.23,d*.23,h*.35)
 rows=[[(x+i*(w/2-t),y+j*(d/2-t),z+dz) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for dz,t in [(0,0),(h-b,0),(h,b)]]
 face(rows[0][::-1],col);face(rows[-1],col)
 if h<.075 or w<.2 or d<.2:rows.pop(1)
 for l,u in zip(rows,rows[1:]):
  for i in range(4):face([l[i-1],l[i],u[i],u[i-1]],col)
def rod(p,q,r,col,n=12,end=None):
 a=Vector(p);b=Vector(q);axis=(b-a).normalized()
 u=axis.orthogonal().normalized();t=axis.cross(u)
 R=[u*cos(i*tau/n)+t*sin(i*tau/n) for i in range(n)]
 l=[a+i*r for i in R];h=[b+i*(end if end!=None else r) for i in R]
 face(l[::-1],col);face(h,col)
 for i in range(n):face([l[i-1],l[i],h[i],h[i-1]],col)
def disc(x,y,z,r,h,col,n=20):
 rod((x,y,z),(x,y,z+h),r,col,n)
def finish(name):
 key='Arena • '+name
 mesh=bpy.data.meshes.new(key)
 mesh.from_pydata(v,[],f);mesh.update()
 co=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
 co.data.foreach_set('color',[e for a in c for e in a])
 layer=mesh.uv_layers.new()
 layer.data.foreach_set('uv',[e for loop in mesh.loops for e in uv[loop.vertex_index]])
 o=sc.objects.get(key)
 if o:
  old=o.data;o.data=mesh
  if not old.users:bpy.data.meshes.remove(old)
 else:
  o=bpy.data.objects.new(key,mesh);sc.collection.objects.link(o)
 o.location=(0,0,0)
 v.clear();c.clear();uv.clear();f.clear()
slate='28343a';rim='977041';gold='eaba68';dark='172027'
def pt(a,r,h):return (r*cos(a),r*sin(a),h)
def ring(r,z,R,Z,col,n=48):
 for i in range(n):
  a,b=i*tau/n,(i+1)*tau/n
  face([pt(a,r,z),pt(a,R,Z),pt(b,R,Z),pt(b,r,z)],col)
for s in (-1,1):
 at(s*.48,0)
 disc(0,0,-.026,.477,.035,dark,48)
 ring(.37,.011,.462,.011,slate)
 ring(.395,.012,.4,.012,gold)
 ring(.45,.013,.462,.017,gold)
 ring(.462,.017,.475,.009,rim)
 for i in range(32):
  a=i*tau/32
  w=.053 if i%4==0 else .022
  face([pt(a-w,.443,.015),pt(a,.405 if i%4==0 else .422,.015),pt(a+w,.443,.015)][::-1],gold if i%4==0 else rim)
 for j in (-1,1):
  at(s*.48,j*.391,0)
  box(0,0,-.02,.306,.14,.048,rim)
  box(0,0,.028,.244,.094,.01,dark)
  for k in (-1,1):disc(.095*k,0,.039,.014,.009,gold,8)
  for k in (-1,1):
   face([(-.062,0,.04),(0,k*.038,.04),(.062,0,.04),(0,0,.068)][:: -k],gold if k==1 else rim)
  at(s*.807,j*.321,0,.76*s*j)
  box(0,0,-.018,.273,.097,.027,slate)
  box(0,0,.009,.255,.027,.005,rim)
  at(s*.889,j*.396)
  disc(0,0,-.023,.082,.053,dark,8)
  disc(0,0,.03,.073,.022,gold,8)
  disc(0,0,.052,.056,.036,slate,8)
  disc(0,0,.088,.038,.008,'d99034',8)
at()
for j in (-1,1):
 at(0,j*.278,0)
 disc(0,0,-.025,.17,.041,slate,16)
 ring(.146,.017,.159,.021,gold,16)
 for i in range(8):
  a=i*pi/4
  for k in (-1,1):
   face([(0,0,.051),pt(a,.136 if i%2==0 else .085,.024),pt(a+k*pi/8,.046,.021)][::k],gold if k>0 else rim)
finish("Campo")
