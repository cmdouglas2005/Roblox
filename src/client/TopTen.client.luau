-- TopTen: the 10 best players of the match across the top of the screen,
-- each with their face and how many kills they have. Players show their
-- Roblox headshot; bots show a picture of their own head (hair, hats and
-- all). If you're not in the top 10, you get your own spot at the end.
-- In Team Deathmatch each face has its team's color around it.
-- On phones (and other small screens) it's smaller and shows just the top 3
-- (plus you): tap the arrow at its end to see all 10.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local player = Players.LocalPlayer

local SHOWN = 10
local SHOWN_SMALL = 3 -- on phones, until you tap to see all 10
local SLOT = Vector2.new(64, 82)
local FACE = 56
local GAP = 6
local TOP = 54 -- just under the match timer
local CARD = Color3.fromRGB(28, 26, 34)
local PLAIN_EDGE = Color3.fromRGB(70, 64, 80)
local YOU = Color3.fromRGB(255, 215, 90)
local MEDALS = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(205, 215, 228), Color3.fromRGB(215, 140, 80) }
-- Head attachments: an accessory using one of these sits on the head
local HEAD_SPOTS = { HatAttachment = true, HairAttachment = true, FaceFrontAttachment = true, FaceCenterAttachment = true }

local TEAM_COLORS: { [string]: Color3 } = {}
for _, info in GameConfig.Teams do
	TEAM_COLORS[info.Name] = info.Color
end

local gui = Instance.new("ScreenGui")
gui.Name = "TopTen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2 -- menus go over it
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.BackgroundTransparency = 1
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.new(0.5, 0, 0, TOP)
bar.Size = UDim2.fromOffset((SHOWN + 1) * (SLOT.X + GAP) + 10, SLOT.Y + 6)
bar.Visible = false
bar.Parent = gui
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, GAP)
layout.Parent = bar

-- Phones: a small bar with the top 3 (tap the arrow for all 10)
local expanded = false
local function smallScreen(): boolean
	local camera = workspace.CurrentCamera
	local narrow = camera ~= nil and camera.ViewportSize.X < 900
	return narrow or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

-- Shrink it on narrow screens (phones) so it never runs off the sides
local barScale = Instance.new("UIScale")
barScale.Parent = bar
local function fitToScreen()
	local camera = workspace.CurrentCamera
	if camera then
		local fit = (camera.ViewportSize.X - 30) / bar.Size.X.Offset
		local small = smallScreen()
		barScale.Scale = math.clamp(fit, 0.4, if small and not expanded then 0.62 else 1)
	end
end

---------------------------------------------------------------- Faces

-- Player headshots come straight from Roblox
local userIds: { [string]: number } = {}
local function headshotOf(name: string): string?
	local other = Players:FindFirstChild(name)
	if other and other:IsA("Player") then
		userIds[name] = other.UserId
	end
	local userId = userIds[name]
	if not userId or userId <= 0 then
		return nil -- Studio test players have no picture
	end
	return string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId)
end

-- Bots: copy the live bot's head and head accessories once, and keep it
local botHeads: { [string]: Model } = {}

local function cleanCopy(part: BasePart, head: BasePart): BasePart?
	local wasArchivable = part.Archivable
	part.Archivable = true
	local copy = part:Clone()
	part.Archivable = wasArchivable
	if not copy then
		return nil
	end
	for _, thing in copy:GetDescendants() do
		if thing:IsA("JointInstance") or thing:IsA("Constraint") or thing:IsA("WeldConstraint")
			or thing:IsA("BaseScript") or thing:IsA("Sound") or thing:IsA("ParticleEmitter") then
			thing:Destroy()
		end
	end
	copy.Anchored = true
	copy.CFrame = head.CFrame:ToObjectSpace(part.CFrame) -- the head sits in the middle, facing -Z
	return copy
end

