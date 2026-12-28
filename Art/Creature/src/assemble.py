import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
from lib import *;import organic as O,mech as M,scene
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;ab=os.path.abspath;ob={}
def app(f,names):
    with bpy.data.libraries.load(ab(f)) as(a,b):b.objects=names
    for o in b.objects:sc.collection.objects.link(o);ob[o.name]=o
for s in('Body','LegsR','LegsL','Tail'):app(f'out/part_{s}.blend',[s])
app('out/work.blend',['Hair'])
def pbr(n):
    m=bpy.data.materials.new('SM_'+n);m.use_nodes=True;nt=m.node_tree;bs=nt.nodes['Principled BSDF'];y=300
    for sfx,inp in(('Color','Base Color'),('Roughness','Roughness'),('Metalness','Metallic'),('Normal','Normal')):
        t=nt.nodes.new('ShaderNodeTexImage');t.location=(-700,y);y-=280;t.image=bpy.data.images.load(ab(f'textures/{n}_{sfx}.png'));o=t.outputs[0]
        if sfx!='Color':t.image.colorspace_settings.name='Non-Color'
        if sfx=='Normal':k=nt.nodes.new('ShaderNodeNormalMap');k.location=(-300,y+280);nt.links.new(o,k.inputs['Color']);o=k.outputs[0]
        nt.links.new(o,bs.inputs[inp])
    return m
for s in('Body','LegsR','LegsL','Tail'):ob[s].data.materials.clear();ob[s].data.materials.append(pbr(s))
m=bpy.data.materials.new('SM_Hair');m.use_nodes=True;bs=m.node_tree.nodes['Principled BSDF'];im=bpy.data.images.new('Hair_Color',16,16);im.pixels.foreach_set(np.tile(np.array([.60,.58,.46,1],np.float32),256));im.filepath_raw=ab('textures/Hair_Color.png');im.file_format='PNG';im.save()
t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=im;m.node_tree.links.new(t.outputs[0],bs.inputs[0]);bs.inputs['Roughness'].default_value=.5
h=ob['Hair'];h.data.materials.clear();h.data.materials.append(m);uv=h.data.uv_layers.new(name='UVMap');uv.data.foreach_set('uv',np.tile([.5,.5],len(h.data.loops)))
# ---- skeleton (points in pixel space)
B=O.B;P=[]
def bone(n,a,b,par):P.append((n,np.asarray(a,float),np.asarray(b,float),par))
bone('Hips',B(0,0,0),B(80,0,0),'Root');bone('Spine',B(80,0,0),B(160,0,0),'Hips');bone('Chest',B(160,0,0),B(222,0,0),'Spine');bone('Head',(583,572,-60),(581,585,-165),'Chest');bone('Jaw',(578,612,-100),(577,640,-160),'Head')
def arm(pre,ch,idx):
    pr='Chest'
    for n,(i,j) in zip(('Upper','Fore','Hand'),idx):bone(pre+n,ch[i][0],ch[j][0],pr);pr=pre+n
arm('ArmL_',O.ARM_R,((1,4),(4,8),(8,11)));arm('ArmR_',O.ARM_L,((1,3),(3,7)))
for sd,A,F_,C in(('R',M.A_L,M.B_L,M.C_L),('L',M.A_R,M.B_R,M.C_R)):
    for pre,pts,names,par in((f'Rear{sd}_',A,('Thigh','Shin','Ankle','Foot'),'Spine'),(f'Front{sd}_',F_[1:],('Upper','Fore','Shin','Foot','Claw'),'Chest'),(f'Mid{sd}_',C,('Hip','Thigh','Shin','Foot'),'Hips')):
        pr=par
        for i,n in enumerate(names):bone(pre+n,pts[i],pts[i+1],pr);pr=pre+n
