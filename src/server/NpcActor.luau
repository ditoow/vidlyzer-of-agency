--!strict
-- Satu tokoh NPC: berjalan, duduk, memegang barang, dan berbicara.
-- Tidak tahu soal jadwal; urutan kegiatan diatur NpcDirector.

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local NpcScript = require(ReplicatedStorage.Shared.NpcScript)

local WALK_SPEED = 8
local WALK_ANIMATION_SPEED = 6.4 -- kecepatan jalan saat animasi walk bawaan diputar 1x
local ARRIVE_DISTANCE = 1.1
local WAYPOINT_SPACING = 5
local MAX_PATH_ATTEMPTS = 3
local UPPER_FLOOR_Y = 12
local STAIR_LANE = 2.6

export type Stairs = { bottom: Vector3, top: Vector3 }
export type Prop = "Cup" | "Book"

local NpcActor = {}
NpcActor.__index = NpcActor

NpcActor.COLLISION_GROUP = "VidlyNpc"
NpcActor.FURNITURE_LABEL = "Furniture"

type Fields = {
	name: string,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	tracks: { [string]: AnimationTrack },
	stairs: Stairs,
	seat: Seat?,
	approach: Vector3?,
	prop: Model?,
	sayCount: number,
}
export type Actor = typeof(setmetatable({} :: Fields, NpcActor))

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function loadModel(member: NpcScript.CastMember): Model
	local folder = ServerStorage:FindFirstChild("VidlyNpc")
	local saved = folder and folder:FindFirstChild(member.name)
	if saved and saved:IsA("Model") then
		return saved:Clone()
	end
	return Players:CreateHumanoidModelFromUserIdAsync(member.userId)
end

-- Animasi diambil dari skrip Animate bawaan avatar, jadi gaya jalan tiap tokoh tetap berbeda.
local TRACK_PRIORITIES = {
	idle = Enum.AnimationPriority.Idle,
	walk = Enum.AnimationPriority.Movement,
	sit = Enum.AnimationPriority.Movement,
	toolnone = Enum.AnimationPriority.Action,
}

local function loadTracks(model: Model, humanoid: Humanoid): { [string]: AnimationTrack }
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local source = model:FindFirstChild("Animate")
	local tracks: { [string]: AnimationTrack } = {}
	for name, priority in TRACK_PRIORITIES do
		local holder = source and source:FindFirstChild(name)
		local animation = holder and holder:FindFirstChildOfClass("Animation")
		if animation then
			local track = animator:LoadAnimation(animation)
			track.Priority = priority
			track.Looped = true
			tracks[name] = track
		end
	end
	return tracks
end

function NpcActor.new(member: NpcScript.CastMember, stairs: Stairs): Actor
	local model = loadModel(member)
	model.Name = member.name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 0
	humanoid.BreakJointsOnDeath = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	-- Tanpa ini NPC otomatis duduk setiap kali menyenggol kursi saat lewat.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = NpcActor.COLLISION_GROUP
		end
	end
	CollectionService:AddTag(model, NpcScript.CHARACTER_TAG)
	CollectionService:AddTag(model, NpcScript.SPEAKER_TAG)

	return setmetatable(
		{
			name = member.name,
			model = model,
			humanoid = humanoid,
			root = root,
			tracks = {},
			stairs = stairs,
			sayCount = 0,
		} :: Fields,
		NpcActor
	)
end

function NpcActor.enter(self: Actor, floorPosition: Vector3, parent: Instance)
	local height = self.humanoid.HipHeight + self.root.Size.Y / 2
	self.model:PivotTo(CFrame.new(floorPosition + Vector3.new(0, height, 0)))
	self.model.Parent = parent
	self.root:SetNetworkOwner(nil)
	if next(self.tracks) == nil then
		self.tracks = loadTracks(self.model, self.humanoid)
	end
	self:play("idle")
end

function NpcActor.leaveWorld(self: Actor)
	self:drop()
	self:setPose("")
	self.seat = nil
	self.humanoid.Sit = false
	for _, track in self.tracks do
		track:Stop(0)
	end
	self.model.Parent = nil
end

function NpcActor.play(self: Actor, name: string, speed: number?)
	local track = self.tracks[name]
	if not track then
		return
	end
	if not track.IsPlaying then
		track:Play(0.25)
	end
	track:AdjustSpeed(speed or 1)
end

function NpcActor.stop(self: Actor, name: string)
	local track = self.tracks[name]
	if track and track.IsPlaying then
		track:Stop(0.25)
	end
end

function NpcActor.setPose(self: Actor, pose: string)
	self.model:SetAttribute(NpcScript.POSE_ATTRIBUTE, pose)
end

function NpcActor.say(self: Actor, text: string)
	self.sayCount += 1
	self.model:SetAttribute(NpcScript.SAY_ATTRIBUTE, `{self.sayCount}|{text}`)
end

