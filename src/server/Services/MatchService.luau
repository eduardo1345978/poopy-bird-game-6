--!strict
-- MatchService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/MatchService
-- Závislosti: Shared/Config/MatchConfig, Shared/Modules/Signal, RemoteService,
--             ZoneService, ScoreService, WeaponService, AntiCheatService
-- Zmluva: spawny = Part s tagom PlayerSpawn, stredy zóny = Part s tagom ZoneCenter (atribút Weight)
--
-- Zápas je „stavový automat“ – vždy je v jednej z fáz a presne vie, kam ide ďalej:
--
--   Lobby ──(dosť hráčov)──> Countdown ──(odpočet)──> InMatch ──(ostal 1)──> Ended ──> Lobby
--                ^                │ (niekto odišiel)
--                └────────────────┘
--
-- Kto zomrie v zápase, vypadne. Roblox ho sám znova zrodí na SpawnLocation
-- (lobby) a klient prepne kameru na sledovanie živých hráčov.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.Shared.Config.MatchConfig)
local Signal = require(ReplicatedStorage.Shared.Modules.Signal)
local RemoteService = require(script.Parent.RemoteService)
local ZoneService = require(script.Parent.ZoneService)
local ScoreService = require(script.Parent.ScoreService)
local WeaponService = require(script.Parent.WeaponService)
local AntiCheatService = require(script.Parent.AntiCheatService)

export type Phase = "Lobby" | "Countdown" | "InMatch" | "Ended"

local MatchService = {}

-- Signály pre ostatné služby (napr. ProgressionService rozdáva odmeny)
MatchService.MatchStarted = Signal.new() -- Fire({ Player })
MatchService.Eliminated = Signal.new() -- Fire(victim: Player, killer: Player?)
MatchService.MatchEnded = Signal.new() -- Fire(winner: Player?, participantCount: number)

local phase: Phase = "Lobby"
local timeLeft = 0
local alive: { Player } = {}
local winnerName: string? = nil
local matchStateEvent: RemoteEvent
local eliminationEvent: RemoteEvent
local random = Random.new()

local function aliveIds(): { number }
	local ids = {}
	for _, player in alive do
		table.insert(ids, player.UserId)
	end
	return ids
end

local function broadcast()
	local zone = ZoneService.GetInfo()
	matchStateEvent:FireAllClients({
		phase = phase,
		timeLeft = math.max(0, math.ceil(timeLeft)),
		alive = aliveIds(),
		playerCount = #Players:GetPlayers(),
		minPlayers = MatchConfig.MinPlayers,
		winner = winnerName,
		zone = if zone
			then {
				center = zone.center,
				radius = zone.radius,
				targetRadius = zone.targetRadius,
				timeLeft = math.ceil(zone.timeLeft),
				shrinking = zone.shrinking,
			}
			else nil,
	})
end

local function setPhase(newPhase: Phase, seconds: number?)
	phase = newPhase
	timeLeft = seconds or 0
	broadcast()
end

