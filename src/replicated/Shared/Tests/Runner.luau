--!strict
local Runner = {}

export type Expectation = {
	equal: (expected: any) -> (),
	deepEqual: (expected: any) -> (),
	near: (expected: number, relative: number?) -> (),
	truthy: () -> (),
	falsy: () -> (),
	throws: () -> (),
}

export type Context = {
	describe: (name: string, body: () -> ()) -> (),
	test: (name: string, body: () -> ()) -> (),
	expect: (value: any) -> Expectation,
}

export type SuiteResult = { name: string, passed: number, failed: number }
export type Summary = { passed: number, failed: number, suites: { SuiteResult }, failures: { string } }

local RELATIVE_TOLERANCE = 1e-6
local MAX_FAILURES_PRINTED = 40

local function show(value: any): string
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function deepEqual(a: any, b: any, path: string): (boolean, string?)
	if type(a) ~= type(b) then
		return false, path .. ": " .. type(a) .. " is not " .. type(b)
	end
	if type(a) ~= "table" then
		if type(a) == "number" then
			local scale = math.max(math.abs(a), math.abs(b), 1e-300)
			if math.abs(a - b) / scale > RELATIVE_TOLERANCE and math.abs(a - b) > 1e-12 then
				return false, path .. ": " .. show(a) .. " is not " .. show(b)
			end
			return true, nil
		end
		if a ~= b then
			return false, path .. ": " .. show(a) .. " is not " .. show(b)
		end
		return true, nil
	end
	for key, value in a do
		local ok, why = deepEqual(value, b[key], path .. "." .. tostring(key))
		if not ok then
			return false, why
		end
	end
	for key in b do
		if a[key] == nil then
			return false, path .. "." .. tostring(key) .. ": missing"
		end
	end
	return true, nil
end

local function makeExpect(value: any): Expectation
	return {
		equal = function(expected: any)
			if value ~= expected then
				error("expected " .. show(expected) .. ", got " .. show(value), 0)
			end
		end,
		deepEqual = function(expected: any)
			local ok, why = deepEqual(value, expected, "value")
			if not ok then
				error(why :: string, 0)
			end
		end,
		near = function(expected: number, relative: number?)
			local tolerance = relative or RELATIVE_TOLERANCE
			if type(value) ~= "number" then
				error("expected a number near " .. show(expected) .. ", got " .. show(value), 0)
			end
			local scale = math.max(math.abs(expected), math.abs(value))
			if scale > 0 and math.abs(value - expected) / scale > tolerance then
				error("expected " .. show(expected) .. " within " .. tostring(tolerance) .. ", got " .. show(value), 0)
			end
		end,
		truthy = function()
			if not value then
				error("expected a truthy value, got " .. show(value), 0)
			end
		end,
		falsy = function()
			if value then
				error("expected a falsy value, got " .. show(value), 0)
			end
		end,
		throws = function()
			local ok = pcall(value)
			if ok then
				error("expected the function to throw", 0)
			end
		end,
	}
end

function Runner.run(modules: { ModuleScript }): Summary
	local summary: Summary = { passed = 0, failed = 0, suites = {}, failures = {} }
	local byName: { [string]: SuiteResult } = {}

	local function suite(name: string): SuiteResult
		local found = byName[name]
		if not found then
			found = { name = name, passed = 0, failed = 0 }
			byName[name] = found
			table.insert(summary.suites, found)
		end
		return found
	end

	for _, module in modules do
		local current = module.Name
		local context: Context = {
			describe = function(name: string, body: () -> ())
				local previous = current
				current = name
				local ok, why = pcall(body)
				if not ok then
					local result = suite(name)
					result.failed += 1
					summary.failed += 1
					table.insert(summary.failures, name .. " · suite body: " .. tostring(why))
				end
				current = previous
			end,
			test = function(name: string, body: () -> ())
				local result = suite(current)
				local ok, why = pcall(body)
				if ok then
					result.passed += 1
					summary.passed += 1
				else
					result.failed += 1
					summary.failed += 1
					table.insert(summary.failures, current .. " · " .. name .. ": " .. tostring(why))
				end
			end,
			expect = makeExpect,
		}
		local okRequire, cases = pcall(require, module)
		if not okRequire or type(cases) ~= "function" then
			local result = suite(module.Name)
			result.failed += 1
			summary.failed += 1
			table.insert(summary.failures, module.Name .. " · could not load: " .. tostring(cases))
			continue
		end
		local okRun, why = pcall(cases, context)
		if not okRun then
			local result = suite(module.Name)
			result.failed += 1
			summary.failed += 1
			table.insert(summary.failures, module.Name .. " · module body: " .. tostring(why))
		end
	end
	return summary
end

function Runner.collect(folders: { Instance }): { ModuleScript }
	local modules = {}
	for _, folder in folders do
		for _, child in folder:GetChildren() do
			if child:IsA("ModuleScript") and string.sub(child.Name, -5) == "Tests" then
				table.insert(modules, child)
			end
		end
	end
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	return modules
end

function Runner.report(summary: Summary): string
	for _, result in summary.suites do
		print(string.format("SUITE %s passed=%d failed=%d", result.name, result.passed, result.failed))
	end
	for index, failure in summary.failures do
		if index > MAX_FAILURES_PRINTED then
			print(string.format("FAIL and %d more", #summary.failures - MAX_FAILURES_PRINTED))
			break
		end
		print("FAIL " .. failure)
	end
	local line = string.format("TESTS passed=%d failed=%d", summary.passed, summary.failed)
	print(line)
	return line
end

function Runner.runAll(folders: { Instance }): Summary
	local summary = Runner.run(Runner.collect(folders))
	Runner.report(summary)
	return summary
end

return Runner
