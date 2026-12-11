--!strict
-- ZoneService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/ZoneService
-- Závislosti: Shared/Config/MatchConfig
--
-- Bezpečná zóna je veľký priehľadný valec. Každá fáza má dve časti:
--   Hold   – zóna stojí, hráči majú čas presunúť sa,
--   Shrink – polomer sa plynulo zmenšuje na nový.
-- Kto je mimo valca (počíta sa iba vodorovná vzdialenosť od stredu),
-- dostáva každú sekundu poškodenie. Po každej fáze sa poškodenie zvýši.
--
-- Zónu zapína a vypína MatchService (Begin/Stop).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)

export type ZoneInfo = {
	center: Vector3,
	radius: number,
	targetRadius: number,
	timeLeft: number,
	shrinking: boolean,
	damage: number,
}

local ZoneService = {}

local active = false
local center = Vector3.zero
local radius = MatchConfig.ZoneStartRadius
local fromRadius = radius
local toRadius = radius
local phaseIndex = 1
local phaseTime = 0
local holding = true
local damage = MatchConfig.ZoneBaseDamage
local damageTimer = 0
local zonePart: Part? = nil
local getParticipants: () -> { Player } = function()
	return {}
end

local function updatePart()
	if not zonePart then
		return
	end
	local diameter = math.max(radius * 2, 1)
	-- Valec má os po X, preto ho otočíme o 90°, aby stál zvislo
	zonePart.Size = Vector3.new(MatchConfig.ZoneHeight, diameter, diameter)
	zonePart.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
end

local function createPart()
	local part = Instance.new("Part")
	part.Name = "SafeZone"
	part.Shape = Enum.PartType.Cylinder
	part.Material = Enum.Material.ForceField
	part.Color = Color3.fromRGB(90, 170, 255)
	part.Transparency = 0.3
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- nezachytí bomby ani strely
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = workspace
	zonePart = part
end

local function isOutside(position: Vector3): boolean
	local flat = Vector3.new(position.X - center.X, 0, position.Z - center.Z)
	return flat.Magnitude > radius
end

local function applyDamage()
	for _, player in getParticipants() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") and isOutside(root.Position) then
			humanoid:TakeDamage(damage)
		end
	end
end

local function step(dt: number)
	if not active then
		return
	end

	local phase = MatchConfig.ZonePhases[phaseIndex]
	if phase then
		phaseTime += dt
		if holding then
			if phaseTime >= phase.Hold then
				holding = false
				phaseTime = 0
				fromRadius = radius
				toRadius = MatchConfig.ZoneStartRadius * phase.Radius
			end
		else
			local alpha = math.clamp(phaseTime / phase.Shrink, 0, 1)
			radius = fromRadius + (toRadius - fromRadius) * alpha
			updatePart()
			if alpha >= 1 then
				damage = phase.Damage
				phaseIndex += 1
				phaseTime = 0
				holding = true
			end
		end
	end

	damageTimer += dt
	if damageTimer >= 1 then
		damageTimer -= 1
		applyDamage()
	end
end

-- participants: funkcia, ktorá vráti zoznam ešte živých hráčov zápasu
function ZoneService.Begin(zoneCenter: Vector3, participants: () -> { Player })
	center = zoneCenter
	radius = MatchConfig.ZoneStartRadius
	fromRadius = radius
	toRadius = radius
	phaseIndex = 1
	phaseTime = 0
	holding = true
	damage = MatchConfig.ZoneBaseDamage
	damageTimer = 0
	getParticipants = participants
	if not zonePart then
		createPart()
	end
	updatePart()
	active = true
end

function ZoneService.Stop()
	active = false
	if zonePart then
		zonePart:Destroy()
		zonePart = nil
	end
end

function ZoneService.GetInfo(): ZoneInfo?
	if not active then
		return nil
	end
	local phase = MatchConfig.ZonePhases[phaseIndex]
	local timeLeft = 0
	if phase then
		timeLeft = if holding then phase.Hold - phaseTime else phase.Shrink - phaseTime
	end
	return {
		center = center,
		radius = radius,
		targetRadius = if holding and phase then MatchConfig.ZoneStartRadius * phase.Radius else toRadius,
		timeLeft = math.max(0, timeLeft),
		shrinking = not holding,
		damage = damage,
	}
end

function ZoneService.Init() end

function ZoneService.Start()
	RunService.Heartbeat:Connect(step)
end

return ZoneService
