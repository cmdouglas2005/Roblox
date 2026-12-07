-- FpsState: notes shared between your own scripts (weapons, movement, the
-- screen, the first-person arms), so they can react to each other.

local FpsState = {
	tool = nil :: Tool?, -- the weapon in your hands
	ammo = nil :: number?, -- your ammo, counted on your computer so it updates instantly
	stance = "Stand", -- "Stand", "Crouch", "Prone" (lying down) or "Slide"
	zoomed = false, -- looking through a sniper scope
	zoomFov = 30, -- how zoomed in the scope is (smaller = more zoom)
	bloom = 0, -- 0 to 1, how far the crosshair opened from shooting
	lastShot = 0, -- os.clock() of your last shot
	pouring = false, -- pouring a sugar packet
	pourStarted = 0, -- os.clock() when the pour started
	cancelSugar = nil :: (() -> ())?, -- set by WeaponClient
	throwingUntil = 0, -- os.clock() when your grenade throw (G) finishes
}

return FpsState
