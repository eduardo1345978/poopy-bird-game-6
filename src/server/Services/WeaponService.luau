--!strict
-- WeaponService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/WeaponService
-- Závislosti: Shared/Config/WeaponConfig, RemoteService, ScoreService
--
-- Ako funguje výstrel:
--   1. Klient pošle iba bod, kam mieri (Vector3).
--   2. Server overí: má hráč náboje? nenabíja? nestrieľa rýchlejšie, ako zbraň dovolí?
--   3. Server sám vystrelí lúč z postavy hráča smerom k tomu bodu (+ rozptyl)
--      a ak trafí inú postavu, ubere jej životy.
--   4. Všetkým klientom pošle „ShotFired“, aby nakreslili stopu strely.
--
-- Inventár: každý hráč vlastní zoznam zbraní a každá má vlastné náboje
-- (inak by sa prepnutím dal obísť nábojový limit).
-- Odomykanie: po X zásahoch áut v zápase (WeaponConfig.UnlockHits) dostane
-- hráč novú zbraň a hneď ju má v ruke.
--
-- Útočníka si zapíšeme do atribútu obete („LastAttacker“), aby MatchService
-- vedel, komu pripísať elimináciu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local RemoteService = require(script.Parent.RemoteService)
local ScoreService = require(script.Parent.ScoreService)

type State = {
	owned: { string },
	ammo: { [string]: number },
	current: string,
	reloading: boolean,
	reloadToken: number, -- zmení sa pri prepnutí zbrane = zruší rozbehnuté nabíjanie
	lastShot: number,
}

local WeaponService = {}

local states: { [Player]: State } = {}
local weaponStateEvent: RemoteEvent
local shotFiredEvent: RemoteEvent
local random = Random.new()

local function sendState(player: Player, state: State, unlocked: string?)
	local weapon = WeaponConfig.Weapons[state.current]
	weaponStateEvent:FireClient(player, {
		weaponId = state.current,
		weapon = weapon.DisplayName,
		ammo = state.ammo[state.current],
		magazine = weapon.Magazine,
		reloading = state.reloading,
		unlocked = unlocked,
	})
end

function WeaponService.ResetLoadout(player: Player)
	local start = WeaponConfig.StartingWeapon
	local state: State = {
		owned = { start },
		ammo = { [start] = WeaponConfig.Weapons[start].Magazine },
		current = start,
		reloading = false,
		reloadToken = 0,
		lastShot = -math.huge,
	}
	states[player] = state
	sendState(player, state)
end

function WeaponService.GiveWeapon(player: Player, weaponId: string, equip: boolean?)
	local state = states[player]
	local weapon = WeaponConfig.Weapons[weaponId]
	if not state or not weapon or table.find(state.owned, weaponId) then
		return
	end
	table.insert(state.owned, weaponId)
	state.ammo[weaponId] = weapon.Magazine
	if equip then
		state.current = weaponId
		state.reloading = false
		state.reloadToken += 1
	end
	sendState(player, state, weapon.DisplayName)
end

-- Kontrola, že klient poslal skutočný bod, nie nezmysel (NaN, nekonečno)
local function isValidPoint(value: unknown): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local v = value :: Vector3
	return v == v and v.Magnitude < 1e6 -- NaN sa nerovná sám sebe
end

local function startReload(player: Player)
	local state = states[player]
	if not state or state.reloading then
		return
	end
	local weaponId = state.current
	local weapon = WeaponConfig.Weapons[weaponId]
	if state.ammo[weaponId] >= weapon.Magazine then
		return
	end
	state.reloading = true
	state.reloadToken += 1
	local token = state.reloadToken
	sendState(player, state)

	task.delay(weapon.ReloadTime, function()
		-- Hráč mohol odísť, zomrieť (nový inventár) alebo prepnúť zbraň
		if states[player] ~= state or state.reloadToken ~= token then
			return
		end
		state.ammo[weaponId] = weapon.Magazine
		state.reloading = false
		sendState(player, state)
	end)
end

local function cycleWeapon(player: Player)
	local state = states[player]
	if not state or #state.owned < 2 then
		return
	end
	-- Ďalšia vlastnená zbraň v poradí WeaponConfig.Order
	local ordered = {}
	for _, id in WeaponConfig.Order do
		if table.find(state.owned, id) then
			table.insert(ordered, id)
		end
	end
	local index = table.find(ordered, state.current) or 0
	state.current = ordered[index % #ordered + 1]
	state.reloading = false
	state.reloadToken += 1
	sendState(player, state)
end

local function onFire(player: Player, target: unknown)
	local state = states[player]
	if not state or state.reloading or not isValidPoint(target) then
		return
	end
	local weapon = WeaponConfig.Weapons[state.current]

	local now = os.clock()
	if now - state.lastShot < (1 / weapon.FireRate) * WeaponConfig.FireRateTolerance then
		return
	end
	if state.ammo[state.current] <= 0 then
		startReload(player)
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end

	-- Strieľame z postavy, nie z kamery klienta (tú server nepozná)
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local aim = (target :: Vector3) - origin
	if aim.Magnitude < 0.1 then
		return
	end

	state.ammo[state.current] -= 1
	state.lastShot = now

	-- Rozptyl: smer mierne náhodne vychýlime
	local spread = math.rad(weapon.Spread)
	local direction = (
		CFrame.lookAt(origin, origin + aim)
		* CFrame.Angles(random:NextNumber(-spread, spread), random:NextNumber(-spread, spread), 0)
	).LookVector

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Model }

	local result = workspace:Raycast(origin, direction * weapon.Range, params)
	local hitPosition = if result then result.Position else origin + direction * weapon.Range

	if result then
		local model = result.Instance:FindFirstAncestorOfClass("Model")
		local victim = model and model:FindFirstChildOfClass("Humanoid")
		if victim and victim.Health > 0 then
			victim:SetAttribute("LastAttacker", player.UserId)
			victim:SetAttribute("LastAttackTime", now)
			victim:TakeDamage(weapon.Damage)
		end
	end

	shotFiredEvent:FireAllClients(origin, hitPosition, player.UserId)
	sendState(player, state)
end

local function onHitRegistered(player: Player, hits: number)
	for _, id in WeaponConfig.Order do
		local weapon = WeaponConfig.Weapons[id]
		if weapon.UnlockHits > 0 and hits >= weapon.UnlockHits then
			WeaponService.GiveWeapon(player, id, true)
		end
	end
end

function WeaponService.Init() end

function WeaponService.Start()
	weaponStateEvent = RemoteService.GetEvent("WeaponState")
	shotFiredEvent = RemoteService.GetEvent("ShotFired")
	RemoteService.GetEvent("Fire").OnServerEvent:Connect(onFire)
	RemoteService.GetEvent("Reload").OnServerEvent:Connect(startReload)
	RemoteService.GetEvent("CycleWeapon").OnServerEvent:Connect(cycleWeapon)
	ScoreService.HitRegistered:Connect(onHitRegistered)

	local function setup(player: Player)
		-- Pri každom (re)spawne iba štartová zbraň s plným zásobníkom
		player.CharacterAdded:Connect(function()
			WeaponService.ResetLoadout(player)
		end)
		if player.Character then
			WeaponService.ResetLoadout(player)
		end
	end
	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		setup(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
end

return WeaponService
