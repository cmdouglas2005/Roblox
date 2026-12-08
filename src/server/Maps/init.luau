-- Maps: the list of maps in the rotation.
-- To add a map: copy one of the map files in this folder, rename it,
-- change what it builds, and add it to this list.
--
-- Each map has:
--   Name         shown on the vote pads and the screen
--   build(folder) builds the map and returns { Spawns = {...}, Pickups = {...} }
--   Lighting     (optional) lighting settings, e.g. { ClockTime = 17.7 } for sunset
--   Fighters     (optional) bots fill the match up to this many fighters
--                (GameConfig.FillWithBotsTo if left out)

return {
	require(script.FoodCourt),
	require(script.Kitchen),
	require(script.Rooftop),
	require(script.Mall),
	require(script.BarDiner), -- built by Ropilot
}
