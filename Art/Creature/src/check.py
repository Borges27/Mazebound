import bpy,sys,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True);f=sys.argv[-1]
(bpy.ops.import_scene.fbx if f.endswith('fbx') else bpy.ops.import_scene.gltf)(filepath=f)
lo=np.full(3,1e9);hi=-lo
for o in bpy.data.objects:
    if o.type=='MESH' and o.vertex_groups:
        c=np.array([o.matrix_world@v.co for v in o.data.vertices]);lo=np.minimum(lo,c.min(0));hi=np.maximum(hi,c.max(0));print(f[-3:],o.name,'tris',sum(len(p.vertices)-2 for p in o.data.polygons),'maxinfl',max(len(v.groups) for v in o.data.vertices),'tex',sorted(n.image.name for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image))
    elif o.type=='ARMATURE':print(f[-3:],'bones',len(o.data.bones))
print(f[-3:],'dims',(hi-lo).round(1),'minz',lo[2].round(2))
