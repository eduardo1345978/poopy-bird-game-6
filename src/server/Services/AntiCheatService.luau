--!strict
-- AntiCheatService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/AntiCheatService
-- Závislosti: Shared/Config/FlightConfig
--
-- Postavu hráča fyzikálne riadi jeho vlastný počítač (klient). Upravený klient
-- by teda mohol lietať 10× rýchlejšie. Server preto pravidelne meria, o koľko
-- sa postava posunula, a vypočíta rýchlosť = vzdialenosť / čas.
--
-- Pravidlá:
--   - Meriame vodorovnú rýchlosť a rýchlosť NAHOR. Pád nadol nemeriame,
--     lebo pád z výšky môže byť legálne veľmi rýchly.
--   - Jedno podozrivé meranie nič neznamená (lag). Až AntiCheatStrikes po sebe
--     vrátia hráča na poslednú overenú pozíciu („gumička“).
--   - Hra, ktorá hráča legálne teleportuje (spawn, štart zápasu), musí zavolať
--     AntiCheatService.Reset(player), inak by to vyzeralo ako podvod.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlightConfig = require(ReplicatedStorage.Shared.Config.FlightConfig)

type Track = {
	lastPosition: Vector3?,
	lastTime: number,
	lastValid: Vector3?,
	strikes: number,
}

local AntiCheatService = {}

local tracks: { [Player]: Track } = {}

local function newTrack(): Track
	return { lastPosition = nil, lastTime = os.clock(), lastValid = nil, strikes = 0 }
end

function AntiCheatService.Reset(player: Player)
	tracks[player] = newTrack()
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function check(player: Player, track: Track, now: number)
	local root = getRoot(player)
	if not root then
		return
	end
	local position = root.Position

	if not track.lastPosition then
		track.lastPosition = position
		track.lastValid = position
		track.lastTime = now
		return
	end

	local dt = now - track.lastTime
	if dt <= 0 then
		return
	end
	local delta = position - (track.lastPosition :: Vector3)
	local horizontalSpeed = Vector3.new(delta.X, 0, delta.Z).Magnitude / dt
	local upwardSpeed = math.max(0, delta.Y) / dt
	local limit = FlightConfig.MaxSpeed * FlightConfig.AntiCheatTolerance

	if horizontalSpeed > limit or upwardSpeed > limit then
		track.strikes += 1
		if track.strikes >= FlightConfig.AntiCheatStrikes and track.lastValid then
			warn(
				string.format(
					"[AntiCheat] %s: rýchlosť %.0f studov/s (limit %.0f) – vraciam na overenú pozíciu",
					player.Name,
					math.max(horizontalSpeed, upwardSpeed),
					limit
				)
			)
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = CFrame.new(track.lastValid :: Vector3) * root.CFrame.Rotation
			position = track.lastValid :: Vector3
			track.strikes = 0
		end
	else
		track.strikes = 0
		track.lastValid = position
	end

	track.lastPosition = position
	track.lastTime = now
end

function AntiCheatService.Init() end

function AntiCheatService.Start()
	local function watch(player: Player)
		AntiCheatService.Reset(player)
		-- Nová postava = nová pozícia (respawn), to nie je podvod
		player.CharacterAdded:Connect(function()
			AntiCheatService.Reset(player)
		end)
	end

	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		tracks[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(FlightConfig.AntiCheatInterval)
			local now = os.clock()
			for player, track in tracks do
				check(player, track, now)
			end
		end
	end)
end

return AntiCheatService
