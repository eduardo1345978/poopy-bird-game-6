--!strict
-- InputController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/InputController
--
-- Jedno miesto pre všetky ovládače: klávesnica, mobil, gamepad.
-- Ostatné controllery sa nepýtajú „je stlačený Space?“, ale „chce hráč stúpať?“.
-- Vďaka tomu zmena klávesu znamená zmenu jedného riadku tu.
--
-- Pohyb (WASD / mobilný joystick / ľavá páčka) berieme z Roblox PlayerModule,
-- ktorý už podporuje všetky zariadenia. Tlačidlá pridávame cez ContextActionService:
-- ten na mobile sám vytvorí dotykové tlačidlo.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

export type Action = "Ascend" | "Descend" | "Boost"

local InputController = {}

local held: { [string]: boolean } = {
	Ascend = false,
	Descend = false,
	Boost = false,
}

local toggleFlyListeners: { () -> () } = {}
local controls: any = nil

local function bindHold(action: Action, title: string, position: UDim2, sink: boolean, ...: Enum.KeyCode)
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

function InputController.Init()
	-- PlayerModule je Roblox skript, ktorý číta WASD, joystick aj páčku
	local playerScripts = Players.LocalPlayer:WaitForChild("PlayerScripts")
	local ok, playerModule = pcall(function()
		return require(playerScripts:WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok then
		controls = playerModule:GetControls()
	else
		warn("[InputController] PlayerModule sa nenačítal – pohyb nebude fungovať")
	end

	-- Pozície dotykových tlačidiel (iba na mobile) – vpravo nad tlačidlom skoku
	bindHold("Ascend", "Hore", UDim2.new(1, -170, 1, -230), false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	bindHold("Descend", "Dole", UDim2.new(1, -95, 1, -230), true, Enum.KeyCode.Q, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB)
	bindHold("Boost", "Boost", UDim2.new(1, -245, 1, -160), true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR2)

	ContextActionService:BindAction("ToggleFly", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			for _, listener in toggleFlyListeners do
				task.spawn(listener)
			end
		end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	ContextActionService:SetTitle("ToggleFly", "Let")
	ContextActionService:SetPosition("ToggleFly", UDim2.new(1, -245, 1, -230))
end

function InputController.Start() end

-- Smer pohybu z joysticku/WASD: X = doprava, Z = dopredu je ZÁPORNÉ (Roblox konvencia)
function InputController.GetMoveVector(): Vector3
	if controls then
		return controls:GetMoveVector()
	end
	return Vector3.zero
end

function InputController.IsHeld(action: Action): boolean
	return held[action] == true
end

-- Zaregistruje funkciu, ktorá sa zavolá pri stlačení F / tlačidla „Let“
function InputController.OnToggleFly(listener: () -> ())
	table.insert(toggleFlyListeners, listener)
end

return InputController
