--!strict
-- MatchHudController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/MatchHudController
-- Závislosti: Controllers/MatchController, Controllers/SpectateController
--
-- Časť HUD-u o zápase (oddelená od HudController, aby žiadny modul nebol obrovský):
--   hore v strede: fáza zápasu, odpočet, počet živých, čas do zmenšenia zóny,
--   pod tým: červené varovanie „Si mimo zóny!“,
--   vpravo hore: posledné eliminácie,
--   vľavo hore pod bodmi: úroveň a mince.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MatchController = require(script.Parent.MatchController)
local SpectateController = require(script.Parent.SpectateController)

local MatchHudController = {}

local FEED_SIZE = 4

local banner: TextLabel
local zoneWarning: TextLabel
local profileLabel: TextLabel
local feed: Frame
local feedLines: { TextLabel } = {}

local function makeLabel(parent: Instance, name: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = size
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = ""
	label.Parent = parent
	return label
end

local function formatTime(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function bannerText(state: MatchController.MatchState): string
	if state.phase == "Lobby" then
		return string.format("Čaká sa na hráčov (%d/%d)", state.playerCount, state.minPlayers)
	elseif state.phase == "Countdown" then
		return string.format("Zápas začína o %d", state.timeLeft)
	elseif state.phase == "InMatch" then
		local text = string.format("Živých: %d", #state.alive)
		local zone = state.zone
		if zone then
			text ..= if zone.shrinking
				then string.format("   Zóna sa zmenšuje (%s)", formatTime(zone.timeLeft))
				else string.format("   Zóna o %s", formatTime(zone.timeLeft))
		end
		local watched = SpectateController.GetWatchedName()
		if watched then
			text ..= "\nSleduješ: " .. watched
		end
		return text
	else
		return if state.winner
			then string.format("Víťaz: %s!   Nový zápas o %d", state.winner, state.timeLeft)
			else string.format("Remíza   Nový zápas o %d", state.timeLeft)
	end
end

local function addFeedLine(text: string)
	-- Posunieme staré riadky nižšie a najnovší dáme hore
	for i = FEED_SIZE, 2, -1 do
		feedLines[i].Text = feedLines[i - 1].Text
	end
	feedLines[1].Text = text
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MatchHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true

	banner = makeLabel(gui, "Banner", 24)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 52)
	banner.Size = UDim2.fromOffset(600, 60)
	banner.TextYAlignment = Enum.TextYAlignment.Top

	zoneWarning = makeLabel(gui, "ZoneWarning", 28)
	zoneWarning.AnchorPoint = Vector2.new(0.5, 0)
	zoneWarning.Position = UDim2.new(0.5, 0, 0, 120)
	zoneWarning.Size = UDim2.fromOffset(600, 36)
	zoneWarning.TextColor3 = Color3.fromRGB(255, 80, 80)
	zoneWarning.Text = "Si mimo zóny!"
	zoneWarning.Visible = false

	profileLabel = makeLabel(gui, "Profile", 18)
	profileLabel.Position = UDim2.fromOffset(16, 88)
	profileLabel.Size = UDim2.fromOffset(320, 24)
	profileLabel.TextXAlignment = Enum.TextXAlignment.Left
	profileLabel.TextColor3 = Color3.fromRGB(200, 230, 255)

	feed = Instance.new("Frame")
	feed.Name = "Feed"
	feed.BackgroundTransparency = 1
	feed.AnchorPoint = Vector2.new(1, 0)
	feed.Position = UDim2.new(1, -16, 0, 56)
	feed.Size = UDim2.fromOffset(360, FEED_SIZE * 24)
	feed.Parent = gui
	for i = 1, FEED_SIZE do
		local line = makeLabel(feed, "Line" .. i, 18)
		line.Position = UDim2.fromOffset(0, (i - 1) * 24)
		line.Size = UDim2.fromOffset(360, 24)
		line.TextXAlignment = Enum.TextXAlignment.Right
		line.TextTransparency = (i - 1) * 0.2 -- staršie riadky sú bledšie
		feedLines[i] = line
	end

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Kontrola, či som mimo zóny – rovnaký výpočet ako na serveri
local function updateZoneWarning()
	local state = MatchController.GetState()
	local zone = state and state.zone
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not zone or not root or not root:IsA("BasePart") or not MatchController.IsLocalAlive() then
		zoneWarning.Visible = false
		return
	end
	local offset = root.Position - zone.center
	zoneWarning.Visible = Vector3.new(offset.X, 0, offset.Z).Magnitude > zone.radius
end

function MatchHudController.Init()
	buildGui()
end

function MatchHudController.Start()
	MatchController.StateChanged:Connect(function(state: MatchController.MatchState)
		banner.Text = bannerText(state)
	end)

	MatchController.Eliminated:Connect(function(victim: string, killer: string?, aliveCount: number)
		if killer then
			addFeedLine(string.format("%s ✕ %s  (%d)", killer, victim, aliveCount))
		else
			addFeedLine(string.format("%s vypadol  (%d)", victim, aliveCount))
		end
	end)

	MatchController.ProfileChanged:Connect(function(profile: MatchController.Profile)
		profileLabel.Text = string.format("Úroveň %d   Mince: %d   Výhry: %d", profile.level, profile.coins, profile.wins)
	end)

	-- Zónu kontrolujeme 4× za sekundu, viac netreba
	local timer = 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer >= 0.25 then
			timer = 0
			updateZoneWarning()
		end
	end)
end

return MatchHudController
