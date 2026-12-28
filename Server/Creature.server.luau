--!strict
-- Creature behaviour: wanders, chases players who come close, grabs, stings and throws them,
-- and goes back to wandering when it loses them.
-- Tune it with the attributes of workspace.Creature:
--   Run (true/false)      - wanders running instead of walking
--   Radius (studs)        - how far it wanders from its starting point
--   SightDistance (studs) - how close a player must be to be chased
--   LoseDistance (studs)  - how far a player must get to be left alone
--   Damage                - health lost to the sting, or to the fall when there is no sting
--   StingChance (0-1)     - how often a grabbed player is stung and infected
--   KillChance (0-1)      - how often a grabbed player is killed; otherwise they are thrown and injured
--   ThrowForce            - speed (studs/s) of the throw
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerCondition = require(script.Parent.PlayerCondition)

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
local function refreshFilter()
	local ignore: { Instance } = { model }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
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
local attacking = false
local nextAttack = 0
local spared: { [Player]: number } = {} -- players just thrown get a few seconds to escape

-- attack: times (s) in the "Attack" animation and where the claw closes
local GRAB_TIME, STING_TIME, THROW_TIME = 0.6, 1.667, 2.6
-- with no sting, the animations skip the stab: the pose is the same at both ends of each jump
local SKIP_FROM, SKIP_TO, STRUGGLE_AGAIN = 1.6, 2.1, 0.35
local CLAW_REACH = 10.2 -- how far in front of the origin the claw closes
local GRAB_RADIUS = 4.5 -- leaving this radius dodges the grab
local COOLDOWN, ESCAPE_TIME = 2, 6
-- keeps its Portuguese name ("claw"): the published attack animation finds the part by it
local claw = model:FindFirstChild("Garra") :: BasePart

local MEMORY = 3 -- seconds it keeps chasing without seeing the player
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
	if current then
		current:Stop(0.25)
	end
	if track then
		track:Play(0.25)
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
	local eye = position + Vector3.yAxis * SENSOR_HEIGHT
	return workspace:Raycast(eye, point - eye, params) == nil
end

local function updatePrey(): Vector3?
	local now = os.clock()
	if prey then
		local point = preyPosition(prey)
		if point and (point - position).Magnitude <= setting("LoseDistance", 100) then
			if canSee(point) then
				lastSeen = now
			end
			if now - lastSeen <= MEMORY then
				return point
			end
		end
		prey = nil
		waiting = false
		pickTarget()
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

type Outcome = "Injured" | "Infected" | "Dead"

local function rollOutcome(): Outcome
	local roll = random:NextNumber()
	local kill = setting("KillChance", 0.1)
	if roll < kill then
		return "Dead"
	end
	return if roll < kill + setting("StingChance", 0.35) then "Infected" else "Injured"
end

local function throwPlayer(player: Player, character: Model, humanoid: Humanoid, part: BasePart, outcome: Outcome, flail: AnimationTrack?)
	local forward = root.CFrame.LookVector
	local force = setting("ThrowForce", 120)
	part:SetNetworkOwner(nil) -- the server owns the flight; handed back to the player on landing
	part.AssemblyLinearVelocity = forward * force + Vector3.yAxis * force * 0.45
	part.AssemblyAngularVelocity = root.CFrame.RightVector * -7 + Vector3.yAxis * 2

	local started = os.clock()
	while part:IsDescendantOf(workspace) and os.clock() - started < 6 do
		RunService.Heartbeat:Wait()
		local flying = os.clock() - started
		local fall = RaycastParams.new()
		fall.FilterType = Enum.RaycastFilterType.Exclude
		fall.FilterDescendantsInstances = { character, model }
		fall.RespectCanCollide = true
		if flying > 0.3 and (workspace:Raycast(part.Position, -Vector3.yAxis * 3, fall) or part.AssemblyLinearVelocity.Magnitude < 4) then
			break
		end
	end
	if flail then
		flail:Stop(0.3)
	end
	if player.Character ~= character then
		return
	end
	if outcome == "Dead" then
		PlayerCondition.kill(player)
		return
	elseif outcome == "Injured" then
		PlayerCondition.injure(player, setting("Damage", 35))
	end
	task.wait(0.9) -- stays down before getting up
	if part:IsDescendantOf(workspace) and humanoid.Health > 0 then
		part.AssemblyAngularVelocity = Vector3.zero
		humanoid.PlatformStand = false
		if player.Parent then
			part:SetNetworkOwner(player)
		end
	end
end