pt=catmull(M.TAIL,8);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pt,axis=0),axis=1))];ln=np.interp(np.linspace(0,1,21),np.linspace(0,1,18),M.TR);st=np.r_[0,np.cumsum(ln)];st=st/st[-1]*s[-1]*.985
at=lambda x:np.array([np.interp(x,s,pt[:,i]) for i in range(3)]);pr='Hips'
for k in range(7):a,b=st[k*3],st[min(k*3+3,21)];bone(f'Tail{k+1}',at(a),at(b),pr);pr=f'Tail{k+1}'
bone('TailTip',pt[-1],pt[-1]+(pt[-1]-pt[-3])*2,pr)
ad=bpy.data.armatures.new('Rig');rig=bpy.data.objects.new('Rig',ad);sc.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
r=ad.edit_bones.new('Root');r.head=(0,0,0);r.tail=(0,0,2)
for n,a,b,par in P:
    e=ad.edit_bones.new(n);e.head=warp(a)[0];e.tail=warp(b)[0];e.parent=ad.edit_bones[par]
    e.align_roll(Vector((1,0,0)) if n[:4] in('Hips','Spin','Ches','Head','Jaw','Tail') else Vector(yawm(np.array([0,-1.,0]))))
bpy.ops.object.mode_set(mode='OBJECT')
# ---- organic weights: distance to bone relative to the limb thickness
b=ob['Body'];n=len(b.data.vertices);V=np.zeros(n*3);b.data.vertices.foreach_get('co',V);V=V.reshape(-1,3)/SCALE
iy=np.array([[cy,sy],[-sy,cy]]);Q=V.copy();Q[:,:2]=V[:,:2]@iy.T;Q-=np.array([0,-D0,CAMH]);d=Q@F;X=np.c_[(Q@R)/d*FO+W/2,H/2-(Q@U)/d*FO,FO*np.log(d/D0)]
print('unwarp err',np.abs(warp(X)/SCALE-V).max())
rad=dict(Hips=62,Spine=80,Chest=80,Head=46,ArmL_Upper=15,ArmL_Fore=9,ArmL_Hand=6,ArmR_Upper=14,ArmR_Fore=9);pos={q[0]:q[1:3] for q in P};N=list(rad);D=[]
for k in N:
    p,q=pos[k];dd=q-p;t=np.clip((X-p)@dd/(dd@dd),0,1);D.append(np.linalg.norm(X-p-t[:,None]*dd,axis=1)/rad[k])
Wt=1/np.maximum(np.array(D).T,.15)**7;Wt/=Wt.sum(1)[:,None]
ss=lambda x,a,c:np.clip((x-a)/(c-a),0,1)**2*(3-2*np.clip((x-a)/(c-a),0,1))
j=Wt[:,3]*ss(X[:,1],598,614)*ss(-X[:,2],98,122);Wt=np.c_[Wt,j];Wt[:,3]-=j;N.append('Jaw')
has=np.zeros(n,bool);gn={g.index:g.name for g in b.vertex_groups}
for v in b.data.vertices:
    if v.groups:has[v.index]=True;Wt[v.index]=[1. if gn[v.groups[0].group]==k else 0. for k in N]
order=np.argsort(-Wt,1)[:,4:];np.put_along_axis(Wt,order,0,1);Wt[Wt<.02]=0;Wt/=Wt.sum(1)[:,None]
for g in list(b.vertex_groups):b.vertex_groups.remove(g)
for i,k in enumerate(N):
    g=b.vertex_groups.new(name=k)
    for v in np.nonzero(Wt[:,i])[0]:g.add([int(v)],float(Wt[v,i]),'REPLACE')
col=bpy.data.collections.new('Creature');sc.collection.children.link(col)
for o in[rig,*ob.values()]:
    sc.collection.objects.unlink(o);col.objects.link(o)
    if o!=rig:
        o.parent=rig;o.modifiers.new('Armature','ARMATURE').object=rig;miss=[g.name for g in o.vertex_groups if g.name not in ad.bones];un=sum(1 for v in o.data.vertices if not v.groups);print(o.name,'tris',sum(len(p.vertices)-2 for p in o.data.polygons),'missing bones',miss,'unweighted',un)
print('bones',len(ad.bones))
bpy.ops.object.select_all(action='DESELECT')
for o in col.objects:o.select_set(True)
bpy.ops.export_scene.fbx(filepath=ab('export/Creature.fbx'),use_selection=True,object_types={'ARMATURE','MESH'},apply_scale_options='FBX_SCALE_UNITS',add_leaf_bones=False,bake_anim=False,path_mode='COPY',embed_textures=True,mesh_smooth_type='OFF',use_tspace=False)
bpy.ops.export_scene.gltf(filepath=ab('export/Creature.glb'),use_selection=True,export_format='GLB',export_animations=False,export_yup=True)
scene.setup();rig.hide_render=True;ad.display_type='STICK';rig.show_in_front=True
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=ab('Creature.blend'),compress=True);print('OK')
