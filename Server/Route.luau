--!strict
-- Finds the way round obstacles. The walls of the maze move, so the way is worked out again all the time.
local PathfindingService = game:GetService("PathfindingService")

local REFRESH = 0.8 -- seconds between searches
local STALE = 12 -- the goal moved this far since the last search: searches again sooner
local REACHED = 4 -- close enough to a waypoint to head for the next one; more than this cuts corners
local FEELER_HEIGHT = 6 -- height at which it feels for walls
local CLEARED = 12 -- points pushed clear of the walls; it searches again long before reaching the rest
local HORIZONTAL = Vector3.new(1, 0, 1)

local Route = {}
Route.__index = Route

type Data = {
	clearance: number,
	params: RaycastParams,
	agent: { [string]: any },
	points: { Vector3 },
	index: number,
	goal: Vector3,
	searchedAt: number,
	searching: boolean,
	version: number, -- a search that ends after reset() is thrown away
	noWay: boolean, -- the last search found no way there
}
export type Route = typeof(setmetatable({} :: Data, Route))

function Route.new(radius: number, height: number, params: RaycastParams): Route
	return setmetatable({
		clearance = radius,
		params = params,
		agent = { AgentRadius = radius, AgentHeight = height, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 8 },
		points = {},
		index = 1,
		goal = Vector3.zero,
		searchedAt = 0,
		searching = false,
		version = 0,
		noWay = false,
	} :: Data, Route)
end

function Route.reset(self: Route)
	self.points = {}
	self.index = 1
	self.searchedAt = 0
	self.searching = false
	self.version += 1
	self.noWay = false
end

-- the pathfinder treats the radius loosely and can brush the walls: moves a point away from the ones around it
local function pushClear(self: Route, point: Vector3): Vector3
	for _ = 1, 3 do
		local push, closest = Vector3.zero, self.clearance
		for index = 1, 12 do
			local angle = index * math.pi / 6
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local hit = workspace:Raycast(point + Vector3.yAxis * FEELER_HEIGHT, direction * self.clearance, self.params)
			if hit and hit.Distance < closest then
				closest = hit.Distance
				push = direction * (hit.Distance - self.clearance)
			end
		end
		if closest > self.clearance - 0.5 then
			break
		end
		point += push
	end
	return point
end

local function search(self: Route, from: Vector3, goal: Vector3)
	self.searching = true
	self.searchedAt = os.clock()
	self.goal = goal
	local version = self.version
	local path = PathfindingService:CreatePath(self.agent)
	local ok = pcall(path.ComputeAsync, path, from, goal)
	if version ~= self.version then
		return
	end
	self.searching = false
	self.noWay = not ok or path.Status ~= Enum.PathStatus.Success
	self.points = {}
	self.index = 1
	if not self.noWay then
		local waypoints = path:GetWaypoints()
		for index, waypoint in waypoints do
			local clear = index <= CLEARED and index < #waypoints -- the goal stays where it is
			table.insert(self.points, if clear then pushClear(self, waypoint.Position) else waypoint.Position)
		end
	end
end

-- the next point to head for, or nil if there is none (still searching, or no way there)
function Route.follow(self: Route, position: Vector3, goal: Vector3): Vector3?
	local age = os.clock() - self.searchedAt
	if not self.searching and (age > REFRESH or (age > 0.25 and (goal - self.goal).Magnitude > STALE)) then
		task.spawn(search, self, position, goal)
	end
	local points = self.points
	while self.index < #points do
		local point, following = points[self.index], points[self.index + 1]
		local gap = (point - position) * HORIZONTAL
		-- also skips the points already left behind while it was searching
		if gap.Magnitude > REACHED and gap:Dot((following - point) * HORIZONTAL) > 0 then
			break
		elseif gap.Magnitude > REACHED * 3 then
			break
		end
		self.index += 1
	end
	return points[self.index]
end

return Route
