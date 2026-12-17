local RunService = game:GetService("RunService")
local Menu = {}
local Modes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ModeConfig"))
local INK = Color3.fromRGB(62, 56, 77)
local PAPER = Color3.fromRGB(255, 247, 230)
local MINT = Color3.fromRGB(179, 221, 195)
local LILAC = Color3.fromRGB(228, 213, 247)

type QueueStatus = {
	mode: string?,
	joinedAt: number?,
	withFriend: boolean?,
	invite: { id: number, incoming: boolean, name: string }?,
	roster: { { id: number, name: string, username: string } }?,
	message: string?,
}

local function make(class, props, parent)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

local function label(parent, text, position, size, fontSize, bold)
	return make("TextLabel", {
		Text = text, Position = position, Size = size, TextWrapped = true,
		BackgroundTransparency = 1, TextColor3 = INK, TextSize = fontSize,
		Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium,
	}, parent)
end

local function button(parent, text, position, size, color)
	local result = make("TextButton", {
		Text = text, Position = position, Size = size, TextWrapped = true,
		BorderSizePixel = 0, BackgroundColor3 = color, TextColor3 = INK,
		TextSize = 14, Font = Enum.Font.GothamBold,
	}, parent)
	round(result, 10)
	return result
end

function Menu.mount(playerGui, send)
	local gui = make("ScreenGui", { Name = "MosaicMatchmaking", ResetOnSpawn = false, DisplayOrder = 6 }, playerGui)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.92), BackgroundColor3 = PAPER, BorderSizePixel = 0, Visible = false, Active = true,
	}, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(420, 376) }, panel)
	round(panel, 18)
	local header = make("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 48), BackgroundColor3 = LILAC, BorderSizePixel = 0 }, panel)
	round(header, 11)
	local title = label(header, "Classic Duo", UDim2.fromOffset(13, 0), UDim2.new(1, -72, 1, 0), 21, true)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local hide = button(header, "Hide", UDim2.new(1, -57, 0, 2), UDim2.fromOffset(55, 44), PAPER)
	local detail = label(panel, "", UDim2.fromOffset(14, 65), UDim2.new(1, -28, 0, 48), 14)
	local first = button(panel, "Find a Partner", UDim2.fromOffset(14, 118), UDim2.new(1, -28, 0, 44), MINT)
	local second = button(panel, "Play with a Friend", UDim2.fromOffset(14, 168), UDim2.new(1, -28, 0, 44), LILAC)
	local roster = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 218), Size = UDim2.new(1, -28, 1, -231),
		BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
	}, panel)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, roster)
	local chip = button(gui, "", UDim2.new(0.5, 0, 0, 158), UDim2.fromOffset(252, 44), MINT)
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chip.Visible = false
	local toast = label(gui, "", UDim2.new(0.5, 0, 0.88, 0), UDim2.new(0.82, 0, 0, 44), 14, true)
	toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toast.BackgroundColor3 = MINT
	toast.Visible = false
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 44) }, toast)
	round(toast, 12)

	local state: QueueStatus = {}
	local inLobby, opened, friends = false, false, false
	local flashId, elapsed = 0, 0
	local api = {}
	function api:flash(message)
		flashId += 1
		local token = flashId
		toast.Text, toast.Visible, toast.BackgroundTransparency = message, true, 0
		task.delay(3, function()
			if flashId == token then toast.Visible = false end
		end)
	end
	local function clockText()
		local seconds = math.max(0, math.floor(workspace:GetServerTimeNow() - (state.joinedAt or workspace:GetServerTimeNow())))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function updateClock()
		if not inLobby or not state.joinedAt then return end
		local duration = clockText()
		local battle = state.mode == "MosaicBattle"
		chip.Text = (if battle then "Battle queue · " else "Matchmaking · ") .. duration
		detail.Text = if state.withFriend then "Queued together · " .. duration
			elseif battle then "Finding a 2v2 match · " .. duration else "Finding a partner in this server · " .. duration
	end
	local function render()
		panel.Visible = inLobby and opened
		chip.Visible = inLobby and not opened and (state.joinedAt ~= nil or state.invite ~= nil)
		roster.Visible = false
		second.Visible = true
		first.Visible = true
		if not inLobby then return end
		local battle = state.mode == "MosaicBattle"
		local mode = Modes.enabled[state.mode or "ClassicDuo"]
		title.Text = mode.displayName
		if state.joinedAt then
			first.Text, second.Text = "Cancel matchmaking", "Keep exploring"
			updateClock()
		elseif state.invite then
			chip.Text = if state.invite.incoming then "New team invitation" else "Invitation pending"
			if state.invite.incoming then
				detail.Text = state.invite.name .. (if battle then " invited you to team up for Battle." else " invited you to paint together.")
				first.Text, second.Text = "Accept invitation", "Decline"
			else
				detail.Text = "Waiting for " .. state.invite.name .. " to accept."
				first.Text, second.Text = "Cancel invitation", "Keep exploring"
			end
		elseif friends then
			local candidates = state.roster or {}
			detail.Text = if #candidates > 0 then "Invite someone in this lobby." else "Nobody is available to invite right now."
			first.Text, second.Visible = "Back", false
			roster.Position = UDim2.fromOffset(14, 168)
			roster.Size = UDim2.new(1, -28, 1, -181)
			roster.Visible = true
			for _, child in ipairs(roster:GetChildren()) do
				if child:IsA("TextButton") then child:Destroy() end
			end
			for index, candidate in ipairs(candidates) do
				local row = button(roster, candidate.name .. " (@" .. candidate.username .. ")", UDim2.new(), UDim2.new(1, -5, 0, 44), LILAC)
				row.LayoutOrder = index
				row.Activated:Connect(function() send("partyInvite", candidate.id) end)
			end
		else
			detail.Text = if battle then "Two teams race to finish the same mosaic." else "Paint a shared mosaic with one other player."
			first.Text = if battle then "Queue as a single player" else "Find a Partner"
			second.Text = if battle then "Queue with a Friend" else "Play with a Friend"
		end
	end
	function api:setLobby(visible)
		inLobby = visible
		if not visible then
			state, opened, friends = {}, false, false
		end
		render()
	end
	function api:update(data: QueueStatus, open)
		state = data
		if open then
			opened = true
			friends = false
		end
		if data.message and inLobby then self:flash(data.message) end
		render()
	end
	first.Activated:Connect(function()
		if state.joinedAt then send("queueCancel")
		elseif state.invite then send(if state.invite.incoming then "partyAccept" else "partyDecline", state.invite.id)
		elseif friends then
			friends = false
			render()
		else send("queueJoin") end
	end)
	second.Activated:Connect(function()
		if state.invite and state.invite.incoming then
			send("partyDecline", state.invite.id)
		elseif state.joinedAt or state.invite then
			opened = false
			render()
		else
			friends = true
			render()
		end
	end)
	hide.Activated:Connect(function()
		opened = false
		render()
	end)
	chip.Activated:Connect(function()
		opened = true
		render()
	end)
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.25 then
			elapsed = 0
			updateClock()
		end
	end)
	return api
end

return Menu
