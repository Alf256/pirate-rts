import bpy,sys,math
from mathutils import Vector
# see.py out.png glb... : rend des modèles sans le jeu, vue du jeu
a=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
x=0
for f in a[1:]:
    b=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    n=[o for o in bpy.data.objects if o not in b]
    for o in n:
        if o.parent is None: o.location.x+=x
    x+=20
s=bpy.context.scene
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));s.collection.objects.link(c);s.camera=c
c.data.type='ORTHO';c.data.ortho_scale=max(20,x+2);d=Vector((0.55,-1,0.95)).normalized()
c.location=Vector((x/2-10,0,2))+d*60;c.rotation_euler=d.to_track_quat('Z','Y').to_euler()
l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN'));l.data.energy=4;l.rotation_euler=(0.7,0.2,-0.6);s.collection.objects.link(l)
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.6,.7,.8,1)
s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=False
s.render.resolution_x=1500 if x>25 else 1000;s.render.resolution_y=800
s.view_settings.view_transform='Standard'
s.render.filepath=a[0];bpy.ops.render.render(write_still=True)
