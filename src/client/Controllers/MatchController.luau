--!strict
-- MatchController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/MatchController
-- Závislosti: Shared/Modules/Signal, Remotes MatchState, Elimination, ProfileChanged
--
-- Prijíma správy o zápase zo servera a drží posledný známy stav.
-- Ostatné controllery (HUD, sledovanie) sa naň iba pýtajú alebo počúvajú signály.
-- Klient o zápase NIČ nerozhoduje – iba zobrazuje, čo povie server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Modules.Signal)

export type ZoneState = {
	center: Vector3,
	radius: number,
	targetRadius: number,
	timeLeft: number,
	shrinking: boolean,
}

export type MatchState = {
	phase: "Lobby" | "Countdown" | "InMatch" | "Ended",
	timeLeft: number,
	alive: { number },
	playerCount: number,
	minPlayers: number,
	winner: string?,
	zone: ZoneState?,
}

export type Profile = {
	xp: number,
	level: number,
	coins: number,
	wins: number,
	kills: number,
}

local MatchController = {}

MatchController.StateChanged = Signal.new() -- Fire(MatchState)
MatchController.Eliminated = Signal.new() -- Fire(victimName, killerName?, aliveCount)
MatchController.ProfileChanged = Signal.new() -- Fire(Profile)

local state: MatchState? = nil
local profile: Profile? = nil

function MatchController.Init()
	local remotes = ReplicatedStorage.Shared:WaitForChild("Remotes")

	local matchState = remotes:WaitForChild("MatchState") :: RemoteEvent
	matchState.OnClientEvent:Connect(function(newState: MatchState)
		state = newState
		MatchController.StateChanged:Fire(newState)
	end)

	local elimination = remotes:WaitForChild("Elimination") :: RemoteEvent
	elimination.OnClientEvent:Connect(function(victim: string, killer: string?, aliveCount: number)
		MatchController.Eliminated:Fire(victim, killer, aliveCount)
	end)

	local profileChanged = remotes:WaitForChild("ProfileChanged") :: RemoteEvent
	profileChanged.OnClientEvent:Connect(function(newProfile: Profile)
		profile = newProfile
		MatchController.ProfileChanged:Fire(newProfile)
	end)
end

function MatchController.Start() end

function MatchController.GetState(): MatchState?
	return state
end

function MatchController.GetProfile(): Profile?
	return profile
end

-- Som ešte v hre? (false aj v lobby)
function MatchController.IsLocalAlive(): boolean
	local current = state
	return current ~= nil
		and current.phase == "InMatch"
		and table.find(current.alive, Players.LocalPlayer.UserId) ~= nil
end

return MatchController
