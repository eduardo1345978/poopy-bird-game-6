--!strict
-- WeaponService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/WeaponService
-- Závislosti: Shared/Config/WeaponConfig, RemoteService
--
-- Ako funguje výstrel:
--   1. Klient pošle iba bod, kam mieri (Vector3).
--   2. Server overí: má hráč náboje? nenabíja? nestrieľa rýchlejšie, ako zbraň dovolí?
--   3. Server sám vystrelí lúč z postavy hráča smerom k tomu bodu (+ rozptyl)
--      a ak trafí inú postavu, ubere jej životy.
--   4. Všetkým klientom pošle „ShotFired“, aby nakreslili stopu strely.
-- Klient teda nikdy nerozhoduje o poškodení – iba o tom, kam mieri.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local RemoteService = require(script.Parent.RemoteService)

type State = {
	weapon: string,
	ammo: number,
	reloading: boolean,
	lastShot: number,
}

local WeaponService = {}

local states: { [Player]: State } = {}
local weaponStateEvent: RemoteEvent
local shotFiredEvent: RemoteEvent
local random = Random.new()

local function getWeapon(state: State): WeaponConfig.Weapon
	return WeaponConfig.Weapons[state.weapon]
end

local function sendState(player: Player, state: State)
	local weapon = getWeapon(state)
	weaponStateEvent:FireClient(player, {
		weapon = weapon.DisplayName,
		ammo = state.ammo,
		magazine = weapon.Magazine,
		reloading = state.reloading,
	})
end

local function giveWeapon(player: Player, weaponName: string)
	local weapon = WeaponConfig.Weapons[weaponName]
	if not weapon then
		warn("[WeaponService] Neznáma zbraň: " .. weaponName)
		return
	end
	local state: State = {
		weapon = weaponName,
		ammo = weapon.Magazine,
		reloading = false,
		lastShot = -math.huge,
	}
	states[player] = state
	sendState(player, state)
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
	local weapon = getWeapon(state)
	if state.ammo >= weapon.Magazine then
		return
	end
	state.reloading = true
	sendState(player, state)

	task.delay(weapon.ReloadTime, function()
		-- Hráč mohol medzitým odísť alebo dostať inú zbraň
		if states[player] ~= state then
			return
		end
		state.ammo = weapon.Magazine
		state.reloading = false
		sendState(player, state)
	end)
end

local function onFire(player: Player, target: unknown)
	local state = states[player]
	if not state or state.reloading or not isValidPoint(target) then
		return
	end
	local weapon = getWeapon(state)

	local now = os.clock()
	if now - state.lastShot < (1 / weapon.FireRate) * WeaponConfig.FireRateTolerance then
		return
	end
	if state.ammo <= 0 then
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

	state.ammo -= 1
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
			victim:TakeDamage(weapon.Damage)
		end
	end

	shotFiredEvent:FireAllClients(origin, hitPosition, player.UserId)
	sendState(player, state)
end

function WeaponService.Init() end

function WeaponService.Start()
	weaponStateEvent = RemoteService.GetEvent("WeaponState")
	shotFiredEvent = RemoteService.GetEvent("ShotFired")
	RemoteService.GetEvent("Fire").OnServerEvent:Connect(onFire)
	RemoteService.GetEvent("Reload").OnServerEvent:Connect(startReload)

	local function setup(player: Player)
		-- Pri každom (re)spawne plný zásobník štartovej zbrane
		player.CharacterAdded:Connect(function()
			giveWeapon(player, WeaponConfig.StartingWeapon)
		end)
		if player.Character then
			giveWeapon(player, WeaponConfig.StartingWeapon)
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

-- Neskôr ho zavolá systém odomykania (napr. po 10 zásahoch áut)
WeaponService.GiveWeapon = giveWeapon

return WeaponService
