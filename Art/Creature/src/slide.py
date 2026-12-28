import bpy,sys,numpy as np
f,sp=sys.argv[-2],float(sys.argv[-1]);bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.fps=30;bpy.ops.import_scene.fbx(filepath=f)
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');f0,f1=map(round,rig.animation_data.action.frame_range);tip=[]
rig.data.pose_position='REST';bpy.context.view_layer.update()
for o in('LegsR','LegsL'):
    o=bpy.data.objects[o]
    for b in('Rear','Front','Mid'):
        gi=o.vertex_groups[f"{b}{o.name[-1]}_{'Claw' if b=='Front' else 'Foot'}"].index;vs=[v.index for v in o.data.vertices if v.groups and v.groups[0].group==gi];tip.append((o,min(vs,key=lambda i:(o.matrix_world@o.data.vertices[i].co).z)))
rig.data.pose_position='POSE';T=[]
for fr in range(f0,f1+1):
    sc.frame_set(fr);dg=bpy.context.evaluated_depsgraph_get();T.append([tuple(o.matrix_world@o.evaluated_get(dg).data.vertices[i].co) for o,i in tip])
T=np.array(T);d=T[1:]-T[:-1];pl=(T[1:,:,2]<.06)&(T[:-1,:,2]<.06);e=np.hypot(d[...,0],d[...,1]-sp/30)[pl]
print('SLIDE',f,'samples',pl.sum(),'max',e.max().round(3),'mean',e.mean().round(3),'minz',T[...,2].min().round(3),'per foot',pl.sum(0))