local function botHead(name: string): Model?
	local cached = botHeads[name]
	if cached then
		return cached
	end
	local bots = workspace:FindFirstChild("Bots")
	local model = bots and bots:FindFirstChild(name)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local head = model and model:FindFirstChild("Head")
	-- Only while it's alive (when it's eaten its hats fall off)
	if not model or not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") then
		return nil
	end
	local copy = Instance.new("Model")
	copy.Name = name
	local headCopy = cleanCopy(head, head)
	if not headCopy then
		return nil
	end
	headCopy.Parent = copy
	copy.PrimaryPart = headCopy
	for _, accessory in model:GetChildren() do
		local handle = accessory:IsA("Accessory") and accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			for _, spot in handle:GetChildren() do
				if spot:IsA("Attachment") and HEAD_SPOTS[spot.Name] then
					local handleCopy = cleanCopy(handle, head)
					if handleCopy then
						handleCopy.Parent = copy
					end
					break
				end
			end
		end
	end
	botHeads[name] = copy
	return copy
end

local function showBotHead(view: ViewportFrame, name: string): boolean
	local head = botHead(name)
	if not head then
		return false
	end
	local copy = head:Clone()
	local size = (head.PrimaryPart :: BasePart).Size
	copy.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local focus = Vector3.new(0, size.Y * 0.12, 0)
	-- From the front (faces look toward -Z), turned a little, like a headshot
	local direction = (CFrame.Angles(0, math.rad(-18), 0) * Vector3.new(0, 0.12, -1)).Unit
	camera.CFrame = CFrame.lookAt(focus + direction * math.max(size.X, size.Y) * 3.9, focus)
	camera.Parent = view
	view.CurrentCamera = camera
	return true
end

---------------------------------------------------------------- Slots

type Slot = {
	Frame: Frame,
	Stroke: UIStroke,
	Photo: ImageLabel,
	View: ViewportFrame,
	Letter: TextLabel,
	Kills: TextLabel,
	Badge: Frame,
	Rank: TextLabel,
	Face: string?, -- whose face is showing ("" = waiting for a bot to spawn)
}
local slots: { Slot } = {}

local function makeSlot(order: number): Slot
	local frame = UiKit.frame({
		Size = UDim2.fromOffset(SLOT.X, SLOT.Y),
		BackgroundColor3 = CARD,
		BackgroundTransparency = 0.15,
		LayoutOrder = order,
		Visible = false,
		Parent = bar,
	})
	UiKit.corner(frame, 10)
	local stroke = UiKit.stroke(frame, PLAIN_EDGE, 2)

	local faceBack = UiKit.frame({
		Size = UDim2.fromOffset(FACE, FACE),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		BackgroundColor3 = Color3.fromRGB(60, 56, 72),
		Parent = frame,
	})
	UiKit.corner(faceBack, 8)
	local letter = UiKit.text({
		Size = UDim2.fromScale(1, 1),
		TextSize = 30,
		TextTransparency = 0.3,
		Text = "",
		Parent = faceBack,
	})
	local photo = Instance.new("ImageLabel")
	photo.Size = UDim2.fromScale(1, 1)
	photo.BackgroundTransparency = 1
	photo.ScaleType = Enum.ScaleType.Fit
	photo.Parent = faceBack
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 165, 175)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.35, -0.6, 1) -- lights the face from the front
	view.Parent = faceBack

	local kills = UiKit.text({
		Size = UDim2.new(1, 0, 0, 20),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		TextSize = 20,
		Text = "",
		Parent = frame,
	})

	-- Rank in a little circle on the top-left corner
	local badge = UiKit.frame({
		Size = UDim2.fromOffset(22, 22),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = PLAIN_EDGE,
		ZIndex = 3,
		Parent = frame,
	})
	UiKit.corner(badge, 11)
	UiKit.stroke(badge, Color3.new(0, 0, 0), 1.5)
	local rank = UiKit.text({
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		ZIndex = 3,
		Text = "",
		Parent = badge,
	})
	return {
		Frame = frame,
		Stroke = stroke,
		Photo = photo,
		View = view,
		Letter = letter,
		Kills = kills,
		Badge = badge,
		Rank = rank,
		Face = nil,
	}
end

for i = 1, SHOWN + 1 do
	-- Slot 11 is yours, when you're not in the top 10 (with a gap before it)
	table.insert(slots, makeSlot(if i > SHOWN then i + 1 else i))
end
local gapBeforeYou = Instance.new("Frame")
gapBeforeYou.BackgroundTransparency = 1
gapBeforeYou.Size = UDim2.fromOffset(6, 1)
gapBeforeYou.LayoutOrder = SHOWN + 1
gapBeforeYou.Visible = false
gapBeforeYou.Parent = bar

