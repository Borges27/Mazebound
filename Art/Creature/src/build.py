import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
from lib import *;import organic as O,mech as M,materials as MT,time
t0=time.time();bpy.ops.wm.read_factory_settings(use_empty=True);mats=MT.make()
P,Q,T=O.make_sdf()
def mk(name,V,Fc,mat):
    me=bpy.data.meshes.new(name);me.from_pydata(np.asarray(V).tolist(),[],Fc);me.materials.append(mat);ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob);return ob
hi=mk('Body_high',P,[list(map(int,q)) for q in Q]+[list(map(int,q)) for q in T],mats['skin'])
bm=bmesh.new();bm.from_mesh(hi.data)
# keep only the largest shell, light smoothing, outward normals
seen=set();best=[]
for v in bm.verts:
    if v in seen:continue
    st=[v];seen.add(v);isl=[]
    while st:
        x=st.pop();isl.append(x)
        for e in x.link_edges:
            y=e.other_vert(x)
            if y not in seen:seen.add(y);st.append(y)
    if len(isl)>len(best):best=isl
best=set(best);bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in best],context='VERTS')
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
for _ in range(2):bmesh.ops.smooth_vert(bm,verts=bm.verts,factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
bm.to_mesh(hi.data);bm.free();me=hi.data
def vn(me):
    n=np.zeros(len(me.vertices)*3);me.vertex_normals.foreach_get('vector',n);v=np.zeros_like(n);me.vertices.foreach_get('co',v);return v.reshape(-1,3),n.reshape(-1,3)
V,N=vn(me);c=V.mean(0)
if ((V-c)*N).sum()<0:me.flip_normals();V,N=vn(me)
V2,cav,gum=O.displace(V,N);me.vertices.foreach_set('co',V2.ravel());me.update();Vp,Np=vn(me)
np.save('out/body_px.npy',Vp)
m=np.sqrt(((Vp[:,0]-578)/25)**2+((Vp[:,1]-605)/19)**2+(np.maximum(Vp[:,2]+146,0)/52)**2)
inside=np.clip((1.10-m)/.16,0,1)*(Vp[:,2]<-92)
for q,w in(('cav',cav),('gum',gum)):me.attributes.new(q,'FLOAT','POINT').data.foreach_set('value',w.astype(np.float32))
me.attributes.new('mouth','FLOAT','POINT').data.foreach_set('value',inside.astype(np.float32))
# hair roots need pixel-space data, so do them before warping
def bone_of(p):
    u=(p-O.C0)@O.A/O.K;return 'Hips' if u<80 else 'Spine' if u<160 else 'Chest'
b=Builder('Hair');O.hairs(b,Vp,Np,bone_of);hair=b.build(mats)
b=Builder('Teeth');O.teeth(b);b.build(mats)
me.vertices.foreach_set('co',warp(Vp).ravel());me.update()
# the pixel->world map is a mirror (image y points down), so face winding flips
me.flip_normals()
for p in me.polygons:p.use_smooth=True
b=Builder('LegRear_R');M.legA(b,M.A_L,1,'RearR_',O.flank(462,485,-62),[(230,406,38),(238,445,36),(245,484,38),(260,522,42),(279,531,48),(301,513,55),(306,487,60),(289,447,64),(292,408,68)]);b.build(mats)
b=Builder('LegRear_L');M.legA(b,M.A_R,-1,'RearL_',O.mir(O.flank(462,485,-62)),[(855,434,212),(846,470,211),(836,505,208),(820,533,204),(790,545,198),(765,530,193),(760,500,190),(780,464,190),(786,428,190)]);b.build(mats)
b=Builder('LegFront_R');M.legB(b,M.B_L,1,'FrontR_');b.build(mats)
b=Builder('LegFront_L');M.legB(b,M.B_R,-1,'FrontL_');b.build(mats)
b=Builder('LegMid_R');M.legC(b,M.C_L,1,'MidR_',O.flank(468,446,-60));b.build(mats)
b=Builder('LegMid_L');M.legC(b,M.C_R,-1,'MidL_',O.mir(O.flank(468,446,-60)));b.build(mats)
b=Builder('Tail');M.tail(b);b.build(mats)
import scene;scene.setup();tot=0
for o in bpy.data.objects:
    if o.type=='MESH':
        n=sum(len(p.vertices)-2 for p in o.data.polygons);print('TRIS',o.name,n)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('out/work.blend'));print('BUILD',time.time()-t0)
