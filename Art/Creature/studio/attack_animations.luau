-- Builds the attacks ("Sting", "Swipe", "Slam") the wall moves ("Climb", "Corner", "Leap", "Pounce") and "Idle" in ServerStorage.RBX_ANIMSAVES.Creature. Run in Studio, in edit mode.
local m=workspace.Creature local rp=m.RootPart local V=Vector3.new local rot=CFrame.fromAxisAngle local rad=math.rad
-- invisible part that follows the claw; the player is welded to it.
-- "Garra" (claw) must keep its name: the published animation finds the part by it
local g=m:FindFirstChild("Garra") or Instance.new("Part") g.Name="Garra" g.Size=V(.4,.4,.4) g.Transparency=1 g.CanCollide=false g.CanQuery=false g.CanTouch=false g.Massless=true g.Anchored=false g.CFrame=rp.CFrame g.Parent=m
local j=g:FindFirstChildOfClass("Motor6D") or Instance.new("Motor6D") j.Name="Garra" j.Part0=rp j.Part1=g j.Parent=g
local bones,rest,head,par={}, {}, {}, {}
for _,b in rp:GetDescendants() do if b:IsA("Bone") then local c=rp.CFrame:ToObjectSpace(b.WorldCFrame) bones[b.Name]=b rest[b.Name]=c.Rotation head[b.Name]=c.Position par[b.Name]=b.Parent.Name end end
local tail={} for n,l in {RearR_Foot=2.4899,RearL_Foot=2.5801,FrontR_Claw=1.4185,FrontL_Claw=1.7292,MidR_Foot=1.7478,MidL_Foot=1.5625} do tail[n]=head[n]+rest[n]*V(0,l,0) end
local GRIP=1.3
local TAIL={"Tail1","Tail2","Tail3","Tail4","Tail5","Tail6","Tail7","TailTip"}
local restDir=rest.TailTip.UpVector local restG=head.TailTip+restDir*GRIP
local HINGE=V(math.sin(rad(14)),0,math.cos(rad(14)))
local LEGS={} for _,sd in {"R","L"} do for k,ns in {Rear={"Thigh","Shin","Ankle","Foot"},Front={"Upper","Fore","Shin","Foot","Claw"},Mid={"Hip","Thigh","Shin","Foot"}} do local c={} for i,n in ns do c[i]=k..sd.."_"..n end table.insert(LEGS,c) end end
-- solves J*W*Jt x = e by Gaussian elimination
local function gauss(A,b) local n=#b for i=1,n do local p=i for r=i+1,n do if math.abs(A[r][i])>math.abs(A[p][i]) then p=r end end A[i],A[p]=A[p],A[i] b[i],b[p]=b[p],b[i]
  for r=i+1,n do local f=A[r][i]/A[i][i] if f~=0 then for c=i,n do A[r][c]-=f*A[i][c] end b[r]-=f*b[i] end end end
 local x={} for i=n,1,-1 do local s=b[i] for c=i+1,n do s-=A[i][c]*x[c] end x[i]=s/A[i][i] end return x end
-- dofs: {bone index, axis, weight}; stays near the modelled pose
local function solve(ch,dofs,G0,P0,ends,targets,th,iters,pull,lam)
 local k,n=#ch,#dofs
 local function fk() local G,p=G0,P0 local Q={} for i=1,k do Q[i]=CFrame.identity end for d=1,n do local D=dofs[d] Q[D[1]]*=rot(D[2],th[d]) end
  local C={} for i=1,k do C[i]=p G*=Q[i] if i<k then p+=G*(head[ch[i+1]]-head[ch[i]]) end end local o={} for e,v in ends do o[e]=p+G*v end return o,Q end
 for it=1,iters do local pl=it<=iters-6 and pull or 0
  local now=fk() local m3=#ends*3 local J={} for d=1,n do local s=th[d] th[d]=s+2e-3 local a=fk() th[d]=s-2e-3 local b=fk() th[d]=s local col={} for e=1,#ends do local v=(a[e]-b[e])/4e-3 table.insert(col,v.X) table.insert(col,v.Y) table.insert(col,v.Z) end J[d]=col end
  local e={} for q=1,#ends do local v=targets[q]-now[q] if v.Magnitude>2 then v=v.Unit*2 end table.insert(e,v.X) table.insert(e,v.Y) table.insert(e,v.Z) end
  for d=1,n do for r=1,m3 do e[r]+=J[d][r]*th[d]*pl end end
  local A={} for r=1,m3 do A[r]={} for c=1,m3 do local s=r==c and lam or 0 for d=1,n do s+=J[d][r]*J[d][c]*dofs[d][3] end A[r][c]=s end end
  local x=gauss(A,e) for d=1,n do local s=0 for r=1,m3 do s+=J[d][r]*x[r] end th[d]+=dofs[d][3]*s-pl*th[d] end end
 local now,Q=fk() local err=0 for q=1,#ends do err=math.max(err,(targets[q]-now[q]).Magnitude) end return Q,err,now end
