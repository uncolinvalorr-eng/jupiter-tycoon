--!strict

local Module = {}

-- The server keeps the run's state in this Configuration's attributes, and
-- clients read them through WaveSharedService.
Module.State = script.State

return Module
