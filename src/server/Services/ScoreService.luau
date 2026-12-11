--!strict
-- ScoreService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/ScoreService
-- Závislosti: Shared/Config/ScoreConfig, Shared/Config/BombConfig, RemoteService
--
-- Drží body, počet zásahov a kombo každého hráča počas hry.
-- Body pridáva IBA server (BombService), klient ich len zobrazuje.
-- Do priečinka „leaderstats“ ich zapisujeme preto, lebo Roblox z neho
-- sám vytvorí tabuľku hráčov (Tab) – to je naša tabuľka bombardérov.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BombConfig = require(ReplicatedStorage.Shared.Config.BombConfig)
local ScoreConfig = require(ReplicatedStorage.Shared.Config.ScoreConfig)
local Signal = require(ReplicatedStorage.Shared.Modules.Signal)
local RemoteService = require(script.Parent.RemoteService)

type Session = {
	score: number,
	hits: number,
	combo: number,
	lastHitTime: number,
	scoreValue: IntValue,
	hitsValue: IntValue,
}

local ScoreService = {}

-- Fire(player, hits, gained) po každom započítanom zásahu auta.
-- Počúva ho WeaponService (odomykanie) a ProgressionService (XP).
ScoreService.HitRegistered = Signal.new()

local sessions: { [Player]: Session } = {}
local scoreChanged: RemoteEvent

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats" -- presne toto meno Roblox hľadá

	local scoreValue = Instance.new("IntValue")
	scoreValue.Name = ScoreConfig.LeaderstatScore
	scoreValue.Parent = leaderstats

	local hitsValue = Instance.new("IntValue")
	hitsValue.Name = ScoreConfig.LeaderstatHits
	hitsValue.Parent = leaderstats

	leaderstats.Parent = player

	sessions[player] = {
		score = 0,
		hits = 0,
		combo = 0,
		lastHitTime = -math.huge,
		scoreValue = scoreValue,
		hitsValue = hitsValue,
	}
end

function ScoreService.Init() end

function ScoreService.Start()
	scoreChanged = RemoteService.GetEvent("ScoreChanged")

	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Hráči, ktorí sa pripojili skôr, než sa služba spustila (v Studiu sa to stáva)
	for _, player in Players:GetPlayers() do
		if not sessions[player] then
			onPlayerAdded(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

-- Zavolá BombService po overenom zásahu auta. Vráti počet pridaných bodov.
function ScoreService.AddCarHit(player: Player, car: Model): number
	local session = sessions[player]
	if not session then
		return 0
	end

	local now = os.clock()
	if now - session.lastHitTime <= ScoreConfig.ComboWindow then
		session.combo += 1
	else
		session.combo = 1
	end
	session.lastHitTime = now

	local base = car:GetAttribute("PointValue")
	if typeof(base) ~= "number" then
		base = BombConfig.DefaultPointValue
	end
	local multiplier = math.min(1 + (session.combo - 1) * ScoreConfig.ComboStep, ScoreConfig.MaxComboMultiplier)
	local gained = math.floor((base :: number) * multiplier + 0.5)

	session.score += gained
	session.hits += 1
	session.scoreValue.Value = session.score
	session.hitsValue.Value = session.hits

	scoreChanged:FireClient(player, {
		score = session.score,
		hits = session.hits,
		combo = session.combo,
		gained = gained,
	})
	ScoreService.HitRegistered:Fire(player, session.hits, gained)
	return gained
end

-- Na začiatku zápasu: body, zásahy a kombo od nuly (odomykanie platí pre jeden zápas)
function ScoreService.ResetMatch(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	session.score = 0
	session.hits = 0
	session.combo = 0
	session.lastHitTime = -math.huge
	session.scoreValue.Value = 0
	session.hitsValue.Value = 0
	scoreChanged:FireClient(player, { score = 0, hits = 0, combo = 0, gained = 0 })
end

function ScoreService.GetHits(player: Player): number
	local session = sessions[player]
	return if session then session.hits else 0
end

function ScoreService.GetScore(player: Player): number
	local session = sessions[player]
	return if session then session.score else 0
end

return ScoreService
