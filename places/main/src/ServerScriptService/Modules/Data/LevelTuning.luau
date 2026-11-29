--!strict

-- Levels last one run (permanent mode will save them). Each level gives one
-- skill point. Enemy kill XP lives in EnemyCatalog.
--
-- XP to go from a level to the next is XpBase * level ^ XpExponent, rounded
-- to a multiple of 5: 20 for level 1, 705 for level 10, 3475 for level 29.
-- With the current waves, a duo reaches the max level around wave 46 and a
-- full team just before the final wave; solo players, who earn every kill,
-- get there around wave 40.
return {
	MaxLevel = 30,
	XpBase = 22,
	XpExponent = 1.5,
	-- XP every player gets when a wave is cleared: base, plus this much per wave number.
	WaveXpBase = 40,
	WaveXpPerWave = 10,
}
