--!strict
-- BombService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/BombService
-- Závislosti: Shared/Config/BombConfig, RemoteService, ScoreService
-- Zmluva: autá sú Model s tagom „Car“ a atribútmi VehicleId, PointValue
--
-- Prečo bombu simuluje server:
--   Klient pošle iba „chcem zhodiť bombu“. Odkiaľ padá, ako letí a čo trafí,
--   počíta server sám. Podvodník tak nemôže poslať „trafil som 100 áut“.
--
-- Simulácia: každý snímok posunieme bombu o (rýchlosť × čas) a gravitáciou
-- zvýšime rýchlosť nadol. Medzi starou a novou polohou pošleme lúč (raycast).
-- Keď lúč niečo pretne, bomba dopadla. Lúč namiesto kolízií používame preto,
-- lebo rýchla malá guľa by inak mohla „preskočiť“ tenkú strechu auta.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BombConfig = require(ReplicatedStorage.Shared.Config.BombConfig)
local RemoteService = require(script.Parent.RemoteService)
local ScoreService = require(script.Parent.ScoreService)

type Bomb = {
	part: BasePart,
	owner: Player,
	position: Vector3,
	velocity: Vector3,
	age: number,
	params: RaycastParams,
}

local BombService = {}

local bombs: { Bomb } = {}
local lastDrop: { [Player]: number } = {}
local lastCarHit: { [Player]: { [string]: number } } = {}
local effectsFolder: Folder
local bombHitEvent: RemoteEvent

-- Ak Vývojár A pripraví vlastný model (Assets/Projectiles/Bomb, Assets/VFX/BombSplat),
-- použijeme ho. Inak jednoduchú náhradu.
local function findAsset(folderName: string, assetName: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(folderName)
	return folder and folder:FindFirstChild(assetName)
end

local function makeBombPart(): BasePart
	local template = findAsset("Projectiles", "Bomb")
	if template and template:IsA("BasePart") then
		local clone = template:Clone()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanQuery = false
		return clone
	end
	local part = Instance.new("Part")
	part.Name = "Bomb"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(0.8, 0.8, 0.8)
	part.Color = Color3.fromRGB(240, 240, 230)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- aby ju netrafili iné lúče (napr. strely)
	part.CanTouch = false
	return part
end

local function spawnSplat(position: Vector3, normal: Vector3)
	-- Natočíme fľak tak, aby jeho os Y mierila von z povrchu
	local cframe = CFrame.lookAt(position, position + normal) * CFrame.Angles(math.rad(-90), 0, 0)
	local template = findAsset("VFX", "BombSplat")
	local splat: Instance
	if template and (template:IsA("BasePart") or template:IsA("Model")) then
		splat = template:Clone()
		if splat:IsA("Model") then
			splat:PivotTo(cframe)
		elseif splat:IsA("BasePart") then
			splat.CFrame = cframe
		end
	else
		local part = Instance.new("Part")
		part.Name = "BombSplat"
		part.Shape = Enum.PartType.Cylinder
		-- Valec má os po X, preto ho otočíme, aby ležal naplocho
		part.Size = Vector3.new(0.05, BombConfig.SplatSize, BombConfig.SplatSize)
		part.CFrame = cframe * CFrame.Angles(0, 0, math.rad(90))
		part.Color = Color3.fromRGB(235, 235, 220)
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		splat = part
	end
	splat.Parent = effectsFolder
	Debris:AddItem(splat, BombConfig.SplatLifetime)
end

-- Je zasiahnutá časť súčasťou auta? Ideme po rodičoch hore až po Workspace.
local function findCar(instance: Instance): Model?
	local current: Instance? = instance
	while current and current ~= workspace do
		if current:IsA("Model") and CollectionService:HasTag(current, "Car") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function onImpact(bomb: Bomb, result: RaycastResult)
	spawnSplat(result.Position, result.Normal)

	local car = findCar(result.Instance)
	local vehicleId: string? = nil
	local gained = 0

	if car then
		local id = car:GetAttribute("VehicleId")
		vehicleId = if typeof(id) == "string" then id else car:GetFullName()
		local perCar = lastCarHit[bomb.owner]
		if perCar and bomb.owner.Parent then
			local now = os.clock()
			local last = perCar[vehicleId :: string] or -math.huge
			if now - last >= BombConfig.SameCarCooldown then
				perCar[vehicleId :: string] = now
				gained = ScoreService.AddCarHit(bomb.owner, car)
			end
		end
	end

	bombHitEvent:FireAllClients(result.Position, result.Normal, vehicleId, bomb.owner.UserId, gained)
end

local function onDropRequest(player: Player)
	local now = os.clock()
	if now - (lastDrop[player] or -math.huge) < BombConfig.Cooldown then
		return -- príliš skoro, ignorujeme
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	lastDrop[player] = now

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Model, effectsFolder }

	local start = root.Position - Vector3.new(0, BombConfig.SpawnOffset, 0)
	local part = makeBombPart()
	part.Position = start
	part.Parent = effectsFolder

	table.insert(bombs, {
		part = part,
		owner = player,
		position = start,
		velocity = root.AssemblyLinearVelocity * BombConfig.InheritVelocity
			- Vector3.new(0, BombConfig.InitialDownSpeed, 0),
		age = 0,
		params = params,
	})
end

local function step(dt: number)
	local gravity = Vector3.new(0, -workspace.Gravity * BombConfig.GravityScale, 0)
	-- Ideme odzadu, aby sme mohli bezpečne mazať prvky zo zoznamu
	for i = #bombs, 1, -1 do
		local bomb = bombs[i]
		bomb.age += dt
		bomb.velocity += gravity * dt
		local move = bomb.velocity * dt
		local result = workspace:Raycast(bomb.position, move, bomb.params)

		if result then
			onImpact(bomb, result)
			bomb.part:Destroy()
			table.remove(bombs, i)
		elseif bomb.age > BombConfig.MaxLifetime then
			bomb.part:Destroy()
			table.remove(bombs, i)
		else
			bomb.position += move
			bomb.part.Position = bomb.position
		end
	end
end

function BombService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	effectsFolder = folder
end

function BombService.Start()
	bombHitEvent = RemoteService.GetEvent("BombHit")
	RemoteService.GetEvent("DropBomb").OnServerEvent:Connect(onDropRequest)

	Players.PlayerAdded:Connect(function(player)
		lastCarHit[player] = {}
	end)
	for _, player in Players:GetPlayers() do
		lastCarHit[player] = lastCarHit[player] or {}
	end
	Players.PlayerRemoving:Connect(function(player)
		lastDrop[player] = nil
		lastCarHit[player] = nil
	end)

	RunService.Heartbeat:Connect(step)
end

return BombService