local function attack(player: Player)
	local strike = loadOn(animator, "Attack", Enum.AnimationPriority.Action)
	if not strike then
		nextAttack = os.clock() + 5 -- no published animation, no attack
		return
	end
	attacking = true
	play(nil)
	root.Anchored = true -- stands firm: the weight of the held player must not drag it
	strike.Looped = false
	strike:Play(0.12)
	local started = os.clock()
	waitUntil(strike, GRAB_TIME, started)

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local part = character and character:FindFirstChild("HumanoidRootPart")
	local point = preyPosition(player)
	local reach = root.CFrame * CFrame.new(0, 3.5, -CLAW_REACH)
	local caught = point ~= nil and ((point - reach.Position) * HORIZONTAL).Magnitude <= GRAB_RADIUS and math.abs(point.Y - reach.Y) < 5

	if caught and character and humanoid and part and part:IsA("BasePart") then
		humanoid.Sit = false
		humanoid.PlatformStand = true
		-- held by the claw; the grip closes over 0.12 s so the player does not snap into place
		local grip = Instance.new("Weld")
		grip.Part0 = claw
		grip.Part1 = part
		local offset = claw.CFrame:ToObjectSpace(part.CFrame)
		grip.C0 = offset
		grip.Parent = claw
		playSound("Grab")
		local victim = humanoid:FindFirstChildOfClass("Animator")
		local held = victim and loadOn(victim, "PlayerGrabbed", Enum.AnimationPriority.Action4)
		local flail = victim and loadOn(victim, "PlayerThrown", Enum.AnimationPriority.Action4)
		if held then
			held.Looped = false
			held:Play(0.08)
		end
		local closing = os.clock()
		repeat
			RunService.Heartbeat:Wait()
			grip.C0 = offset:Lerp(CFrame.identity, math.min(1, (os.clock() - closing) / 0.12))
		until os.clock() - closing >= 0.12

		local outcome = rollOutcome()
		if outcome == "Injured" then
			waitUntil(strike, SKIP_FROM, started)
			strike.TimePosition = SKIP_TO
			if held then
				held.TimePosition = STRUGGLE_AGAIN
			end
		else
			waitUntil(strike, STING_TIME, started)
			if player.Character == character and humanoid.Health > 0 then
				playSound("Sting")
				if outcome == "Infected" then -- a killing sting leaves no infection: they die on landing
					PlayerCondition.sting(player, setting("Damage", 35))
				end
			end
		end

		waitUntil(strike, THROW_TIME, started)
		grip:Destroy()
		if part:IsDescendantOf(workspace) and humanoid.Health > 0 then
			spared[player] = os.clock() + ESCAPE_TIME
			if flail then
				flail.Looped = true
				flail:Play(0.1)
			end
			if held then
				held:Stop(0.1)
			end
			playSound("Throw")
			task.spawn(throwPlayer, player, character, humanoid, part, outcome, flail)
		end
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
	attacking = false
	task.delay(0.5, strike.Destroy, strike)
end

Players.PlayerRemoving:Connect(function(player)
	spared[player] = nil
end)

RunService.Heartbeat:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	if attacking then
		return
	end
	refreshFilter()

	local preyPoint = updatePrey()
	local goal = preyPoint or target
	local toGoal = (goal - position) * HORIZONTAL
	local distance = toGoal.Magnitude
	if preyPoint then
		waiting = distance < (if waiting then RESUME_DISTANCE else STOP_DISTANCE)
	elseif distance < 16 then -- larger than the turning radius when running
		pickTarget()
		return
	end

	local difference = math.atan2(-toGoal.X, -toGoal.Z) - yaw
	difference = math.atan2(math.sin(difference), math.cos(difference))
	local running = not waiting and (preyPoint ~= nil or model:GetAttribute("Run") == true)
	local maxTurn = math.rad(if waiting then 90 elseif preyPoint then 200 elseif running then 110 else 35) * dt
	yaw += math.clamp(difference, -maxTurn, maxTurn)
	local forward = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))

	-- next to the player: attacks if within reach; backs off if they are too close to grab
	local speed = if running then runSpeed else walkSpeed
	if waiting then
		local aligned = math.abs(difference) < math.rad(12)
		local tooClose = distance < CLAW_REACH - 3
		if aligned and not tooClose and prey and os.clock() >= nextAttack then
			task.spawn(attack, prey)
			return
		elseif not tooClose then
			play(if aligned then nil else walk)
			turn.CFrame = CFrame.Angles(0, yaw, 0)
			return
		end
		speed = -walkSpeed
	end
	play(if running then run else walk)
	if waiting then
		walk:AdjustSpeed(-1)
	elseif not running then
		walk:AdjustSpeed(1)
	end

	-- near the player, only look as far as them, so a wall behind them does not stop it
	local heading = forward * math.sign(speed)
	local reach = if waiting then 18 elseif preyPoint then math.min(FRONT_REACH, distance) else FRONT_REACH
	local blocked = workspace:Raycast(position + Vector3.yAxis * SENSOR_HEIGHT, heading * reach, params)
	local nextPosition = position + forward * speed * dt
	local ground = workspace:Raycast(nextPosition + heading * 4 + Vector3.yAxis * 10, -Vector3.yAxis * 30, params)
	if blocked or not ground then
		if preyPoint then
			play(nil) -- waits facing the obstacle until it sees them again or gives up
		else
			yaw += maxTurn * 2 -- turns on the spot until the way is clear
			pickTarget()
		end
	else
		local height = position.Y + (ground.Position.Y - position.Y) * math.min(1, dt * 6)
		position = Vector3.new(nextPosition.X, height, nextPosition.Z)
	end
	move.Position = position
	turn.CFrame = CFrame.Angles(0, yaw, 0)
end)
