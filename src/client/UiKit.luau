-- UiKit: little helpers so all the menus look the same.

local UiKit = {}

UiKit.Font = Enum.Font.FredokaOne
UiKit.Panel = Color3.fromRGB(35, 30, 40)
UiKit.Card = Color3.fromRGB(55, 48, 62)
UiKit.Accent = Color3.fromRGB(255, 190, 60)
UiKit.Good = Color3.fromRGB(90, 200, 100)
UiKit.Bad = Color3.fromRGB(220, 80, 70)

function UiKit.corner(parent: GuiObject, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 10)
	corner.Parent = parent
end

function UiKit.stroke(parent: GuiObject, color: Color3?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or Color3.new(0, 0, 0)
	stroke.Thickness = thickness or 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

function UiKit.frame(props: { [string]: any }): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = UiKit.Panel
	for key, value in props do
		if key ~= "Parent" then
			(frame :: any)[key] = value
		end
	end
	frame.Parent = props.Parent
	return frame
end

function UiKit.text(props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = UiKit.Font
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 18
	for key, value in props do
		if key ~= "Parent" then
			(label :: any)[key] = value
		end
	end
	label.Parent = props.Parent
	return label
end

function UiKit.button(props: { [string]: any }): TextButton
	local button = Instance.new("TextButton")
	button.BorderSizePixel = 0
	button.Font = UiKit.Font
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 18
	button.AutoButtonColor = true
	button.BackgroundColor3 = UiKit.Accent
	for key, value in props do
		if key ~= "Parent" then
			(button :: any)[key] = value
		end
	end
	UiKit.corner(button, 8)
	button.Parent = props.Parent
	return button
end

return UiKit
