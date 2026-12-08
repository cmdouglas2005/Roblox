-- CrosshairWidget: draws one crosshair in a style from shared/Crosshairs.luau.
-- The real one in the middle of the screen (Crosshair.client.luau) and the
-- preview in Settings both use it.
--
--   local widget = CrosshairWidget.new(parent)
--   widget.draw("Cross", Color3.new(1, 1, 1), gap, aiming)
--
-- gap: pixels from the middle to the lines (grows with the weapon's spread)
-- aiming: aiming down sights (lines hide and only the dot or ring stays)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Crosshairs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Crosshairs"))

local CrosshairWidget = {}

local OUTLINE = Color3.fromRGB(20, 15, 15)
local CHEVRON_ANGLE = math.rad(40)
local CHEVRON_LENGTH = 11

export type Widget = {
	Root: Frame,
	draw: (style: string, color: Color3, gap: number, aiming: boolean) -> (),
}

local function piece(parent: Instance, anchor: Vector2?): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	frame.Parent = parent
	return frame
end

local function outline(parent: GuiObject, thickness: number, color: Color3, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = color
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function round(parent: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
end

function CrosshairWidget.new(parent: Instance): Widget
	local root = Instance.new("Frame")
	root.Name = "Crosshair"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(0, 0)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Parent = parent

	-- Four lines around the middle
	local lines: { [string]: Frame } = {
		Top = piece(root, Vector2.new(0.5, 1)),
		Bottom = piece(root, Vector2.new(0.5, 0)),
		Left = piece(root, Vector2.new(1, 0.5)),
		Right = piece(root, Vector2.new(0, 0.5)),
	}
	for _, line in lines do
		outline(line, 1, OUTLINE)
	end

	-- A circle that grows with the spread (with a dark edge so it shows on
	-- bright walls)
	local ringShadow = piece(root)
	ringShadow.BackgroundTransparency = 1
	round(ringShadow)
	outline(ringShadow, 4, OUTLINE, 0.5)
	local ring = piece(root)
	ring.BackgroundTransparency = 1
	round(ring)
	local ringStroke = outline(ring, 2, Color3.new(1, 1, 1))

	-- A ^ with drop marks under it (rocket launchers)
	local chevronLeft = piece(root)
	local chevronRight = piece(root)
	local dropMarks = { piece(root), piece(root) }
	for _, part in { chevronLeft, chevronRight, dropMarks[1], dropMarks[2] } do
		outline(part, 1, OUTLINE)
	end

	-- Four little diagonal marks (melee)
	local slashes: { Frame } = {}
	for _, info in { { -1, -1, 45 }, { 1, -1, -45 }, { -1, 1, -45 }, { 1, 1, 45 } } do
		local slash = piece(root)
		slash.Size = UDim2.fromOffset(2, 7)
		slash.Rotation = info[3]
		slash:SetAttribute("X", info[1])
		slash:SetAttribute("Y", info[2])
		outline(slash, 1, OUTLINE)
		table.insert(slashes, slash)
	end

	-- The dot in the middle (on top of everything else)
	local dot = piece(root)
	round(dot)
	outline(dot, 1, OUTLINE)

	local function draw(styleName: string, color: Color3, gap: number, aiming: boolean)
		local style = Crosshairs.Styles[styleName] or Crosshairs.Styles.Cross

		local length = style.Length or 9
		local thickness = style.Thickness or 2
		for side, line in lines do
			local on = style.Lines ~= nil and style.Lines[side] == true and not aiming
			line.Visible = on
			if on then
				line.BackgroundColor3 = color
				if side == "Top" or side == "Bottom" then
					line.Size = UDim2.fromOffset(thickness, length)
					line.Position = UDim2.fromOffset(0, if side == "Top" then -gap else gap)
				else
					line.Size = UDim2.fromOffset(length, thickness)
					line.Position = UDim2.fromOffset(if side == "Left" then -gap else gap, 0)
				end
			end
		end

		local ringOn = style.Ring == true
		ring.Visible = ringOn
		ringShadow.Visible = ringOn
		if ringOn then
			local size = math.max(12, math.floor(gap * 2 + 6))
			ring.Size = UDim2.fromOffset(size, size)
			ringShadow.Size = ring.Size
			ringStroke.Color = color
		end

		local chevronOn = style.Chevron == true and not aiming
		chevronLeft.Visible = chevronOn
		chevronRight.Visible = chevronOn
		for _, mark in dropMarks do
			mark.Visible = chevronOn
		end
		if chevronOn then
			-- The tip of the ^ sits just under the middle, and opens up with the spread
			local apexY = 2 + gap * 0.3
			local halfX = math.cos(CHEVRON_ANGLE) * CHEVRON_LENGTH / 2
			local halfY = math.sin(CHEVRON_ANGLE) * CHEVRON_LENGTH / 2
			for sign, arm in { [-1] = chevronLeft, [1] = chevronRight } do
				arm.Size = UDim2.fromOffset(CHEVRON_LENGTH, 2)
				arm.Position = UDim2.fromOffset(sign * halfX, apexY + halfY)
				arm.Rotation = sign * math.deg(CHEVRON_ANGLE)
				arm.BackgroundColor3 = color
			end
			-- Short lines below: aim a bit higher for far away targets
			for i, mark in dropMarks do
				mark.Size = UDim2.fromOffset(if i == 1 then 10 else 6, 2)
				mark.Position = UDim2.fromOffset(0, apexY + 12 + i * 6)
				mark.BackgroundColor3 = color
			end
		end

		local slashesOn = style.Slashes == true
		for _, slash in slashes do
			slash.Visible = slashesOn
			if slashesOn then
				local spacing = 7 + gap * 0.2
				slash.Position = UDim2.fromOffset((slash:GetAttribute("X") :: number) * spacing, (slash:GetAttribute("Y") :: number) * spacing)
				slash.BackgroundColor3 = color
			end
		end

		-- Aiming always shows the dot, so you know where the shot goes
		local dotOn = style.Dot == true or aiming
		dot.Visible = dotOn
		if dotOn then
			local size = style.DotSize or 3
			dot.Size = UDim2.fromOffset(size, size)
			dot.BackgroundColor3 = color
		end
	end

	return { Root = root, draw = draw }
end

return CrosshairWidget
