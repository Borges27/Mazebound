--!strict
-- Creature behaviour: wanders, chases players who come close, grabs, stings and throws them,
-- and goes back to wandering when it loses them. Climbs walls, leaps between them and pounces from them.
-- Tune it with the attributes of workspace.Creature:
--   Run (true/false)      - wanders running instead of walking
--   Radius (studs)        - how far it wanders from its starting point
--   SightDistance (studs) - how close a player must be to be chased
--   LoseDistance (studs)  - how far a player must get to be left alone
--   TrackTime (seconds)   - how long it keeps after a player it cannot see, looking for a way round
--   Damage                - health lost to a swipe or a sting
--   StingChance (0-1)     - how often it attacks with the sting, which infects
--   KillChance (0-1)      - how often it attacks with the slam, which kills; otherwise it swipes, which injures
--   ThrowForce            - speed (studs/s) of the throw
--   ClimbChance (0-1)     - how often it takes to a nearby wall when it has the chance
--   PounceChance (0-1)    - how often it pounces when chasing on the ground; from a wall it always does
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerCondition = require(script.Parent.PlayerCondition)
local Route = require(script.Parent.Route)
local Surface = require(script.Parent.Surface)

local model = workspace:WaitForChild("Creature") :: Model
local root = model:FindFirstChild("RootPart") :: BasePart
local controller = model:FindFirstChildOfClass("AnimationController") :: AnimationController
local animator = controller:FindFirstChildOfClass("Animator") :: Animator
local clips = model:FindFirstChild("Animations") :: Folder

local SENSOR_HEIGHT = 6 -- height at which it looks for walls
local FRONT_REACH = 16 -- distance from the origin to the front of the legs

local function load(name: string)
	local clip = clips:FindFirstChild(name) :: Animation
	local track = animator:LoadAnimation(clip)
	track.Looped = true
	return track, clip:GetAttribute("Speed") :: number
end
local walk, walkSpeed = load("Walk")
local run, runSpeed = load("Run")

-- standing still; without it published it just freezes in the rest pose
local idle: AnimationTrack? = nil
local idleClip = clips:FindFirstChild("Idle")
if idleClip and idleClip:IsA("Animation") and idleClip.AnimationId ~= "" then
	local track = animator:LoadAnimation(idleClip)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Idle
	idle = track
end

-- wall moves need all of these; without them it stays on the ground
local canClimb = true
for _, name in { "Climb", "Corner", "Leap", "Pounce" } do
	local clip = clips:FindFirstChild(name)
	if not clip or not clip:IsA("Animation") or clip.AnimationId == "" then
		canClimb = false
	end
end
local climb, climbSpeed = walk, walkSpeed
if canClimb then
	climb, climbSpeed = load("Climb")
end

-- moved by constraints, so clients see smooth motion
local attachment = Instance.new("Attachment")
attachment.Parent = root
local move = Instance.new("AlignPosition")
move.Mode = Enum.PositionAlignmentMode.OneAttachment
move.Attachment0 = attachment
move.RigidityEnabled = true
move.Position = root.Position
move.Parent = root
local turn = Instance.new("AlignOrientation")
turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
turn.Attachment0 = attachment
turn.RigidityEnabled = true
turn.CFrame = root.CFrame.Rotation
turn.Parent = root
root.Anchored = false
root:SetNetworkOwner(nil)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local touching = OverlapParams.new()
touching.FilterType = Enum.RaycastFilterType.Exclude
touching.RespectCanCollide = true
touching.MaxParts = 1
local function refreshFilter()
	local ignore: { Instance } = { model }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	touching.FilterDescendantsInstances = ignore
end

local random = Random.new()
local home = root.Position
local position = root.Position
local look = root.CFrame.LookVector
local yaw = math.atan2(-look.X, -look.Z)
local target = home
local current: AnimationTrack? = nil
local prey: Player? = nil
local lastSeen = 0
local waiting = false
local restUntil = 0 -- stands still until then while it wanders

local up = Vector3.yAxis -- normal of the surface it stands on
local heading = look -- where it faces while on a wall
local approach: { spot: Vector3, normal: Vector3, expires: number }? = nil -- wall it is going to climb
local nextClimb, nextPounce = 0, 0
local busy = false -- in the middle of an attack, a corner or a jump, which move it by themselves
local nextAttack = 0
local spared: { [Player]: number } = {} -- players just thrown get a few seconds to escape