function NpcActor.face(self: Actor, target: Vector3)
	local from = self.root.CFrame
	local direction = flat(target - from.Position)
	if direction.Magnitude < 0.05 then
		return
	end
	local goal = CFrame.lookAt(from.Position, from.Position + direction)
	for step = 1, 8 do
		self.model:PivotTo(from:Lerp(goal, step / 8))
		task.wait()
	end
end

-- Berjalan lurus ke satu titik. Mengembalikan false bila tertahan.
function NpcActor.moveStraight(self: Actor, target: Vector3): boolean
	local distance = flat(target - self.root.Position).Magnitude
	local deadline = os.clock() + distance / WALK_SPEED * 1.6 + 1.5
	self.humanoid.WalkSpeed = WALK_SPEED
	self:play("walk", WALK_SPEED / WALK_ANIMATION_SPEED)
	self.humanoid:MoveTo(target)
	local refreshed = os.clock()
	while os.clock() < deadline do
		if flat(target - self.root.Position).Magnitude <= ARRIVE_DISTANCE then
			return true
		end
		-- MoveTo berhenti sendiri setelah 8 detik; perbarui untuk rute panjang seperti tangga.
		if os.clock() - refreshed > 6 then
			refreshed = os.clock()
			self.humanoid:MoveTo(target)
		end
		task.wait()
	end
	return false
end

function NpcActor.halt(self: Actor)
	self.humanoid:MoveTo(self.root.Position)
	self.humanoid.WalkSpeed = 0
	self:stop("walk")
end

local function findPath(from: Vector3, to: Vector3): { PathWaypoint }?
	-- Rute dengan lompatan hanya cadangan; langkah setinggi panggung tetap bisa dinaiki biasa.
	for _, canJump in { false, true } do
		local path = PathfindingService:CreatePath({
			AgentRadius = 1.3,
			AgentHeight = 5,
			AgentCanJump = canJump,
			WaypointSpacing = WAYPOINT_SPACING,
			Costs = { [NpcActor.FURNITURE_LABEL] = math.huge },
		})
		local ok = pcall(path.ComputeAsync, path, from, to)
		if ok and path.Status == Enum.PathStatus.Success then
			return path:GetWaypoints()
		end
	end
	return nil
end

function NpcActor.walkOnFloor(self: Actor, target: Vector3): boolean
	for _ = 1, MAX_PATH_ATTEMPTS do
		local waypoints = findPath(self.root.Position, target)
		if not waypoints then
			return false
		end
		local arrived = true
		for index = 2, #waypoints do
			if not self:moveStraight(waypoints[index].Position) then
				arrived = false
				break
			end
		end
		if arrived then
			return true
		end
	end
	return false
end

-- Pathfinding Roblox menganggap tangga bunga matahari buntu, jadi tangga dilewati lurus.
function NpcActor.climb(self: Actor, up: boolean): boolean
	local lane = Vector3.new(if up then STAIR_LANE else -STAIR_LANE, 0, 0)
	local first = (if up then self.stairs.bottom else self.stairs.top) + lane
	local last = (if up then self.stairs.top else self.stairs.bottom) + lane
	return self:walkOnFloor(first) and self:moveStraight(last)
end

function NpcActor.walkTo(self: Actor, target: Vector3): boolean
	local isUp = self.root.Position.Y > UPPER_FLOOR_Y
	local wantsUp = target.Y > UPPER_FLOOR_Y
	local ok = (isUp == wantsUp or self:climb(wantsUp)) and self:walkOnFloor(target)
	self:halt()
	return ok
end

local function floorBelow(position: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = CollectionService:GetTagged(NpcScript.CHARACTER_TAG)
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position, Vector3.new(0, -5, 0), params)
	return hit and hit.Position
end

-- Titik berdiri di samping, belakang, atau depan kursi yang lantainya benar-benar kosong.
local function approachPoints(seat: Seat): { Vector3 }
	local points = {}
	local offsets =
		{ Vector3.new(2.7, 1, 0), Vector3.new(-2.7, 1, 0), Vector3.new(0, 1, 3), Vector3.new(0, 1, -2.9) }
	for _, offset in offsets do
		local floor = floorBelow(seat.CFrame:PointToWorldSpace(offset))
		if floor and floor.Y < seat.Position.Y - 0.8 then
			table.insert(points, floor + Vector3.new(0, 1, 0))
		end
	end
	return points
end

-- Mengembalikan false bila kursi tak terjangkau atau keburu diduduki pemain.
function NpcActor.sitAt(self: Actor, seat: Seat): boolean
	for _, point in approachPoints(seat) do
		if self:walkTo(point) then
			if seat.Occupant then
				return false
			end
			self.approach = point
			self.seat = seat
			self.humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
			seat:Sit(self.humanoid)
			self:play("sit")
			return true
		end
	end
	return false
end

