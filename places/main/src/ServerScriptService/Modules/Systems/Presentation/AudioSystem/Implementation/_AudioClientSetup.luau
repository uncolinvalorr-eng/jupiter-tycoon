--!strict

const SoundService = game:GetService("SoundService")

const ContentLibrary = require("@game/ServerScriptService/Modules/Utilities/ContentLibrary")

const AudioClientService = require("../SystemPackage/AudioClientService")

-- Sounds come from Content/Sounds/<id>, and music from every Sound in
-- Content/Music/<Mood>. See places/main/content/README.md.

local Module = {}

local function findSound(soundId: string): Sound?
	local sound = ContentLibrary.find("Sounds", { soundId })
	return if sound and sound:IsA("Sound") then sound else nil
end

local function findTracks(mood: string): { Sound }
	local tracks: { Sound } = {}
	local music = ContentLibrary.getFolder("Music")
	local folder = if music then music:FindFirstChild(mood) else nil
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Sound") then
				table.insert(tracks, child)
			end
		end
	end
	return tracks
end

local function findGroup(name: string): SoundGroup?
	local group = SoundService:FindFirstChild(name)
	return if group and group:IsA("SoundGroup") then group else nil
end

function Module:Init()
	AudioClientService:SetSoundFinder(findSound)
	AudioClientService:SetTrackFinder(findTracks)
	AudioClientService:SetSoundGroups({
		Music = findGroup("Music"),
		Effects = findGroup("Effects"),
	})
end

function Module:Start()
	-- The templates stay in ReplicatedStorage for the whole session, so once
	-- loaded every sound stays cached.
	local sounds: { Instance } = {}
	for _, category in { "Sounds", "Music" } :: { ContentLibrary.Category } do
		local folder = ContentLibrary.getFolder(category :: ContentLibrary.Category)
		if folder then
			for _, descendant in folder:GetDescendants() do
				if descendant:IsA("Sound") then
					table.insert(sounds, descendant)
				end
			end
		end
	end
	task.spawn(function()
		AudioClientService:PreloadAsync(sounds)
	end)
end

return Module
