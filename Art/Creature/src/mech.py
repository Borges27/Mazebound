import numpy as np, math
from lib import *
EZ=np.array([0,0,1.])
def joint(b,c,r,bone,h=None,seg=16,ax=(0,0,-1.),bolt='metal'):
    """round hinge seen end-on: stepped rim, recess and domed bolt on both faces"""
    h=h or r*.8;P=[(r*.3,h*.86),(r*.42,h*.8),(r*.5,h*.62),(r*.68,h*.62),(r*.76,h),(r*.95,h),(r,h*.82)]
    b.lathe(c,ax,[(.1,-h*.86)]+[(q,-z) for q,z in P]+[(q,z) for q,z in P[::-1]]+[(.1,h*.9)],bolt,bone,seg)
def bundle(b,S,curve,n,spread,bone,r=1.5,mat='cable',seed=0,nz=0.):
    rng=np.random.default_rng(seed)
    for i in range(n):
        f=(i/(max(n-1,1))-.5)*2;pts=[]
        for j,(x,y) in enumerate(curve):
            e=0 if j in(0,len(curve)-1) else 1
            pts.append(S(x+f*spread*e*.6+rng.normal(0,.8)*e,y+f*spread*e*.4,nz+f*spread*.8*(.4+.6*e)+rng.normal(0,.8)))
        b.tube(pts,r*rng.uniform(.75,1.2),mat,bone,5,3)
def armor(b,S,secs,mat,bone,c=.35): b.loft([S.sec(*q[:4],c,*(q[4:5])) for q in secs],mat,bone)
def slots(b,S,t0,n,dt,a0,a1,nh,bone,mat='dark',w=.9,slant=0.):
    for i in range(n):
        for sg in(1,-1):
            c=S.loc(t0+i*dt,(a0+a1)/2,sg*nh);b.box(c,(S.a*w)*S.k,S.s*(a1-a0)/2*S.k+S.a*slant*S.k,S.n*.9*S.k,mat,bone)
def claw(b,S,pts,ws,nd,mat,bone):
    """curved blade; pts template px, ws half width; sharpened (diamond) section"""
    P=np.array([S(x,y) for x,y in pts]);P=catmull(P,3);m=len(P);T,N,Q=frames(P,S.n);w=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(ws)),ws)*S.k
    b.loft([p+q*a*k+n*c*k*nd for p,n,q,k in zip(P,N,Q,w) for _ in(0,) for a,c in()] if 0 else [[p+q*a*k+n*c*k*nd for a,c in((1,0),(.45,.8),(-.55,.8),(-1,0),(-.55,-.8),(.45,-.8))] for p,n,q,k in zip(P,N,Q,w)],mat,bone)
def L3(a,b): return np.linalg.norm(np.asarray(a,float)-np.asarray(b,float))

