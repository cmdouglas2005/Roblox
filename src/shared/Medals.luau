-- Medals: little badges that pop up at the bottom of the screen when you get a
-- kill, for great plays like a headshot, two kills in a row or getting back
-- at whoever ate you last. Each medal also gives bonus XP.
--
-- The server decides which medals you earned (RoundService) and sends them
-- with the Medal remote; the HUD (Hud.client.luau) shows them.
-- Names come from the design brief. Change the numbers here to tune them.

export type Medal = {
	Name: string, -- shown under the badge
	Icon: string, -- emoji in the middle of the badge
	Color: Color3, -- badge color
	Text: string, -- what it's for
	XP: number, -- bonus XP on top of the kill
}

local Medals = {}

Medals.MultiKillWindow = 4 -- seconds between kills for Double Serving, Triple Stack, Full Combo
Medals.LongRange = 90 -- studs away for Special Delivery
Medals.LeaderMinKills = 3 -- the leader needs at least this many kills for Head Chef
Medals.ShutdownStreak = 5 -- ending a streak this long earns Kitchen Closed
Medals.StreakSteps = { 5, 10, 15 } -- the killstreak meter's marks

Medals.List = {
	WellDone = {
		Name = "Well Done", Icon = "🍳", Color = Color3.fromRGB(255, 160, 70),
		Text = "An elimination", XP = 0,
	},
	ExtraCrispy = {
		Name = "Extra Crispy", Icon = "🍗", Color = Color3.fromRGB(255, 205, 60),
		Text = "A headshot elimination", XP = 25,
	},
	DoubleServing = {
		Name = "Double Serving", Icon = "🍔", Color = Color3.fromRGB(255, 120, 90),
		Text = "2 eliminations in a row, fast", XP = 50,
	},
	TripleStack = {
		Name = "Triple Stack", Icon = "🥞", Color = Color3.fromRGB(255, 90, 140),
		Text = "3 eliminations in a row, fast", XP = 75,
	},
	FullCombo = {
		Name = "Full Combo", Icon = "🍱", Color = Color3.fromRGB(200, 90, 255),
		Text = "4 or more eliminations in a row, fast", XP = 100,
	},
	FiveCourseMeal = {
		Name = "Five-Course Meal", Icon = "🍽️", Color = Color3.fromRGB(255, 140, 40),
		Text = "5 eliminations without getting eaten", XP = 100,
	},
	AllYouCanEat = {
		Name = "All You Can Eat", Icon = "🍕", Color = Color3.fromRGB(255, 80, 60),
		Text = "10 eliminations without getting eaten", XP = 150,
	},
	EndlessBuffet = {
		Name = "Endless Buffet", Icon = "👑", Color = Color3.fromRGB(255, 220, 90),
		Text = "15 eliminations without getting eaten (and every 5 after)", XP = 200,
	},
	OrderUp = {
		Name = "Order Up", Icon = "🔔", Color = Color3.fromRGB(120, 220, 140),
		Text = "The first elimination of the match", XP = 50,
	},
	SpecialDelivery = {
		Name = "Special Delivery", Icon = "📦", Color = Color3.fromRGB(110, 190, 255),
		Text = "An elimination from far away", XP = 50,
	},
	ServedCold = {
		Name = "Served Cold", Icon = "🧊", Color = Color3.fromRGB(140, 230, 255),
		Text = "Ate whoever ate you last", XP = 50,
	},
	HeadChef = {
		Name = "Head Chef", Icon = "⭐", Color = Color3.fromRGB(255, 230, 120),
		Text = "Ate the player in first place", XP = 50,
	},
	KitchenClosed = {
		Name = "Kitchen Closed", Icon = "🛑", Color = Color3.fromRGB(255, 100, 100),
		Text = "Ended someone's streak of 5 or more", XP = 75,
	},
	Tenderized = {
		Name = "Tenderized", Icon = "🥖", Color = Color3.fromRGB(230, 180, 110),
		Text = "A melee elimination", XP = 25,
	},
	ClosingTime = {
		Name = "Closing Time", Icon = "🌙", Color = Color3.fromRGB(150, 130, 255),
		Text = "The elimination that won the match", XP = 100,
	},
} :: { [string]: Medal }

-- The order medals show up in, left to right
Medals.Order = {
	"WellDone", "ExtraCrispy", "Tenderized", "SpecialDelivery", "DoubleServing", "TripleStack", "FullCombo",
	"OrderUp", "ServedCold", "HeadChef", "KitchenClosed", "FiveCourseMeal", "AllYouCanEat", "EndlessBuffet", "ClosingTime",
}

-- The medal for a kill streak this long (nil if it isn't a step)
function Medals.forStreak(streak: number): string?
	if streak == 5 then
		return "FiveCourseMeal"
	elseif streak == 10 then
		return "AllYouCanEat"
	elseif streak >= 15 and streak % 5 == 0 then
		return "EndlessBuffet"
	end
	return nil
end

-- The medal for this many quick kills in a row (nil for just one)
function Medals.forMultiKill(count: number): string?
	if count == 2 then
		return "DoubleServing"
	elseif count == 3 then
		return "TripleStack"
	elseif count >= 4 then
		return "FullCombo"
	end
	return nil
end

-- Sorts a list of medal ids into the order they show up in
function Medals.sort(ids: { string })
	local rank: { [string]: number } = {}
	for i, id in Medals.Order do
		rank[id] = i
	end
	table.sort(ids, function(a, b)
		return (rank[a] or 99) < (rank[b] or 99)
	end)
end

-- Total bonus XP for a list of medals
function Medals.xpFor(ids: { string }): number
	local total = 0
	for _, id in ids do
		local medal = Medals.List[id]
		if medal then
			total += medal.XP
		end
	end
	return total
end

return Medals
