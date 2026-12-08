--!strict
-- The onboarding steps as pure rules, shared by TutorialService (which owns the state) and TutorialController.
local Config = script.Parent.Config
local Balance = require(Config.Balance) :: any
local Tutorial = require(Config.Tutorial) :: any

local TutorialFlow = {}

export type State = { Step: number, Done: boolean, Count: number }
export type Facts = { [string]: boolean }
export type Step = {
	Id: string,
	Event: string?,
	Target: string,
	Fact: string?,
	Count: string?,
	District: string?,
	CarryTarget: string?,
	Fallback: number?,
	Skip: string?,
}

function TutorialFlow.steps(): { Step }
	return Tutorial.Steps
end

function TutorialFlow.normalize(saved: any): State
	local steps = #Tutorial.Steps
	local step = if type(saved) == "table" and type(saved.Step) == "number" then saved.Step else 0
	step = math.clamp(math.floor(step), 0, steps)
	local count = if type(saved) == "table" and type(saved.Count) == "number" then math.max(saved.Count, 0) else 0
	local done = (type(saved) == "table" and saved.Done == true) or step >= steps
	return { Step = step, Done = done, Count = count }
end

-- The number of the step being worked, counted from 1, or nil when the guide is finished.
function TutorialFlow.current(state: State): number?
	if state.Done or state.Step >= #Tutorial.Steps then
		return nil
	end
	return state.Step + 1
end

function TutorialFlow.needed(number: number): number
	local row: Step = Tutorial.Steps[number]
	if row and row.Count then
		return Balance[row.Count]
	end
	return 1
end

function TutorialFlow.remaining(state: State): number
	local number = TutorialFlow.current(state)
	if not number then
		return 0
	end
	return math.max(TutorialFlow.needed(number) - state.Count, 0)
end

local function finish(state: State, completed: { number })
	state.Step += 1
	state.Count = 0
	table.insert(completed, state.Step)
	if state.Step >= #Tutorial.Steps then
		state.Done = true
	end
end

-- Applies one event (or none) and then any step a fact already satisfies. Each step finishes at most once and in order.
function TutorialFlow.advance(state: State, event: string?, amount: number?, facts: Facts?): (State, { number })
	local result = table.clone(state)
	local completed: { number } = {}
	local number = TutorialFlow.current(result)
	if number and event then
		local row: Step = Tutorial.Steps[number]
		if row.Skip and event == Tutorial.SkipEvent then
			finish(result, completed)
		elseif row.Event == event then
			result.Count += math.max(amount or 1, 0)
			if result.Count >= TutorialFlow.needed(number) then
				finish(result, completed)
			end
		end
	end
	while true do
		local next = TutorialFlow.current(result)
		if not next then
			break
		end
		local row: Step = Tutorial.Steps[next]
		if not (row.Fact and facts and facts[row.Fact]) then
			break
		end
		finish(result, completed)
	end
	return result, completed
end

-- The step to show and where its marker points, given what the player holds.
function TutorialFlow.presented(state: State, carrying: boolean): (number?, string?)
	local number = TutorialFlow.current(state)
	if not number then
		return nil, nil
	end
	local row: Step = Tutorial.Steps[number]
	if row.Fallback and not carrying then
		local fallback: Step = Tutorial.Steps[row.Fallback]
		return row.Fallback, fallback.Target
	end
	if carrying and row.CarryTarget then
		return number, row.CarryTarget
	end
	return number, row.Target
end

-- Seconds until the current step finishes by itself, or nil when it never does.
function TutorialFlow.skipSeconds(state: State): number?
	local number = TutorialFlow.current(state)
	local row: Step? = if number then Tutorial.Steps[number] else nil
	if row and row.Skip then
		return Balance[row.Skip]
	end
	return nil
end

-- The checklist shows the steps in groups of ChecklistSize: the group that holds the given step.
function TutorialFlow.window(number: number): (number, number)
	local size: number = Tutorial.ChecklistSize
	local first = math.floor((number - 1) / size) * size + 1
	return first, math.min(first + size - 1, #Tutorial.Steps)
end

return TutorialFlow