# ---------- big rear legs (A) ----------
TA=[(402,488),(235,303),(187,584),(92,724),(18,795)]
A_L=[(402,488,108),(235,303,55),(187,584,15),(92,724,-22),(18,795,floor_z(18,795))]
A_R=[(680,503,176),(866,341,205),(884,594,222),(973,711,228),(1002,769,floor_z(1002,769))]
def legA(b,P,side,pre,mount,cable):
    g=[Seg(TA[i],TA[i+1],P[i],P[i+1],side,L3(P[i],P[i+1])/L3(A_L[i],A_L[i+1]) if i!=3 else (1 if side>0 else .62)) for i in range(4)]
    n=[pre+'Thigh',pre+'Shin',pre+'Ankle',pre+'Foot'];up=1 if g[0].s[1]<0 else -1
    T,S,K,C=g;z=np.array(P[0],float)
    # hip axle: ribbed shaft from body socket to hub
    m=np.array(mount,float);d=z-m;prof=[]
    for i in range(9):prof+=[(11 if i%2 else 9,np.linalg.norm(d)*i/8)]
    b.lathe(m,d,prof,'dark','Spine',12);joint(b,z,17.5,n[0],19,24)
    e=lambda lo,hi:(lo,hi) if up>0 else(-hi,-lo)
    armor(b,T,[(.09,*e(-15,15),11),(.5,*e(-13,9),9),(.95,*e(-6,6),7)],'dark',n[0])
    armor(b,T,[(.085,*e(-7,29),20),(.11,*e(-10,31),22),(.36,*e(-9,28),20),(.55,*e(-7,22),16),(.74,*e(-6,14),11.5),(.80,*e(-6,14),11),(.83,*e(-5,11),9.5),(.94,*e(-5,9),8)],'metal',n[0],.62)
    armor(b,T,[(.07,*e(22,33),15),(.12,*e(24,34),15)],'dark',n[0])
    slots(b,T,.28,3,.025,*e(-3,8),19.4,n[0])
    # hydraulics below the thigh
    low=lambda t,a,nn:T.loc(t,-up*a,nn)
    for sg in(1,-1):
        b.tube([low(.02,17,sg*9),low(.55,16,sg*7)],2.9,'metal',n[0],8,1);b.tube([low(.5,16,sg*7),low(.93,9,sg*5)],1.5,'dark',n[0],6,1);b.lathe(low(.0,17,sg*9),T.a,[(4,-4),(4.4,0),(4,6)],'metal',n[0],8)
    b.tube([low(.45,17,3),low(.6,22,4),low(.8,19,3),low(.95,9,2)],1.2,'cable',n[0],5,3);b.tube([low(.4,18,-3),low(.62,25,-2),low(.82,20,0),low(.96,8,0)],1.2,'cable',n[0],5,3)
    # knee block + bearing
    k=S
    b.loft([[k(x,y,s*q) for x,y in((252,300),(240,289),(222,287),(205,296),(204,312),(216,330),(236,328),(250,318))] for s,q in((1,9),(-1,9))],'metal',n[1])
    joint(b,P[1],12.5,n[0],14,20)
    b.loft([[k(x,y,s*q) for x,y in((226,291),(203,300),(191,312),(186,335),(196,345),(212,333),(224,318))] for s,q in((1,7.5),(-1,7.5))],'dark',n[1])
    b.tube([k(214,298,5),k(188,313,5)],[3,2.4],'metal',n[1],8,1)
    # faceted elbow shell with rivet
    shell=[(197,312),(181,341),(184,369),(200,396),(210,385),(214,365),(212,339)]
    cx=np.mean(shell,0)
    b.loft([[k(*(cx+(np.array(q)-cx)*f),h) for q in shell] for f,h in((.55,-15),(.98,-9),(1,0),(.98,9),(.55,15))],'metal',n[1])
    for sg in(1,-1):b.lathe(k(205,355,sg*12.5),k.n*sg,[(3.4,-2),(3.2,1.5),(1.8,3),(.2,3.4)],'metal',n[1],8)
    # ribbed block, sleeve, perforated beam
    b.loft([[k(x,y,h) for x,y in((213,366),(226,396),(230,410),(214,425),(198,424),(197,396),(209,386))] for h in(-10,10)],'metal',n[1])
    for i in range(6):
        x,y=212+i*2.1,378+i*6.4
        for sg in(1,-1):b.box(k(x+1,y,sg*10.3),k.k*(k.s*0+k.a*1.1),(k(x+7,y-7,0)-k(x-6,y+6,0))/2,k.n*1.1*k.k,'dark',n[1])
    t=lambda x,y:((np.array([x,y])-k.T0)@k.at)/k.Lt;q=lambda x,y:(np.array([x,y])-k.T0)@k.st
    def sec(y,x0,x1,h,c=.3):
        a,c0=q(x0,y),q(x1,y);return k.sec(t((x0+x1)/2,y),min(a,c0),max(a,c0),h,c)
    b.loft([sec(422,197,226,10),sec(430,196,227,11.5),sec(468,191,224,11),sec(472,192,221,9)],'metal',n[1])
    b.loft([sec(468,192,212,7),sec(520,184,206,6.5),sec(560,178,196,6),sec(584,178,194,6)],'metal',n[1])
    b.loft([sec(465,205,225,7),sec(520,200,221,6),sec(556,192,204,4)],'dark',n[1])
    for i in range(11):
        y=478+i*8.2;x=np.interp(y,[470,570],[199,187])
        for sg in(1,-1):b.box(k(x,y,sg*6.6),k.s*2*k.k,k.a*2.6*k.k,k.n*.8*k.k,'dark',n[1])
    bundle(b,k,[(224,440),(227,485),(217,530),(198,560)],5,6,n[1],1.5,seed=1)
    b.tube([k(204,548,3),k(214,578,4),k(206,598,3),k(192,600,2)],.95,'cable',n[1],5,4);b.tube([k(200,552,-3),k(207,585,-4),k(208,612,0),k(196,618,2),k(188,602,3)],.95,'cable',n[1],5,4)
    # signal rod unit on the outside
    b.lathe(k(169,340,0),k(169,390,0)-k(169,340,0),[(6,0),(9,1),(9,5),(7.8,6),(7.8,8),(9,9),(9.6,24),(8.6,33),(5,40),(4,44),(4.6,46),(4.6,50),(2.5,53)],'metal',n[1],12)
    b.tube([k(171,390,0),k(174,460,0),k(177,528,0)],[2.6,2.9,2.0],'dark',n[1],7,2);b.lathe(k(177,527,0),k.a,[(2.4,0),(3.8,1),(3.8,8),(2,9)],'metal',n[1],8)
    b.tube([k(177,532,0),k(184,536,0)],1.8,'metal',n[1],6,1);b.tube([k(178,350,0),k(186,346,0)],3.2,'metal',n[1],6,1);b.tube([k(178,368,0),k(185,366,0)],2.4,'metal',n[1],6,1)
    b.loft([[k(x,y,h) for x,y in((136,327),(148,320),(160,325),(164,341),(158,348),(146,341))] for h in(-4,4)],'metal',n[1])
    joint(b,k(153,328,0),7,n[1],6.5,14);b.tube([k(143,325,0),k(127,306,0)],1.3,'metal',n[1],6,1)
    d=k(107,286,0)-k(128,308,0);c=(k(107,286,0)+k(128,308,0))/2;b.box(c,k.n*2*k.k,nrm(np.cross(d,k.n))*3*k.k,d/2,'dark',n[1]);b.box(k(110,287,2),k.n*3.2,nrm(np.cross(d,k.n))*4.4,nrm(d)*2.2,'metal',n[1]);b.box(k(119,299,2),k.n*2.6,nrm(np.cross(d,k.n))*3.6,nrm(d)*3.5,'metal',n[1])
    b.tube([k(160,327,2),k(188,313,4)],.8,'cable',n[1],5,1)
    # ankle + slim armoured shank
    joint(b,P[2],11,n[1],10,18)
    k=K;t=lambda x,y:((np.array([x,y])-k.T0)@k.at)/k.Lt
    sg=1 if (np.array([1.,0])@k.st)<0 else -1   # outer (upper-left) side
    e=lambda lo,hi:(lo,hi) if sg>0 else(-hi,-lo)
    armor(b,k,[(.03,*e(-7,9),6),(.10,*e(-9,12),8.5),(.30,*e(-8,12.5),9),(.60,*e(-3,10.5),7.5),(.90,*e(-3,8),5.5),(.97,*e(-4,6),5)],'metal',n[2],.5)
    armor(b,k,[(.05,*e(-10,2),5),(.4,*e(-14,2),6),(.7,*e(-11,1),5),(.96,*e(-6,1),4)],'dark',n[2])
    slots(b,k,.13,4,.032,*e(-6,5),8.8,n[2],slant=1.5)
    pt=lambda tt,a,nn=0:k.loc(tt,-sg*a,nn)
    for i in range(5):
        o=i-2;b.tube([pt(.12+.03*i,6,o*2),pt(.4,17+i%3*2,o*2.6),pt(.68,15+i%2*3,o*2.4),pt(.95,5,o*1.6)],1.35,'cable',n[2],5,3)
    b.tube([pt(.1,8),pt(.28,24,2),pt(.5,28,2),pt(.62,16,1)],.9,'cable',n[2],5,4);b.tube([pt(.92,8),pt(1.0,20,2),pt(1.08,16,2),pt(1.04,6,1)],.8,'cable',n[2],5,4)
    joint(b,P[3],10,n[2],9,18)
    # half gear under the last joint
    for i in range(9):
        a=math.pi*(i/8)*.8+.1;v=math.cos(a)*k.a-math.sin(a)*k.s*sg;c=np.array(P[3])+v*11.5;b.box(c,nrm(np.cross(v,k.n))*1.3,k.n*4,v*3,'dark',n[2],.6)
    # scythe foot
    k=C;b.tube([k(92,724),k(76,733)],[5,4.2],'metal',n[3],8,1)
    fk=1.
    claw(b,k,[(80,731),(66,732),(48,744),(32,763),(22,782),(18,795)],[6.5,11,10,7.5,4.5,.5],.62,'metal',n[3])
    claw(b,k,[(76,738),(60,745),(46,757),(35,770)],[4,6.5,5,1],.95,'dark',n[3])
    # hanging loop between thigh and shin
    c=np.array(cable,float);h=len(c)//2;b.tube(c[:h+1],2.9,'cable',n[1],7,4);b.tube(c[h:],2.9,'cable',n[0],7,4)
    for p,bn in((c[0],n[1]),(c[-1],n[0])):b.lathe(p,EZ,[(3,-3.6),(4.2,-3),(4.2,3),(3,3.6)],'dark',bn,8)

