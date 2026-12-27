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
 key='Sala • '+name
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
 o.location=(0,0,-.54)
 v.clear();c.clear();uv.clear();f.clear()
def book(x,y,z,w,d,h,color):
 box(x,y,z,w,d,.027,color)
 box(x,y,z+.025,w-.055,d-.054,h-.05,'b89965')
 box(x,y,z+h-.027,w,d,.027,color)
 box(x-w*.475,y,z,.075,d,h,color)
 for k in (-.41,-.32,.32,.41):
  box(x-w*.475,y+d*k,z,.084,.024,h+.007,gold)
 for s in (-1,1):
  box(x+.026,y+s*d*.419,z+h,w*.74,.012,.005,gold)
  box(x+.026+s*w*.37,y,z+h,.012,d*.835,.005,gold)
 box(x+.02,y+.09,z+h,w*.49,.18,.009,gold)
 box(x+.02,y+.09,z+h+.009,w*.45,.15,.009,dark)
 for k in range(2):box(x+.02,y+.12-.06*k,z+h+.018,w*(.31-.1*k),.013,.004,edge)
def chart(w,d):
 box(0,0,0,w,d,.023,paper)
 face([(-w/2,-d/2,.024),(w/2,-d/2,.024),(w/2,d/2,.024),(-w/2,d/2,.024)],paper,[(.319,.385),(.682,.385),(.682,.92),(.319,.92)])
def compass():
 for z,r,h,col in [(0,.355,.065,dark),(.065,.36,.032,gold),(.097,.329,.016,ink),(.113,.3,.01,paper)]:
  disc(0,0,z,r,h,col,32)
 for i in range(32):
  a=tau*i/32
  def p(t,r,z):return (r*cos(t),r*sin(t),z)
  face([p(a-.035,.29,.125),p(a+.035,.29,.125),p(a,.22 if i%4==0 else .254,.125)],dark)
  if i%4==0:face([p(a,.23,.127),p(a+.392,.079,.127),(0,0,.127),p(a-.392,.079,.127)],dark)
 for a,col in [(.95,red),(.95+pi,ink)]:
  face([p(a,.26,.14),p(a+pi/2,.045,.14),p(a-pi/2,.045,.14)],col)
 disc(0,0,.14,.036,.029,gold)
at(-6.23,3.78,0,1.64);chart(2.36,1.36)
at(-6.14,3.67,.026);compass()
at(6.24,-3.75,0,1.50);chart(2.6,1.36)
at(6.19,-4.11,.026,.15);book(0,0,0,1.02,1.35,.22,green)
at(6.15,-4.1,.269,-.1);book(0,0,0,.84,1.15,.159,'753826')
at(-5.19,-5.96,0,-.07);book(0,0,0,1.39,.91,.21,'482821')
at(4.66,5.98,0,-.075);chart(2.35,1.02)
finish("Cartografia")
def scroll(x,y,z,size):
 for side in (-1,1):
  rod((x+side*.02,y,z),(x+side*size/2,y,z),.118,paper)
  rod((x+side*size*.5,y,z),(x+side*(size*.5+.01),y,z),.081,'725334')
  rod((x+side*.035,y,z),(x+side*.12,y,z),.125,red)
 rod((x-.04,y,z),(x+.04,y,z),.13,gold)
def scope():
 for a,b,r,col in [(-1,-.36,.14,dark),(-.36,.36,.119,gold),(.36,.89,.09,'876039'),(.89,.99,.11,ink),(-1.03,-.92,.167,gold),(-.48,-.39,.156,gold),(.29,.36,.129,edge),(.81,.9,.105,gold),(-1.04,-1.03,.135,'223d42')]:
  rod((a,0,.17),(b,0,.17),r,col,18)
at(4.71,5.96,.026,.108);scope()
at(6.25,2.92,0,1.55);scroll(0,0,.12,2.31);scroll(.13,.278,.12,1.87)
at(-6.22,-3.73,0,1.4);chart(1.9,1.12)
for s in [-1,1]:
 rod((-.62,0,.074),(.37,.27*s,.074),.04,gold,8)
 rod((.37,.27*s,.074),(.67,.35*s,.038),.036,ink,8,.004)
disc(-.62,0,.043,.105,.08,gold);disc(-.62,0,.123,.053,.014,dark)
for s in (-1,1):
 at(0,0,0,0 if s==1 else pi)
 for x in (6.99,):
  box(x,0,.001,.025,13,.007,gold)
  box(x,0,-.31,.31,13.22,.066,'986038')
 box(0,6.49,.001,13.98,.025,.007,gold)
 box(0,6.46,-.307,14.24,.35,.066,'986038')
 for x in (-6.42,6.42):
  for z,w,h,col in [(-3.19,.8,.19,dark),(-3,.72,.08,gold),(-2.92,.67,.21,wood),(-1.19,.68,.44,wood),(-.84,.72,.06,gold)]:
   box(x,5.92,z,w,w,h,col,.035)
 for x in (-4,0,4):
  box(x,6.468,-.69,3.84,.08,.34,dark)
  box(x,6.51,-.655,3.73,.05,.27,wood)
  for j in (-1,1):
   rod((x+j,6.53,-.52),(x+j,6.63,-.52),.073,gold)
