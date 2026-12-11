--!strict
-- PlayerDataService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/PlayerDataService
-- Závislosti: Shared/Config/ProgressionConfig, RemoteService
--
-- Ukladá trvalý postup hráča (XP, mince, výhry...) do DataStore.
-- DataStore je databáza Robloxu. Volania naň idú cez internet a môžu zlyhať,
-- preto každé je v pcall (zachytí chybu namiesto pádu skriptu) a skúšame ho viackrát.
--
-- Najdôležitejšie bezpečnostné pravidlo:
--   Ak sa údaje hráča NEPODARÍ načítať, NIKDY ich neukladáme.
--   Inak by sme jeho skutočný postup prepísali prázdnym profilom.
--
-- V Studiu: Game Settings → Security → „Enable Studio Access to API Services“,
-- inak DataStore v teste nefunguje (hra pobeží, len sa nič neuloží).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProgressionConfig = require(ReplicatedStorage.Shared.Config.ProgressionConfig)
local RemoteService = require(script.Parent.RemoteService)

export type Profile = {
	version: number,
	xp: number,
	coins: number,
	wins: number,
	kills: number,
	totalHits: number,
}

export type NumberField = "xp" | "coins" | "wins" | "kills" | "totalHits"

local PlayerDataService = {}

local MAX_ATTEMPTS = 3

local store: DataStore? = nil
local profiles: { [Player]: Profile } = {}
local loaded: { [Player]: boolean } = {} -- true = smieme ukladať
local profileChanged: RemoteEvent

local function defaultProfile(): Profile
	return { version = 1, xp = 0, coins = 0, wins = 0, kills = 0, totalHits = 0 }
end

-- Doplní chýbajúce polia (napr. keď neskôr pridáme nové štatistiky)
local function reconcile(data: unknown): Profile
	local profile = defaultProfile()
	if typeof(data) == "table" then
		local source = data :: { [string]: unknown }
		for key, value in profile :: any do
			local stored = source[key]
			if typeof(stored) == typeof(value) then
				(profile :: any)[key] = stored
			end
		end
	end
	return profile
end

local function keyFor(player: Player): string
	return "Player_" .. player.UserId
end

function PlayerDataService.GetLevel(xp: number): number
	return math.floor(math.sqrt(xp / ProgressionConfig.XpPerLevel)) + 1
end

local function sendProfile(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	profileChanged:FireClient(player, {
		xp = profile.xp,
		level = PlayerDataService.GetLevel(profile.xp),
		coins = profile.coins,
		wins = profile.wins,
		kills = profile.kills,
	})
end

local function load(player: Player)
	local profile: Profile? = nil
	if store then
		local dataStore = store :: DataStore
		for attempt = 1, MAX_ATTEMPTS do
			local ok, result = pcall(function()
				return dataStore:GetAsync(keyFor(player))
			end)
			if ok then
				profile = reconcile(result)
				break
			end
			warn(string.format("[PlayerData] Načítanie %s zlyhalo (%d/%d): %s", player.Name, attempt, MAX_ATTEMPTS, tostring(result)))
			task.wait(attempt * 2)
		end
	end

	if not player.Parent then
		return -- odišiel počas načítania
	end
	if profile then
		profiles[player] = profile
		loaded[player] = true
	else
		-- Hráč môže hrať, ale postup sa tento raz neuloží
		profiles[player] = defaultProfile()
		loaded[player] = false
		warn("[PlayerData] " .. player.Name .. " hrá bez ukladania (DataStore nedostupný)")
	end
	sendProfile(player)
end

local function save(player: Player)
	local profile = profiles[player]
	if not store or not profile or not loaded[player] then
		return
	end
	local dataStore = store :: DataStore
	for attempt = 1, MAX_ATTEMPTS do
		local ok, err = pcall(function()
			-- UpdateAsync je bezpečnejší ako SetAsync: Roblox zaručí, že zápisy
			-- z viacerých serverov sa neprekrývajú
			dataStore:UpdateAsync(keyFor(player), function()
				return profile
			end)
		end)
		if ok then
			return
		end
		warn(string.format("[PlayerData] Uloženie %s zlyhalo (%d/%d): %s", player.Name, attempt, MAX_ATTEMPTS, tostring(err)))
		task.wait(attempt)
	end
end

function PlayerDataService.Get(player: Player): Profile?
	return profiles[player]
end

function PlayerDataService.Add(player: Player, field: NumberField, amount: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile[field] += amount
	sendProfile(player)
end

function PlayerDataService.Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(ProgressionConfig.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStore nedostupný: " .. tostring(result))
	end
end

function PlayerDataService.Start()
	profileChanged = RemoteService.GetEvent("ProfileChanged")

	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		loaded[player] = nil
	end)

	-- Pri vypnutí servera uložíme všetkých naraz (Roblox čaká max. 30 s)
	game:BindToClose(function()
		local pending = 0
		for _, player in Players:GetPlayers() do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.5)
		end
	end)

	-- Priebežné ukladanie, keby server spadol
	task.spawn(function()
		while true do
			task.wait(ProgressionConfig.AutosaveInterval)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player)
			end
		end
	end)
end

return PlayerDataService
