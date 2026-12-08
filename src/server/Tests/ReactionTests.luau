--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Services = script.Parent.Parent:WaitForChild("Services")
local Runner = require(Shared.Tests.Runner)
local Net = require(Shared.Net)
local Theme = require(Shared.Config.Theme) :: any
local ReactionService = require(Services.ReactionService)

return function(t: Runner.Context)
	t.describe("Reactions", function()
		t.test("every reaction has a glyph and the wheel has one slot each", function()
			t.expect(#Theme.Reactions > 0).equal(true)
			for _, id in Theme.Reactions do
				t.expect(table.find(Theme.Glyphs, id) ~= nil).equal(true)
			end
			t.expect(table.find(Theme.Glyphs, Theme.Reaction.EmotesGlyph) ~= nil).equal(true)
		end)
		t.test("the React remote takes only a listed reaction", function()
			local remote = Net.Remotes.React
			t.expect(remote.To).equal("Server")
			local check = (remote.Args :: { Net.Validator })[1]
			t.expect((check(Theme.Reactions[1]))).equal(true)
			t.expect((check("dance"))).equal(false)
			t.expect((check(1))).equal(false)
			t.expect((check(nil))).equal(false)
		end)
		t.test("the service refuses an unknown reaction", function()
			local fake = { Character = nil } :: any
			t.expect(ReactionService.react(fake, "dance")).equal(false)
			t.expect(ReactionService.react(fake, Theme.Reactions[1])).equal(false)
		end)
	end)
end