# ---------- front raptorial legs (B) ----------
TB=[(457,515),(424,522),(431,643),(365,571),(293,714),(228,757),(196,812)]
B_L=[(457,515,40),(424,522,10),(431,643,-40),(365,571,-110),(293,714,-165),(228,757,-195),(196,812,floor_z(196,812))]
B_R=[(660,531,88),(700,528,75),(692,655,58),(819,576,30),(904,706,5),(983,741,-10),(1031,794,floor_z(1031,794))]
def legB(b,P,side,pre):
    g=[Seg(TB[i],TB[i+1],P[i],P[i+1],side) for i in range(6)];n=[pre+'Shoulder',pre+'Upper',pre+'Fore',pre+'Shin',pre+'Foot',pre+'Claw'];n[0]=n[1]
    b.lathe(P[0],np.array(P[1],float)-P[0],[(8,-6),(10,-3),(10,3),(7,5),(7,8),(10,10),(10.5,16),(8,18),(8,22),(11,24),(11,34),(8,40)],'metal',n[1],14)
    k=g[1];ou=1 if (np.array([-1.,0])@k.st)>0 else -1;e=lambda lo,hi:(lo,hi) if ou>0 else(-hi,-lo)
    # pale outer shell, dark core and hoses inside
    armor(b,k,[(-.11,*e(-9,4),6),(-.06,*e(-13,14),13),(.03,*e(-13,21),16),(.13,*e(-10,23),16.5),(.2,*e(-2,22.5),15),(.45,*e(0,17),12),(.75,*e(0,11),8.5),(.93,*e(0,7),6)],'pale',n[1],.6)
    for tt in(.045,.10,.15):armor(b,k,[(tt,*e(-12,24.5-tt*8),17.4),(tt+.022,*e(-12,24.5-tt*8),17.4)],'metal',n[1],.6)
    armor(b,k,[(0,*e(-14,4),9),(.5,*e(-14,3),7),(.97,*e(-9,3),6)],'dark',n[1]);joint(b,k.loc(.08,-ou*7,0),9,n[1],15,14,k.n)
    for i in range(6):
        o=i-2.5;b.tube([k.loc(.1,-ou*(9+i%2*3),o*3),k.loc(.45,-ou*(14+i%3*2.2),o*3.3),k.loc(.75,-ou*(12+i%2*2),o*2.6),k.loc(.98,-ou*4,o*1.8)],1.5,'cable',n[1],5,3)
    armor(b,k,[(.12,*e(-20,-15),4),(.5,*e(-19,-15),3.4),(.9,*e(-12,-8),3)],'metal',n[1])
    joint(b,P[2],9.5,n[1],10,16)
    # forearm
    k=g[2];ou=1 if k.s[1]<0 else -1;e=lambda lo,hi:(lo,hi) if ou>0 else(-hi,-lo);tp=1.0
    armor(b,k,[(.04,*e(-5,9),7),(.12,*e(-6,12),9),(.6,*e(-5,12.5),9.5),(.9,*e(-5,10),8),(1.0,*e(-4,8),7)],'metal',n[2],.55)
    armor(b,k,[(.05,*e(-10,0),6),(.5,*e(-12,0),6.5),(.95,*e(-8,0),5)],'dark',n[2]);slots(b,k,.16,4,.045,*e(-5,7),9.4,n[2],slant=1.6,w=1.2)
    for i in range(5):
        o=i-2;b.tube([k.loc(.14,-ou*7,o*2.2),k.loc(.4,-ou*(15+i%3*2),o*2.6),k.loc(.7,-ou*(14+i%2*2.5),o*2.4),k.loc(.98,-ou*6,o*1.8)],1.3,'cable',n[2],5,3)
    for q in(0,1):b.tube([k.loc(.1+.12*q,-ou*9,3-5*q),k.loc(.2+.1*q,-ou*(23-4*q),4-5*q),k.loc(.36+.08*q,-ou*(25-5*q),3-4*q),k.loc(.48,-ou*12,2-3*q)],.8,'cable',n[2],5,4)
    b.tube([k.loc(.8,ou*10,2),k.loc(.82,ou*21,3),k.loc(.95,ou*24,3),k.loc(1.1,ou*17,2)],.95,'cable',n[2],5,4)
    joint(b,P[3],12.5,n[2],12,20)
    # shin: big faceted plate, layered back plates
    k=g[3];ou=1 if (np.array([-1.,-.2])@k.st)>0 else -1;e=lambda lo,hi:(lo,hi) if ou>0 else(-hi,-lo)
    armor(b,k,[(-.21,*e(-11,-3),5),(-.17,*e(-12,7),7.5),(-.03,*e(5,13),8.5),(.16,*e(2,11.5),10),(.36,*e(0,12.5),12),(.47,*e(-3,15),13.5),(.88,*e(-6,24),13.5),(.95,*e(-7,23),12),(1.0,*e(-5,11),8)],'pale',n[3],.55)
    armor(b,k,[(.02,*e(-6,9),8),(.4,*e(-14,6),9),(.75,*e(-17,0),8.5),(.95,*e(-12,2),7)],'dark',n[3])
    for i in range(5):t0=.42+i*.1;armor(b,k,[(t0,*e(-17.5+i*.5,-3),10.2-i*.25),(t0+.085,*e(-17+i*.5,-3),9.9-i*.25)],'metal',n[3],.3)
    b.tube([k.loc(.04,-ou*9,6),k.loc(.2,-ou*18,7),k.loc(.38,-ou*22,6),k.loc(.46,-ou*16,7),k.loc(.47,-ou*2,11.5)],2.4,'metal',n[3],7,3)
    armor(b,k,[(.32,*e(-26,-19),5),(.6,*e(-27,-18),5.5),(.9,*e(-20,-13),4)],'metal',n[3])
    for i in range(4):
        o=i-1.5;b.tube([k.loc(.05,-ou*8,o*3),k.loc(.3,-ou*(17+i%2*3),o*3),k.loc(.6,-ou*(19+i%2*3),o*3),k.loc(.97,-ou*8,o*2)],1.4,'cable',n[3],5,3)
    b.tube([k.loc(.03,-ou*8,5),k.loc(.22,-ou*32,5),k.loc(.42,-ou*36,4),k.loc(.55,-ou*20,3)],1,'cable',n[3],5,4)
    joint(b,P[4],7.5,n[3],9.5,14);b.tube([k.loc(1.0,-ou*7,2),k.loc(1.13,-ou*13,2)],[2.4,1.2],'dark',n[3],6,1)
    # foot segment and scythe
    k=g[4];ou=1 if k.s[1]<0 else -1;e=lambda lo,hi:(lo,hi) if ou>0 else(-hi,-lo)
    armor(b,k,[(.0,*e(1,8),6),(.12,*e(0,11),8),(.55,*e(0,11.5),8),(.95,*e(0,8),6)],'pale',n[4],.55);armor(b,k,[(.05,*e(-7,2),6),(.5,*e(-10,2),7),(.9,*e(-7,2),5.5)],'dark',n[4],.4)
    b.tube([k.loc(.55,-ou*8,4),k.loc(1.02,-ou*6,3)],2.4,'metal',n[4],7,1);joint(b,P[5],6,n[4],7.5,12)
    k=g[5]
    if side>0:cl=[(231,754),(219,763),(207,778),(200,796),(196,812)]
    else:cl=[(231,754),(219,763),(207,778),(200,796),(196,812)]
    claw(b,k,cl,[8,10.5,9,5.5,.5],.6,'pale',n[5]);claw(b,k,[(232,760),(222,770),(213,783),(207,795)],[5,7,5,1],.95,'dark',n[5])

