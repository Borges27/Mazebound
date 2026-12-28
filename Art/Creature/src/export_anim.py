import bpy,os,sys
n=sys.argv[-1];rig=bpy.data.objects['Rig'];a=bpy.data.actions[n];rig.animation_data.action=a;sc=bpy.context.scene;sc.frame_start,sc.frame_end=0,int(a.frame_end);sp=a['speed']
for o in bpy.data.objects:o.select_set(o==rig or o.parent==rig)
# meshes stay so the rig is recognised, textures are left out: they are already in export/Creature.fbx
for o in bpy.data.objects:
    if o.type=='MESH':o.data.materials.clear()
f=os.path.abspath(f'export/Creature_{n}.fbx');bpy.ops.export_scene.fbx(filepath=f,use_selection=True,object_types={'ARMATURE','MESH'},apply_scale_options='FBX_SCALE_UNITS',add_leaf_bones=False,bake_anim=True,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_force_startend_keying=True,bake_anim_simplify_factor=0.)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30;bpy.ops.import_scene.fbx(filepath=f)
sc=bpy.context.scene;rig=next(o for o in bpy.data.objects if o.type=='ARMATURE');act=rig.animation_data.action;f0,f1=map(round,act.frame_range)
tips=[p+s+'_'+e for s in'RL' for p,e in(('Rear','Foot'),('Front','Claw'),('Mid','Foot'))];T=[];M=[];low=9
def tipz():return [rig.matrix_world@rig.pose.bones[b].tail for b in tips]
for fr in range(f0,f1+1):
    sc.frame_set(fr);T.append([tuple(v) for v in tipz()]);M.append([rig.matrix_world@b.matrix for b in rig.pose.bones])
loop=max(abs(x-y) for a,b in zip(M[0],M[-1]) for r,q in zip(a,b) for x,y in zip(r,q))
rest=[min(t[i][2] for t in T) for i in range(6)];sl=0;cnt=0
for a,b in zip(T,T[1:]):
    for i in range(6):
        if abs(a[i][2]-rest[i])<.01 and abs(b[i][2]-rest[i])<.01:sl=max(sl,abs((b[i][1]-a[i][1])-sp/30),abs(b[i][0]-a[i][0]));cnt+=1
print(f'CHECK {n}: frames {f0}-{f1} actions {len(bpy.data.actions)} bones {len(rig.data.bones)} loop jump {loop:.4f} max slide/frame {sl:.4f} studs ({cnt} samples) min tip z {min(rest):.3f}')
