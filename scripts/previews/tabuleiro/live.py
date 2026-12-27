import bpy,json
from pathlib import Path
# Open the corresponding file in art/blender before running this script.
project = Path(bpy.data.filepath).resolve().parents[2]
root=str(project / 'build/previews/tabuleiro') + '/'
sc=bpy.context.window_manager.windows[0].scene
for name,(verts,colors,ids) in json.load(open(root+'model.json')).items():
    me=bpy.data.meshes.new(name)
    me.from_pydata(verts,[],[ids[k:k+3][::-1] for k in range(0,len(ids),3)])
    me.update()
    c=me.color_attributes.new(name='Color',domain='POINT',type='FLOAT_COLOR')
    c.data.foreach_set('color',[v for col in (colors or [[.065,.34,.4,1]]*len(verts)) for v in col])
    key=sc.name+' • '+name
    obj=sc.objects.get(key)
    if obj:
        old=obj.data
        obj.data=me
        if not old.users: bpy.data.meshes.remove(old)
    else:
        obj=bpy.data.objects.new(key,me)
        sc.collection.objects.link(obj)
