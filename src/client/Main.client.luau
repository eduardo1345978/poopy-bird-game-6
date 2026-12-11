--!strict
-- Main (LocalScript)
-- Umiestnenie: StarterPlayer/StarterPlayerScripts/Client/Main
--
-- Klientská obdoba serverového Main: počká na Remotes od servera
-- a potom spustí všetky controllery v priečinku Controllers (Init, potom Start).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Controllers = script.Parent:WaitForChild("Controllers")

-- Remotes vytvára server; bez nich nemá zmysel pokračovať.
local remotes = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes", 15)
if not remotes then
	warn("[Client] Remotes sa nenašli do 15 s – beží Server/Main bez chyby?")
	return
end

type Controller = {
	Init: (() -> ())?,
	Start: (() -> ())?,
}

local loaded: { { name: string, controller: Controller } } = {}

for _, child in Controllers:GetChildren() do
	if child:IsA("ModuleScript") then
		local ok, result = pcall(require, child)
		if ok then
			table.insert(loaded, { name = child.Name, controller = result })
		else
			warn(`[Client] Nepodarilo sa načítať {child.Name}: {result}`)
		end
	end
end

for _, step in { "Init", "Start" } do
	for _, entry in loaded do
		local fn = (entry.controller :: any)[step]
		if fn then
			local ok, err = pcall(fn)
			if not ok then
				warn(`[Client] {entry.name}.{step} zlyhal: {err}`)
			end
		end
	end
end

print(`[Client] pripravený – controllerov: {#loaded}`)
