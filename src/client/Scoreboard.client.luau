-- Scoreboard: hold Tab to see everyone's kills, deaths, assists, level
-- and ping. In Team Deathmatch the
-- two teams are side by side. Between matches it lists who's in the lobby.
-- It replaces Roblox's own player list (which Tab used to open).

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Faces = require(script.Parent:WaitForChild("Faces"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local ROW_HEIGHT = 34
local MAX_ROWS = 12 -- per column
local COLUMN_WIDTH = 470
local YOU = Color3.fromRGB(255, 215, 90)
local ROW_COLOR = Color3.fromRGB(45, 40, 52)
local TEAM_COLORS: { [string]: Color3 } = {}
for _, info in GameConfig.Teams do
	TEAM_COLORS[info.Name] = info.Color
end

local gui = Instance.new("ScreenGui")
gui.Name = "Scoreboard"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local board = UiKit.frame({
	Size = UDim2.fromOffset(COLUMN_WIDTH * 2 + 40, 520),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47),
	BackgroundTransparency = 0.08,
	Parent = gui,
})
UiKit.corner(board, 14)
UiKit.stroke(board, UiKit.Accent, 3)
local boardScale = Instance.new("UIScale")
boardScale.Parent = board

local title = UiKit.text({
	Size = UDim2.new(1, -32, 0, 36),
	Position = UDim2.fromOffset(16, 10),
	TextSize = 28,
	TextColor3 = UiKit.Accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "SCOREBOARD",
	Parent = board,
})
local subtitle = UiKit.text({
	Size = UDim2.new(1, -32, 0, 36),
	Position = UDim2.fromOffset(16, 10),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTransparency = 0.15,
	Text = "",
	Parent = board,
})

---------------------------------------------------------------- Columns and rows

type Row = {
	Frame: Frame,
	Stroke: UIStroke,
	Rank: TextLabel,
	Photo: ImageLabel,
	View: ViewportFrame,
	Letter: TextLabel,
	Name: TextLabel,
	Level: TextLabel,
	Kills: TextLabel,
	Deaths: TextLabel,
	Assists: TextLabel,
	Ping: TextLabel,
	Face: string?,
}
type Column = { Frame: Frame, Header: TextLabel, Headings: { [string]: TextLabel }, Rows: { Row } }

-- Where each number sits in a row (its right edge, from the row's right
-- edge) and how wide it is
local STAT_X = { Level = -194, Kills = -154, Deaths = -114, Assists = -74, Ping = -8 }
local STAT_WIDTH = { Level = 50, Kills = 38, Deaths = 38, Assists = 38, Ping = 62 }

local function cell(parent: GuiObject, x: number, width: number, text: string, size: number?): TextLabel
	return UiKit.text({
		Size = UDim2.new(0, width, 1, 0),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, x, 0, 0),
		TextSize = size or 18,
		Text = text,
		Parent = parent,
	})
end

local function makeRow(parent: Frame, index: number): Row
	local frame = UiKit.frame({
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Position = UDim2.fromOffset(0, 34 + (index - 1) * (ROW_HEIGHT + 4)),
		BackgroundColor3 = ROW_COLOR,
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = parent,
	})
	UiKit.corner(frame, 8)
	local stroke = UiKit.stroke(frame, YOU, 2)
	stroke.Enabled = false
	local rank = UiKit.text({
		Size = UDim2.fromOffset(30, ROW_HEIGHT),
		TextSize = 16,
		TextTransparency = 0.2,
		Text = "",
		Parent = frame,
	})
	local faceBack = UiKit.frame({
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.fromOffset(32, 3),
		BackgroundColor3 = Color3.fromRGB(70, 64, 82),
		Parent = frame,
	})
	UiKit.corner(faceBack, 6)
	faceBack.ClipsDescendants = true
	local letter = UiKit.text({ Size = UDim2.fromScale(1, 1), TextSize = 16, Text = "", Parent = faceBack })
	local photo = Instance.new("ImageLabel")
	photo.Size = UDim2.fromScale(1, 1)
	photo.BackgroundTransparency = 1
	photo.Parent = faceBack
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 165, 175)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.35, -0.6, 1)
	view.Parent = faceBack
	local name = UiKit.text({
		Size = UDim2.new(1, -316, 1, 0),
		Position = UDim2.fromOffset(68, 0),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Parent = frame,
	})
	return {
		Frame = frame,
		Stroke = stroke,
		Rank = rank,
		Photo = photo,
		View = view,
		Letter = letter,
		Name = name,
		Level = cell(frame, STAT_X.Level, STAT_WIDTH.Level, "", 15),
		Kills = cell(frame, STAT_X.Kills, STAT_WIDTH.Kills, ""),
		Deaths = cell(frame, STAT_X.Deaths, STAT_WIDTH.Deaths, ""),
		Assists = cell(frame, STAT_X.Assists, STAT_WIDTH.Assists, ""),
		Ping = cell(frame, STAT_X.Ping, STAT_WIDTH.Ping, "", 16),
		Face = nil,
	}
