--!strict
-- Ambiente urbano nocturno (Lighting, Atmosphere, Bloom, ColorCorrection) y farolas con PointLight.

local LightingService = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MapLayoutConfig)
local LayoutMath = require(script.Parent.LayoutMath)
local Parts = require(script.Parent.Parts)

local MapLighting = {}

local function applyProperties()
	if Config.ManualOverrides["Lighting/Properties"] then
		return
	end
	local settings = Config.Lighting
	LightingService.ClockTime = settings.clockTime
	LightingService.Brightness = settings.brightness
	LightingService.ExposureCompensation = settings.exposureCompensation
	LightingService.Ambient = Parts.color(settings.ambient)
	LightingService.OutdoorAmbient = Parts.color(settings.outdoorAmbient)
end

local function buildEffects()
	local settings = Config.Lighting
	if Parts.claim(LightingService, "Atmosphere", "Lighting/Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "Atmosphere"
		atmosphere.Density = settings.atmosphere.density
		atmosphere.Offset = settings.atmosphere.offset
		atmosphere.Color = Parts.color(settings.atmosphere.color)
		atmosphere.Decay = Parts.color(settings.atmosphere.decay)
		atmosphere.Glare = settings.atmosphere.glare
		atmosphere.Haze = settings.atmosphere.haze
		Parts.mark(atmosphere)
		atmosphere.Parent = LightingService
	end
	if Parts.claim(LightingService, "Bloom", "Lighting/Bloom") then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "Bloom"
		bloom.Intensity = settings.bloom.intensity
		bloom.Size = settings.bloom.size
		bloom.Threshold = settings.bloom.threshold
		Parts.mark(bloom)
		bloom.Parent = LightingService
	end
	if Parts.claim(LightingService, "ColorCorrection", "Lighting/ColorCorrection") then
		local correction = Instance.new("ColorCorrectionEffect")
		correction.Name = "ColorCorrection"
		correction.Brightness = settings.colorCorrection.brightness
		correction.Contrast = settings.colorCorrection.contrast
		correction.Saturation = settings.colorCorrection.saturation
		correction.TintColor = Parts.color(settings.colorCorrection.tint)
		Parts.mark(correction)
		correction.Parent = LightingService
	end
end

local function buildStreetLights(streets: Instance)
	local folder = Parts.container(streets, "StreetLights")
	local baseY = Config.Heights.sidewalkTop
	for _, placement in LayoutMath.streetLightPositions(Config) do
		if Parts.claim(folder, placement.name, `Streets/StreetLights/{placement.name}`) then
			local toward = Vector3.new(placement.toward.x, 0, placement.toward.z)
			Parts.streetLight(folder, placement.name, Parts.at(placement.position, baseY), toward)
		end
	end
end

function MapLighting.build(folders: { [string]: Instance })
	applyProperties()
	buildEffects()
	buildStreetLights(folders.Streets)
end

-- Quita solo los efectos generados; las propiedades de Lighting se quedan como estén.
function MapLighting.clear()
	for _, child in LightingService:GetChildren() do
		if child:GetAttribute("Generated") == true and child:GetAttribute("ManualModel") ~= true then
			child:Destroy()
		end
	end
end

return MapLighting
