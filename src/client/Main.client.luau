local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local shared = ReplicatedStorage:WaitForChild("Shared")
local puzzle = require(shared:WaitForChild("Puzzles"):WaitForChild("Axolotl"))
local PuzzleState = require(shared:WaitForChild("PuzzleState"))
local PuzzleUI = require(script.Parent:WaitForChild("Modules"):WaitForChild("PuzzleUI"))

local state = PuzzleState.new(puzzle)
PuzzleUI.mount(Players.LocalPlayer:WaitForChild("PlayerGui"), puzzle, state)
