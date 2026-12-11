--!strict
-- RemoteService (ModuleScript)
-- Umiestnenie: ServerScriptService/Server/Services/RemoteService
-- Závislosti: ReplicatedStorage/Shared/RemoteNames
--
-- Pri štarte servera vytvorí priečinok ReplicatedStorage/Shared/Remotes
-- a v ňom všetky RemoteEventy a RemoteFunctiony zo zoznamu RemoteNames.
-- Ostatné služby si ich berú cez RemoteService.GetEvent("Meno").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.RemoteNames)

local RemoteService = {}

local events: { [string]: RemoteEvent } = {}
local functions: { [string]: RemoteFunction } = {}

function RemoteService.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"

	for _, name in RemoteNames.Events do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		events[name] = remote
	end

	for _, name in RemoteNames.Functions do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
		functions[name] = remote
	end

	-- Priečinok pripájame až na konci, keď je celý hotový.
	-- Klient tak nikdy neuvidí poloprázdny priečinok.
	folder.Parent = ReplicatedStorage.Shared
end

function RemoteService.Start() end

function RemoteService.GetEvent(name: string): RemoteEvent
	local remote = events[name]
	assert(remote, `RemoteEvent "{name}" neexistuje – pridaj ho do RemoteNames`)
	return remote
end

function RemoteService.GetFunction(name: string): RemoteFunction
	local remote = functions[name]
	assert(remote, `RemoteFunction "{name}" neexistuje – pridaj ju do RemoteNames`)
	return remote
end

return RemoteService
