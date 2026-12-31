--!strict
-- The look of the interface: ink on dark, worn paper.
local Paper = {}

Paper.PAPER = Color3.fromRGB(38, 33, 27)
Paper.INK = Color3.fromRGB(230, 219, 196)
Paper.FADED = Color3.fromRGB(170, 156, 132)
Paper.DONE = Color3.fromRGB(150, 168, 108)
Paper.MARK = Color3.fromRGB(214, 158, 82)

function Paper.text(parent: Instance, size: number, color: Color3, weight: Enum.FontWeight?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", weight or Enum.FontWeight.Regular)
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Size = UDim2.fromScale(1, 0)
	label.Parent = parent
	return label
end

function Paper.sheet(parent: Instance, transparency: number?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Paper.PAPER
	frame.BackgroundTransparency = transparency or 0.2
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

function Paper.pad(parent: Instance, x: number, y: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, x)
	padding.PaddingRight = UDim.new(0, x)
	padding.PaddingTop = UDim.new(0, y)
	padding.PaddingBottom = UDim.new(0, y)
	padding.Parent = parent
end

function Paper.list(parent: Instance, gap: number): UIListLayout
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap)
	list.Parent = parent
	return list
end

-- a line that fills
function Paper.bar(parent: Instance, height: number): (Frame, Frame)
	local track = Instance.new("Frame")
	track.BackgroundColor3 = Paper.INK
	track.BackgroundTransparency = 0.85
	track.BorderSizePixel = 0
	track.Size = UDim2.new(1, 0, 0, height)
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Paper.MARK
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	return track, fill
end

return Paper
