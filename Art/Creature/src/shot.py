import sys,os;sys.path.insert(0,os.path.dirname(__file__));sys.dont_write_bytecode=True
import bpy,scene
a=sys.argv[sys.argv.index('--')+1:];sc=bpy.context.scene;r=sc.render;sc.cycles.samples=10
for s in a:
    k,v,o=s.split('=');v=[float(x) for x in v.split(',')]
    if k=='crop':
        r.use_border=r.use_crop_to_border=True;x0,y0,x1,y1=v;r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=x0/1103,x1/1103,1-y1/827,1-y0/827;r.resolution_percentage=int(100*720/max(x1-x0,y1-y0));scene.render(o,bpy.data.objects['RefCam'])
    else:
        r.use_border=False;bpy.data.objects['Studio'].hide_render=True;bpy.data.worlds[0].node_tree.nodes['Background'].inputs[0].default_value=(.35,.35,.36,1);r.resolution_percentage=55;scene.render(o,scene.orbit(*v))
