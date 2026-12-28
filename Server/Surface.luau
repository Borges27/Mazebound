--!strict
-- Geometry of moving on floors and walls. A surface is described by a point on it and its normal ("up").
local Surface = {}

local VERTICAL = 0.1 -- a wall leans at most this much (Y of its normal)

function Surface.isFloor(normal: Vector3): boolean
	return normal.Y > 0.95
end

function Surface.isWall(normal: Vector3): boolean
	return math.abs(normal.Y) < VERTICAL
end

-- standing at a point, feet against "up", facing "look"
function Surface.frame(position: Vector3, up: Vector3, look: Vector3): CFrame
	local ahead = (look - up * look:Dot(up)).Unit
	return CFrame.fromMatrix(position, ahead:Cross(up), up, -ahead)
end

-- is there flat surface under the whole footprint?
function Surface.footing(frame: CFrame, side: number, front: number, back: number, params: RaycastParams): boolean
	local up = frame.UpVector
	for _, corner in { Vector3.new(side, 5, -front), Vector3.new(-side, 5, -front), Vector3.new(side, 5, back), Vector3.new(-side, 5, back) } do
		local hit = workspace:Raycast(frame * corner, up * -7, params)
		if not hit or hit.Normal:Dot(up) < 0.95 or math.abs(hit.Distance - 5) > 1 then
			return false
		end
	end
	return true
end

-- quarter circle from one surface to the one in front of it; alpha 0-1
function Surface.corner(start: Vector3, up: Vector3, nextUp: Vector3, radius: number, alpha: number): CFrame
	local angle = alpha * math.pi / 2
	local normal = up * math.cos(angle) + nextUp * math.sin(angle)
	local ahead = up * math.sin(angle) - nextUp * math.cos(angle)
	return Surface.frame(start + up * radius - normal * radius, normal, ahead)
end

-- pose along a jump that lasts "duration", falling with "gravity"
function Surface.flight(from: CFrame, to: CFrame, duration: number, gravity: number, alpha: number): CFrame
	local elapsed = alpha * duration
	local position = from.Position:Lerp(to.Position, alpha) + Vector3.yAxis * (0.5 * gravity * elapsed * (duration - elapsed))
	-- turns in mid-air: clear of the surface it leaves, already settled when it lands
	local turn = math.clamp((alpha - 0.1) / 0.75, 0, 1)
	turn = turn * turn * (3 - 2 * turn)
	local rotation
	if from.UpVector:Dot(to.UpVector) < -0.5 then
		-- between facing walls: rolls through upright, never upside down
		local upright = Surface.frame(Vector3.zero, Vector3.yAxis, from.LookVector + to.LookVector)
		rotation = if turn < 0.5 then from.Rotation:Lerp(upright, turn * 2) else upright:Lerp(to.Rotation, turn * 2 - 1)
	else
		rotation = from.Rotation:Lerp(to.Rotation, turn)
	end
	return CFrame.new(position) * rotation
end

-- can the body go through this jump without hitting anything?
function Surface.clearFlight(from: CFrame, to: CFrame, duration: number, gravity: number, height: number, params: RaycastParams): boolean
	local previous = from * Vector3.new(0, height, 0)
	for step = 1, 6 do
		local point = Surface.flight(from, to, duration, gravity, step / 6) * Vector3.new(0, height, 0)
		if workspace:Raycast(previous, point - previous, params) then
			return false
		end
		previous = point
	end
	return true
end

return Surface