-- times (s) in each attack animation
local STING = { grab = 0.6, sting = 1.667, throw = 2.6 }
local SWIPE = { hit = 0.81 }
local SLAM = { grab = 0.7, first = 1.85, second = 2.73, release = 2.83 }
-- the slams count 0.1 s after contact, while the tail is still down: clients see the animation slightly late
local SWIPE_NEAR, SWIPE_FAR, SWIPE_ANGLE = 5, 15.5, math.rad(50) -- area the tail sweeps, in front
local CLAW_REACH = 10.2 -- how far in front of the origin the claw closes
local GRAB_RADIUS = 4.5 -- leaving this radius dodges the grab
local COOLDOWN, ESCAPE_TIME = 2, 6
-- keeps its Portuguese name ("claw"): the published attack animation finds the part by it
local claw = model:FindFirstChild("Garra") :: BasePart

local MEMORY = 3 -- seconds it keeps chasing an unseen player when there is no way to them
local BODY_RADIUS = 14 -- room it needs on each side, legs included
local route = Route.new(BODY_RADIUS, 12, params)
local STOP_DISTANCE, RESUME_DISTANCE = 11, 15 -- stops next to the player; runs again when they move away
local HORIZONTAL = Vector3.new(1, 0, 1)

local function setting(name: string, default: number): number
	local value = model:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

local function play(track: AnimationTrack?)
	if track == current then
		return
	end
	local fade = if idle and (track == idle or current == idle) then 0.4 else 0.25 -- settles and sets off with weight
	if current then
		current:Stop(fade)
	end
	if track then
		track:Play(fade)
		track:AdjustSpeed(1)
	end
	current = track
end

local function pickTarget()
	local angle = random:NextNumber(0, 2 * math.pi)
	local radius = setting("Radius", 60) * math.sqrt(random:NextNumber())
	target = home + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
end
pickTarget()

-- position of a player who can be chased (alive and without spawn protection)
local function preyPosition(player: Player): Vector3?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local part = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not part or not part:IsA("BasePart") then
		return nil
	end
	return if character:FindFirstChildOfClass("ForceField") then nil else part.Position
end

local function canSee(point: Vector3): boolean
	local eye = position + up * SENSOR_HEIGHT
	return workspace:Raycast(eye, point - eye, params) == nil
end

-- nothing in the way of the whole body, not just of its middle
local function clearWay(goal: Vector3): boolean
	local way = (goal - position) * HORIZONTAL
	local length = math.min(way.Magnitude - STOP_DISTANCE, 500)
	if length <= 0 then
		return true
	end
	local start = CFrame.lookAlong(position + Vector3.yAxis * SENSOR_HEIGHT, way)
	local size = Vector3.new(BODY_RADIUS * 2 - 2, 4, 1)
	-- the cast ignores what it already touches at the start, so a corner right beside it is checked apart
	return #workspace:GetPartBoundsInBox(start, size, touching) == 0 and workspace:Blockcast(start, size, way.Unit * length, params) == nil
end

local function updatePrey(): Vector3?
	local now = os.clock()
	if prey then
		local point = preyPosition(prey)
		if point and (point - position).Magnitude <= setting("LoseDistance", 100) then
			if canSee(point) then
				lastSeen = now
			end
			if now - lastSeen <= (if route.noWay then MEMORY else setting("TrackTime", 10)) then
				return point
			end
		end
		prey = nil
		waiting = false
		route:reset()
		pickTarget()
		restUntil = now + 3 -- stops to feel for them before it goes back to wandering
	end
	local best, bestDistance = nil :: Vector3?, setting("SightDistance", 60)
	for _, player in Players:GetPlayers() do
		local point = if (spared[player] or 0) > now then nil else preyPosition(player)
		if point then
			local distance = (point - position).Magnitude
			if distance <= bestDistance and canSee(point) then
				best, bestDistance, prey, lastSeen = point, distance, player, now
			end
		end
	end
	if best then
		route:reset()
	end
	return best
end

local function playSound(name: string)
	local player = claw:FindFirstChild(name)
	if player and player:IsA("AudioPlayer") then
		player.TimePosition = 0
		player:Play()
	end
end

local function loadOn(target: Animator, name: string, priority: Enum.AnimationPriority): AnimationTrack?
	local clip = clips:FindFirstChild(name)
	if not clip or not clip:IsA("Animation") or clip.AnimationId == "" then
		return nil
	end
	local track = target:LoadAnimation(clip)
	track.Priority = priority
	return track
end

-- waits until the animation reaches this moment (with a limit, in case it does not load)
local function waitUntil(track: AnimationTrack, moment: number, started: number)
	while track.TimePosition < moment and os.clock() - started < moment + 1.5 do
		RunService.Heartbeat:Wait()
	end
end

local SLAM_REACH, POUNCE_REACH = 13.8, 8 -- how far in front of the origin each one hits the ground

local function hitGround(reach: number)
	playSound("Slam")
	local impact = root:FindFirstChild("SlamPoint")
	local dust = impact and impact:FindFirstChild("Dust")
	if impact and impact:IsA("Attachment") and dust and dust:IsA("ParticleEmitter") then
		impact.Position = Vector3.new(0, 0.4, -reach)
		dust:Emit(18)
	end
