--!strict
-- FlightController (ModuleScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Controllers/FlightController
-- Závislosti: Shared/Config/FlightConfig, Controllers/InputController
--
-- Ako let funguje:
--   1. Kým hráč letí, Humanoid je v režime PlatformStand (vypne chôdzu a skákanie).
--   2. LinearVelocity drží rýchlosť tela – to je „motor“.
--   3. AlignOrientation natáča telo do smeru letu – to je „kormidlo“.
--   4. Každý snímok vypočítame, kam CHCE hráč letieť (cieľová rýchlosť),
--      a súčasnú rýchlosť k nej plynulo priblížime. Preto let pôsobí mäkko.
--
-- Postavu hráča vlastní jeho klient, takže pohyb sa na server prenesie sám.
-- Kontrolu podvádzania (príliš rýchly let) doplní server v úlohe B-006.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FlightConfig = require(ReplicatedStorage.Shared.Config.FlightConfig)
local InputController = require(script.Parent.InputController)

local player = Players.LocalPlayer

local FlightController = {}

-- Stav aktuálnej postavy
local humanoid: Humanoid? = nil
local root: BasePart? = nil
local linearVelocity: LinearVelocity? = nil
local alignOrientation: AlignOrientation? = nil

local flying = false
local velocity = Vector3.zero
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- Plynulé priblíženie, ktoré nezávisí od FPS:
-- pri 30 aj 144 snímkach za sekundu sa vták správa rovnako.
local function smoothing(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function setupCharacter(character: Model)
	flying = false
	velocity = Vector3.zero

	local hum = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local hrp = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not hum or not hrp then
		warn("[FlightController] Postava nemá Humanoid alebo HumanoidRootPart")
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Name = "FlightVelocity"
	lv.Attachment0 = attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = 1e6
	lv.Enabled = false
	lv.Parent = hrp

	local ao = Instance.new("AlignOrientation")
	ao.Name = "FlightOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = attachment
	ao.Responsiveness = FlightConfig.TurnResponsiveness
	ao.MaxTorque = 1e6
	ao.Enabled = false
	ao.Parent = hrp

	rayParams.FilterDescendantsInstances = { character }

	humanoid = hum
	root = hrp
	linearVelocity = lv
	alignOrientation = ao

	hum.Died:Connect(function()
		FlightController.StopFlying()
	end)
end

function FlightController.StartFlying()
	if flying or not humanoid or not root or not linearVelocity or not alignOrientation then
		return
	end
	if humanoid.Health <= 0 then
		return
	end
	flying = true
	-- Začneme rýchlosťou, ktorú postava práve má (plynulý prechod zo skoku)
	velocity = root.AssemblyLinearVelocity
	humanoid.PlatformStand = true
	alignOrientation.CFrame = root.CFrame.Rotation
	linearVelocity.VectorVelocity = velocity
	linearVelocity.Enabled = true
	alignOrientation.Enabled = true
end

function FlightController.StopFlying()
	if not flying then
		return
	end
	flying = false
	if linearVelocity then
		linearVelocity.Enabled = false
	end
	if alignOrientation then
		alignOrientation.Enabled = false
	end
	if humanoid and humanoid.Health > 0 then
		humanoid.PlatformStand = false
		-- GettingUp postaví postavu späť na nohy
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

function FlightController.IsFlying(): boolean
	return flying
end

function FlightController.GetSpeed(): number
	return if flying then velocity.Magnitude else 0
end

-- Kam chce hráč letieť: smer kamery + vstup z ovládania
local function computeTargetVelocity(camera: Camera): (Vector3, number)
	local move = InputController.GetMoveVector()
	local camCF = camera.CFrame

	-- move.Z je záporné pre „dopredu“, preto -move.Z
	local direction = camCF.LookVector * -move.Z + camCF.RightVector * move.X
	local speed = FlightConfig.BaseSpeed
	if InputController.IsHeld("Boost") then
		speed *= FlightConfig.BoostMultiplier
	end

	local horizontal = Vector3.zero
	if direction.Magnitude > 0.05 then
		direction = direction.Unit
		-- Ponor: čím strmšie nadol, tým väčší bonus (gravitácia pomáha)
		local dive = math.max(0, -direction.Y)
		horizontal = direction * (speed + dive * FlightConfig.DiveBonus)
	end

	local vertical = 0
	if InputController.IsHeld("Ascend") then
		vertical += 1
	end
	if InputController.IsHeld("Descend") then
		vertical -= 1
	end

	local target = horizontal + Vector3.yAxis * vertical * FlightConfig.VerticalSpeed
	if target.Magnitude > FlightConfig.MaxSpeed then
		target = target.Unit * FlightConfig.MaxSpeed
	end
	return target, move.X
end

-- Natočenie tela: nos do smeru letu + náklon do zákruty
local function updateOrientation(camera: Camera, turnInput: number)
	if not alignOrientation then
		return
	end
	local look: Vector3
	if velocity.Magnitude > 2 then
		look = velocity.Unit
	else
		-- Pri vznášaní sa pozeraj tam, kam kamera, ale vodorovne
		local flat = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	end
	-- Pri lete takmer kolmo hore/dole by lookAt nevedel, kde je „hore“
	if math.abs(look.Y) > 0.98 then
		look = (look + camera.CFrame.LookVector * Vector3.new(1, 0, 1) * 0.2).Unit
	end
	local bank = math.rad(FlightConfig.MaxBankAngle) * -turnInput
	alignOrientation.CFrame = CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, 0, bank)
end

-- Pristátie: blízko zeme, neklesáme rýchlo a letíme pomaly
local function shouldLand(): boolean
	if not root then
		return false
	end
	local horizontalSpeed = (velocity * Vector3.new(1, 0, 1)).Magnitude
	if velocity.Y > 0.5 or horizontalSpeed > FlightConfig.LandingMaxSpeed then
		return false
	end
	local hit = workspace:Raycast(root.Position, Vector3.yAxis * -FlightConfig.LandingRayLength, rayParams)
	return hit ~= nil
end

local function onHeartbeat(dt: number)
	if not flying or not linearVelocity then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	local target, turnInput = computeTargetVelocity(camera)
	local rate = if target.Magnitude > velocity.Magnitude
		then FlightConfig.Acceleration
		else FlightConfig.Deceleration
	velocity = velocity:Lerp(target, smoothing(rate, dt))
	linearVelocity.VectorVelocity = velocity

	updateOrientation(camera, turnInput)

	if InputController.IsHeld("Descend") and shouldLand() then
		FlightController.StopFlying()
	end
end

function FlightController.Init()
	if player.Character then
		task.spawn(setupCharacter, player.Character)
	end
	player.CharacterAdded:Connect(setupCharacter)
end

function FlightController.Start()
	-- F / tlačidlo „Let“: vzlietni alebo pristaň
	InputController.OnToggleFly(function()
		if flying then
			FlightController.StopFlying()
		else
			FlightController.StartFlying()
		end
	end)

	-- Druhý skok vo vzduchu = vzlet (funguje aj s mobilným tlačidlom skoku)
	UserInputService.JumpRequest:Connect(function()
		if flying or not humanoid then
			return
		end
		if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			FlightController.StartFlying()
		end
	end)

	RunService.Heartbeat:Connect(onHeartbeat)
end

return FlightController