end

local function makeColumn(x: number): Column
	local frame = UiKit.frame({
		Size = UDim2.new(0, COLUMN_WIDTH, 1, -60),
		Position = UDim2.fromOffset(x, 52),
		BackgroundTransparency = 1,
		Parent = board,
	})
	local header = UiKit.text({
		Size = UDim2.new(1, -254, 0, 28),
		Position = UDim2.fromOffset(4, 0),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
		Parent = frame,
	})
	-- Column names
	local names = UiKit.frame({ Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = frame })
	local headings = {}
	for key, text in { Level = "LV", Kills = "K", Deaths = "D", Assists = "A", Ping = "PING" } do
		local heading = cell(names, STAT_X[key], STAT_WIDTH[key], text, 15)
		heading.TextTransparency = 0.3
		headings[key] = heading
	end
	local rows = {}
	for i = 1, MAX_ROWS do
		table.insert(rows, makeRow(frame, i))
	end
	return { Frame = frame, Header = header, Headings = headings, Rows = rows }
end

local columns = { makeColumn(16), makeColumn(16 + COLUMN_WIDTH + 8) }

---------------------------------------------------------------- Filling it in

type Entry = { Name: string, Kills: number?, Deaths: number?, Assists: number?, Bot: boolean?, Team: string?, Level: number?, Ping: number? }

local function showFace(row: Row, entry: Entry)
	if row.Face == entry.Name then
		return
	end
	local view: any = row.View
	view:ClearAllChildren()
	view.CurrentCamera = nil
	row.Photo.Image = ""
	row.Letter.Text = string.upper(string.sub(entry.Name, 1, 1))
	row.Letter.Visible = true
	if entry.Bot then
		if Faces.showBotHead(row.View, entry.Name) then
			row.Face = entry.Name
			row.Letter.Visible = false
		else
			row.Face = nil -- the bot is down: try again next time
		end
	else
		local headshot = Faces.headshotOf(entry.Name)
		if headshot then
			row.Photo.Image = headshot
			row.Letter.Visible = false
		end
		row.Face = entry.Name
	end
end

local function pingOf(entry: Entry): number?
	if entry.Bot then
		return entry.Ping
	end
	local other = Players:FindFirstChild(entry.Name)
	local value = if other then other:GetAttribute("PingMs") else nil
	if other == player then
		-- Your own ping, measured right here
		local ok, seconds = pcall(function()
			return player:GetNetworkPing()
		end)
		if ok and typeof(seconds) == "number" and seconds > 0 then
			value = math.floor(seconds * 1000 + 0.5)
		end
	end
	return if typeof(value) == "number" and value > 0 then value else nil
end

local function levelOf(entry: Entry): number?
	if entry.Bot then
		return entry.Level
	end
	local other = Players:FindFirstChild(entry.Name)
	local value = if other then other:GetAttribute("Level") else nil
	return if typeof(value) == "number" then value else nil
end

local function fillRow(row: Row, entry: Entry, place: number, showStats: boolean)
	row.Frame.Visible = true
	showFace(row, entry)
	local isMe = entry.Name == player.Name
	row.Stroke.Enabled = isMe
	row.Frame.BackgroundColor3 = if isMe then Color3.fromRGB(70, 60, 40) else ROW_COLOR
	row.Rank.Text = tostring(place)
	row.Name.Text = entry.Name
	row.Name.TextColor3 = if isMe then YOU else Color3.new(1, 1, 1)
	local level = levelOf(entry)
	row.Level.Text = if level then "LV " .. level else ""
	row.Level.TextColor3 = Color3.fromRGB(255, 215, 90)
	row.Kills.Text = if showStats then tostring(entry.Kills or 0) else ""
	row.Deaths.Text = if showStats then tostring(entry.Deaths or 0) else ""
	row.Assists.Text = if showStats then tostring(entry.Assists or 0) else ""
	local ping = pingOf(entry)
	row.Ping.Text = if ping then ping .. " ms" else "-"
	row.Ping.TextColor3 = if not ping then Color3.fromRGB(180, 180, 190)
		elseif ping < 90 then Color3.fromRGB(120, 230, 120)
		elseif ping < 170 then Color3.fromRGB(255, 215, 90)
		else Color3.fromRGB(255, 110, 100)
end

local function fillColumn(column: Column, entries: { Entry }, header: string, headerColor: Color3, showStats: boolean)
	column.Frame.Visible = true
	column.Header.Text = header
	column.Header.TextColor3 = headerColor
	for _, key in { "Kills", "Deaths", "Assists" } do
		column.Headings[key].Visible = showStats -- no kills to show in the lobby
	end
	for i, row in column.Rows do
		local entry = entries[i]
		if entry then
			fillRow(row, entry, i, showStats)
		else
			row.Frame.Visible = false
		end
	end
