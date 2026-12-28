import bpy,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
O=bpy.data.objects;b=O['Body'];gi={g.name:g.index for g in b.vertex_groups}
tr=BVHTree.FromPolygons([v.co for v in b.data.vertices],[tuple(p.vertices) for p in b.data.polygons])
def inside(p):
    n=0;o=p.copy();d=Vector((.123,.456,.88)).normalized()
    while True:
        h=tr.ray_cast(o,d)
        if h[0] is None:return n%2==1
        n+=1;o=h[0]+d*1e-4
rig=O['Rig'].data.bones;c=rig['Hips'].head_local;e=rig['Chest'].tail_local
print('BODY axis',[round(x,2) for x in c],[round(x,2) for x in e])
for nm,o,bn in [(k+s,O['Legs'+s],b_+s2) for s in'RL' for k,b_,s2 in(('Front','Front',s+'_Upper'),('Mid','Mid',s+'_Hip'),('Rear','Rear',s+'_Thigh'))]:
    idx=o.vertex_groups[bn].index;V=[v.co for v in o.data.vertices if v.groups and v.groups[0].group==idx]
    if nm[:4]=='Rear':  # its shaft is weighted to Spine
        i2=o.vertex_groups['Spine'].index;V=[v.co for v in o.data.vertices if v.groups[0].group==i2]
    # innermost ring
    m=min(V,key=lambda p:abs(p.x-0.0-((p.y-c.y)/(e.y-c.y))*(e.x-c.x)-c.x))
    nb=[p for p in V if (p-m).length<1.2];q=sum(nb,Vector())/len(nb);hit=tr.find_nearest(q)
    print('GAP',nm,'verts inside',sum(inside(p) for p in V),'/',len(V),'tip',[round(x,2) for x in q],'inside',inside(q),'dist',round(hit[3],2),'nearest',[round(x,2) for x in hit[0]])
