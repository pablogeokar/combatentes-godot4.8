import bpy, sys, importlib, math
from mathutils import Euler
from pathlib import Path
# Open the corresponding file in art/blender before running this script.
project = Path(bpy.data.filepath).resolve().parents[2]
path=str(project / 'scripts')
if path not in sys.path: sys.path.insert(0,path)
import build_army as army, build_sentinel as mesh, marechal
importlib.reload(marechal)
import cabo_armeiro
importlib.reload(cabo_armeiro)
importlib.reload(army)
mesh.take_mesh()
groups=[]
def section(name): groups.append((name,len(mesh.vertices)))
section("Base")
mesh.pedestal(army.BLUE)
section("Uniforme")
army.coat(3,army.COATS[2])
section("Rosto e capacete")
army.head(3)
section("Braços e acessórios")
joints=army.arms(3,army.COATS[2])
verts,normals,colors,uv,faces=mesh.take_mesh()
obj=bpy.data.objects['Cabo Armeiro • Oficina']
old=obj.data
data=bpy.data.meshes.new('Cabo Armeiro detalhado')
data.from_pydata([(x,-z,y) for x,y,z in verts],[],faces)
data.update()
data.polygons.foreach_set('use_smooth',[True]*len(faces))
data.normals_split_custom_set_from_vertices([(x,-z,y) for x,y,z in normals])
data.materials.append(old.materials[0])
c=data.color_attributes.new(name='Color',domain='POINT',type='BYTE_COLOR')
c.data.foreach_set('color',[float(k) for col in colors for k in (*col,1)])
for name,coords in [('UVMap',uv),('UVMap.001',joints)]:
 layer=data.uv_layers.new(name=name)
 layer.data.foreach_set('uv',[k for face in faces for i in face for k in (coords[i][0],1-coords[i][1])])
obj.data=data
obj.vertex_groups.clear()
for (name,start),(_,end) in zip(groups,groups[1:]+[("",len(verts))]):
 obj.vertex_groups.new(name=name).add(list(range(start,end)),1.0,"REPLACE")
if not old.users: bpy.data.meshes.remove(old)
print(len(verts),len(faces))