# ---------- hidden middle legs (C) ----------
TC=[(420,500),(324,502),(332,600),(313,718),(315,786)]
C_L=[(420,500,235),(324,502,195),(332,600,130),(313,718,82),(315,786,floor_z(315,786))]
C_R=[(668,535,275),(712,538,345),(704,640,310),(716,716,275),(724,769,floor_z(724,769))]
def legC(b,P,side,pre,mount):
    g=[Seg(TC[i],TC[i+1],P[i],P[i+1],side) for i in range(4)];n=[pre+'Hip',pre+'Thigh',pre+'Shin',pre+'Foot'];m=np.array(mount,float);d=np.array(P[0],float)-m
    b.lathe(m,d,[(10 if i%2 else 8,np.linalg.norm(d)*i/7) for i in range(8)],'dark',n[0],10);joint(b,P[0],10,n[0],10,14)
    k=g[0];armor(b,k,[(0,-6,6,6),(.5,-6,6,5.5),(.95,-5,5,5)],'metal',n[0]);b.tube([k.loc(0,9,4),k.loc(.95,8,3)],1.8,'cable',n[0],6,1)
    joint(b,P[1],10.5,n[0],10,16)
    k=g[1];ou=1 if (np.array([-1.,0])@k.st)>0 else -1;q=lambda t,a,h=0:k.loc(t,ou*a,h)
    armor(b,k,[(.02,-6,6,6),(.5,-6,6,6),(.98,-5,5,5)],'dark',n[1]);b.tube([q(.02,-14),q(.95,-9)],2.6,'metal',n[1],7,1);b.tube([q(-.02,-22,2),q(.4,-26,2),q(.9,-10,2)],1.3,'cable',n[1],5,3)
    # wedge bracket and stabiliser rods
    w=[(248,503),(283,516),(297,526),(315,561),(307,562),(283,530)]
    b.loft([[k(x,y,h) for x,y in w] for h in(-3,3)],'dark',n[1]);b.tube([k(310,560),k(314,602)],2,'dark',n[1],6,1)
    for y in(533,546):b.tube([k(300,y),k(328,y-1)],2.2,'dark',n[1],6,1)
    joint(b,P[2],9.5,n[1],9,16)
    k=g[2];q=lambda t,a,h=0:k.loc(t,ou*a,h)
    armor(b,k,[(.03,-7,7,6),(.2,-10,10,8.5),(.6,-9,9,8),(.95,-5,6,5)],'metal',n[2],.5)
    for i in range(4):b.tube([q(.08,-6,(i-1.5)*3),q(.4,-14-i%2*3,(i-1.5)*3),q(.7,-12-i%2*2,(i-1.5)*3),q(.95,-4,(i-1.5)*2)],1.3,'cable',n[2],5,3)
    slots(b,k,.25,4,.05,-6,6,8.5,n[2]);b.tube([q(.4,-8),q(.55,-20,2),q(.72,-18,2),q(.8,-7)],.9,'cable',n[2],5,4)
    joint(b,P[3],6.5,n[2],7,14)
    k=g[3];q=lambda x,y:(x,y);claw(b,k,[(313,716),(307,732),(306,750),(311,770),(315,786)],[5.5,8.5,8,5,.5],.7,'metal',n[3])