end

local function formatTime(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function refresh()
	local state = ReplicatedStorage:GetAttribute("RoundState")
	local inMatch = state == "Playing" or state == "RoundOver"
	local entries: { Entry } = {}
	if inMatch then
		local raw = ReplicatedStorage:GetAttribute("Scoreboard")
		if typeof(raw) == "string" then
			local ok, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if ok and typeof(decoded) == "table" then
				entries = decoded
			end
		end
	end
	local rowsShown = 0
	if not inMatch then
		-- Between matches: everyone in the server, highest level first
		for _, other in Players:GetPlayers() do
			table.insert(entries, { Name = other.Name })
		end
		table.sort(entries, function(a, b)
			local la, lb = levelOf(a) or 0, levelOf(b) or 0
			if la ~= lb then
				return la > lb
			end
			return a.Name < b.Name
		end)
		title.Text = "IN THE LOBBY"
		subtitle.Text = string.format("%d player%s", #entries, if #entries == 1 then "" else "s")
		fillColumn(columns[1], entries, "", Color3.new(1, 1, 1), false)
		columns[2].Frame.Visible = false
		rowsShown = math.min(#entries, MAX_ROWS)
	else
		local modeName = ReplicatedStorage:GetAttribute("ModeName") or "Free-for-All"
		local mapName = ReplicatedStorage:GetAttribute("MapName") or ""
		local timeLeft = ReplicatedStorage:GetAttribute("TimeLeft") or 0
		title.Text = string.upper(modeName)
		local rawScores = ReplicatedStorage:GetAttribute("TeamScores")
		if typeof(rawScores) == "string" then
			-- Team Deathmatch: one column per team
			local teamScores = HttpService:JSONDecode(rawScores)
			subtitle.Text = string.format("%s   |   %s left   |   first to %d", mapName, formatTime(timeLeft), GameConfig.TeamKillsToWin)
			for i, info in GameConfig.Teams do
				local teamEntries = {}
				for _, entry in entries do
					if entry.Team == info.Name then
						table.insert(teamEntries, entry)
					end
				end
				local header = string.format("TEAM %s   %d", string.upper(info.Name), teamScores[info.Name] or 0)
				fillColumn(columns[i], teamEntries, header, info.Color, true)
				rowsShown = math.max(rowsShown, math.min(#teamEntries, MAX_ROWS))
			end
		else
			subtitle.Text = string.format("%s   |   %s left   |   first to %d", mapName, formatTime(timeLeft), GameConfig.KillsToWin)
			-- Free-for-all: one list, split into two columns when it's long
			local half = math.max(MAX_ROWS, math.ceil(#entries / 2))
			local left, right = {}, {}
			for i, entry in entries do
				table.insert(if i <= half then left else right, entry)
			end
			fillColumn(columns[1], left, "", Color3.new(1, 1, 1), true)
			if #right > 0 then
				fillColumn(columns[2], right, "", Color3.new(1, 1, 1), true)
				for i, row in columns[2].Rows do
					if row.Frame.Visible then
						row.Rank.Text = tostring(half + i)
					end
				end
			else
				columns[2].Frame.Visible = false
			end
			rowsShown = math.min(#left, MAX_ROWS)
		end
	end
	-- Two columns side by side, or one in the middle
	local twoColumns = columns[2].Frame.Visible
	board.Size = UDim2.fromOffset(if twoColumns then COLUMN_WIDTH * 2 + 40 else COLUMN_WIDTH + 32, 100 + math.max(rowsShown, 1) * (ROW_HEIGHT + 4))
	local camera = workspace.CurrentCamera
	if camera then
		local fit = math.min((camera.ViewportSize.X - 20) / board.Size.X.Offset, (camera.ViewportSize.Y - 20) / board.Size.Y.Offset)
		boardScale.Scale = math.clamp(fit, 0.45, 1)
	end
end

---------------------------------------------------------------- Holding Tab

local holding = false
local function setShown(shown: boolean)
	holding = shown
	gui.Enabled = shown
	if shown then
		refresh()
		task.spawn(function()
			-- Keep it up to date while it's open (pings, the clock)
			while holding do
				task.wait(0.5)
				if holding then
					refresh()
				end
			end
		end)
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.Tab and not gameProcessed then
		setShown(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Tab then
		setShown(false)
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	setShown(false) -- alt-tabbed away while holding it
end)
ReplicatedStorage:GetAttributeChangedSignal("RoundState"):Connect(function()
	if ReplicatedStorage:GetAttribute("RoundState") == "Intermission" then
		-- New match, new bots
		for _, column in columns do
			for _, row in column.Rows do
				row.Face = nil
			end
		end
	end
end)