end

type Victim = { player: Player, character: Model, humanoid: Humanoid, part: BasePart, animator: Animator? }

local function victimOf(player: Player): Victim?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local part = character and character:FindFirstChild("HumanoidRootPart")
	if not preyPosition(player) or not character or not humanoid or not part or not part:IsA("BasePart") then
		return nil
	end
	return {
		player = player,
		character = character,
		humanoid = humanoid,
		part = part,
		animator = humanoid:FindFirstChildOfClass("Animator"),
	}
end

local function stillThere(victim: Victim): boolean
	return victim.player.Character == victim.character and victim.part:IsDescendantOf(workspace) and victim.humanoid.Health > 0
end

local GET_UP_TIME = 0.6

-- lifts a player who is lying down back onto their feet. Handing control back while they still lie there
-- makes the Humanoid trip: it bounces them off the ground and keeps them down for three more seconds.
local function standUp(victim: Victim, floor: RaycastParams)
	local part = victim.part
	local from = part.CFrame
	local ground = workspace:Raycast(from.Position + Vector3.yAxis, -Vector3.yAxis * 6, floor)
	if not ground then
		return -- still in the air: there is nothing to stand on
	end
	-- faces where the head points, or where the chest does if they are nearly upright
	local facing = from.UpVector * HORIZONTAL
	if facing.Magnitude < 0.3 then
		facing = from.LookVector * HORIZONTAL
	end
	local standing = ground.Position + Vector3.yAxis * (victim.humanoid.HipHeight + part.Size.Y / 2)
	local to = CFrame.lookAlong(standing, facing)
	part.Anchored = true
	local started = os.clock()
	local alpha = 0
	while alpha < 1 and stillThere(victim) do
		RunService.Heartbeat:Wait()
		alpha = math.min(1, (os.clock() - started) / GET_UP_TIME)
		part.CFrame = from:Lerp(to, alpha * alpha * (3 - 2 * alpha))
	end
	part.Anchored = false
	part.AssemblyLinearVelocity = Vector3.zero
	part.AssemblyAngularVelocity = Vector3.zero
end

-- knocks the victim into the air and gets them back on their feet after landing
local function launch(victim: Victim, velocity: Vector3, spin: Vector3)
	local part, humanoid = victim.part, victim.humanoid
	spared[victim.player] = os.clock() + ESCAPE_TIME
	humanoid.Sit = false
	humanoid.PlatformStand = true
	part:SetNetworkOwner(nil) -- the server owns the flight; handed back to the player on landing
	part.AssemblyLinearVelocity = velocity
	part.AssemblyAngularVelocity = spin
	local flail = victim.animator and loadOn(victim.animator, "PlayerThrown", Enum.AnimationPriority.Action4)
	if flail then
		flail.Looped = true
		flail:Play(0.1)
	end

	local fall = RaycastParams.new()
	fall.FilterType = Enum.RaycastFilterType.Exclude
	fall.FilterDescendantsInstances = { victim.character, model }
	fall.RespectCanCollide = true
	local started = os.clock()
	while stillThere(victim) and os.clock() - started < 6 do
		RunService.Heartbeat:Wait()
		local landed = workspace:Raycast(part.Position, -Vector3.yAxis * 3, fall) or part.AssemblyLinearVelocity.Magnitude < 4
		if os.clock() - started > 0.3 and landed then
			break
		end
	end
	if flail then
		flail:Stop(0.3)
	end
	task.wait(0.9) -- stays down before getting up
	if stillThere(victim) then
		standUp(victim, fall)
	end
	if stillThere(victim) then
		humanoid.PlatformStand = false
		part:SetNetworkOwner(victim.player)
	end
end

-- closes the claw on the player if they are still within reach
local function grab(player: Player, clipName: string): (Victim?, Weld?, AnimationTrack?)
	local victim = victimOf(player)
	if not victim then
		return nil
	end
	local reach = root.CFrame * CFrame.new(0, 3.5, -CLAW_REACH)
	local gap = victim.part.Position - reach.Position
	if (gap * HORIZONTAL).Magnitude > GRAB_RADIUS or math.abs(gap.Y) >= 5 then
		return nil
	end
	victim.humanoid.Sit = false
	victim.humanoid.PlatformStand = true
	-- the grip closes over 0.12 s so the player does not snap into place
	local grip = Instance.new("Weld")
	grip.Part0 = claw
	grip.Part1 = victim.part
	local offset = claw.CFrame:ToObjectSpace(victim.part.CFrame)
	grip.C0 = offset
	grip.Parent = claw
	playSound("Grab")
	local held = victim.animator and loadOn(victim.animator, clipName, Enum.AnimationPriority.Action4)
	if held then
		held.Looped = false
		held:Play(0.08)
	end
	local closing = os.clock()
	repeat
		RunService.Heartbeat:Wait()
		grip.C0 = offset:Lerp(CFrame.identity, math.min(1, (os.clock() - closing) / 0.12))
	until os.clock() - closing >= 0.12
	return victim, grip, held
