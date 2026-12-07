--!strict
local Shared = script.Parent.Parent
local PlotFrame = require(Shared.PlotFrame)
local SoundMix = require(Shared.SoundMix)
local Runner = require(script.Parent.Runner)
local Audio = require(Shared.Config.Audio) :: any
local World = require(Shared.Config.World) :: any

local function place(over: { [string]: boolean }): SoundMix.Place
	return {
		Night = over.Night == true,
		InHome = over.InHome == true,
		Shop = over.Shop == true,
		Event = over.Event == true,
	}
end

return function(t: Runner.Context)
	t.describe("Sound names in Config", function()
		t.test("every name the mix uses has a track with an id", function()
			local used: { string } = {}
			for _, list in Audio.Moods do
				for _, key in list do
					table.insert(used, key)
				end
			end
			for _, side in { Audio.Beds.Park, Audio.Beds.Street } do
				table.insert(used, side.Day)
				table.insert(used, side.Night)
			end
			for _, row in Audio.Emitters do
				table.insert(used, row.Track)
			end
			for _, group in { Audio.Reveal, Audio.Events, Audio.Notices, Audio.Ui } do
				for _, key in group do
					table.insert(used, key)
				end
			end
			for _, key in used do
				local track = Audio.Tracks[key]
				t.expect(track ~= nil and track.AssetId > 0).truthy()
			end
		end)

		t.test("a found sound leaves the search list", function()
			for _, key in Audio.SearchNeeded do
				t.expect(Audio.Tracks[key]).equal(nil)
			end
		end)

		t.test("every track comes from a licensed source", function()
			local allowed = { APM = true, ProSoundEffects = true, ["Creator Store"] = true }
			for _, track in Audio.Tracks do
				t.expect(allowed[track.Source]).equal(true)
			end
		end)

		t.test("one reveal sound per rarity tier", function()
			t.expect(#Audio.Reveal).equal(#(require(Shared.Config.Rarities) :: any).Order)
		end)
	end)

	t.describe("Music mood", function()
		t.test("an event beats a shop, a shop beats home, home beats night", function()
			t.expect(SoundMix.mood(place({ Event = true, Shop = true, InHome = true, Night = true }))).equal("event")
			t.expect(SoundMix.mood(place({ Shop = true, InHome = true, Night = true }))).equal("shop")
			t.expect(SoundMix.mood(place({ InHome = true, Night = true }))).equal("calm")
			t.expect(SoundMix.mood(place({ Night = true }))).equal("night")
			t.expect(SoundMix.mood(place({}))).equal("day")
		end)

		t.test("a mood's tracks alternate and wrap", function()
			local list = Audio.Moods.day
			t.expect(SoundMix.nextTrack("day", nil)).equal(list[1])
			t.expect(SoundMix.nextTrack("day", list[1])).equal(list[2])
			t.expect(SoundMix.nextTrack("day", list[#list])).equal(list[1])
			t.expect(SoundMix.nextTrack("day", Audio.Moods.night[1])).equal(list[1])
		end)

		t.test("a one track mood repeats its track", function()
			t.expect(SoundMix.nextTrack("event", Audio.Moods.event[1])).equal(Audio.Moods.event[1])
		end)
	end)

	t.describe("Ambient beds", function()
		local beds = Audio.Beds
		local center = World.LoopCenter

		t.test("the park share is full inside the Green and gone past the road", function()
			t.expect(SoundMix.parkShare(0)).equal(1)
			t.expect(SoundMix.parkShare(beds.ParkFullStuds)).equal(1)
			t.expect(SoundMix.parkShare(beds.ParkNoneStuds)).equal(0)
			t.expect(SoundMix.parkShare((beds.ParkFullStuds + beds.ParkNoneStuds) / 2)).near(0.5)
		end)

		t.test("by day the park bed leads in the Green and the street bed outside it", function()
			local inside = SoundMix.beds(center[1], center[2], false)
			t.expect(inside.Park).equal(1)
			t.expect(inside.Street).near(beds.StreetInParkShare)
			t.expect(inside.ParkKey).equal(beds.Park.Day)
			local outside = SoundMix.beds(center[1] + beds.ParkNoneStuds + 50, center[2], false)
			t.expect(outside.Park).equal(0)
			t.expect(outside.Street).equal(1)
		end)

		t.test("at night one shared bed never plays twice", function()
			local night = SoundMix.beds(center[1], center[2], true)
			if beds.Park.Night == beds.Street.Night then
				t.expect(night.Park).equal(0)
				t.expect(night.Street >= beds.StreetInParkShare).truthy()
			else
				t.expect(night.Park).near(beds.Park.NightShare)
			end
		end)
	end)

	t.describe("Inside a house", function()
		t.test("the middle of a house counts and the park does not", function()
			local rect = World.PlotLayout.House
			local plot = World.Plots[1]
			local x, z = PlotFrame.toWorld(plot, (rect[1] + rect[3]) / 2, (rect[2] + rect[4]) / 2)
			t.expect(SoundMix.inHouse(x, z)).truthy()
			t.expect(SoundMix.inHouse(World.LoopCenter[1], World.LoopCenter[2])).falsy()
		end)

		t.test("the driveway is outside", function()
			local driveway = World.PlotLayout.Driveway
			local x, z = PlotFrame.toWorld(World.Plots[1], (driveway[1] + driveway[3]) / 2, (driveway[2] + driveway[4]) / 2)
			t.expect(SoundMix.inHouse(x, z)).falsy()
		end)
	end)
end