local function eliminate(player: Player, killer: Player?)
	local index = table.find(alive, player)
	if not index then
		return
	end
	table.remove(alive, index)
	eliminationEvent:FireAllClients(player.Name, if killer then killer.Name else nil, #alive)
	MatchService.Eliminated:Fire(player, killer)
	broadcast()
end

-- Komu pripísať elimináciu: kto obeť naposledy zasiahol (ak nie príliš dávno)
local function findKiller(humanoid: Humanoid, victim: Player): Player?
	local id = humanoid:GetAttribute("LastAttacker")
	local at = humanoid:GetAttribute("LastAttackTime")
	if typeof(id) ~= "number" or typeof(at) ~= "number" then
		return nil
	end
	if os.clock() - at > MatchConfig.KillCreditWindow then
		return nil
	end
	local killer = Players:GetPlayerByUserId(id)
	return if killer ~= victim then killer else nil
end

-- Stred zóny: náhodný ZoneCenter podľa váhy, inak priemer spawnov, inak stred sveta
local function chooseZoneCenter(): Vector3
	local centers = CollectionService:GetTagged("ZoneCenter")
	local total = 0
	for _, center in centers do
		if center:IsA("BasePart") then
			local weight = center:GetAttribute("Weight")
			total += if typeof(weight) == "number" and weight > 0 then weight else 1
		end
	end
	if total > 0 then
		local pick = random:NextNumber(0, total)
		for _, center in centers do
			if center:IsA("BasePart") then
				local weight = center:GetAttribute("Weight")
				pick -= if typeof(weight) == "number" and weight > 0 then weight else 1
				if pick <= 0 then
					return center.Position
				end
			end
		end
	end

	local sum = Vector3.zero
	local count = 0
	for _, spawnPart in CollectionService:GetTagged("PlayerSpawn") do
		if spawnPart:IsA("BasePart") then
			sum += spawnPart.Position
			count += 1
		end
	end
	return if count > 0 then sum / count else Vector3.zero
end

-- Pozície na rozmiestnenie hráčov: zamiešané PlayerSpawn časti,
-- ak ich je málo, opakujeme ich s malým posunom; ak nie sú žiadne, kruh okolo stredu.
local function getSpawnCFrames(count: number, center: Vector3): { CFrame }
	local parts = {}
	for _, spawnPart in CollectionService:GetTagged("PlayerSpawn") do
		if spawnPart:IsA("BasePart") then
			table.insert(parts, spawnPart)
		end
	end
	-- Zamiešanie (Fisher–Yates): každé poradie je rovnako pravdepodobné
	for i = #parts, 2, -1 do
		local j = random:NextInteger(1, i)
		parts[i], parts[j] = parts[j], parts[i]
	end

	local result = {}
	for i = 1, count do
		if #parts > 0 then
			local part = parts[(i - 1) % #parts + 1]
			local lap = math.floor((i - 1) / #parts)
			table.insert(result, part.CFrame + Vector3.new(lap * 4, 4, 0))
		else
			local angle = (i / count) * math.pi * 2
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * MatchConfig.ZoneStartRadius * 0.5
			table.insert(result, CFrame.new(center + offset + Vector3.new(0, MatchConfig.SpawnHeight, 0)))
		end
	end
	return result
end

local function startMatch(): number
	local participants = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			table.insert(participants, player)
		end
	end

	local center = chooseZoneCenter()
	local spawns = getSpawnCFrames(#participants, center)
	alive = {}
	winnerName = nil

	for i, player in participants do
		local character = player.Character :: Model
		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			-- Legálny teleport: najprv povedať anti-cheatu, inak by to bral ako podvod
			AntiCheatService.Reset(player)
			ScoreService.ResetMatch(player)
			WeaponService.ResetLoadout(player)
			humanoid.Health = humanoid.MaxHealth
			root.AssemblyLinearVelocity = Vector3.zero
			character:PivotTo(spawns[i])
			table.insert(alive, player)

			humanoid.Died:Once(function()
				if phase == "InMatch" then
					eliminate(player, findKiller(humanoid, player))
				end
			end)
		end
	end

	ZoneService.Begin(center, function()
		return alive
	end)
	MatchService.MatchStarted:Fire(table.clone(alive))
	return #alive
end

local function waitForPlayers()
	setPhase("Lobby")
	while #Players:GetPlayers() < MatchConfig.MinPlayers do
		task.wait(1)
		broadcast()
	end
end

local function countdown(): boolean
	for seconds = MatchConfig.LobbyCountdown, 1, -1 do
		setPhase("Countdown", seconds)
		task.wait(1)
		if #Players:GetPlayers() < MatchConfig.MinPlayers then
			return false -- niekto odišiel, späť do lobby
		end
	end
	return true
end

local function runMatch()
	phase = "InMatch" -- nastaviť PRED štartom, aby sa rátali aj okamžité smrti
	local started = startMatch()
	if started == 0 then
		ZoneService.Stop()
		return
	end
	-- Pri teste osamote (MinPlayers = 1) zápas beží, kým nezomrieš
	local endWhenAlive = if started > 1 then 1 else 0
	local startTime = os.clock()

	while #alive > endWhenAlive and os.clock() - startTime < MatchConfig.MaxMatchTime do
		local zone = ZoneService.GetInfo()
		timeLeft = if zone then zone.timeLeft else 0
		broadcast()
		task.wait(1)
	end

	local winner = if #alive == 1 then alive[1] else nil
	ZoneService.Stop()
	winnerName = if winner then winner.Name else nil
	MatchService.MatchEnded:Fire(winner, started)

	for seconds = MatchConfig.Intermission, 1, -1 do
		setPhase("Ended", seconds)
		task.wait(1)
	end

	-- Všetkých vrátime do lobby: nová postava sa zrodí na SpawnLocation
	alive = {}
	winnerName = nil
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

function MatchService.GetPhase(): Phase
	return phase
end

function MatchService.IsAlive(player: Player): boolean
	return table.find(alive, player) ~= nil
end

function MatchService.Init() end

function MatchService.Start()
	matchStateEvent = RemoteService.GetEvent("MatchState")
	eliminationEvent = RemoteService.GetEvent("Elimination")

	Players.PlayerRemoving:Connect(function(player)
		eliminate(player, nil)
	end)
	-- Nový hráč hneď uvidí, v akej fáze je hra
	Players.PlayerAdded:Connect(function()
		task.defer(broadcast)
	end)

	task.spawn(function()
		while true do
			waitForPlayers()
			if countdown() then
				local ok, err = pcall(runMatch)
				if not ok then
					warn("[MatchService] Chyba v zápase: " .. tostring(err))
					ZoneService.Stop()
					alive = {}
				end
			end
		end
	end)
end

return MatchService
