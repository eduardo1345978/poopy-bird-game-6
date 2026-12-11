--!strict
-- HudController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/HudController
-- Závislosti: Controllers/BombController, Controllers/WeaponController, Remotes ScoreChanged
--
-- Jednoduchý HUD vytvorený kódom (aby žil v Gite):
--   vľavo hore body a zásahy, v strede zameriavač a nápis komba,
--   vpravo dole náboje a pripravenosť bomby.
-- Vzhľad je zatiaľ provizórny. Pekné UI príde vo fáze 9.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BombController = require(script.Parent.BombController)
local WeaponController = require(script.Parent.WeaponController)

local HudController = {}

local scoreLabel: TextLabel
local comboLabel: TextLabel
local ammoLabel: TextLabel
local bombFill: Frame

local function makeLabel(parent: Instance, name: string, position: UDim2, anchor: Vector2, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.AnchorPoint = anchor
	label.Size = UDim2.fromOffset(320, size + 8)
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4 -- čierny obrys, čitateľné na každom pozadí
	label.Text = ""
	label.Parent = parent
	return label
end

local function buildGui(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false -- HUD prežije smrť postavy
	gui.IgnoreGuiInset = true

	scoreLabel = makeLabel(gui, "Score", UDim2.fromOffset(16, 56), Vector2.zero, 22)
	scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
	scoreLabel.Text = "Body: 0   Zásahy: 0"

	comboLabel = makeLabel(gui, "Combo", UDim2.fromScale(0.5, 0.32), Vector2.new(0.5, 0.5), 34)
	comboLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
	comboLabel.TextTransparency = 1

	ammoLabel = makeLabel(gui, "Ammo", UDim2.new(1, -16, 1, -24), Vector2.new(1, 1), 24)
	ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
	ammoLabel.Text = "Pištoľ  –"

	-- Zameriavač: malý krúžok v strede
	local crosshair = Instance.new("Frame")
	crosshair.Name = "Crosshair"
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Position = UDim2.fromScale(0.5, 0.5)
	crosshair.Size = UDim2.fromOffset(6, 6)
	crosshair.BackgroundColor3 = Color3.new(1, 1, 1)
	crosshair.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = crosshair
	crosshair.Parent = gui

	-- Pruh bomby: plný = pripravená
	local bombBar = Instance.new("Frame")
	bombBar.Name = "BombBar"
	bombBar.AnchorPoint = Vector2.new(1, 1)
	bombBar.Position = UDim2.new(1, -16, 1, -64)
	bombBar.Size = UDim2.fromOffset(140, 10)
	bombBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	bombBar.BackgroundTransparency = 0.3
	bombBar.BorderSizePixel = 0
	bombBar.Parent = gui

	bombFill = Instance.new("Frame")
	bombFill.Name = "Fill"
	bombFill.Size = UDim2.fromScale(1, 1)
	bombFill.BackgroundColor3 = Color3.fromRGB(240, 240, 225)
	bombFill.BorderSizePixel = 0
	bombFill.Parent = bombBar

	local bombText = makeLabel(bombBar, "Label", UDim2.new(0, 0, 0, -4), Vector2.new(0, 1), 16)
	bombText.Size = UDim2.fromOffset(140, 20)
	bombText.TextXAlignment = Enum.TextXAlignment.Left
	bombText.Text = "Bomba (E)"

	return gui
end

local function showPopup(text: string)
	comboLabel.Text = text
	comboLabel.TextTransparency = 0
	comboLabel.TextStrokeTransparency = 0.4
	-- Po chvíli nápis plynulo zmizne
	local fade = TweenService:Create(
		comboLabel,
		TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	fade:Play()
end

function HudController.Init()
	local gui = buildGui()
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function HudController.Start()
	local remotes = ReplicatedStorage.Shared:WaitForChild("Remotes")
	local scoreChanged = remotes:WaitForChild("ScoreChanged") :: RemoteEvent
	scoreChanged.OnClientEvent:Connect(function(data: { score: number, hits: number, combo: number, gained: number })
		scoreLabel.Text = string.format("Body: %d   Zásahy: %d", data.score, data.hits)
		if data.gained > 0 then
			showPopup(
				if data.combo > 1
					then string.format("+%d   KOMBO ×%d!", data.gained, data.combo)
					else string.format("+%d", data.gained)
			)
		end
	end)

	WeaponController.OnStateChanged(function(state)
		if state.unlocked then
			showPopup("Odomknuté: " .. state.unlocked .. "!  (C = prepni)")
		end
		if state.reloading then
			ammoLabel.Text = string.format("%s  nabíjam…", state.weapon)
		else
			ammoLabel.Text = string.format("%s  %d / %d", state.weapon, state.ammo, state.magazine)
		end
	end)

	RunService.RenderStepped:Connect(function()
		bombFill.Size = UDim2.fromScale(1 - BombController.GetCooldownFraction(), 1)
	end)
end

return HudController
