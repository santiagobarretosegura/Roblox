-- Keeps the words at the bottom matching what the player is using. On a phone the words are the buttons:
-- the seasons move to the top, and the attacks and dash sit above the jump button, so no thumb control is covered.
local UserInputService = game:GetService("UserInputService")
local Inputs = game:GetService("ReplicatedStorage"):WaitForChild("Inputs"):WaitForChild("PowersInput")
local row = script.Parent:WaitForChild("Controls")

local WORDS = {
	[Enum.PreferredInput.KeyboardAndMouse] = { Spring = "1: Spring", Summer = "2: Summer", Fall = "3: Autumn", Winter = "4: Winter", Melee = "Left Click: Melee combo", Range = "Hold R: Long range", Support = "E: Support", Ultimate = "F: Ultimate", Dash = "Q: Dash", Jump = "Space twice: Double jump" },
	[Enum.PreferredInput.Gamepad] = { Spring = "D-pad Up: Spring", Summer = "D-pad Right: Summer", Fall = "D-pad Down: Autumn", Winter = "D-pad Left: Winter", Melee = "RT: Melee combo", Range = "Hold LT: Long range", Support = "X: Support", Ultimate = "Y: Ultimate", Dash = "B: Dash", Jump = "A twice: Double jump" },
	[Enum.PreferredInput.Touch] = { Spring = "Spring", Summer = "Summer", Fall = "Autumn", Winter = "Winter", Melee = "Tap: Melee combo", Range = "Hold: Long range", Support = "Support", Ultimate = "Ultimate", Dash = "Dash", Jump = "Jump twice: Double jump" },
}

local home, corner = row.Position, row.AnchorPoint
local side = Instance.new("Frame") -- the column above the jump button
side.Name, side.BackgroundTransparency, side.Visible = "Side", 1, false
side.AnchorPoint, side.AutomaticSize = Vector2.new(1, 1), Enum.AutomaticSize.XY
local list = Instance.new("UIListLayout")
list.SortOrder, list.HorizontalAlignment, list.Padding = Enum.SortOrder.LayoutOrder, Enum.HorizontalAlignment.Right, UDim.new(0, 2)
list.Parent = side
side.Parent = row.Parent

local function place(touch)
	local view = workspace.CurrentCamera.ViewportSize
	local small = math.min(view.X, view.Y) <= 500 -- Roblox uses a smaller jump button on phones
	row.AnchorPoint = touch and Vector2.new(0.5, 0) or corner
	row.Position = touch and UDim2.new(0.5, 0, 0, 6) or home
	side.Position = UDim2.new(1, -14, 1, small and -100 or -220)
	side.Visible = touch
	for _, name in { "Melee", "Range", "Support", "Ultimate", "Dash" } do
		local label = row:FindFirstChild(name) or side:FindFirstChild(name)
		label.Parent = touch and side or row
		local pad = label:FindFirstChild("Room")
		if touch and not pad then -- a bigger area to press
			pad = Instance.new("UIPadding")
			pad.Name = "Room"
			pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 24)
			pad.Parent = label
		elseif not touch and pad then
			pad:Destroy()
		end
	end
end

local function update()
	local words = WORDS[UserInputService.PreferredInput] or WORDS[Enum.PreferredInput.KeyboardAndMouse]
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	place(touch)
	for name, text in words do
		local label = row:FindFirstChild(name) or side:FindFirstChild(name) or row:WaitForChild(name)
		label:SetAttribute("Says", text) -- StatusHud adds the price or the wait to the support word
		label.Text = text
		if name == "Jump" then continue end
		label.Active, label.Interactable = touch, touch
		Inputs:WaitForChild(name):WaitForChild("Touch").UIButton = touch and label or nil
	end
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
update()