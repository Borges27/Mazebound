import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
import bpy,scene,math
sc=bpy.context.scene;sc.cycles.samples=20;k=sys.argv[-1]
if k=='front':scene.render('previews/render_front.png')
else:
    bpy.data.objects['Studio'].hide_render=True;bpy.data.worlds[0].node_tree.nodes['Background'].inputs[0].default_value=(.32,.33,.34,1)
    sc.render.resolution_x,sc.render.resolution_y=1200,900;scene.render('previews/render_side.png',scene.orbit(-68,8,21.5,0,1.6,3.8))