end

type Attack = { clip: string, run: (player: Player, strike: AnimationTrack, started: number) -> boolean }

-- grabs, stings and throws: infects. Each attack returns false when it misses and the tail should pull back.
local sting: Attack = {
	clip = "Sting",
	run = function(player, strike, started)
		waitUntil(strike, STING.grab, started)
		local victim, grip, held = grab(player, "PlayerGrabbed")
		if not victim or not grip then
			return false
		end
		waitUntil(strike, STING.sting, started)
		if stillThere(victim) then
			playSound("Sting")
			PlayerCondition.sting(player, setting("Damage", 35))
		end
		waitUntil(strike, STING.throw, started)
		grip:Destroy()
		if held then
			held:Stop(0.1)
		end
		if stillThere(victim) then
			local force = setting("ThrowForce", 120)
			playSound("Throw")
			task.spawn(launch, victim, root.CFrame.LookVector * force + Vector3.yAxis * force * 0.45, root.CFrame.RightVector * -7 + Vector3.yAxis * 2)
		end
		return true
	end,
}

-- sweeps the tail across the front, from its right to its left: injures
local swipe: Attack = {
	clip = "Swipe",
	run = function(player, strike, started)
		waitUntil(strike, SWIPE.hit - 0.12, started)
		playSound("Throw")
		waitUntil(strike, SWIPE.hit, started)
		local victim = victimOf(player)
		if victim then
			local at = root.CFrame:PointToObjectSpace(victim.part.Position)
			local distance = Vector2.new(at.X, at.Z).Magnitude
			local inside = distance > SWIPE_NEAR and distance < SWIPE_FAR and math.abs(math.atan2(at.X, -at.Z)) < SWIPE_ANGLE
			if inside and math.abs(at.Y - 3) < 5 then
				local force = setting("ThrowForce", 120)
				local direction = (root.CFrame.LookVector * 0.6 - root.CFrame.RightVector * 0.8).Unit
				playSound("Slam")
				PlayerCondition.injure(player, setting("Damage", 35))
				if stillThere(victim) then
					task.spawn(launch, victim, direction * force * 0.7 + Vector3.yAxis * force * 0.35, root.CFrame.LookVector * 9 + Vector3.yAxis * 6)
				end
			end
		end
		return true -- hit or miss, the swing carries through
	end,
}

-- grabs, lifts and beats the player on the ground twice: kills
local slam: Attack = {
	clip = "Slam",
	run = function(player, strike, started)
		waitUntil(strike, SLAM.grab, started)
		local victim, grip, held = grab(player, "PlayerSlammed")
		if not victim or not grip then
			return false
		end
		for _, moment in { SLAM.first, SLAM.second } do
			waitUntil(strike, moment, started)
			hitGround(SLAM_REACH)
		end
		waitUntil(strike, SLAM.release, started)
		if stillThere(victim) then
			PlayerCondition.kill(player)
		end
		grip:Destroy()
		if held then
			held:Stop(0)
		end
		return true
	end,
}

local function chooseAttack(): Attack
	local roll = random:NextNumber()
	local kill = setting("KillChance", 0.1)
	if roll < kill then
		return slam
	end
	return if roll < kill + setting("StingChance", 0.35) then sting else swipe
end

local function attack(player: Player)
	local chosen = chooseAttack()
	local strike = loadOn(animator, chosen.clip, Enum.AnimationPriority.Action)
	if not strike then
		nextAttack = os.clock() + 5 -- no published animation, no attack
		return
	end
	busy = true
	play(nil)
	root.Anchored = true -- stands firm: the weight of a held player must not drag it
	strike.Looped = false
	strike:Play(0.12)
	local started = os.clock()
	if chosen.run(player, strike, started) then
		waitUntil(strike, strike.Length - 0.1, started)
	else
		strike:Stop(0.4) -- missed: pulls the tail back
		task.wait(0.6)
	end
	root.Anchored = false
	root:SetNetworkOwner(nil)
	prey = nil
	waiting = false
	pickTarget()
	nextAttack = os.clock() + COOLDOWN
	busy = false
	task.delay(0.5, strike.Destroy, strike)
end

-- WALLS
local CORNER_RADIUS, CORNER_TIME = 10, 2 -- as in the Corner animation
local TAKE_OFF, LAND = 0.5, 1.2 -- as in the Leap and Pounce animations
local JUMP_GRAVITY = workspace.Gravity * 0.6
local FEET_SIDE, FEET_FRONT, FEET_BACK = 11, 5, 9 -- footprint while climbing
local BODY_HEIGHT = 7
local PERCH_MIN, PERCH_MAX = 17, 34 -- height it stays at on a wall
local POUNCE_NEAR, POUNCE_FAR, POUNCE_RADIUS = 20, 50, 8

