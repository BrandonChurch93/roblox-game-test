--!strict
local Lighting = game:GetService("Lighting")

type Ctx = { load: (ModuleScript) -> any }

local OWNED_CLASSES = { "Sky", "Atmosphere", "PostEffect" }

local function run(ctx: Ctx, args: { Look: string? }?)
	local Shared = game.ReplicatedStorage.Source.Shared
	local Config = ctx.load(Shared.Config.Lighting)
	local Events = ctx.load(Shared.Config.Events)
	local DayCycle = ctx.load(Shared.DayCycle)
	local lookName = if args and args.Look then args.Look else Config.EditLook
	local look = Config.Looks[lookName]
	assert(look, "BuildLighting: no look named " .. tostring(lookName))
	local night = DayCycle.isNight(look.ClockTime, Events.DayStartClock, Events.NightStartClock)

	local removed = 0
	for _, child in Lighting:GetChildren() do
		for _, className in OWNED_CLASSES do
			if child:IsA(className) then
				child:Destroy()
				removed += 1
				break
			end
		end
	end

	local styleSet = pcall(function()
		Lighting.LightingStyle = (Enum.LightingStyle :: any)[Config.Style]
		Lighting.PrioritizeLightingQuality = Config.PrioritizeQuality
	end)
	Lighting.GlobalShadows = Config.GlobalShadows
	Lighting.ShadowSoftness = Config.ShadowSoftness
	Lighting.EnvironmentDiffuseScale = Config.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = Config.EnvironmentSpecularScale
	Lighting.GeographicLatitude = Config.GeographicLatitude
	Lighting.ExposureCompensation = Config.ExposureCompensation
	Lighting.Ambient = Color3.fromHex(Config.Ambient)

	local sky = Instance.new("Sky")
	sky.Name = "Sky"
	sky.SunAngularSize = Config.Sky.SunAngularSize
	sky.MoonAngularSize = Config.Sky.MoonAngularSize
	sky.StarCount = if night then Config.Sky.StarCount else Config.Sky.DayStarCount
	sky.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "Atmosphere"
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Bloom"
	bloom.Parent = Lighting

	local correction = Instance.new("ColorCorrectionEffect")
	correction.Name = "ColorCorrection"
	correction.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Name = "SunRays"
	rays.Intensity = Config.SunRays.Intensity
	rays.Spread = Config.SunRays.Spread
	rays.Parent = Lighting

	Lighting.ClockTime = look.ClockTime
	DayCycle.apply(DayCycle.blend(DayCycle.prepare(Config), look.ClockTime), {
		Lighting = Lighting,
		Atmosphere = atmosphere,
		Bloom = bloom,
		ColorCorrection = correction,
	})

	local terrain = workspace.Terrain
	for _, child in terrain:GetChildren() do
		if child:IsA("Clouds") then
			child:Destroy()
			removed += 1
		end
	end
	local clouds = Instance.new("Clouds")
	clouds.Name = "Clouds"
	clouds.Cover = Config.Clouds.Cover
	clouds.Density = Config.Clouds.Density
	clouds.Color = Color3.fromHex(Config.Clouds.Color)
	clouds.Parent = terrain

	terrain.WaterColor = Color3.fromHex(Config.Water.Color)
	terrain.WaterTransparency = Config.Water.Transparency
	terrain.WaterReflectance = Config.Water.Reflectance
	terrain.WaterWaveSize = Config.Water.WaveSize
	terrain.WaterWaveSpeed = Config.Water.WaveSpeed

	return {
		Removed = removed,
		Made = 6,
		Look = lookName,
		Stars = sky.StarCount,
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Style = Lighting.LightingStyle.Name,
		PrioritizeQuality = Lighting.PrioritizeLightingQuality,
		StyleSetByScript = styleSet,
	}
end

return { run = run }
