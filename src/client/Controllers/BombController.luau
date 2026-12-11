--!strict
-- BombController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/BombController
-- Závislosti: Shared/Config/BombConfig, Controllers/InputController, Remotes DropBomb
--
-- Klient iba požiada server o bombu (E / „Bomba“ / L2). Všetko ostatné robí BombService.
-- Cooldown si strážime aj tu, aby sme server zbytočne nezasypávali správami
-- a aby HUD vedel ukázať, kedy môžeš zhodiť ďalšiu. Rozhoduje však server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BombConfig = require(ReplicatedStorage.Shared.Config.BombConfig)
local InputController = require(script.Parent.InputController)

local BombController = {}

local lastDrop = -math.huge
local dropBomb: RemoteEvent

function BombController.Init()
	local remotes = ReplicatedStorage.Shared:WaitForChild("Remotes")
	dropBomb = remotes:WaitForChild("DropBomb") :: RemoteEvent
end

function BombController.Start()
	InputController.OnPressed("DropBomb", function()
		local now = os.clock()
		if now - lastDrop < BombConfig.Cooldown then
			return
		end
		lastDrop = now
		dropBomb:FireServer()
	end)
end

-- 0 = pripravená, 1 = práve zhodená
function BombController.GetCooldownFraction(): number
	local elapsed = os.clock() - lastDrop
	return math.clamp(1 - elapsed / BombConfig.Cooldown, 0, 1)
end

return BombController
