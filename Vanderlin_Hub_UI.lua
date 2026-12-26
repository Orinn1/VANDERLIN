--[[
    VANDERLIN 7789GANG - Hub UI Template (Standalone, separate from Vanderlin_Loader.lua)
    Theme   : Obsidian / Crimson Metallic (matches Vanderlin 7789GANG Loader)
    Mobile  : 100% PC / Android / iOS / Emulator compatible
    Logo    : rbxassetid://140112582615696
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StatsService = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local function getEnv()
    if type(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    return _G
end
local G = getEnv()

local CONFIG = {
    Brand = "VANDERLIN",
    SubBrand = "7789GANG  ·  PRIVATE",
    Version = "1.0.0",
    LogoAsset = "rbxassetid://140112582615696",
    LogoThumb = "rbxthumb://type=Asset&id=140112582615696&w=420&h=420",
    MainGuiName = "VanderlinMainGui",
    ToggleGuiName = "VanderlinToggleGui",
    ToggleKey = Enum.KeyCode.RightShift,
}

-- Reliable mobile detection (works on Android, iOS, and Android emulators)
local IS_MOBILE = (function()
    local ok, plat = pcall(function() return UserInputService:GetPlatform() end)
    if ok and (plat == Enum.Platform.Android or plat == Enum.Platform.IOS) then
        return true
    end
    return UserInputService.TouchEnabled and (not UserInputService.KeyboardEnabled or not UserInputService.MouseEnabled)
end)()

-- Palette (Obsidian / Crimson Metallic)
local Theme = {
    WindowBg      = Color3.fromRGB(11, 10, 12),
    WindowBgHi    = Color3.fromRGB(20, 14, 17),
    SidebarBg     = Color3.fromRGB(14, 13, 16),
    TopbarBg      = Color3.fromRGB(13, 12, 15),
    CardBg        = Color3.fromRGB(19, 17, 21),
    CardHover     = Color3.fromRGB(26, 22, 28),
    InputBg       = Color3.fromRGB(13, 12, 15),
    NavActive     = Color3.fromRGB(36, 15, 20),
    Border        = Color3.fromRGB(54, 46, 54),
    CardBorder    = Color3.fromRGB(42, 36, 44),
    Divider       = Color3.fromRGB(96, 26, 32),
    Accent        = Color3.fromRGB(190, 22, 30),
    AccentBright  = Color3.fromRGB(238, 46, 54),
    AccentDark    = Color3.fromRGB(108, 10, 16),
    TextPrimary   = Color3.fromRGB(244, 242, 246),
    TextSecondary = Color3.fromRGB(186, 182, 192),
    TextMuted     = Color3.fromRGB(124, 118, 130),
    StatusGreen   = Color3.fromRGB(68, 228, 106),
    Danger        = Color3.fromRGB(239, 68, 68),
}

local function pickFont(name, fallback)
    local ok, f = pcall(function() return Enum.Font[name] end)
    return (ok and f) or fallback
end
local FONT_BLACK = pickFont("GothamBlack", Enum.Font.SourceSansBold)
local FONT_BOLD  = pickFont("GothamBold", Enum.Font.SourceSansBold)
local FONT_MED   = pickFont("GothamMedium", Enum.Font.SourceSansSemibold)
local FONT_REG   = pickFont("Gotham", Enum.Font.SourceSans)

-- Lifecycle & cleanup
local RUN_ID = (tonumber(G.VANDERLIN_HUB_RUN_ID) or 0) + 1
G.VANDERLIN_HUB_RUN_ID = RUN_ID

local uiParent = nil
pcall(function()
    if type(gethui) == "function" then uiParent = gethui() end
end)
if not uiParent then
    pcall(function() uiParent = game:GetService("CoreGui") end)
end
if not uiParent then
    uiParent = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

for _, oldName in ipairs({ CONFIG.MainGuiName, CONFIG.ToggleGuiName }) do
    local ex = uiParent and uiParent:FindFirstChild(oldName)
    if ex then pcall(function() ex:Destroy() end) end
end

local conns = {}
local destroyed = false
local function alive()
    return (not destroyed) and (G.VANDERLIN_HUB_RUN_ID == RUN_ID)
end
local function track(c)
    conns[#conns + 1] = c
    return c
end
local function disconnectAll()
    for i = #conns, 1, -1 do
        pcall(function() conns[i]:Disconnect() end)
        conns[i] = nil
    end
end

local function safeIdentity()
    if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
end

local function create(cls, props)
    local inst = Instance.new(cls)
    for k, v in pairs(props) do
        if k ~= "Parent" then inst[k] = v end
    end
    if props.Parent then inst.Parent = props.Parent end
    return inst
end

local function corner(inst, px)
    return create("UICorner", { CornerRadius = UDim.new(0, px or 8), Parent = inst })
end

local function stroke(inst, color, thick, trans)
    return create("UIStroke", {
        Color = color or Theme.Border,
        Thickness = thick or 1,
        Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = inst,
    })
end

-- Smooth tween helper (instant property apply on mobile for zero-lag)
local function tw(inst, dur, props, style, dir)
    if not inst or not inst.Parent then return end
    if IS_MOBILE then
        pcall(function()
            for k, v in pairs(props) do inst[k] = v end
        end)
        return
    end
    pcall(function()
        TweenService:Create(
            inst,
            TweenInfo.new(dur or 0.18, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out),
            props
        ):Play()
    end)
end

local function loadLogoInto(imgLabel, fallbackLbl)
    local uris = { CONFIG.LogoThumb, CONFIG.LogoAsset }
    local function tryIdx(i)
        if not alive() or not imgLabel.Parent then return end
        local uri = uris[i]
        if not uri then
            imgLabel.Visible = false
            if fallbackLbl then fallbackLbl.Visible = true end
            return
        end
        imgLabel.Image = uri
        local ok = pcall(function()
            game:GetService("ContentProvider"):PreloadAsync({ imgLabel }, function(_, st)
                if not alive() or not imgLabel.Parent then return end
                if st == Enum.AssetFetchStatus.Success then
                    imgLabel.Visible = true
                    if fallbackLbl then fallbackLbl.Visible = false end
                else
                    tryIdx(i + 1)
                end
            end)
        end)
        if not ok then tryIdx(i + 1) end
    end
    tryIdx(1)
end

--=====================================================================
-- WINDOW BUILDER
--=====================================================================
local VanderlinUI = { IsMobile = IS_MOBILE, Theme = Theme }

function VanderlinUI:CreateWindow(opts)
    opts = opts or {}
    local hubTitle = opts.Title or CONFIG.Brand
    local hubSub   = opts.Subtitle or CONFIG.SubBrand
    local mapName  = opts.MapName or "Universal"
    if not opts.MapName then
        pcall(function()
            local info = MarketplaceService:GetProductInfo(game.PlaceId)
            if info and type(info.Name) == "string" and #info.Name > 0 then
                mapName = info.Name
            end
        end)
    end

    local winW = IS_MOBILE and 580 or 760
    local winH = IS_MOBILE and 360 or 480
    local sideW = IS_MOBILE and 144 or 184

    local mainGui = create("ScreenGui", {
        Name = CONFIG.MainGuiName,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = uiParent,
    })

    local toggleGui = create("ScreenGui", {
        Name = CONFIG.ToggleGuiName,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 105,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = true,
        Parent = uiParent,
    })

    -- Main Window Shell
    local shell = create("Frame", {
        Name = "WindowShell",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(winW, winH),
        BackgroundColor3 = Theme.WindowBg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = mainGui,
    })
    corner(shell, 14)
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.WindowBgHi),
            ColorSequenceKeypoint.new(0.45, Theme.WindowBg),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 10, 12)),
        }),
        Rotation = 130,
        Parent = shell,
    })

    -- Top-most border overlay so the rounded metallic-crimson stroke always sits cleanly on top
    local borderOverlay = create("Frame", {
        Name = "BorderOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = shell,
    })
    corner(borderOverlay, 14)
    local shellStroke = stroke(borderOverlay, Color3.fromRGB(255, 255, 255), 1.5, 0.08)
    local shellStrokeGrad = create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(122, 116, 128)),
            ColorSequenceKeypoint.new(0.32, Color3.fromRGB(54, 34, 40)),
            ColorSequenceKeypoint.new(0.68, Color3.fromRGB(192, 26, 36)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 56, 64)),
        }),
        Rotation = 90,
        Parent = shellStroke,
    })

    local winScale = create("UIScale", { Scale = 1, Parent = shell })
    local function fitWindow()
        if not alive() then return end
        local ok, abs = pcall(function() return mainGui.AbsoluteSize end)
        if not ok or not abs or abs.X <= 0 or abs.Y <= 0 then return end
        local pad = IS_MOBILE and 14 or 32
        local s = math.min((abs.X - pad * 2) / winW, (abs.Y - pad * 2) / winH, 1.0)
        if s < 0.45 then s = 0.45 end
        winScale.Scale = s
    end
    fitWindow()
    track(mainGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWindow))

    --=================================================================
    -- SIDEBAR (rounded left corners matching shell's 14px radius)
    --=================================================================
    local sidebar = create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, sideW, 1, 0),
        BackgroundColor3 = Theme.SidebarBg,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = shell,
    })
    corner(sidebar, 14)
    -- Square-off right edge of sidebar so it meets Topbar/ContentArea cleanly
    create("Frame", {
        Size = UDim2.new(0, 14, 1, 0),
        Position = UDim2.new(1, -14, 0, 0),
        BackgroundColor3 = Theme.SidebarBg,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = sidebar,
    })
    -- Right vertical divider
    create("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BackgroundColor3 = Theme.CardBorder,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = sidebar,
    })

    -- Brand header in sidebar
    local brandBox = create("Frame", {
        Name = "BrandBox",
        Size = UDim2.new(1, 0, 0, 68),
        BackgroundTransparency = 1,
        ZIndex = 4,
        Parent = sidebar,
    })
    local brandLogo = create("ImageLabel", {
        Name = "BrandLogo",
        Size = UDim2.fromOffset(44, 44),
        Position = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ZIndex = 5,
        Parent = brandBox,
    })
    local brandFallback = create("TextLabel", {
        Text = "V",
        Font = FONT_BLACK,
        TextSize = 22,
        TextColor3 = Theme.AccentBright,
        BackgroundColor3 = Theme.NavActive,
        Size = UDim2.fromOffset(40, 40),
        Position = UDim2.fromOffset(14, 14),
        ZIndex = 5,
        Parent = brandBox,
    })
    corner(brandFallback, 8)
    stroke(brandFallback, Theme.Accent, 1, 0.35)
    loadLogoInto(brandLogo, brandFallback)

    create("TextLabel", {
        Text = hubTitle,
        Font = FONT_BLACK,
        TextSize = IS_MOBILE and 13 or 15,
        TextColor3 = Theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(62, 15),
        Size = UDim2.new(1, -70, 0, 20),
        ZIndex = 5,
        Parent = brandBox,
    })
    create("TextLabel", {
        Text = hubSub,
        Font = FONT_BOLD,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(224, 96, 106),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(62, 36),
        Size = UDim2.new(1, -70, 0, 14),
        ZIndex = 5,
        Parent = brandBox,
    })
    create("Frame", {
        Size = UDim2.new(1, -24, 0, 1),
        Position = UDim2.new(0, 12, 1, -1),
        BackgroundColor3 = Theme.Divider,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = brandBox,
    })

    -- Sidebar Navigation List
    local navScroll = create("ScrollingFrame", {
        Name = "NavScroll",
        Position = UDim2.fromOffset(0, 76),
        Size = UDim2.new(1, -1, 1, -138),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 4,
        Parent = sidebar,
    })
    create("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 8),
        Parent = navScroll,
    })
    create("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = navScroll,
    })

    -- Bottom Player Mini-Card in Sidebar
    local userCard = create("Frame", {
        Name = "UserCard",
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 10, 1, -10),
        Size = UDim2.new(1, -21, 0, 46),
        BackgroundColor3 = Theme.CardBg,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = sidebar,
    })
    corner(userCard, 9)
    stroke(userCard, Theme.CardBorder, 1, 0.15)

    local avatarImg = create("ImageLabel", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.fromOffset(8, 8),
        BackgroundColor3 = Theme.InputBg,
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = userCard,
    })
    corner(avatarImg, 999)
    stroke(avatarImg, Theme.Accent, 1, 0.35)
    local realAvatar = ""
    pcall(function()
        if LocalPlayer then
            realAvatar = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100"
            avatarImg.Image = realAvatar
        end
    end)

    local realDisplayName = LocalPlayer and LocalPlayer.DisplayName or "Member"
    local realHandle = "@" .. (LocalPlayer and LocalPlayer.Name or "user")

    local userDisplayLbl = create("TextLabel", {
        Text = realDisplayName,
        Font = FONT_BOLD,
        TextSize = 12,
        TextColor3 = Theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(44, 8),
        Size = UDim2.new(1, -50, 0, 15),
        ZIndex = 5,
        Parent = userCard,
    })
    local onlineDot = create("Frame", {
        Size = UDim2.fromOffset(6, 6),
        Position = UDim2.fromOffset(45, 29),
        BackgroundColor3 = Theme.StatusGreen,
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = userCard,
    })
    corner(onlineDot, 999)
    local userHandleLbl = create("TextLabel", {
        Text = realHandle,
        Font = FONT_REG,
        TextSize = 10,
        TextColor3 = Theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(55, 25),
        Size = UDim2.new(1, -61, 0, 14),
        ZIndex = 5,
        Parent = userCard,
    })

    --=================================================================
    -- TOPBAR (rounded top-right corner matching shell's 14px radius)
    --=================================================================
    local topbar = create("Frame", {
        Name = "Topbar",
        Position = UDim2.fromOffset(sideW, 0),
        Size = UDim2.new(1, -sideW, 0, 52),
        BackgroundColor3 = Theme.TopbarBg,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 3,
        Parent = shell,
    })
    corner(topbar, 14)
    -- Square-off left and bottom edges of topbar while keeping top-right 14px radius
    create("Frame", {
        Size = UDim2.new(0, 14, 1, 0),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = Theme.TopbarBg,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = topbar,
    })
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 1, -14),
        BackgroundColor3 = Theme.TopbarBg,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = topbar,
    })
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = Theme.CardBorder,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = topbar,
    })

    local pageTitleLbl = create("TextLabel", {
        Text = "Dashboard",
        Font = FONT_BOLD,
        TextSize = IS_MOBILE and 15 or 17,
        TextColor3 = Theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(18, 0),
        Size = UDim2.new(0.45, -18, 1, 0),
        ZIndex = 4,
        Parent = topbar,
    })

    -- Compact Search Input
    local searchWrap = create("Frame", {
        Name = "SearchWrap",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -86, 0.5, 0),
        Size = UDim2.fromOffset(IS_MOBILE and 140 or 190, 30),
        BackgroundColor3 = Theme.InputBg,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = topbar,
    })
    corner(searchWrap, 7)
    local searchStroke = stroke(searchWrap, Theme.CardBorder, 1, 0.1)

    local searchBox = create("TextBox", {
        Text = "",
        PlaceholderText = "Search...",
        PlaceholderColor3 = Theme.TextMuted,
        Font = FONT_REG,
        TextSize = 12,
        TextColor3 = Theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -18, 1, 0),
        ZIndex = 5,
        Parent = searchWrap,
    })
    track(searchBox.Focused:Connect(function()
        searchStroke.Color = Theme.AccentBright
    end))
    track(searchBox.FocusLost:Connect(function()
        searchStroke.Color = Theme.CardBorder
    end))

    -- Minimize & Close buttons
    local minBtn = create("TextButton", {
        Text = "–",
        Font = FONT_BOLD,
        TextSize = 18,
        TextColor3 = Theme.TextSecondary,
        BackgroundColor3 = Theme.CardBg,
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -46, 0.5, 0),
        Size = UDim2.fromOffset(30, 28),
        ZIndex = 5,
        Parent = topbar,
    })
    corner(minBtn, 6)
    stroke(minBtn, Theme.CardBorder, 1, 0.1)

    local closeBtn = create("TextButton", {
        Text = "×",
        Font = FONT_BOLD,
        TextSize = 19,
        TextColor3 = Color3.fromRGB(248, 88, 94),
        BackgroundColor3 = Color3.fromRGB(34, 14, 17),
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(30, 28),
        ZIndex = 5,
        Parent = topbar,
    })
    corner(closeBtn, 6)
    stroke(closeBtn, Color3.fromRGB(178, 38, 46), 1, 0.15)

    -- Window dragging (Mouse + Touch on topbar & brandBox)
    local function bindDrag(handle, target)
        local dragging, dragStart, startPos = false, nil, nil
        track(handle.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = inp.Position
                startPos = target.Position
            end
        end))
        track(UserInputService.InputChanged:Connect(function(inp)
            if not dragging then return end
            if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
                local d = inp.Position - dragStart
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        track(UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
    end
    bindDrag(topbar, shell)
    bindDrag(brandBox, shell)

    --=================================================================
    -- FLOATING TOGGLE PILL (PC & Mobile)
    --=================================================================
    local pill = create("TextButton", {
        Name = "VanderlinTogglePill",
        Text = "",
        AutoButtonColor = false,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 12 or 14),
        Size = UDim2.fromOffset(IS_MOBILE and 46 or 44, IS_MOBILE and 46 or 44),
        BackgroundColor3 = Theme.WindowBg,
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = toggleGui,
    })
    corner(pill, 12)
    stroke(pill, Theme.AccentBright, 1.4, 0.15)
    local pillImg = create("ImageLabel", {
        Size = UDim2.fromOffset(32, 32),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ZIndex = 11,
        Parent = pill,
    })
    local pillFallback = create("TextLabel", {
        Text = "V",
        Font = FONT_BLACK,
        TextSize = 20,
        TextColor3 = Theme.AccentBright,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 11,
        Parent = pill,
    })
    loadLogoInto(pillImg, pillFallback)

    local uiVisible = true
    local targetWinScale = 1
    local function getTargetScale()
        local ok, abs = pcall(function() return mainGui.AbsoluteSize end)
        if not ok or not abs or abs.X <= 0 or abs.Y <= 0 then return 1 end
        local pad = IS_MOBILE and 14 or 32
        local s = math.min((abs.X - pad * 2) / winW, (abs.Y - pad * 2) / winH, 1.0)
        return math.max(0.45, s)
    end
    local function setVisible(v)
        local want = (v == true)
        if want == uiVisible and mainGui.Enabled == want then return end
        uiVisible = want
        targetWinScale = getTargetScale()
        if want then
            mainGui.Enabled = true
            if not IS_MOBILE then
                winScale.Scale = targetWinScale * 0.90
                tw(winScale, 0.24, { Scale = targetWinScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            else
                winScale.Scale = targetWinScale
            end
        else
            if not IS_MOBILE then
                tw(winScale, 0.15, { Scale = targetWinScale * 0.90 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
                task.delay(0.15, function()
                    if alive() and not uiVisible then mainGui.Enabled = false end
                end)
            else
                mainGui.Enabled = false
            end
        end
    end

    -- Pop-in entrance when Hub first opens
    if not IS_MOBILE then
        local initScale = getTargetScale()
        winScale.Scale = initScale * 0.86
        shell.Position = UDim2.new(0.5, 0, 0.5, 22)
        tw(winScale, 0.32, { Scale = initScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tw(shell, 0.30, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    end

    -- Pill drag vs tap
    do
        local dragging, moved, dragStart, startPos = false, false, nil, nil
        track(pill.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging, moved = true, false
                dragStart = inp.Position
                startPos = pill.Position
            end
        end))
        track(UserInputService.InputChanged:Connect(function(inp)
            if not dragging then return end
            if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
                local d = inp.Position - dragStart
                if math.abs(d.X) > 5 or math.abs(d.Y) > 5 then moved = true end
                pill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end))
        track(UserInputService.InputEnded:Connect(function(inp)
            if not dragging then return end
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                if not moved then setVisible(not uiVisible) end
            end
        end))
    end

    track(minBtn.Activated:Connect(function() setVisible(false) end))
    track(UserInputService.InputBegan:Connect(function(inp, gp)
        if gp then return end
        if inp.KeyCode == CONFIG.ToggleKey then setVisible(not uiVisible) end
    end))

    --=================================================================
    -- CONTENT AREA + NOTIFICATIONS
    --=================================================================
    local contentArea = create("Frame", {
        Name = "ContentArea",
        Position = UDim2.fromOffset(sideW, 52),
        Size = UDim2.new(1, -sideW, 1, -52),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 2,
        Parent = shell,
    })

    local notifHolder = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 16),
        Size = UDim2.fromOffset(276, 300),
        BackgroundTransparency = 1,
        ZIndex = 30,
        Parent = toggleGui,
    })
    create("UIListLayout", {
        Padding = UDim.new(0, 8),
        VerticalAlignment = Enum.VerticalAlignment.Top,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Parent = notifHolder,
    })

    local Window = {
        MainGui = mainGui,
        ToggleGui = toggleGui,
        Options = {},
        _pages = {},
        _activePage = nil,
    }

    function Window:Destroy()
        if destroyed then return end
        destroyed = true
        pcall(function()
            if LocalPlayer and LocalPlayer.Character then
                local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer end
            end
        end)
        disconnectAll()
        pcall(function() mainGui:Destroy() end)
        pcall(function() toggleGui:Destroy() end)
        if G.VANDERLIN_HUB_RUN_ID == RUN_ID then
            G.VANDERLIN_HUB_RUN_ID = nil
            G.VANDERLIN_WIN = nil
        end
    end
    track(closeBtn.Activated:Connect(function() Window:Destroy() end))

    function Window:Notify(nOpts)
        nOpts = nOpts or {}
        safeIdentity()
        pcall(function()
            local dur = tonumber(nOpts.Duration) or 3
            local accentCol = (nOpts.Type == "success" and Theme.StatusGreen)
                or ((nOpts.Type == "danger" or nOpts.Type == "error") and Theme.Danger)
                or (nOpts.Type == "warn" and Color3.fromRGB(245, 178, 62))
                or Theme.AccentBright

            local slot = create("Frame", {
                Size = UDim2.new(1, 0, 0, 56),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 31,
                Parent = notifHolder,
            })

            local card = create("Frame", {
                Size = UDim2.fromScale(1, 1),
                Position = IS_MOBILE and UDim2.new(0, 0, 0, 0) or UDim2.new(0, 48, 0, 0),
                BackgroundColor3 = Color3.fromRGB(13, 12, 15),
                BackgroundTransparency = IS_MOBILE and 0.04 or 1,
                BorderSizePixel = 0,
                ClipsDescendants = true,
                ZIndex = 31,
                Parent = slot,
            })
            corner(card, 10)
            local cardStroke = stroke(card, Color3.fromRGB(54, 42, 48), 1, IS_MOBILE and 0.2 or 1)
            create("UIGradient", {
                Rotation = 18,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 13, 18)),
                    ColorSequenceKeypoint.new(0.45, Color3.fromRGB(15, 13, 17)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(11, 10, 13)),
                }),
                Parent = card,
            })

            -- Subtle emblem badge on the left
            local badge = create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, -1),
                Size = UDim2.fromOffset(30, 30),
                BackgroundColor3 = Color3.fromRGB(20, 17, 22),
                BorderSizePixel = 0,
                ZIndex = 32,
                Parent = card,
            })
            corner(badge, 8)
            stroke(badge, Color3.fromRGB(56, 44, 52), 1, 0.35)

            local badgeImg = create("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(22, 22),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Visible = false,
                ZIndex = 33,
                Parent = badge,
            })
            local badgeFb = create("TextLabel", {
                Text = "V",
                Font = FONT_BLACK,
                TextSize = 13,
                TextColor3 = accentCol,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 33,
                Parent = badge,
            })
            loadLogoInto(badgeImg, badgeFb)

            local statusDot = create("Frame", {
                AnchorPoint = Vector2.new(1, 1),
                Position = UDim2.new(1, 2, 1, 2),
                Size = UDim2.fromOffset(7, 7),
                BackgroundColor3 = accentCol,
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = badge,
            })
            corner(statusDot, 999)
            stroke(statusDot, Color3.fromRGB(13, 12, 15), 1.5, 0)

            -- Text block
            local titleLbl = create("TextLabel", {
                Text = tostring(nOpts.Title or hubTitle),
                Font = FONT_BOLD,
                TextSize = 12,
                TextColor3 = Theme.TextPrimary,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(48, 10),
                Size = UDim2.new(1, -58, 0, 15),
                ZIndex = 33,
                Parent = card,
            })
            local bodyLbl = create("TextLabel", {
                Text = tostring(nOpts.Text or nOpts.Content or ""),
                Font = FONT_REG,
                TextSize = 11,
                TextColor3 = Theme.TextSecondary,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(48, 27),
                Size = UDim2.new(1, -58, 0, 15),
                ZIndex = 33,
                Parent = card,
            })

            -- Thin bottom drain line
            local barBg = create("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, 0, 1, 0),
                Size = UDim2.new(1, 0, 0, 2),
                BackgroundColor3 = Color3.fromRGB(28, 24, 30),
                BorderSizePixel = 0,
                ZIndex = 33,
                Parent = card,
            })
            local barFill = create("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = accentCol,
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
                ZIndex = 34,
                Parent = barBg,
            })

            if not IS_MOBILE then
                tw(card, 0.28, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.04 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                tw(cardStroke, 0.24, { Transparency = 0.22 })
                tw(barFill, dur, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
            end

            task.delay(dur, function()
                if slot and slot.Parent then
                    if not IS_MOBILE then
                        tw(card, 0.22, { Position = UDim2.new(0, 44, 0, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
                        tw(cardStroke, 0.18, { Transparency = 1 })
                        tw(titleLbl, 0.18, { TextTransparency = 1 })
                        tw(bodyLbl, 0.18, { TextTransparency = 1 })
                    end
                    task.delay(IS_MOBILE and 0 or 0.24, function()
                        if slot and slot.Parent then pcall(function() slot:Destroy() end) end
                    end)
                end
            end)
        end)
    end

    -- Verified Lucide sidebar icons (auto-matched by tab name, or pass custom rbxassetid)
    local TabIcons = {
        dashboard = "rbxassetid://10723407389",
        home      = "rbxassetid://10723407389",
        combat    = "rbxassetid://10734975692",
        player    = "rbxassetid://10747373176",
        defense   = "rbxassetid://10734951847",
        visuals   = "rbxassetid://10734964852",
        esp       = "rbxassetid://10734964852",
        settings  = "rbxassetid://10734950309",
        config    = "rbxassetid://10734950309",
    }

    local function selectPage(pageObj)
        Window._activePage = pageObj
        pageTitleLbl.Text = pageObj.Title
        for _, p in ipairs(Window._pages) do
            local active = (p == pageObj)
            p.Frame.Visible = active
            if active then
                p.NavBar.Visible = true
                if not IS_MOBILE then
                    p.NavBar.Size = UDim2.new(0, 3, 0, 4)
                    tw(p.NavBar, 0.22, { Size = UDim2.new(0, 3, 0, 20) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
                    p.Frame.Position = UDim2.fromOffset(0, 12)
                    tw(p.Frame, 0.22, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                end
                tw(p.NavBtn, 0.16, { BackgroundColor3 = Theme.NavActive, BackgroundTransparency = 0 })
                tw(p.NavLabel, 0.16, { TextColor3 = Theme.TextPrimary })
                if p.NavIcon then tw(p.NavIcon, 0.16, { ImageColor3 = Theme.AccentBright }) end
            else
                p.NavBar.Visible = false
                tw(p.NavBtn, 0.14, { BackgroundColor3 = Theme.SidebarBg, BackgroundTransparency = 1 })
                tw(p.NavLabel, 0.14, { TextColor3 = Theme.TextSecondary })
                if p.NavIcon then tw(p.NavIcon, 0.14, { ImageColor3 = Theme.TextMuted }) end
            end
        end
    end

    -- Live search filter across active page controls
    track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = string.lower(searchBox.Text or "")
        local p = Window._activePage
        if not p then return end
        for _, item in ipairs(p._searchItems) do
            if q == "" then
                item.frame.Visible = true
            else
                item.frame.Visible = string.find(item.key, q, 1, true) ~= nil
            end
        end
    end))

    function Window:AddTab(titleText, iconAsset)
        local order = #Window._pages + 1
        local resolvedIcon = iconAsset or TabIcons[string.lower(tostring(titleText or ""))]
        local navBtn = create("TextButton", {
            Name = "Nav_" .. titleText,
            Text = "",
            AutoButtonColor = false,
            Size = UDim2.new(1, 0, 0, IS_MOBILE and 38 or 34),
            BackgroundColor3 = Theme.SidebarBg,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = order,
            ZIndex = 5,
            Parent = navScroll,
        })
        corner(navBtn, 8)
        local navBar = create("Frame", {
            Size = UDim2.new(0, 3, 0, 18),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 4, 0.5, 0),
            BackgroundColor3 = Theme.AccentBright,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 6,
            Parent = navBtn,
        })
        corner(navBar, 2)
        local navIcon = nil
        if resolvedIcon and resolvedIcon ~= "" then
            navIcon = create("ImageLabel", {
                Name = "NavIcon",
                Image = tostring(resolvedIcon),
                ImageColor3 = Theme.TextMuted,
                ScaleType = Enum.ScaleType.Fit,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 14, 0.5, 0),
                Size = UDim2.fromOffset(15, 15),
                BackgroundTransparency = 1,
                ZIndex = 6,
                Parent = navBtn,
            })
        end
        local navLabel = create("TextLabel", {
            Text = titleText,
            Font = FONT_MED,
            TextSize = IS_MOBILE and 13 or 13,
            TextColor3 = Theme.TextSecondary,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(navIcon and 37 or 16, 0),
            Size = UDim2.new(1, navIcon and -43 or -22, 1, 0),
            ZIndex = 6,
            Parent = navBtn,
        })

        local pageFrame = create("ScrollingFrame", {
            Name = "Page_" .. titleText,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Accent,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            ZIndex = 3,
            Parent = contentArea,
        })
        create("UIPadding", {
            PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 14),
            PaddingTop = UDim.new(0, 12),
            PaddingBottom = UDim.new(0, 14),
            Parent = pageFrame,
        })
        create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = pageFrame,
        })

        local Page = {
            Title = titleText,
            Frame = pageFrame,
            NavBtn = navBtn,
            NavLabel = navLabel,
            NavIcon = navIcon,
            NavBar = navBar,
            _searchItems = {},
        }
        Window._pages[order] = Page

        track(navBtn.Activated:Connect(function()
            searchBox.Text = ""
            selectPage(Page)
        end))
        if not IS_MOBILE then
            track(navBtn.MouseEnter:Connect(function()
                if Window._activePage ~= Page then
                    tw(navBtn, 0.14, { BackgroundColor3 = Theme.CardHover, BackgroundTransparency = 0.35 })
                end
            end))
            track(navBtn.MouseLeave:Connect(function()
                if Window._activePage ~= Page then
                    tw(navBtn, 0.14, { BackgroundColor3 = Theme.SidebarBg, BackgroundTransparency = 1 })
                end
            end))
        end
        if order == 1 then selectPage(Page) end

        function Page:AddSection(secTitle, badgeText)
            local secCard = create("Frame", {
                Name = "Section_" .. secTitle,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = Theme.CardBg,
                BorderSizePixel = 0,
                ClipsDescendants = true,
                ZIndex = 4,
                Parent = pageFrame,
            })
            corner(secCard, 10)
            stroke(secCard, Theme.CardBorder, 1, 0.15)

            local secPad = create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 5,
                Parent = secCard,
            })
            create("UIPadding", {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10),
                Parent = secPad,
            })
            create("UIListLayout", {
                Padding = UDim.new(0, 8),
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = secPad,
            })

            local headRow = create("Frame", {
                Size = UDim2.new(1, 0, 0, 20),
                BackgroundTransparency = 1,
                LayoutOrder = 0,
                ZIndex = 5,
                Parent = secPad,
            })
            create("TextLabel", {
                Text = string.upper(secTitle),
                Font = FONT_BOLD,
                TextSize = 11,
                TextColor3 = Theme.TextSecondary,
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -70, 1, 0),
                ZIndex = 6,
                Parent = headRow,
            })
            if badgeText then
                local b = create("TextLabel", {
                    Text = tostring(badgeText),
                    Font = FONT_BOLD,
                    TextSize = 10,
                    TextColor3 = Color3.fromRGB(246, 150, 158),
                    BackgroundColor3 = Theme.NavActive,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(58, 18),
                    ZIndex = 6,
                    Parent = headRow,
                })
                corner(b, 5)
                stroke(b, Theme.Accent, 1, 0.55)
            end

            local Section = { Frame = secCard, _count = 0 }

            function Section:AddLabel(text)
                Section._count = Section._count + 1
                local lbl = create("TextLabel", {
                    Text = tostring(text or ""),
                    Font = FONT_REG,
                    TextSize = 12,
                    TextColor3 = Theme.TextSecondary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 16),
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                return {
                    Set = function(_, newTxt)
                        safeIdentity()
                        pcall(function() lbl.Text = tostring(newTxt or "") end)
                    end,
                }
            end

            function Section:AddToggle(id, tOpts)
                tOpts = tOpts or {}
                Section._count = Section._count + 1
                local val = (tOpts.Default == true)
                local cbs = {}
                if type(tOpts.Callback) == "function" then cbs[1] = tOpts.Callback end

                local row = create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, tOpts.Description and (IS_MOBILE and 46 or 42) or (IS_MOBILE and 36 or 32)),
                    BackgroundColor3 = Theme.InputBg,
                    BorderSizePixel = 0,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                corner(row, 8)
                stroke(row, Theme.CardBorder, 1, 0.35)

                create("TextLabel", {
                    Text = tostring(tOpts.Title or id),
                    Font = FONT_MED,
                    TextSize = 13,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, tOpts.Description and 6 or 0),
                    Size = UDim2.new(1, -66, 0, tOpts.Description and 18 or (IS_MOBILE and 36 or 32)),
                    ZIndex = 7,
                    Parent = row,
                })
                if tOpts.Description then
                    create("TextLabel", {
                        Text = tostring(tOpts.Description),
                        Font = FONT_REG,
                        TextSize = 11,
                        TextColor3 = Theme.TextMuted,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(10, 23),
                        Size = UDim2.new(1, -66, 0, 14),
                        ZIndex = 7,
                        Parent = row,
                    })
                end

                local swBg = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(40, 22),
                    BackgroundColor3 = val and Theme.Accent or Color3.fromRGB(36, 33, 40),
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = row,
                })
                corner(swBg, 999)
                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, val and 20 or 3, 0.5, 0),
                    Size = UDim2.fromOffset(16, 16),
                    BackgroundColor3 = Color3.fromRGB(246, 244, 248),
                    BorderSizePixel = 0,
                    ZIndex = 8,
                    Parent = swBg,
                })
                corner(knob, 999)

                local obj = { Value = val }
                function obj:Get() return obj.Value end
                function obj:SetValue(nv, silent)
                    nv = (nv == true)
                    obj.Value = nv
                    safeIdentity()
                    tw(swBg, 0.18, { BackgroundColor3 = nv and Theme.Accent or Color3.fromRGB(36, 33, 40) })
                    tw(knob, 0.18, { Position = UDim2.new(0, nv and 20 or 3, 0.5, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                    if not silent then
                        for _, fn in ipairs(cbs) do task.spawn(fn, nv) end
                    end
                end
                function obj:OnChanged(fn)
                    cbs[#cbs + 1] = fn
                    return obj
                end
                if not IS_MOBILE then
                    track(row.MouseEnter:Connect(function() tw(row, 0.12, { BackgroundColor3 = Theme.CardHover }) end))
                    track(row.MouseLeave:Connect(function() tw(row, 0.12, { BackgroundColor3 = Theme.InputBg }) end))
                end
                track(row.Activated:Connect(function()
                    obj:SetValue(not obj.Value)
                end))

                Page._searchItems[#Page._searchItems + 1] = {
                    frame = row,
                    key = string.lower(tostring(tOpts.Title or id) .. " " .. tostring(tOpts.Description or "")),
                }
                Window.Options[id] = obj
                return obj
            end

            function Section:AddButton(bOpts)
                bOpts = bOpts or {}
                Section._count = Section._count + 1
                local isPrimary = (bOpts.Primary == true) or (bOpts.Danger == true)
                local btn = create("TextButton", {
                    Text = tostring(bOpts.Title or "Action"),
                    Font = FONT_BOLD,
                    TextSize = 13,
                    TextColor3 = Theme.TextPrimary,
                    BackgroundColor3 = isPrimary and Theme.AccentDark or Theme.InputBg,
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, IS_MOBILE and 38 or 34),
                    BorderSizePixel = 0,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                corner(btn, 8)
                local btnStroke = stroke(btn, isPrimary and Theme.AccentBright or Theme.CardBorder, 1, isPrimary and 0.25 or 0.2)
                if not IS_MOBILE then
                    local baseBg = isPrimary and Theme.AccentDark or Theme.InputBg
                    local hovBg  = isPrimary and Theme.Accent or Theme.CardHover
                    track(btn.MouseEnter:Connect(function()
                        tw(btn, 0.14, { BackgroundColor3 = hovBg })
                        tw(btnStroke, 0.14, { Color = Theme.AccentBright, Transparency = 0.08 })
                    end))
                    track(btn.MouseLeave:Connect(function()
                        tw(btn, 0.14, { BackgroundColor3 = baseBg })
                        tw(btnStroke, 0.14, { Color = isPrimary and Theme.AccentBright or Theme.CardBorder, Transparency = isPrimary and 0.25 or 0.2 })
                    end))
                end
                track(btn.Activated:Connect(function()
                    if not IS_MOBILE then
                        tw(btn, 0.08, { BackgroundColor3 = Theme.AccentBright })
                        task.delay(0.10, function()
                            if btn and btn.Parent then
                                tw(btn, 0.16, { BackgroundColor3 = isPrimary and Theme.AccentDark or Theme.InputBg })
                            end
                        end)
                    end
                    if type(bOpts.Callback) == "function" then task.spawn(bOpts.Callback) end
                end))
                Page._searchItems[#Page._searchItems + 1] = {
                    frame = btn,
                    key = string.lower(tostring(bOpts.Title or "")),
                }
                return btn
            end

            function Section:AddSlider(id, sOpts)
                sOpts = sOpts or {}
                Section._count = Section._count + 1
                local minV = tonumber(sOpts.Min) or 0
                local maxV = tonumber(sOpts.Max) or 100
                local val  = math.clamp(tonumber(sOpts.Default) or minV, minV, maxV)
                local suf  = tostring(sOpts.Suffix or "")
                local cbs  = {}
                if type(sOpts.Callback) == "function" then cbs[1] = sOpts.Callback end

                local box = create("Frame", {
                    Size = UDim2.new(1, 0, 0, IS_MOBILE and 52 or 46),
                    BackgroundColor3 = Theme.InputBg,
                    BorderSizePixel = 0,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                corner(box, 8)
                stroke(box, Theme.CardBorder, 1, 0.35)

                create("TextLabel", {
                    Text = tostring(sOpts.Title or id),
                    Font = FONT_MED,
                    TextSize = 12,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, 6),
                    Size = UDim2.new(1, -80, 0, 16),
                    ZIndex = 7,
                    Parent = box,
                })
                local valLbl = create("TextLabel", {
                    Text = tostring(val) .. suf,
                    Font = FONT_BOLD,
                    TextSize = 12,
                    TextColor3 = Theme.AccentBright,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, -10, 0, 6),
                    Size = UDim2.fromOffset(66, 16),
                    ZIndex = 7,
                    Parent = box,
                })
                local bar = create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Position = UDim2.new(0, 10, 1, -16),
                    Size = UDim2.new(1, -20, 0, 8),
                    BackgroundColor3 = Color3.fromRGB(32, 28, 36),
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = box,
                })
                corner(bar, 999)
                local fill = create("Frame", {
                    Size = UDim2.new((val - minV) / math.max(1e-6, maxV - minV), 0, 1, 0),
                    BackgroundColor3 = Theme.AccentBright,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                    Parent = bar,
                })
                corner(fill, 999)

                local obj = { Value = val }
                local function apply(nv, silent)
                    nv = math.clamp(math.floor(nv + 0.5), minV, maxV)
                    obj.Value = nv
                    local frac = (nv - minV) / math.max(1e-6, maxV - minV)
                    tw(fill, 0.10, { Size = UDim2.new(frac, 0, 1, 0) })
                    valLbl.Text = tostring(nv) .. suf
                    if not silent then
                        for _, fn in ipairs(cbs) do task.spawn(fn, nv) end
                    end
                end
                function obj:SetValue(nv, silent) apply(nv, silent) end
                function obj:OnChanged(fn) cbs[#cbs + 1] = fn return obj end

                local dragging = false
                local function updateFromX(x)
                    local absPos = bar.AbsolutePosition.X
                    local absW = math.max(1, bar.AbsoluteSize.X)
                    local frac = math.clamp((x - absPos) / absW, 0, 1)
                    apply(minV + (maxV - minV) * frac)
                end
                track(bar.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        updateFromX(inp.Position.X)
                    end
                end))
                track(UserInputService.InputChanged:Connect(function(inp)
                    if not dragging then return end
                    if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
                        updateFromX(inp.Position.X)
                    end
                end))
                track(UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end))

                Page._searchItems[#Page._searchItems + 1] = {
                    frame = box,
                    key = string.lower(tostring(sOpts.Title or id)),
                }
                Window.Options[id] = obj
                return obj
            end

            function Section:AddDropdown(id, dOpts)
                dOpts = dOpts or {}
                Section._count = Section._count + 1
                local list = dOpts.Options or {}
                local val = dOpts.Default or list[1] or "-"
                local open = false
                local cbs = {}
                if type(dOpts.Callback) == "function" then cbs[1] = dOpts.Callback end

                local wrap = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = Theme.InputBg,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                corner(wrap, 8)
                stroke(wrap, Theme.CardBorder, 1, 0.35)
                create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = wrap })

                local head = create("TextButton", {
                    Text = "",
                    AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, IS_MOBILE and 38 or 34),
                    BackgroundTransparency = 1,
                    LayoutOrder = 0,
                    ZIndex = 7,
                    Parent = wrap,
                })
                create("TextLabel", {
                    Text = tostring(dOpts.Title or id),
                    Font = FONT_MED,
                    TextSize = 13,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(0.55, -10, 1, 0),
                    ZIndex = 8,
                    Parent = head,
                })
                local valLbl = create("TextLabel", {
                    Text = tostring(val) .. "  v",
                    Font = FONT_BOLD,
                    TextSize = 12,
                    TextColor3 = Theme.AccentBright,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, -10, 0, 0),
                    Size = UDim2.new(0.45, -10, 1, 0),
                    ZIndex = 8,
                    Parent = head,
                })

                local menu = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Visible = false,
                    LayoutOrder = 1,
                    ZIndex = 7,
                    Parent = wrap,
                })
                create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = menu })
                create("UIListLayout", { Padding = UDim.new(0, 4), Parent = menu })

                local obj = { Value = val }
                function obj:SetValue(nv, silent)
                    obj.Value = nv
                    valLbl.Text = tostring(nv) .. (open and "  ^" or "  v")
                    if not silent then
                        for _, fn in ipairs(cbs) do task.spawn(fn, nv) end
                    end
                end
                function obj:OnChanged(fn) cbs[#cbs + 1] = fn return obj end

                local function rebuildMenu(newList)
                    for _, ch in ipairs(menu:GetChildren()) do
                        if ch:IsA("TextButton") then ch:Destroy() end
                    end
                    for _, opt in ipairs(newList) do
                        local ob = create("TextButton", {
                            Text = tostring(opt),
                            Font = FONT_REG,
                            TextSize = 12,
                            TextColor3 = Theme.TextSecondary,
                            BackgroundColor3 = Theme.CardBg,
                            AutoButtonColor = false,
                            Size = UDim2.new(1, 0, 0, IS_MOBILE and 32 or 28),
                            BorderSizePixel = 0,
                            ZIndex = 8,
                            Parent = menu,
                        })
                        corner(ob, 6)
                        track(ob.Activated:Connect(function()
                            open = false
                            menu.Visible = false
                            obj:SetValue(opt)
                        end))
                    end
                end
                function obj:SetValues(newList, newSelected)
                    list = newList or {}
                    rebuildMenu(list)
                    if newSelected ~= nil then
                        obj:SetValue(newSelected, true)
                    elseif #list > 0 then
                        local found = false
                        for _, item in ipairs(list) do
                            if item == obj.Value then found = true break end
                        end
                        if not found then obj:SetValue(list[1], true) end
                    end
                end
                rebuildMenu(list)

                track(head.Activated:Connect(function()
                    open = not open
                    menu.Visible = open
                    valLbl.Text = tostring(obj.Value) .. (open and "  ^" or "  v")
                end))

                Page._searchItems[#Page._searchItems + 1] = {
                    frame = wrap,
                    key = string.lower(tostring(dOpts.Title or id)),
                }
                Window.Options[id] = obj
                return obj
            end

            function Section:AddInput(id, iOpts)
                iOpts = iOpts or {}
                Section._count = Section._count + 1
                local val = tostring(iOpts.Default or "")
                local cbs = {}
                if type(iOpts.Callback) == "function" then cbs[1] = iOpts.Callback end

                local row = create("Frame", {
                    Size = UDim2.new(1, 0, 0, IS_MOBILE and 42 or 38),
                    BackgroundColor3 = Theme.InputBg,
                    BorderSizePixel = 0,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                corner(row, 8)
                local rowStroke = stroke(row, Theme.CardBorder, 1, 0.25)

                create("TextLabel", {
                    Text = tostring(iOpts.Title or id),
                    Font = FONT_MED,
                    TextSize = 13,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(0.42, -10, 1, 0),
                    ZIndex = 7,
                    Parent = row,
                })

                local box = create("TextBox", {
                    Text = val,
                    PlaceholderText = tostring(iOpts.Placeholder or "Enter value..."),
                    PlaceholderColor3 = Theme.TextMuted,
                    Font = FONT_MED,
                    TextSize = 12,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    BackgroundColor3 = Theme.InputBg,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -6, 0.5, 0),
                    Size = UDim2.new(0.56, -6, 0, IS_MOBILE and 30 or 26),
                    ZIndex = 7,
                    Parent = row,
                })
                corner(box, 6)
                local boxStroke = stroke(box, Theme.Border, 1, 0.2)
                create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = box })

                local obj = { Value = val }
                function obj:SetValue(nv, silent)
                    obj.Value = tostring(nv or "")
                    if box.Text ~= obj.Value then box.Text = obj.Value end
                    if not silent then
                        for _, fn in ipairs(cbs) do task.spawn(fn, obj.Value) end
                    end
                end
                function obj:OnChanged(fn) cbs[#cbs + 1] = fn return obj end

                track(box.Focused:Connect(function()
                    tw(boxStroke, 0.14, { Color = Theme.AccentBright, Transparency = 0.05 })
                    tw(rowStroke, 0.14, { Color = Theme.Accent, Transparency = 0.2 })
                end))
                track(box.FocusLost:Connect(function()
                    tw(boxStroke, 0.16, { Color = Theme.Border, Transparency = 0.2 })
                    tw(rowStroke, 0.16, { Color = Theme.CardBorder, Transparency = 0.25 })
                    obj:SetValue(box.Text)
                end))
                track(box:GetPropertyChangedSignal("Text"):Connect(function()
                    obj.Value = box.Text
                end))

                Page._searchItems[#Page._searchItems + 1] = {
                    frame = row,
                    key = string.lower(tostring(iOpts.Title or id)),
                }
                if iOpts.Save ~= false then
                    Window.Options[id] = obj
                end
                return obj
            end

            function Section:AddButtonRow(buttons)
                buttons = buttons or {}
                Section._count = Section._count + 1
                local count = math.max(1, #buttons)
                local row = create("Frame", {
                    Size = UDim2.new(1, 0, 0, IS_MOBILE and 38 or 34),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = Section._count,
                    ZIndex = 6,
                    Parent = secPad,
                })
                local gap = 8
                create("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, gap),
                    Parent = row,
                })
                local wOff = -math.ceil(gap * (count - 1) / count)
                local keys = {}
                for i, bOpts in ipairs(buttons) do
                    local isPrimary = bOpts.Primary == true
                    local isDanger = bOpts.Danger == true
                    local baseBg = isPrimary and Theme.AccentDark or (isDanger and Color3.fromRGB(48, 14, 18) or Color3.fromRGB(24, 21, 27))
                    local hoverBg = isPrimary and Theme.Accent or (isDanger and Color3.fromRGB(76, 18, 24) or Color3.fromRGB(34, 29, 38))
                    local bStrokeCol = isPrimary and Theme.AccentBright or (isDanger and Color3.fromRGB(190, 42, 48) or Theme.CardBorder)
                    local txtCol = isDanger and Color3.fromRGB(255, 130, 134) or Theme.TextPrimary

                    local b = create("TextButton", {
                        Text = tostring(bOpts.Title or "Action"),
                        Font = FONT_BOLD,
                        TextSize = (count >= 3 and IS_MOBILE) and 11 or 12,
                        TextColor3 = txtCol,
                        BackgroundColor3 = baseBg,
                        AutoButtonColor = false,
                        Size = UDim2.new(1 / count, wOff, 1, 0),
                        LayoutOrder = i,
                        BorderSizePixel = 0,
                        ZIndex = 7,
                        Parent = row,
                    })
                    corner(b, 8)
                    local bStroke = stroke(b, bStrokeCol, 1, isPrimary and 0.15 or 0.25)
                    if not IS_MOBILE then
                        track(b.MouseEnter:Connect(function()
                            tw(b, 0.14, { BackgroundColor3 = hoverBg })
                            tw(bStroke, 0.14, { Transparency = 0.05 })
                        end))
                        track(b.MouseLeave:Connect(function()
                            tw(b, 0.16, { BackgroundColor3 = baseBg })
                            tw(bStroke, 0.16, { Transparency = isPrimary and 0.15 or 0.25 })
                        end))
                    end
                    track(b.Activated:Connect(function()
                        if type(bOpts.Callback) == "function" then
                            task.spawn(bOpts.Callback)
                        end
                    end))
                    keys[#keys + 1] = string.lower(tostring(bOpts.Title or ""))
                end

                Page._searchItems[#Page._searchItems + 1] = {
                    frame = row,
                    key = table.concat(keys, " "),
                }
                return row
            end

            return Section
        end

        return Page
    end

    -- Subtle living border rotation + hero banner metallic gleam on PC only (auto-sleeps when hidden)
    local heroGleam = nil
    local dashTabRef = nil
    if not IS_MOBILE then
        task.spawn(function()
            local rot = 90
            local gleamAt = os.clock() + 2.0
            while alive() do
                if uiVisible then
                    task.wait(0.08)
                    if not alive() then break end
                    rot = (rot + 2.2) % 360
                    shellStrokeGrad.Rotation = rot
                    if heroGleam and heroGleam.Parent and Window._activePage == dashTabRef and os.clock() >= gleamAt then
                        gleamAt = os.clock() + 5.2
                        heroGleam.Position = UDim2.new(-0.3, 0, -0.4, 0)
                        tw(heroGleam, 0.95, { Position = UDim2.new(1.3, 0, -0.4, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                    end
                else
                    task.wait(0.5)
                end
            end
        end)
    end

    --=================================================================
    -- BUILT-IN DASHBOARD TAB
    --=================================================================
    local dashTab = Window:AddTab("Dashboard")
    dashTabRef = dashTab
    local hero = create("Frame", {
        Name = "HeroBanner",
        Size = UDim2.new(1, 0, 0, 96),
        BackgroundColor3 = Theme.CardBg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        LayoutOrder = 0,
        ZIndex = 4,
        Parent = dashTab.Frame,
    })
    corner(hero, 10)
    stroke(hero, Theme.Accent, 1.1, 0.35)
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 12, 18)),
            ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 14, 18)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 12, 16)),
        }),
        Rotation = 15,
        Parent = hero,
    })
    heroGleam = create("Frame", {
        Name = "HeroGleam",
        Position = UDim2.new(-0.3, 0, -0.4, 0),
        Size = UDim2.new(0.20, 0, 1.8, 0),
        Rotation = 22,
        BackgroundColor3 = Color3.fromRGB(255, 224, 228),
        BackgroundTransparency = 0.90,
        BorderSizePixel = 0,
        Visible = not IS_MOBILE,
        ZIndex = 5,
        Parent = hero,
    })
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.2),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = heroGleam,
    })

    local heroLogo = create("ImageLabel", {
        Size = UDim2.fromOffset(74, 74),
        Position = UDim2.fromOffset(14, 11),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ZIndex = 5,
        Parent = hero,
    })
    loadLogoInto(heroLogo, nil)

    local heroTitleLbl = create("TextLabel", {
        Text = hubTitle .. "  ·  " .. mapName,
        Font = FONT_BOLD,
        TextSize = IS_MOBILE and 14 or 16,
        TextColor3 = Theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(100, 22),
        Size = UDim2.new(1, -112, 0, 22),
        ZIndex = 5,
        Parent = hero,
    })
    create("TextLabel", {
        Text = "Status: Undetected  ·  Private Group Build v" .. CONFIG.Version,
        Font = FONT_MED,
        TextSize = 12,
        TextColor3 = Theme.StatusGreen,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(100, 48),
        Size = UDim2.new(1, -112, 0, 18),
        ZIndex = 5,
        Parent = hero,
    })

    local statsSec = dashTab:AddSection("Live Telemetry", "LIVE")
    local statsLbl = statsSec:AddLabel("FPS: --  |  Ping: -- ms  |  Session: 00:00")
    local startT = os.clock()
    -- Zero per-frame RenderStepped hook: sample FPS only every 1.5s while Dashboard is visible
    task.spawn(function()
        while alive() do
            task.wait(1.5)
            if not alive() then break end
            if uiVisible and Window._activePage == dashTab then
                local dt = RunService.Heartbeat:Wait()
                if not alive() then break end
                local fps = math.floor(1 / math.max(0.001, dt) + 0.5)
                local ping = 0
                pcall(function()
                    ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
                end)
                local el = math.floor(os.clock() - startT)
                statsLbl:Set(string.format("FPS: %d  |  Ping: %d ms  |  Session: %02d:%02d", fps, ping, math.floor(el / 60), el % 60))
            end
        end
    end)

    -- Built-in privacy / interface / teleport helpers on Window
    local hideNameActive = false
    local function applyCharacterNameHide(char)
        if not char then return end
        pcall(function()
            local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
            if hum then
                hum.DisplayDistanceType = hideNameActive
                    and Enum.HumanoidDisplayDistanceType.None
                    or Enum.HumanoidDisplayDistanceType.Viewer
            end
        end)
    end
    if LocalPlayer then
        track(LocalPlayer.CharacterAdded:Connect(function(ch)
            if hideNameActive then applyCharacterNameHide(ch) end
        end))
    end

    function Window:SetHideName(enabled)
        hideNameActive = (enabled == true)
        pcall(function()
            userCard.Visible = not hideNameActive
            if hideNameActive then
                userDisplayLbl.Text = "Protected"
                userHandleLbl.Text = "@hidden"
                avatarImg.Image = ""
                local safeMap = mapName
                if LocalPlayer then
                    if LocalPlayer.Name ~= "" then
                        safeMap = string.gsub(safeMap, LocalPlayer.Name, "Protected")
                    end
                    if LocalPlayer.DisplayName ~= "" then
                        safeMap = string.gsub(safeMap, LocalPlayer.DisplayName, "Protected")
                    end
                end
                heroTitleLbl.Text = hubTitle .. "  ·  " .. safeMap
            else
                userDisplayLbl.Text = realDisplayName
                userHandleLbl.Text = realHandle
                avatarImg.Image = realAvatar
                heroTitleLbl.Text = hubTitle .. "  ·  " .. mapName
            end
            if LocalPlayer and LocalPlayer.Character then
                applyCharacterNameHide(LocalPlayer.Character)
            end
        end)
    end

    function Window:SetHideToggleIcon(enabled)
        pcall(function()
            pill.Visible = not (enabled == true)
        end)
    end

    local autoExecActive = false
    local autoExecQueued = false
    if LocalPlayer then
        track(LocalPlayer.OnTeleport:Connect(function(state)
            if not autoExecActive or autoExecQueued then return end
            if state ~= Enum.TeleportState.Started then return end
            local qot = (type(queue_on_teleport) == "function" and queue_on_teleport)
                or (type(queueonteleport) == "function" and queueonteleport)
                or (type(syn) == "table" and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
                or (type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
            if not qot then return end
            local payload = G.VANDERLIN_AUTOEXEC_CODE
            if (type(payload) ~= "string" or payload == "") and type(G.VANDERLIN_LOADER_URL) == "string" and G.VANDERLIN_LOADER_URL ~= "" then
                payload = string.format('loadstring(game:HttpGet(%q))()', G.VANDERLIN_LOADER_URL)
            end
            if type(payload) == "string" and payload ~= "" then
                autoExecQueued = true
                pcall(qot, payload)
            end
        end))
    end

    function Window:SetAutoExecute(enabled)
        autoExecActive = (enabled == true)
        autoExecQueued = false
    end

    return Window
end

--=====================================================================
-- HUB INSTANCE (Production-ready: Dashboard + Settings built in)
--=====================================================================
local Win = VanderlinUI:CreateWindow({
    Title = "VANDERLIN",
    Subtitle = "7789GANG  ·  PRIVATE",
})

--=====================================================================
-- YOUR TABS & FEATURES (Add your real game tabs below)
-- Example:
--   local MainTab = Win:AddTab("Main")
--   local sec = MainTab:AddSection("Farm", "MAIN")
--   sec:AddToggle("AutoFarm", { Title = "Auto Farm", Default = false, Callback = function(v) end })
--=====================================================================

--=====================================================================
-- SETTINGS TAB (Privacy & Interface · Config Manager · System)
--=====================================================================
local SettingsTab = Win:AddTab("Settings")

-- 1. Privacy & Interface
local privSec = SettingsTab:AddSection("Privacy & Interface", "UI")
privSec:AddToggle("HideName", {
    Title = "Hide Name",
    Description = "Mask username, avatar & overhead nametag",
    Default = false,
    Callback = function(v)
        Win:SetHideName(v)
    end,
})
privSec:AddToggle("HideToggleIcon", {
    Title = "Hide Floating Icon",
    Description = "Hide top floating icon (RightShift still toggles UI)",
    Default = false,
    Callback = function(v)
        Win:SetHideToggleIcon(v)
        if v then
            Win:Notify({ Title = "Floating Icon Hidden", Text = "Press RightShift anytime to reopen the Hub.", Duration = 3, Type = "info" })
        end
    end,
})
privSec:AddToggle("AutoExecute", {
    Title = "Auto Execute",
    Description = "Queue script automatically when hopping or teleporting",
    Default = false,
    Callback = function(v)
        Win:SetAutoExecute(v)
        if v then
            local hasQot = type(queue_on_teleport) == "function"
                or type(queueonteleport) == "function"
                or (type(syn) == "table" and type(syn.queue_on_teleport) == "function")
                or (type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function")
            if not hasQot then
                Win:Notify({ Title = "Auto Execute", Text = "Executor does not expose queue_on_teleport.", Duration = 3, Type = "warn" })
            end
        end
    end,
})

-- 2. Config Manager (JSON persisted in VanderlinConfigs/)
local CFG_DIR = "VanderlinConfigs"
local CFG_AUTOLOAD = CFG_DIR .. "/_autoload.txt"
local HAS_FS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function ensureCfgDir()
    if not HAS_FS then return false end
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CFG_DIR) then makefolder(CFG_DIR) end
        end
    end)
    return true
end

local function sanitizeCfgName(raw)
    local s = tostring(raw or ""):gsub("[^%w_%-%s]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return "default" end
    return s
end

local function listConfigs()
    local names = {}
    if HAS_FS and type(listfiles) == "function" then
        ensureCfgDir()
        local ok, files = pcall(listfiles, CFG_DIR)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local base = tostring(f):match("([^/\\]+)%.json$")
                if base and base ~= "" then
                    names[#names + 1] = base
                end
            end
        end
    end
    table.sort(names)
    if #names == 0 then names[1] = "default" end
    return names
end

local function getAutoLoadName()
    if not HAS_FS then return "" end
    local ok, exists = pcall(isfile, CFG_AUTOLOAD)
    if ok and exists then
        local okR, txt = pcall(readfile, CFG_AUTOLOAD)
        if okR and type(txt) == "string" then
            return txt:gsub("%s+", "")
        end
    end
    return ""
end

local cfgSec = SettingsTab:AddSection("Config Manager", "CFG")
local cfgNameInput = cfgSec:AddInput("ConfigNameInput", {
    Title = "Config Name",
    Default = "default",
    Placeholder = "e.g. main, legit, farm",
    Save = false,
})
local cfgDropdown = cfgSec:AddDropdown("ConfigSelect", {
    Title = "Saved Configs",
    Options = listConfigs(),
    Default = listConfigs()[1],
    Callback = function(sel)
        if sel and sel ~= "" then cfgNameInput:SetValue(sel, true) end
    end,
})
-- Keep ConfigSelect out of saved config payloads
Win.Options["ConfigSelect"] = nil

local cfgStatusLbl = nil
local function updateCfgStatus()
    if not cfgStatusLbl then return end
    local autoName = getAutoLoadName()
    local fsText = HAS_FS and (CFG_DIR .. "/") or "No File API"
    cfgStatusLbl:Set(string.format("Auto-Load: %s  ·  Storage: %s", autoName ~= "" and autoName or "None", fsText))
end

local function saveConfig(name, isOverwrite)
    if not ensureCfgDir() then
        Win:Notify({ Title = "Config", Text = "Executor does not support file saving.", Duration = 3, Type = "error" })
        return
    end
    local clean = sanitizeCfgName(name)
    local path = CFG_DIR .. "/" .. clean .. ".json"
    if isOverwrite then
        local okE, exists = pcall(isfile, path)
        if not (okE and exists) then
            Win:Notify({ Title = "Overwrite Config", Text = "Profile '" .. clean .. "' does not exist yet.", Duration = 2.5, Type = "warn" })
            return
        end
    end
    local payload = {}
    for id, opt in pairs(Win.Options) do
        if type(opt) == "table" and opt.Value ~= nil then
            payload[id] = opt.Value
        end
    end
    local okE, encoded = pcall(function() return HttpService:JSONEncode(payload) end)
    if not okE then
        Win:Notify({ Title = "Config", Text = "Failed to encode config.", Duration = 3, Type = "error" })
        return
    end
    local okW = pcall(writefile, path, encoded)
    if okW then
        cfgNameInput:SetValue(clean, true)
        cfgDropdown:SetValues(listConfigs(), clean)
        if isOverwrite then
            Win:Notify({ Title = "Config Overwritten", Text = "Updated profile '" .. clean .. "'.", Duration = 2.5, Type = "success" })
        else
            Win:Notify({ Title = "Config Saved", Text = "Saved profile '" .. clean .. "'.", Duration = 2.5, Type = "success" })
        end
    else
        Win:Notify({ Title = "Config", Text = "Write failed for '" .. clean .. "'.", Duration = 3, Type = "error" })
    end
end

local function loadConfig(name, silent)
    if not HAS_FS then
        if not silent then
            Win:Notify({ Title = "Config", Text = "Executor does not support file loading.", Duration = 3, Type = "error" })
        end
        return false
    end
    local clean = sanitizeCfgName(name)
    local path = CFG_DIR .. "/" .. clean .. ".json"
    local okE, exists = pcall(isfile, path)
    if not (okE and exists) then
        if not silent then
            Win:Notify({ Title = "Config", Text = "Profile '" .. clean .. "' not found.", Duration = 3, Type = "warn" })
        end
        return false
    end
    local okR, raw = pcall(readfile, path)
    if not (okR and type(raw) == "string") then return false end
    local okD, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not (okD and type(data) == "table") then return false end
    for id, val in pairs(data) do
        local opt = Win.Options[id]
        if opt and type(opt.SetValue) == "function" then
            pcall(function() opt:SetValue(val) end)
        end
    end
    if not silent then
        Win:Notify({ Title = "Config Loaded", Text = "Loaded profile '" .. clean .. "'.", Duration = 2.5, Type = "success" })
    end
    return true
end

cfgSec:AddButtonRow({
    {
        Title = "Create Config",
        Primary = true,
        Callback = function()
            saveConfig(cfgNameInput.Value ~= "" and cfgNameInput.Value or cfgDropdown.Value, false)
        end,
    },
    {
        Title = "Load Config",
        Callback = function()
            loadConfig(cfgDropdown.Value ~= "" and cfgDropdown.Value or cfgNameInput.Value, false)
        end,
    },
    {
        Title = "Overwrite",
        Callback = function()
            saveConfig(cfgDropdown.Value ~= "" and cfgDropdown.Value or cfgNameInput.Value, true)
        end,
    },
})

cfgSec:AddButtonRow({
    {
        Title = "Auto-Load",
        Callback = function()
            if not ensureCfgDir() then
                Win:Notify({ Title = "Auto-Load", Text = "Executor does not support file saving.", Duration = 3, Type = "error" })
                return
            end
            local clean = sanitizeCfgName(cfgDropdown.Value ~= "" and cfgDropdown.Value or cfgNameInput.Value)
            local cur = getAutoLoadName()
            if cur == clean then
                pcall(writefile, CFG_AUTOLOAD, "")
                updateCfgStatus()
                Win:Notify({ Title = "Auto-Load", Text = "Cleared auto-load config.", Duration = 2.5, Type = "info" })
            else
                pcall(writefile, CFG_AUTOLOAD, clean)
                updateCfgStatus()
                Win:Notify({ Title = "Auto-Load", Text = "Auto-load set to '" .. clean .. "'.", Duration = 2.5, Type = "success" })
            end
        end,
    },
    {
        Title = "Refresh",
        Callback = function()
            local updated = listConfigs()
            cfgDropdown:SetValues(updated, cfgDropdown.Value)
            updateCfgStatus()
            Win:Notify({ Title = "Configs Refreshed", Text = "Found " .. tostring(#updated) .. " config(s).", Duration = 2, Type = "info" })
        end,
    },
    {
        Title = "Delete",
        Danger = true,
        Callback = function()
            if not (HAS_FS and type(delfile) == "function") then
                Win:Notify({ Title = "Config", Text = "Executor does not support deleting files.", Duration = 3, Type = "error" })
                return
            end
            local clean = sanitizeCfgName(cfgDropdown.Value ~= "" and cfgDropdown.Value or cfgNameInput.Value)
            local path = CFG_DIR .. "/" .. clean .. ".json"
            local okE, exists = pcall(isfile, path)
            if okE and exists then
                pcall(delfile, path)
                if getAutoLoadName() == clean then
                    pcall(writefile, CFG_AUTOLOAD, "")
                end
                local updated = listConfigs()
                cfgDropdown:SetValues(updated, updated[1])
                updateCfgStatus()
                Win:Notify({ Title = "Config Deleted", Text = "Deleted profile '" .. clean .. "'.", Duration = 2.5, Type = "warn" })
            else
                Win:Notify({ Title = "Config", Text = "Profile '" .. clean .. "' does not exist.", Duration = 2.5, Type = "warn" })
            end
        end,
    },
})

cfgStatusLbl = cfgSec:AddLabel("Auto-Load: None  ·  Storage: VanderlinConfigs/")
updateCfgStatus()

-- 3. System Controls
local sysSec = SettingsTab:AddSection("System", "SYS")
sysSec:AddButton({
    Title = "Unload Hub UI",
    Danger = true,
    Callback = function() Win:Destroy() end,
})

-- Auto-load saved profile on startup if configured
task.defer(function()
    local autoName = getAutoLoadName()
    if autoName ~= "" then
        if loadConfig(autoName, true) then
            cfgNameInput:SetValue(autoName, true)
            cfgDropdown:SetValues(listConfigs(), autoName)
        end
    end
end)

G.VANDERLIN_HUB_UI = VanderlinUI
G.VANDERLIN_WIN = Win
return VanderlinUI
