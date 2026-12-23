-- [ 3D UI-ONLY WINTER ENGINE: 4 SEPARATE LAYERED 3D SYSTEMS ]
-- -------------------------------------------------------------
Winter3D = (function()
    local CAM_Z = 18
    local CAM_FOV = 42
    local TAN_HALF_FOV = math.tan(math.rad(CAM_FOV * 0.5))
    local SNOWMAN_Z = 2.05
    local SNOWMAN_SCALE = 0.66
    local CRYSTAL_FLAKE_COUNT = 18
    local POWDER_FLAKE_COUNT = 28

    local function createLayerViewport(name, zIndex)
        local vp = Instance.new("ViewportFrame")
        vp.Name = name
        vp.Parent = UI.MainFrame
        vp.BackgroundTransparency = 1
        vp.BorderSizePixel = 0
        vp.Position = UDim2.new(0, 0, 0, 0)
        vp.Size = UDim2.new(1, 0, 1, 0)
        vp.Active = false
        vp.Selectable = false
        vp.ClipsDescendants = true
        vp.Visible = false
        vp.ZIndex = zIndex
        vp.Ambient = Color3.fromRGB(190, 212, 238)
        vp.LightColor = Color3.fromRGB(255, 255, 255)
        vp.LightDirection = Vector3.new(-0.45, -1, -0.78)

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, WINDOW_RADIUS)
        corner.Parent = vp

        local cam = Instance.new("Camera")
        cam.Name = name .. "_Camera"
        cam.FieldOfView = CAM_FOV
        cam.CFrame = CFrame.new(0, 0, CAM_Z)
        cam.Parent = vp
        vp.CurrentCamera = cam

        return vp
    end

    local snowBankViewport = createLayerViewport("WinterSnowBank3D", 3)
    local snowmanViewport = createLayerViewport("WinterSnowman3D", 21)
    local snowflakesViewport = createLayerViewport("WinterSnowflakes3D", 22)
    local snowBorderViewport = createLayerViewport("WinterSnowBorder3D", 24)

    local allViewports = {snowBankViewport, snowmanViewport, snowflakesViewport, snowBorderViewport}

    local snowBankModel = Instance.new("Model")
    snowBankModel.Name = "SnowBank3D"
    snowBankModel.Parent = snowBankViewport

    local snowmanModel = Instance.new("Model")
    snowmanModel.Name = "AnimatedSnowman3D"
    snowmanModel.Parent = snowmanViewport

    local snowModel = Instance.new("Model")
    snowModel.Name = "Snowflakes3D"
    snowModel.Parent = snowflakesViewport

    local function makePart(parent, name, shape, size, color, material, transparency)
        local p = Instance.new("Part")
        p.Name = name
        p.Shape = shape or Enum.PartType.Ball
        p.Size = size
        p.Color = color
        p.Material = material or Enum.Material.SmoothPlastic
        p.Transparency = transparency or 0
        p.Anchored = true
        p.CanCollide = false
        p.CastShadow = false
        p.TopSurface = Enum.SurfaceType.Smooth
        p.BottomSurface = Enum.SurfaceType.Smooth
        p.Parent = parent
        return p
    end

    local function makeEllipsoid(parent, name, size, color, material, transparency)
        local p = makePart(parent, name, Enum.PartType.Block, size, color, material, transparency)
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Scale = Vector3.new(1, 1, 1)
        mesh.Parent = p
        return p
    end

    -- [ 1. SCULPTED 3D BOTTOM SNOW BANK ]
    local backDriftDefs = {
        {normX = -0.96, widthFrac = 0.42, height = 2.25, depth = 2.6, yLift = 0.34, z = 0.95},
        {normX = -0.64, widthFrac = 0.40, height = 1.90, depth = 2.4, yLift = 0.22, z = 0.85},
        {normX = -0.32, widthFrac = 0.42, height = 1.72, depth = 2.3, yLift = 0.14, z = 0.90},
        {normX =  0.00, widthFrac = 0.44, height = 1.84, depth = 2.5, yLift = 0.18, z = 0.82},
        {normX =  0.34, widthFrac = 0.42, height = 1.96, depth = 2.4, yLift = 0.22, z = 0.88},
        {normX =  0.66, widthFrac = 0.42, height = 2.30, depth = 2.7, yLift = 0.36, z = 0.92},
        {normX =  0.96, widthFrac = 0.44, height = 2.55, depth = 2.8, yLift = 0.44, z = 0.96},
    }

    local frontDriftDefs = {
        {normX = -0.98, widthFrac = 0.36, height = 1.80, depth = 2.3, yLift = 0.20, z = 2.48},
        {normX = -0.72, widthFrac = 0.36, height = 1.58, depth = 2.2, yLift = 0.10, z = 2.54},
        {normX = -0.44, widthFrac = 0.38, height = 1.38, depth = 2.1, yLift = 0.04, z = 2.50},
        {normX = -0.14, widthFrac = 0.40, height = 1.32, depth = 2.1, yLift = 0.00, z = 2.56},
        {normX =  0.16, widthFrac = 0.38, height = 1.46, depth = 2.2, yLift = 0.06, z = 2.52},
        {normX =  0.46, widthFrac = 0.38, height = 1.64, depth = 2.2, yLift = 0.14, z = 2.48},
        {normX =  0.76, widthFrac = 0.40, height = 1.98, depth = 2.5, yLift = 0.26, z = 2.38},
        {normX =  1.00, widthFrac = 0.38, height = 2.14, depth = 2.6, yLift = 0.32, z = 2.44},
    }

    local backDriftParts = {}
    for idx, def in ipairs(backDriftDefs) do
        local p = makeEllipsoid(snowBankModel, "SnowDriftBack_" .. idx, Vector3.new(4, def.height, def.depth), Color3.fromRGB(190, 214, 240), Enum.Material.SmoothPlastic, 0)
        table.insert(backDriftParts, {part = p, def = def})
    end

    local frontDriftParts = {}
    for idx, def in ipairs(frontDriftDefs) do
        local p = makeEllipsoid(snowBankModel, "SnowDriftFront_" .. idx, Vector3.new(4, def.height, def.depth), Color3.fromRGB(242, 248, 255), Enum.Material.SmoothPlastic, 0)
        table.insert(frontDriftParts, {part = p, def = def})
    end

    local sparkleDefs = {
        {normX = -0.84, yOff = 0.74, phase = 0.3, speed = 2.6},
        {normX = -0.58, yOff = 0.58, phase = 1.7, speed = 3.1},
        {normX = -0.26, yOff = 0.50, phase = 2.9, speed = 2.3},
        {normX =  0.06, yOff = 0.52, phase = 4.1, speed = 2.9},
        {normX =  0.38, yOff = 0.64, phase = 5.2, speed = 3.4},
        {normX =  0.64, yOff = 0.80, phase = 0.9, speed = 2.7},
        {normX =  0.90, yOff = 0.94, phase = 2.1, speed = 3.0},
    }
    local bankSparkles = {}
    for idx, sd in ipairs(sparkleDefs) do
        local sp = makePart(snowBankModel, "BankSparkle_" .. idx, Enum.PartType.Ball, Vector3.new(0.08, 0.08, 0.08), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.2)
        table.insert(bankSparkles, {part = sp, def = sd})
    end

    -- [ 2. ANIMATED 3D SNOWMAN ]
    local S = SNOWMAN_SCALE
    local snowParts = {}

    local function makeSnowBall(name, size)
        local p = makeEllipsoid(snowmanModel, name, size * S, Color3.fromRGB(244, 248, 255), Enum.Material.SmoothPlastic, 0)
        table.insert(snowParts, p)
        return p
    end

    local snowMound = makeSnowBall("SnowMound", Vector3.new(2.35, 0.52, 2.15))
    local lowerBody = makeSnowBall("LowerBody", Vector3.new(2.08, 1.84, 2.08))
    local midBody = makeSnowBall("MidBody", Vector3.new(1.54, 1.40, 1.54))
    local headBall = makeSnowBall("Head", Vector3.new(1.14, 1.06, 1.14))

    local coalColor = Color3.fromRGB(24, 24, 30)
    local buttons = {
        {part = makePart(snowmanModel, "BtnTop", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, 0.24 * S, 0.72 * S)},
        {part = makePart(snowmanModel, "BtnMid", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, 0.0 * S, 0.75 * S)},
        {part = makePart(snowmanModel, "BtnBot", Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14) * S, coalColor), offset = CFrame.new(0, -0.24 * S, 0.71 * S)},
    }

    local scarfColor = Color3.fromRGB(214, 46, 58)
    local scarfStripeColor = Color3.fromRGB(246, 246, 248)
    local scarfCollar = makePart(snowmanModel, "ScarfCollar", Enum.PartType.Cylinder, Vector3.new(0.24, 1.16, 1.16) * S, scarfColor)
    local scarfTailTop = makeEllipsoid(snowmanModel, "ScarfTailTop", Vector3.new(0.28, 0.50, 0.16) * S, scarfColor)
    local scarfTailTip = makeEllipsoid(snowmanModel, "ScarfTailTip", Vector3.new(0.26, 0.16, 0.17) * S, scarfStripeColor)

    local glintColor = Color3.fromRGB(255, 255, 255)
    local cheekColor = Color3.fromRGB(246, 152, 166)
    local carrotColor = Color3.fromRGB(246, 128, 32)

    local faceParts = {
        {part = makePart(snowmanModel, "EyeL", Enum.PartType.Ball, Vector3.new(0.14, 0.15, 0.14) * S, coalColor), offset = CFrame.new(-0.22 * S, 0.15 * S, 0.50 * S)},
        {part = makePart(snowmanModel, "EyeR", Enum.PartType.Ball, Vector3.new(0.14, 0.15, 0.14) * S, coalColor), offset = CFrame.new(0.22 * S, 0.15 * S, 0.50 * S)},
        {part = makePart(snowmanModel, "GlintL", Enum.PartType.Ball, Vector3.new(0.05, 0.05, 0.05) * S, glintColor, Enum.Material.Neon), offset = CFrame.new(-0.19 * S, 0.18 * S, 0.555 * S)},
        {part = makePart(snowmanModel, "GlintR", Enum.PartType.Ball, Vector3.new(0.05, 0.05, 0.05) * S, glintColor, Enum.Material.Neon), offset = CFrame.new(0.25 * S, 0.18 * S, 0.555 * S)},
        {part = makeEllipsoid(snowmanModel, "CheekL", Vector3.new(0.16, 0.10, 0.09) * S, cheekColor), offset = CFrame.new(-0.34 * S, 0.02 * S, 0.44 * S)},
        {part = makeEllipsoid(snowmanModel, "CheekR", Vector3.new(0.16, 0.10, 0.09) * S, cheekColor), offset = CFrame.new(0.34 * S, 0.02 * S, 0.44 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot1", Vector3.new(0.19, 0.19, 0.24) * S, carrotColor), offset = CFrame.new(0, 0.02 * S, 0.56 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot2", Vector3.new(0.15, 0.15, 0.22) * S, carrotColor), offset = CFrame.new(0, 0.01 * S, 0.68 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot3", Vector3.new(0.11, 0.11, 0.20) * S, carrotColor), offset = CFrame.new(0, 0.00 * S, 0.79 * S)},
        {part = makeEllipsoid(snowmanModel, "Carrot4", Vector3.new(0.07, 0.07, 0.16) * S, carrotColor), offset = CFrame.new(0, -0.01 * S, 0.88 * S)},
    }

    local smileOffsets = {
        Vector3.new(-0.24, -0.11, 0.49),
        Vector3.new(-0.12, -0.18, 0.53),
        Vector3.new(0.00, -0.20, 0.545),
        Vector3.new(0.12, -0.18, 0.53),
        Vector3.new(0.24, -0.11, 0.49),
    }
    for idx, vec in ipairs(smileOffsets) do
        table.insert(faceParts, {
            part = makePart(snowmanModel, "Smile_" .. idx, Enum.PartType.Ball, Vector3.new(0.075, 0.075, 0.075) * S, coalColor),
            offset = CFrame.new(vec * S),
        })
    end

    local hatDark = Color3.fromRGB(28, 28, 35)
    local hatTilt = CFrame.new(0, 0.48 * S, 0) * CFrame.Angles(math.rad(-6), 0, math.rad(7))
    local hatParts = {
        {part = makePart(snowmanModel, "HatBrim", Enum.PartType.Cylinder, Vector3.new(0.10, 1.38, 1.38) * S, hatDark), offset = hatTilt * CFrame.new(0, 0.04 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
        {part = makePart(snowmanModel, "HatBand", Enum.PartType.Cylinder, Vector3.new(0.16, 0.96, 0.96) * S, scarfColor), offset = hatTilt * CFrame.new(0, 0.16 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
        {part = makePart(snowmanModel, "HatCrown", Enum.PartType.Cylinder, Vector3.new(0.72, 0.90, 0.90) * S, hatDark), offset = hatTilt * CFrame.new(0, 0.50 * S, 0) * CFrame.Angles(0, 0, math.rad(90))},
    }

    local woodColor = Color3.fromRGB(122, 80, 48)
    local leftArmMain = makePart(snowmanModel, "LeftArm", Enum.PartType.Cylinder, Vector3.new(1.12, 0.10, 0.10) * S, woodColor)
    local leftTwigA = makePart(snowmanModel, "LeftTwigA", Enum.PartType.Cylinder, Vector3.new(0.32, 0.06, 0.06) * S, woodColor)
    local leftTwigB = makePart(snowmanModel, "LeftTwigB", Enum.PartType.Cylinder, Vector3.new(0.28, 0.06, 0.06) * S, woodColor)

    local rightArmMain = makePart(snowmanModel, "RightArm", Enum.PartType.Cylinder, Vector3.new(1.16, 0.10, 0.10) * S, woodColor)
    local rightTwigA = makePart(snowmanModel, "RightTwigA", Enum.PartType.Cylinder, Vector3.new(0.32, 0.06, 0.06) * S, woodColor)
    local rightTwigB = makePart(snowmanModel, "RightTwigB", Enum.PartType.Cylinder, Vector3.new(0.28, 0.06, 0.06) * S, woodColor)

    -- [ 3. TRUE 3D 6-POINTED STAR SNOWFLAKES ]
    local rng = Random.new(202612)
    local crystalFlakes = {}
    local powderFlakes = {}

    local flakeColorsDark = {
        Color3.fromRGB(255, 255, 255),
        Color3.fromRGB(224, 242, 255),
        Color3.fromRGB(194, 228, 255),
    }
    local flakeColorsLight = {
        Color3.fromRGB(108, 176, 240),
        Color3.fromRGB(134, 196, 248),
        Color3.fromRGB(82, 154, 226),
    }

    local function create3DCrystalSnowflake(index, radius, color, alpha)
        local parts = {}
        local armThickness = radius * 0.145
        local branchLen = radius * 0.44
        local branchThickness = armThickness * 0.82
        local branchDist = radius * 0.54

        for axisIdx = 0, 2 do
            local arm = makePart(
                snowModel,
                "CrystalArm_" .. index .. "_" .. axisIdx,
                Enum.PartType.Cylinder,
                Vector3.new(radius * 2, armThickness, armThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = arm,
                offset = CFrame.Angles(0, 0, math.rad(axisIdx * 60)),
                isCore = false,
            })
        end

        for tipIdx = 0, 5 do
            local armAngle = math.rad(tipIdx * 60)
            local jointCF = CFrame.Angles(0, 0, armAngle) * CFrame.new(branchDist, 0, 0)

            local brL = makePart(
                snowModel,
                "CrystalBrL_" .. index .. "_" .. tipIdx,
                Enum.PartType.Cylinder,
                Vector3.new(branchLen, branchThickness, branchThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = brL,
                offset = jointCF * CFrame.Angles(0, 0, math.rad(48)) * CFrame.new(branchLen * 0.44, 0, 0),
                isCore = false,
            })

            local brR = makePart(
                snowModel,
                "CrystalBrR_" .. index .. "_" .. tipIdx,
                Enum.PartType.Cylinder,
                Vector3.new(branchLen, branchThickness, branchThickness),
                color,
                Enum.Material.SmoothPlastic,
                alpha
            )
            table.insert(parts, {
                part = brR,
                offset = jointCF * CFrame.Angles(0, 0, math.rad(-48)) * CFrame.new(branchLen * 0.44, 0, 0),
                isCore = false,
            })
        end

        local depthSpike = makePart(
            snowModel,
            "CrystalDepth_" .. index,
            Enum.PartType.Cylinder,
            Vector3.new(radius * 0.68, armThickness * 1.05, armThickness * 1.05),
            color,
            Enum.Material.SmoothPlastic,
            alpha
        )
        table.insert(parts, {
            part = depthSpike,
            offset = CFrame.Angles(0, math.rad(90), 0),
            isCore = false,
        })

        local core = makePart(
            snowModel,
            "CrystalCore_" .. index,
            Enum.PartType.Ball,
            Vector3.new(radius * 0.36, radius * 0.36, radius * 0.36),
            color,
            Enum.Material.Neon,
            math.max(alpha - 0.08, 0)
        )
        table.insert(parts, {
            part = core,
            offset = CFrame.new(),
            isCore = true,
        })

        return parts
    end

    for i = 1, CRYSTAL_FLAKE_COUNT do
        local zDepth = rng:NextNumber(-3.2, 4.4)
        local radius = rng:NextNumber(0.24, 0.40)
        local colorIdx = rng:NextInteger(1, 3)
        local alpha = rng:NextNumber(0.04, 0.22)

        crystalFlakes[i] = {
            parts = create3DCrystalSnowflake(i, radius, flakeColorsDark[colorIdx], alpha),
            colorIndex = colorIdx,
            z = zDepth,
            normX = rng:NextNumber(-1.05, 1.05),
            normY = rng:NextNumber(-1.10, 1.18),
            fallSpeed = rng:NextNumber(0.11, 0.24) * (1 + (zDepth + 4) * 0.045),
            driftSpeed = rng:NextNumber(-0.035, 0.045),
            swayAmp = rng:NextNumber(0.035, 0.095),
            swayFreq = rng:NextNumber(0.75, 1.65),
            phase = rng:NextNumber(0, math.pi * 2),
            rotX = rng:NextNumber(0, math.pi * 2),
            rotY = rng:NextNumber(0, math.pi * 2),
            rotZ = rng:NextNumber(0, math.pi * 2),
            rotSpeedX = rng:NextNumber(-1.35, 1.35),
            rotSpeedY = rng:NextNumber(-1.55, 1.55),
            rotSpeedZ = rng:NextNumber(-1.15, 1.15),
        }
    end

    for i = 1, POWDER_FLAKE_COUNT do
        local zDepth = rng:NextNumber(-4.8, 4.8)
        local sizeVal = rng:NextNumber(0.075, 0.16)
        local colorIdx = rng:NextInteger(1, 3)
        local p = makePart(
            snowModel,
            "PowderSnow3D_" .. i,
            Enum.PartType.Ball,
            Vector3.new(sizeVal, sizeVal, sizeVal),
            flakeColorsDark[colorIdx],
            Enum.Material.SmoothPlastic,
            rng:NextNumber(0.08, 0.34)
        )

        powderFlakes[i] = {
            part = p,
            colorIndex = colorIdx,
            z = zDepth,
            normX = rng:NextNumber(-1.08, 1.08),
            normY = rng:NextNumber(-1.12, 1.18),
            fallSpeed = rng:NextNumber(0.14, 0.30) * (1 + (zDepth + 5) * 0.04),
            driftSpeed = rng:NextNumber(-0.04, 0.05),
            swayAmp = rng:NextNumber(0.03, 0.085),
            swayFreq = rng:NextNumber(0.95, 2.15),
            phase = rng:NextNumber(0, math.pi * 2),
        }
    end

    -- [ 4. 3D SNOW BORDER & ICICLES CLINGING TO GUI EDGES ]
    local snowBorder = (function()
        local BORDER_Z = 2.65
        local borderModel = Instance.new("Model")
        borderModel.Name = "SnowBorder3D"
        borderModel.Parent = snowBorderViewport

        local frontSnowParts = {}
        local backSnowParts = {}
        local icicleParts = {}
        local sparkleEntries = {}

        local function makeConeIcicle(name, size)
            local p = makePart(borderModel, name, Enum.PartType.Block, size, Color3.fromRGB(196, 232, 255), Enum.Material.Glass, 0.24)
            local mesh = Instance.new("SpecialMesh")
            mesh.MeshType = Enum.MeshType.Wedge
            mesh.Scale = Vector3.new(1, 1, 1)
            mesh.Parent = p
            return p
        end

        local topDefs = {
            {nx = -0.96, wf = 0.14, h = 0.56, d = 0.72, yIn = 0.04},
            {nx = -0.82, wf = 0.16, h = 0.44, d = 0.62, yIn = 0.03},
            {nx = -0.66, wf = 0.17, h = 0.50, d = 0.66, yIn = 0.04},
            {nx = -0.50, wf = 0.16, h = 0.38, d = 0.56, yIn = 0.02},
            {nx = -0.34, wf = 0.18, h = 0.48, d = 0.64, yIn = 0.04},
            {nx = -0.18, wf = 0.16, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.00, wf = 0.18, h = 0.52, d = 0.66, yIn = 0.04},
            {nx =  0.18, wf = 0.16, h = 0.40, d = 0.56, yIn = 0.02},
            {nx =  0.34, wf = 0.17, h = 0.46, d = 0.62, yIn = 0.03},
            {nx =  0.50, wf = 0.16, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.66, wf = 0.16, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.82, wf = 0.15, h = 0.38, d = 0.56, yIn = 0.02},
            {nx =  0.96, wf = 0.14, h = 0.52, d = 0.68, yIn = 0.04},
        }
        local topNodes = {}
        for i, d in ipairs(topDefs) do
            local backP = makeEllipsoid(borderModel, "BorderTopBack_" .. i, Vector3.new(1, d.h * 1.18, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderTopFront_" .. i, Vector3.new(1, d.h, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(topNodes, {back = backP, front = frontP, def = d})
        end

        local icicleDefs = {
            {nx = -0.90, w = 0.10, len = 0.46, rotY =  18},
            {nx = -0.74, w = 0.08, len = 0.32, rotY = -22},
            {nx = -0.58, w = 0.11, len = 0.50, rotY =  10},
            {nx = -0.40, w = 0.08, len = 0.30, rotY = -14},
            {nx = -0.24, w = 0.10, len = 0.44, rotY =  24},
            {nx = -0.06, w = 0.09, len = 0.38, rotY = -18},
            {nx =  0.10, w = 0.10, len = 0.42, rotY =  15},
            {nx =  0.28, w = 0.08, len = 0.30, rotY = -20},
            {nx =  0.46, w = 0.09, len = 0.36, rotY =  12},
            {nx =  0.64, w = 0.08, len = 0.28, rotY = -15},
            {nx =  0.92, w = 0.09, len = 0.34, rotY =  20},
        }
        local icicleNodes = {}
        for i, d in ipairs(icicleDefs) do
            local ic = makeConeIcicle("BorderIcicle_" .. i, Vector3.new(d.w, d.len, d.w))
            table.insert(icicleParts, ic)
            table.insert(icicleNodes, {part = ic, def = d})
        end

        local bottomDefs = {
            {nx = -0.95, wf = 0.16, h = 0.50, d = 0.66, yIn = 0.04},
            {nx = -0.78, wf = 0.18, h = 0.38, d = 0.56, yIn = 0.02},
            {nx = -0.58, wf = 0.18, h = 0.44, d = 0.60, yIn = 0.03},
            {nx = -0.38, wf = 0.18, h = 0.34, d = 0.54, yIn = 0.02},
            {nx = -0.18, wf = 0.18, h = 0.40, d = 0.58, yIn = 0.03},
            {nx =  0.02, wf = 0.20, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.22, wf = 0.18, h = 0.44, d = 0.60, yIn = 0.03},
            {nx =  0.42, wf = 0.18, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.62, wf = 0.18, h = 0.42, d = 0.58, yIn = 0.03},
            {nx =  0.80, wf = 0.16, h = 0.36, d = 0.54, yIn = 0.02},
            {nx =  0.96, wf = 0.15, h = 0.48, d = 0.64, yIn = 0.04},
        }
        local bottomNodes = {}
        for i, d in ipairs(bottomDefs) do
            local backP = makeEllipsoid(borderModel, "BorderBotBack_" .. i, Vector3.new(1, d.h * 1.18, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderBotFront_" .. i, Vector3.new(1, d.h, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(bottomNodes, {back = backP, front = frontP, def = d})
        end

        local sideDefs = {
            {ny =  0.80, hf = 0.24, w = 0.38, d = 0.56},
            {ny =  0.54, hf = 0.24, w = 0.28, d = 0.48},
            {ny =  0.26, hf = 0.26, w = 0.24, d = 0.44},
            {ny =  0.00, hf = 0.26, w = 0.26, d = 0.46},
            {ny = -0.26, hf = 0.26, w = 0.24, d = 0.44},
            {ny = -0.54, hf = 0.24, w = 0.30, d = 0.50},
            {ny = -0.80, hf = 0.24, w = 0.40, d = 0.58},
        }
        local sideNodes = {}
        for _, sideSign in ipairs({-1, 1}) do
            local tag = (sideSign < 0) and "L" or "R"
            for i, d in ipairs(sideDefs) do
                local backP = makeEllipsoid(borderModel, "BorderSide" .. tag .. "Back_" .. i, Vector3.new(d.w * 1.18, 1, d.d), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
                local frontP = makeEllipsoid(borderModel, "BorderSide" .. tag .. "Front_" .. i, Vector3.new(d.w, 1, d.d * 0.92), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, 0)
                table.insert(backSnowParts, backP)
                table.insert(frontSnowParts, frontP)
                table.insert(sideNodes, {back = backP, front = frontP, sign = sideSign, def = d})
            end
        end

        local cornerDefs = {
            {sx = -1, sy =  1, rx = 0.72, ry = 0.64},
            {sx =  1, sy =  1, rx = 0.68, ry = 0.60},
            {sx = -1, sy = -1, rx = 0.72, ry = 0.62},
            {sx =  1, sy = -1, rx = 0.66, ry = 0.58},
        }
        local cornerNodes = {}
        for i, d in ipairs(cornerDefs) do
            local backP = makeEllipsoid(borderModel, "BorderCornerBack_" .. i, Vector3.new(d.rx * 1.14, d.ry * 1.14, 0.78), Color3.fromRGB(186, 214, 244), Enum.Material.SmoothPlastic, 0)
            local frontP = makeEllipsoid(borderModel, "BorderCornerFront_" .. i, Vector3.new(d.rx, d.ry, 0.72), Color3.fromRGB(248, 252, 255), Enum.Material.SmoothPlastic, 0)
            table.insert(backSnowParts, backP)
            table.insert(frontSnowParts, frontP)
            table.insert(cornerNodes, {back = backP, front = frontP, def = d})
        end

        local spDefs = {
            {nx = -0.92, ny =  0.96, phase = 0.2, speed = 2.6},
            {nx = -0.54, ny =  0.97, phase = 1.4, speed = 3.1},
            {nx = -0.10, ny =  0.97, phase = 2.7, speed = 2.4},
            {nx =  0.36, ny =  0.97, phase = 4.0, speed = 2.9},
            {nx =  0.88, ny =  0.96, phase = 5.1, speed = 3.3},
            {nx = -0.98, ny =  0.34, phase = 0.8, speed = 2.7},
            {nx = -0.98, ny = -0.44, phase = 2.2, speed = 3.0},
            {nx =  0.98, ny =  0.26, phase = 3.6, speed = 2.5},
            {nx =  0.98, ny = -0.50, phase = 4.9, speed = 3.2},
            {nx = -0.68, ny = -0.97, phase = 1.1, speed = 2.8},
            {nx =  0.04, ny = -0.97, phase = 2.5, speed = 2.6},
            {nx =  0.72, ny = -0.97, phase = 3.9, speed = 3.1},
        }
        for i, sd in ipairs(spDefs) do
            local sp = makePart(borderModel, "BorderSparkle_" .. i, Enum.PartType.Ball, Vector3.new(0.085, 0.085, 0.085), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, 0.18)
            table.insert(sparkleEntries, {part = sp, def = sd})
        end

        local lastAspect = -1

        local function layout(aspect, force)
            if not force and math.abs(aspect - lastAspect) < 0.002 then
                return
            end
            lastAspect = aspect

            local halfH = (CAM_Z - BORDER_Z) * TAN_HALF_FOV
            local halfW = halfH * aspect

            for _, n in ipairs(topNodes) do
                local d = n.def
                local w = math.max(halfW * 2 * d.wf, 1.35)
                local x = d.nx * halfW
                local y = halfH - d.yIn
                n.back.Size = Vector3.new(w * 1.05, d.h * 1.20, d.d)
                n.back.CFrame = CFrame.new(x, y - 0.06, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(w, d.h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(icicleNodes) do
                local d = n.def
                local x = d.nx * halfW
                local y = halfH - 0.18 - (d.len * 0.45)
                n.part.Size = Vector3.new(d.w, d.len, d.w)
                n.part.CFrame = CFrame.new(x, y, BORDER_Z - 0.06) * CFrame.Angles(math.rad(180), math.rad(d.rotY), 0)
            end

            for _, n in ipairs(bottomNodes) do
                local d = n.def
                local w = math.max(halfW * 2 * d.wf, 1.35)
                local x = d.nx * halfW
                local y = -halfH + d.yIn
                n.back.Size = Vector3.new(w * 1.05, d.h * 1.20, d.d)
                n.back.CFrame = CFrame.new(x, y + 0.06, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(w, d.h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(sideNodes) do
                local d = n.def
                local h = math.max(halfH * 2 * d.hf, 1.35)
                local x = n.sign * halfW
                local y = d.ny * halfH
                n.back.Size = Vector3.new(d.w * 1.22, h * 1.05, d.d)
                n.back.CFrame = CFrame.new(x - n.sign * 0.05, y, BORDER_Z - 0.16)
                n.front.Size = Vector3.new(d.w, h, d.d * 0.92)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z)
            end

            for _, n in ipairs(cornerNodes) do
                local d = n.def
                local x = d.sx * (halfW - 0.08)
                local y = d.sy * (halfH - 0.08)
                n.back.CFrame = CFrame.new(x - d.sx * 0.05, y - d.sy * 0.05, BORDER_Z - 0.12)
                n.front.CFrame = CFrame.new(x, y, BORDER_Z + 0.04)
            end
        end

        local function updateSparkles(t, aspect)
            local halfH = (CAM_Z - (BORDER_Z + 0.35)) * TAN_HALF_FOV
            local halfW = halfH * aspect
            for _, entry in ipairs(sparkleEntries) do
                local d = entry.def
                local twinkle = 0.5 + 0.5 * math.sin(t * d.speed + d.phase)
                entry.part.Transparency = 0.12 + (1 - twinkle) * 0.80
                entry.part.CFrame = CFrame.new(d.nx * halfW, d.ny * halfH, BORDER_Z + 0.35)
            end
        end

        local function updateTheme(isLight)
            local frontCol = isLight and Color3.fromRGB(218, 236, 254) or Color3.fromRGB(246, 250, 255)
            local backCol = isLight and Color3.fromRGB(154, 194, 236) or Color3.fromRGB(186, 214, 244)
            local iceCol = isLight and Color3.fromRGB(118, 184, 246) or Color3.fromRGB(196, 232, 255)
            local spCol = isLight and Color3.fromRGB(98, 174, 246) or Color3.fromRGB(255, 255, 255)

            for _, p in ipairs(frontSnowParts) do p.Color = frontCol end
            for _, p in ipairs(backSnowParts) do p.Color = backCol end
            for _, p in ipairs(icicleParts) do p.Color = iceCol end
            for _, entry in ipairs(sparkleEntries) do entry.part.Color = spCol end
        end

        return {
            Layout = layout,
            UpdateSparkles = updateSparkles,
            UpdateTheme = updateTheme,
            ResetCache = function() lastAspect = -1 end,
        }
    end)()

    local snowBankEnabled = false
    local snowfallEnabled = false
    local snowmanEnabled = false
    local snowBorderEnabled = false
    local renderConn = nil
    local elapsed = 0
    local lastBankAspect = -1

    local function getHalfBoundsAtZ(zVal, aspect)
        local halfH = (CAM_Z - zVal) * TAN_HALF_FOV
        local halfW = halfH * aspect
        return halfW, halfH
    end

    local function layoutSnowBank(aspect)
        if math.abs(aspect - lastBankAspect) < 0.002 then
            return
        end
        lastBankAspect = aspect

        for _, entry in ipairs(backDriftParts) do
            local def = entry.def
            local halfW, halfH = getHalfBoundsAtZ(def.z, aspect)
            local moundW = math.max(halfW * 2 * def.widthFrac, 3.2)
            entry.part.Size = Vector3.new(moundW, def.height, def.depth)
            entry.part.CFrame = CFrame.new(def.normX * halfW, -halfH + def.yLift, def.z)
        end

        for _, entry in ipairs(frontDriftParts) do
            local def = entry.def
            local halfW, halfH = getHalfBoundsAtZ(def.z, aspect)
            local moundW = math.max(halfW * 2 * def.widthFrac, 2.8)
            entry.part.Size = Vector3.new(moundW, def.height, def.depth)
            entry.part.CFrame = CFrame.new(def.normX * halfW, -halfH + def.yLift, def.z)
        end
    end

    local function updateScene(dt)
        if not UI.MainFrame.Visible then
            return
        end
        if not (snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled) then
            return
        end

        elapsed = elapsed + math.min(dt, 0.05)
        local absSize = UI.MainFrame.AbsoluteSize
        local aspect = (absSize.Y > 1) and (absSize.X / absSize.Y) or (DEFAULT_WIDTH / DEFAULT_HEIGHT)

        if snowBankEnabled then
            layoutSnowBank(aspect)
            local spHalfW, spHalfH = getHalfBoundsAtZ(3.15, aspect)
            for _, entry in ipairs(bankSparkles) do
                local def = entry.def
                local twinkle = 0.5 + 0.5 * math.sin(elapsed * def.speed + def.phase)
                entry.part.Transparency = 0.15 + (1 - twinkle) * 0.78
                entry.part.CFrame = CFrame.new(def.normX * spHalfW, -spHalfH + def.yOff, 3.15)
            end
        end

        if snowmanEnabled then
            local smHalfW, smHalfH = getHalfBoundsAtZ(SNOWMAN_Z, aspect)
            local anchorX = smHalfW - (2.05 * S)
            local anchorY = -smHalfH + ((snowBankEnabled and 0.92 or 0.62) * S)
            local rootCF = CFrame.new(anchorX, anchorY, SNOWMAN_Z) * CFrame.Angles(0, math.rad(-22), 0)

            local bounceY = math.abs(math.sin(elapsed * 2.45)) * (0.14 * S)
            local bodySway = math.sin(elapsed * 1.65) * math.rad(6.5)
            local bodyYaw = math.sin(elapsed * 0.95) * math.rad(11)

            snowMound.CFrame = rootCF * CFrame.new(0, -0.18 * S, 0.08 * S)

            local lowerCF = rootCF * CFrame.new(0, (0.72 * S) + bounceY * 0.65, 0) * CFrame.Angles(0, bodyYaw * 0.5, bodySway * 0.45)
            lowerBody.CFrame = lowerCF

            local midCF = lowerCF * CFrame.new(0, (1.14 * S) + bounceY * 0.35, 0) * CFrame.Angles(math.sin(elapsed * 2.45) * math.rad(2.5), bodyYaw * 0.65, bodySway * 0.75)
            midBody.CFrame = midCF

            for _, b in ipairs(buttons) do
                b.part.CFrame = midCF * b.offset
            end

            local neckCF = midCF * CFrame.new(0, 0.66 * S, 0)
            scarfCollar.CFrame = neckCF * CFrame.Angles(0, 0, math.rad(90))
            local scarfFlutter = math.sin(elapsed * 3.4) * math.rad(15)
            local tailPivot = neckCF * CFrame.new(-0.34 * S, -0.08 * S, 0.48 * S) * CFrame.Angles(math.rad(-10), math.rad(18), math.rad(-14) + scarfFlutter)
            scarfTailTop.CFrame = tailPivot * CFrame.new(0, -0.22 * S, 0)
            scarfTailTip.CFrame = tailPivot * CFrame.new(0, -0.46 * S, 0)

            local headCF = neckCF * CFrame.new(0, 0.48 * S, 0) * CFrame.Angles(
                math.sin(elapsed * 2.1) * math.rad(6),
                math.sin(elapsed * 1.15) * math.rad(15),
                -bodySway * 0.45 + math.sin(elapsed * 1.65 + 0.6) * math.rad(5)
            )
            headBall.CFrame = headCF

            for _, f in ipairs(faceParts) do
                f.part.CFrame = headCF * f.offset
            end
            for _, h in ipairs(hatParts) do
                h.part.CFrame = headCF * h.offset
            end

            local leftWave = math.sin(elapsed * 2.45 + math.pi) * math.rad(12)
            local leftShoulder = midCF * CFrame.new(-0.68 * S, 0.20 * S, 0.05 * S) * CFrame.Angles(0, math.rad(10), math.rad(24) + leftWave)
            leftArmMain.CFrame = leftShoulder * CFrame.new(-0.54 * S, 0, 0)
            leftTwigA.CFrame = leftShoulder * CFrame.new(-1.02 * S, 0.11 * S, 0) * CFrame.Angles(0, 0, math.rad(-32))
            leftTwigB.CFrame = leftShoulder * CFrame.new(-0.96 * S, -0.10 * S, 0.04 * S) * CFrame.Angles(0, 0, math.rad(28))

            local rightWave = math.sin(elapsed * 4.4) * math.rad(26)
            local rightShoulder = midCF * CFrame.new(0.68 * S, 0.24 * S, 0.08 * S) * CFrame.Angles(math.rad(-10), math.rad(-12), math.rad(34) + rightWave)
            rightArmMain.CFrame = rightShoulder * CFrame.new(0.56 * S, 0, 0)
            rightTwigA.CFrame = rightShoulder * CFrame.new(1.06 * S, 0.11 * S, 0) * CFrame.Angles(0, 0, math.rad(34))
            rightTwigB.CFrame = rightShoulder * CFrame.new(1.00 * S, -0.10 * S, 0.04 * S) * CFrame.Angles(0, 0, math.rad(-26))
        end

        if snowfallEnabled then
            for _, cf in ipairs(crystalFlakes) do
                cf.normY = cf.normY - cf.fallSpeed * dt
                cf.normX = cf.normX + cf.driftSpeed * dt

                if cf.normY < -1.06 then
                    cf.normY = 1.18
                    cf.normX = rng:NextNumber(-1.05, 1.05)
                end
                if cf.normX > 1.14 then
                    cf.normX = -1.14
                elseif cf.normX < -1.14 then
                    cf.normX = 1.14
                end

                cf.rotX = cf.rotX + cf.rotSpeedX * dt
                cf.rotY = cf.rotY + cf.rotSpeedY * dt
                cf.rotZ = cf.rotZ + cf.rotSpeedZ * dt

                local halfW, halfH = getHalfBoundsAtZ(cf.z, aspect)
                local xPos = (cf.normX + math.sin(elapsed * cf.swayFreq + cf.phase) * cf.swayAmp) * halfW
                local yPos = cf.normY * halfH
                local centerCF = CFrame.new(xPos, yPos, cf.z) * CFrame.Angles(cf.rotX, cf.rotY, cf.rotZ)

                for _, sub in ipairs(cf.parts) do
                    sub.part.CFrame = centerCF * sub.offset
                end
            end

            for _, pf in ipairs(powderFlakes) do
                pf.normY = pf.normY - pf.fallSpeed * dt
                pf.normX = pf.normX + pf.driftSpeed * dt

                if pf.normY < -1.06 then
                    pf.normY = 1.18
                    pf.normX = rng:NextNumber(-1.08, 1.08)
                end
                if pf.normX > 1.14 then
                    pf.normX = -1.14
                elseif pf.normX < -1.14 then
                    pf.normX = 1.14
                end

                local halfW, halfH = getHalfBoundsAtZ(pf.z, aspect)
                local xPos = (pf.normX + math.sin(elapsed * pf.swayFreq + pf.phase) * pf.swayAmp) * halfW
                local yPos = pf.normY * halfH
                pf.part.CFrame = CFrame.new(xPos, yPos, pf.z)
            end
        end

        if snowBorderEnabled then
            snowBorder.Layout(aspect, false)
            snowBorder.UpdateSparkles(elapsed, aspect)
        end
    end

    local function syncRenderLoop()
        local anyActive = snowBankEnabled or snowfallEnabled or snowmanEnabled or snowBorderEnabled
        if anyActive then
            updateScene(0)
            if not renderConn then
                renderConn = TrackConnection(RunService.RenderStepped:Connect(updateScene))
            end
        else
            if renderConn then
                pcall(function()
                    renderConn:Disconnect()
                end)
                renderConn = nil
            end
        end
    end

    local function updateTheme(themeName)
        local isLight = (THEME.IsLight == true) or (themeName == "White")
        local ambientCol = isLight and Color3.fromRGB(142, 178, 216) or Color3.fromRGB(190, 212, 238)
        local lightCol = isLight and Color3.fromRGB(240, 248, 255) or Color3.fromRGB(255, 255, 255)

        for _, vp in ipairs(allViewports) do
            vp.Ambient = ambientCol
            vp.LightColor = lightCol
        end

        if isLight then
            for _, sp in ipairs(snowParts) do
                sp.Color = Color3.fromRGB(230, 242, 254)
            end
            for _, entry in ipairs(backDriftParts) do
                entry.part.Color = Color3.fromRGB(178, 206, 236)
            end
            for _, entry in ipairs(frontDriftParts) do
                entry.part.Color = Color3.fromRGB(220, 236, 252)
            end
            for _, entry in ipairs(bankSparkles) do
                entry.part.Color = Color3.fromRGB(130, 192, 248)
            end
            for _, cf in ipairs(crystalFlakes) do
                local col = flakeColorsLight[cf.colorIndex]
                for _, sub in ipairs(cf.parts) do
                    sub.part.Color = col
                    sub.part.Material = Enum.Material.SmoothPlastic
                end
            end
            for _, pf in ipairs(powderFlakes) do
                pf.part.Color = flakeColorsLight[pf.colorIndex]
            end
        else
            for _, sp in ipairs(snowParts) do
                sp.Color = Color3.fromRGB(244, 248, 255)
            end
            for _, entry in ipairs(backDriftParts) do
                entry.part.Color = Color3.fromRGB(190, 214, 240)
            end
            for _, entry in ipairs(frontDriftParts) do
                entry.part.Color = Color3.fromRGB(242, 248, 255)
            end
            for _, entry in ipairs(bankSparkles) do
                entry.part.Color = Color3.fromRGB(255, 255, 255)
            end
            for _, cf in ipairs(crystalFlakes) do
                local col = flakeColorsDark[cf.colorIndex]
                for _, sub in ipairs(cf.parts) do
                    sub.part.Color = col
                    sub.part.Material = sub.isCore and Enum.Material.Neon or Enum.Material.SmoothPlastic
                end
            end
            for _, pf in ipairs(powderFlakes) do
                pf.part.Color = flakeColorsDark[pf.colorIndex]
            end
        end

        snowBorder.UpdateTheme(isLight)
    end

    local function setSnowBankEnabled(enabled, silent)
        snowBankEnabled = (enabled == true)
        snowBankViewport.Visible = snowBankEnabled
        if snowBankEnabled then
            lastBankAspect = -1
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snow Bank enabled behind GUI.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snow Bank disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowfallEnabled(enabled, silent)
        snowfallEnabled = (enabled == true)
        snowflakesViewport.Visible = snowfallEnabled
        if snowfallEnabled then
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Falling Snow enabled.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Falling Snow disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowmanEnabled(enabled, silent)
        snowmanEnabled = (enabled == true)
        snowmanViewport.Visible = snowmanEnabled
        if snowmanEnabled then
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snowman enabled.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snowman disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    local function setSnowBorderEnabled(enabled, silent)
        snowBorderEnabled = (enabled == true)
        snowBorderViewport.Visible = snowBorderEnabled
        if snowBorderEnabled then
            snowBorder.ResetCache()
            updateTheme(currentThemeName)
            if not silent then
                ShowNotification("3D Snow Border enabled around GUI edges.", "Settings", THEME.Success)
            end
        elseif not silent then
            ShowNotification("3D Snow Border disabled.", "Settings", THEME.TextSecondary)
        end
        syncRenderLoop()
        if not silent and SaveSettings then
            SaveSettings()
        end
    end

    updateTheme(currentThemeName)

    return {
        SnowBankViewport = snowBankViewport,
        SnowmanViewport = snowmanViewport,
        SnowflakesViewport = snowflakesViewport,
        SnowBorderViewport = snowBorderViewport,
        SetSnowBankEnabled = setSnowBankEnabled,
        SetSnowfallEnabled = setSnowfallEnabled,
        SetSnowmanEnabled = setSnowmanEnabled,
        SetSnowBorderEnabled = setSnowBorderEnabled,
        UpdateTheme = updateTheme,
        GetState = function()
            return {
                SnowBank = snowBankEnabled == true,
                FallingSnow = snowfallEnabled == true,
                Snowman = snowmanEnabled == true,
                SnowBorder = snowBorderEnabled == true,
            }
        end,
    }
end)()
