--!strict
local Shared = script.Parent.Parent
local CopyAudit = require(Shared.CopyAudit)
local Runner = require(script.Parent.Runner)
local Game = require(Shared.Config.Game) :: any

local RULES = Game.CopyRules

return function(t: Runner.Context)
	t.describe("Copy audit", function()
		t.test("words match whole and without case", function()
			t.expect(CopyAudit.hasWord("A better egg", "bet")).equal(false)
			t.expect(CopyAudit.hasWord("Place your Bet.", "bet")).equal(true)
			t.expect(CopyAudit.hasWord("bet_ticket", "bet")).equal(true)
		end)

		t.test("each banned character, word and phrase is found", function()
			t.expect(#CopyAudit.check(RULES, "Hatch now!")).equal(1)
			t.expect(#CopyAudit.check(RULES, "Egg \u{2014} pet")).equal(1)
			t.expect(#CopyAudit.check(RULES, "Spin to win today")).equal(1)
			t.expect(#CopyAudit.check(RULES, "Your egg is hatching.")).equal(0)
		end)

		t.test("a skip entry covers its path and everything under it, with * for one key", function()
			local entries = { "Audio.Tracks.*.Title", "Game.CopyRules" }
			t.expect(CopyAudit.skipped({ "Audio", "Tracks", "theme", "Title" }, entries)).equal(true)
			t.expect(CopyAudit.skipped({ "Audio", "Tracks", "theme", "Source" }, entries)).equal(false)
			t.expect(CopyAudit.skipped({ "Game", "CopyRules", "BannedWords", "1" }, entries)).equal(true)
			t.expect(CopyAudit.skipped({ "Game" }, entries)).equal(false)
		end)

		t.test("a Config walk reports the path of a bad line and counts the skipped", function()
			local report = CopyAudit.config(RULES, {
				Sample = { Lines = { "Fine.", "Hurry up" } },
				Game = { CopyRules = { BannedWords = { "bet" } } },
			})
			t.expect(#report.Findings).equal(1)
			t.expect(report.Findings[1].Where).equal("Sample.Lines.2")
			t.expect(report.Skipped >= 1).truthy()
		end)

		t.test("client literals shown as text are found, other literals are not", function()
			local source = 'label.Text = "Last chance"\nlocal id = "hurry_mode"\nMake.label("Hello", {})\nNotificationController.toast("Done", "good")'
			local shown = CopyAudit.shown(source)
			t.expect(table.find(shown, "Last chance") ~= nil).truthy()
			t.expect(table.find(shown, "Hello") ~= nil).truthy()
			t.expect(table.find(shown, "Done") ~= nil).truthy()
			t.expect(table.find(shown, "hurry_mode")).equal(nil)
			t.expect(#CopyAudit.client(RULES, { Sample = source }).Findings).equal(1)
		end)
	end)
end
