--!strict

local Module = {}

-- Client to server: the world point the player aims at.
Module.Fire = script.Fire
-- Client to server: reload the equipped weapon.
Module.Reload = script.Reload
-- Server to clients: the shooter, where each pellet ended, and where pellets hit something.
Module.Shot = script.Shot

return Module
