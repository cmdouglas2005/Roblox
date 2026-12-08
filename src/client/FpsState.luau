-- FpsState: notes shared between your own scripts (weapons, movement, the
-- screen, the first-person arms), so they can react to each other.

local FpsState = {
	tool = nil :: Tool?, -- the weapon in your hands
	ammo = nil :: number?, -- your ammo, counted on your computer so it updates instantly
	stance = "Stand", -- "Stand", "Crouch", "Prone" (lying down) or "Slide"
	aimHeld = false, -- right mouse button (or L2) is held down
	aiming = false, -- aiming down sights right now (right-click, with a weapon that can)
	aimFov = 55, -- how zoomed in aiming is for the weapon in your hands (smaller = more zoom)
	aimAmount = 0, -- 0 to 1, how far the weapon has come up to your eye
	bloom = 0, -- 0 to 1, how far the crosshair opened from shooting
	lastShot = 0, -- os.clock() of your last shot
	pouring = false, -- pouring a sugar packet
	pourStarted = 0, -- os.clock() when the pour started
	cancelSugar = nil :: (() -> ())?, -- set by WeaponClient
	throwingUntil = 0, -- os.clock() when your grenade throw (Q, E or X) finishes
	quickMeleeUntil = 0, -- os.clock() when your quick melee swing (F) finishes
}

return FpsState