finish("Mesa")
def cabinet():
 box(0,0,.06,5.68,1.85,1.98,dark,.048)
 box(0,0,0,5.79,1.94,.15,wood,.036)
 box(0,0,2.04,5.88,2,.15,wood,.045)
 box(0,0,1.99,5.78,1.92,.045,'aa763a')
 for x in (-1.87,0,1.87):
  for j in range(4):
   z=.2+j*.446
   box(x,-.95,z,1.79,.13,.41,wood,.031)
   box(x,-1.026,z+.08,1.65,.05,.26,'522e1e')
   box(x,-1.065,z+.12,.53,.045,.17,gold)
   box(x,-1.09,z+.147,.45,.014,.112,'cfad78')
   for sign in (-1,1):rod((x+sign*.57,-1.04,z+.2),(x+sign*.57,-1.13,z+.2),.06,gold,6)
 box(1.98,.46,2.19,1.67,.7,.09,dark)
 for i in range(9):
  h=.65+.21*cos(i*5)
  x=1.31+i*.165
  box(x,.45,2.28,.155,.55,h,[green,'6c2720',dark][i%3])
  for z in (.085,h-.13):
   box(x,.172,2.28+z,.148,.017,.034,gold)
 chart_z=2.19
 for j in range(2):book(-2.16,0,chart_z+j*.187,1.01,1.29,.187,[green,dark][j])
def chest():
 box(0,0,.08,2.6,1.62,1.42,'344034',.045)
 box(0,0,1.5,2.66,1.69,.3,'4e533c',.07)
 box(0,0,1.47,2.68,1.7,.07,ink)
 for x in (-.86,.86):
  box(x,0,.065,.21,1.73,1.765,'613822')
  for y in (-.71,.71):
   disc(x,y,1.83,.048,.024,gold,8)
  box(x,-.88,1.26,.27,.046,.35,gold)
  box(x,-.907,1.31,.17,.02,.25,dark)
 box(0,-.88,1.19,.32,.065,.46,gold)
 rod((0,-.906,1.39),(0,-.96,1.39),.074,dark)
def chair():
 for x in (-.75,.75):
  for y in (-.7,.7):
   rod((x,y,0),(x,y,1.51 if y<0 else 3.22),.081,wood)
  disc(x,.7,3.22,.107,.092,gold)
 box(0,0,1.37,1.8,1.65,.19,wood,.06)
 box(0,0,1.56,1.67,1.52,.15,'4b291d',.065)
 for i in range(-2,3):
  rod((i*.25,.7,1.59),(i*.25,.7,2.89),.044,wood)
 box(0,.7,2.87,1.67,.19,.31,wood,.05)
 box(0,.6,2.94,1.31,.034,.16,dark)
for i in range(4):
 a=i*pi/2
 def local(x,y,h=0,rot=0):at(x*cos(a)-y*sin(a),y*cos(a)+x*sin(a),h-3.2,a+rot)
 offset = (0,2.65,.62,3.45)[i]
 local(-2.38+offset,9.73);cabinet()
 local(-2.66+offset,9.63,2.19,.085)
 if i%2:scroll(0,0,.12,2.15);scroll(.13,-.36,.12,1.99)
 else:chart(2.52,1.49)
 local((2.12,4.92,3.36,-4.37)[i],8.58,0,.21*(-1)**i);chair()
 local(7.93,9.17,0,-.13);chest()
 if i==2:continue
 local(-6.64,9.68,0,.07);chest()
 local(-6.64,9.68,1.81,.07);scroll(0,0,.12,2.15)
finish("Arquivo")
at(0,0,-3.2)
for k,col in enumerate(['301c1b','ae854b','62261f','926835','272927','965d30','56221d']):
 w=[16.38,16.24,16.14,15.94,15.85,15.34,15.26][k]
 z=.015+.004*k
 face([(-w/2,-w/2+.43,z),(w/2,-w/2+.43,z),(w/2,w/2-.43,z),(-w/2,w/2-.43,z)],col)
for i in range(4):
 at(0,0,-3.2,pi*i/2)
 y=7.79-(.43 if i%2==0 else 0)
 for k in range(-18,19):
  x=k*.38
  face([(x-.16,y,.043),(x,y-.082,.043),(x+.16,y,.043),(x,y+.082,.043)],'996232')
finish("Tapete")
at(3.68,-5.98,0,.11)
box(0,0,0,1.18,.76,.025,'ba9763')
box(0,0,.025,1.1,.71,.012,paper)
face([(-.54,.35,.04),(0,-.124,.04),(.54,.35,.04)],'ad8554')
face([(-.54,.35,.043),(0,-.098,.043),(.54,.35,.043)],'dfc298')
box(0,0,.045,.035,.72,.008,dark)
box(0,0,.046,1.11,.024,.008,dark)
disc(0,0,.05,.128,.042,red,12)
disc(0,0,.092,.089,.008,'6e201c',12)
at(2.33,-6.06,0,-.26)
rod((-.56,0,.049),(.48,0,.049),.047,ink)
rod((.48,0,.049),(.63,0,.049),.047,gold,8,.002)
for x in (-.55,-.29,.43):rod((x,0,.049),(x+.036,0,.049),.052,gold)
finish("Despacho")