local tdof={} for i=1,8 do table.insert(tdof,{i,V(1,0,0),1}) table.insert(tdof,{i,V(0,1,0),.35}) end
local K,BK,LEN -- keys and length of the attack being built
local ease={io=function(x) return x*x*(3-2*x) end,["in"]=function(x) return x^2.2 end,out=function(x) return 1-(1-x)^2.2 end,lin=function(x) return x end}
local BASE=V(-1,11,8.6)
local function slerp(a,b,x) local d=math.clamp(a:Dot(b),-1,1) local o=math.acos(d) if o<1e-3 then return a:Lerp(b,x).Unit end return (a*math.sin((1-x)*o)+b*math.sin(x*o))/math.sin(o) end
local function rawG(t) t=math.clamp(t,0,LEN) for i=2,#K do if t<=K[i][1] then local a,b=K[i-1],K[i] local x=ease[b[4]]((t-a[1])/(b[1]-a[1])) local u,v=a[2]-BASE,b[2]-BASE return BASE+slerp(u.Unit,v.Unit,x)*(u.Magnitude+(v.Magnitude-u.Magnitude)*x),slerp(a[3].Unit,b[3].Unit,x),(a[5] or 0)+((b[5] or 0)-(a[5] or 0))*x end end end
local function rawB(t) t=math.clamp(t,0,LEN) for i=2,#BK do if t<=BK[i][1] then local a,b=BK[i-1],BK[i] local x=ease.io((t-a[1])/(b[1]-a[1])) local o={} for c=2,8 do o[c-1]=a[c]+(b[c]-a[c])*x end return o end end end
local function smooth(t) local w,F,G,d=0,0,Vector3.zero,Vector3.zero for i=-3,3 do local q=math.exp(-i*i/4.5) local a,b,c=rawG(t+i*.009) w+=q G+=a*q d+=b*q F+=c*q end return G/w,d.Unit,F/w end
local function smoothB(t) local o={0,0,0,0,0,0,0} local w=0 for i=-3,3 do local q=math.exp(-i*i/4.5) w+=q for c,v in rawB(t+i*.018) do o[c]+=v*q end end for c=1,7 do o[c]/=w end return o end
local report={}
-- optional last argument, for clips that do not start and end in the rest pose with planted feet:
--   feet(name,t) = foot target; claw(t), body(t) = replace the keys; loop; priority
--   tail(i,t) = pitch and yaw (degrees) of each tail bone from the rest pose, instead of reaching for a claw target
local function build(name,clawKeys,bodyKeys,marks,opt) opt=opt or {} local free=opt.feet~=nil K,BK=clawKeys,bodyKeys LEN=K[#K][1]
local ks=Instance.new("KeyframeSequence") ks.Name=name ks.Loop=opt.loop==true ks.Priority=opt.priority or Enum.AnimationPriority.Action
local th=table.create(16,0)  local worst,wleg,low,wat,bend=0,0,99,"-",0 local FPS=30 local N=math.floor(LEN*FPS+.5) local prevUp=V(0,1,0) local maxstep=0
for f=opt.loop and -N or 0,N do local t=(f<0 and f+N or f)/FPS local B=opt.body and opt.body(t) or smoothB(t) local s=opt.loop and 0 or math.min(1,t/.15,(LEN-t)/.2) if (f==0 or f==N) and not free then B={0,0,0,0,0,0,0} end
 local q={} local loc=V(0,B[1],B[2]) q.Hips=CFrame.Angles(0,rad(B[4])*.5,0)*CFrame.Angles(rad(B[3])*.6,0,0) q.Spine=CFrame.Angles(rad(B[3])*.25,rad(B[4])*.3,0) q.Chest=CFrame.Angles(rad(B[3])*.15,rad(B[4])*.4,0)
 q.Head=CFrame.Angles(rad(B[5]),0,0) q.Jaw=CFrame.Angles(-rad(B[6]),0,0)
 local tr=math.sin(t*11)*2*s for sd,o in {R=1,L=-1} do q["Arm"..sd.."_Upper"]=CFrame.Angles(rad(B[7]+tr*o),0,0) q["Arm"..sd.."_Fore"]=CFrame.Angles(rad(B[7]*.8-tr*o),0,0) end q.ArmL_Hand=CFrame.Angles(rad(B[7]*.5),0,0)
 local G,P={Root=CFrame.identity},{Root=head.Root} for _,b in {"Hips","Spine","Chest"} do local p=par[b] P[b]=P[p]+G[p]*(head[b]-head[p])+(b=="Hips" and loc or Vector3.zero) G[b]=G[p]*q[b] end
 for _,c in LEGS do local d={{1,V(1,0,0),1},{1,V(0,1,0),1}} for i=1,#c do table.insert(d,{i,HINGE,i==#c and .12 or 1}) end local p=par[c[1]] local n=c[#c]
  local Q,e=solve(c,d,G[p],P[p]+G[p]*(head[c[1]]-head[p]),{tail[n]-head[n]},{free and opt.feet(n,t) or tail[n]},table.create(#d,0),22,.3,1e-3) if f>=0 and e>wleg then wleg=e wat=("%s at %.2f"):format(n,t) end for i,b in c do q[b]=Q[i] end end
 local gp,gd,flat if opt.claw then gp,gd=opt.claw(t) flat=0 else gp,gd,flat=smooth(t) end if opt.tail then local G,p,last=G.Hips,P.Hips,"Hips" for i,b in TAIL do local x,y=opt.tail(i,t) q[b]=CFrame.Angles(rad(x),rad(y),0) p+=G*(head[b]-head[last]) G*=q[b] last=b end gp,gd=p+G*restDir*GRIP,G*restDir
 elseif (f==0 or f==N) and not free then for _,b in TAIL do q[b]=CFrame.identity end gp,gd=restG,restDir else
  local old=table.clone(th) local Q,e=solve(TAIL,tdof,G.Hips,P.Hips+G.Hips*(head.Tail1-head.Hips),{restDir*GRIP,restDir*(GRIP-3)},{gp,gp-gd*3},th,(f<3 or free) and 60 or 26,.06,2e-3) if f>=0 then worst=math.max(worst,e) end
  if f>0 then for d=1,16 do maxstep=math.max(maxstep,math.deg(math.abs(th[d]-old[d]))) end end for i,b in TAIL do q[b]=Q[i] end if f>=0 then local G,a,sum=G.Hips,nil,0 for i,b in TAIL do G*=Q[i] local u=G*(i<#TAIL and (head[TAIL[i+1]]-head[b]).Unit or restDir) if a then sum+=math.deg(math.acos(math.clamp(a:Dot(u),-1,1))) end a=u end bend=math.max(bend,sum) end end
 -- the held body lags behind the acceleration, like a hanging weight
 local a0,a1,a2=gp,gp,gp if not opt.claw and not opt.tail then a0,a2=smooth(t-.05),smooth(t+.05) end local acc=(a2-a1*2+a0)/.0025 if acc.Magnitude>260 then acc=acc.Unit*260 end local up=prevUp:Lerp((V(0,170,0)+acc).Unit,.35).Unit prevUp=up
 up=up:Lerp(V(0,0,-1),flat).Unit local ref=V(0,0,-1):Lerp(V(0,-1,0),flat) local z=(ref-up*up:Dot(ref)).Unit local gc=CFrame.fromMatrix(gp,up:Cross(z),up,z) low=math.min(low,gp.Y)
 if f<0 then continue end -- loops run once before recording, so the ends match
 local kf=Instance.new("Keyframe") kf.Time=f/FPS
 local function pose(b,parent) local p=Instance.new("Pose") p.Name=b.Name local r=rest[b.Name] if q[b.Name] then p.CFrame=r:Inverse()*q[b.Name]*r+((b.Name=="Hips") and r:Inverse()*loc or Vector3.zero) end for _,c in b:GetChildren() do if c:IsA("Bone") then pose(c,p) end end p.Parent=parent end
 local top=Instance.new("Pose") top.Name="RootPart" top.Weight=0 pose(bones.Root,top) local gpz=Instance.new("Pose") gpz.Name="Garra" gpz.CFrame=gc gpz.Parent=top top.Parent=kf kf.Parent=ks if f%3==0 then task.wait() end end
local fo=game.ServerStorage.RBX_ANIMSAVES.Creature local old=fo:FindFirstChild(name) if old then old:Destroy() end for k,v in marks do ks:SetAttribute(k,v) end ks.Parent=fo
if not m.Animations:FindFirstChild(name) then local a=Instance.new("Animation") a.Name=name a.Parent=m.Animations end
table.insert(report,("%s: tail error %.3f legs %.4f (%s) max step %.0f deg/frame claw min Y %.1f tail bend %.0f deg"):format(name,worst,wleg,wat,maxstep,low,bend)) end
-- claw keys: time, position, stinger direction, easing on arrival, body flat (0-1)
-- body keys: time, y, z (backwards), pitch, yaw, head, jaw, arms
-- Sting: grabs, lifts, stings and throws
build("Sting",{{0,restG,restDir,"io"},{.42,V(-1,27,6),V(0,-.3,-.95),"out"},{.59,V(0,3.2,-10),V(0,-.6,-.8),"in"},{.74,V(0,2.8,-10.4),V(0,-.6,-.8),"out"},{1.25,V(0,13.5,-12.5),V(0,-.35,-.94),"io"},{1.6,V(.3,13.9,-12),V(0,-.35,-.94),"io"},{1.67,V(.2,13.3,-13.5),V(0,-.35,-.94),"in"},{1.8,V(.1,13.7,-12.3),V(0,-.35,-.94),"io"},{1.9,V(.1,13.4,-12.9),V(0,-.35,-.94),"in"},{2.1,V(0,13.6,-12.2),V(0,-.35,-.94),"io"},{2.42,V(-3,25,3),V(0,.3,-.95),"io"},{2.62,V(0,17,-15),V(0,-.1,-1),"in"},{2.8,V(1,6.5,-16),V(0,-.7,-.7),"out"},{3.1,V(-1,12.5,-9),V(.2,-.7,-.6),"io"},{3.7,restG,restDir,"io"}},
{{0,0,0,0,0,0,0,0},{.42,-.5,1.4,5,0,6,4,-14},{.6,-.4,-1.6,-4,0,14,16,25},{.75,-.5,-1.3,-5,0,10,12,22},{1.25,.2,.3,9,0,12,5,8},{1.6,.1,.4,8,0,14,10,10},{1.68,0,-.6,5,0,10,20,26},{1.82,.1,.2,8,0,13,14,18},{2.1,.1,.3,8,0,12,8,12},{2.42,-.3,1.6,10,9,6,4,-10},{2.62,-.2,-1.8,-3,-6,10,18,28},{2.82,-.4,-1.5,-6,-8,8,14,20},{3.15,-.1,-.3,1,-2,2,4,4},{3.7,0,0,0,0,0,0,0}},{Grab=.6,Sting=1.667,Throw=2.6})
-- Swipe: the tail winds up out to the side, then sweeps across the front at chest height
build("Swipe",{{0,restG,restDir,"io"},{.5,V(14,20,5),V(.5,-.3,-.8),"out"},{.74,V(11,4.5,-9),V(-.5,-.4,-.75),"in"},{.81,V(0,3.4,-11.5),V(-.8,-.2,-.5),"lin"},{.88,V(-11,4.5,-9),V(-.8,-.1,.1),"lin"},{1.3,V(-16,13,1),V(-.6,.1,.4),"out"},{2.1,restG,restDir,"io"}},
{{0,0,0,0,0,0,0,0},{.5,-.4,1,3,-12,4,6,-12},{.74,-.6,-.6,-3,-4,12,16,22},{.9,-.5,-.6,-3,12,10,16,20},{1.3,-.3,0,0,14,4,6,6},{2.1,0,0,0,0,0,0,0}},{Hit=.81})
-- Slam: rears up with the tail straight above it, grabs, lifts high and beats the body on the ground twice
build("Slam",{{0,restG,restDir,"io"},{.5,V(0,32,5),V(0,.8,-.6),"out"},{.7,V(0,3.2,-10),V(0,-.6,-.8),"in"},{.85,V(0,2.9,-10.4),V(0,-.6,-.8),"out"},{1.4,V(0,27,-6),V(0,.1,-1),"io"},{1.55,V(0,27.8,-5),V(0,.15,-1),"io"},{1.75,V(0,1.2,-14),V(0,-.8,-.6),"in",1},{1.9,V(0,1.2,-14),V(0,-.8,-.6),"io",1},{2.35,V(2,23,-9),V(.1,0,-1),"io",.35},{2.45,V(2,23.6,-8.5),V(.1,0,-1),"io",.35},{2.63,V(-1,1.2,-13.5),V(-.1,-.8,-.6),"in",1},{2.85,V(-1,1.6,-13.4),V(-.1,-.8,-.6),"io",1},{3.6,restG,restDir,"io"}},
{{0,0,0,0,0,0,0,0},{.5,.5,1.8,12,0,4,14,30},{.7,-.4,-1.6,-4,0,14,16,25},{.85,-.5,-1.3,-5,0,10,12,22},{1.5,.4,1,12,0,2,14,16},{1.75,-.8,-1.4,-8,0,16,22,28},{1.95,-.6,-1.1,-6,0,14,10,20},{2.4,.3,.8,10,-4,4,10,14},{2.63,-.8,-1.4,-8,2,16,22,28},{2.9,-.5,-1,-5,2,16,12,18},{3.6,0,0,0,0,0,0,0}},{Grab=.7,Slam=1.75,SecondSlam=2.63})
-- WALL MOVES. Tripod gait: front and rear legs of one side move with the middle leg of the other
local GROUP={RearR_Foot=0,FrontR_Claw=0,MidL_Foot=0,RearL_Foot=.5,FrontL_Claw=.5,MidR_Foot=.5}
local function sm(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
local TAU=2*math.pi
local NARROW=V(.88,1,1)
local CARRY,CARRYDIR=V(-2,23,-2),V(0,-.3,-1) -- tail arched over the back, clear of the floor behind it
-- Climb: body close to the wall, tail arched over it. 12 studs/s
local CT,CV,DUTY=.8,12,.6
build("Climb",{{0,CARRY,CARRYDIR,"io"},{CT,CARRY,CARRYDIR,"io"}},nil,{Speed=CV},{loop=true,priority=Enum.AnimationPriority.Movement,
 claw=function(t) local a=TAU*t/CT return CARRY+V(2.5*math.sin(a),.6*math.sin(2*a),0),V(.12*math.cos(a),-.3,-1).Unit end,
 body=function(t) local a=TAU*t/CT return {-2.6+.25*math.cos(2*a),0,8,3*math.sin(a),4+3*math.sin(2*a),4+3*math.sin(a),6*math.sin(a+1)} end,
 feet=function(n,t) local p=(t/CT+GROUP[n])%1 local reach=CV*CT*DUTY/2 local z,y
  if p<DUTY then z=-reach+2*reach*p/DUTY y=0 else local x=(p-DUTY)/(1-DUTY) z=reach-2*reach*sm(x) y=2.6*math.sin(math.pi*x) end return tail[n]*NARROW+V(0,y,z) end})
-- Corner: from one surface to the one in front of it, along an arc of radius CORNER. The feet hold real points on both
local CORNER,CORNERT,STEPS=10,2,3
build("Corner",{{0,restG,restDir,"io"},{CORNERT,restG,restDir,"io"}},nil,{Radius=CORNER},{
 claw=function(t) local x=sm(t/CORNERT) return V(-4+4*x,18+8*x+5*math.sin(math.pi*x),1-7*x),V(0,-.4,-1).Unit end,
 body=function(t) local x=t/CORNERT return {-2-2.2*math.sin(math.pi*x),0,6,3*math.sin(TAU*x*STEPS),4+8*math.sin(math.pi*x),6,8*math.sin(TAU*x*2)} end,
 feet=function(n,t) local x=t/CORNERT local a=x*math.pi/2 local p=x*STEPS+GROUP[n] local k=math.floor(p) local fr=p-k
  local function hold(i) return -tail[n].Z+2*CORNER*math.clamp((i+.3-GROUP[n])/STEPS,0,1) end
  local lift=fr>DUTY and (fr-DUTY)/(1-DUTY) or 0 local d=hold(k)+(hold(k+1)-hold(k))*sm(lift)
  local away,h=d<CORNER and CORNER-d or 0,d<CORNER and 0 or d-CORNER
  local ra,rh=away-CORNER*(1-math.sin(a)),h-CORNER*(1-math.cos(a)) local c,q=math.cos(a),math.sin(a)
  return V(tail[n].X*.88,ra*q+rh*c+2.4*math.sin(math.pi*lift),-(-ra*c+rh*q)) end})
-- jumps: crouch, take off at .5, land at 1.2. The script moves the root through the air and stretches that part
-- foot keys: time, width, y, z
-- the middle legs are short: they leave the ground first instead of stretching
local function footKeys(front,back,mid) return function(n,t) local ks=n:find("Front") and front or n:find("Mid") and mid or back
  for i=2,#ks do if t<=ks[i][1]+1e-4 then local a,b=ks[i-1],ks[i] local x=sm((t-a[1])/(b[1]-a[1])) return tail[n]*V(a[2]+(b[2]-a[2])*x,1,1)+V(0,a[3]+(b[3]-a[3])*x,a[4]+(b[4]-a[4])*x) end end end end
build("Leap",{{0,CARRY,CARRYDIR,"io"},{.4,V(-2,25,3),V(0,.1,-1),"io"},{.85,V(-1,22,12),V(0,.4,-.9),"io"},{1.28,V(-2,20,-8),V(0,-.7,-.7),"io"},{1.7,CARRY,CARRYDIR,"io"}},
{{0,-2.6,0,8,0,4,4,0},{.38,-4.2,2.4,5,0,8,2,-12},{.5,.6,-2,10,0,0,10,20},{.8,0,-.5,4,0,-4,12,26},{1.12,.4,0,6,0,2,14,28},{1.32,-4,-.8,4,0,10,6,6},{1.7,-2.6,0,8,0,4,4,0}},{TakeOff=.5,Land=1.2},
{feet=footKeys({{0,.88,0,0},{.24,.88,0,0},{.5,.85,4,-4},{.8,.8,5,-7},{1.05,.95,2,-5},{1.2,1,0,-2},{1.45,1,0,-2},{1.7,.88,0,0}},{{0,.88,0,0},{.38,.88,0,0},{.5,.85,-2.4,2.5},{.8,.62,2.5,6},{1.05,.85,1,2},{1.2,1,0,0},{1.45,1,0,0},{1.7,.88,0,0}},{{0,.88,0,0},{.38,.88,0,0},{.5,.85,1.6,-1},{.8,.75,3.2,1},{1.05,.9,1.6,0},{1.2,1,0,0},{1.45,1,0,0},{1.7,.88,0,0}})})
build("Pounce",{{0,restG,restDir,"io"},{.4,V(-1,28,8),V(0,.3,-.95),"io"},{.85,V(0,27,3),V(0,-.1,-1),"io"},{1.22,V(0,19,-7),V(0,-.6,-.8),"in"},{1.45,V(0,17,-7),V(0,-.6,-.8),"io"},{2.2,restG,restDir,"io"}},
{{0,-1.5,0,5,0,2,4,0},{.38,-4,2.6,6,0,-4,4,-14},{.5,.8,-2,14,0,-8,16,30},{.85,.6,0,14,0,-10,22,36},{1.12,.4,-1,4,0,4,24,30},{1.3,-3.4,-1.8,-8,0,16,14,14},{1.6,-2.8,-1.4,-6,0,12,10,18},{2.2,0,0,0,0,0,0,0}},{TakeOff=.5,Land=1.2},
{feet=footKeys({{0,.95,0,0},{.24,.95,0,0},{.5,.85,5,-4},{.85,.9,9,-6},{1.05,.85,7,-7},{1.2,.75,0,-6.5},{1.7,.75,0,-6.5},{1.95,.9,1.8,-3},{2.2,1,0,0}},{{0,.95,0,0},{.38,.95,0,0},{.5,.85,-2.4,2.5},{.85,.62,2.5,6},{1.05,.85,1,2},{1.2,1,0,0},{2.2,1,0,0}},{{0,.95,0,0},{.38,.95,0,0},{.5,.85,1.8,-1},{.85,.75,3.6,1},{1.05,.9,1.6,0},{1.2,1,0,0},{2.2,1,0,0}})})
-- Idle: waits like a scorpion, planted and alert. Breathing and a slow tail sway never stop; on top of them, single
-- events at uneven times: a front leg feels the ground, a middle leg shifts, the stinger twitches, the jaw snaps
local IT=9
local function bump(t,from,to) return t>from and t<to and math.sin(math.pi*(t-from)/(to-from))^2 or 0 end
local function hold(t,a,b,c,d) return sm((t-a)/(b-a))*(1-sm((t-c)/(d-c))) end
build("Idle",{{0,restG,restDir,"io"},{IT,restG,restDir,"io"}},nil,{},{loop=true,priority=Enum.AnimationPriority.Idle,
 -- a slow wave runs from the base of the tail to the stinger; when it tenses, the base draws back and the tip curls
 tail=function(i,t) local a=TAU*t/IT local w=.6+.1*i local coil=hold(t,5.3,5.9,6.3,7.6) local jerk=bump(t,5.95,6.13)-.5*bump(t,6.1,6.32)
  local tip=math.max(0,i-4)/4
  return w*(1.3*math.sin(a-.5*i)+.6*math.sin(3*a-.6*i+1))+coil*(1.8-6.5*tip)+jerk*9*tip,w*(2.1*math.sin(a-.45*i+.7)+.7*math.sin(2*a-.6*i)) end,
 body=function(t) local a=TAU*t/IT local breath=math.sin(3*a) local look=hold(t,1.1,1.9,3.2,4.4) local tense=hold(t,5.3,5.8,6.4,7.4)
  return {-.45+.16*breath-.35*tense,.25*math.sin(a+.8)+.3*tense,1+.7*breath+1.2*tense,2.2*math.sin(a)+4*look,1.5*math.sin(3*a-.7)+4*look-2*tense,
   3+1.5*math.sin(3*a-.4)+9*bump(t,3.05,3.3)+7*bump(t,3.4,3.6)+5*tense,2.5*math.sin(2*a+1)+5*look-6*tense} end,
 feet=function(n,t) local p=tail[n]
  if n=="FrontL_Claw" then return p+V(0,2.2*hold(t,1.5,2,2.2,2.45)+.9*bump(t,2.5,2.8)+.7*bump(t,2.85,3.15),-1.3*hold(t,1.5,2.1,3.2,3.9))+V(0,.8*bump(t,3.2,3.9),0)
  elseif n=="MidR_Foot" then return p+V(.5*hold(t,4.2,4.6,7.7,8.1),.9*bump(t,4.2,4.6)+.9*bump(t,7.7,8.1),0)
  elseif n=="RearL_Foot" then return p+V(0,1*bump(t,6.9,7.35)+.8*bump(t,8.2,8.6),.7*hold(t,6.9,7.35,8.2,8.6)) end return p end})
game:GetService("ChangeHistoryService"):SetWaypoint("Creature attacks")
return table.concat(report,"\n")
