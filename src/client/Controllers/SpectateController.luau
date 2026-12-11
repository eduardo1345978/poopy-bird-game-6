--!strict
-- SpectateController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/SpectateController
-- Závislosti: Controllers/MatchController
--
-- Kto vypadol zo zápasu, sleduje kamerou niektorého ešte živého hráča.
-- Stačí zmeniť Camera.CameraSubject na Humanoid iného hráča – Roblox kamera
-- potom sama obieha okolo neho. Keď sledovaný vypadne, prepneme na ďalšieho.

local Players = game:GetService("Players")

local MatchController = require(script.Parent.MatchController)

local SpectateController = {}

local localPlayer = Players.LocalPlayer
local watchingId: number? = nil
local wasInMatch = false -- bol som v tomto zápase? (nováčik v lobby nič nesleduje)

local function humanoidOf(player: Player?): Humanoid?
	local character = player and player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function stopSpectating()
	if watchingId == nil then
		return
	end
	watchingId = nil
	local camera = workspace.CurrentCamera
	local own = humanoidOf(localPlayer)
	if camera and own then
		camera.CameraSubject = own
	end
end

local function update(state: MatchController.MatchState)
	local spectating = state.phase == "InMatch"
		and #state.alive > 0
		and not table.find(state.alive, localPlayer.UserId)
		and wasInMatch

	if not spectating then
		stopSpectating()
		return
	end

	-- Ak sledovaný ešte žije, nechaj ho; inak vyber prvého živého
	if not watchingId or not table.find(state.alive, watchingId) then
		watchingId = state.alive[1]
	end
	local target = humanoidOf(Players:GetPlayerByUserId(watchingId :: number))
	local camera = workspace.CurrentCamera
	if camera and target and camera.CameraSubject ~= target then
		camera.CameraSubject = target
	end
end

function SpectateController.Init() end

function SpectateController.Start()
	MatchController.StateChanged:Connect(function(state: MatchController.MatchState)
		if state.phase == "InMatch" and table.find(state.alive, localPlayer.UserId) then
			wasInMatch = true
		elseif state.phase ~= "InMatch" then
			wasInMatch = false
		end
		update(state)
	end)
end

function SpectateController.GetWatchedName(): string?
	if not watchingId then
		return nil
	end
	local player = Players:GetPlayerByUserId(watchingId)
	return if player then player.DisplayName else nil
end

return SpectateController
