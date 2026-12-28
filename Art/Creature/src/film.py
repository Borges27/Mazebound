import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
import bpy,scene,numpy as np
n,step,az=sys.argv[-3],int(sys.argv[-2]),float(sys.argv[-1]);sc=bpy.context.scene;act=bpy.data.actions[n];rig=bpy.data.objects['Rig'];rig.animation_data.action=act
N=int(act.frame_end);sp=act['speed']/30
st=bpy.data.objects['Studio'];st.hide_render=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.3,.31,.32,1)
me=bpy.data.meshes.new('fl');q=300;me.from_pydata([(-q,-q,0),(q,-q,0),(q,q,0),(-q,q,0)],[],[(0,1,2,3)]);fl=bpy.data.objects.new('fl',me);sc.collection.objects.link(fl)
m=bpy.data.materials.new('fl');m.use_nodes=True;t=m.node_tree;c=t.nodes.new('ShaderNodeTexChecker');g=t.nodes.new('ShaderNodeTexCoord');c.inputs['Scale'].default_value=.25;c.inputs[1].default_value=(.2,.2,.2,1);c.inputs[2].default_value=(.27,.27,.27,1);t.links.new(g.outputs['Object'],c.inputs[0]);t.links.new(c.outputs[0],t.nodes['Principled BSDF'].inputs[0]);me.materials.append(m)
sc.render.engine='BLENDER_EEVEE_NEXT';sc.eevee.taa_render_samples=16;sc.render.resolution_x,sc.render.resolution_y,sc.render.resolution_percentage=640,480,100;sc.camera=scene.orbit(az,11,19.5,0,1.4,3.9)
dg=bpy.context.evaluated_depsgraph_get();mz=9
for f in range(0,N,step):
    sc.frame_set(f);fl.location.y=(sp*f)%8;sc.render.filepath=os.path.abspath(f'out/film/{n}_{int(az)}_{f:03}.png');bpy.ops.render.render(write_still=True)
    dg.update()
    for o in bpy.data.objects:
        if o.type=='MESH' and o.parent==rig:
            e=o.evaluated_get(dg);v=np.empty(len(e.data.vertices)*3);e.data.vertices.foreach_get('co',v);k=(e.matrix_world.to_3x3()@__import__('mathutils').Vector((0,0,1)));z=v[2::3].min()
            if z<mz:mz=z;who=(o.name,f)
print('MINZ',n,round(mz,2),who)
