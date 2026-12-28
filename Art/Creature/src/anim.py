"""Procedural walk/run cycles, in place, creature facing -Y. Feet are solved by IK so planted feet move exactly at ground speed.
blender -b Creature.blend --python src/anim.py"""
import bpy,math,numpy as np,os
from mathutils import Matrix,Vector
FPS=30;rig=bpy.data.objects['Rig'];bones=rig.data.bones;sc=bpy.context.scene;sc.render.fps=FPS
REST={b.name:np.array(b.matrix_local.to_3x3()) for b in bones};HEAD={b.name:np.array(b.head_local) for b in bones};TAIL={b.name:np.array(b.tail_local) for b in bones};PAR={b.name:b.parent.name if b.parent else None for b in bones}
def rot(ax,a):
    x,y,z=ax;c,s=math.cos(a),math.sin(a);K=np.array([[0,-z,y],[z,0,-x],[-y,x,0]]);return np.eye(3)+s*K+(1-c)*K@K
X,Y,Z=np.eye(3);rad=math.radians
def eul(x=0,y=0,z=0): return rot(Z,rad(z))@rot(Y,rad(y))@rot(X,rad(x))
LEGS={p+sd+'_':[p+sd+'_'+n for n in ns] for sd in'RL' for p,ns in(('Rear',('Thigh','Shin','Ankle','Foot')),('Front',('Upper','Fore','Shin','Foot','Claw')),('Mid',('Hip','Thigh','Shin','Foot')))}
HINGE=np.array([-math.sin(rad(14)),math.cos(rad(14)),0]) # axis of the modelled joint discs
HINGE=HINGE if abs(HINGE@Y)>.5 else Y
def solve(chain,G0,P0,target,flex):
    """damped least squares: hip = ball joint, every other joint = hinge; stays near the modelled pose"""
    k=len(chain);ax=[(0,X),(0,Z)]+[(i,HINGE) for i in range(k)];w=np.array([1,1]+[1.]*(k-1)+[.35]);th0=np.zeros(k+2);th0[2:]=flex;th=th0.copy()
    def fk(th):
        G=G0;p=P0;Q=[]
        for i,b in enumerate(chain):
            q=np.eye(3)
            for (j,a),t in zip(ax,th):
                if j==i:q=q@rot(a,t)
            Q.append(q);G=G@q;p=p+G@((HEAD[chain[i+1]] if i+1<k else TAIL[b])-HEAD[b])
        return p,Q
    for _ in range(40):
        p,Q=fk(th);e=target-p
        if np.linalg.norm(e)<1e-4:break
        J=np.array([(fk(th+np.eye(k+2)[i]*1e-4)[0]-p)/1e-4 for i in range(k+2)]).T;JW=J*w**2;inv=JW.T@np.linalg.inv(J@JW.T+np.eye(3)*1e-3)
        th=th+inv@e+.3*((th0-th)-inv@(J@(th0-th)))
    # finish on the target without the pose pull
    for _ in range(8):
        p,Q=fk(th);J=np.array([(fk(th+np.eye(k+2)[i]*1e-4)[0]-p)/1e-4 for i in range(k+2)]).T;JW=J*w**2;th=th+JW.T@np.linalg.inv(J@JW.T+np.eye(3)*1e-4)@(target-p)
    p,Q=fk(th);return Q,np.linalg.norm(target-p),th
def foot(ph,duty,S,h):
    ph%=1
    if ph<duty:return S*(ph/duty-.5),0.
    t=(ph-duty)/(1-duty);v=S/duty*(1-duty);a,b=S/2,-S/2
    return (2*t**3-3*t*t+1)*a+(t**3-2*t*t+t)*v+(3*t*t-2*t**3)*b+(t**3-t*t)*v,h*math.sin(math.pi*t)**1.4
C=dict(
 Walk=dict(N=42,duty=.62,S=dict(Rear=6.,Front=5.,Mid=5.),h=dict(Rear=3.0,Front=2.7,Mid=2.1),ph=dict(Rear=0,Front=.06,Mid=-.06),bob=.22,sway=.30,base=-.15,pitch=0.,dp=1.,yaw=2.5,roll=1.8,tail=5.,tb=0,head=-8,arm=9,jaw=5,armb=-9),
 Run=dict(N=18,duty=.42,S=dict(Rear=8.,Front=7.,Mid=6.5),h=dict(Rear=3.6,Front=3.2,Mid=2.6),ph=dict(Rear=0,Front=.05,Mid=-.05),bob=.55,sway=.22,base=-.1,pitch=-5.,dp=3.,yaw=3.,roll=2.5,tail=4.,tb=4,head=-14,arm=14,jaw=9,armb=-22))