local side = 1 -- direction it crawls along the wall
local perch = PERCH_MIN
local leaveAt, stuckSince = 0, 0
local leaving = false

local function place(frame: CFrame)
	move.Position = frame.Position
	turn.CFrame = frame.Rotation
end

local function settle(frame: CFrame)
	local wasOnWall = not Surface.isFloor(up)
	position, up, heading = frame.Position, frame.UpVector, frame.LookVector
	place(frame)
	local now = os.clock()
	if Surface.isFloor(up) then
		up = Vector3.yAxis
		yaw = math.atan2(-heading.X, -heading.Z)
		if wasOnWall then
			nextClimb = now + random:NextNumber(10, 18)
			pickTarget()
		end
	else
		leaving = false
		stuckSince = 0
		side = if random:NextNumber() < 0.5 then 1 else -1
		perch = random:NextNumber(PERCH_MIN, PERCH_MAX)
		leaveAt = now + random:NextNumber(9, 16)
		nextPounce = now + 0.8
	end
end

-- walks onto the surface in front, which faces "normal" and is "distance" away
local function turnCorner(normal: Vector3, distance: number)
	local clip = loadOn(animator, "Corner", Enum.AnimationPriority.Action)
	if not clip then
		return
	end
	busy = true
	approach = nil
	clip.Looped = false
	clip:Play(0.25)
	play(nil)
	local from = position + normal * (CORNER_RADIUS - distance)
	local before = Surface.corner(from, up, normal, CORNER_RADIUS, 0):ToObjectSpace(Surface.frame(position, up, heading))
	local started = os.clock()
	local alpha = 0
	while alpha < 1 do
		RunService.Heartbeat:Wait()
		local elapsed = os.clock() - started
		alpha = math.min(1, elapsed / CORNER_TIME)
		-- starts from where it really is and joins the arc in the first moments
		place(Surface.corner(from, up, normal, CORNER_RADIUS, alpha) * before:Lerp(CFrame.identity, math.min(1, elapsed / 0.4)))
	end
	settle(Surface.corner(from, up, normal, CORNER_RADIUS, 1))
	clip:Stop(0.3)
	busy = false
	task.delay(0.5, clip.Destroy, clip)
end

local function flightTime(from: Vector3, to: Vector3): number
	return math.clamp((to - from).Magnitude / 50, 0.5, 1)
end

-- the pose to jump from, so that the body turns as little as possible in the air
local function takeOffFrame(landing: CFrame): CFrame
	local ahead = if landing.UpVector:Dot(up) < -0.5
		then landing.LookVector
		else CFrame.fromRotationBetweenVectors(landing.UpVector, up):VectorToWorldSpace(landing.LookVector)
	return Surface.frame(position, up, ahead)
end

local function canJump(landing: CFrame): boolean
	return Surface.clearFlight(takeOffFrame(landing), landing, flightTime(position, landing.Position), JUMP_GRAVITY, BODY_HEIGHT, params)
end

-- crouches, jumps and lands; the landing point is fixed at take-off, so moving away in time dodges it
local function jump(clipName: string, aim: () -> CFrame?, landed: (() -> ())?)
	local clip = loadOn(animator, clipName, Enum.AnimationPriority.Action)
	local landing = aim()
	if not clip or not landing then
		return
	end
	busy = true
	approach = nil
	clip.Looped = false
	clip:Play(0.2)
	play(nil)
	local before = Surface.frame(position, up, heading)
	local from = takeOffFrame(landing)
	local started = os.clock()
	while os.clock() - started < TAKE_OFF do
		RunService.Heartbeat:Wait()
		local aimed = aim()
		if aimed then
			landing = aimed
			from = takeOffFrame(aimed)
		end
		place(before:Lerp(from, math.min(1, (os.clock() - started) / (TAKE_OFF - 0.1))))
	end

	local duration = flightTime(from.Position, landing.Position)
	clip:AdjustSpeed((LAND - TAKE_OFF) / duration)
	playSound("Throw")
	started = os.clock()
	local alpha = 0
	while alpha < 1 do
		RunService.Heartbeat:Wait()
		alpha = math.min(1, (os.clock() - started) / duration)
		place(Surface.flight(from, landing, duration, JUMP_GRAVITY, alpha))
	end
	clip:AdjustSpeed(1)
	settle(landing)
	if landed then
		landed()
	end
	task.wait(math.max(0.3, clip.Length - LAND - 0.2))
	clip:Stop(0.25)
	busy = false
	task.delay(0.5, clip.Destroy, clip)
end