-- The arrow (small screens only): see all 10, or just the top 3 again
local expandButton = UiKit.button({
	Size = UDim2.fromOffset(34, SLOT.Y),
	BackgroundColor3 = CARD,
	BackgroundTransparency = 0.15,
	Text = "▼",
	TextSize = 22,
	LayoutOrder = SHOWN + 10,
	Visible = false,
	Parent = bar,
})
local refresh -- defined below
expandButton.MouseButton1Click:Connect(function()
	expanded = not expanded
	refresh()
end)

type Entry = { Name: string, Kills: number, Deaths: number, Bot: boolean?, Team: string? }

local waitingForBots = false

local function showFace(slot: Slot, entry: Entry)
	local wanted = entry.Name
	if slot.Face == wanted then
		return
	end
	local view: any = slot.View
	view:ClearAllChildren()
	view.CurrentCamera = nil
	slot.Photo.Image = ""
	-- Their first letter, until there's a face to show
	slot.Letter.Text = string.upper(string.sub(entry.Name, 1, 1))
	slot.Letter.Visible = true
	if entry.Bot then
		if showBotHead(slot.View, entry.Name) then
			slot.Face = wanted
			slot.Letter.Visible = false
		else
			slot.Face = nil -- try again once the bot is back on its feet
			waitingForBots = true
		end
	else
		local headshot = headshotOf(entry.Name)
		if headshot then
			slot.Photo.Image = headshot
			slot.Letter.Visible = false
		end
		slot.Face = wanted
	end
end

local function fill(slot: Slot, entry: Entry, place: number)
	slot.Frame.Visible = true
	showFace(slot, entry)
	local isMe = entry.Name == player.Name
	local teamColor = if entry.Team then TEAM_COLORS[entry.Team] else nil
	slot.Stroke.Color = if isMe then YOU else teamColor or PLAIN_EDGE
	slot.Stroke.Thickness = if isMe then 3 else 2
	slot.Kills.Text = tostring(entry.Kills)
	slot.Kills.TextColor3 = if isMe then YOU else Color3.new(1, 1, 1)
	slot.Rank.Text = tostring(place)
	slot.Rank.TextSize = if place >= 100 then 11 elseif place >= 10 then 13 else 15
	local medal = MEDALS[place]
	slot.Badge.BackgroundColor3 = medal or (if isMe then YOU else PLAIN_EDGE)
	slot.Rank.TextColor3 = if medal or isMe then Color3.fromRGB(40, 30, 20) else Color3.new(1, 1, 1)
end

refresh = function()
	waitingForBots = false
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local raw = ReplicatedStorage:GetAttribute("Scoreboard")
	local list: { Entry } = {}
	if typeof(raw) == "string" and (state == "Playing" or state == "RoundOver") then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and typeof(decoded) == "table" then
			list = decoded
		end
	end
	bar.Visible = #list > 0
	local myPlace: number? = nil
	for place, entry in list do
		if entry.Name == player.Name then
			myPlace = place
		end
	end
	local small = smallScreen()
	local shown = if small and not expanded then SHOWN_SMALL else SHOWN
	for i = 1, SHOWN do
		local entry = list[i]
		if entry and i <= shown then
			fill(slots[i], entry, i)
		else
			slots[i].Frame.Visible = false
		end
	end
	local mySlot = slots[SHOWN + 1]
	if myPlace and myPlace > shown then
		fill(mySlot, list[myPlace], myPlace)
	else
		mySlot.Frame.Visible = false
	end
	gapBeforeYou.Visible = mySlot.Frame.Visible
	expandButton.Visible = small and #list > SHOWN_SMALL
	expandButton.Text = if expanded then "▲" else "▼"
	fitToScreen()
end

ReplicatedStorage:GetAttributeChangedSignal("Scoreboard"):Connect(refresh)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(function()
	if ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
		-- New match, new bots
		table.clear(botHeads)
		for _, slot in slots do
			slot.Face = nil
		end
	end
	refresh()
end)
local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		refresh() -- a narrow screen shows fewer faces
	end)
end
refresh()

-- A bot that was down when it reached the top 10 gets its face when it respawns
task.spawn(function()
	while true do
		task.wait(1)
		if waitingForBots and bar.Visible then
			refresh()
		end
	end
end)
