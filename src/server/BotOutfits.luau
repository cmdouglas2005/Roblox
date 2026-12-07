-- BotOutfits: real Roblox catalog clothes for the bots, so they look like
-- normal players. Bots can wear any catalog item; nobody has to buy it.
--
-- To change what bots wear, add or remove ids below. An item's id is the
-- number in its catalog web address: roblox.com/catalog/<id>/<name>
-- Each id is checked with Roblox the first time a bot picks it, and skipped
-- if it isn't that kind of item (or was taken off the catalog).

local MarketplaceService = game:GetService("MarketplaceService")

local BotOutfits = {}

-- Real catalog items, looked up on 2026-12-07. Faces are Roblox's classic
-- faces (no longer sold, but they still work on characters).
BotOutfits.Items = {
	Shirts = {
		607785314, -- ROBLOX Jacket
		3670737444, -- Roblox Shirt - Simple Pattern
		144076358, -- Blue and Black Motorcycle Shirt
		398633584, -- Denim Jacket with White Hoodie
		382538059, -- Green Jersey
		398635081, -- Blue Plaid Shirt
		398634295, -- Pastel Starburst Top with Gray Jacket
		4047886060, -- Purple and Teal Top
		4047884939, -- My Favorite Pizza Shirt
		4047884046, -- Guitar Tee with Black Jacket
		144076436, -- Grey Striped Shirt with Denim Jacket
		382537702, -- Teal Shirt
		382538295, -- Guitar Tee with Black Jacket
		382537085, -- I <3 Pizza Shirt
		10812100921, -- Hoodie
		3469262007, -- Hoodie
		881361325, -- Hoodie
		1502215834, -- Hoodie
		6169857467, -- Hoodie
		4991854029, -- Flannel
		584117948, -- Flannel
		584113377, -- Flannel
		6409726097, -- Flannel
		4806538228, -- Flannel
		6095379590, -- Jacket
		116000235, -- Jacket
		6554200369, -- Grey Suit with Black Vest
		6553589977, -- White Suit with Black Vest
		13431622406, -- White Tee
		10752453625, -- Grey and Black Striped Sweater
	},
	Pants = {
		398633812, -- Black Jeans with White Shoes
		398635338, -- Ripped Skater Pants
		398634487, -- Beautiful You Jeans
		144076760, -- Dark Green Jeans
		382538503, -- Black Jeans with Sneakers
		382537950, -- Jean Shorts with White Shoes
		382537569, -- Black Jeans
		382537806, -- Jean Shorts
		129458426, -- Jeans
		129459077, -- Black Slacks
		3963288475, -- Jeans
		9963232056, -- Jeans
		6274296057, -- Jeans
		89414102, -- Jeans
		4810318173, -- Jeans
		3443414451, -- Jeans
		6554993857, -- Cargo
		12119634455, -- Cargo
		12249818667, -- Cargo
		13849833834, -- Cargo
		124186030724975, -- Cargo
		12598481285, -- Cargo Pants Grey Black
		3694331621, -- Shorts
		127917615, -- Shorts
		6487684173, -- Shorts
		5471907172, -- Shorts
		12771298432, -- Joggers
		3100321479, -- Joggers
		289310880, -- Joggers
		6555794614, -- White Suit with Black Vest (pants)
	},
	Hair = {
		63690008, -- Pal Hair
		2956239660, -- Belle Of Belfast Long Red Hair
		451221329, -- True Blue Hair
		1103003368, -- Orange Beanie with Black Hair
		376526888, -- Straight Blonde Hair
		16630147, -- Beautiful Hair for Beautiful People
		376524487, -- Blonde Spiked Hair
		376548738, -- Brown Charmer Hair
		376527350, -- Black Ponytail
		451220849, -- Lavender Updo
		13745548, -- Cinnamon Hair
		14815761, -- Black and Red
		553722174, -- Crimson Shaggy 2.0
		398673196, -- Blonde Action Ponytail
		727320877, -- Long Pastel Hair
		323476364, -- Brown Scene Hair
		17877340, -- Beautiful Brown Hair for Beautiful People
		398672920, -- Black Manga Hero Hair
		1708329071, -- Black Action Ponytail
		11913660, -- Black Pigtails
		417457139, -- Shaggy 2.0
		1772372988, -- Black Long and Straight Hair
		3814474927, -- Cool Side Shave
		212967757, -- Chestnut Style
		62234425, -- Brown Hair
	},
	Hats = {
		607702162, -- Roblox Baseball Cap
		417457461, -- ROBLOX 'R' Baseball Cap
		2646473721, -- Roblox Visor
		607700713, -- Roblox Logo Visor
		48474313, -- Red Roblox Cap
		68259961, -- Buddy's Baseball Cap
		3210191970, -- Buddy's Black Cap
		63689493, -- Hunter Snow Cap
		122277006, -- Canadian Toque
		125886373, -- Classic Fisherman's Cap
		425117435, -- Fancy Black Cowboy Hat
		96079043, -- Extreme Headphones
		277857132, -- Obvious Spy Cap
		10476359, -- Paper Hat
		3403874988, -- The Encierro Cap
		1374269, -- Kitty Ears
		617605556, -- Medieval Hood of Mystery
		11297708, -- Black Ninja Headband of the Silent Sun
		139152472, -- Holiday Crown
		273377471, -- Neon Blue Animal Hoodie
	},
	Faces = {
		144075659, -- Smile
		7074661, -- Classic Goof
		7074786, -- Check It
		209995366, -- Joyful Smile
		7699174, -- Silly Fun
		12145366, -- Freckles
		226217449, -- Laughing Fun
		7074729, -- Glee
		7317793, -- Good Intentioned
		616380929, -- The Winning Smile
		280988698, -- Super Happy Joy
		7074764, -- Chill
	},
	FaceAccessories = {
		376526673, -- Stylish Aviators
		376527500, -- Orange Shades
		11884330, -- Nerd Glasses
		62690529, -- Thick Rimmed Glasses 3.0
		51245241, -- Sleek Sunglasses
		125369932, -- Hipster Glasses
		30331986, -- Midnight Shades
		25931812, -- Rose Colored Glasses
	},
}

