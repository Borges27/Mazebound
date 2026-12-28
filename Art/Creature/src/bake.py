"""blender -b out/work.blend --python bake.py -- SET   -> out/part_SET.blend + textures/"""
import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
import bpy,bmesh,numpy as np,math,time
SETS={'Body':['Teeth'],'LegsR':['LegRear_R','LegFront_R','LegMid_R'],'LegsL':['LegRear_L','LegFront_L','LegMid_L'],'Tail':['Tail']}
S=sys.argv[-1];RES=2048;t0=time.time();sc=bpy.context.scene;os.makedirs('tex',exist_ok=True);O=bpy.data.objects
def sel(obs,act):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:o.select_set(True)
    bpy.context.view_layer.objects.active=act
def dup(o):
    n=o.copy();n.data=o.data.copy();sc.collection.objects.link(n);return n
def join(obs,name):
    sel(obs,obs[0]);
    if len(obs)>1:bpy.ops.object.join()
    obs[0].name=obs[0].data.name=name;return obs[0]
if S=='Body':
    hi=O['Body_high'];lo=dup(hi);m=lo.modifiers.new('d','DECIMATE');m.ratio=16200/sum(len(p.vertices)-2 for p in hi.data.polygons);sel([lo],lo);bpy.ops.object.modifier_apply(modifier='d')
    for a in('cav','gum','mouth'):lo.data.attributes.remove(lo.data.attributes[a])
    src=[hi,O['Teeth']];low=join([lo,dup(O['Teeth'])],'Body')
else:low=join([O[n] for n in SETS[S]],S);src=[]
sel([low],low);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66 if S!='Body' else 72),island_margin=.0025,area_weight=.3,margin_method='FRACTION');bpy.ops.object.mode_set(mode='OBJECT')
# only the objects being baked may cast occlusion: a rigged creature moves
for o in O:o.hide_render=not(o==low or o in src)
imgs={}
def target(n,data):
    im=bpy.data.images.new(n,RES,RES,alpha=False,float_buffer=False);im.colorspace_settings.name='Non-Color' if data else 'sRGB';imgs[n]=im
    for m in{sl.material for o in[low]+src for sl in o.material_slots}:
        nt=m.node_tree;x=nt.nodes.get('BK') or nt.nodes.new('ShaderNodeTexImage');x.name='BK';x.image=im;nt.nodes.active=x
    return im
if S=='Body':
    # the low mesh needs its own material: with shared ones the bake target is ambiguous
    m=bpy.data.materials.new('LowTmp');m.use_nodes=True;low.data.materials.clear();low.data.materials.append(m)
    for p in low.data.polygons:p.material_index=0
def emit(mode):
    for m in{sl.material for o in[low]+src for sl in o.material_slots}:
        nt=m.node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED');out=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL')
        if mode is None:nt.links.new(bs.outputs[0],out.inputs[0]);continue
        e=nt.nodes.get('EM') or nt.nodes.new('ShaderNodeEmission');e.name='EM'
        def feed(k,dst):
            i=bs.inputs[k]
            if i.is_linked:nt.links.new(i.links[0].from_socket,dst)
            else:
                v=i.default_value;dst.default_value=v
        if mode=='col':feed('Base Color',e.inputs[0])
        else:
            c=nt.nodes.get('CC') or nt.nodes.new('ShaderNodeCombineColor');c.name='CC';feed('Roughness',c.inputs[0]);feed('Metallic',c.inputs[1]);nt.links.new(c.outputs[0],e.inputs[0])
        nt.links.new(e.outputs[0],out.inputs[0])
sc.cycles.use_denoising=False;sc.render.bake.margin=8;sc.render.bake.use_clear=True
kw=dict(use_selected_to_active=bool(src),cage_extrusion=.12,max_ray_distance=.3) if src else {}
def bake(ty,smp):
    sc.cycles.samples=smp;sel([low]+src,low);bpy.ops.object.bake(type=ty,**kw);print(S,ty,round(time.time()-t0,1),flush=True)
target(S+'_Color',False);emit('col');bake('EMIT',12)
target(S+'_RM',True);emit('rm');bake('EMIT',4)
target(S+'_Normal',True);emit(None);bake('NORMAL',12)
def save(im,n,px=None):
    if px is not None:im=bpy.data.images.new(n,RES,RES,alpha=False);im.colorspace_settings.name='Non-Color';im.pixels.foreach_set(px)
    im.filepath_raw=os.path.abspath(f'textures/{n}.png');im.file_format='PNG';im.save();return im
save(imgs[S+'_Color'],S+'_Color');save(imgs[S+'_Normal'],S+'_Normal')
a=np.empty(RES*RES*4,np.float32);imgs[S+'_RM'].pixels.foreach_get(a);a=a.reshape(-1,4)
for c,n in((0,'Roughness'),(1,'Metalness')):
    b=np.ones_like(a);b[:,:3]=a[:,c:c+1];save(None,f'{S}_{n}',b.ravel())
low.data.materials.clear()
for p in low.data.polygons:p.material_index=0
bpy.data.libraries.write(os.path.abspath(f'out/part_{S}.blend'),{low});print(S,'DONE',time.time()-t0)
