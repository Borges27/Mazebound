import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
import bpy,math,scene
sc=bpy.context.scene;sc.cycles.samples=12;sc.render.resolution_percentage=70
rig=bpy.data.objects['Rig']
for n,ax,d in(('Jaw','X',-14),('Head','X',12),('FrontR_Upper','X',-25),('FrontL_Fore','X',20),('RearR_Shin','X',15),('ArmL_Fore','X',-25),('Tail2','X',12),('Tail4','X',12),('Tail6','X',12)):
    b=rig.pose.bones[n];b.rotation_mode='XYZ';setattr(b.rotation_euler,ax.lower(),math.radians(d))
scene.render('out/pose.png')