-- How often a bot wears each kind of item (1 = always)
BotOutfits.Chance = {
	Shirts = 1,
	Pants = 1,
	Hair = 0.85,
	Hats = 0.35,
	Faces = 0.9,
	FaceAccessories = 0.2,
}

-- Skin colors from the Roblox avatar editor
BotOutfits.SkinTones = {
	Color3.fromRGB(255, 224, 189),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(215, 160, 120),
	Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(175, 120, 85),
	Color3.fromRGB(124, 92, 70),
	Color3.fromRGB(105, 64, 40),
	Color3.fromRGB(86, 60, 45),
	Color3.fromRGB(245, 205, 48), -- classic Roblox yellow
}

-- The kind of catalog item each list holds (Roblox's AssetTypeId)
local ASSET_TYPES = {
	Shirts = 11,
	Pants = 12,
	Hair = 41,
	Hats = 8,
	Faces = 18,
	FaceAccessories = 42,
}

local checked: { [number]: boolean } = {}

local function isValid(id: number, assetType: number): boolean
	if checked[id] == nil then
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset)
		end)
		checked[id] = ok and type(info) == "table" and info.AssetTypeId == assetType
	end
	return checked[id]
end

-- A random working item from one of the lists, or 0 for none
local function pick(listName: string): number
	local list = BotOutfits.Items[listName]
	if not list or #list == 0 or math.random() > (BotOutfits.Chance[listName] or 1) then
		return 0
	end
	for _ = 1, 4 do -- a few tries, in case an item is gone
		local id = list[math.random(1, #list)]
		if isValid(id, ASSET_TYPES[listName]) then
			return id
		end
	end
	return 0
end

local function setSkin(description: HumanoidDescription, skin: Color3)
	description.HeadColor = skin
	description.TorsoColor = skin
	description.LeftArmColor = skin
	description.RightArmColor = skin
	description.LeftLegColor = skin
	description.RightLegColor = skin
end

-- A random outfit. This waits while it checks items with Roblox.
function BotOutfits.randomDescription(): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	setSkin(description, BotOutfits.SkinTones[math.random(1, #BotOutfits.SkinTones)])
	description.Shirt = pick("Shirts")
	description.Pants = pick("Pants")
	description.Face = pick("Faces")
	local hair = pick("Hair")
	if hair ~= 0 then
		description.HairAccessory = tostring(hair)
	end
	local hat = pick("Hats")
	if hat ~= 0 then
		description.HatAccessory = tostring(hat)
	end
	local faceAccessory = pick("FaceAccessories")
	if faceAccessory ~= 0 then
		description.FaceAccessory = tostring(faceAccessory)
	end
	return description
end

-- Plain colored body with no catalog items (used if the catalog can't load)
function BotOutfits.plainDescription(): HumanoidDescription
	local description = Instance.new("HumanoidDescription")
	local skin = BotOutfits.SkinTones[math.random(1, #BotOutfits.SkinTones)]
	local shirt = Color3.fromHSV(math.random(), 0.6, 0.9)
	setSkin(description, skin)
	description.TorsoColor = shirt
	description.LeftLegColor = shirt:Lerp(Color3.new(0, 0, 0), 0.4)
	description.RightLegColor = shirt:Lerp(Color3.new(0, 0, 0), 0.4)
	return description
end

return BotOutfits
