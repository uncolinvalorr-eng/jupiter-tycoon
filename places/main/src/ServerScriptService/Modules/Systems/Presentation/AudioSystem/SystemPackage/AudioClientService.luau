--!strict

const ContentProvider = game:GetService("ContentProvider")
const SoundService = game:GetService("SoundService")
const TweenService = game:GetService("TweenService")

const CROSSFADE = TweenInfo.new(2, Enum.EasingStyle.Sine)
-- One sound id plays at most once in this window, so a burst of hits or
-- drops sounds like one hit instead of stacking into a roar.
const REPEAT_WINDOW = 0.05
-- Removes a world sound that never reports Ended, such as one that failed to load.
const WORLD_SOUND_TIMEOUT = 30

export type SoundGroups = {
	Music: SoundGroup?,
	Effects: SoundGroup?,
}

local Module = {}

local findSound: (soundId: string) -> Sound? = function(_soundId)
	return nil
end
local findTracks: (mood: string) -> { Sound } = function(_mood)
	return {}
end
local groups: SoundGroups = {}
local lastPlayedAt: { [string]: number? } = {}
local worldContainer: Folder? = nil
local uiContainer: Folder? = nil

local currentMood: string? = nil
local currentTrack: Sound? = nil
local lastTemplate: Sound? = nil
-- Bumped on every mood change, so a track ending from an older mood starts nothing.
local moodToken = 0
local random = Random.new()

local function getContainer(existing: Folder?, name: string, parent: Instance): Folder
	if existing and existing.Parent then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

--[[
	Sets where sound effects come from: a function returning the Sound for an
	id, or nil when the game has none. The Sound is cloned, never played.
]]
function Module:SetSoundFinder(finder: (soundId: string) -> Sound?)
	findSound = finder
end

--[[
	Sets where music comes from: a function returning every track for a mood.
	Tracks are cloned, never played.
]]
function Module:SetTrackFinder(finder: (mood: string) -> { Sound })
	findTracks = finder
end

--[[
	Sets the SoundGroups music and effects play through, so one volume knob
	turns each up or down. A Sound that names its own SoundGroup keeps it.
]]
function Module:SetSoundGroups(soundGroups: SoundGroups)
	groups = soundGroups
end

--[[
	Loads every given sound now, so the first time each plays it starts at
	once. Yields until they load.
]]
function Module:PreloadAsync(sounds: { Instance })
	ContentProvider:PreloadAsync(sounds)
end

--[[
	Plays a sound effect by id. With a position it plays in the world there;
	without one it plays flat, like a UI sound. Does nothing for an id the
	game has no sound for.
]]
function Module:PlaySound(soundId: string, position: Vector3?)
	local template = findSound(soundId)
	if not template then
		return
	end

	local now = os.clock()
	local lastPlayed = lastPlayedAt[soundId]
	if lastPlayed and now - lastPlayed < REPEAT_WINDOW then
		return
	end
	lastPlayedAt[soundId] = now

	local sound = template:Clone()
	sound.Looped = false
	if not sound.SoundGroup then
		sound.SoundGroup = groups.Effects
	end

	local holder: Instance = sound
	if position then
		local part = Instance.new("Part")
		part.Name = soundId
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Position = position
		sound.Parent = part
		worldContainer = getContainer(worldContainer, "Sounds", workspace)
		part.Parent = worldContainer
		holder = part
	else
		uiContainer = getContainer(uiContainer, "UiSounds", SoundService)
		sound.Parent = uiContainer
	end

	sound.Ended:Once(function()
		holder:Destroy()
	end)
	task.delay(WORLD_SOUND_TIMEOUT, function()
		if holder.Parent then
			holder:Destroy()
		end
	end)
	sound:Play()
end

local function fadeOut(track: Sound)
	local tween = TweenService:Create(track, CROSSFADE, { Volume = 0 })
	tween.Completed:Once(function()
		track:Destroy()
	end)
	tween:Play()
end

local function playNextTrack(token: number)
	local mood = currentMood
	if token ~= moodToken or not mood then
		return
	end

	local tracks = findTracks(mood)
	if #tracks == 0 then
		currentTrack = nil
		return
	end
	-- Avoid playing the same track twice in a row when the mood has others.
	local template = tracks[random:NextInteger(1, #tracks)]
	if template == lastTemplate and #tracks > 1 then
		template = tracks[(table.find(tracks, template) :: number) % #tracks + 1]
	end
	lastTemplate = template

	local track = template:Clone()
	track.Looped = false
	if not track.SoundGroup then
		track.SoundGroup = groups.Music
	end
	track.Volume = 0
	uiContainer = getContainer(uiContainer, "UiSounds", SoundService)
	track.Parent = uiContainer
	track.Ended:Once(function()
		track:Destroy()
		playNextTrack(token)
	end)
	track:Play()
	TweenService:Create(track, CROSSFADE, { Volume = template.Volume }):Play()
	currentTrack = track
end

--[[
	Switches the music to a mood's playlist, crossfading from the current
	track. The playlist shuffles and repeats. Nil fades to silence.
]]
function Module:SetMood(mood: string?)
	if mood == currentMood then
		return
	end
	currentMood = mood
	moodToken += 1

	local previous = currentTrack
	currentTrack = nil
	if previous then
		fadeOut(previous)
	end
	playNextTrack(moodToken)
end

return Module
