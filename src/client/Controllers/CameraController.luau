--!strict
-- CameraController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/CameraController
-- Závislosti: Shared/Config/FlightConfig, Controllers/FlightController
--
-- Počas letu:
--   - na PC zamkne myš do stredu obrazovky, takže pohyb myši otáča kameru
--     a vták letí tam, kam sa pozeráš (ako v strieľačkách),
--   - pri vyššej rýchlosti rozšíri zorný uhol (FOV) – rýchlosť je „cítiť“.
-- Kameru samotnú necháme na Roblox, len ju dolaďujeme.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FlightConfig = require(ReplicatedStorage.Shared.Config.FlightConfig)
local FlightController = require(script.Parent.FlightController)

local CameraController = {}

local wasFlying = false

local function onRenderStep(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local flying = FlightController.IsFlying()

	-- Myš: zamknutá iba počas letu a iba na zariadení s myšou
	if flying and UserInputService.MouseEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	elseif wasFlying and not flying then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	wasFlying = flying

	-- FOV podľa rýchlosti (0 = stojí, 1 = maximálna rýchlosť)
	local speedRatio = math.clamp(FlightController.GetSpeed() / FlightConfig.MaxSpeed, 0, 1)
	local targetFov = FlightConfig.FovBase + (FlightConfig.FovMax - FlightConfig.FovBase) * speedRatio
	local alpha = 1 - math.exp(-FlightConfig.FovSmoothing * dt)
	camera.FieldOfView += (targetFov - camera.FieldOfView) * alpha
end

function CameraController.Init() end

function CameraController.Start()
	-- Spustíme sa hneď PO Roblox kamere, aby sme mali posledné slovo
	RunService:BindToRenderStep("BirdCamera", Enum.RenderPriority.Camera.Value + 1, onRenderStep)
end

return CameraController