-- where to land so that the front claws hit this point
local function pounceLanding(point: Vector3): CFrame?
	local ground = workspace:Raycast(point, -Vector3.yAxis * 14, params)
	if not ground or not Surface.isFloor(ground.Normal) then
		return nil
	end
	local onWall = not Surface.isFloor(up)
	local directions = {}
	local toward = (ground.Position - position) * HORIZONTAL
	if toward.Magnitude > 6 then
		table.insert(directions, toward.Unit)
	end
	if onWall then
		local along = up:Cross(Vector3.yAxis)
		table.insert(directions, if along:Dot(toward) < 0 then -along else along)
		table.insert(directions, if along:Dot(toward) < 0 then along else -along)
	end
	for _, direction in directions do
		local landing = Surface.frame(ground.Position - direction * POUNCE_REACH, Vector3.yAxis, direction)
		local offWall = not onWall or (landing.Position - position):Dot(up) > 8
		if offWall and Surface.footing(landing, 6, 3, 6, params) and canJump(landing) then
			return landing
		end
	end
	return nil
end

local function pounce(player: Player)
	jump("Pounce", function()
		local point = preyPosition(player)
		return if point then pounceLanding(point) else nil
	end, function()
		task.delay(0.1, hitGround, POUNCE_REACH) -- clients see the landing slightly late
		local impact = root.CFrame.LookVector * POUNCE_REACH + position
		for _, other in Players:GetPlayers() do
			local victim = victimOf(other)
			local gap = if victim then victim.part.Position - impact else Vector3.zero
			if victim and (gap * HORIZONTAL).Magnitude < POUNCE_RADIUS and math.abs(gap.Y) < 7 then
				PlayerCondition.injure(other, setting("Damage", 35))
				if stillThere(victim) then
					local force = setting("ThrowForce", 120)
					local direction = (gap * HORIZONTAL / POUNCE_RADIUS + heading).Unit
					task.spawn(launch, victim, direction * force * 0.4 + Vector3.yAxis * force * 0.3, root.CFrame.RightVector * -6)
				end
			end
		end
		nextAttack = os.clock() + 1.5
	end)
	nextPounce = os.clock() + random:NextNumber(4, 7)
end

-- landing on the wall that faces this one
local function acrossLanding(): CFrame?
	local along = up:Cross(Vector3.yAxis) * side
	for _, ahead in { 14, 4, -8 } do
		local origin = position + up * 4 + along * ahead
		local hit = workspace:Raycast(origin, up * 70, params)
		if hit and hit.Distance > 24 and hit.Normal:Dot(up) < -0.95 then
			local landing = Surface.frame(hit.Position, hit.Normal, along)
			if Surface.footing(landing, FEET_SIDE, FEET_FRONT, FEET_BACK, params) and canJump(landing) then
				return landing
			end
		end
	end
	return nil
end

-- landing on the ground, out from the wall
local function groundLanding(): CFrame?
	for _, distance in { 28, 18 } do
		local ground = workspace:Raycast(position + up * distance, -Vector3.yAxis * 80, params)
		if ground and Surface.isFloor(ground.Normal) then
			local landing = Surface.frame(ground.Position, Vector3.yAxis, up)
			if Surface.footing(landing, 8, 5, 8, params) and canJump(landing) then
				return landing
			end
		end
	end
	return nil
end

-- jumps to a landing worked out once
local function leap(find: () -> CFrame?): boolean
	local landing = find()
	if not landing then
		return false
	end
	task.spawn(jump, "Leap", function()
		return landing
	end)
	return true
end

-- a wall within range that can be climbed, and the spot on the ground to start from
local function findWall(range: number)
	local found = {}
	local offset = random:NextNumber(0, math.pi)
	for index = 1, 12 do
		local angle = offset + index * math.pi / 6
		local hit = workspace:Raycast(position + Vector3.yAxis * SENSOR_HEIGHT, Vector3.new(math.cos(angle), 0, math.sin(angle)) * range, params)
		if hit and Surface.isWall(hit.Normal) then
			local normal = (hit.Normal * HORIZONTAL).Unit
			local foot = Vector3.new(hit.Position.X, position.Y, hit.Position.Z)
			local low = Surface.frame(foot + Vector3.yAxis * CORNER_RADIUS, normal, Vector3.yAxis)
			local high = Surface.frame(foot + Vector3.yAxis * PERCH_MIN, normal, Vector3.yAxis)
			local spot = foot + normal * CORNER_RADIUS
			local reachable = canSee(spot + Vector3.yAxis * SENSOR_HEIGHT)
			if reachable and Surface.footing(low, FEET_SIDE, FEET_FRONT, FEET_BACK, params) and Surface.footing(high, FEET_SIDE, FEET_FRONT, FEET_BACK, params) then
				table.insert(found, { spot = spot, normal = normal, expires = os.clock() + 15 })
			end
		end
	end
	return if #found > 0 then found[random:NextInteger(1, #found)] else nil
