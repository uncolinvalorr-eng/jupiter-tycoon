--!strict

export type AbilityConfig = {
	Id: string,
	DisplayName: string,
	Description: string,
	Cooldown: number, -- seconds
	Params: { [string]: number },
}

-- Runs an ability for a player. The aim point is where the player aimed,
-- already checked to be a real point near them.
export type Handler = (player: Player, config: AbilityConfig, aimPoint: Vector3) -> ()

return {}
