-- Builds "PlayerGrabbed", "PlayerSlammed" and "PlayerThrown" (R15) in ServerStorage.RBX_ANIMSAVES.Creature. Run in Studio, in edit mode.
local rad,sin=math.rad,math.sin local FPS=30
local TREE={LowerTorso={"UpperTorso","LeftUpperLeg","RightUpperLeg"},UpperTorso={"Head","LeftUpperArm","RightUpperArm"},LeftUpperArm={"LeftLowerArm"},RightUpperArm={"RightLowerArm"},LeftLowerArm={"LeftHand"},RightLowerArm={"RightHand"},LeftUpperLeg={"LeftLowerLeg"},RightUpperLeg={"RightLowerLeg"},LeftLowerLeg={"LeftFoot"},RightLowerLeg={"RightFoot"}}
local function build(name,len,loop,fn)
 local ks=Instance.new("KeyframeSequence") ks.Name=name ks.Loop=loop ks.Priority=Enum.AnimationPriority.Action4
 for f=0,math.floor(len*FPS+.5) do local t=f/FPS local q=fn(t) local kf=Instance.new("Keyframe") kf.Time=t
  local function pose(n,par) local p=Instance.new("Pose") p.Name=n local a=q[n] if a then p.CFrame=CFrame.Angles(rad(a[1]),rad(a[2] or 0),rad(a[3] or 0)) end for _,c in TREE[n] or {} do pose(c,p) end p.Parent=par end
  local r=Instance.new("Pose") r.Name="HumanoidRootPart" r.Weight=0 pose("LowerTorso",r) r.Parent=kf kf.Parent=ks end
 local fo=game.ServerStorage.RBX_ANIMSAVES.Creature local o=fo:FindFirstChild(name) if o then o:Destroy() end ks.Parent=fo end
local function sm(a,b,t) local x=math.clamp((t-a)/(b-a),0,1) return x*x*(3-2*x) end
local TAU=2*math.pi
-- 0 = grabbed, 1.067 = stung, 2.0 = released
build("PlayerGrabbed",2,false,function(t)
 local hit=1-sm(0,.18,t)               -- folds over with the impact of the claw
 local st=sm(1.03,1.1,t)*(1-sm(1.22,1.5,t)) -- spasm from the sting
 local limp=sm(1.3,1.7,t)
 local go=(1-hit)*(1-st)*(1-limp)
 local k,k2=sin(t*13.5),sin(t*13.5+2.1) local shake=st*sin(t*70)*5
 local function mix(a,b,c,d) return a*hit+b*go+c*st+d*limp*(1-st) end
 return {LowerTorso={mix(-12,4*k,14,-6),0,3*k2*go},UpperTorso={mix(-38,-6+5*k2,26,-22)+shake,9*k*go,0},Head={mix(-25,8+8*k2,34,-38),14*sin(t*9)*go,shake},
 RightUpperArm={mix(70,96+10*k,38,8),0,mix(10,-16,42,6)},RightLowerArm={mix(20,48+14*k2,62,12)},RightHand={mix(0,-20,45,-15)},
 LeftUpperArm={mix(80,88+12*k2,30,14),0,mix(-10,16,-48,-5)},LeftLowerArm={mix(15,56-12*k,70,9)},LeftHand={mix(0,-20,45,-10)},
 RightUpperLeg={mix(48,22+34*k,-14,9),0,mix(3,4,12,3)},RightLowerLeg={mix(-20,-42+30*k2,-24,-14)},RightFoot={mix(-10,-15,-32,-24)},
 LeftUpperLeg={mix(38,18-36*k,-8,3),0,mix(-3,-4,-14,-2)},LeftLowerLeg={mix(-28,-38-28*k2,-16,-20)},LeftFoot={mix(-10,-12,-32,-20)}} end)
-- 0 = grabbed, 1.05 = first slam, 1.93 = second slam
build("PlayerSlammed",2.1,false,function(t)
 local hit=1-sm(0,.18,t) local drop=sm(.86,.94,t)*(1-sm(1.03,1.07,t))+sm(1.76,1.84,t)*(1-sm(1.91,1.95,t)) -- limbs trail behind the fall
 local splay=sm(1.03,1.07,t)*(1-sm(1.2,1.45,t))+sm(1.91,1.95,t)
 local limp=sm(1.2,1.45,t)*(1-sm(1.76,1.84,t))
 local go=math.max(0,1-hit-drop-splay-limp) local k,k2=sin(t*17),sin(t*17+2.1)
 local function mix(a,b,c,d,e) return a*hit+b*go+c*drop+d*splay+e*limp end
 return {LowerTorso={mix(-12,5*k,-8,6,-6),0,4*k2*go},UpperTorso={mix(-38,-4+7*k2,-24,12,-20),11*k*go,0},Head={mix(-25,14+9*k2,-30,26,-36),16*sin(t*11)*go,mix(0,0,0,14,8)},
 RightUpperArm={mix(70,100+14*k,95,14,10),0,mix(10,-14,12,74,8)},RightLowerArm={mix(20,50+16*k2,18,30,14)},LeftUpperArm={mix(80,92+16*k2,82,-6,16),0,mix(-10,14,-20,-58,-6)},LeftLowerArm={mix(15,58-14*k,26,44,10)},
 RightUpperLeg={mix(48,24+40*k,62,6,12),0,mix(3,4,6,24,4)},RightLowerLeg={mix(-20,-46+34*k2,-20,-12,-18)},LeftUpperLeg={mix(38,20-42*k,48,28,4),0,mix(-3,-4,-8,-16,-3)},LeftLowerLeg={mix(-28,-42-32*k2,-34,-52,-24)},RightFoot={-22},LeftFoot={-18}} end)
-- flight: arms and legs drag at different rhythms; loops every 0.8 s
build("PlayerThrown",.8,true,function(t) local a,b,c=sin(TAU*t/.8),sin(TAU*t/.8+1.9),sin(2*TAU*t/.8+.7)
 return {LowerTorso={6*a,0,0},UpperTorso={-14+8*b,8*a,0},Head={-10+9*c,10*a,0},RightUpperArm={95+42*a,0,38+14*b},RightLowerArm={28+20*c},LeftUpperArm={70+46*b,0,-44-12*a},LeftLowerArm={34+18*a},
 RightUpperLeg={30+24*b,0,8},RightLowerLeg={-36+18*c},LeftUpperLeg={12-26*a,0,-10},LeftLowerLeg={-30-20*b},RightFoot={-20},LeftFoot={-25}} end)
local fo=workspace.Creature.Animations for _,n in {"PlayerGrabbed","PlayerSlammed","PlayerThrown"} do if not fo:FindFirstChild(n) then local a=Instance.new("Animation") a.Name=n a.Parent=fo end end
game:GetService("ChangeHistoryService"):SetWaypoint("Creature player reaction") return "ok"
