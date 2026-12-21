local Theme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("DesignTokens"))
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local SocialService = game:GetService("SocialService")
local player = game:GetService("Players").LocalPlayer
local Menu = {}
local Modes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ModeConfig"))
local LobbyLayout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ResponsiveLobby"))
local INK = Theme.ink
local PAPER = Theme.cream
local MINT = Theme.mintLight
local LILAC = Theme.lavender

type QueueStatus = {
	mode: string?,
	joinedAt: number?,
	withFriend: boolean?,
	partner: string?,
	partyLeader: boolean?,
	partyMembers: { {id: number, name: string, leader: boolean, ready: boolean} }?,
	restoring: boolean?,
	suggestedFriend: number?,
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
	round(result, Theme.radius.button)
	Theme.feedback(result)
	return result
end

function Menu.mount(playerGui, send, onVisibilityChanged)
	local gui = make("ScreenGui", { Name = "MosaicMatchmaking", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ClipToDeviceSafeArea=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling }, playerGui)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.92), BackgroundColor3 = PAPER, BorderSizePixel = 0, Visible = false, Active = true,
	}, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(340, 280) }, panel)
	round(panel, 18)
	local header = make("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 48), BackgroundColor3 = LILAC, BorderSizePixel = 0 }, panel)
	round(header, 11)
	local title = label(header, "Classic Duo", UDim2.fromOffset(13, 0), UDim2.new(1, -72, 1, 0), 21, true)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local hide = button(header, "Hide", UDim2.new(1, -57, 0, 2), UDim2.fromOffset(55, 44), PAPER)
	local detail = label(panel, "", UDim2.fromOffset(14, 60), UDim2.new(1, -28, 0, 42), 14)
	local first = button(panel, "Find a Partner", UDim2.fromOffset(14, 104), UDim2.new(1, -28, 0, 50), MINT)
	local second = button(panel, "Play with a Friend", UDim2.fromOffset(14, 161), UDim2.new(1, -28, 0, 44), LILAC)
	local solo = button(panel, "Paint Solo", UDim2.fromOffset(14, 212), UDim2.new(1, -28, 0, 44), Color3.fromRGB(224, 237, 246))
	local partyRows = make("Frame", { BackgroundTransparency = 1, Visible = false }, panel)
	local memberRows = {}
	for index, tint in ipairs({ MINT, LILAC }) do
		local row = make("Frame", { BackgroundColor3 = tint, BorderSizePixel = 0 }, partyRows)
		round(row, 9)
		local name = label(row, "", UDim2.fromOffset(8, 2), UDim2.new(1, -16, 0, 21), 14, true)
		name.TextXAlignment, name.TextScaled = Enum.TextXAlignment.Left, true
		make("UITextSizeConstraint", { MaxTextSize = 14 }, name)
		local role = label(row, "", UDim2.fromOffset(8, 22), UDim2.new(1, -16, 0, 18), 11)
		role.TextXAlignment, role.TextScaled = Enum.TextXAlignment.Left, true
		make("UITextSizeConstraint", { MaxTextSize = 11 }, role)
		memberRows[index] = { row = row, name = name, role = role }
	end
	local roster = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 162), Size = UDim2.new(1, -28, 1, -174),
		BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
	}, panel)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, roster)
	local chip = button(gui, "Play", UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(186, 52), MINT)
	chip.Name="LobbyPlay"
	chip.AnchorPoint = Vector2.new(0.5, 1)
	chip.BackgroundColor3,chip.TextColor3,chip.Font=Theme.purple,Theme.paper,Theme.title
	local playIcon=Theme.icon(chip,"Play",UDim2.new(0,16,.5,-12),UDim2.fromOffset(24,24),Theme.paper)
	chip.TextScaled=true
	local chipTextLimit=make("UITextSizeConstraint",{MinTextSize=11,MaxTextSize=20},chip)
	chip.Visible = false
	local toast = label(gui, "", UDim2.new(0.5, 0, 0.88, 0), UDim2.new(0.82, 0, 0, 44), 14, true)
	toast.AnchorPoint = Vector2.new(0.5, 0.5)
	toast.BackgroundColor3 = MINT
	toast.Visible = false
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 44) }, toast)
	round(toast, 12)

	local state: QueueStatus = {}
	local inLobby, opened, friends = false, false, false
	local externalOverlay = false
	local flashId, elapsed = 0, 0
	local suggestedFriend, showSuggestion
	local prompting = false
	local wasOpen = false
	local promptNumber = 0
	local api = {}
	function api:flash(message)
		flashId += 1
		local token = flashId
		toast.Text, toast.Visible, toast.BackgroundTransparency = message, true, 0
		task.delay(3, function()
			if flashId == token then toast.Visible = false end
		end)
	end
	local function inviteRobloxFriends()
		if prompting then return end
		prompting = true
		promptNumber += 1
		local request = promptNumber
		local ok, allowed = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		if not inLobby or not opened or not friends or state.invite or state.joinedAt or state.partner then
			prompting = false
			return
		end
		if not ok or not allowed then
			prompting = false
			api:flash("Roblox invites are unavailable. Try Join from your friend's Roblox profile.")
			return
		end
		local shown = pcall(function()
			local options = Instance.new("ExperienceInviteOptions")
			options.LaunchData = "duo:" .. player.UserId
			SocialService:PromptGameInvite(player, options)
		end)
		if not shown then
			prompting = false
			api:flash("Could not open Roblox invites. Try again.")
		else
			task.delay(60, function()
				if request == promptNumber then prompting = false end
			end)
		end
	end
	SocialService.GameInvitePromptClosed:Connect(function(sender, recipients)
		if sender ~= player or not prompting then return end
		prompting = false
		if inLobby then
			api:flash(if #recipients > 0 then "Invite sent. Pair up once your friend joins." else "No invitations sent.")
		end
	end)
	local function clockText()
		local seconds = math.max(0, math.floor(workspace:GetServerTimeNow() - (state.joinedAt or workspace:GetServerTimeNow())))
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	local function updateClock()
		if not inLobby or not state.joinedAt then return end
		local duration = clockText()
		local battle = state.mode == "MosaicBattle"
		chip.Text = (if battle then "Battle queue · " else "Matchmaking · ") .. duration
		if state.partyMembers and battle then title.Text = string.format("Your Party · %d/4 queued", state.queuedPlayers or 2) end
		detail.Text = if battle then string.format("%d/4 players · %s%s", state.queuedPlayers or 1, if state.withFriend then "Queued together · " else "", duration)
			elseif state.withFriend then "Queued together · " .. duration else "Finding a partner in this server · " .. duration
	end
	local function fitChip()
		local w,h=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
		local profile=LobbyLayout.profile(w,h,UserInputService.TouchEnabled)
		local controls=if profile=="desktop" then nil else LobbyLayout.touchBounds(playerGui,w,h,false)
		local dock=LobbyLayout.navigation(w,h,profile,controls)
		chip.Size=UDim2.fromOffset(dock.playWidth,dock.playHeight)
		chip.Position=UDim2.new(.5,0,1,-dock.playBottom)
		local busy=state.joinedAt or state.invite or state.partner or state.restoring
		chip.TextSize=if busy then dock.busyTextSize else dock.playTextSize
		chipTextLimit.MaxTextSize=chip.TextSize
		playIcon.Visible=not busy
		playIcon.Size=UDim2.fromOffset(dock.iconSize,dock.iconSize)
		playIcon.Position=UDim2.new(0,if profile=="desktop" then 16 else 12,.5,-dock.iconSize/2)
	end
	local function fitPanel()
		local emptyRoster = friends and not state.joinedAt and not state.partner and not state.invite and #(state.roster or {}) == 0
		local height = if state.partyMembers then 280 elseif state.restoring or emptyRoster then 170 elseif friends then 260 elseif gui.AbsoluteSize.Y < 500 then 224 else 280
		panel.Size = UDim2.new(0.92, 0, 0, if gui.AbsoluteSize.Y > 0 then math.min(height, gui.AbsoluteSize.Y - 8) else height)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitChip)
	local function layout()
		local compact = panel.AbsoluteSize.Y < 268
		if state.partyMembers then
			local actionY = if panel.AbsoluteSize.Y < 216 then 110 else 120
			detail.Visible = false
			partyRows.Position, partyRows.Size = UDim2.fromOffset(14, 64), UDim2.new(1, -28, 0, if compact then 48 else 86)
			for index, item in ipairs(memberRows) do
				item.row.Position = if compact then UDim2.new((index - 1) / 2, if index == 1 then 0 else 4, 0, 0) else UDim2.fromOffset(0, (index - 1) * 44)
				item.row.Size = if compact then UDim2.new(0.5, -4, 0, 44) else UDim2.new(1, 0, 0, 40)
			end
			if compact then
				first.Position, first.Size = UDim2.fromOffset(14, actionY), UDim2.new(0.5, -18, 0, 44)
				second.Position, second.Size = UDim2.new(0.5, 4, 0, actionY), UDim2.new(0.5, -18, 0, 44)
				solo.Position, solo.Size = UDim2.fromOffset(14, actionY + 48), UDim2.new(1, -28, 0, 34)
			else
				first.Position, first.Size = UDim2.fromOffset(14, 154), UDim2.new(1, -28, 0, 38)
				second.Position, second.Size = UDim2.fromOffset(14, 196), UDim2.new(1, -28, 0, 38)
				solo.Position, solo.Size = UDim2.fromOffset(14, 238), UDim2.new(1, -28, 0, 34)
			end
			return
		end
		first.Size, second.Size, solo.Size = UDim2.new(1, -28, 0, 50), UDim2.new(1, -28, 0, 44), UDim2.new(1, -28, 0, 44)
		local top = if compact and solo.Visible and not state.joinedAt then 62 else 104
		detail.Visible = top == 104
		if state.joinedAt then second.Visible = not (compact and solo.Visible) end
		local browsing = friends and not state.joinedAt and not state.partner and not state.invite
		local duoNeedsHelp = state.mode ~= "MosaicBattle" and (#(state.roster or {}) == 0 or suggestedFriend ~= nil)
		if browsing and compact and not duoNeedsHelp then
			top = 62
			detail.Visible = false
		end
		roster.Position = UDim2.fromOffset(14, top + 58)
		roster.Size = UDim2.new(1, -28, 1, -top - 70)
		first.Position = UDim2.fromOffset(14, top)
		second.Position = UDim2.fromOffset(14, top + 57)
		solo.Position = UDim2.fromOffset(14, top + (if compact and state.joinedAt then 57 else 108))
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local function render()
		panel.Visible = inLobby and opened and not externalOverlay
		if panel.Visible ~= wasOpen then
			wasOpen = panel.Visible
			if wasOpen then Theme.enter(panel) end
			if onVisibilityChanged then onVisibilityChanged(wasOpen) end
		end
		chip.Visible = inLobby and not opened and not externalOverlay
		chip.Text = if state.partner then "Play with " .. state.partner else "Play"
		fitChip()
		hide.Text = "Hide"
		partyRows.Visible = state.partyMembers ~= nil
		first.TextTransparency, second.TextTransparency = 0, 0
		first.AutoButtonColor, second.AutoButtonColor = true, true
		solo.BackgroundColor3 = Color3.fromRGB(224, 237, 246)
		solo.Visible = false
		first.TextSize = 15
		roster.Visible = false
		second.Visible = true
		first.Visible = true
		if not inLobby then return end
		local battle = state.mode == "MosaicBattle"
		fitPanel()
		local mode = Modes.enabled[state.mode or "ClassicDuo"]
		title.Text = mode.displayName
		if state.restoring then
			title.Text, detail.Text = "Your Party", "Waiting for your partner to return…"
			first.Text, second.Visible = "Stop waiting", false
			chip.Text = "Reuniting party"
		elseif state.partyMembers then
			title.Text = "Your Party · 2/2"
			for index, member in ipairs(state.partyMembers) do
				local item = memberRows[index]
				item.name.Text = member.name .. (if member.id == player.UserId then " (You)" else "")
				item.role.Text = (if member.leader then "Party leader" else "Party member") .. (if state.joinedAt then " · Queued" elseif member.ready then " · Ready" else " · Busy")
			end
			solo.Visible, solo.Text, solo.BackgroundColor3 = true, "Leave party", PAPER
			if state.joinedAt then
				first.Text, second.Text = "Cancel matchmaking", "Keep exploring"
				updateClock()
			else
				first.Text, second.Text = "Play Classic Duo", "Play Mosaic Battle"
				if not state.partyLeader or not state.partyMembers[1].ready or not state.partyMembers[2].ready then
					first.TextTransparency, second.TextTransparency = 0.45, 0.45
					first.AutoButtonColor, second.AutoButtonColor = false, false
				end
			end
		elseif state.joinedAt then
			first.Text, second.Text = "Cancel matchmaking", "Keep exploring"
			solo.Visible = not battle and not state.withFriend
			solo.Text = "Leave queue and paint solo"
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
			if #candidates == 0 and not battle then
				detail.Text = "Only this lobby is listed. Use Join on your friend's Roblox profile to meet up."
			end
			hide.Text = "Back"
			if suggestedFriend and not battle then
				detail.Text = "Friend missing? Try Join on their Roblox profile. If queued, cancel first."
			end
			first.Text = "Invite Roblox friends"
			second.Visible = false
			roster.Visible = true
			if not opened then return end
			for _, child in ipairs(roster:GetChildren()) do
				if child:IsA("TextButton") then child:Destroy() end
			end
			for index, candidate in ipairs(candidates) do
				local row = button(roster, candidate.name .. " (@" .. candidate.username .. ")", UDim2.new(), UDim2.new(1, -5, 0, 44), LILAC)
				if not battle and candidate.id == suggestedFriend then
					row.BackgroundColor3 = MINT
					row.LayoutOrder = 0
					detail.Text = "Tap " .. candidate.name .. " to ask them to paint together."
				else
					row.LayoutOrder = index
				end
				row.Activated:Connect(function() send("partyInvite", candidate.id) end)
			end
		else
			title.Text = if battle then mode.displayName else "Let's paint"
			detail.Text = if battle then "Two teams race to finish the same mosaic." else "Choose someone to paint with or start on your own."
			first.Text = if battle then "Queue as a single player" else "Play with a Friend"
			first.TextSize = if battle then 15 else 18
			second.Text = if battle then "Queue with a Friend" else "Find a Partner"
			solo.Visible = not battle
			solo.Text = "Paint Solo"
		end
		layout()
	end
	function api:openFriends()
		if not inLobby then return end
		showSuggestion = true
		send("quickPlay")
	end
	function api:setLobby(visible)
		inLobby = visible
		if not visible then
			state, opened, friends = {}, false, false
		end
		render()
	end
	function api:setExternalOverlay(visible)
		if externalOverlay==visible then return end
		externalOverlay=visible
		render()
	end
	function api:update(data: QueueStatus, open)
		state = data
		if data.suggestedFriend and not suggestedFriend and inLobby and not data.joinedAt and not data.invite and not data.partner then
			suggestedFriend = data.suggestedFriend
			showSuggestion = true
			send("quickPlay")
		end
		if open then
			opened = true
			friends = showSuggestion == true and data.mode == "ClassicDuo"
			showSuggestion = false
		end
		if data.partner then suggestedFriend = nil end
		if data.message and inLobby then self:flash(data.message) end
		render()
	end
	first.Activated:Connect(function()
		if state.restoring then send("partyLeave")
		elseif state.joinedAt then send("queueCancel")
		elseif state.invite then send(if state.invite.incoming then "partyAccept" else "partyDecline", state.invite.id)
		elseif state.partyMembers then
			if state.partyLeader then send("partyPlay", "ClassicDuo") end
		elseif state.mode == "MosaicBattle" then
			if friends then
				inviteRobloxFriends()
			else
				send("queueJoin")
			end
		elseif friends then
			inviteRobloxFriends()
		else
			send("browseFriends")
			friends = true
			render()
		end
	end)
	second.Activated:Connect(function()
		if state.invite and state.invite.incoming then
			send("partyDecline", state.invite.id)
		elseif state.joinedAt or state.invite then
			opened = false
			render()
		elseif state.partyMembers then
			if state.partyLeader then send("partyPlay", "MosaicBattle") end
		elseif state.mode == "MosaicBattle" then
			friends = true
			render()
		else
			send("queueJoin")
		end
	end)
	solo.Activated:Connect(function()
		if state.partyMembers then send("partyLeave") else send("quickSolo", state.joinedAt) end
	end)
	hide.Activated:Connect(function()
		if friends and not state.invite and not state.joinedAt and not state.partner then
			friends = false
		else
			opened = false
		end
		render()
	end)
	chip.Activated:Connect(function() send("quickPlay") end)
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.25 then
			elapsed = 0
			updateClock()
			if inLobby then fitChip() end
		end
	end)
	return api
end

return Menu