end

-- one step of life on a wall
local function crawl(dt: number)
	local now = os.clock()
	local preyPoint = updatePrey()
	if preyPoint and prey and now >= nextPounce then
		local reach = ((preyPoint - position) * HORIZONTAL).Magnitude
		if reach <= POUNCE_FAR and pounceLanding(preyPoint) then
			task.spawn(pounce, prey)
			return
		end
	end
	if not leaving and now > leaveAt then
		local roll = random:NextNumber()
		if (roll < 0.6 and leap(acrossLanding)) or (roll > 0.8 and leap(groundLanding)) then
			return
		end
		leaving = true
	end

	local surface = workspace:Raycast(position + up * 4, up * -8, params)
	if surface then
		position += up * (surface.Position - position):Dot(up) * math.min(1, dt * 8) -- keeps the feet on the wall
	end
	local below = workspace:Raycast(position + up * 4, -Vector3.yAxis * 200, params)
	local height = if below then below.Distance else perch
	local along = up:Cross(Vector3.yAxis)
	local wish = -Vector3.yAxis
	if not leaving then
		local toward = if preyPoint then (preyPoint - position):Dot(along) else 0
		if math.abs(toward) > 6 then
			side = math.sign(toward)
		end
		if height < PERCH_MIN - 1 then
			wish = Vector3.yAxis -- too low to turn: the lower legs would go through the floor
		else
			wish = (along * side + Vector3.yAxis * math.clamp((perch - height) / 6, -1.5, 1.5)).Unit
		end
	end
	local angle = math.atan2(heading:Cross(wish):Dot(up), heading:Dot(wish))
	local maxTurn = math.rad(130) * dt
	heading = CFrame.fromAxisAngle(up, math.clamp(angle, -maxTurn, maxTurn)):VectorToWorldSpace(heading)

	-- another surface in front: walks onto it (the floor only when it is leaving)
	local front = workspace:Raycast(position + up * 3, heading * (CORNER_RADIUS + 1), params)
	local distance = if front then (position - front.Position):Dot(front.Normal) else math.huge
	if front and distance <= CORNER_RADIUS then
		local onto = Surface.isWall(front.Normal) or (leaving and Surface.isFloor(front.Normal))
		if onto and heading:Dot(-front.Normal) > 0.85 then
			local landing = Surface.frame(front.Position + up * (CORNER_RADIUS - 3), front.Normal, up)
			local isFloor = Surface.isFloor(front.Normal)
			if Surface.footing(landing, if isFloor then 8 else FEET_SIDE, FEET_FRONT, FEET_BACK, params) then
				task.spawn(turnCorner, front.Normal, distance)
				return
			end
		end
	end

	local hurry = if preyPoint then 1.5 else 1
	local pace = hurry * math.max(0.3, math.cos(angle))
	play(climb)
	climb:AdjustSpeed(pace)
	local nextPosition = position + heading * climbSpeed * pace * dt
	local blocked = front ~= nil and distance < CORNER_RADIUS - 2 and heading:Dot(-front.Normal) > 0.5
	-- only looks ahead, so it can turn round at the end of a wall
	if not blocked and Surface.footing(Surface.frame(nextPosition, up, heading), FEET_SIDE, FEET_BACK, 0, params) then
		position = nextPosition
		stuckSince = 0
	else
		-- edge of the wall: turns back
		if stuckSince == 0 then
			stuckSince = now
			if math.abs(heading.Y) > 0.5 then
				perch = math.clamp(height - math.sign(heading.Y) * 5, PERCH_MIN - 3, PERCH_MAX)
			else
				side = -side
			end
		elseif now - stuckSince > 2 then
			stuckSince = 0
			if not leap(groundLanding) and not leap(acrossLanding) then
				leaving = not leaving
			end
			return
		end
	end
	place(Surface.frame(position, up, heading))
end

Players.PlayerRemoving:Connect(function(player)
	spared[player] = nil
end)

