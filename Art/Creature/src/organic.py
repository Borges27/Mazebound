import bpy, numpy as np, math
from mathutils import noise, Vector
from lib import *
try: import openvdb as vdb
except ImportError: import pyopenvdb as vdb
# --- body frame: A tail->head, L lateral, D dorsal
C0=np.array([522,392,345.]);AX=np.array([55,158,-380.]);K=np.linalg.norm(AX)/249;A=nrm(AX)  # K: real length vs. the foreshortened length traced from the front view
L=np.array([math.cos(YAW),0,math.sin(YAW)]);L=nrm(L-A*(L@A));D=np.cross(L,A);D=-D if D[1]>0 else D
def B(u,v,w): return C0+A*u*K+L*v+D*w
def flank(x,y,v):
    'point of the left flank (lateral offset v) that projects on pixel x,y'
    M=np.array([(A*K)[:2],D[:2]]).T;u,w=np.linalg.solve(M,np.array([x,y])-C0[:2]-L[:2]*v);return B(u,v,w)
def mir(p): p=np.asarray(p,float);return p-2*L*((p-C0)@L)
ARM_R=[((622,574,-25),20),((629,594,-72),17),((657,626,-88),14),((690,668,-103),11.5),((719,704,-118),12.5),((716,729,-128),10.5),((678,755,-158),7),((642,773,-182),6),((616,786,-200),7),((606,757,-208),4),((599,734,-213),2.9),((602,722,-215),.9)]
ARM_L=[((515,566,-30),22),((486,572,-82),15),((487,598,-98),13.5),((489,626,-110),11.5),((499,660,-122),10),((510,691,-133),7.5),((523,716,-142),6.5),((533,740,-150),6)]
VOX=1.3
def make_sdf():
    lo=np.array([438,338,-232.]);hi=np.array([752,802,440.]);n=((hi-lo)/VOX).astype(int);G=np.full(n,50.,np.float32)
    def region(c0,c1):
        a=np.clip(((np.asarray(c0)-lo)/VOX).astype(int),0,n);b=np.clip(((np.asarray(c1)-lo)/VOX).astype(int)+1,0,n)
        sl=tuple(slice(i,j) for i,j in zip(a,b));g=np.meshgrid(*[lo[i]+VOX*np.arange(a[i],b[i],dtype=np.float32) for i in range(3)],indexing='ij');return sl,np.stack(g,-1).astype(np.float32)
    def smin(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k;return np.minimum(a,b)-h*h*k*.25
    def cap(p,q,r0,r1,k=8,sub=False):
        p,q=np.asarray(p,np.float32),np.asarray(q,np.float32);m=max(r0,r1)+k+8;sl,X=region(np.minimum(p,q)-m,np.maximum(p,q)+m)
        d=q-p;t=np.clip(((X-p)@d)/max(d@d,1e-6),0,1);dist=np.linalg.norm(X-p-t[...,None]*d,axis=-1)-(r0+(r1-r0)*t)
        G[sl]=-smin(-G[sl],dist,k) if sub else smin(G[sl],dist,k)
    def ell(c,r,k=10,sub=False,ax=None):
        c=np.asarray(c,np.float32);r=np.asarray(r,np.float32);m=r.max()+k+8;sl,X=region(c-m,c+m);X=X-c
        if ax is not None:X=X@np.asarray(ax,np.float32).T
        k0=np.linalg.norm(X/r,axis=-1);k1=np.linalg.norm(X/(r*r),axis=-1)+1e-6;dist=k0*(k0-1)/k1
        G[sl]=-smin(-G[sl],dist,k) if sub else smin(G[sl],dist,k)
    ax=np.stack([A,L,D])
    # dorsal shell + ventral ribcage (symmetric about the spine)
    for (u0,r0),(u1,r1) in zip([(0,43),(55,65),(125,74),(185,74),(232,64)],[(55,65),(125,74),(185,74),(232,64),(246,58)]): cap(B(u0,0,0),B(u1,0,0),r0,r1,12)
    cap(B(-34,0,-4),B(0,0,0),35,43,12)
    for s in(-1,1):
        for (u0,r0),(u1,r1) in zip([(15,38),(75,44),(140,45)],[(75,44),(140,45),(205,40)]): cap(B(u0,s*30,-38),B(u1,s*30,-42),r0,r1,16)
        cap(B(195,s*18,-52),B(232,s*12,-48),38,30,14)
        # swollen leg sockets
        for p,r in((flank(470,404,-62),18),(flank(470,452,-66),21),(flank(467,516,-68),21),(flank(466,486,-64),18)):
            q=np.array(p,float) if s<0 else mir(p);cap(q,q+L*(-s)*30,r,r+4,9)
    # head
    cap(B(225,0,-18),(583,575,-88),44,30,14)
    ell((584,556,-120),(44,31,42),4)
    ell((557,561,-133),(18,20,24),9);ell((610,562,-131),(18,20,24),9)
    ell((581,576,-134),(31,14,31),8);ell((571,582,-152),(8,9,9),6);ell((593,582,-152),(9,10,9),6);ell((611,584,-136),(6,13,10),6)
    for p,q,r0,r1 in(((545,574,-104),(545,606,-112),11,7),((545,606,-112),(550,624,-128),7,6.8),((619,577,-102),(612,606,-112),11,7),((612,606,-112),(606,624,-128),7,6.8)):cap(p,q,r0,r1,8)
    J=[(549,622,-126),(557,634,-143),(567,640,-154),(577,642,-157),(588,639,-153),(598,632,-142),(607,621,-126)]
    for p,q in zip(J,J[1:]):cap(p,q,6.8,6.8,6)
    ell((577,642,-148),(13,8,12),9);ell((578,612,-92),(32,34,30),10);ell((577,637,-126),(24,10,26),10)
    ell((578,605,-148),(24,18,50),4,True)
    for x in(556,608):ell((x,578,-160),(5.5,11,10),8,True)
    for x in(541,626):ell((x,590,-128),(6,12,14),8,True)
    # arms with knuckles
    for ch in(ARM_R,ARM_L):
        for (p,r),(q,s) in zip(ch,ch[1:]):cap(p,q,r*.86,s*.86,5)
    for p,r in(((733,709,-116),10),((726,724,-118),10),((620,789,-199),6.5),((611,790,-203),5),((481,632,-112),9),((484,641,-116),8),((530,744,-153),4),((536,739,-148),4),((637,598,-60),15)):ell(p,(r,)*3,6)
    g=vdb.FloatGrid(50.);g.copyFromArray(np.clip(G,-50,50));P,T,Q=g.convertToPolygons(isovalue=0.,adaptivity=0.)
    return P*VOX+lo,Q,T
def fbm(P,s,o=3):
    return np.array([noise.fractal(Vector(p),1.,2.,o) for p in (P/s).tolist()])
def displace(V,N):
    d=V-C0;u=d@A/K;v=d@L;w=d@D;sm=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
    n1=fbm(V,38,3);n2=fbm(V,11,3);ang=np.arctan2(np.abs(v),w)
    arm=np.full(len(V),1e9);rid=np.zeros(len(V))
    for ch in(ARM_R,ARM_L):
        acc=0
        for (p,r),(q,s) in zip(ch[1:],ch[2:]):
            p,q=np.array(p,float),np.array(q,float);ax=nrm(q-p);Ls=np.linalg.norm(q-p);t=np.clip(((V-p)@ax)/Ls,0,1);x=V-p-np.outer(t*Ls,ax);dist=np.linalg.norm(x,axis=1)
            e1=nrm(np.cross(ax,[.2,.3,1]));e2=np.cross(ax,e1);an=np.arctan2(x@e2,x@e1);rr=r+(s-r)*t
            ph=an*2.5+n1*.7+(acc+t*Ls)*.008;val=(np.abs(np.sin(ph))**.7-.55)*np.clip(rr*.30,.3,3.2)+(np.abs(np.sin(an*6.5+n1*1.5+n2*.8+(acc+t*Ls)*.03))**.6-.6)*np.clip(rr*.15,.2,1.5)
            sel=(dist<arm)&(dist<rr*1.9);arm=np.where(sel,dist,arm);rid=np.where(sel,val,rid);acc+=Ls
    isarm=(arm<1e8)&((V[:,1]>592)&((V[:,0]>622)|(V[:,0]<512)))
    # head mask
    hd=np.linalg.norm((V-np.array([582,590,-125]))/np.array([54,64,62]),axis=1);head=1-sm(hd,.85,1.12)
    body=(1-head)*(~isarm);crease=np.exp(-((ang-1.22-n1*.12)/.075)**2)*sm(u,40,80)*(1-sm(u,215,235));dors=1-sm(ang,1.35,2.0)
    o=np.zeros(len(V))
    # broad skin folds sweeping back from the spine
    ph=(u-abs(v)*.10+n1*4)/14.5;fold=np.abs(np.sin(np.pi*ph));mid=sm(u,98,120)*sm(ang,.22,.42)
    o+=body*dors*mid*(np.minimum(fold,.55)/.55-1)*3.3-body*crease*6.5
    # tight elephant-skin rings at the rear
    ph=(u-abs(v)*.05+n1*3)/7.6;o+=body*(1-sm(ang,1.3,1.6))*(1-sm(u,96,118))*(np.minimum(np.abs(np.sin(np.pi*ph)),.5)*2-1)*2.7
    ph2=(u*K+n2*4+n1*4)/5.6;o+=body*mid*dors*(np.minimum(np.abs(np.sin(np.pi*ph2)),.5)*2-1)*.55
    # spine: two long cords and the grooves around them, opening as an arch over the shoulders
    al=sm(u,104,124);open_=30*np.exp(-np.maximum(u-104,0)/9)
    for c,wd,am in((4+open_*.6,3.6,2.8),(15+open_,4.5,4.2)):o+=body*(w>0)*al*am*np.exp(-((np.abs(v+n1*3)-c)/wd)**2)
    for c,wd,am in((9.5+open_*.8,2.6,3.6),(23+open_,4,3.4),(-1,2.0,2.6)):o-=body*(w>0)*al*am*np.exp(-((np.abs(v+n1*3)-c)/wd)**2)
    # ribs / sagging muscle on the flank
    o+=body*(1-dors)*(2.6*np.sin((u+w*.5+n1*12)/8.5)+n1*4)
    for p in [B(q,-70,14) for q in(112,128,144,160,176)]:
        for q in(np.array(p,float),mir(p)):
            dd=np.linalg.norm(V-q,axis=1);sel=np.argmin(dd);dd=np.linalg.norm(V-V[sel],axis=1);o+=-7*np.exp(-(dd/3.6)**2)+2.2*np.exp(-((dd-7)/2.4)**2)
    # skull: stitched suture, brow furrows, sunken temples
    x0=np.interp(V[:,1],[528,585],[588.5,581.5]);dx=V[:,0]-x0-n2*.8;fr=(V[:,2]<-118)&(V[:,1]<590)
    y=V[:,1];slit=sm(y,540,553)*(1-sm(y,585,592))
    o+=head*fr*(3.2*np.exp(-((np.abs(dx)-5.2)/2.6)**2)*sm(y,527,538)*(1-sm(y,583,592))-(6.5*slit*(.62+.38*np.cos(y*2*np.pi/6.2))+1.6)*np.exp(-(dx/2.7)**2)*sm(y,527,536))
    for x,s in((556,1),(608,-1)):
        o+=head*fr*(-4.6*np.exp(-((V[:,0]-x-(y-575)*.22*s)/2.6)**2)*sm(y,556,568)*(1-sm(y,582,592))+2.6*np.exp(-((V[:,0]-x-8*s)/3)**2)*sm(y,560,572)*(1-sm(y,584,593)))
    o+=head*(n1*2.4+n2*.8)
    lip=np.exp(-((np.sqrt(((V[:,0]-578)/25)**2+((y-605)/19)**2)-1.12)/.10)**2)*(V[:,2]<-128);o+=lip*(.9+.9*np.sin(np.arctan2(y-605,V[:,0]-578)*26))
    o=np.where(isarm,rid+n2*1.1,o)+body*n2*.7
    # dirt mask: recesses, shaded flank/belly, speckles - drives the skin colour
    lowp=o-body*n1*4*(1-dors);cav=np.clip(-lowp/3.2,0,1)+.38*body*sm(ang,1.12,1.6)*(1+.25*n1)+.55*body*crease+np.where(isarm,np.clip(-rid/3.2,0,.6),0)
    cav+=.45*head*np.exp(-((V[:,1]-600)/9)**2)*(V[:,2]>-135)+.5*np.exp(-((u-228)/9)**2)*(1-head)*(~isarm)
    gum=np.exp(-((np.sqrt(((V[:,0]-578)/26)**2+((V[:,1]-606)/21)**2)-1.05)/.13)**2)*(V[:,2]<-125)
    return V+N*o[:,None],np.clip(cav,0,1),np.clip(gum,0,1)
def teeth(b):
    rng=np.random.default_rng(4);c=np.array([578,605,0.])
    for i in range(19):
        t=-1+2*i/18;x=578+t*22;yb=590.5+3.2*t*t;z=-154+13*t*t;x+=rng.uniform(-.7,.7);ln=rng.uniform(5.5,11)*(1-.2*abs(t))
        b.tube([(x,yb-3,z+2),(x-t*.6,yb+ln*.55,z-1.6),(x-t*1.6,yb+ln,z-.2)],[1.0,.8,.1],'tooth','Head',5,1)
    for row,(n,rx,ry,l0) in enumerate(((23,26,25,8.5),(19,23.5,19.5,7))):
        for i in range(n):
            a=math.radians(12+156*i/(n-1));x=578+rx*math.cos(a);y=609+ry*math.sin(a)+2;z=-138-24*math.sin(a)+row*4;ln=l0*rng.uniform(.6,1.25)
            b.tube([(x,y+3,z+2),(x-math.cos(a)*1.2,y-ln*.45,z-2.5),(x-math.cos(a)*2.5,y-ln,z-2.5)],[1.05,.8,.1],'tooth','Jaw',5,1)
def hairs(b,V,N,bone_of):
    rng=np.random.default_rng(11);d=V-C0;u=d@A/K;v=d@L;w=d@D;ang=np.arctan2(v,w)
    for i in range(150):
        U0=rng.uniform(-22,205);a0=rng.choice([-1,1])*rng.uniform(.25,1.25) if i%4 else rng.uniform(-.5,.5)
        j=np.argmin(((u-U0)/1.)**2+((ang-a0)*70)**2);p,n=V[j],N[j]
        ln=rng.uniform(40,82);dr=nrm(n*.8-A*rng.uniform(.2,.75)+L*np.sign(a0)*.4+rng.normal(0,.13,3));bend=rng.normal(0,.10,3)-D*.05
        b.tube([p-n*2,p+dr*ln*.35,p+dr*ln*.7+bend*ln*.4,p+dr*ln+bend*ln],[.46,.38,.28,.08],'hair',bone_of(V[j]),3,1)
