-- All callers pass server-selected labels. Studio uses the same payload as production.
local Analytics = {}
local studio = game:GetService("RunService"):IsStudio()
local catalog = require(game:GetService("ReplicatedStorage").Shared.PuzzleCatalog)
local steps = {"Joined", "OpenedPlay", "SelectedMode", "EnteredMode", "SelectedPuzzle",
	"PaintedTile", "CompletedPuzzle", "VisitedMuseum", "StartedAnotherPuzzle"}
local recordStep

function Analytics.bind(callback)
	recordStep = callback
end

function Analytics.step(player, index)
	if recordStep then
		local ok = pcall(recordStep, player, index)
		if not ok then warn("[MosaicAnalytics] checkpoint unavailable", index) end
	end
end

local function send(player, name, value, dimensions, index)
	if not player then return end
	task.defer(function()
		local ok = pcall(function()
			if studio then
				print("[MosaicAnalytics]", player.UserId, name, value, table.concat(dimensions, " | "))
			elseif index then
				game:GetService("AnalyticsService"):LogOnboardingFunnelStepEvent(player, index, name)
			else
				local fields = {}
				for i, label in ipairs(dimensions) do
					fields[Enum.AnalyticsCustomFieldKeys["CustomField0" .. i].Name] = label
				end
				game:GetService("AnalyticsService"):LogCustomEvent(player, name, value, fields)
			end
		end)
		if not ok then warn("[MosaicAnalytics] delivery failed", name) end
	end)
end

function Analytics.funnel(player, index)
	send(player, steps[index], index, {}, index)
end

function Analytics.event(player, name, mode, value, puzzleId)
	local fields = {mode}
	if puzzleId then
		local puzzle = catalog.get(puzzleId)
		if puzzle then
			fields[2] = puzzle.collectionId .. "/" .. puzzle.id
			fields[3] = puzzle.difficulty
		end
	end
	send(player, name, value or 1, fields)
end

function Analytics.enter(player, mode)
	Analytics.event(player, "ModeSelected", mode)
	Analytics.step(player, 3)
	Analytics.step(player, 4)
end

return Analytics