RunService.Heartbeat:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	if busy then
		return
	end
	refreshFilter()
	if not Surface.isFloor(up) then
		crawl(dt)
		return
	end

	local now = os.clock()
	local preyPoint = updatePrey()
	local gap = if preyPoint then ((preyPoint - position) * HORIZONTAL).Magnitude else 0
	local seen = preyPoint ~= nil and canSee(preyPoint)
	if canClimb then
		if preyPoint and prey and now >= nextPounce and gap > POUNCE_NEAR and gap < POUNCE_FAR and seen then
			nextPounce = now + 2
			if random:NextNumber() < setting("PounceChance", 0.35) and pounceLanding(preyPoint) then
				task.spawn(pounce, prey)
				return
			end
		end
		if now >= nextClimb and (not preyPoint or (seen and gap > POUNCE_NEAR)) then
			nextClimb = now + (if preyPoint then 2 else 5)
			if random:NextNumber() < setting("ClimbChance", 0.5) then
				approach = findWall(if preyPoint then 35 else 60)
			end
		end
	end
	if approach and (now > approach.expires or (preyPoint and gap < STOP_DISTANCE)) then
		approach = nil
	end

	if not approach and not preyPoint and now < restUntil then
		play(idle)
		return
	end

	local goal = if approach then approach.spot else preyPoint or target
	local toGoal = (goal - position) * HORIZONTAL
	local distance = toGoal.Magnitude
	local detour = false -- following a way round something
	if approach then
		waiting = false
		if distance < 2.5 then
			-- lines up with the wall, then climbs
			local facing = math.atan2(approach.normal.X, approach.normal.Z)
			local off = math.atan2(math.sin(facing - yaw), math.cos(facing - yaw))
			yaw += math.clamp(off, -math.rad(150) * dt, math.rad(150) * dt)
			play(walk)
			walk:AdjustSpeed(1)
			turn.CFrame = CFrame.Angles(0, yaw, 0)
			if math.abs(off) < math.rad(8) then
				heading = -approach.normal
				local touch = workspace:Raycast(position + Vector3.yAxis * SENSOR_HEIGHT, heading * CORNER_RADIUS * 2, params)
				if touch then
					task.spawn(turnCorner, approach.normal, (position - touch.Position):Dot(approach.normal))
				else
					approach = nil
				end
			end
			return
		end
	elseif preyPoint then
		waiting = seen and distance < (if waiting then RESUME_DISTANCE else STOP_DISTANCE)
	elseif distance < 16 then -- larger than the turning radius when running
		route:reset()
		pickTarget()
		if random:NextNumber() < 0.6 then
			restUntil = now + random:NextNumber(5, 12)
		end
		return
	end
	if not approach and not waiting and not (if preyPoint then seen and (gap < RESUME_DISTANCE or clearWay(goal)) else clearWay(goal)) then
		local point = route:follow(position, goal)
		if point then
			detour = true
			toGoal = (point - position) * HORIZONTAL
			distance = toGoal.Magnitude
		elseif route.noWay and not preyPoint then
			route:reset()
			pickTarget()
		end
	end

	local difference = math.atan2(-toGoal.X, -toGoal.Z) - yaw
	difference = math.atan2(math.sin(difference), math.cos(difference))
	local running = not waiting and (preyPoint ~= nil or model:GetAttribute("Run") == true)
	local maxTurn = math.rad(if waiting then 90 elseif preyPoint or approach then 200 elseif running then 110 else 35) * dt
	yaw += math.clamp(difference, -maxTurn, maxTurn)
	local forward = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))

	-- next to the player: attacks if within reach; backs off if they are too close to grab
	local speed = if running then runSpeed else walkSpeed
	if approach or detour then
		speed *= math.clamp(math.cos(difference), 0.1, 1) -- slows down to turn instead of circling the spot
	end
	if waiting then
		local aligned = math.abs(difference) < math.rad(12)
		local tooClose = distance < CLAW_REACH - 3
		if aligned and not tooClose and prey and os.clock() >= nextAttack then
			task.spawn(attack, prey)
			return
		elseif not tooClose then
			play(if aligned then idle else walk)
			turn.CFrame = CFrame.Angles(0, yaw, 0)
			return
		end
		speed = -walkSpeed
	end
	-- near the player, only look as far as them, so a wall behind them does not stop it
	local ahead = forward * math.sign(speed)
	local reach = if waiting then 18 elseif preyPoint or approach or detour then math.min(FRONT_REACH, distance) else FRONT_REACH
	local blocked = workspace:Raycast(position + Vector3.yAxis * SENSOR_HEIGHT, ahead * reach, params)
	local nextPosition = position + forward * speed * dt
	local ground = workspace:Raycast(nextPosition + ahead * 4 + Vector3.yAxis * 10, -Vector3.yAxis * 30, params)
	if blocked or not ground then
		if approach then
			approach = nil
		elseif preyPoint and not detour then
			play(idle) -- waits facing the obstacle until it sees them again or gives up
		else
			play(if running then run else walk)
			if not detour and not route.searching then
				yaw += maxTurn * 2 -- turns on the spot until the way is clear
				pickTarget()
			end
		end
	else
		play(if running then run else walk)
		if waiting then
			walk:AdjustSpeed(-1)
		elseif not running then
			walk:AdjustSpeed(1)
		end
		local height = position.Y + (ground.Position.Y - position.Y) * math.min(1, dt * 6)
		position = Vector3.new(nextPosition.X, height, nextPosition.Z)
	end
	move.Position = position
	turn.CFrame = CFrame.Angles(0, yaw, 0)
end)
