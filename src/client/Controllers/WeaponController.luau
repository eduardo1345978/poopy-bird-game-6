--!strict
-- WeaponController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/WeaponController
-- Závislosti: Shared/Config/WeaponConfig, Controllers/InputController,
--             Remotes Fire, Reload, CycleWeapon, WeaponState, ShotFired
--
-- Mierenie: lúč zo stredu obrazovky (tam je zameriavač v HUD).
-- Kam lúč dopadne, ten bod pošleme serveru. Server rozhodne o zvyšku.
-- Automatická zbraň: kým držíš tlačidlo, každý snímok skúsime vystreliť,
-- ale najviac FireRate-krát za sekundu.
-- Stopu strely kreslíme pre VŠETKY výstrely, ktoré server ohlási (aj cudzie).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local InputController = require(script.Parent.InputController)

export type WeaponState = {
	weaponId: string,
	weapon: string,
	ammo: number,
	magazine: number,
	reloading: boolean,
	unlocked: string?,
}

local WeaponController = {}

local player = Players.LocalPlayer
local fireEvent: RemoteEvent
local reloadEvent: RemoteEvent
local cycleEvent: RemoteEvent
local state: WeaponState? = nil
local stateListeners: { (WeaponState) -> () } = {}
local lastShot = -math.huge

local AIM_DISTANCE = 1000

local function getAimPoint(): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local viewport = camera.ViewportSize
	local ray = camera:ViewportPointToRay(viewport.X / 2, viewport.Y / 2)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if player.Character then { player.Character } else {}

	local result = workspace:Raycast(ray.Origin, ray.Direction * AIM_DISTANCE, params)
	return if result then result.Position else ray.Origin + ray.Direction * AIM_DISTANCE
end

local function tryFire()
	local current = state
	if not current or current.reloading then
		return
	end
	local weapon = WeaponConfig.Weapons[current.weaponId]
	if not weapon then
		return
	end
	local now = os.clock()
	if now - lastShot < 1 / weapon.FireRate then
		return
	end
	if current.ammo <= 0 then
		reloadEvent:FireServer()
		return
	end
	local target = getAimPoint()
	if target then
		lastShot = now
		fireEvent:FireServer(target)
	end
end

local function drawTracer(from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	if length < 0.1 then
		return
	end
	local tracer = Instance.new("Part")
	tracer.Name = "Tracer"
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CanQuery = false
	tracer.CanTouch = false
	tracer.Material = Enum.Material.Neon
	tracer.Color = Color3.fromRGB(255, 220, 120)
	tracer.Size = Vector3.new(0.1, 0.1, length)
	tracer.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	tracer.Parent = workspace.CurrentCamera -- iba lokálny efekt, nereplikuje sa
	Debris:AddItem(tracer, 0.06)
end

function WeaponController.Init()
	local remotes = ReplicatedStorage.Shared:WaitForChild("Remotes")
	fireEvent = remotes:WaitForChild("Fire") :: RemoteEvent
	reloadEvent = remotes:WaitForChild("Reload") :: RemoteEvent
	cycleEvent = remotes:WaitForChild("CycleWeapon") :: RemoteEvent

	local weaponState = remotes:WaitForChild("WeaponState") :: RemoteEvent
	weaponState.OnClientEvent:Connect(function(newState: WeaponState)
		state = newState
		for _, listener in stateListeners do
			task.spawn(listener, newState)
		end
	end)

	local shotFired = remotes:WaitForChild("ShotFired") :: RemoteEvent
	shotFired.OnClientEvent:Connect(drawTracer)
end

function WeaponController.Start()
	InputController.OnPressed("Fire", tryFire)
	InputController.OnPressed("Reload", function()
		reloadEvent:FireServer()
	end)
	InputController.OnPressed("CycleWeapon", function()
		cycleEvent:FireServer()
	end)

	-- Automatická streľba pri držaní tlačidla
	RunService.Heartbeat:Connect(function()
		local current = state
		if not current or not InputController.IsHeld("Fire") then
			return
		end
		local weapon = WeaponConfig.Weapons[current.weaponId]
		if weapon and weapon.Automatic then
			tryFire()
		end
	end)
end

function WeaponController.GetState(): WeaponState?
	return state
end

function WeaponController.OnStateChanged(listener: (WeaponState) -> ())
	table.insert(stateListeners, listener)
	if state then
		task.spawn(listener, state)
	end
end

return WeaponController
