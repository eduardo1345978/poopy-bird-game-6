--!strict
-- ProgressionService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/ProgressionService
-- Závislosti: Shared/Config/ProgressionConfig, PlayerDataService, ScoreService, MatchService
--
-- Rozdáva trvalé odmeny. Sám nič nemeria – iba počúva signály:
--   ScoreService.HitRegistered  -> XP za zásah auta
--   MatchService.Eliminated     -> XP a mince útočníkovi
--   MatchService.MatchEnded     -> XP, mince a výhra víťazovi
-- Takto zostanú MatchService a ScoreService jednoduché a odmeny sú na jednom mieste.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionConfig = require(ReplicatedStorage.Shared.Config.ProgressionConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ScoreService = require(script.Parent.ScoreService)
local MatchService = require(script.Parent.MatchService)

local ProgressionService = {}

function ProgressionService.Init() end

function ProgressionService.Start()
	ScoreService.HitRegistered:Connect(function(player: Player)
		PlayerDataService.Add(player, "xp", ProgressionConfig.XpPerCarHit)
		PlayerDataService.Add(player, "totalHits", 1)
	end)

	MatchService.Eliminated:Connect(function(_victim: Player, killer: Player?)
		if killer and killer.Parent then
			PlayerDataService.Add(killer, "xp", ProgressionConfig.XpPerElimination)
			PlayerDataService.Add(killer, "coins", ProgressionConfig.CoinsPerElimination)
			PlayerDataService.Add(killer, "kills", 1)
		end
	end)

	MatchService.MatchEnded:Connect(function(winner: Player?, participantCount: number)
		-- Výhra sa počíta iba v skutočnom zápase (nie pri teste osamote)
		if winner and winner.Parent and participantCount > 1 then
			PlayerDataService.Add(winner, "xp", ProgressionConfig.XpPerWin)
			PlayerDataService.Add(winner, "coins", ProgressionConfig.CoinsPerWin)
			PlayerDataService.Add(winner, "wins", 1)
		end
	end)
end

return ProgressionService
