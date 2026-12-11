--!strict
-- Main (Script)
-- Umiestnenie: ServerScriptService/Server/Main
--
-- Spustí všetky služby v priečinku Services v dvoch krokoch:
--   1. Init()  – každá služba sa pripraví (vytvorí veci, nenačíta iné služby)
--   2. Start() – služby sa začnú navzájom používať a reagovať na hráčov
-- RemoteService ide vždy prvý, lebo ostatné služby potrebujú Remotes.

local Services = script.Parent:WaitForChild("Services")

type Service = {
	Init: (() -> ())?,
	Start: (() -> ())?,
}

local order: { { name: string, service: Service } } = {}

local function load(module: ModuleScript)
	local ok, result = pcall(require, module)
	if ok then
		table.insert(order, { name = module.Name, service = result })
	else
		warn(`[Server] Nepodarilo sa načítať {module.Name}: {result}`)
	end
end

-- RemoteService prvý
load(Services:WaitForChild("RemoteService") :: ModuleScript)
for _, child in Services:GetChildren() do
	if child:IsA("ModuleScript") and child.Name ~= "RemoteService" then
		load(child)
	end
end

local function runStep(step: "Init" | "Start")
	for _, entry in order do
		local fn = entry.service[step]
		if fn then
			local ok, err = pcall(fn)
			if not ok then
				warn(`[Server] {entry.name}.{step} zlyhal: {err}`)
			end
		end
	end
end

runStep("Init")
runStep("Start")

print(`[Server] Poopy Bird Game 6 beží – služieb: {#order}`)
