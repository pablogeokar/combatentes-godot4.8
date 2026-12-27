import bpy,numpy as np,json,struct,math
sc=bpy.context.scene
from pathlib import Path
# Open the corresponding file in art/blender before running this script.
project = Path(bpy.data.filepath).resolve().parents[2]
root=str(project) + '/'
poses=json.load(open(root+'build/previews/defesas/poses.json'))
raw=open(root+'assets/models/army.glb','rb').read()
n=struct.unpack_from('<I',raw,12)[0]
j=json.loads(raw[20:20+n])
def field(k,size=3):
 a=j['accessors'][k];b=j['bufferViews'][a['bufferView']]
 return np.frombuffer(raw,'<u2' if size==1 else '<f4',a['count']*size,28+n+b['byteOffset']).reshape(-1,size)
def coords(p):
 return p[:,[0,2,1]]*[1,-1,1]
for i,model in enumerate(j['meshes'][:12]):
 name=model['name']
 o=sc.objects['Defesa • '+name]
 a=model['primitives'][0]
 data=a['attributes']
 pts=field(data['POSITION'])
 x,y=field(data["TEXCOORD_1"],2).T if "TEXCOORD_1" in data else np.zeros((2,len(pts)))
 mesh=bpy.data.meshes.new(name+' • ataque')
 mesh.from_pydata(coords(pts).tolist(),[],field(a['indices'],1).reshape(-1,3).tolist())
 mesh.update()
 co=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
 co.data.foreach_set('color',np.column_stack([field(data['COLOR_0']),np.ones(len(pts))]).astype('f').ravel())
 old=o.data;o.data=mesh
 if not old.users:bpy.data.meshes.remove(old)
 o.shape_key_add(name='Repouso')
 o.rotation_euler.z=1.19
 o.location=((i%6-2.5)*1.18,0,1.32*(1-i//6))
 weight=np.clip((pts[:,1]-.28)/.28,0,1)
 weight=np.where(x>.1,1,weight**2*(3-2*weight))[:,None]
 for t in [6,11,15,18,20,21,22,23,24,25,26,27,28,29,30,31,33,36,40,44]:
  row=poses[i][t]
  def transform(p,m):
   r=np.array(m).reshape(4,3)
   return p@r[:3]+r[3]
  p=pts.copy()
  for group,matrix in zip([.25,.75,.95,.5,.625],row[1:6]):
   k=abs(x-group)<.03
   p[k]+=(transform(pts[k],matrix)-pts[k])*y[k,None]
  p=p+weight*(transform(p,row[6])-p)+row[0]
  key=o.shape_key_add(name='Pose %02d'%t,from_mix=False)
  key.data.foreach_set('co',coords(p).astype('f').ravel())
 keys=mesh.shape_keys
 keys.use_relative=False
 for idx,(key,t) in enumerate(zip(keys.key_blocks,[0,6,11,15,18,20,21,22,23,24,25,26,27,28,29,30,31,33,36,40,44])):
  key.interpolation='KEY_LINEAR'
  keys.eval_time=idx*10
  keys.keyframe_insert(data_path='eval_time',frame=1+t+(6 if t>=20 else max(0,(t-16)*2)))
sc.render.fps=30;sc.frame_start=1;sc.frame_end=56
sc.frame_set(31)
for a in bpy.context.window_manager.windows[0].screen.areas:
 if a.type=='VIEW_3D':
  a.spaces.active.region_3d.view_distance=5.17
  a.tag_redraw()
