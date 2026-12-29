import bpy
from mathutils import Vector
import os
os.makedirs('/home/user/after/assets/refonte',exist_ok=True)
for a,n in dict(rock_face_01=6000,rock_face_02=7000,namaqualand_cliff_02=9000,namaqualand_boulders_01=9000,namaqualand_boulder_05=2500).items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'/home/user/scratch/ph/{a}/{a}.gltf')
    ms=[o for o in bpy.data.objects if o.type=='MESH' and 'LOD' not in o.name.upper().replace('LOD0','')]
    print('OBJ',a,[(o.name,len(o.data.polygons),[round(x,1) for x in o.dimensions]) for o in ms])
    for o in bpy.data.objects: o.select_set(o in ms)
    bpy.context.view_layer.objects.active=ms[0]
    if a=='namaqualand_boulders_01':
        ms=ms[:1]
        for o in bpy.data.objects: o.select_set(o in ms)
    elif len(ms)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    t=sum(len(p.vertices)-2 for p in o.data.polygons)
    if t>n:
        m=o.modifiers.new('d','DECIMATE');m.ratio=n/t
        bpy.ops.object.modifier_apply(modifier='d')
    # normalise : largeur 1, centre 0
    vs=[v.co for v in o.data.vertices]
    lo=[min(v[i] for v in vs) for i in range(3)];hi=[max(v[i] for v in vs) for i in range(3)]
    s=1/max(hi[i]-lo[i] for i in range(3));c=[(hi[i]+lo[i])/2 for i in range(3)]
    print('BOX',a,[round((hi[i]-lo[i]),2) for i in range(3)])
    for v in o.data.vertices: v.co=Vector([(v.co[i]-c[i])*s for i in range(3)])
    bpy.ops.export_scene.gltf(filepath=f'/home/user/after/assets/refonte/{a}.glb',use_selection=True,export_tangents=False)
