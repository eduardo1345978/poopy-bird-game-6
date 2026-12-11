--!strict
-- InputController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/InputController
--
-- Jedno miesto pre všetky ovládače: klávesnica, myš, mobil, gamepad.
-- Ostatné controllery sa nepýtajú „je stlačený Space?“, ale „chce hráč stúpať?“.
-- Zmena klávesu je potom zmena jedného riadku tu.
--
-- Dva druhy akcií:
--   - „držané“ (Ascend, Descend, Boost): pýtaš sa IsHeld(...)
--   - „stlačené“ (ToggleFly, DropBomb, Fire, Reload): registruješ OnPressed(...)
--
-- Pohyb (WASD / mobilný joystick / ľavá páčka) berieme z Roblox PlayerModule.
-- Tlačidlá pridávame cez ContextActionService – ten na mobile sám vytvorí dotykové tlačidlo.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

export type HoldAction = "Ascend" | "Descend" | "Boost" | "Fire"
export type PressAction = "ToggleFly" | "DropBomb" | "Fire" | "Reload" | "CycleWeapon"

local InputController = {}

local held: { [string]: boolean } = {
	Ascend = false,
	Descend = false,
	Boost = false,
	Fire = false, -- Fire je aj „stlačená“ aj „držaná“ (automatické zbrane)
}

local pressListeners: { [string]: { () -> () } } = {
	ToggleFly = {},
	DropBomb = {},
	Fire = {},
	Reload = {},
	CycleWeapon = {},
}

local controls: any = nil

-- Pozícia dotykového tlačidla: odsadenie od pravého dolného rohu obrazovky
local function corner(x: number, y: number): UDim2
	return UDim2.new(1, -x, 1, -y)
end

local function bindHold(action: HoldAction, title: string, position: UDim2, sink: boolean, ...: Enum.KeyCode)
	ContextActionService:BindAction(action, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			held[action] = true
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			held[action] = false
		end
		-- Pass = vstup ide ďalej aj do Robloxu (napr. Space stále skáče na zemi)
		return if sink then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end, true, ...)
	ContextActionService:SetTitle(action, title)
	ContextActionService:SetPosition(action, position)
end

local function bindPress(action: PressAction, title: string, position: UDim2, ...: Enum.KeyCode | Enum.UserInputType)
	ContextActionService:BindAction(action, function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			held[action] = true
			for _, listener in pressListeners[action] do
				task.spawn(listener)
			end
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			held[action] = false
		end
		return Enum.ContextActionResult.Sink
	end, true, ...)
	ContextActionService:SetTitle(action, title)
	ContextActionService:SetPosition(action, position)
end

function InputController.Init()
	local playerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
	local ok, playerModule = pcall(function()
		return require(playerScripts:WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok then
		controls = playerModule:GetControls()
	else
		warn("[InputController] PlayerModule sa nenačítal – pohyb nebude fungovať")
	end

	-- Mobilné tlačidlá sú v mriežke vľavo nad tlačidlom skoku (pravý dolný roh).
	-- Ak budú prekážať, uprav čísla v corner(x, y).
	bindHold("Ascend", "Hore", corner(95, 200), false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	bindHold("Descend", "Dole", corner(170, 200), true, Enum.KeyCode.Q, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
	bindHold("Boost", "Boost", corner(320, 130), true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

	bindPress("ToggleFly", "Let", corner(245, 200), Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	bindPress("DropBomb", "Bomba", corner(245, 130), Enum.KeyCode.E, Enum.KeyCode.ButtonL2)
	bindPress("Fire", "Strel", corner(170, 130), Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
	bindPress("Reload", "Nabi", corner(320, 200), Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	bindPress("CycleWeapon", "Zbraň", corner(395, 130), Enum.KeyCode.C, Enum.KeyCode.DPadRight)
end

function InputController.Start() end

-- Smer pohybu z joysticku/WASD: X = doprava, Z = dopredu je ZÁPORNÉ (Roblox konvencia)
function InputController.GetMoveVector(): Vector3
	if controls then
		return controls:GetMoveVector()
	end
	return Vector3.zero
end

function InputController.IsHeld(action: HoldAction): boolean
	return held[action] == true
end

-- Zaregistruje funkciu, ktorá sa zavolá pri každom stlačení akcie
function InputController.OnPressed(action: PressAction, listener: () -> ())
	table.insert(pressListeners[action], listener)
end

-- Spätná kompatibilita s B-002
function InputController.OnToggleFly(listener: () -> ())
	InputController.OnPressed("ToggleFly", listener)
end

return InputController