function NpcActor.stand(self: Actor)
	local seat = self.seat
	if not seat then
		return
	end
	self.seat = nil
	self:setPose("")
	self:drop()
	self.humanoid.Sit = false
	self.humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	self:stop("sit")
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	local point = self.approach or seat.Position + Vector3.new(0, 2, 0)
	self.approach = nil
	local feet = floorBelow(point + Vector3.new(0, 1, 0)) or point
	local height = self.humanoid.HipHeight + self.root.Size.Y / 2
	self.model:PivotTo(CFrame.new(feet + Vector3.new(0, height, 0)) * seat.CFrame.Rotation)
	self.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function addPiece(model: Model, shape: Enum.PartType, size: Vector3, color: Color3, cframe: CFrame)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = cframe
	part.Parent = model
	local primary = model.PrimaryPart
	if primary then
		-- Weld dengan offset eksplisit: WeldConstraint baru mengunci jarak setelah masuk workspace.
		local weld = Instance.new("Weld")
		weld.Part0 = primary
		weld.Part1 = part
		weld.C0 = primary.CFrame:ToObjectSpace(cframe)
		weld.Parent = part
	else
		model.PrimaryPart = part
	end
end

local CUP_ROTATION = CFrame.Angles(0, 0, math.pi / 2) -- silinder Roblox memanjang di sumbu X
local CUP_HEIGHT = 0.8

local function buildProp(kind: Prop): (Model, CFrame)
	local model = Instance.new("Model")
	model.Name = kind
	local cream = Color3.fromRGB(255, 248, 238)
	if kind == "Cup" then
		local cylinder = Enum.PartType.Cylinder
		addPiece(model, cylinder, Vector3.new(CUP_HEIGHT, 0.56, 0.56), cream, CUP_ROTATION)
		addPiece(model, cylinder, Vector3.new(0.32, 0.6, 0.6), Color3.fromRGB(139, 74, 43), CUP_ROTATION)
		local lid = CFrame.new(0, CUP_HEIGHT / 2, 0) * CUP_ROTATION
		addPiece(model, cylinder, Vector3.new(0.1, 0.62, 0.62), Color3.fromRGB(42, 32, 57), lid)
		-- Tegak lurus telapak, supaya gelas tegak saat lengan bawah mendatar.
		return model, CFrame.new(0, -0.2, -0.3) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	local block = Enum.PartType.Block
	addPiece(model, block, Vector3.new(1.5, 0.08, 1.05), Color3.fromRGB(72, 96, 190), CFrame.identity)
	addPiece(model, block, Vector3.new(1.38, 0.1, 0.95), cream, CFrame.new(0, 0.07, 0))
	return model, CFrame.new(-0.75, -0.2, -0.35) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Adds the same simple prop to an opted-in player character without taking ownership of it.
function NpcActor.attachProp(model: Model, kind: Prop): Model?
	local hand = model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local prop, grip = buildProp(kind)
	local primary = prop.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Name = "Grip"
	weld.Part0 = hand
	weld.Part1 = primary
	weld.C0 = grip
	weld.C1 = primary.CFrame:Inverse()
	weld.Parent = primary
	prop.Parent = model
	return prop
end

function NpcActor.hold(self: Actor, kind: Prop)
	self:drop()
	local hand = self.model:FindFirstChild("RightHand") :: BasePart
	local prop, grip = buildProp(kind)
	local primary = prop.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Name = "Grip"
	weld.Part0 = hand
	weld.Part1 = primary
	weld.C0 = grip
	weld.C1 = primary.CFrame:Inverse()
	weld.Parent = primary
	prop.Parent = self.model
	self.prop = prop
	if kind == "Cup" then
		self:play("toolnone")
	end
end

function NpcActor.drop(self: Actor)
	if self.prop then
		self.prop:Destroy()
		self.prop = nil
	end
	self:stop("toolnone")
end

-- Menaruh gelas di meja depan kursi. Kalau tidak ada meja, gelas tetap dipegang.
function NpcActor.placeCup(self: Actor)
	local seat, prop = self.seat, self.prop
	if not seat or not prop then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { self.model }
	-- Sisakan tempat untuk laptop dan gelas bawaan di meja tim.
	local offset = if seat.Parent and seat.Parent.Name == "Team for 10"
		then Vector3.new(1.9, 2.6, -1.65)
		else Vector3.new(1.35, 2.6, -2.1)
	local origin = seat.CFrame:PointToWorldSpace(offset)
	local hit = workspace:Raycast(origin, Vector3.new(0, -2.4, 0), params)
	if not hit then
		return
	end
	local primary = prop.PrimaryPart :: BasePart
	local grip = primary:FindFirstChild("Grip")
	if grip then
		grip:Destroy()
	end
	primary.Anchored = true
	prop:PivotTo(CFrame.new(hit.Position + Vector3.new(0, CUP_HEIGHT / 2, 0)) * CUP_ROTATION)
	self:stop("toolnone")
end

return NpcActor