# ---------- tail ----------
TAIL=np.array([(516,402,330),(496,392,410),(485,357,480),(490,320,535),(503,280,580),(520,243,610),(543,200,622),(574,160,612),(609,120,580),(654,83,515),(700,59,435),(743,52,350),(771,61,275),(785,84,215),(782,110,175),(771,135,148),(757,158,130),(740,180,118)],float)
TR=np.array([40,38,37,38,38,38,37,36,35,33,30,27,24,22,20,18,18,17])
def tail(b):
    P=catmull(TAIL,8);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))];Tn,N,Q=frames(P,(0,-1.,0));Rr=np.interp(np.linspace(0,1,len(P)),np.linspace(0,1,18),TR)
    at=lambda x,ar:np.array([np.interp(x,s,ar[:,i]) for i in range(3)])
    # segment lengths follow the picture: squat at the root, long in the middle, short again
    ln=np.interp(np.linspace(0,1,21),np.linspace(0,1,18),TR);st=np.r_[0,np.cumsum(ln)];st=st/st[-1]*s[-1]*.985;ns=len(ln);cen=[]
    bone=lambda i:f'Tail{min(i//3+1,8)}'
    hexa=np.array([(.70,.80),(1,.10),(.68,-.78),(-.68,-.78),(-1,.10),(-.70,.80)])
    for i in range(ns):
        x0,x1=st[i],st[i+1];ov=(x1-x0)*.12;r0,r1=np.interp(x0,s,Rr),np.interp(x1,s,Rr);rings=[]
        for x,r in((x0,r0*.80),(x0+(x1-x0)*.07,r0*.98),(x1-(x1-x0)*.05,r1*1.08),(x1,r1*.98)):
            p,n,q=at(x,P),nrm(at(x,N)),nrm(at(x,Q));rings.append(np.array([p+r*(a*q+c*n) for a,c in hexa]))
        lo,a,c,hi=rings;ctr=(a.mean(0)+c.mean(0))/2;bn=bone(i)
        b.loft([lo,a],'steel',bn);b.loft([c,hi],'metal',bn);L_=x1-x0
        for f in range(6):
            g=(f+1)%6;quad=np.array([a[f],a[g],c[g],c[f]]);m=quad.mean(0);nn=nrm(np.cross(quad[1]-quad[0],quad[3]-quad[0]));nn=nn if nn@(m-ctr)>0 else -nn
            e1=quad[1]-quad[0];e2=quad[3]-quad[0];iu=min(.14,2.4/np.linalg.norm(e1));iv=min(.14,2.2/np.linalg.norm(e2))
            bi=lambda u,v:(1-u)*(1-v)*quad[0]+u*(1-v)*quad[1]+u*v*quad[2]+(1-u)*v*quad[3]
            inn=np.array([bi(iu,iv),bi(1-iu,iv),bi(1-iu,1-iv),bi(iu,1-iv)]);dp=inn-nn*(3. if f in(5,2) else 4.5)
            b.add(np.vstack([quad,inn,dp]),[[j,(j+1)%4,4+(j+1)%4,4+j] for j in range(4)]+[[4+j,4+(j+1)%4,8+(j+1)%4,8+j] for j in range(4)],'steel',bn);b.add(dp-nn*.02,[[0,1,2,3]],'dark' if f not in(5,2) else 'steel',bn)
            if f in(5,2): # raised ribs + the thorn wedges on the front and back plates
                dn=nn*3.
                for u0,wd in((.30,.10),(.52,.045),(.72,.10)):
                    pc=bi(u0,.5)-dn*.45;b.box(pc,e1*wd,e2*.36,nn*1.9,'steel',bn,.8)
                if f==5 and i<12:
                    for u0 in(.30,.70) if i<6 else(.36,):
                        q0=bi(u0,.16);b.add([q0-e1*.085,q0+e1*.085,q0+e1*.075+nn*6.5,q0-e1*.075+nn*6.5,bi(u0,.80)+nn*1.],[[0,1,2,3],[0,1,4],[1,2,4],[2,3,4],[3,0,4]],'pale',bn)
    core=[[] for _ in range(ns)]
    for i in range(ns):
        xs=np.linspace(st[i],st[i+1],3);b.tube([at(x,P) for x in xs],[np.interp(x,s,Rr)*.62 for x in xs],'dark',bone(i),8,1)
    # hoses spiralling round the tail
    for ph,tw,x0,x1,r in((2.9,2.7,.08,.99,4.8),(5.6,2.0,.45,.97,3.6)):
        xs=np.linspace(x0,x1,79)*s[-1];pp=[]
        for x in xs:
            a=ph+tw*2*np.pi*(x/s[-1]-x0)/(x1-x0)*1.15;rr=np.interp(x,s,Rr)*1.13+1.;pp.append(at(x,P)+rr*(-math.cos(a)*nrm(at(x,Q))+.86*math.sin(a)*nrm(at(x,N))))
        for j in range(0,78,3):
            i=min(np.searchsorted(st,xs[j+1])-1,ns-1);T_=pp[j:j+4];b.tube(T_,[r*(1-.35*j/78)]*2,'hose',bone(max(i,0)),7,1)
    b.tube([(462,316,545),(447,336,510),(440,371,455),(445,400,390),(463,420,320)],5,'cable','Hips',8,4)
    b.tube([(528,300,560),(530,330,510),(530,352,450),(525,375,390)],4,'cable','Hips',8,4)
    # head of the tail: dark core and three jointed grippers
    e=P[-1];t=Tn[-1];b.lathe(e-t*6,t,[(14,0),(15,4),(13.5,9),(14.5,11),(12,17),(7,19),(5,16)],'dark','TailTip',10)
    for i in range(6):
        a=i*math.pi/3;v=math.cos(a)*N[-1]+math.sin(a)*Q[-1];b.box(e+t*5+v*12,nrm(np.cross(v,t))*2.6,t*5,v*2,'metal','TailTip',.7)
    z=e[2]
    for c in([(724,184,z-4),(713,175,z-8),(703,169,z-10),(699,159,z-13),(690,156,z-15),(687,164,z-18)],[(745,196,z-2),(754,203,z-6),(764,207,z-8),(777,209,z-10),(783,217,z-13),(776,221,z-16)],[(731,193,z-6),(719,199,z-14),(709,203,z-20),(701,211,z-27)]):
        b.tube(c,[3.4,2.5,2.9,1.9,1.6,.3],'steel','TailTip',6,1)
        for p in c[1:3]:b.lathe(p,EZ,[(.5,-2.8),(2.6,-2.2),(2.6,2.2),(.5,2.8)],'metal','TailTip',7)
    b.tube([(735,161,z),(703,169,z-10)],.7,'cable','TailTip',4,1);b.tube([(768,180,z+4),(764,207,z-8)],.7,'cable','TailTip',4,1)
