import bpy,math,numpy as np
from mathutils import Matrix,Vector
from lib import *
def setup():
    sc=bpy.context.scene;cd=bpy.data.cameras.new('RefCam');cam=bpy.data.objects.new('RefCam',cd);sc.collection.objects.link(cam);cd.sensor_width=36;cd.lens=36*FO/W;cd.clip_end=500
    x,y,z=yawm(R),yawm(U),yawm(-F);p=yawm(np.array([0,-D0,CAMH]))*SCALE;cam.matrix_world=Matrix([[x[i],y[i],z[i],p[i]] for i in range(3)]+[[0,0,0,1]]);sc.camera=cam
    sc.render.resolution_x,sc.render.resolution_y=W,H
    sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=True;pr=bpy.context.preferences.addons['cycles'].preferences;pr.compute_device_type='OPTIX';pr.get_devices()
    for d in pr.devices:d.use=True
    sc.cycles.device='GPU';sc.view_settings.view_transform='AgX'
    def area(n,loc,tgt,size,e,col=(1,1,1)):
        l=bpy.data.lights.new(n,'AREA');l.energy=e;l.size=size;l.color=col;o=bpy.data.objects.new(n,l);sc.collection.objects.link(o);a=Vector(yawm(np.array(loc,float))*SCALE);b=Vector(yawm(np.array(tgt,float))*SCALE);o.location=a;o.rotation_euler=(b-a).to_track_quat('-Z','Y').to_euler()
    area('Key',(5,-9,9),(0,-1,3),3,8500,(1,.97,.92));area('RimR',(8,5,6),(1,0,3),2.5,8000,(.9,.95,1));area('RimL',(-8,3,7),(-2,0,3),2.5,6000,(1,.95,.9));area('Fill',(-5,-12,3),(0,0,3),6,3200)
    w=bpy.data.worlds.new('W');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.10,.103,1)
    # studio sweep
    s=60;me=bpy.data.meshes.new('Studio');pr=[(-60,0),(20,0),(28,2),(33,8),(35,60)];v=[tuple(yawm(np.array([x,y,z],float))) for x in(-90,90) for y,z in pr];k=len(pr);me.from_pydata(v,[],[(i,i+1,k+i+1,k+i) for i in range(k-1)])
    m=bpy.data.materials.new('Studio');m.use_nodes=True;bs=m.node_tree.nodes['Principled BSDF'];bs.inputs['Base Color'].default_value=(.17,.17,.173,1);bs.inputs['Roughness'].default_value=.8;me.materials.append(m);o=bpy.data.objects.new('Studio',me);sc.collection.objects.link(o)
    for p in me.polygons:p.use_smooth=True
def render(path,cam=None):
    import os
    sc=bpy.context.scene
    if cam:sc.camera=cam
    sc.render.filepath=os.path.abspath(path);bpy.ops.render.render(write_still=True)
def orbit(deg,elev=12,dist=17,x=0,y=0,z=3.2):
    look=(x,y,z)
    c=bpy.data.cameras.new('t');c.lens=45;c.clip_end=500;o=bpy.data.objects.new('t',c);bpy.context.scene.collection.objects.link(o);a=math.radians(deg);e=math.radians(elev);t=Vector(look)*SCALE
    o.location=t+Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))*dist*SCALE;o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler();return o
