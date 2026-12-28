"""Shared modelling kit. Everything is authored in 'pixel space':
x,y = pixels of the reference image, z = depth (px, + = away). warp() turns it into world space
through the calibrated camera, so the camera view matches the picture."""
import bpy, bmesh, numpy as np, math
W,H,FO,D0,CAMH=1103,827,1600.0,16.0,1.5
TH=math.atan((641-413.5)/1600); YAW=math.radians(14); SCALE=2.5   # SCALE: studs per unit
R=np.array([1,0,0.]);F=np.array([0,math.cos(TH),math.sin(TH)]);U=np.array([0,-math.sin(TH),math.cos(TH)])
cy,sy=math.cos(-YAW),math.sin(-YAW)
def yawm(v):
    # turn the scene so that the creature itself faces -Y
    v=np.asarray(v,float);o=v.copy();o[...,0]=cy*v[...,0]-sy*v[...,1];o[...,1]=sy*v[...,0]+cy*v[...,1];return o
def warp(p):
    p=np.atleast_2d(np.asarray(p,float));d=D0*np.exp(p[:,2]/FO)
    dr=F+np.outer((p[:,0]-W/2)/FO,R)-np.outer((p[:,1]-H/2)/FO,U)
    return yawm(np.array([0,-D0,CAMH])+dr*d[:,None])*SCALE
def floor_z(px,py):
    dz=F[2]-(py-H/2)/FO*U[2]; return FO*math.log(-CAMH/dz/D0)
def nrm(v): v=np.asarray(v,float); return v/np.linalg.norm(v)
def catmull(P,n):
    P=np.asarray(P,float);Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for i in range(1,len(Q)-2):
        for t in np.arange(n)/n:
            a,b,c,d=Q[i-1:i+3];o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o.append(P[-1]);return np.array(o)
def frames(P,hint=(0,0,-1.)):
    T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1)[:,None];n=np.asarray(hint,float);N=[]
    for t in T:
        n=n-t*(n@t)
        if np.linalg.norm(n)<1e-3:n=np.cross(t,[.3,1,.2])
        n=nrm(n);N.append(n)
    N=np.array(N);return T,N,np.cross(T,N)
class Builder:
    def __init__(s,name): s.name=name;s.V=[];s.F=[];s.M=[];s.B=[];s.n=0
    def add(s,V,F,mat,bone):
        V=np.asarray(V,float);s.V.append(V);s.F+=[[i+s.n for i in f] for f in F];s.M+=[mat]*len(F);s.B+=[bone]*len(V);s.n+=len(V)
    def loft(s,rings,mat,bone,cap=True):
        rings=np.asarray(rings,float);m,k,_=rings.shape
        Fc=[[i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(m-1) for j in range(k)]
        if cap:Fc+=[list(range(k))[::-1],[(m-1)*k+j for j in range(k)]]
        s.add(rings.reshape(-1,3),Fc,mat,bone)
    def tube(s,P,r,mat,bone,sides=6,sm=4,hint=(0,0,-1.)):
        P=catmull(P,sm) if sm>1 else np.asarray(P,float);T,N,Bn=frames(P,hint)
        r=np.interp(np.linspace(0,1,len(P)),np.linspace(0,1,len(np.atleast_1d(r))),np.atleast_1d(r))
        a=np.arange(sides)*2*np.pi/sides
        s.loft([p+rr*(np.outer(np.cos(a),n)+np.outer(np.sin(a),b)) for p,rr,n,b in zip(P,r,N,Bn)],mat,bone)
    def lathe(s,c,ax,prof,mat,bone,seg=16):
        ax=nrm(ax);u=nrm(np.cross(ax,[.31,.87,.2]));v=np.cross(ax,u);a=np.arange(seg)*2*np.pi/seg;c=np.asarray(c,float)
        s.loft([c+ax*h+max(r,.05)*(np.outer(np.cos(a),u)+np.outer(np.sin(a),v)) for r,h in prof],mat,bone)
    def box(s,c,ax,ay,az,mat,bone,taper=1.):
        c,ax,ay,az=[np.asarray(q,float) for q in(c,ax,ay,az)];o=[]
        for z,t in((-1,1),(1,taper)):o.append([c+az*z+t*(ax*i+ay*j) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))])
        s.loft(o,mat,bone)
    def build(s,mats,rot_verts=True):
        me=bpy.data.meshes.new(s.name);V=warp(np.vstack(s.V));me.from_pydata(V.tolist(),[],s.F)
        ns=list(dict.fromkeys(s.M))
        for n in ns:me.materials.append(mats[n])
        me.polygons.foreach_set('material_index',[ns.index(m) for m in s.M])
        ob=bpy.data.objects.new(s.name,me);bpy.context.scene.collection.objects.link(ob)
        for b in dict.fromkeys(s.B):
            ob.vertex_groups.new(name=b).add([i for i,x in enumerate(s.B) if x==b],1,'REPLACE')
        bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        for e in bm.edges:
            e.smooth=not(len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(38))
        for f in bm.faces:f.smooth=True
        bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]);bm.to_mesh(me);bm.free();return ob
class Seg:
    """Maps template px (traced on the image-left leg) onto the 3D limb segment P0->P1."""
    def __init__(s,T0,T1,P0,P1,side,k=1.):
        s.T0=np.array(T0,float);d=np.array(T1,float)-s.T0;s.Lt=np.linalg.norm(d);s.at=d/s.Lt;s.st=np.array([-s.at[1],s.at[0]])
        s.P0=np.array(P0,float);d=np.array(P1,float)-s.P0;s.L=np.linalg.norm(d);s.a=d/s.L;s.k=k
        n=np.array([0,0,-1.]);s.n=nrm(n-s.a*(n@s.a));s.s=np.cross(s.a,s.n)
        if s.s@np.array([s.st[0]*side,s.st[1],0])<0:s.s=-s.s
    def __call__(s,x,y,n=0.):
        q=np.array([x,y],float)-s.T0;return s.P0+s.a*s.L*(q@s.at)/s.Lt+s.s*s.k*(q@s.st)+s.n*s.k*n
    def sec(s,t,lo,hi,nh,c=.35,no=0.):
        """chamfered-box ring at fraction t; lo/hi = extent along s, nh = half depth"""
        cc=c*min(nh,(hi-lo)/2);pts=[(hi,nh-cc),(hi-cc,nh),(lo+cc,nh),(lo,nh-cc),(lo,-nh+cc),(lo+cc,-nh),(hi-cc,-nh),(hi,-nh+cc)]
        return [s.P0+s.a*s.L*t+s.k*(s.s*a+s.n*(b+no)) for a,b in pts]
    def loc(s,t,a=0.,n=0.): return s.P0+s.a*s.L*t+s.k*(s.s*a+s.n*n)
