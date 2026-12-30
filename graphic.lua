return function(deps)
 deps = deps or {}
 local Lighting = deps.Lighting or game:GetService("Lighting")
 local RunService = deps.RunService or game:GetService("RunService")
 local THEME = deps.THEME
 local YanzHubUI = deps.YanzHubUI
 local TrackConnection = deps.TrackConnection or function(c) return c end
 local ShowNotification = deps.Notify or function() end
 local SaveSettings = deps.SaveSettings
 local onStateChange = deps.OnStateChange

local removeFogEnabled = false
local fullBrightEnabled = false
local fpsBoostEnabled = false
local blackScreenEnabled = false

local SetRemoveFogEnabled
local SetFullBrightEnabled
local SetFpsBoostEnabled
local SetBlackScreenEnabled
local CleanupGraphicSystems

do
  local fogConnections = {}
  local fogOriginals = nil
  local savedAtmospheres = setmetatable({}, { __mode = "k" })
  local applyingFog = false

  local fullBrightConnections = {}
  local fullBrightOriginals = nil
  local applyingFullBright = false

  local fpsConnections = {}
  local fpsTaskToken = 0
  local fpsOrigQuality = nil
  local fpsOrigGlobalShadows = nil
  local fpsOrigTerrain = nil
  local fpsSavedLightingEffects = setmetatable({}, { __mode = "k" })
  local fpsSavedDescendants = setmetatable({}, { __mode = "k" })

  local blackScreenOverlay = nil

  local function clearConnList(list)
    for i = #list, 1, -1 do
      pcall(function() list[i]:Disconnect() end)
      list[i] = nil
    end
  end

  -- 1) Remove Fog
  local function applyFogToAtmosphere(atmo)
    if not atmo or not atmo:IsA("Atmosphere") then return end
    if not savedAtmospheres[atmo] then
      savedAtmospheres[atmo] = {
        Density = atmo.Density,
        Haze = atmo.Haze,
        Glare = atmo.Glare,
      }
    end
    applyingFog = true
    pcall(function()
      atmo.Density = 0
      atmo.Haze = 0
      atmo.Glare = 0
    end)
    applyingFog = false
  end

  local function applyRemoveFog()
    if applyingFog then return end
    applyingFog = true
    pcall(function()
      Lighting.FogStart = 0
      Lighting.FogEnd = 1000000
    end)
    applyingFog = false
    for _, inst in ipairs(Lighting:GetDescendants()) do
      if inst:IsA("Atmosphere") then
        applyFogToAtmosphere(inst)
      end
    end
  end

  SetRemoveFogEnabled = function(enabled, silent)
    removeFogEnabled = (enabled == true)
    clearConnList(fogConnections)

    if removeFogEnabled then
      if not fogOriginals then
        fogOriginals = {
          FogStart = Lighting.FogStart,
          FogEnd = Lighting.FogEnd,
        }
      end
      applyRemoveFog()

      table.insert(fogConnections, TrackConnection(Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function()
        if removeFogEnabled and not applyingFog then
          applyRemoveFog()
        end
      end)))
      table.insert(fogConnections, TrackConnection(Lighting:GetPropertyChangedSignal("FogStart"):Connect(function()
        if removeFogEnabled and not applyingFog then
          applyRemoveFog()
        end
      end)))
      table.insert(fogConnections, TrackConnection(Lighting.DescendantAdded:Connect(function(inst)
        if removeFogEnabled and inst:IsA("Atmosphere") then
          task.defer(function()
            if removeFogEnabled and inst.Parent then
              applyFogToAtmosphere(inst)
            end
          end)
        end
      end)))

      if not silent then
        ShowNotification("Remove Fog enabled.", "Graphic", THEME.Success)
      end
    else
      applyingFog = true
      if fogOriginals then
        pcall(function()
          Lighting.FogStart = fogOriginals.FogStart
          Lighting.FogEnd = fogOriginals.FogEnd
        end)
        fogOriginals = nil
      end
      for atmo, orig in pairs(savedAtmospheres) do
        if atmo and atmo.Parent then
          pcall(function()
            atmo.Density = orig.Density
            atmo.Haze = orig.Haze
            atmo.Glare = orig.Glare
          end)
        end
        savedAtmospheres[atmo] = nil
      end
      applyingFog = false
      if not silent then
        ShowNotification("Remove Fog disabled.", "Graphic", THEME.TextSecondary)
      end
    end

    if not silent and SaveSettings then
      SaveSettings()
    end
  end

  -- 2) Full Bright
  local FULLBRIGHT_AMBIENT = Color3.fromRGB(178, 178, 178)
  local function applyFullBright()
    if applyingFullBright then return end
    applyingFullBright = true
    pcall(function()
      Lighting.Brightness = 2
      Lighting.ClockTime = 14
      Lighting.GlobalShadows = false
      Lighting.Ambient = FULLBRIGHT_AMBIENT
      Lighting.OutdoorAmbient = FULLBRIGHT_AMBIENT
      Lighting.ExposureCompensation = 0
    end)
    applyingFullBright = false
  end

  SetFullBrightEnabled = function(enabled, silent)
    fullBrightEnabled = (enabled == true)
    clearConnList(fullBrightConnections)

    if fullBrightEnabled then
      if not fullBrightOriginals then
        fullBrightOriginals = {
          Brightness = Lighting.Brightness,
          ClockTime = Lighting.ClockTime,
          GlobalShadows = Lighting.GlobalShadows,
          Ambient = Lighting.Ambient,
          OutdoorAmbient = Lighting.OutdoorAmbient,
          ExposureCompensation = Lighting.ExposureCompensation,
        }
      end
      applyFullBright()

      table.insert(fullBrightConnections, TrackConnection(Lighting.Changed:Connect(function(prop)
        if fullBrightEnabled and not applyingFullBright then
          if prop == "Brightness" or prop == "ClockTime" or prop == "GlobalShadows" or prop == "Ambient" or prop == "OutdoorAmbient" or prop == "ExposureCompensation" then
            applyFullBright()
          end
        end
      end)))

      if not silent then
        ShowNotification("Full Bright enabled.", "Graphic", THEME.Success)
      end
    else
      applyingFullBright = true
      if fullBrightOriginals then
        pcall(function()
          Lighting.Brightness = fullBrightOriginals.Brightness
          Lighting.ClockTime = fullBrightOriginals.ClockTime
          if not fpsBoostEnabled then
            Lighting.GlobalShadows = fullBrightOriginals.GlobalShadows
          end
          Lighting.Ambient = fullBrightOriginals.Ambient
          Lighting.OutdoorAmbient = fullBrightOriginals.OutdoorAmbient
          Lighting.ExposureCompensation = fullBrightOriginals.ExposureCompensation
        end)
        fullBrightOriginals = nil
      end
      applyingFullBright = false
      if not silent then
        ShowNotification("Full Bright disabled.", "Graphic", THEME.TextSecondary)
      end
    end

    if not silent and SaveSettings then
      SaveSettings()
    end
  end

  -- 3) FPS Boost
  local function boostInstance(inst)
    if not inst or not inst.Parent then return end
    if inst:IsA("BasePart") then
      if not fpsSavedDescendants[inst] then
        fpsSavedDescendants[inst] = {
          kind = "BasePart",
          Material = inst.Material,
          CastShadow = inst.CastShadow,
          Reflectance = inst.Reflectance,
        }
      end
      pcall(function()
        inst.Material = Enum.Material.SmoothPlastic
        inst.CastShadow = false
        inst.Reflectance = 0
      end)
    elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
      if not fpsSavedDescendants[inst] then
        fpsSavedDescendants[inst] = {
          kind = "Effect",
          Enabled = inst.Enabled,
        }
      end
      pcall(function()
        inst.Enabled = false
      end)
    elseif inst:IsA("Decal") or inst:IsA("Texture") then
      if not fpsSavedDescendants[inst] then
        fpsSavedDescendants[inst] = {
          kind = "Surface",
          Transparency = inst.Transparency,
        }
      end
      pcall(function()
        inst.Transparency = 1
      end)
    end
  end

  local function restoreFpsInstance(inst, saved)
    if not inst or not inst.Parent or type(saved) ~= "table" then return end
    pcall(function()
      if saved.kind == "BasePart" then
        inst.Material = saved.Material
        inst.CastShadow = saved.CastShadow
        inst.Reflectance = saved.Reflectance
      elseif saved.kind == "Effect" then
        inst.Enabled = saved.Enabled
      elseif saved.kind == "Surface" then
        inst.Transparency = saved.Transparency
      end
    end)
  end

  SetFpsBoostEnabled = function(enabled, silent)
    fpsBoostEnabled = (enabled == true)
    fpsTaskToken = fpsTaskToken + 1
    local myToken = fpsTaskToken
    clearConnList(fpsConnections)

    if fpsBoostEnabled then
      pcall(function()
        local renderSettings = settings().Rendering
        if fpsOrigQuality == nil then
          fpsOrigQuality = renderSettings.QualityLevel
        end
        renderSettings.QualityLevel = Enum.QualityLevel.Level01
      end)

      if fpsOrigGlobalShadows == nil then
        fpsOrigGlobalShadows = Lighting.GlobalShadows
      end
      pcall(function()
        Lighting.GlobalShadows = false
      end)

      for _, eff in ipairs(Lighting:GetDescendants()) do
        if eff:IsA("PostEffect") and eff.Name ~= "YanzHubSearchBlur" then
          if fpsSavedLightingEffects[eff] == nil then
            fpsSavedLightingEffects[eff] = eff.Enabled
          end
          pcall(function()
            eff.Enabled = false
          end)
        end
      end

      local terrain = workspace:FindFirstChildOfClass("Terrain")
      if terrain then
        if not fpsOrigTerrain then
          fpsOrigTerrain = {
            WaterWaveSize = terrain.WaterWaveSize,
            WaterWaveSpeed = terrain.WaterWaveSpeed,
            WaterReflectance = terrain.WaterReflectance,
            WaterTransparency = terrain.WaterTransparency,
          }
          pcall(function()
            fpsOrigTerrain.Decoration = terrain.Decoration
          end)
        end
        pcall(function()
          terrain.WaterWaveSize = 0
          terrain.WaterWaveSpeed = 0
          terrain.WaterReflectance = 0
          terrain.WaterTransparency = 0
        end)
        pcall(function()
          terrain.Decoration = false
        end)
      end

      table.insert(fpsConnections, TrackConnection(workspace.DescendantAdded:Connect(function(inst)
        if fpsBoostEnabled and myToken == fpsTaskToken then
          boostInstance(inst)
        end
      end)))
      table.insert(fpsConnections, TrackConnection(Lighting.DescendantAdded:Connect(function(eff)
        if fpsBoostEnabled and myToken == fpsTaskToken and eff:IsA("PostEffect") and eff.Name ~= "YanzHubSearchBlur" then
          if fpsSavedLightingEffects[eff] == nil then
            fpsSavedLightingEffects[eff] = eff.Enabled
          end
          pcall(function()
            eff.Enabled = false
          end)
        end
      end)))

      task.spawn(function()
        local list = workspace:GetDescendants()
        for idx = 1, #list do
          if not fpsBoostEnabled or myToken ~= fpsTaskToken then
            return
          end
          boostInstance(list[idx])
          if idx % 400 == 0 then
            task.wait()
          end
        end
      end)

      if not silent then
        ShowNotification("FPS Boost enabled.", "Graphic", THEME.Success)
      end
    else
      if fpsOrigQuality ~= nil then
        pcall(function()
          settings().Rendering.QualityLevel = fpsOrigQuality
        end)
        fpsOrigQuality = nil
      end
      if fpsOrigGlobalShadows ~= nil then
        if not fullBrightEnabled then
          pcall(function()
            Lighting.GlobalShadows = fpsOrigGlobalShadows
          end)
        end
        fpsOrigGlobalShadows = nil
      end
      for eff, origEnabled in pairs(fpsSavedLightingEffects) do
        if eff and eff.Parent then
          pcall(function()
            eff.Enabled = origEnabled
          end)
        end
        fpsSavedLightingEffects[eff] = nil
      end
      local terrain = workspace:FindFirstChildOfClass("Terrain")
      if terrain and fpsOrigTerrain then
        pcall(function()
          terrain.WaterWaveSize = fpsOrigTerrain.WaterWaveSize
          terrain.WaterWaveSpeed = fpsOrigTerrain.WaterWaveSpeed
          terrain.WaterReflectance = fpsOrigTerrain.WaterReflectance
          terrain.WaterTransparency = fpsOrigTerrain.WaterTransparency
        end)
        if fpsOrigTerrain.Decoration ~= nil then
          pcall(function()
            terrain.Decoration = fpsOrigTerrain.Decoration
          end)
        end
        fpsOrigTerrain = nil
      end
      for inst, saved in pairs(fpsSavedDescendants) do
        restoreFpsInstance(inst, saved)
        fpsSavedDescendants[inst] = nil
      end
      if not silent then
        ShowNotification("FPS Boost disabled.", "Graphic", THEME.TextSecondary)
      end
    end

    if not silent and SaveSettings then
      SaveSettings()
    end
  end

  -- 4) Black Screen
  local function ensureBlackScreenOverlay()
    if blackScreenOverlay and blackScreenOverlay.Parent then
      return blackScreenOverlay
    end
    local overlay = Instance.new("Frame")
    overlay.Name = "BlackScreenOverlay"
    overlay.Parent = YanzHubUI
    overlay.BackgroundColor3 = Color3.new(0, 0, 0)
    overlay.BackgroundTransparency = 0
    overlay.BorderSizePixel = 0
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.Position = UDim2.fromScale(0, 0)
    overlay.Visible = false
    overlay.Active = false
    overlay.ZIndex = 0

    local watermark = Instance.new("TextLabel")
    watermark.Name = "BlackScreenLabel"
    watermark.Parent = overlay
    watermark.BackgroundTransparency = 1
    watermark.AnchorPoint = Vector2.new(0.5, 1)
    watermark.Position = UDim2.new(0.5, 0, 1, -22)
    watermark.Size = UDim2.new(0, 260, 0, 18)
    watermark.Font = Enum.Font.GothamMedium
    watermark.Text = "Black Screen Active"
    watermark.TextColor3 = Color3.fromRGB(160, 166, 178)
    watermark.TextTransparency = 0.65
    watermark.TextSize = 11
    watermark.ZIndex = 0

    blackScreenOverlay = overlay
    return overlay
  end

  SetBlackScreenEnabled = function(enabled, silent)
    blackScreenEnabled = (enabled == true)
    local overlay = ensureBlackScreenOverlay()
    overlay.Visible = blackScreenEnabled
    pcall(function()
      RunService:Set3dRenderingEnabled(not blackScreenEnabled)
    end)

    if not silent then
      ShowNotification(
        blackScreenEnabled and "Black Screen enabled (3D rendering paused)." or "Black Screen disabled.",
        "Graphic",
        blackScreenEnabled and THEME.Success or THEME.TextSecondary
      )
    end
    if not silent and SaveSettings then
      SaveSettings()
    end
  end

  CleanupGraphicSystems = function()
    clearConnList(fogConnections)
    clearConnList(fullBrightConnections)
    clearConnList(fpsConnections)
    fpsTaskToken = fpsTaskToken + 1
    pcall(function()
      RunService:Set3dRenderingEnabled(true)
    end)
  end
end

 local function notifyFlags()
  if type(onStateChange) == "function" then
   onStateChange(removeFogEnabled, fullBrightEnabled, fpsBoostEnabled, blackScreenEnabled)
  end
 end

 return {
  SetRemoveFogEnabled = function(e, s) SetRemoveFogEnabled(e, s); notifyFlags() end,
  SetFullBrightEnabled = function(e, s) SetFullBrightEnabled(e, s); notifyFlags() end,
  SetFpsBoostEnabled = function(e, s) SetFpsBoostEnabled(e, s); notifyFlags() end,
  SetBlackScreenEnabled = function(e, s) SetBlackScreenEnabled(e, s); notifyFlags() end,
  Cleanup = CleanupGraphicSystems,
  GetState = function()
   return {
    RemoveFog = removeFogEnabled,
    FullBright = fullBrightEnabled,
    FpsBoost = fpsBoostEnabled,
    BlackScreen = blackScreenEnabled,
   }
  end,
 }
end
