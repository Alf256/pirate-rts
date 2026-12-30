import bpy,glob
for n,k in dict(boar=2600,cow=3400,goat=2200,agouti=1600,iguana=2200,deer=3000,flamingo=1600,fowl=1600).items():
    f=f'/home/user/scratch/q/b_{n}.glb';bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=f);o=[o for o in bpy.data.objects if o.type=='MESH'][0]
    bpy.context.view_layer.objects.active=o;o.select_set(True);m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,k/len(o.data.polygons));bpy.ops.object.modifier_apply(modifier='d')
    for p in o.data.polygons:p.use_smooth=True
    bpy.ops.export_scene.gltf(filepath=f,use_selection=True);print('THIN',n,len(o.data.polygons),len(o.data.color_attributes))