# every foot must share one ground speed, so stride is common: per-leg S is replaced by it
for c in C.values():c['S']=dict.fromkeys(c['S'],c['S']['Front'])
def pose(c,t):
    s=lambda k=1,o=0.:math.sin(2*math.pi*(k*t+o));q={}
    q['Hips']=eul(c['pitch']+c['dp']*s(2,.1),c['roll']*s(1,.05),c['yaw']*s(1,.25));loc=np.array([c['sway']*s(1,.05),0,c['base']+c['bob']*s(2,-.02)])
    q['Spine']=eul(-.6*c['dp']*s(2,0),0,-c['yaw']*.8*s(1,.18));q['Chest']=eul(-.6*c['dp']*s(2,-.08),-c['roll']*.6*s(1,0),-c['yaw']*.9*s(1,.12))
    q['Head']=eul(c['head']-1.4*c['dp']*s(2,-.12),2*s(1,.1),c['yaw']*1.1*s(1,.05));q['Jaw']=eul(-c['jaw']*(.5+.5*s(1,.3)))
    for sd,o in(('R',0.),('L',.5)):
        q[f'Arm{sd}_Upper']=eul(c['armb']+c['arm']*s(1,o));q[f'Arm{sd}_Fore']=eul(c['armb']*.8+c['arm']*.9*s(1,o-.12))
    q['ArmL_Hand']=eul(0,0,c['arm']*.8*s(1,.3))
    for i in range(1,8):q[f'Tail{i}']=eul((c['tb'] if i<4 else 0)*.5+c['tail']*.28*s(2,-.07*i),0,c['tail']*(.35+.09*i)*s(1,.25-.075*i))
    q['TailTip']=eul(4*s(2,-.5),0,c['tail']*1.5*s(1,-.35));return q,loc
def fkbody(q,loc):
    G={'Root':np.eye(3)};P={'Root':HEAD['Root']}
    def g(b):
        if b in G:return
        p=PAR[b];g(p);P[b]=P[p]+G[p]@(HEAD[b]-HEAD[p])+(loc if b=='Hips' else 0);G[b]=G[p]@q.get(b,np.eye(3))
    for b in('Hips','Spine','Chest'):g(b)
    return G,P
rig.animation_data_create();log=[]
for pb in rig.pose.bones:pb.rotation_mode='QUATERNION'
for name,c in C.items():
    act=bpy.data.actions.new(name);act.use_fake_user=True;rig.animation_data.action=act;T=c['N']/FPS;speed=c['S']['Front']/(c['duty']*T);worst=0;mx=0;last={}
    for f in range(c['N']+1):
        t=f/c['N'];q,loc=pose(c,t);G,P=fkbody(q,loc)
        for lg,ch in LEGS.items():
            kind=lg[:-2];sd=lg[-2];tri=0. if (kind in('Front','Rear'))==(sd=='R') else .5
            dy,dz=foot(t+tri+c['ph'][kind],c['duty'],c['S'][kind],c['h'][kind]);par=PAR[ch[0]];P0=P[par]+G[par]@(HEAD[ch[0]]-HEAD[par])
            Q,err,th=solve(ch,G[par],P0,TAIL[ch[-1]]+np.array([0,dy,dz]),np.zeros(len(ch)));worst=max(worst,err);mx=max(mx,np.degrees(np.abs(th)).max())
            for b,m in zip(ch,Q):q[b]=m
        for b,m in q.items():
            pb=rig.pose.bones[b];r=Matrix((REST[b].T@m@REST[b]).tolist()).to_quaternion()
            if b in last and last[b].dot(r)<0:r.negate()
            last[b]=r.copy();pb.rotation_quaternion=r;pb.keyframe_insert('rotation_quaternion',frame=f)
        h=rig.pose.bones['Hips'];h.location=Vector((REST['Hips'].T@loc).tolist());h.keyframe_insert('location',frame=f)
    for layer in act.fcurves:
        for k in layer.keyframe_points:k.interpolation='LINEAR'
    act.use_frame_range=True;act.frame_start,act.frame_end=0,c['N'];act.use_cyclic=True;act['speed']=speed
    print(f'{name}: {T:.2f}s speed {speed:.1f} studs/s IK error {worst:.4f} rot max {mx:.0f}')
rig.animation_data.action=bpy.data.actions['Walk'];sc.frame_start,sc.frame_end=0,C['Walk']['N']
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Creature_Animated.blend'),compress=True)
