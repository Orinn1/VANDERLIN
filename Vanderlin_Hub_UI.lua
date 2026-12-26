--[[
    VANDERLIN 7789GANG - Hub UI Template (Standalone, separate from Vanderlin_Loader.lua)
    Theme   : Obsidian / Crimson Metallic (matches Vanderlin 7789GANG Loader)
    Mobile  : 100% PC / Android / iOS / Emulator compatible
    Logo    : rbxassetid://140112582615696
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StatsService = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

if type(KROZ_NO_VM) ~= "function" then
    local _env = (type(getfenv) == "function" and getfenv(1)) or _G
    if type(_env) == "table" then
        _env.KROZ_NO_VM = function(fn) return fn end
    end
end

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
    local Window = nil
    local function setVisible(v)
        local want = (v == true)
        if want == uiVisible and mainGui.Enabled == want then return end
        uiVisible = want
        if Window then Window._uiVisible = want end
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
        if type(Window) == "table" and type(Window._onVisibilityChanged) == "function" then
            pcall(Window._onVisibilityChanged, want)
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

    Window = {
        MainGui = mainGui,
        MainFrame = shell,
        ToggleGui = toggleGui,
        Options = {},
        _options = {},
        _pages = {},
        _activePage = nil,
        _uiVisible = true,
        _onDestroyHooks = {},
        TrackConn = track,
        Alive = alive,
    }

    -- Dual-layer PC mouse cursor unlock while Hub is open (Modal button + RenderStepped override for SaimaiCamera LockCenter; zero cost when hidden)
    if not IS_MOBILE then
        local mouseUnlocker = create("TextButton", {
            Name = "MouseUnlocker",
            Text = "",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(0, 0),
            Modal = true,
            Visible = true,
            ZIndex = 1,
            Parent = mainGui,
        })
        local mouseConn = nil
        local function syncMouseUnlock(vis)
            local shouldRun = alive() and (vis == true) and mainGui.Parent ~= nil
            pcall(function()
                if mouseUnlocker and mouseUnlocker.Parent then
                    mouseUnlocker.Modal = shouldRun
                    mouseUnlocker.Visible = shouldRun
                end
            end)
            if shouldRun and not mouseConn then
                pcall(function()
                    UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                    UserInputService.MouseIconEnabled = true
                end)
                mouseConn = track(RunService.RenderStepped:Connect(function()
                    if not alive() or not uiVisible then
                        if mouseConn then pcall(function() mouseConn:Disconnect() end) mouseConn = nil end
                        return
                    end
                    if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
                        pcall(function() UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)
                    end
                    if not UserInputService.MouseIconEnabled then
                        pcall(function() UserInputService.MouseIconEnabled = true end)
                    end
                end))
            elseif not shouldRun and mouseConn then
                pcall(function() mouseConn:Disconnect() end)
                mouseConn = nil
            end
        end
        Window._onVisibilityChanged = syncMouseUnlock
        syncMouseUnlock(true)
    end

    function Window:OnDestroy(fn)
        if type(fn) == "function" then
            Window._onDestroyHooks[#Window._onDestroyHooks + 1] = fn
        end
    end

    function Window:Destroy()
        if destroyed then return end
        destroyed = true
        for _, fn in ipairs(Window._onDestroyHooks) do
            pcall(fn)
        end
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
        pvp       = "rbxassetid://10734975692",
        player    = "rbxassetid://10747373176",
        defense   = "rbxassetid://10734951847",
        visuals   = "rbxassetid://10734964852",
        skins     = "rbxassetid://10734964852",
        armory    = "rbxassetid://10734964852",
        ["auto farm"] = "rbxassetid://10734951847",
        autofarm  = "rbxassetid://10734951847",
        automation = "rbxassetid://10734951847",
        roleplay  = "rbxassetid://10734951847",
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
                local initText = type(text) == "table" and tostring(text.Text or "") or tostring(text or "")
                local lbl = create("TextLabel", {
                    Text = initText,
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
                local isPrimary = (bOpts.Primary == true) or (bOpts.Danger == true) or (bOpts.Style == "Danger")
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
    local dashTab = Window:AddTab("Home")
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
-- SAIMAI TOWN MODULES (Bat · Knife · Skins · Auto Farm)
-- Ported verbatim from KROZ HUB - Saimai Town.lua into Vanderlin UI
--=====================================================================
do
    local g = G
    local KrozWin = Win
    local KrozUI = { IsMobile = IS_MOBILE }
    local streamHidden = false
    local alive = Win.Alive
    local trackConn = Win.TrackConn
    local Options = {}

    local function getSafeUiParent()
        return uiParent
    end

    local function playUiClick(_state)
        -- Silent in Vanderlin build (zero audio overhead)
    end

    -- Adapter helpers: preserve 100% of Saimai Town Option semantics (SetValue(v, fire))
    -- while syncing visually & with Vanderlin Config Manager (Win.Options)
    local function addSection(pageObj, titleText, badge, _col)
        if not pageObj or not pageObj.AddSection then return nil end
        return pageObj:AddSection(tostring(titleText or "Section"), badge)
    end

    local function addToggle(sec, optKey, cfg)
        cfg = cfg or {}
        local callbacks = {}
        local obj = { Value = cfg.Default == true, _isToggle = true, _fireArg = true, _uiObj = nil }
        local pToggle = sec and sec:AddToggle(optKey, {
            Title = tostring(cfg.Title or optKey),
            Description = cfg.Description,
            Default = cfg.Default == true,
            Callback = function(nextVal)
                obj.Value = (nextVal == true)
                playUiClick(obj.Value)
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end,
        })
        obj._uiObj = pToggle
        function obj:Get() return obj.Value end
        function obj:SetValue(v, fire)
            obj.Value = (v == true)
            if pToggle and pToggle.SetValue then pToggle:SetValue(obj.Value, true) end
            if fire == true then
                playUiClick(obj.Value)
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end
        end
        function obj:OnChanged(cb)
            if type(cb) == "function" then table.insert(callbacks, cb) end
            return obj
        end
        Options[optKey] = obj
        Win.Options[optKey] = obj
        return obj
    end

    local function addSlider(sec, optKey, cfg)
        cfg = cfg or {}
        local callbacks = {}
        local obj = { Value = tonumber(cfg.Default) or tonumber(cfg.Min) or 0, _fireArg = true }
        local pSlider = sec and sec:AddSlider(optKey, {
            Title = tostring(cfg.Title or optKey),
            Min = cfg.Min or 0,
            Max = cfg.Max or 100,
            Default = obj.Value,
            Suffix = cfg.Suffix or "",
            Callback = function(nextVal)
                obj.Value = tonumber(nextVal) or obj.Value
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end,
        })
        function obj:SetValue(v, fire)
            obj.Value = tonumber(v) or obj.Value
            if pSlider and pSlider.SetValue then pSlider:SetValue(obj.Value, true) end
            if fire == true then
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end
        end
        function obj:OnChanged(cb)
            if type(cb) == "function" then table.insert(callbacks, cb) end
            return obj
        end
        Options[optKey] = obj
        Win.Options[optKey] = obj
        return obj
    end

    local function addDropdown(sec, optKey, cfg)
        cfg = cfg or {}
        local callbacks = {}
        local list = type(cfg.Options) == "table" and cfg.Options or {}
        local obj = { Value = cfg.Default or list[1] or "", _fireArg = true }
        local pDrop = sec and sec:AddDropdown(optKey, {
            Title = tostring(cfg.Title or optKey),
            Options = list,
            Default = obj.Value,
            Callback = function(nextVal)
                obj.Value = nextVal
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end,
        })
        function obj:SetValue(v, fire)
            obj.Value = v
            if pDrop and pDrop.SetValue then pDrop:SetValue(obj.Value, true) end
            if fire == true then
                for _, cb in ipairs(callbacks) do
                    task.spawn(cb, obj.Value)
                end
            end
        end
        function obj:OnChanged(cb)
            if type(cb) == "function" then table.insert(callbacks, cb) end
            return obj
        end
        Options[optKey] = obj
        Win.Options[optKey] = obj
        return obj
    end

    local function addButton(sec, cfg)
        if sec and sec.AddButton then
            local origCb = cfg.Callback
            return sec:AddButton({
                Title = tostring(cfg.Title or "Action"),
                Primary = cfg.Primary,
                Danger = cfg.Danger or (cfg.Style == "Danger"),
                Callback = function(...)
                    playUiClick(true)
                    if type(origCb) == "function" then
                        return origCb(...)
                    end
                end,
            })
        end
    end

    -- Clean unload hook when Vanderlin Hub is destroyed
    Win:OnDestroy(function()
        for _, opt in pairs(Options) do
            if type(opt) == "table" and opt.SetValue and type(opt.Value) == "boolean" and opt.Value then
                pcall(function() opt:SetValue(false, true) end)
            end
        end
        if not IS_MOBILE then
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
                vim:SendKeyEvent(false, Enum.KeyCode.W, false, game)
            end)
        end
        pcall(function()
            local root = getSafeUiParent()
            if root then
                for _, name in ipairs({ "VanderlinArmoryGui", "VanderlinExecHL", "VanderlinVfxBorder" }) do
                    local old = root:FindFirstChild(name)
                    if old then old:Destroy() end
                end
            end
        end)
        if g then g.KrozSaimaiRpAutoBusyFn = nil end
    end)

    -- Always show Automation tab across both Training & Roleplay
    local RPSet2Folder = ReplicatedStorage:FindFirstChild("RPSet2")
    local SaimaiGardenFolder = ReplicatedStorage:FindFirstChild("SaimaiGarden")
    local isRoleplayMode = (RPSet2Folder ~= nil or SaimaiGardenFolder ~= nil or ReplicatedStorage:GetAttribute("SaimaiPlaceMode") == "Roleplay")
    local showAutoFarmTab = true

    -- Sidebar Tabs: Automation | PvP | Armory
    local RPPage = showAutoFarmTab and Win:AddTab("Automation") or nil
    local CombatPage = Win:AddTab("PvP")
    local SkinsPage = Win:AddTab("Armory")
    local RPFishPage = RPPage
    local RPRaidPage = RPPage

    -- In-page Category Switcher for Automation (Fishing | Plot Farm | Vault & Trunk | Shop Heist)
    local rpApplyCategory = nil
    local rpRegisterSection = nil
    if showAutoFarmTab and RPPage and RPPage.Frame then
        local rpCatDefs = {
            { id = "fishing", label = "Fishing" },
            { id = "garden",  label = "Plot Farm" },
            { id = "car",     label = "Vault & Trunk" },
            { id = "raid",    label = "Shop Heist" },
        }
        local rpCards = { fishing = {}, garden = {}, car = {}, raid = {} }
        local rpTabBtns = {}

        local bar = Instance.new("Frame")
        bar.Name = "AutoFarmSubTabs"
        bar.Size = UDim2.new(1, 0, 0, IS_MOBILE and 36 or 32)
        bar.BackgroundColor3 = Theme.CardBg
        bar.BorderSizePixel = 0
        bar.LayoutOrder = 0
        bar.ZIndex = 5
        bar.Parent = RPPage.Frame
        local barCorner = Instance.new("UICorner")
        barCorner.CornerRadius = UDim.new(0, 8)
        barCorner.Parent = bar
        local barStroke = Instance.new("UIStroke")
        barStroke.Color = Theme.CardBorder
        barStroke.Thickness = 1
        barStroke.Transparency = 0.2
        barStroke.Parent = bar
        local barPad = Instance.new("UIPadding")
        barPad.PaddingLeft = UDim.new(0, 4)
        barPad.PaddingRight = UDim.new(0, 4)
        barPad.PaddingTop = UDim.new(0, 4)
        barPad.PaddingBottom = UDim.new(0, 4)
        barPad.Parent = bar
        local barList = Instance.new("UIListLayout")
        barList.FillDirection = Enum.FillDirection.Horizontal
        barList.SortOrder = Enum.SortOrder.LayoutOrder
        barList.Padding = UDim.new(0, 4)
        barList.Parent = bar

        rpApplyCategory = function(activeId)
            for _, def in ipairs(rpCatDefs) do
                local isOn = (def.id == activeId)
                local b = rpTabBtns[def.id]
                if b then
                    b.BackgroundColor3 = isOn and Theme.AccentDark or Theme.InputBg
                    b.TextColor3 = isOn and Theme.TextPrimary or Theme.TextSecondary
                    local st = b:FindFirstChildOfClass("UIStroke")
                    if st then
                        st.Color = isOn and Theme.AccentBright or Theme.CardBorder
                        st.Transparency = isOn and 0.15 or 0.45
                    end
                end
                for _, secFrame in ipairs(rpCards[def.id] or {}) do
                    if secFrame and secFrame.Parent then
                        secFrame.Visible = isOn
                    end
                end
            end
        end

        rpRegisterSection = function(catId, sec)
            if sec and sec.Frame and rpCards[catId] then
                table.insert(rpCards[catId], sec.Frame)
            end
        end

        for i, def in ipairs(rpCatDefs) do
            local btn = Instance.new("TextButton")
            btn.Name = "SubTab_" .. def.id
            btn.Text = def.label
            btn.Font = FONT_BOLD
            btn.TextSize = IS_MOBILE and 11 or 12
            btn.TextColor3 = Theme.TextSecondary
            btn.BackgroundColor3 = Theme.InputBg
            btn.AutoButtonColor = false
            btn.BorderSizePixel = 0
            btn.Size = UDim2.new(0.25, -3, 1, 0)
            btn.LayoutOrder = i
            btn.ZIndex = 6
            btn.Parent = bar
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 6)
            bc.Parent = btn
            local bs = Instance.new("UIStroke")
            bs.Color = Theme.CardBorder
            bs.Thickness = 1
            bs.Transparency = 0.45
            bs.Parent = btn
            rpTabBtns[def.id] = btn
            trackConn(btn.Activated:Connect(function()
                rpApplyCategory(def.id)
            end))
        end
    end

    --=================================================================
    -- PVP TAB: In-page Bat | Knife switcher (distinct Vanderlin layout)
    --=================================================================
    local pvpCards = { bat = {}, knife = {} }
    local pvpBtns = {}
    do
        local pvpBar = Instance.new("Frame")
        pvpBar.Name = "PvpSubTabs"
        pvpBar.Size = UDim2.new(1, 0, 0, IS_MOBILE and 36 or 32)
        pvpBar.BackgroundColor3 = Theme.CardBg
        pvpBar.BorderSizePixel = 0
        pvpBar.LayoutOrder = 0
        pvpBar.ZIndex = 5
        pvpBar.Parent = CombatPage.Frame
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(0, 8)
        pc.Parent = pvpBar
        local ps = Instance.new("UIStroke")
        ps.Color = Theme.CardBorder
        ps.Thickness = 1
        ps.Transparency = 0.2
        ps.Parent = pvpBar
        local pp = Instance.new("UIPadding")
        pp.PaddingLeft = UDim.new(0, 4)
        pp.PaddingRight = UDim.new(0, 4)
        pp.PaddingTop = UDim.new(0, 4)
        pp.PaddingBottom = UDim.new(0, 4)
        pp.Parent = pvpBar
        local pl = Instance.new("UIListLayout")
        pl.FillDirection = Enum.FillDirection.Horizontal
        pl.SortOrder = Enum.SortOrder.LayoutOrder
        pl.Padding = UDim.new(0, 6)
        pl.Parent = pvpBar

        local function applyPvpTab(activeId)
            for _, def in ipairs({ { id = "bat" }, { id = "knife" } }) do
                local isOn = (def.id == activeId)
                local b = pvpBtns[def.id]
                if b then
                    b.BackgroundColor3 = isOn and Theme.AccentDark or Theme.InputBg
                    b.TextColor3 = isOn and Theme.TextPrimary or Theme.TextSecondary
                    local st = b:FindFirstChildOfClass("UIStroke")
                    if st then
                        st.Color = isOn and Theme.AccentBright or Theme.CardBorder
                        st.Transparency = isOn and 0.15 or 0.45
                    end
                end
                for _, f in ipairs(pvpCards[def.id]) do
                    if f and f.Parent then f.Visible = isOn end
                end
            end
        end

        for i, def in ipairs({ { id = "bat", label = "Bat Calibration" }, { id = "knife", label = "Knife Execution" } }) do
            local btn = Instance.new("TextButton")
            btn.Name = "PvpTab_" .. def.id
            btn.Text = def.label
            btn.Font = FONT_BOLD
            btn.TextSize = IS_MOBILE and 11 or 12
            btn.TextColor3 = Theme.TextSecondary
            btn.BackgroundColor3 = Theme.InputBg
            btn.AutoButtonColor = false
            btn.BorderSizePixel = 0
            btn.Size = UDim2.new(0.5, -3, 1, 0)
            btn.LayoutOrder = i
            btn.ZIndex = 6
            btn.Parent = pvpBar
            local bc = Instance.new("UICorner")
            bc.CornerRadius = UDim.new(0, 6)
            bc.Parent = btn
            local bs = Instance.new("UIStroke")
            bs.Color = Theme.CardBorder
            bs.Thickness = 1
            bs.Transparency = 0.45
            bs.Parent = btn
            pvpBtns[def.id] = btn
            trackConn(btn.Activated:Connect(function() applyPvpTab(def.id) end))
        end

        local critSec = addSection(CombatPage, "Headshot Calibration", "CRIT", 1)
        if critSec and critSec.Frame then table.insert(pvpCards.bat, critSec.Frame) end
        addToggle(critSec, "BatCritEnabled", {
            Title = "Head Crit Lock",
            Description = "Calibrates bat swing timing for headshots in range",
            Default = false,
        })
        addSlider(critSec, "BatCritChance", { Title = "Proc Rate", Min = 10, Max = 100, Default = 55, Rounding = 0, Suffix = "%" })
        addDropdown(critSec, "BatCritMode", {
            Title = "Timing Profile",
            Options = { "Low (Safest)", "Mid (Balanced)", "High (Risky)" },
            Default = "Mid (Balanced)",
        })

        local aimSec = addSection(CombatPage, "Target Tracking", "AIM", 1)
        if aimSec and aimSec.Frame then table.insert(pvpCards.bat, aimSec.Frame) end
        addToggle(aimSec, "AutoFaceEnabled", {
            Title = "Swing Lock-On",
            Description = "Smoothly aligns character toward target while swinging",
            Default = false,
        })
        addSlider(aimSec, "AutoFaceFov", { Title = "Tracking Cone", Min = 60, Max = 360, Default = 140, Rounding = 0, Suffix = "deg" })

        local knifeSec = addSection(CombatPage, "Stealth Execution", "EXEC", 2)
        if knifeSec and knifeSec.Frame then table.insert(pvpCards.knife, knifeSec.Frame) end
        addToggle(knifeSec, "KnifeEmoEnabled", {
            Title = "Auto Execution (Emo)",
            Description = "Triggers stealth backstab or low-HP finisher automatically",
            Default = false,
        })
        addToggle(knifeSec, "KnifeEmoIndicator", {
            Title = "Execution Marker",
            Description = "Highlights nearby targets eligible for instant execution",
            Default = false,
        })

        applyPvpTab("bat")
    end

-- Skins Tab & 3D Skin Locker Popup (Col 1: Controls | Col 2: Equipped Loadout)
do
    local BAT_SKINS = {
        { id = "Firered_Poolcue", label = "Firered Poolcue" },
        { id = "Purple_Poolcue", label = "Purple Poolcue" },
        { id = "Hakuro_Poolcue", label = "Hakuro Poolcue" },
        { id = "NovaVenom_Poolcue", label = "Nova Venom" },
        { id = "XmasSnow_Poolcue", label = "Xmas Snow" },
        { id = "ShadowChain_Poolcue", label = "Shadow Chain" },
        { id = "DzY2k_Poolcue", label = "Y2K Poolcue" },
        { id = "StlSaimai_Poolcue", label = "STL Saimai" },
        { id = "RubberChicken_Poolcue", label = "Rubber Chicken" },
        { id = "SaimaiTown_Poolcue", label = "Saimai Town" },
    }
    local KNIFE_SKINS = {
        { id = "Firered_Bottle", label = "Firered Bottle" },
        { id = "Purple_Bottle", label = "Purple Bottle" },
        { id = "DzY2k_Bottle", label = "Y2K Bottle" },
        { id = "SaimaiTown_Bottle", label = "Saimai Bottle" },
        { id = "Hakuro_Kunai", label = "Hakuro Kunai" },
    }

    Options.BatSkinSelect = Options.BatSkinSelect or { Value = "None" }
    Options.KnifeSkinSelect = Options.KnifeSkinSelect or { Value = "None" }

    local batStatusLbl = nil
    local knifeStatusLbl = nil
    local refreshPopupCards = nil

    local function formatSkinLabel(val)
        if not val or val == "None" then return "None" end
        return tostring(val):gsub("_", " ")
    end

    local function updateLoadoutLabels()
        if batStatusLbl and batStatusLbl.Set then
            batStatusLbl:Set("Bat Skin: " .. formatSkinLabel(Options.BatSkinSelect and Options.BatSkinSelect.Value))
        end
        if knifeStatusLbl and knifeStatusLbl.Set then
            knifeStatusLbl:Set("Knife Skin: " .. formatSkinLabel(Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value))
        end
        if type(refreshPopupCards) == "function" then
            pcall(refreshPopupCards)
        end
    end
    if KrozWin and type(KrozWin._options) == "table" then
        KrozWin._options["Skins/Weapon Skins/BatSkinSelect"] = {
            Get = function() return Options.BatSkinSelect and Options.BatSkinSelect.Value or "None" end,
            Set = function(_, v)
                if Options.BatSkinSelect then
                    Options.BatSkinSelect.Value = tostring(v or "None")
                    updateLoadoutLabels()
                end
            end,
        }
        KrozWin._options["Skins/Weapon Skins/KnifeSkinSelect"] = {
            Get = function() return Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value or "None" end,
            Set = function(_, v)
                if Options.KnifeSkinSelect then
                    Options.KnifeSkinSelect.Value = tostring(v or "None")
                    updateLoadoutLabels()
                end
            end,
        }
    end

    local lockerGui = nil
    local lockerWin = nil
    local lockerUserDragged = false
    local activeTab = "bat"

    local function setLockerVisible(open)
        if not lockerGui then return end
        lockerGui.Enabled = (open == true)
    end

    local function getMainFrame()
        if not KrozWin then return nil end
        return KrozWin.MainFrame or KrozWin.MainWrap or (KrozWin.MainGui and KrozWin.MainGui:FindFirstChildWhichIsA("Frame"))
    end

    local function isMainUiOpen()
        local mg = KrozWin and KrozWin.MainGui
        local mf = getMainFrame()
        return (mg ~= nil and mg.Parent ~= nil and mg.Enabled ~= false)
            and (mf ~= nil and mf.Parent ~= nil and mf.Visible == true)
            and (KrozWin._uiVisible ~= false)
    end

    local function updateLockerDockPosition()
        if not lockerWin or not lockerWin.Parent or lockerUserDragged then return end
        local mf = getMainFrame()
        local cam = workspace.CurrentCamera
        local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
        local origin = (lockerGui and lockerGui.AbsolutePosition) or Vector2.zero

        if not KrozUI.IsMobile then
            local panelW = 312
            local panelH = 480
            if mf and mf.AbsoluteSize.Y > 100 then
                panelH = math.clamp(math.floor(mf.AbsoluteSize.Y + 0.5), 340, 520)
            end
            lockerWin.Size = UDim2.fromOffset(panelW, panelH)
            lockerWin.AnchorPoint = Vector2.new(0, 0)
            if mf and mf.AbsoluteSize.X > 100 then
                local x = mf.AbsolutePosition.X + mf.AbsoluteSize.X + 10
                if x + panelW > origin.X + vp.X - 8 then
                    x = mf.AbsolutePosition.X - panelW - 10
                end
                x = math.clamp(x, origin.X + 8, math.max(origin.X + 8, origin.X + vp.X - panelW - 8))
                local y = math.clamp(mf.AbsolutePosition.Y, origin.Y + 8, math.max(origin.Y + 8, origin.Y + vp.Y - panelH - 8))
                lockerWin.Position = UDim2.fromOffset(math.floor(x - origin.X + 0.5), math.floor(y - origin.Y + 0.5))
            else
                lockerWin.Position = UDim2.new(0.5, 360, 0.5, -math.floor(panelH / 2))
            end
        else
            local panelW, panelH = 244, 310
            lockerWin.Size = UDim2.fromOffset(panelW, panelH)
            if mf and mf.AbsoluteSize.X > 100 then
                local x = mf.AbsolutePosition.X + mf.AbsoluteSize.X + 8
                if x + panelW <= origin.X + vp.X - 6 then
                    local y = math.clamp(mf.AbsolutePosition.Y, origin.Y + 6, math.max(origin.Y + 6, origin.Y + vp.Y - panelH - 6))
                    lockerWin.AnchorPoint = Vector2.new(0, 0)
                    lockerWin.Position = UDim2.fromOffset(math.floor(x - origin.X + 0.5), math.floor(y - origin.Y + 0.5))
                    return
                end
            end
            lockerWin.AnchorPoint = Vector2.new(1, 0.5)
            lockerWin.Position = UDim2.new(1, -10, 0.5, 0)
        end
    end

    local function mkCorner(inst, rad)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, rad or 8)
        c.Parent = inst
        return c
    end

    local function mkStroke(inst, col, thick, trans)
        local s = Instance.new("UIStroke")
        s.Color = col
        s.Thickness = thick or 1
        s.Transparency = trans or 0
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = inst
        return s
    end

    local function populateViewportModel(vp, skinId)
        local modelsFolder = ReplicatedStorage:FindFirstChild("SaimaiWeaponModels")
        local template = modelsFolder and modelsFolder:FindFirstChild(skinId)
        if not template then return end

        local wm = Instance.new("WorldModel")
        wm.Parent = vp

        local clone
        if template:IsA("BasePart") then
            clone = Instance.new("Model")
            local p = template:Clone()
            p.Anchored = true
            p.CanCollide = false
            p.Parent = clone
            clone.PrimaryPart = p
        elseif template:IsA("Model") then
            clone = template:Clone()
            clone.PrimaryPart = nil
            for _, d in ipairs(clone:GetDescendants()) do
                if d:IsA("BasePart") then
                    d.Anchored = true
                    d.CanCollide = false
                end
            end
        else
            wm:Destroy()
            return
        end

        clone.Parent = wm

        local bbCF, bbSize = clone:GetBoundingBox()
        clone.WorldPivot = bbCF
        local tilt = CFrame.Angles(math.rad(15), math.rad(35), math.rad(-25))
        if bbSize.Z > bbSize.Y and bbSize.Z > bbSize.X then
            tilt = tilt * CFrame.Angles(math.rad(-90), 0, 0)
        elseif bbSize.X > bbSize.Y and bbSize.X > bbSize.Z then
            tilt = tilt * CFrame.Angles(0, 0, math.rad(90))
        end
        clone:PivotTo(CFrame.new(0, 0, 0) * tilt)

        local _, rotSize = clone:GetBoundingBox()
        local maxDim = math.max(rotSize.X, rotSize.Y, rotSize.Z, 0.8)
        local cam = Instance.new("Camera")
        cam.FieldOfView = 42
        cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.08 * maxDim, maxDim * 1.45), Vector3.zero)
        cam.Parent = vp
        vp.CurrentCamera = cam
    end

    local function buildLockerGui()
        if lockerGui and lockerGui.Parent then return lockerGui end
        local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
        local old = parentGui:FindFirstChild("VanderlinArmoryGui")
        if old then pcall(function() old:Destroy() end) end

        local sg = Instance.new("ScreenGui")
        sg.Name = "VanderlinArmoryGui"
        sg.IgnoreGuiInset = (KrozWin and KrozWin.MainGui and KrozWin.MainGui.IgnoreGuiInset == true)
        sg.ResetOnSpawn = false
        sg.DisplayOrder = ((KrozWin and KrozWin.MainGui and KrozWin.MainGui.DisplayOrder) or 100) + 5
        sg.Enabled = false
        sg.Parent = parentGui
        lockerGui = sg

        local win = Instance.new("Frame")
        win.AnchorPoint = Vector2.new(0, 0)
        win.Position = UDim2.fromOffset(100, 100)
        win.Size = KrozUI.IsMobile and UDim2.fromOffset(252, 330) or UDim2.fromOffset(304, 480)
        win.BackgroundColor3 = Color3.fromRGB(11, 10, 12)
        win.BorderSizePixel = 0
        win.ClipsDescendants = true
        win.Active = true
        win.Parent = sg
        lockerWin = win
        mkCorner(win, 14)
        local winStroke = mkStroke(win, Theme.Accent, 1.3, 0.2)
        local winGrad = Instance.new("UIGradient")
        winGrad.Rotation = 135
        winGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.AccentBright),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(54, 42, 48)),
            ColorSequenceKeypoint.new(1, Theme.AccentDark),
        })
        winGrad.Parent = winStroke

        local header = Instance.new("Frame")
        header.Size = UDim2.new(1, 0, 0, 44)
        header.BackgroundColor3 = Color3.fromRGB(14, 13, 16)
        header.BorderSizePixel = 0
        header.Active = true
        header.ZIndex = 2
        header.Parent = win
        mkCorner(header, 14)

        local hMask = Instance.new("Frame")
        hMask.Size = UDim2.new(1, 0, 0, 14)
        hMask.Position = UDim2.new(0, 0, 1, -14)
        hMask.BackgroundColor3 = Color3.fromRGB(14, 13, 16)
        hMask.BorderSizePixel = 0
        hMask.ZIndex = 2
        hMask.Parent = header

        local hLine = Instance.new("Frame")
        hLine.Size = UDim2.new(1, 0, 0, 1)
        hLine.Position = UDim2.new(0, 0, 1, -1)
        hLine.BackgroundColor3 = Color3.fromRGB(112, 26, 34)
        hLine.BorderSizePixel = 0
        hLine.ZIndex = 3
        hLine.Parent = header

        local dragging = false
        local dragInput = nil
        local dragStartPos = nil
        local winStartPos = nil

        header.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragInput = input
                dragStartPos = input.Position
                local absPos = win.AbsolutePosition
                local origin = sg.AbsolutePosition
                local relX = absPos.X - origin.X
                local relY = absPos.Y - origin.Y
                win.AnchorPoint = Vector2.new(0, 0)
                win.Position = UDim2.fromOffset(math.floor(relX + 0.5), math.floor(relY + 0.5))
                winStartPos = Vector2.new(relX, relY)
            end
        end)

        trackConn(UserInputService.InputChanged:Connect(function(input)
            if not dragging or not win.Parent then return end
            if input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStartPos
                if math.abs(delta.X) > 2 or math.abs(delta.Y) > 2 then
                    lockerUserDragged = true
                end
                local cam = workspace.CurrentCamera
                local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
                local w = win.AbsoluteSize.X
                local h = win.AbsoluteSize.Y
                local nx = math.clamp(winStartPos.X + delta.X, 4, math.max(4, vp.X - w - 4))
                local ny = math.clamp(winStartPos.Y + delta.Y, 4, math.max(4, vp.Y - h - 4))
                win.Position = UDim2.fromOffset(math.floor(nx + 0.5), math.floor(ny + 0.5))
            end
        end))

        trackConn(UserInputService.InputEnded:Connect(function(input)
            if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                dragInput = nil
            end
        end))

        local accentBar = Instance.new("Frame")
        accentBar.AnchorPoint = Vector2.new(0, 0.5)
        accentBar.Position = UDim2.new(0, 12, 0.5, 0)
        accentBar.Size = UDim2.fromOffset(3, 18)
        accentBar.BackgroundColor3 = Theme.AccentBright
        accentBar.BorderSizePixel = 0
        accentBar.ZIndex = 3
        accentBar.Parent = header
        mkCorner(accentBar, 2)

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Size = UDim2.new(1, -64, 0, 16)
        titleLbl.Position = UDim2.fromOffset(22, 8)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Font = Enum.Font.GothamBold
        titleLbl.Text = "ARMORY VIEWER"
        titleLbl.TextSize = 12
        titleLbl.TextColor3 = Theme.TextPrimary
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
        titleLbl.ZIndex = 3
        titleLbl.Parent = header

        local subLbl = Instance.new("TextLabel")
        subLbl.Size = UDim2.new(1, -64, 0, 12)
        subLbl.Position = UDim2.fromOffset(22, 24)
        subLbl.BackgroundTransparency = 1
        subLbl.Font = Enum.Font.GothamMedium
        subLbl.Text = "VANDERLIN  ·  3D PREVIEW"
        subLbl.TextSize = 9
        subLbl.TextColor3 = Color3.fromRGB(224, 96, 104)
        subLbl.TextXAlignment = Enum.TextXAlignment.Left
        subLbl.ZIndex = 3
        subLbl.Parent = header

        local closeBtn = Instance.new("TextButton")
        closeBtn.AnchorPoint = Vector2.new(1, 0.5)
        closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
        closeBtn.Size = UDim2.fromOffset(26, 26)
        closeBtn.BackgroundColor3 = Color3.fromRGB(34, 14, 17)
        closeBtn.Text = "×"
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.TextSize = 16
        closeBtn.TextColor3 = Color3.fromRGB(248, 88, 94)
        closeBtn.AutoButtonColor = false
        closeBtn.ZIndex = 3
        closeBtn.Parent = header
        mkCorner(closeBtn, 6)
        mkStroke(closeBtn, Color3.fromRGB(178, 38, 46), 1, 0.2)
        closeBtn.MouseButton1Click:Connect(function()
            playUiClick(false)
            if Options.SkinSidePanel and Options.SkinSidePanel.SetValue then
                Options.SkinSidePanel:SetValue(false)
            else
                setLockerVisible(false)
            end
        end)

        -- Recessed segmented tab switcher (Bat | Knife)
        local tabBar = Instance.new("Frame")
        tabBar.Position = UDim2.fromOffset(12, 52)
        tabBar.Size = UDim2.new(1, -24, 0, 32)
        tabBar.BackgroundColor3 = Color3.fromRGB(16, 14, 18)
        tabBar.BorderSizePixel = 0
        tabBar.Parent = win
        mkCorner(tabBar, 8)
        mkStroke(tabBar, Theme.CardBorder, 1, 0.25)

        local batTabBtn = Instance.new("TextButton")
        batTabBtn.Size = UDim2.new(0.5, -5, 1, -6)
        batTabBtn.Position = UDim2.fromOffset(3, 3)
        batTabBtn.Font = Enum.Font.GothamBold
        batTabBtn.Text = "BAT  ·  9"
        batTabBtn.TextSize = 11
        batTabBtn.AutoButtonColor = false
        batTabBtn.Parent = tabBar
        mkCorner(batTabBtn, 6)
        local batTabStroke = mkStroke(batTabBtn, Theme.CardBorder, 1, 0.45)

        local knifeTabBtn = Instance.new("TextButton")
        knifeTabBtn.AnchorPoint = Vector2.new(1, 0)
        knifeTabBtn.Size = UDim2.new(0.5, -5, 1, -6)
        knifeTabBtn.Position = UDim2.new(1, -3, 0, 3)
        knifeTabBtn.Font = Enum.Font.GothamBold
        knifeTabBtn.Text = "KNIFE  ·  5"
        knifeTabBtn.TextSize = 11
        knifeTabBtn.AutoButtonColor = false
        knifeTabBtn.Parent = tabBar
        mkCorner(knifeTabBtn, 6)
        local knifeTabStroke = mkStroke(knifeTabBtn, Theme.CardBorder, 1, 0.45)

        -- Horizontal showcase list (distinct 1-column Vanderlin layout)
        local scroll = Instance.new("ScrollingFrame")
        scroll.Position = UDim2.fromOffset(12, 92)
        scroll.Size = UDim2.new(1, -24, 1, -142)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 3
        scroll.ScrollBarImageColor3 = Theme.Accent
        scroll.CanvasSize = UDim2.fromOffset(0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.Parent = win

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 7)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = scroll

        local listPad = Instance.new("UIPadding")
        listPad.PaddingTop = UDim.new(0, 2)
        listPad.PaddingBottom = UDim.new(0, 6)
        listPad.PaddingRight = UDim.new(0, 4)
        listPad.Parent = scroll

        -- Bottom action footer bar
        local footer = Instance.new("Frame")
        footer.AnchorPoint = Vector2.new(0, 1)
        footer.Position = UDim2.new(0, 12, 1, -10)
        footer.Size = UDim2.new(1, -24, 0, 32)
        footer.BackgroundTransparency = 1
        footer.Parent = win

        local unequipBtn = Instance.new("TextButton")
        unequipBtn.Size = UDim2.fromScale(1, 1)
        unequipBtn.BackgroundColor3 = Color3.fromRGB(44, 14, 18)
        unequipBtn.Font = Enum.Font.GothamBold
        unequipBtn.Text = "Unequip Current Slot"
        unequipBtn.TextSize = 11
        unequipBtn.AutoButtonColor = false
        unequipBtn.TextColor3 = Color3.fromRGB(255, 132, 138)
        unequipBtn.Parent = footer
        mkCorner(unequipBtn, 8)
        mkStroke(unequipBtn, Color3.fromRGB(184, 38, 46), 1, 0.25)

        local cardRefs = {}

        local function updateCardHighlights()
            local curId = (activeTab == "bat")
                and (Options.BatSkinSelect and Options.BatSkinSelect.Value)
                or (Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value)
            for _, info in ipairs(cardRefs) do
                local isEq = (info.id == curId)
                info.badge.Visible = isEq
                info.stroke.Color = isEq and Theme.AccentBright or Theme.CardBorder
                info.stroke.Thickness = isEq and 1.3 or 1
                info.stroke.Transparency = isEq and 0.1 or 0.3
                info.card.BackgroundColor3 = isEq and Color3.fromRGB(32, 14, 19) or Color3.fromRGB(18, 16, 20)
            end

            local batOn = (activeTab == "bat")
            batTabBtn.BackgroundColor3 = batOn and Theme.AccentDark or Color3.fromRGB(16, 14, 18)
            batTabBtn.TextColor3 = batOn and Theme.TextPrimary or Theme.TextMuted
            batTabStroke.Color = batOn and Theme.AccentBright or Theme.CardBorder
            batTabStroke.Transparency = batOn and 0.15 or 0.7

            knifeTabBtn.BackgroundColor3 = (not batOn) and Theme.AccentDark or Color3.fromRGB(16, 14, 18)
            knifeTabBtn.TextColor3 = (not batOn) and Theme.TextPrimary or Theme.TextMuted
            knifeTabStroke.Color = (not batOn) and Theme.AccentBright or Theme.CardBorder
            knifeTabStroke.Transparency = (not batOn) and 0.15 or 0.7
        end

        refreshPopupCards = updateCardHighlights

        local function rebuildGrid()
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("GuiObject") then
                    child:Destroy()
                end
            end
            cardRefs = {}

            local list = (activeTab == "bat") and BAT_SKINS or KNIFE_SKINS
            local catSub = (activeTab == "bat") and "Bat Cosmetic" or "Knife Cosmetic"
            for idx, item in ipairs(list) do
                local card = Instance.new("TextButton")
                card.Name = item.id
                card.Text = ""
                card.AutoButtonColor = false
                card.Size = UDim2.new(1, 0, 0, KrozUI.IsMobile and 60 or 64)
                card.BackgroundColor3 = Color3.fromRGB(18, 16, 20)
                card.LayoutOrder = idx
                card.Parent = scroll
                mkCorner(card, 9)
                local stroke = mkStroke(card, Theme.CardBorder, 1, 0.3)

                local vp = Instance.new("ViewportFrame")
                vp.AnchorPoint = Vector2.new(0, 0.5)
                vp.Position = UDim2.new(0, 7, 0.5, 0)
                vp.Size = KrozUI.IsMobile and UDim2.fromOffset(48, 48) or UDim2.fromOffset(52, 52)
                vp.BackgroundColor3 = Color3.fromRGB(12, 11, 14)
                vp.BorderSizePixel = 0
                vp.Ambient = Color3.fromRGB(220, 224, 232)
                vp.LightColor = Color3.fromRGB(255, 255, 255)
                vp.LightDirection = Vector3.new(-1, -1, -1)
                vp.Parent = card
                mkCorner(vp, 7)
                mkStroke(vp, Color3.fromRGB(48, 36, 42), 1, 0.35)

                task.spawn(function()
                    if idx > 1 then
                        task.wait((idx - 1) * 0.02)
                    end
                    if vp.Parent then
                        populateViewportModel(vp, item.id)
                    end
                end)

                local nameLbl = Instance.new("TextLabel")
                nameLbl.Position = UDim2.fromOffset(KrozUI.IsMobile and 64 or 68, 13)
                nameLbl.Size = UDim2.new(1, KrozUI.IsMobile and -122 or -130, 0, 17)
                nameLbl.BackgroundTransparency = 1
                nameLbl.Font = Enum.Font.GothamBold
                nameLbl.Text = item.label
                nameLbl.TextSize = 12
                nameLbl.TextColor3 = Theme.TextPrimary
                nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
                nameLbl.Parent = card

                local typeLbl = Instance.new("TextLabel")
                typeLbl.Position = UDim2.fromOffset(KrozUI.IsMobile and 64 or 68, 32)
                typeLbl.Size = UDim2.new(1, KrozUI.IsMobile and -122 or -130, 0, 14)
                typeLbl.BackgroundTransparency = 1
                typeLbl.Font = Enum.Font.Gotham
                typeLbl.Text = catSub
                typeLbl.TextSize = 10
                typeLbl.TextColor3 = Theme.TextMuted
                typeLbl.TextXAlignment = Enum.TextXAlignment.Left
                typeLbl.Parent = card

                local badge = Instance.new("TextLabel")
                badge.AnchorPoint = Vector2.new(1, 0.5)
                badge.Position = UDim2.new(1, -10, 0.5, 0)
                badge.Size = UDim2.fromOffset(50, 20)
                badge.BackgroundColor3 = Theme.AccentDark
                badge.Font = Enum.Font.GothamBold
                badge.Text = "ACTIVE"
                badge.TextSize = 9
                badge.TextColor3 = Theme.TextPrimary
                badge.Visible = false
                badge.ZIndex = 3
                badge.Parent = card
                mkCorner(badge, 6)
                mkStroke(badge, Theme.AccentBright, 1, 0.2)

                card.MouseButton1Click:Connect(function()
                    playUiClick(true)
                    if activeTab == "bat" then
                        Options.BatSkinSelect.Value = item.id
                    else
                        Options.KnifeSkinSelect.Value = item.id
                    end
                    if Options.SkinEnabled and Options.SkinEnabled.Value ~= true and Options.SkinEnabled.SetValue then
                        Options.SkinEnabled:SetValue(true, true)
                    end
                    updateLoadoutLabels()
                if KrozWin and KrozWin.Notify then
                        KrozWin:Notify({ Title = "VANDERLIN", Content = "Equipped: " .. item.label, Duration = 2 })
                    end
                end)

                table.insert(cardRefs, { id = item.id, card = card, stroke = stroke, badge = badge })
            end

            updateCardHighlights()
        end

        batTabBtn.MouseButton1Click:Connect(function()
            playUiClick(true)
            activeTab = "bat"
            rebuildGrid()
        end)
        knifeTabBtn.MouseButton1Click:Connect(function()
            playUiClick(true)
            activeTab = "knife"
            rebuildGrid()
        end)
        unequipBtn.MouseButton1Click:Connect(function()
            playUiClick(false)
            if activeTab == "bat" then
                Options.BatSkinSelect.Value = "None"
            else
                Options.KnifeSkinSelect.Value = "None"
            end
            updateLoadoutLabels()
        end)

        rebuildGrid()
        updateLockerDockPosition()
        return sg
    end

    local function syncSidePanelState()
        if not alive() then return end
        local wantOpen = (Options.SkinSidePanel and Options.SkinSidePanel.Value == true) and isMainUiOpen()
        if wantOpen then
            local sg = buildLockerGui()
            if sg then
                sg.DisplayOrder = ((KrozWin and KrozWin.MainGui and KrozWin.MainGui.DisplayOrder) or 100) + 5
                updateLockerDockPosition()
                if type(refreshPopupCards) == "function" then
                    pcall(refreshPopupCards)
                end
                setLockerVisible(true)
            end
        elseif lockerGui then
            setLockerVisible(false)
        end
    end

    trackConn({
        Disconnect = function()
            if lockerGui then
                pcall(function() lockerGui:Destroy() end)
                lockerGui = nil
                lockerWin = nil
            end
        end,
    })

    -- Loadout card on top, Cosmetic Engine controls below (distinct Vanderlin order)
    local loadoutSec = addSection(SkinsPage, "Active Loadout", "EQUIP", 1)
    if loadoutSec and loadoutSec.AddLabel then
        batStatusLbl = loadoutSec:AddLabel({ Text = "Bat Skin: None" })
        knifeStatusLbl = loadoutSec:AddLabel({ Text = "Knife Skin: None" })
    end
    addButton(loadoutSec, {
        Title = "Unequip All Cosmetics",
        Danger = true,
        Callback = function()
            Options.BatSkinSelect.Value = "None"
            Options.KnifeSkinSelect.Value = "None"
            updateLoadoutLabels()
        end,
    })

    local skinSec = addSection(SkinsPage, "Cosmetic Engine", "3D", 2)
    addToggle(skinSec, "SkinEnabled", {
        Title = "Enable Weapon Cosmetics",
        Description = "Applies custom 3D models, kill feed & finisher effects",
        Default = false,
    })
    addToggle(skinSec, "SkinSidePanel", {
        Title = "3D Armory Viewer",
        Description = "Opens interactive 3D weapon preview beside the hub",
        Default = false,
    })
    addToggle(skinSec, "HideOtherSkinFx", {
        Title = "Solo VFX Only",
        Description = "Suppresses cosmetic effects from other players",
        Default = false,
    })
    addDropdown(skinSec, "SkinVfxTheme", {
        Title = "Finisher VFX Palette",
        Options = { "Auto (Match Skin)", "firered", "purple", "novavenom", "None" },
        Default = "Auto (Match Skin)",
    })
    addButton(skinSec, {
        Title = "Re-dock 3D Viewer",
        Callback = function()
            lockerUserDragged = false
            syncSidePanelState()
        end,
    })

    if Options.SkinSidePanel then
        Options.SkinSidePanel:OnChanged(function()
            syncSidePanelState()
        end)
    end

    local lastUiOpen = nil
    local lastMfPos = nil
    local lastMfSize = nil
    task.spawn(function()
        while alive() do
            task.wait(0.35)
            if not alive() then break end
            local sideOn = Options.SkinSidePanel and Options.SkinSidePanel.Value == true
            local uiOpen = isMainUiOpen()

            if uiOpen ~= lastUiOpen then
                lastUiOpen = uiOpen
                local mf = getMainFrame()
                lastMfPos = mf and mf.AbsolutePosition or nil
                lastMfSize = mf and mf.AbsoluteSize or nil
                syncSidePanelState()
            elseif sideOn and uiOpen and not lockerUserDragged then
                local mf = getMainFrame()
                local curPos = mf and mf.AbsolutePosition or nil
                local curSize = mf and mf.AbsoluteSize or nil
                if curPos ~= lastMfPos or curSize ~= lastMfSize then
                    lastMfPos = curPos
                    lastMfSize = curSize
                    updateLockerDockPosition()
                end
            end
        end
    end)

    task.defer(syncSidePanelState)
    -- Mirror equipped skins into Vanderlin Config Manager so Save/Load restores skins too
    if Win and type(Win.Options) == "table" then
        Win.Options["BatSkinSelect"] = {
            Value = "None",
            _fireArg = true,
            SetValue = function(_, v)
                Options.BatSkinSelect.Value = tostring(v or "None")
                updateLoadoutLabels()
                if rebuildGrid then rebuildGrid() end
            end,
        }
        Win.Options["KnifeSkinSelect"] = {
            Value = "None",
            _fireArg = true,
            SetValue = function(_, v)
                Options.KnifeSkinSelect.Value = tostring(v or "None")
                updateLoadoutLabels()
                if rebuildGrid then rebuildGrid() end
            end,
        }
        local _origUpdateLoadout = updateLoadoutLabels
        updateLoadoutLabels = function()
            Win.Options["BatSkinSelect"].Value = tostring(Options.BatSkinSelect and Options.BatSkinSelect.Value or "None")
            Win.Options["KnifeSkinSelect"].Value = tostring(Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value or "None")
            _origUpdateLoadout()
        end
    end
    updateLoadoutLabels()
end

-- Shared target validation (Players + SaimaiBots + SaimaiDummies)
local function isModelValidTarget(model, allowHealing)
    if not model or not model:IsA("Model") or not model.Parent then return false end
    if model == LocalPlayer.Character then return false end
    local head = model:FindFirstChild("Head")
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not (head and head:IsA("BasePart") and hum and hum.Health > 0) then
        return false
    end
    if not allowHealing and model:GetAttribute("SaimaiHealing") == true and model:GetAttribute("SaimaiHealFreeMove") ~= true then
        return false
    end
    local plr = Players:GetPlayerFromCharacter(model)
    if plr then
        if plr == LocalPlayer then return false end
        if plr:GetAttribute("SaimaiDead") == true
            or plr:GetAttribute("SaimaiSpawnProtected") == true
            or plr:GetAttribute("SaimaiGod") == true then
            return false
        end
    end
    return true
end

local candidateListCache = {}
local cachedCandBots = nil
local cachedCandDummies = nil
local nextCandFolderScanAt = 0

local function collectCandidateModels(includePlayers, includeBots)
    table.clear(candidateListCache)
    if includePlayers then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                candidateListCache[#candidateListCache + 1] = p.Character
            end
        end
    end
    if includeBots then
        local nowT = os.clock()
        if nowT >= nextCandFolderScanAt then
            nextCandFolderScanAt = nowT + 2.0
            cachedCandBots = workspace:FindFirstChild("SaimaiBots")
            cachedCandDummies = workspace:FindFirstChild("SaimaiDummies")
        end
        if cachedCandBots and cachedCandBots.Parent then
            for _, child in ipairs(cachedCandBots:GetChildren()) do
                candidateListCache[#candidateListCache + 1] = child
            end
        end
        if cachedCandDummies and cachedCandDummies.Parent then
            for _, child in ipairs(cachedCandDummies:GetChildren()) do
                candidateListCache[#candidateListCache + 1] = child
            end
        end
    end
    return candidateListCache
end

local cachedSaimaiCamFn = nil
local nextCamFnScanAt = 0

local function getSaimaiCameraFn()
    if cachedSaimaiCamFn then return cachedSaimaiCamFn end
    local nowT = os.clock()
    if nowT < nextCamFnScanAt then return nil end
    nextCamFnScanAt = nowT + 2.0
    if type(getconnections) ~= "function" or type(debug) ~= "table" or type(debug.getinfo) ~= "function" then
        return nil
    end
    local cr = ReplicatedStorage:FindFirstChild("CombatRemote")
    if not cr then return nil end
    pcall(function()
        for _, conn in ipairs(getconnections(cr.OnClientEvent)) do
            local fn = conn.Function
            if fn then
                local info = debug.getinfo(fn)
                if info and type(info.source) == "string" and info.source:find("SaimaiCamera", 1, true) then
                    cachedSaimaiCamFn = fn
                    break
                end
            end
        end
    end)
    return cachedSaimaiCamFn
end


task.spawn(function()
-- Module 1: Bat Head Crit Assist (Hardened against server/client detection)
-- Matches SaimaiCamera checkLiveBatHeadCrit rules: per-clip v551 timing, HRP facing,
-- SaimaiHealing guard, SaimaiBat segment hitPt, u107.headCritSent sync, and consecutive-crit cap.
do
    local sentNonces = {}
    local sentNonceOrder = {}
    local lastCritSentAt = 0
    local lastCritPerTarget = setmetatable({}, { __mode = "k" })
    local consecutiveCrits = 0
    local CRIT_MODES = {
        Low  = { minInterval = 0.80, minTargetInterval = 1.00, maxConsec = 4, maxBatDist = 3.5, minVictimDot = 0.20,  delayMin = 0.008, delaySpan = 0.024 },
        Mid  = { minInterval = 0.55, minTargetInterval = 0.70, maxConsec = 5, maxBatDist = 4.4, minVictimDot = 0.185, delayMin = 0.005, delaySpan = 0.018 },
        High = { minInterval = 0.38, minTargetInterval = 0.48, maxConsec = 0, maxBatDist = 4.9, minVictimDot = 0.175, delayMin = 0.003, delaySpan = 0.012 },
    }
    local function getCritModeCfg()
        local m = Options.BatCritMode and Options.BatCritMode.Value
        local key = type(m) == "string" and string.match(m, "^(%a+)") or nil
        return CRIT_MODES[key] or CRIT_MODES.Mid
    end

    local BAT_CRIT_HIT_TIME = {
        BatRunAttack = 0.433,
        BatGroundSpot = 0.487,
        BatShortM180 = 0.546,
        BatShort180 = 0.592,
        BatShortM90 = 0.704,
        BatWalkAttack = 0.874,
        BatRunAttackLong = 1.027,
    }

    local EXCLUDED_CLIPS = {
        BatLow = true,
        BatCounterL = true,
        BatCounterR = true,
        BatAntiAs = true,
        BatCounterHitL = true,
        BatCounterHitR = true,
        BatIdle = true,
        BatWalk = true,
        BatRun = true,
        BatAimStand = true,
        BatAimIdle = true,
    }

    local CombatRemote = ReplicatedStorage:FindFirstChild("CombatRemote")
        or ReplicatedStorage:WaitForChild("CombatRemote", 10)

    local function findSaimaiCameraState(nonce)
        local fn = getSaimaiCameraFn()
        if not fn or type(debug) ~= "table" or type(debug.getupvalues) ~= "function" then return nil end
        local okUps, ups = pcall(debug.getupvalues, fn)
        if not okUps or type(ups) ~= "table" then return nil end
        for _, v in pairs(ups) do
            if type(v) == "table" and rawget(v, "swingNonce") == nonce then
                return v
            end
        end
        return nil
    end

    local function computeRealBatHitPt(myChar, myHrp, targetHead, maxBatDist)
        local headPos = targetHead.Position + Vector3.new(0, 0.02, 0)
        local bat = myChar and myChar:FindFirstChild("SaimaiBat")
        if bat then
            local handle = bat:FindFirstChild("Handle")
            local mid = bat:FindFirstChild("Mid") or bat:FindFirstChild("Barrel")
            local knob = bat:FindFirstChild("Knob") or bat:FindFirstChild("Butt") or bat:FindFirstChild("Barrel")
            if mid and mid:IsA("BasePart") and knob and knob:IsA("BasePart") then
                local ptA = (handle and handle:IsA("BasePart")) and handle.Position:Lerp(mid.Position, 0.5) or mid.Position
                local ptB = knob.Position
                local myPos = myHrp.Position
                if (ptA - myPos).Magnitude > 5.8 then ptA = myPos + (ptA - myPos).Unit * 5.8 end
                if (ptB - myPos).Magnitude > 5.8 then ptB = myPos + (ptB - myPos).Unit * 5.8 end
                local seg = ptB - ptA
                local segLenSq = seg:Dot(seg)
                local t = (segLenSq > 1e-6) and math.clamp((headPos - ptA):Dot(seg) / segLenSq, 0, 1) or 0
                local closest = ptA + seg * t
                local batDist = (headPos - closest).Magnitude
                if batDist <= maxBatDist then
                    if batDist <= 0.02 then
                        return headPos, batDist
                    end
                    return headPos + (closest - headPos).Unit * math.min(batDist, 0.85), batDist
                end
                return nil, batDist
            end
        end
        local rawDist = (headPos - myHrp.Position).Magnitude
        if rawDist > math.max(4.4, maxBatDist + 1.4) then return nil, rawDist end
        return headPos + Vector3.new((math.random() - 0.5) * 0.08, (math.random() - 0.5) * 0.06, (math.random() - 0.5) * 0.08), rawDist
    end

    local function findBestBatCritTarget(homingTarget, clip, modeCfg)
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myHrp then return nil, nil, nil end

        local isM180 = (clip == "BatShortM180")
        local is180 = (clip == "BatShort180") or isM180
        local maxRange = isM180 and 5.5 or 5.2
        local maxY = is180 and 3.8 or 1.95
        local minAttDot = isM180 and -0.37 or (is180 and -0.25 or 0.05)

        local hrpLook = Vector3.new(myHrp.CFrame.LookVector.X, 0, myHrp.CFrame.LookVector.Z)
        if hrpLook.Magnitude > 1e-4 then
            hrpLook = hrpLook.Unit
        else
            hrpLook = Vector3.new(0, 0, -1)
        end

        local function scoreModel(model)
            if not isModelValidTarget(model) then return nil, nil, nil end
            if model:GetAttribute("SaimaiHealing") == true and model:GetAttribute("SaimaiHealFreeMove") ~= true then
                return nil, nil, nil
            end
            local tHrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            local head = model:FindFirstChild("Head")
            if not tHrp or not head or not head:IsA("BasePart") then return nil, nil, nil end

            local hrpDelta = tHrp.Position - myHrp.Position
            local flat = Vector3.new(hrpDelta.X, 0, hrpDelta.Z)
            local dist = flat.Magnitude
            if dist > maxRange or hrpDelta.Y < -2.4 or hrpDelta.Y > maxY then return nil, nil, nil end
            if dist > 0.15 and hrpLook:Dot(flat.Unit) < minAttDot then
                return nil, nil, nil
            end

            -- Match SaimaiCamera front-facing rule (v558 >= 0.173648) with mode safety margin
            local headLook = Vector3.new(head.CFrame.LookVector.X, 0, head.CFrame.LookVector.Z)
            if headLook.Magnitude > 0.001 then
                local toAttacker = Vector3.new(myHrp.Position.X - tHrp.Position.X, 0, myHrp.Position.Z - tHrp.Position.Z)
                if toAttacker.Magnitude > 0.1 and headLook.Unit:Dot(toAttacker.Unit) < modeCfg.minVictimDot then
                    return nil, nil, nil
                end
            end

            local hitPt = computeRealBatHitPt(myChar, myHrp, head, modeCfg.maxBatDist)
            if not hitPt then return nil, nil, nil end
            return dist, head, hitPt
        end

        if typeof(homingTarget) == "Instance" and homingTarget:IsA("Model") then
            local d, h, pt = scoreModel(homingTarget)
            if d and h and pt then return homingTarget, h, pt end
        end

        local bestModel, bestHead, bestPt, bestDist = nil, nil, nil, math.huge
        local candidates = collectCandidateModels(true, true)
        for _, model in ipairs(candidates) do
            local d, h, pt = scoreModel(model)
            if d and d < bestDist then
                bestDist = d
                bestModel = model
                bestHead = h
                bestPt = pt
            end
        end
        return bestModel, bestHead, bestPt
    end

    if CombatRemote and CombatRemote:IsA("RemoteEvent") then
        trackConn(CombatRemote.OnClientEvent:Connect(function(cmd, data)
            if not alive() then return end
            if not (Options.BatCritEnabled and Options.BatCritEnabled.Value == true) then return end
            if cmd ~= "actionLock" or type(data) ~= "table" then return end
            if LocalPlayer:GetAttribute("SaimaiWeapon") ~= "bat" then return end

            local clip = type(data.rmClip) == "string" and data.rmClip or ""
            if string.sub(clip, 1, 3) ~= "Bat" or EXCLUDED_CLIPS[clip] then return end
            if string.sub(clip, 1, 6) == "BatAim" or string.sub(clip, -1) == "V" then return end

            local modeCfg = getCritModeCfg()
            local homingTarget = data.homingTarget
            local swingNonce = tonumber(data.swingNonce)
            if not swingNonce then return end
            if sentNonces[swingNonce] then return end
            if (os.clock() - lastCritSentAt) < modeCfg.minInterval then return end

            if modeCfg.maxConsec > 0 and consecutiveCrits >= modeCfg.maxConsec then
                consecutiveCrits = 0
                return
            end

            local chance = (Options.BatCritChance and tonumber(Options.BatCritChance.Value)) or 55
            if chance < 100 and math.random(1, 100) > chance then
                consecutiveCrits = 0
                return
            end

            -- Match SaimaiCamera v551 earliest legal crit time per clip
            local dur = tonumber(data.duration) or 1.4
            local homingDur = tonumber(data.homingDur) or (dur * 0.45)
            local origHitT = tonumber(data.origHitT) or BAT_CRIT_HIT_TIME[clip] or homingDur
            local minRef = math.min(origHitT, homingDur)
            local earliest = (clip == "BatShortM180" and math.max(0.06, minRef - 0.14))
                or (clip == "BatShort180" and math.max(0.05, minRef - 0.20))
                or math.max(0.06, minRef - 0.18)
            local hitDelay = math.clamp(earliest + modeCfg.delayMin + (math.random() * modeCfg.delaySpan), 0.10, dur * 0.85)

            local function tryFireBatCrit(allowRetry)
                if not alive() or not (Options.BatCritEnabled and Options.BatCritEnabled.Value == true) then return end
                if LocalPlayer:GetAttribute("SaimaiWeapon") ~= "bat" or LocalPlayer:GetAttribute("SaimaiDead") == true then return end
                if sentNonces[swingNonce] then return end

                local camState = findSaimaiCameraState(swingNonce)
                if not camState then return end
                if rawget(camState, "headCritSent") == true or rawget(camState, "meleeContactSent") == true then
                    return
                end

                local curModeCfg = getCritModeCfg()
                local nowT = os.clock()
                if (nowT - lastCritSentAt) < curModeCfg.minInterval then return end
                local targetModel, targetHead, realHitPt = findBestBatCritTarget(homingTarget, clip, curModeCfg)
                if targetModel and targetHead and realHitPt then
                    local lastOnTarget = lastCritPerTarget[targetModel]
                    if lastOnTarget and (nowT - lastOnTarget) < curModeCfg.minTargetInterval then return end

                    sentNonces[swingNonce] = true
                    table.insert(sentNonceOrder, swingNonce)
                    if #sentNonceOrder > 24 then
                        local oldest = table.remove(sentNonceOrder, 1)
                        sentNonces[oldest] = nil
                    end
                    lastCritSentAt = nowT
                    lastCritPerTarget[targetModel] = nowT
                    consecutiveCrits = consecutiveCrits + 1

                    -- Sync SaimaiCamera state BEFORE firing so the game never double-fires on this swingNonce
                    if camState then
                        pcall(function()
                            camState.headCritSent = true
                            local hMap = rawget(camState, "hitSentMap")
                            if type(hMap) == "table" then
                                hMap[targetModel] = true
                            end
                        end)
                    end

                    pcall(function()
                        CombatRemote:FireServer("batHeadCrit", {
                            target = targetModel,
                            swingNonce = swingNonce,
                            hitPt = realHitPt,
                        })
                    end)
                elseif allowRetry and (hitDelay + 0.045) < (dur * 0.82) then
                    task.delay(0.045, function()
                        tryFireBatCrit(false)
                    end)
                end
            end

            task.delay(hitDelay, function()
                tryFireBatCrit(true)
            end)
        end))
    end
end

end)

task.spawn(function()
-- Module 2: Knife Emo / Backstab Assist (Pure-Luau, Mobile-Safe, ClientGuard-Safe)
do
    local CombatRemote = ReplicatedStorage:FindFirstChild("CombatRemote")
        or ReplicatedStorage:WaitForChild("CombatRemote", 10)
    local actionLockUntil = 0
    local lastEmoAt = 0
    local lastEmoPerTarget = setmetatable({}, { __mode = "k" })
    local MIN_EMO_INTERVAL = 0.35
    local MIN_TARGET_EMO_INTERVAL = 0.55
    local backstabHighlight = nil
    local lastIndicatorModel = nil
    local cachedBotsFolder = workspace:FindFirstChild("SaimaiBots")
    local cachedDummiesFolder = workspace:FindFirstChild("SaimaiDummies")
    local nextFolderRefreshAt = 0
    local cachedMotorPlayer = nil
    local staggeredUntil = setmetatable({}, { __mode = "k" })

    local function isStaggerClipName(clip)
        if type(clip) ~= "string" or clip == "" then return false end
        return string.sub(clip, 1, 7) == "Stagger"
            or string.sub(clip, 1, 3) == "Dmg"
            or string.sub(clip, 1, 6) == "Recoil"
            or string.sub(clip, 1, 8) == "HitHeavy"
            or string.sub(clip, 1, 8) == "HitLight"
            or string.sub(clip, 1, 7) == "FistHit"
            or string.sub(clip, 1, 2) == "Ko"
            or string.find(clip, "CounterHit", 1, true) ~= nil
            or string.sub(clip, -1) == "V"
    end

    local function getModelActionClip(model)
        local attr = model:GetAttribute("Saimai_ActionAnim")
        if type(attr) == "string" and attr ~= "" then
            return attr
        end
        if not cachedMotorPlayer then
            local sh = ReplicatedStorage:FindFirstChild("Shared")
            local mod = sh and sh:FindFirstChild("SaimaiMotorPlayer")
            if mod then
                pcall(function() cachedMotorPlayer = require(mod) end)
            end
        end
        if cachedMotorPlayer then
            if type(cachedMotorPlayer.getLayerClipId) == "function" then
                local ok, clip = pcall(cachedMotorPlayer.getLayerClipId, model, "action")
                if ok and type(clip) == "string" and clip ~= "" then
                    return clip
                end
            end
            if type(cachedMotorPlayer.getActiveActionName) == "function" then
                local ok, clip = pcall(cachedMotorPlayer.getActiveActionName, model)
                if ok and type(clip) == "string" and clip ~= "" then
                    return clip
                end
            end
        end
        return ""
    end

    local function destroyIndicator()
        lastIndicatorModel = nil
        if backstabHighlight then
            pcall(function() backstabHighlight:Destroy() end)
            backstabHighlight = nil
        end
    end

    local function setIndicatorTarget(model)
        local indOn = Options.KnifeEmoIndicator and Options.KnifeEmoIndicator.Value == true
        local target = (not streamHidden and indOn and model) or nil
        if target == lastIndicatorModel then
            return
        end
        lastIndicatorModel = target

        if not target then
            if backstabHighlight then
                pcall(function() backstabHighlight.Enabled = false; backstabHighlight.Adornee = nil end)
            end
            return
        end
        if not backstabHighlight or not backstabHighlight.Parent then
            local hl = Instance.new("Highlight")
            hl.Name = "VanderlinExecHL"
            hl.FillColor = Color3.fromRGB(139, 92, 246)
            hl.OutlineColor = Color3.fromRGB(242, 240, 250)
            hl.FillTransparency = 0.65
            hl.OutlineTransparency = 0.1
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = (gethui and gethui()) or game:GetService("CoreGui")
            backstabHighlight = hl
        end
        backstabHighlight.Adornee = target
        backstabHighlight.Enabled = true
    end

    if CombatRemote and CombatRemote:IsA("RemoteEvent") then
        trackConn(CombatRemote.OnClientEvent:Connect(function(cmd, data)
            if not alive() then return end
            if cmd == "actionLock" and type(data) == "table" then
                local dur = tonumber(data.duration) or 0.55
                if Options.FastRecoveryEnabled and Options.FastRecoveryEnabled.Value == true then
                    local rawPct = (Options.FastRecoveryMult and tonumber(Options.FastRecoveryMult.Value)) or 145
                    if rawPct <= 5 then rawPct = rawPct * 100 end
                    dur = dur / math.clamp(rawPct / 100, 1.05, 2.00)
                end
                actionLockUntil = math.max(actionLockUntil, os.clock() + math.clamp(dur, 0.15, 0.65))
            elseif type(data) == "table" and typeof(data.model) == "Instance" and data.model ~= LocalPlayer.Character then
                if data.stop == true then
                    staggeredUntil[data.model] = nil
                elseif type(data.anim) == "string" and isStaggerClipName(data.anim) then
                    staggeredUntil[data.model] = os.clock() + 1.15
                end
            end
        end))
    end

    local emoCheckGeoNative = KROZ_NO_VM(function(myPos, tHrp, maxRangeSq, bestDistSq)
        local tPos = tHrp.Position
        local dy = tPos.Y - myPos.Y
        if dy > 2.8 or dy < -2.8 then return nil end
        local dx = tPos.X - myPos.X
        local dz = tPos.Z - myPos.Z
        local distSq = dx * dx + dz * dz
        if distSq < 0.12 or distSq > maxRangeSq or distSq >= bestDistSq then return nil end
        local invDist = 1 / math.sqrt(distSq)
        local isBehind = false
        local lv = tHrp.CFrame.LookVector
        local lx, lz = lv.X, lv.Z
        local lMagSq = lx * lx + lz * lz
        if lMagSq > 0.000001 then
            local invLook = 1 / math.sqrt(lMagSq)
            local dot = (lx * invLook) * (-dx * invDist) + (lz * invLook) * (-dz * invDist)
            isBehind = (dot <= -0.55)
        end
        return distSq, isBehind, Vector3.new(dx * invDist, 0, dz * invDist)
    end)

    local function findBestBackstabTarget(maxRange)
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not myHrp or not myHum or myHum.Health <= 0 then return nil, nil, nil end

        local myPos = myHrp.Position
        local maxRangeSq = maxRange * maxRange
        local bestModel, bestHrp, bestToTarget, bestDistSq = nil, nil, nil, math.huge

        local srvNow = workspace:GetServerTimeNow()
        local function evalModel(model)
            if not model or model == myChar then return end
            local tHrp = model:FindFirstChild("HumanoidRootPart")
            if not (tHrp and tHrp:IsA("BasePart")) then return end

            local distSq, isBehind, toTargetUnit = emoCheckGeoNative(myPos, tHrp, maxRangeSq, bestDistSq)
            if not distSq then return end

            if not isModelValidTarget(model, true) then return end
            if model:GetAttribute("SaimaiAiming") == true
                or model:GetAttribute("SaimaiRagdoll") == true
                or model:GetAttribute("SaimaiCarried") == true then
                return
            end

            local tHum = model:FindFirstChildOfClass("Humanoid")
            if not tHum or tHum.Health <= 0 then return end
            local stStart = tonumber(model:GetAttribute("SaimaiStaggerRevStart")) or 0
            local stUntil = tonumber(model:GetAttribute("SaimaiStaggerRevUntil")) or 0
            local isStaggered = ((staggeredUntil[model] or 0) > os.clock())
                or (stStart > 0 and stStart <= srvNow and srvNow <= stUntil)
                or isStaggerClipName(getModelActionClip(model))
            local isBusy = (model:GetAttribute("SaimaiReviving") == true)
                or (model:GetAttribute("SaimaiHealing") == true)
                or isStaggered

            -- Only trigger when genuinely Emo-eligible (strictly behind back, staggered, or reviving/healing)
            if isBehind or isBusy then
                bestDistSq = distSq
                bestModel = model
                bestHrp = tHrp
                bestToTarget = toTargetUnit
            end
        end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                evalModel(p.Character)
            end
        end

        local nowT = os.clock()
        if nowT >= nextFolderRefreshAt then
            nextFolderRefreshAt = nowT + 2.0
            cachedBotsFolder = workspace:FindFirstChild("SaimaiBots")
            cachedDummiesFolder = workspace:FindFirstChild("SaimaiDummies")
        end
        if cachedBotsFolder and cachedBotsFolder.Parent then
            for _, child in ipairs(cachedBotsFolder:GetChildren()) do
                evalModel(child)
            end
        end
        if cachedDummiesFolder and cachedDummiesFolder.Parent then
            for _, child in ipairs(cachedDummiesFolder:GetChildren()) do
                evalModel(child)
            end
        end

        return bestModel, bestHrp, bestToTarget
    end

    local nextCheckAt = 0
    local CHECK_INTERVAL = KrozUI.IsMobile and 0.06 or 0.04
    local emoConn = nil
    local function syncEmoConn()
        local autoOn = Options.KnifeEmoEnabled and Options.KnifeEmoEnabled.Value == true
        local indOn = Options.KnifeEmoIndicator and Options.KnifeEmoIndicator.Value == true
        if (autoOn or indOn) and alive() then
            if not emoConn then
                emoConn = trackConn(RunService.Heartbeat:Connect(function()
                    if not alive() then
                        if emoConn then pcall(function() emoConn:Disconnect() end) emoConn = nil end
                        return
                    end
                    local nowT = os.clock()
                    if nowT < nextCheckAt then return end
                    nextCheckAt = nowT + CHECK_INTERVAL

                    local autoOn = Options.KnifeEmoEnabled and Options.KnifeEmoEnabled.Value == true
                    local indOn = Options.KnifeEmoIndicator and Options.KnifeEmoIndicator.Value == true
                    if not autoOn and not indOn then
                        setIndicatorTarget(nil)
                        if emoConn then pcall(function() emoConn:Disconnect() end) emoConn = nil end
                        return
        end

        if LocalPlayer:GetAttribute("SaimaiWeapon") ~= "knife"
            or LocalPlayer:GetAttribute("SaimaiDead") == true
            or LocalPlayer:GetAttribute("SaimaiHealing") == true
            or LocalPlayer:GetAttribute("SaimaiRelaxSafe") == true then
            setIndicatorTarget(nil)
            return
        end

        -- Do not auto-backstab while RP automation (Auto Garden watering/planting, fishing, car stash) is running,
        -- otherwise nearby players/bots trigger a stray attack ("punches by itself" while planting).
        local rpBusyFn = g and g.KrozSaimaiRpAutoBusyFn
        if type(rpBusyFn) == "function" then
            local okBusy, rpBusy = pcall(rpBusyFn)
            if okBusy and rpBusy == true then
                setIndicatorTarget(nil)
                return
            end
        end

        if not indOn and (nowT < actionLockUntil or (nowT - lastEmoAt) < MIN_EMO_INTERVAL) then
            return
        end

        local maxRange = 4.60
        local targetModel, targetHrp, toTargetUnit = findBestBackstabTarget(maxRange)
        setIndicatorTarget(targetModel)

        if not autoOn or not targetModel or not targetHrp or not toTargetUnit then
            return
        end
        if nowT < actionLockUntil or (nowT - lastEmoAt) < MIN_EMO_INTERVAL then
            return
        end
        local lastOnTarget = lastEmoPerTarget[targetModel]
        if lastOnTarget and (nowT - lastOnTarget) < MIN_TARGET_EMO_INTERVAL then
            return
        end

        local myChar = LocalPlayer.Character
        if not myChar
            or myChar:GetAttribute("SaimaiAttacking") == true
            or myChar:GetAttribute("SaimaiRagdoll") == true then
            return
        end
        local myHrp = myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar:FindFirstChildOfClass("Humanoid")
        if not myHrp or not myHum or myHum.Health <= 0 then return end
        local st = myHum:GetState()
        if st == Enum.HumanoidStateType.Jumping
            or (myHum.FloorMaterial == Enum.Material.Air and math.abs(myHrp.AssemblyLinearVelocity.Y) > 8) then
            return
        end

        -- Skip if target is sprinting away fast near the edge of Emo range
        local tVel = targetHrp.AssemblyLinearVelocity
        local awaySpeed = tVel.X * toTargetUnit.X + tVel.Z * toTargetUnit.Z
        if awaySpeed > 4.0 then
            local adx = targetHrp.Position.X - myHrp.Position.X
            local adz = targetHrp.Position.Z - myHrp.Position.Z
            if (adx * adx + adz * adz) > (4.10 * 4.10) then
                return
            end
        end

        lastEmoAt = nowT
        lastEmoPerTarget[targetModel] = nowT

        -- Face target cleanly on XZ plane before sending stealth attack
        pcall(function()
            myHrp.CFrame = CFrame.lookAt(myHrp.Position, Vector3.new(targetHrp.Position.X, myHrp.Position.Y, targetHrp.Position.Z))
        end)

        pcall(function()
            CombatRemote:FireServer("autoEmoHold", {
                active = true,
                target = targetModel,
            })
            CombatRemote:FireServer("stance", {
                aiming = true,
                moving = false,
                stealth = true,
                locoMode = "stealthIdle",
            })
            CombatRemote:FireServer("attack", {
                moveState = "still",
                shiftHeld = false,
                rmbHeld = true,
                stealth = true,
                target = targetModel,
                spinDir = "",
                boostSpin = false,
                camLook = toTargetUnit,
                moveDir = toTargetUnit,
            })
        end)
        task.delay(0.12, function()
            if alive() and CombatRemote then
                pcall(function()
                    CombatRemote:FireServer("autoEmoHold", {
                        active = false,
                        target = nil,
                    })
                end)
            end
        end)
                end))
            end
        else
            setIndicatorTarget(nil)
            if emoConn then pcall(function() emoConn:Disconnect() end) emoConn = nil end
        end
    end
    if Options.KnifeEmoEnabled then Options.KnifeEmoEnabled:OnChanged(syncEmoConn) end
    if Options.KnifeEmoIndicator then Options.KnifeEmoIndicator:OnChanged(syncEmoConn) end
    syncEmoConn()

    trackConn({ Disconnect = destroyIndicator })
end
end)

-- Module 7: Client Weapon Skin & VFX (Shrink-Hide VisualMesh + Exact MeshAnchor Alignment + Kill/Emo-Only FX)
-- ClientGuard only flags Size > 10.5 & Transparency/MeshId changes; shrinking VisualMesh to 0.05 hides it cleanly!
do
    local skinFolder = nil
    local activeOverlay = nil
    local activeMainPart = nil
    local activeIsSinglePart = false
    local activeAxisRot = CFrame.identity
    local activeSkinKey = ""
    local activeOverlayWepType = nil
    local activeVfxKey = ""
    local origSizes = setmetatable({}, { __mode = "k" })
    local hiddenPart = nil

    local function restoreHiddenPart()
        if hiddenPart and hiddenPart.Parent then
            local orig = origSizes[hiddenPart]
            if orig then
                pcall(function() hiddenPart.Size = orig end)
            end
        end
        hiddenPart = nil
    end

    local function shrinkHidePart(part)
        if not part or not part:IsA("BasePart") then return end
        if hiddenPart and hiddenPart ~= part then
            restoreHiddenPart()
        end
        if not origSizes[part] then
            if part.Size.Magnitude > 0.2 then
                origSizes[part] = part.Size
            end
        end
        hiddenPart = part
        if part.Size.X > 0.06 or part.Size.Y > 0.06 or part.Size.Z > 0.06 then
            pcall(function() part.Size = Vector3.new(0.05, 0.05, 0.05) end)
        end
    end

    local function withLocalIdentity(fn)
        local prevId = nil
        if type(getthreadidentity) == "function" then
            local okId, id = pcall(getthreadidentity)
            if okId and type(id) == "number" then
                prevId = id
            end
        end
        if type(setthreadidentity) == "function" then
            pcall(setthreadidentity, 2)
        end
        local ok, r1, r2 = pcall(fn)
        if type(setthreadidentity) == "function" then
            pcall(setthreadidentity, prevId or 8)
        end
        if ok then
            return r1, r2
        end
        return nil
    end

    local function safeRequireLocal(mod)
        if not mod or not mod:IsA("ModuleScript") then return nil end
        local res = withLocalIdentity(function()
            return require(mod)
        end)
        if type(res) == "table" then
            return res
        end
        return nil
    end

    local function getSkinHitFx()
        local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
        return safeRequireLocal(rui and rui:FindFirstChild("SkinHitFx"))
    end

    local function getFivemSkinFx()
        local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
        return safeRequireLocal(rui and rui:FindFirstChild("FivemSkinFx"))
    end

    local function getXmasSkinFx()
        local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
        return safeRequireLocal(rui and rui:FindFirstChild("XmasSkinFx"))
    end

    local function getHakuroPassiveFx()
        local h = ReplicatedStorage:FindFirstChild("HAKURO_VFX")
        local eff = h and h:FindFirstChild("Effects")
        return safeRequireLocal(eff and eff:FindFirstChild("PassiveWeaponEffects"))
    end

    local function getHakuroImpactFx()
        local h = ReplicatedStorage:FindFirstChild("HAKURO_VFX")
        local eff = h and h:FindFirstChild("Effects")
        return safeRequireLocal(eff and eff:FindFirstChild("ImpactEffects"))
    end

    local function getHakuroVfxConfig()
        local h = ReplicatedStorage:FindFirstChild("HAKURO_VFX")
        local cfgFolder = h and h:FindFirstChild("Config")
        return safeRequireLocal(cfgFolder and cfgFolder:FindFirstChild("VFXConfig"))
    end

    local function getXmasFinisherModules()
        local xf = ReplicatedStorage:FindFirstChild("XmasFinisher")
        if not xf then return nil, nil end
        return safeRequireLocal(xf:FindFirstChild("FinisherFx")), safeRequireLocal(xf:FindFirstChild("Config"))
    end

    local function getCursedChainFinisherModules()
        local cf = ReplicatedStorage:FindFirstChild("CursedChainFinisher")
        if not cf then return nil, nil end
        return safeRequireLocal(cf:FindFirstChild("FinisherPlayer")), safeRequireLocal(cf:FindFirstChild("Config"))
    end

    local weaponSkinsMod = nil
    local function getWeaponSkinsMod()
        if weaponSkinsMod then return weaponSkinsMod end
        local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
        local res = safeRequireLocal(rui and rui:FindFirstChild("WeaponSkins"))
        if res then
            weaponSkinsMod = res
            return res
        end
        return nil
    end

    local function findWeaponSkinSpec(skinName, weaponType)
        if type(skinName) ~= "string" or skinName == "" or skinName == "None" then return nil, nil end
        local ws = getWeaponSkinsMod()
        local weaponsTbl = type(ws) == "table" and ws.Weapons
        if type(weaponsTbl) ~= "table" then return nil, nil end

        local order = {}
        if type(weaponType) == "string" and weaponsTbl[weaponType] then
            table.insert(order, weaponType)
        end
        for _, wt in ipairs({ "bat", "knife" }) do
            if wt ~= weaponType and weaponsTbl[wt] then
                table.insert(order, wt)
            end
        end

        for _, wt in ipairs(order) do
            local cat = weaponsTbl[wt]
            local skins = type(cat) == "table" and cat.Skins
            if type(skins) == "table" then
                for skinId, entry in pairs(skins) do
                    if type(entry) == "table" and entry.TemplateName == skinName then
                        return skinId, entry
                    end
                end
            end
        end
        return nil, nil
    end

    local resolveSkinFxKey

    local ourFxCallDepth = 0

    local function isOurModelOrOverlay(inst)
        if ourFxCallDepth > 0 then return true end
        if typeof(inst) ~= "Instance" then return false end
        if inst == activeOverlay then return true end
        if skinFolder and inst:IsDescendantOf(skinFolder) then return true end
        local myChar = LocalPlayer.Character
        if myChar and (inst == myChar or inst:IsDescendantOf(myChar)) then return true end
        return false
    end

    local origFxStore = (type(g) == "table" and g._KrozOrigSkinFx) or {}
    if type(g) == "table" and not g._KrozOrigSkinFx then
        g._KrozOrigSkinFx = origFxStore
    end

    local function shouldFilterOtherFx()
        return alive() and Options.HideOtherSkinFx and Options.HideOtherSkinFx.Value == true
    end

    local function installSkinFxFilter()
        local fx = getSkinHitFx()
        if type(fx) == "table" then
            if type(fx.play) == "function" and not origFxStore.skinPlay then
                origFxStore.skinPlay = fx.play
            end
            if type(fx.playHit) == "function" and not origFxStore.skinPlayHit then
                origFxStore.skinPlayHit = fx.playHit
            end
            if type(fx.trackWeapon) == "function" and not origFxStore.skinTrack then
                origFxStore.skinTrack = fx.trackWeapon
            end
            if origFxStore.skinPlay then
                pcall(function()
                    fx.play = function(p1, p2, p3, attacker, ...)
                        local myChar = LocalPlayer.Character
                        if shouldFilterOtherFx() and ourFxCallDepth <= 0 and not (myChar ~= nil and attacker == myChar) then
                            return nil
                        end
                        return origFxStore.skinPlay(p1, p2, p3, attacker, ...)
                    end
                end)
            end
            if origFxStore.skinPlayHit then
                pcall(function()
                    fx.playHit = function(p1, p2, p3, attacker, ...)
                        local myChar = LocalPlayer.Character
                        if shouldFilterOtherFx() and ourFxCallDepth <= 0 and not (myChar ~= nil and attacker == myChar) then
                            return nil
                        end
                        return origFxStore.skinPlayHit(p1, p2, p3, attacker, ...)
                    end
                end)
            end
            if origFxStore.skinTrack then
                pcall(function()
                    fx.trackWeapon = function(model, ...)
                        if shouldFilterOtherFx() and not isOurModelOrOverlay(model) then
                            return nil
                        end
                        return origFxStore.skinTrack(model, ...)
                    end
                end)
            end
        end

        local fFx = getFivemSkinFx()
        if type(fFx) == "table" then
            if type(fFx.play) == "function" and not origFxStore.fivemPlay then
                origFxStore.fivemPlay = fFx.play
            end
            if type(fFx.trackAura) == "function" and not origFxStore.fivemTrack then
                origFxStore.fivemTrack = fFx.trackAura
            end
            if origFxStore.fivemPlay then
                pcall(function()
                    fFx.play = function(...)
                        if shouldFilterOtherFx() and ourFxCallDepth <= 0 then
                            return nil
                        end
                        return origFxStore.fivemPlay(...)
                    end
                end)
            end
            if origFxStore.fivemTrack then
                pcall(function()
                    fFx.trackAura = function(model, ...)
                        if shouldFilterOtherFx() and not isOurModelOrOverlay(model) then
                            return nil
                        end
                        return origFxStore.fivemTrack(model, ...)
                    end
                end)
            end
        end

        local xFx = getXmasSkinFx()
        if type(xFx) == "table" and type(xFx.play) == "function" then
            if not origFxStore.xmasPlay then
                origFxStore.xmasPlay = xFx.play
            end
            if origFxStore.xmasPlay then
                pcall(function()
                    xFx.play = function(...)
                        if shouldFilterOtherFx() and ourFxCallDepth <= 0 then
                            return nil
                        end
                        return origFxStore.xmasPlay(...)
                    end
                end)
            end
        end

        local pwe = getHakuroPassiveFx()
        if type(pwe) == "table" then
            if type(pwe.isHakuro) == "function" then
                if not origFxStore.pweIsHakuro then
                    origFxStore.pweIsHakuro = pwe.isHakuro
                end
                if origFxStore.pweIsHakuro then
                    pcall(function()
                        pwe.isHakuro = function(inst)
                            if alive() and Options.SkinEnabled and Options.SkinEnabled.Value == true
                                and typeof(inst) == "Instance" and inst:IsA("Model") then
                                if inst == activeOverlay and string.sub(activeVfxKey or "", 1, 3) == "hk_" then
                                    return true
                                end
                                local myChar = LocalPlayer.Character
                                if myChar and inst.Parent == myChar then
                                    if inst.Name == "SaimaiBat" then
                                        local fk = resolveSkinFxKey and resolveSkinFxKey(Options.BatSkinSelect and Options.BatSkinSelect.Value, "bat")
                                        if fk and string.sub(fk, 1, 3) == "hk_" then
                                            return true
                                        end
                                    elseif inst.Name == "SaimaiKnife" then
                                        local fk = resolveSkinFxKey and resolveSkinFxKey(Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value, "knife")
                                        if fk and string.sub(fk, 1, 3) == "hk_" then
                                            return true
                                        end
                                    end
                                end
                            end
                            if shouldFilterOtherFx() and not isOurModelOrOverlay(inst) then
                                return false
                            end
                            return origFxStore.pweIsHakuro(inst)
                        end
                    end)
                end
            end

            if type(pwe.getRig) == "function" then
                if not origFxStore.pweGetRig then
                    origFxStore.pweGetRig = pwe.getRig
                end
                if origFxStore.pweGetRig then
                    pcall(function()
                        pwe.getRig = function(inst)
                            if alive() and Options.SkinEnabled and Options.SkinEnabled.Value == true
                                and activeOverlay and activeOverlay.Parent
                                and string.sub(activeVfxKey or "", 1, 3) == "hk_"
                                and typeof(inst) == "Instance" then
                                local myChar = LocalPlayer.Character
                                if myChar and inst.Parent == myChar and (inst.Name == "SaimaiBat" or inst.Name == "SaimaiKnife") then
                                    return origFxStore.pweGetRig(activeOverlay)
                                end
                            end
                            return origFxStore.pweGetRig(inst)
                        end
                    end)
                end
            end
        end
    end

    local lastStreakSyncKey = nil
    local function syncStreakSkinTiers(forceRestore, heldWeaponType)
        local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
        local ruiCfg = safeRequireLocal(rui and rui:FindFirstChild("Config"))
        local se = type(ruiCfg) == "table" and ruiCfg.StreakEffect
        if type(se) ~= "table" or type(se.SkinTiers) ~= "table" then return end
        if not origFxStore.streakTiers then
            origFxStore.streakTiers = se.Tiers
        end
        if not origFxStore.streakSkinTiers then
            origFxStore.streakSkinTiers = {}
            for k, v in pairs(se.SkinTiers) do
                origFxStore.streakSkinTiers[k] = v
            end
        end
        local function restoreSkinTiersTable()
            for k in pairs(se.SkinTiers) do
                if origFxStore.streakSkinTiers[k] == nil then
                    se.SkinTiers[k] = nil
                end
            end
            for k, v in pairs(origFxStore.streakSkinTiers) do
                se.SkinTiers[k] = v
            end
        end
        if forceRestore or not alive() or not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then
            lastStreakSyncKey = nil
            pcall(function()
                se.Tiers = origFxStore.streakTiers
                restoreSkinTiersTable()
            end)
            return
        end
        local wep = heldWeaponType
        if type(wep) ~= "string" or wep == "" then
            local char = LocalPlayer and LocalPlayer.Character
            wep = (char and char:GetAttribute("SaimaiWeapon")) or (LocalPlayer and LocalPlayer:GetAttribute("SaimaiWeapon")) or "bat"
        end
        wep = string.lower(tostring(wep))
        if wep ~= "bat" and wep ~= "knife" then
            wep = "bat"
        end
        local selSkin = (wep == "knife")
            and (Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value)
            or (Options.BatSkinSelect and Options.BatSkinSelect.Value)
        local skinId = (type(selSkin) == "string" and selSkin ~= "" and selSkin ~= "None")
            and select(1, findWeaponSkinSpec(selSkin, wep))
            or nil
        local realAttr = LocalPlayer and LocalPlayer:GetAttribute("SaimaiSkin_" .. wep)
        local syncKey = wep .. "|" .. tostring(skinId or "default") .. "|" .. tostring(realAttr or "")
        if syncKey == lastStreakSyncKey then
            return
        end
        lastStreakSyncKey = syncKey
        local targetTiers = (type(skinId) == "string" and origFxStore.streakSkinTiers[wep .. ":" .. skinId]) or origFxStore.streakTiers
        pcall(function()
            restoreSkinTiersTable()
            se.Tiers = targetTiers
            if type(realAttr) == "string" and realAttr ~= "" then
                se.SkinTiers[wep .. ":" .. realAttr] = targetTiers
            end
        end)
    end

    local function syncHakuroConfig(forceRestore, heldWeaponType)
        syncStreakSkinTiers(forceRestore, heldWeaponType)
        local cfg = getHakuroVfxConfig()
        if type(cfg) ~= "table" or type(cfg.Enabled) ~= "table" then return end
        if not origFxStore.hkEnabled then
            origFxStore.hkEnabled = {
                Attack = cfg.Enabled.Attack,
                Hit = cfg.Enabled.Hit,
                Kill = cfg.Enabled.Kill,
            }
        end
        local wantHakuro = false
        if not forceRestore and alive() and Options.SkinEnabled and Options.SkinEnabled.Value == true and resolveSkinFxKey then
            local batFx = resolveSkinFxKey(Options.BatSkinSelect and Options.BatSkinSelect.Value, "bat")
            local knifeFx = resolveSkinFxKey(Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value, "knife")
            if (batFx and string.sub(batFx, 1, 3) == "hk_") or (knifeFx and string.sub(knifeFx, 1, 3) == "hk_") then
                wantHakuro = true
            end
        end
        pcall(function()
            cfg.Enabled.Attack = origFxStore.hkEnabled.Attack
            cfg.Enabled.Hit = origFxStore.hkEnabled.Hit
            if wantHakuro then
                cfg.Enabled.Kill = true
            else
                cfg.Enabled.Kill = origFxStore.hkEnabled.Kill
            end
        end)
    end

    local function restoreSkinFxFilter()
        local fx = getSkinHitFx()
        if type(fx) == "table" then
            pcall(function()
                if origFxStore.skinPlay then fx.play = origFxStore.skinPlay end
                if origFxStore.skinPlayHit then fx.playHit = origFxStore.skinPlayHit end
                if origFxStore.skinTrack then fx.trackWeapon = origFxStore.skinTrack end
            end)
        end
        local fFx = getFivemSkinFx()
        if type(fFx) == "table" then
            pcall(function()
                if origFxStore.fivemPlay then fFx.play = origFxStore.fivemPlay end
                if origFxStore.fivemTrack then fFx.trackAura = origFxStore.fivemTrack end
            end)
        end
        local xFx = getXmasSkinFx()
        if type(xFx) == "table" and origFxStore.xmasPlay then
            pcall(function()
                xFx.play = origFxStore.xmasPlay
            end)
        end
        local pwe = getHakuroPassiveFx()
        if type(pwe) == "table" then
            pcall(function()
                if origFxStore.pweIsHakuro then pwe.isHakuro = origFxStore.pweIsHakuro end
                if origFxStore.pweGetRig then pwe.getRig = origFxStore.pweGetRig end
            end)
        end
        syncHakuroConfig(true)
    end

    installSkinFxFilter()
    if Options.HideOtherSkinFx then
        Options.HideOtherSkinFx:OnChanged(function(on)
            if on then
                installSkinFxFilter()
            end
        end)
    end

    resolveSkinFxKey = function(skinName, weaponType)
        local sel = Options.SkinVfxTheme and Options.SkinVfxTheme.Value or "Auto (Match Skin)"
        if sel == "None" then return nil, false end
        if sel == "firered" or sel == "purple" or sel == "novavenom" then return sel, false end

        local _, spec = findWeaponSkinSpec(skinName, weaponType)
        if spec and type(spec.HitFx) == "string" and spec.HitFx ~= "" then
            return spec.HitFx, (string.sub(spec.HitFx, 1, 3) == "fm_")
        end

        local low = string.lower(tostring(skinName or ""))
        if low:find("novavenom", 1, true) or low:find("venom", 1, true) then return "novavenom", false end
        if low:find("y2k", 1, true) then return "fm_y2k", true end
        if low:find("shadow", 1, true) or low:find("chain", 1, true) then return "fm_cursedchain", true end
        if low:find("chicken", 1, true) then return "fm_chicken", true end
        if low:find("hakuro", 1, true) then
            return "hk_hakuro", false
        end
        if low:find("xmas", 1, true) or low:find("snow", 1, true) then return "xmas", false end
        if low:find("purple", 1, true) then return "purple", false end
        if low:find("firered", 1, true) or low:find("saimai", 1, true) then return "firered", false end
        return "purple", false
    end

    local function destroyOverlay()
        if activeOverlay then
            pcall(function() activeOverlay:Destroy() end)
            activeOverlay = nil
        end
        activeMainPart = nil
        activeIsSinglePart = false
        activeAxisRot = CFrame.identity
        activeSkinKey = ""
        activeVfxKey = ""
        restoreHiddenPart()
    end

    local function ensureSkinFolder()
        if skinFolder and skinFolder.Parent then return skinFolder end
        local old = workspace:FindFirstChild("VanderlinArmoryFX")
        if old then pcall(function() old:Destroy() end) end
        local f = Instance.new("Folder")
        f.Name = "VanderlinArmoryFX"
        f.Parent = workspace
        skinFolder = f
        return f
    end

    local function buildOverlayModel(skinName, fxKey, isFivem, weaponType, origSize)
        if activeOverlay then
            pcall(function() activeOverlay:Destroy() end)
            activeOverlay = nil
        end
        activeMainPart = nil
        activeIsSinglePart = false
        activeAxisRot = CFrame.identity
        if not skinName or skinName == "None" then return nil end

        local models = ReplicatedStorage:FindFirstChild("SaimaiWeaponModels")
        local template = models and models:FindFirstChild(skinName)
        if not template then return nil end

        local modelName = (weaponType == "knife") and "SaimaiKnife" or "SaimaiBat"
        local model
        if template:IsA("BasePart") then
            model = Instance.new("Model")
            model.Name = modelName
            local part = template:Clone()
            part.Name = "VisualMesh"
            part.Anchored = true
            part.CanCollide = false
            part.CanQuery = false
            part.CanTouch = false
            part.CastShadow = false
            part.Parent = model
            model.PrimaryPart = part
            activeMainPart = part
            activeIsSinglePart = true
        elseif template:IsA("Model") then
            model = template:Clone()
            model.Name = modelName
            local mainP = model.PrimaryPart
            local largestP, largestVol = nil, -1
            local hasVisualMesh = false
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("BasePart") then
                    d.Anchored = true
                    d.CanCollide = false
                    d.CanQuery = false
                    d.CanTouch = false
                    d.CastShadow = false
                    if d.Name == "VisualMesh" then hasVisualMesh = true end
                    local vol = d.Size.X * d.Size.Y * d.Size.Z
                    if vol > largestVol then
                        largestVol = vol
                        largestP = d
                    end
                elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
                    if KrozUI.IsMobile then d.Enabled = false end
                elseif d:IsA("ParticleEmitter") then
                    if KrozUI.IsMobile and d.Rate > 10 then d.Rate = 10 end
                end
            end
            model.PrimaryPart = nil
            local targetVis = mainP or largestP
            if not hasVisualMesh and targetVis then
                targetVis.Name = "VisualMesh"
            end
            activeMainPart = targetVis
            activeIsSinglePart = false
        else
            return nil
        end

        local _, spec = findWeaponSkinSpec(skinName, weaponType)
        pcall(function()
            local appliedSpecSize = false
            if activeIsSinglePart and activeMainPart and spec and typeof(spec.BaseSize) == "Vector3" then
                activeMainPart.Size = spec.BaseSize * (tonumber(spec.MeshScale) or 1)
                appliedSpecSize = true
            end

            local bbCF, bbSize = model:GetBoundingBox()
            model.WorldPivot = bbCF

            local appliedSpecRot = false
            if activeIsSinglePart and spec then
                local pOff = (typeof(spec.PosOffset) == "Vector3") and spec.PosOffset or Vector3.zero
                local rDeg = (typeof(spec.RotOffsetDeg) == "Vector3") and spec.RotOffsetDeg or Vector3.zero
                if pOff.Magnitude > 0.001 or rDeg.Magnitude > 0.001 then
                    activeAxisRot = CFrame.new(pOff) * CFrame.fromEulerAnglesXYZ(math.rad(rDeg.X), math.rad(rDeg.Y), math.rad(rDeg.Z))
                    appliedSpecRot = true
                end
            end

            if not appliedSpecRot then
                if bbSize.Z > bbSize.Y and bbSize.Z > bbSize.X then
                    activeAxisRot = CFrame.Angles(math.rad(-90), 0, 0)
                elseif bbSize.X > bbSize.Y and bbSize.X > bbSize.Z then
                    activeAxisRot = CFrame.Angles(0, 0, math.rad(90))
                else
                    activeAxisRot = CFrame.identity
                end
            end

            if not appliedSpecSize then
                local refLen = nil
                if spec and typeof(spec.BaseSize) == "Vector3" then
                    local scaled = spec.BaseSize * (tonumber(spec.MeshScale) or 1)
                    refLen = math.max(scaled.X, scaled.Y, scaled.Z)
                end
                if not refLen or refLen <= 0.1 then
                    refLen = (origSize and typeof(origSize) == "Vector3" and math.max(origSize.X, origSize.Y, origSize.Z))
                        or ((weaponType == "bat") and 3.27 or 1.0)
                end
                local bbLen = math.max(bbSize.X, bbSize.Y, bbSize.Z, 0.1)
                local ratio = math.clamp(refLen / bbLen, 0.85, 2.0)
                if math.abs(ratio - 1) > 0.04 then
                    local curScale = 1
                    local okS, s = pcall(model.GetScale, model)
                    if okS and type(s) == "number" and s > 0.001 then
                        curScale = s
                    end
                    model:ScaleTo(curScale * ratio)
                    local bbCF2 = model:GetBoundingBox()
                    model.WorldPivot = bbCF2
                end
            end
        end)

        if fxKey then
            local isHakuroFx = (string.sub(fxKey, 1, 3) == "hk_")
            model:SetAttribute("WeaponSkin", isHakuroFx and "hakuro" or fxKey)
            model:SetAttribute("SkinHitFx", fxKey)
        end
        activeOverlay = model
        activeSkinKey = skinName
        activeVfxKey = fxKey or ""
        syncHakuroConfig(false, weaponType)
        model.Parent = ensureSkinFolder()

        if fxKey then
            withLocalIdentity(function()
                local fx = getSkinHitFx()
                if fx then
                    if type(fx.startWeaponArcs) == "function" then
                        pcall(fx.startWeaponArcs)
                    end
                    if type(fx.trackWeapon) == "function" then
                        pcall(fx.trackWeapon, model)
                    end
                end
                if isFivem then
                    local fFx = getFivemSkinFx()
                    if fFx and type(fFx.trackAura) == "function" then
                        pcall(fFx.trackAura, model)
                    end
                end
            end)
        end
        return model
    end

    pcall(function()
        local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
        local old = parentGui and parentGui:FindFirstChild("VanderlinVfxBorder")
        if old then old:Destroy() end
    end)

    local cachedWepChar = nil
    local cachedWepType = nil
    local cachedVisPart = nil
    local cachedAnchorPart = nil
    local overlayParked = false

    local function getHeldWeaponRef()
        local char = LocalPlayer.Character
        if not char or LocalPlayer:GetAttribute("SaimaiDead") == true then
            cachedWepChar = nil
            cachedWepType = nil
            cachedVisPart = nil
            cachedAnchorPart = nil
            return nil, nil, nil, nil
        end
        local wep = LocalPlayer:GetAttribute("SaimaiWeapon")
        if wep ~= "bat" and wep ~= "knife" then
            return nil, nil, nil, nil
        end
        local skinName = (wep == "bat")
            and (Options.BatSkinSelect and Options.BatSkinSelect.Value)
            or (Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value)
        if cachedWepChar == char and cachedWepType == wep and cachedAnchorPart and cachedAnchorPart.Parent then
            if cachedVisPart and not cachedVisPart.Parent then
                cachedVisPart = nil
            end
            return cachedVisPart, cachedAnchorPart, skinName, wep
        end
        local modelName = (wep == "bat") and "SaimaiBat" or "SaimaiKnife"
        local model = char:FindFirstChild(modelName)
        local vis = model and model:FindFirstChild("VisualMesh")
        local anchor = model and (model:FindFirstChild("MeshAnchor") or vis or model:FindFirstChild("Handle") or model:FindFirstChildWhichIsA("BasePart"))
        cachedWepChar = char
        cachedWepType = wep
        cachedVisPart = vis
        cachedAnchorPart = anchor
        return vis, anchor, skinName, wep
    end

    local lastOverlayAnchor = nil
    local lastOverlayCF = nil
    local activeWeld = nil
    local activeSubWelds = {}
    local nextMobileOverlayCheckAt = 0

    local function clearOverlayWelds()
        if activeWeld then
            pcall(function() activeWeld:Destroy() end)
            activeWeld = nil
        end
        for _, w in ipairs(activeSubWelds) do
            pcall(function() w:Destroy() end)
        end
        table.clear(activeSubWelds)
    end

    local function attachOverlayWeld(anchorPart)
        clearOverlayWelds()
        if not activeOverlay or not activeMainPart or not anchorPart or not anchorPart.Parent then return end
        local finalCF = anchorPart.CFrame * activeAxisRot
        if activeIsSinglePart then
            activeMainPart.CFrame = finalCF
        else
            pcall(activeOverlay.PivotTo, activeOverlay, finalCF)
        end
        for _, d in ipairs(activeOverlay:GetDescendants()) do
            if d:IsA("BasePart") then
                d.Massless = true
                d.Anchored = false
                if d ~= activeMainPart then
                    local w = Instance.new("WeldConstraint")
                    w.Part0 = activeMainPart
                    w.Part1 = d
                    w.Parent = activeMainPart
                    table.insert(activeSubWelds, w)
                end
            end
        end
        local mainW = Instance.new("WeldConstraint")
        mainW.Part0 = anchorPart
        mainW.Part1 = activeMainPart
        mainW.Parent = activeMainPart
        activeWeld = mainW
        lastOverlayAnchor = anchorPart
    end

    local function parkOverlay()
        clearOverlayWelds()
        if activeOverlay and activeOverlay.Parent then
            for _, d in ipairs(activeOverlay:GetDescendants()) do
                if d:IsA("BasePart") then
                    d.Anchored = true
                end
            end
            pcall(activeOverlay.PivotTo, activeOverlay, CFrame.new(0, -5000, 0))
        end
        lastOverlayAnchor = nil
        lastOverlayCF = nil
    end

    local function syncOverlayFrame(forceNow)
        local nowT = os.clock()
        if not forceNow and nowT < nextMobileOverlayCheckAt then return end
        nextMobileOverlayCheckAt = nowT + (KrozUI.IsMobile and 0.25 or 0.18)
        if not alive() or not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then
            if activeOverlay or hiddenPart then
                clearOverlayWelds()
                destroyOverlay()
            end
            overlayParked = false
            lastOverlayAnchor = nil
            lastOverlayCF = nil
            return
        end
        local visPart, anchorPart, skinName, weaponType = getHeldWeaponRef()
        if not anchorPart or not skinName or skinName == "None" then
            restoreHiddenPart()
            if activeOverlay and not overlayParked then
                overlayParked = true
                parkOverlay()
            end
            return
        end

        overlayParked = false
        if visPart then
            shrinkHidePart(visPart)
        end

        if activeSkinKey ~= skinName or activeOverlayWepType ~= weaponType or not activeOverlay or not activeOverlay.Parent then
            local fxKey, isFivem = resolveSkinFxKey(skinName, weaponType)
            activeOverlayWepType = weaponType
            syncStreakSkinTiers(false, weaponType)
            if activeSkinKey ~= skinName or activeVfxKey ~= (fxKey or "") or not activeOverlay or not activeOverlay.Parent then
                clearOverlayWelds()
                buildOverlayModel(skinName, fxKey, isFivem, weaponType, visPart and origSizes[visPart] or nil)
                lastOverlayAnchor = nil
                lastOverlayCF = nil
            end
        end
        if activeOverlay and activeOverlay.Parent then
            if not activeWeld or not activeWeld.Parent or activeWeld.Part0 ~= anchorPart or (activeMainPart and activeMainPart.Anchored) then
                attachOverlayWeld(anchorPart)
            end
        end
    end

    local overlayLoopRunning = false
    local overlaySeq = 0
    local function syncOverlayConn()
        local on = Options.SkinEnabled and Options.SkinEnabled.Value == true
        if on and alive() then
            syncOverlayFrame(true)
            if not overlayLoopRunning then
                overlayLoopRunning = true
                overlaySeq = overlaySeq + 1
                local mySeq = overlaySeq
                task.spawn(function()
                    while alive() and overlayLoopRunning and overlaySeq == mySeq do
                        if not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then break end
                        syncOverlayFrame(false)
                        -- Idle (no overlay / parked) does not need frequent wakeups; the
                        -- SaimaiWeapon attribute listener already syncs instantly on equip.
                        local idleWait = ((not activeOverlay) or overlayParked) and 0.65 or (KrozUI.IsMobile and 0.30 or 0.22)
                        task.wait(idleWait)
                    end
                    if overlaySeq == mySeq then
                        overlayLoopRunning = false
                    end
                end)
            end
        else
            overlayLoopRunning = false
            overlaySeq = overlaySeq + 1
            syncOverlayFrame(true)
        end
    end
    if LocalPlayer then
        trackConn(LocalPlayer:GetAttributeChangedSignal("SaimaiWeapon"):Connect(function()
            if alive() and Options.SkinEnabled and Options.SkinEnabled.Value == true then
                task.defer(function() syncOverlayFrame(true) end)
            end
        end))
        trackConn(LocalPlayer.CharacterAdded:Connect(function()
            cachedWepChar, cachedWepType, cachedVisPart, cachedAnchorPart = nil, nil, nil, nil
            if alive() and Options.SkinEnabled and Options.SkinEnabled.Value == true then
                task.delay(0.15, function() syncOverlayFrame(true) end)
            end
        end))
    end
    if Options.BatSkinSelect and Options.BatSkinSelect.OnChanged then
        Options.BatSkinSelect:OnChanged(function() syncOverlayFrame(true) end)
    end
    if Options.KnifeSkinSelect and Options.KnifeSkinSelect.OnChanged then
        Options.KnifeSkinSelect:OnChanged(function() syncOverlayFrame(true) end)
    end
    if Options.SkinEnabled then Options.SkinEnabled:OnChanged(syncOverlayConn) end
    syncOverlayConn()

    local function playKillOrEmoFx(fxKey, isFivem, pos)
        if not fxKey or typeof(pos) ~= "Vector3" then return end
        ourFxCallDepth = ourFxCallDepth + 1
        withLocalIdentity(function()
            if string.sub(fxKey, 1, 3) == "hk_" then
                local ie = getHakuroImpactFx()
                if ie and type(ie.play) == "function" then
                    ie.play(pos, {
                        isKill = true,
                        isMine = true,
                        attacker = LocalPlayer.Character,
                    })
                    return
                end
            elseif fxKey == "xmas" then
                local xFx = getXmasSkinFx()
                if xFx and type(xFx.play) == "function" then
                    xFx.play(pos, true)
                end
                local rui = ReplicatedStorage:FindFirstChild("RainbowUI")
                local dsFx = safeRequireLocal(rui and rui:FindFirstChild("XmasDeathScreenFx"))
                if type(dsFx) == "table" and type(dsFx.play) == "function" then
                    dsFx.play(3.2)
                end
                return
            elseif isFivem or string.sub(fxKey, 1, 3) == "fm_" then
                local fFx = getFivemSkinFx()
                if fFx and type(fFx.play) == "function" then
                    fFx.play(fxKey, pos, true, true)
                    return
                end
            end
            local fx = getSkinHitFx()
            if fx and type(fx.play) == "function" then
                fx.play(fxKey, pos, true, LocalPlayer.Character)
            end
        end)
        ourFxCallDepth = math.max(0, ourFxCallDepth - 1)
    end

    local lastSwingAt = 0
    local lastSwingFxKey = nil
    local lastSwingIsFivem = false
    local lastSwingTarget = nil
    local lastHitVictim = nil
    local lastHitVictimPos = nil
    local lastSwingFxConsumed = false
    local recentVictimFxAt = {}
    local lastAnyKillFxAt = 0
    local lastFinisherAt = 0
    local nextFinisherId = 950000

    for _, finName in ipairs({ "XmasFinisher", "CursedChainFinisher" }) do
        local finFolder = ReplicatedStorage:FindFirstChild(finName)
        local finEv = finFolder and finFolder:FindFirstChild("FinisherEvent")
        if finEv and finEv:IsA("RemoteEvent") then
            trackConn(finEv.OnClientEvent:Connect(function(cmd, payload)
                if not alive() or cmd ~= "play" or type(payload) ~= "table" then return end
                local myChar = LocalPlayer.Character
                local myUid = LocalPlayer and LocalPlayer.UserId
                if payload.killer == myChar or (myUid and payload.killerUserId == myUid) then
                    lastFinisherAt = os.clock()
                end
            end))
        end
    end

    local function maybePlayBatFinisher(fxKey, victimModel, victimUid, playPos)
        if not alive() then return end
        if not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then return end
        if fxKey ~= "xmas" and fxKey ~= "fm_cursedchain" then return end
        if typeof(victimModel) ~= "Instance" or not victimModel:IsA("Model") or not victimModel.Parent then return end

        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myHrp or typeof(playPos) ~= "Vector3" then return end

        -- Match real game Trigger.MaxDistance (30 studs)
        if (playPos - myHrp.Position).Magnitude > 30 then return end

        -- Match real game Trigger.MinStreak (5) & Trigger.KillerCooldown (6s)
        local streak = tonumber(LocalPlayer and LocalPlayer:GetAttribute("SaimaiKillStreak")) or 0
        if streak < 5 then return end

        local nowT = os.clock()
        if (nowT - lastFinisherAt) < 6 then return end

        if fxKey == "xmas" then
            local fFx, fCfg = getXmasFinisherModules()
            if fFx and type(fFx.play) == "function" then
                lastFinisherAt = nowT
                withLocalIdentity(function()
                    fFx.play((fCfg and fCfg.Variant) or "Globe", victimModel, myChar, (fCfg and fCfg.Style) or "Combo")
                end)
            end
        elseif fxKey == "fm_cursedchain" then
            local fPlayer, _ = getCursedChainFinisherModules()
            if fPlayer and type(fPlayer.play) == "function" then
                lastFinisherAt = nowT
                nextFinisherId = nextFinisherId + 1
                local resolvedUid = tonumber(victimUid)
                if not resolvedUid then
                    local vPlr = Players:GetPlayerFromCharacter(victimModel)
                    resolvedUid = (vPlr and vPlr.UserId) or 0
                end
                withLocalIdentity(function()
                    fPlayer.play({
                        id = nextFinisherId,
                        victim = victimModel,
                        killer = myChar,
                        killerUserId = LocalPlayer and LocalPlayer.UserId or 0,
                        victimUserId = resolvedUid,
                        t0 = workspace:GetServerTimeNow(),
                    })
                end)
            end
        end
    end

    local HIT_SFX_NAMES = {
        batHit = true,
        batHeadCrit = true,
        knifeStab = true,
        knifeStabHeavy = true,
    }

    local function getVictimDedupKey(victimModel, victimUid)
        local uid = tonumber(victimUid)
        if uid and uid > 0 then
            return "u:" .. tostring(uid)
        end
        if typeof(victimModel) == "Instance" then
            local plr = Players:GetPlayerFromCharacter(victimModel)
            if plr and plr.UserId > 0 then
                return "u:" .. tostring(plr.UserId)
            end
            return "m:" .. victimModel.Name
        end
        return nil
    end

    local function triggerVictimKillFx(fxKey, isFivem, pos, victimModel, victimUid)
        if not fxKey or typeof(pos) ~= "Vector3" then return false end
        local key = getVictimDedupKey(victimModel, victimUid)
        local nowT = os.clock()
        if key and recentVictimFxAt[key] and (nowT - recentVictimFxAt[key]) < 1.25 then
            return false
        end
        if not key and (nowT - lastAnyKillFxAt) < 0.25 then
            return false
        end
        if key then
            recentVictimFxAt[key] = nowT
        end
        lastAnyKillFxAt = nowT
        playKillOrEmoFx(fxKey, isFivem, pos)
        if fxKey == "xmas" or fxKey == "fm_cursedchain" then
            task.delay(0.12, function()
                maybePlayBatFinisher(fxKey, victimModel, victimUid, pos)
            end)
        end
        return true
    end

    local CombatRemote = ReplicatedStorage:FindFirstChild("CombatRemote")
    if CombatRemote and CombatRemote:IsA("RemoteEvent") then
        trackConn(CombatRemote.OnClientEvent:Connect(function(cmd, data)
            if not alive() then return end
            if not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then return end

            if cmd == "combatSfx" and type(data) == "table" and HIT_SFX_NAMES[data.sfx] then
                local hitPos = (typeof(data.pos) == "Vector3" and data.pos)
                    or (typeof(data.part) == "Instance" and data.part:IsA("BasePart") and data.part.Position)
                if not hitPos then return end

                local victimModel = (typeof(data.part) == "Instance") and data.part:FindFirstAncestorOfClass("Model") or nil
                local myChar = LocalPlayer.Character
                if victimModel and myChar and (victimModel == myChar or victimModel:IsDescendantOf(myChar)) then return end
                if victimModel and not victimModel:FindFirstChildOfClass("Humanoid") then
                    -- If hit landed on a weapon/accessory Model inside a character, climb up to the character Model
                    local parentModel = victimModel.Parent and victimModel.Parent:FindFirstAncestorOfClass("Model")
                    if parentModel then
                        victimModel = parentModel
                    end
                end
                if victimModel and myChar and (victimModel == myChar or victimModel:IsDescendantOf(myChar)) then return end

                local isOurs = (myChar ~= nil and data.hby == myChar) or (LocalPlayer ~= nil and data.hby == LocalPlayer)
                if not isOurs and data.hby == nil and (os.clock() - lastSwingAt) <= 1.5 then
                    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if myHrp and (hitPos - myHrp.Position).Magnitude <= 18 then
                        isOurs = true
                    end
                end
                if not isOurs then return end

                local _, _, skinName, weaponType = getHeldWeaponRef()
                syncStreakSkinTiers(false, weaponType)
                local fxKey, isFivem = resolveSkinFxKey(skinName, weaponType)
                if not fxKey then
                    fxKey = lastSwingFxKey
                    isFivem = lastSwingIsFivem
                end
                if not fxKey then return end

                if victimModel and victimModel.Parent and victimModel:FindFirstChildOfClass("Humanoid") then
                    lastHitVictim = victimModel
                    lastHitVictimPos = hitPos
                    local hum = victimModel:FindFirstChildOfClass("Humanoid")
                    local plr = Players:GetPlayerFromCharacter(victimModel)
                    local function tryFireVictimKill()
                        if not alive() or not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then return true end
                        if not victimModel.Parent then return true end
                        local isDeadNow = (hum and hum.Health <= 0) or (plr and plr:GetAttribute("SaimaiDead") == true)
                        if isDeadNow then
                            lastSwingFxConsumed = true
                            local vHrp = victimModel:FindFirstChild("HumanoidRootPart")
                            local playPos = (vHrp and vHrp.Position) or lastHitVictimPos or hitPos
                            triggerVictimKillFx(fxKey, isFivem, playPos, victimModel, plr and plr.UserId or nil)
                            return true
                        end
                        return false
                    end
                    if not tryFireVictimKill() and hum then
                        local c1, c2, c3
                        local done = false
                        local function cleanupWatch()
                            if done then return end
                            done = true
                            if c1 then pcall(function() c1:Disconnect() end) end
                            if c2 then pcall(function() c2:Disconnect() end) end
                            if c3 then pcall(function() c3:Disconnect() end) end
                        end
                        local function onKillSignal()
                            if tryFireVictimKill() then cleanupWatch() end
                        end
                        c1 = hum.Died:Connect(onKillSignal)
                        c2 = hum.HealthChanged:Connect(function(hp)
                            if hp <= 0 then onKillSignal() end
                        end)
                        if plr then
                            c3 = plr:GetAttributeChangedSignal("SaimaiDead"):Connect(onKillSignal)
                        end
                        task.delay(1.6, cleanupWatch)
                    end
                end
                return
            end

            if cmd ~= "actionLock" or type(data) ~= "table" then return end

            local clip = type(data.rmClip) == "string" and data.rmClip or ""
            local isOurSwing = (string.sub(clip, 1, 3) == "Bat") or (string.sub(clip, 1, 5) == "Knife")
            if not isOurSwing then return end

            local _, _, skinName, weaponType = getHeldWeaponRef()
            local fxKey, isFivem = resolveSkinFxKey(skinName, weaponType)
            if not fxKey then return end

            lastSwingAt = os.clock()
            lastSwingFxKey = fxKey
            lastSwingIsFivem = isFivem
            lastSwingTarget = (typeof(data.homingTarget) == "Instance" and data.homingTarget:IsA("Model")) and data.homingTarget or nil
            lastSwingFxConsumed = false

            -- Trigger FX immediately on Emo / Stealth Kill / Execute animations
            if string.sub(clip, 1, 16) == "KnifeStealthKill" or string.sub(clip, 1, 9) == "KnifeExec" then
                lastSwingFxConsumed = true
                local hitTarget = lastSwingTarget
                task.delay(0.45, function()
                    if not alive() or not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then return end
                    if LocalPlayer:GetAttribute("SaimaiDead") == true then return end
                    local playPos = nil
                    if hitTarget and hitTarget.Parent then
                        local tHrp = hitTarget:FindFirstChild("HumanoidRootPart")
                        if tHrp then playPos = tHrp.Position end
                    end
                    if not playPos then
                        local myChar = LocalPlayer.Character
                        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                        if myHrp then
                            playPos = myHrp.Position + myHrp.CFrame.LookVector * 3
                        end
                    end
                    if playPos then
                        triggerVictimKillFx(fxKey, isFivem, playPos, hitTarget, nil)
                    end
                end)
            end
        end))
    end

    if Options.SkinEnabled then
        Options.SkinEnabled:OnChanged(function(on)
            syncHakuroConfig(not on)
            if not on then
                destroyOverlay()
            end
        end)
    end
    task.defer(function()
        syncHakuroConfig(false)
    end)
    if LocalPlayer then
        trackConn(LocalPlayer:GetAttributeChangedSignal("SaimaiWeapon"):Connect(function()
            if alive() then
                syncStreakSkinTiers(false)
            end
        end))
    end

    local kfHookEntries = {}
    do
        local kfRem = ReplicatedStorage:FindFirstChild("SaimaiKillFeedRemote")
        if kfRem and kfRem:IsA("RemoteEvent") and type(getconnections) == "function" then
            local savedConns = (type(g) == "table" and g._KrozOrigKfConns) or nil
            if not savedConns then
                savedConns = {}
                pcall(function()
                    for _, conn in ipairs(getconnections(kfRem.OnClientEvent)) do
                        local fn = conn.Function
                        if fn then
                            local info = debug and debug.getinfo and debug.getinfo(fn)
                            if info and type(info.source) == "string" and info.source:find("KillFeed", 1, true) then
                                table.insert(savedConns, { conn = conn, fn = fn })
                            end
                        end
                    end
                end)
                if type(g) == "table" and #savedConns > 0 then
                    g._KrozOrigKfConns = savedConns
                end
            end
            for _, entry in ipairs(savedConns) do
                table.insert(kfHookEntries, entry)
                pcall(function() entry.conn:Disable() end)
            end
            local function handleKillFeedFx(payload)
                if type(payload) ~= "table" or not alive() then return end
                if not (Options.SkinEnabled and Options.SkinEnabled.Value == true) then return end
                if not (LocalPlayer and LocalPlayer.UserId) then return end
                if tonumber(payload.killerUid) ~= LocalPlayer.UserId then return end
                if tonumber(payload.victimUid) == LocalPlayer.UserId then return end

                local rawWep = type(payload.weapon) == "string" and string.lower(payload.weapon) or nil
                local wep = (rawWep == "knife" or rawWep == "bat") and rawWep or nil
                if not wep then
                    local _, _, _, heldType = getHeldWeaponRef()
                    if heldType == "knife" or heldType == "bat" then
                        wep = heldType
                    end
                end
                local fxKey, isFivem = nil, false
                if wep then
                    local selSkin = (wep == "knife")
                        and (Options.KnifeSkinSelect and Options.KnifeSkinSelect.Value)
                        or (Options.BatSkinSelect and Options.BatSkinSelect.Value)
                    local skinId = select(1, findWeaponSkinSpec(selSkin, wep))
                    if type(skinId) == "string" and skinId ~= "" and skinId ~= "default" then
                        payload.skin = skinId
                    end
                    fxKey, isFivem = resolveSkinFxKey(selSkin, wep)
                elseif lastSwingFxKey and (os.clock() - lastSwingAt) <= 3.0 then
                    fxKey = lastSwingFxKey
                    isFivem = lastSwingIsFivem
                end
                if fxKey then
                    local vUid = tonumber(payload.victimUid)
                    local vPlr = (vUid and vUid > 0) and Players:GetPlayerByUserId(vUid) or nil
                    local vModel = (vPlr and vPlr.Character)
                        or (lastHitVictim and lastHitVictim.Parent and lastHitVictim)
                        or (lastSwingTarget and lastSwingTarget.Parent and lastSwingTarget)
                    local vHrp = vModel and vModel:FindFirstChild("HumanoidRootPart")
                    local playPos = (vHrp and vHrp.Position) or lastHitVictimPos
                    if not playPos then
                        local myChar = LocalPlayer.Character
                        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                        if myHrp then
                            playPos = myHrp.Position + myHrp.CFrame.LookVector * 4
                        end
                    end
                    if playPos then
                        triggerVictimKillFx(fxKey, isFivem, playPos, vModel, vUid)
                    end
                end
            end

            if #kfHookEntries > 0 then
                trackConn(kfRem.OnClientEvent:Connect(function(payload)
                    if type(payload) == "table" and alive() and Options.HideAllNames and Options.HideAllNames.Value == true then
                        local myUid = LocalPlayer and LocalPlayer.UserId
                        if type(payload.killerName) == "string" then
                            payload.killerName = (myUid and tonumber(payload.killerUid) == myUid) and "Hidden" or "Player"
                        end
                        if type(payload.victimName) == "string" then
                            payload.victimName = (myUid and tonumber(payload.victimUid) == myUid) and "Hidden" or "Player"
                        end
                    end
                    handleKillFeedFx(payload)
                    for _, entry in ipairs(kfHookEntries) do
                        withLocalIdentity(function()
                            entry.fn(payload)
                        end)
                    end
                end))
            else
                trackConn(kfRem.OnClientEvent:Connect(handleKillFeedFx))
            end
        end
    end

    trackConn({
        Disconnect = function()
            for _, entry in ipairs(kfHookEntries) do
                pcall(function() entry.conn:Enable() end)
            end
            restoreSkinFxFilter()
            destroyOverlay()
            if skinFolder then
                pcall(function() skinFolder:Destroy() end)
                skinFolder = nil
            end
        end,
    })
end

task.spawn(function()
-- Module 10: Auto Face Target (Smooth, Pure-Luau, Mobile-Safe, ClientGuard-Safe)
do
    local CombatRemote = ReplicatedStorage:FindFirstChild("CombatRemote")
        or ReplicatedStorage:WaitForChild("CombatRemote", 10)
    local faceTargetPart = nil
    local faceTargetHrp = nil
    local faceTargetModel = nil
    local faceUntil = 0
    local autoRotateOverridden = false

    local EXCLUDED_FACE_CLIPS = {
        BatCounterL = true,
        BatCounterR = true,
        BatAntiAs = true,
        BatCounterHitL = true,
        BatCounterHitR = true,
    }

    local function isFaceAttackClip(clip)
        if type(clip) ~= "string" or clip == "" then return false end
        if EXCLUDED_FACE_CLIPS[clip]
            or string.sub(clip, 1, 7) == "FistHit"
            or string.sub(clip, -1) == "V"
            or string.find(clip, "CounterHit", 1, true) ~= nil
            or string.sub(clip, 1, 16) == "KnifeStealthKill"
            or string.sub(clip, 1, 9) == "KnifeExec" then
            return false
        end
        return string.sub(clip, 1, 4) == "Fist"
            or string.sub(clip, 1, 3) == "Bat"
            or string.sub(clip, 1, 5) == "Knife"
    end

    local function restoreFaceAutoRotate()
        if not autoRotateOverridden then return end
        autoRotateOverridden = false
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function() hum.AutoRotate = true end)
        end
    end

    local FACE_ATTACK_HIT_TIME = {
        BatRunAttack = 0.433,
        BatGroundSpot = 0.487,
        BatShortM180 = 0.546,
        BatShort180 = 0.592,
        BatShortM90 = 0.704,
        BatWalkAttack = 0.874,
        BatRunAttackLong = 1.027,
    }

    -- "Boot" low-swing tech = Shift + strafe (A/D) while sprinting: the game's swing
    -- orientation depends on that input, so Aim Assist must not override facing for it.
    local function computeBootTrickInput()
        local char = LocalPlayer.Character
        if not char then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then return false end

        local shiftDown, strafeKey, forwardKey = false, false, false
        local okKeys, keys = pcall(function() return UserInputService:GetKeysPressed() end)
        if okKeys and type(keys) == "table" then
            for _, k in ipairs(keys) do
                local kc = k.KeyCode
                if kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.RightShift then
                    shiftDown = true
                elseif kc == Enum.KeyCode.A or kc == Enum.KeyCode.D then
                    strafeKey = true
                elseif kc == Enum.KeyCode.W or kc == Enum.KeyCode.S then
                    forwardKey = true
                end
            end
        end
        if shiftDown and strafeKey and not forwardKey then
            return true
        end

        if char:GetAttribute("Saimai_LocoAnim") == "LocoSprint" and hum.MoveDirection.Magnitude > 0.05 then
            local cam = workspace.CurrentCamera
            local camFwd = cam and cam.CFrame.LookVector or hrp.CFrame.LookVector
            local fwdFlat = Vector3.new(camFwd.X, 0, camFwd.Z)
            local moveFlat = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
            if fwdFlat.Magnitude > 0.01 and moveFlat.Magnitude > 0.01 then
                local fwdDot = math.abs(moveFlat.Unit:Dot(fwdFlat.Unit))
                if fwdDot < 0.35 then
                    return true
                end
            end
        end
        return false
    end

    -- Throttle per-frame key scan (was GetKeysPressed every RenderStep); result cached ~0.05s
    local bootTrickCacheAt = 0
    local bootTrickCacheVal = false
    local function isBootTrickInput()
        local nowB = os.clock()
        if nowB < bootTrickCacheAt then return bootTrickCacheVal end
        bootTrickCacheAt = nowB + 0.05
        local res = computeBootTrickInput()
        bootTrickCacheVal = res
        return res
    end

    local lastStickyModel = nil
    local lastStickyUntil = 0
    local nextFaceRescanAt = 0

    local function findBestFaceTarget(homingTarget, maxRange, fovDeg)
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        if not myHrp then return nil, nil end

        if typeof(homingTarget) == "Instance" and homingTarget:IsA("Model") and isModelValidTarget(homingTarget, true) then
            local tHrp = homingTarget:FindFirstChild("HumanoidRootPart")
            local tHead = homingTarget:FindFirstChild("Head")
            local aimPart = tHead or tHrp
            if tHrp and aimPart then
                local delta = aimPart.Position - myHrp.Position
                local dist = Vector3.new(delta.X, 0, delta.Z).Magnitude
                if math.abs(delta.Y) <= 5.0 and dist >= 0.2 and dist <= 14.5 then
                    lastStickyModel = homingTarget
                    lastStickyUntil = os.clock() + 1.2
                    return aimPart, tHrp, homingTarget
                end
            end
        end

        local cam = workspace.CurrentCamera
        local refLook = cam and cam.CFrame.LookVector or myHrp.CFrame.LookVector
        local lookFlat = Vector3.new(refLook.X, 0, refLook.Z)
        local lookUnit = (lookFlat.Magnitude > 0.001) and lookFlat.Unit or Vector3.new(0, 0, -1)
        local minDot = (fovDeg >= 360) and -2 or math.cos(math.rad(math.clamp(fovDeg * 0.5, 10, 180)))
        local nowT = os.clock()

        local function evalModel(m)
            if not isModelValidTarget(m, true) then return nil, nil, nil end
            local tHrp = m:FindFirstChild("HumanoidRootPart")
            local tHead = m:FindFirstChild("Head")
            local aimPart = tHead or tHrp
            if not tHrp or not aimPart then return nil, nil, nil end
            local delta = aimPart.Position - myHrp.Position
            if math.abs(delta.Y) > 4.8 then return nil, nil, nil end
            local flat = Vector3.new(delta.X, 0, delta.Z)
            local dist = flat.Magnitude
            if dist <= 0.2 or dist > maxRange then return nil, nil, nil end
            local dirUnit = flat.Unit
            local camDot = lookUnit:Dot(dirUnit)
            if minDot > -1.5 and camDot < minDot then return nil, nil, nil end

            local score = dist + (1 - camDot) * 9.0
            if m == lastStickyModel and nowT < lastStickyUntil and dist <= 8.5 then
                score = score - 2.5
            end
            return score, aimPart, tHrp
        end

        local bestModel, bestPart, bestHrp, bestScore = nil, nil, nil, math.huge
        for _, m in ipairs(collectCandidateModels(true, true)) do
            local sc, ap, hrp = evalModel(m)
            if sc and sc < bestScore then
                bestScore = sc
                bestModel = m
                bestPart = ap
                bestHrp = hrp
            end
        end
        if bestModel then
            lastStickyModel = bestModel
            lastStickyUntil = nowT + 1.2
        end
        return bestPart, bestHrp, bestModel
    end

    local cachedFaceCamFn, cachedFaceCamIdx, cachedFaceCamVal = nil, nil, nil
    local nextFaceCamValidateAt = 0
    local function syncCameraFaceState(goalDir, targetModel)
        if type(debug) ~= "table" or type(debug.getupvalues) ~= "function" then return end
        local fn = getSaimaiCameraFn()
        if not fn then return end
        pcall(function()
            local nowC = os.clock()
            local val = nil
            if fn == cachedFaceCamFn and nowC < nextFaceCamValidateAt then
                val = cachedFaceCamVal
            else
                if fn == cachedFaceCamFn and cachedFaceCamIdx and type(debug.getupvalue) == "function" then
                    local okU, upVal = pcall(debug.getupvalue, fn, cachedFaceCamIdx)
                    if okU and type(upVal) == "table" and type(rawget(upVal, "clip")) == "string" and rawget(upVal, "startRot") ~= nil then
                        val = upVal
                    else
                        cachedFaceCamIdx = nil
                    end
                end
                if not val then
                    local ups = debug.getupvalues(fn)
                    if type(ups) == "table" then
                        for idx, v in pairs(ups) do
                            if type(v) == "table" and type(rawget(v, "clip")) == "string" and rawget(v, "startRot") ~= nil then
                                cachedFaceCamFn, cachedFaceCamIdx = fn, idx
                                val = v
                                break
                            end
                        end
                    end
                end
                cachedFaceCamFn = fn
                cachedFaceCamVal = val
                nextFaceCamValidateAt = nowC + 0.10
            end
            if val and isFaceAttackClip(val.clip) then
                -- Allow homing & prevent boostFixedNorth/isNoHomingSpin from locking bat-lift/boost away from target
                if rawget(val, "isNoHomingSpin") == true then
                    val.isNoHomingSpin = false
                end
                if rawget(val, "boostFixedNorth") == true then
                    val.boostFixedNorth = false
                end
                if rawget(val, "homingTarget") == nil and targetModel and targetModel.Parent then
                    val.homingTarget = targetModel
                end
                if goalDir and goalDir.Magnitude > 0.01 then
                    local rot = CFrame.lookAt(Vector3.zero, goalDir)
                    if rawget(val, "useYaw") == true and type(rawget(val, "hitYaw")) == "number" then
                        rot = rot * CFrame.Angles(0, -math.rad(val.hitYaw), 0)
                    end
                    val.startLook = rot.LookVector
                    val.startRight = rot.RightVector
                    val.startRot = rot
                end
            end
        end)
    end

    local function beginPreFace()
        if not alive() then return end
        if not (Options.AutoFaceEnabled and Options.AutoFaceEnabled.Value == true) then return end
        if LocalPlayer:GetAttribute("SaimaiDead") == true
            or LocalPlayer:GetAttribute("SaimaiHealing") == true
            or LocalPlayer:GetAttribute("SaimaiReviving") == true then
            return
        end
        if isBootTrickInput() then
            faceTargetPart = nil
            faceTargetHrp = nil
            faceTargetModel = nil
            faceUntil = 0
            restoreFaceAutoRotate()
            return
        end
        local char = LocalPlayer.Character
        if not char or char:GetAttribute("SaimaiRagdoll") == true then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end

        local fov = (Options.AutoFaceFov and tonumber(Options.AutoFaceFov.Value)) or 140
        local targetPart, targetHrp, targetModel = findBestFaceTarget(nil, 13.8, fov)
        if targetPart and targetHrp then
            faceTargetPart = targetPart
            faceTargetHrp = targetHrp
            faceTargetModel = targetModel
            faceUntil = os.clock() + 0.42
        end
    end

    trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or (input.UserInputType == Enum.UserInputType.Gamepad1 and (input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonX)) then
            beginPreFace()
        end
    end))

    if KrozUI.IsMobile then
        trackConn(UserInputService.TouchTapInWorld:Connect(function(_, processedByUI)
            if not processedByUI then
                beginPreFace()
            end
        end))
    end

    if CombatRemote and CombatRemote:IsA("RemoteEvent") then
        trackConn(CombatRemote.OnClientEvent:Connect(function(cmd, data)
            if not alive() then return end
            if not (Options.AutoFaceEnabled and Options.AutoFaceEnabled.Value == true) then return end
            if cmd ~= "actionLock" or type(data) ~= "table" then return end
            if LocalPlayer:GetAttribute("SaimaiDead") == true
                or LocalPlayer:GetAttribute("SaimaiHealing") == true then
                return
            end

            local clip = type(data.rmClip) == "string" and data.rmClip or ""
            if not isFaceAttackClip(clip) then return end
            if isBootTrickInput() then
                faceTargetPart = nil
                faceTargetHrp = nil
                faceTargetModel = nil
                faceUntil = 0
                restoreFaceAutoRotate()
                return
            end

            local fov = (Options.AutoFaceFov and tonumber(Options.AutoFaceFov.Value)) or 140
            local targetPart, targetHrp, targetModel = findBestFaceTarget(data.homingTarget, 13.8, fov)
            if targetPart and targetHrp then
                local dur = tonumber(data.duration) or 0.55
                local hitT = math.min(FACE_ATTACK_HIT_TIME[clip] or dur, dur)
                faceTargetPart = targetPart
                faceTargetHrp = targetHrp
                faceTargetModel = targetModel
                faceUntil = os.clock() + math.clamp(hitT + 0.12, 0.32, math.max(0.32, dur))
                nextFaceRescanAt = os.clock() + 0.08
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local flat = Vector3.new(targetPart.Position.X - hrp.Position.X, 0, targetPart.Position.Z - hrp.Position.Z)
                    if flat.Magnitude > 0.2 then
                        syncCameraFaceState(flat.Unit, targetModel)
                    end
                end
            end
        end))
    end

    if Options.AutoFaceEnabled then
        Options.AutoFaceEnabled:OnChanged(function(on)
            if not on then
                faceTargetPart = nil
                faceTargetHrp = nil
                faceTargetModel = nil
                faceUntil = 0
                restoreFaceAutoRotate()
            end
        end)
    end

    local faceStepConn = KrozUI.IsMobile and RunService.Heartbeat or RunService.RenderStepped
    local faceConn = nil
    local autoFaceApplyNative = KROZ_NO_VM(function(hum, hrp, aimPart, targetHrp, dt)
        local rawFlat = Vector3.new(aimPart.Position.X - hrp.Position.X, 0, aimPart.Position.Z - hrp.Position.Z)
        local rawDist = rawFlat.Magnitude
        if rawDist > 14.5 then return 0, nil end
        if rawDist < 0.25 then return 1, nil end

        -- Distance-scaled lead using the aim part's own velocity (Head bobs during anims, HRP does not)
        local predLead = (rawDist > 2.5) and (0.06 + math.min(rawDist, 14.5) * 0.0042) or 0
        local velSrc = (aimPart and aimPart.Parent) and aimPart or targetHrp
        local vel = (predLead > 0 and velSrc and velSrc.Parent and velSrc.AssemblyLinearVelocity) or Vector3.zero
        local predPos = aimPart.Position + Vector3.new(vel.X, 0, vel.Z) * predLead
        local flat = Vector3.new(predPos.X - hrp.Position.X, 0, predPos.Z - hrp.Position.Z)
        if flat.Magnitude < 0.25 or flat.Magnitude > 14.5 then return 1, nil end

        local goalDir = flat.Unit
        local curLook = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
        local curDot = (curLook.Magnitude > 0.001) and curLook.Unit:Dot(goalDir) or -1
        if curDot >= 0.999 then return 2, goalDir end

        hum.AutoRotate = false
        local goalCF = CFrame.lookAt(hrp.Position, hrp.Position + goalDir)
        local angle = math.acos(math.clamp(curDot, -1, 1))
        local maxStep = math.rad(1500) * math.clamp(dt or 0.016, 0.004, 0.05)
        local alpha = (angle > 0.001) and math.min(1, maxStep / angle) or 1
        hrp.CFrame = hrp.CFrame:Lerp(goalCF, alpha)
        return 3, goalDir
    end)

    local function syncFaceConn()
        local on = Options.AutoFaceEnabled and Options.AutoFaceEnabled.Value == true
        if on and alive() then
            if not faceConn then
                faceConn = trackConn(faceStepConn:Connect(function(dt)
                    if not alive() or not (Options.AutoFaceEnabled and Options.AutoFaceEnabled.Value == true) then
                        restoreFaceAutoRotate()
                        if faceConn then pcall(function() faceConn:Disconnect() end) faceConn = nil end
                        return
                    end
                    local nowT = os.clock()
                    local aimPart = (faceTargetPart and faceTargetPart.Parent) and faceTargetPart or faceTargetHrp
                    if nowT >= faceUntil or not aimPart or not aimPart.Parent then
                        if nowT >= faceUntil then
                            faceTargetPart = nil
                            faceTargetHrp = nil
                            faceTargetModel = nil
                        end
                        restoreFaceAutoRotate()
                        return
                    end
                    if isBootTrickInput() then
                        faceTargetPart = nil
                        faceTargetHrp = nil
                        faceTargetModel = nil
                        faceUntil = 0
                        restoreFaceAutoRotate()
                        return
                    end
                    if nowT >= nextFaceRescanAt then
                        nextFaceRescanAt = nowT + 0.08
                        local fov = (Options.AutoFaceFov and tonumber(Options.AutoFaceFov.Value)) or 140
                        local bestPart, bestHrp, bestModel = findBestFaceTarget(faceTargetModel, 13.8, fov)
                        if bestPart and bestHrp then
                            faceTargetPart = bestPart
                            faceTargetHrp = bestHrp
                            faceTargetModel = bestModel
                            aimPart = bestPart
                        end
                    end

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 or not hrp then
            faceTargetPart = nil
            faceTargetHrp = nil
            faceTargetModel = nil
            faceUntil = 0
            restoreFaceAutoRotate()
            return
        end

        local resCode, goalDir = autoFaceApplyNative(hum, hrp, aimPart, faceTargetHrp, dt)
        if resCode == 0 then
            faceTargetPart = nil
            faceTargetHrp = nil
            faceTargetModel = nil
            faceUntil = 0
            restoreFaceAutoRotate()
            return
        elseif resCode == 1 then
            restoreFaceAutoRotate()
            return
        elseif resCode == 2 or resCode == 3 then
            syncCameraFaceState(goalDir, faceTargetModel)
            if resCode == 3 then
                autoRotateOverridden = true
            end
        end
                end))
            end
        else
            if faceConn then pcall(function() faceConn:Disconnect() end) faceConn = nil end
        end
    end
    if Options.AutoFaceEnabled then Options.AutoFaceEnabled:OnChanged(syncFaceConn) end
    syncFaceConn()

    trackConn({ Disconnect = restoreFaceAutoRotate })
end
end)

-- Module 8: RP Auto (Fishing & Full Auto Garden Dual Mode, Roleplay Only)
if showAutoFarmTab and RPFishPage then
    local PathfindingService = game:GetService("PathfindingService")
    local Workspace = game:GetService("Workspace")
    local SharedFolder = ReplicatedStorage:FindFirstChild("Shared")

    g.KrozSaimaiSavedSpots = g.KrozSaimaiSavedSpots or {}
    local savedSpots = g.KrozSaimaiSavedSpots

    local dualCoord = {
        gardenBusy = false,
        stashBusy = false,
        fishingSpot = savedSpots.fishing,
        customFishingSpot = savedSpots.fishing,
        customFishingCFrame = savedSpots.fishingCFrame,
        stopFishingFn = nil,
        stopAllFns = {},
        lastCarSitAt = os.clock(),
    }

    -- Exposed so combat modules (Knife Emo) can pause while RP automation is active.
    local rpFishBusyFn = nil
    g.KrozSaimaiRpAutoBusyFn = function()
        if dualCoord.gardenBusy or dualCoord.stashBusy then return true end
        if dualCoord.isGardenEngaged and dualCoord.isGardenEngaged() then return true end
        if rpFishBusyFn and rpFishBusyFn() then return true end
        local function optOn(opt)
            if not opt then return false end
            if opt._uiObj and type(opt._uiObj.Get) == "function" then
                local okG, v = pcall(function() return opt._uiObj:Get() end)
                if okG then return v == true end
            end
            return opt.Value == true
        end
        if optOn(Options.AutoGardenEnabled) or optOn(Options.AutoFishingEnabled) or optOn(Options.AutoStashEnabled) then
            return true
        end
        return false
    end

    local function rpActBlockReason()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (char and hum and hum.Health > 0 and hrp and hrp:IsA("BasePart")) then return "No Character" end
        if LocalPlayer:GetAttribute("SaimaiDead") == true then return "Dead" end
        if LocalPlayer:GetAttribute("SaimaiInLobby") == true then return "Lobby" end
        if char:GetAttribute("SaimaiRagdoll") == true then return "Ragdoll" end
        if char:GetAttribute("SaimaiCarried") == true then return "Carried" end
        return nil
    end

    local function canRpActSafely()
        return rpActBlockReason() == nil
    end

    -- Garden/plot/spot notices also contain "เต็ม" (e.g. plots full). Only treat
    -- inventory-full notices as bag full so garden automation is not stopped by them.
    local function isBagFullMessage(msg)
        local s = tostring(msg or "")
        if not string.find(s, "เต็ม", 1, true) then return false end
        for _, word in ipairs({ "แปลง", "จุดปลูก", "ที่ปลูก", "สวน", "พื้นที่", "หลุม" }) do
            if string.find(s, word, 1, true) then return false end
        end
        return true
    end

    local rpWalkNear

    local function stopAllFarms(reason)
        dualCoord.gardenBusy = false
        dualCoord.stashBusy = false
        for _, fn in ipairs(dualCoord.stopAllFns) do
            pcall(fn, reason)
        end
    end

    local STASH_ITEMS = { "Fish", "Mackerel", "Squid", "Salmon", "Crab", "Tuna", "Shark", "Treasure", "Carrot" }
    local function loadSharedMod(name)
        if not SharedFolder then return nil end
        local mod = SharedFolder:FindFirstChild(name)
        if not mod and isRoleplayMode then
            mod = SharedFolder:WaitForChild(name, 2)
        end
        if not mod then return nil end
        local okM, res = pcall(require, mod)
        return (okM and type(res) == "table") and res or nil
    end
    local RPItemsMod = loadSharedMod("RPItems")
    local TrunkCfg = loadSharedMod("VehicleTrunkConfig")
    local SaimaiMotorPlayer = loadSharedMod("SaimaiMotorPlayer")

    local VehicleTrunkRemote = ReplicatedStorage:FindFirstChild("VehicleTrunk")
    local VehicleLockFolder = ReplicatedStorage:FindFirstChild("Vehicle_LockV2")
    local VehicleLockRemote = VehicleLockFolder and VehicleLockFolder:FindFirstChild("RemoteEvent")

    local function getBagCountAndMax(itemId)
        local pd = LocalPlayer:FindFirstChild("PlayerData")
        local valObj = pd and pd:FindFirstChild(itemId)
        local cur = valObj and tonumber(valObj.Value) or tonumber(LocalPlayer:GetAttribute("SaimaiBagItem_" .. itemId)) or 0
        local maxLim = (RPItemsMod and RPItemsMod.CarryLimits and tonumber(RPItemsMod.CarryLimits[itemId])) or 25
        return cur, maxLim
    end

    local function getFullFarmItem(margin)
        local m = tonumber(margin) or 0
        for _, id in ipairs(STASH_ITEMS) do
            local cur, maxLim = getBagCountAndMax(id)
            if maxLim > 0 and cur >= math.max(1, maxLim - m) then
                return id, cur, maxLim
            end
        end
        return nil
    end

    local function getOwnVehicle()
        local veh = Workspace:FindFirstChild(LocalPlayer.Name .. "sVehicle")
        return (veh and veh:IsA("Model")) and veh or nil
    end

    local function toggleVehicleLock(veh, wantLocked)
        if not (veh and veh.Parent and VehicleLockRemote and VehicleLockRemote:IsA("RemoteEvent")) then return false end
        local curLock = veh:GetAttribute("Lock") == true
        if curLock == wantLocked then return true end
        pcall(function() VehicleLockRemote:FireServer(LocalPlayer.Name) end)
        local deadline = os.clock() + 1.8
        while alive() and veh.Parent and os.clock() < deadline do
            if (veh:GetAttribute("Lock") == true) == wantLocked then return true end
            task.wait(0.1)
        end
        return (veh:GetAttribute("Lock") == true) == wantLocked
    end

    local isVehicleClearBannerActive

    local function sitAndLockVehicle(veh, isActiveFn, waitClearFinish)
        if not (veh and veh.Parent) then return false end
        local seat = veh:FindFirstChild("Chassis") and veh.Chassis:FindFirstChild("VehicleSeat")
        if not (seat and seat:IsA("VehicleSeat")) then return false end
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.SeatPart == seat) then
            local promptLoc = seat:FindFirstChild("PromptLocation")
            local prompt = promptLoc and promptLoc:FindFirstChild("EndorsedVehicleProximityPromptV1")
            local rawDoor = (promptLoc and promptLoc:IsA("Attachment") and promptLoc.WorldPosition)
                or (promptLoc and promptLoc:IsA("BasePart") and promptLoc.Position)
                or seat.Position
            local flatOut = Vector3.new(rawDoor.X - seat.Position.X, 0, rawDoor.Z - seat.Position.Z)
            local outDir = flatOut.Magnitude > 0.1 and flatOut.Unit or Vector3.new(-1, 0, 0)
            local doorPos = Vector3.new(rawDoor.X, seat.Position.Y, rawDoor.Z) + outDir * 0.6
            local walked = rpWalkNear(doorPos, 2.0, 28, isActiveFn, true)
            local hrpNow = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrpNow and (Vector3.new(hrpNow.Position.X - doorPos.X, 0, hrpNow.Position.Z - doorPos.Z)).Magnitude > 2.2 then
                local alignDl = os.clock() + 2.0
                while alive() and (not isActiveFn or isActiveFn()) and hum and os.clock() < alignDl do
                    local dx, dz = hrpNow.Position.X - doorPos.X, hrpNow.Position.Z - doorPos.Z
                    if math.sqrt(dx * dx + dz * dz) <= 1.8 then break end
                    hum:MoveTo(doorPos)
                    task.wait(0.1)
                end
            end
            if hrpNow then
                local lookFlat = Vector3.new(seat.Position.X - hrpNow.Position.X, 0, seat.Position.Z - hrpNow.Position.Z)
                if lookFlat.Magnitude > 0.1 then
                    hrpNow.CFrame = CFrame.lookAt(hrpNow.Position, hrpNow.Position + lookFlat.Unit)
                end
            end
            if not walked and not (hrpNow and (hrpNow.Position - rawDoor).Magnitude <= 5.5) then
                return false
            end
            task.wait(0.1)
            for _ = 1, 4 do
                if veh:GetAttribute("Lock") ~= true then break end
                if toggleVehicleLock(veh, false) then break end
                task.wait(0.6)
            end
            if veh:GetAttribute("Lock") == true then return false end
            task.wait(0.15)
            local function tryEnterSeat()
                local seatTap = prompt and prompt:FindFirstChild("SeatTap")
                if seatTap and seatTap:IsA("RemoteEvent") then
                    pcall(function() seatTap:FireServer() end)
                    return
                end
                if prompt and prompt:IsA("ProximityPrompt") and type(fireproximityprompt) == "function" then
                    pcall(fireproximityprompt, prompt)
                end
            end
            tryEnterSeat()
            hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            local sitDeadline = os.clock() + 5.0
            local retried = false
            while alive() and hum and hum.SeatPart ~= seat and os.clock() < sitDeadline do
                if not retried and sitDeadline - os.clock() < 2.5 and not seat:GetAttribute("Entering") then
                    retried = true
                    tryEnterSeat()
                end
                task.wait(0.1)
            end
        end
        if hum and hum.SeatPart == seat then
            local enterDeadline = os.clock() + 2.0
            while alive() and seat:GetAttribute("Entering") and os.clock() < enterDeadline do
                task.wait(0.1)
            end
            -- Lock after Entering completes so server doesn't cancel seat entry
            toggleVehicleLock(veh, true)
            dualCoord.lastCarSitAt = os.clock()
            if waitClearFinish and type(isVehicleClearBannerActive) == "function" then
                local clearDeadline = os.clock() + 36
                while alive() and (not isActiveFn or isActiveFn()) and hum.SeatPart == seat and isVehicleClearBannerActive() and os.clock() < clearDeadline do
                    if veh:GetAttribute("Lock") ~= true then
                        toggleVehicleLock(veh, true)
                    end
                    task.wait(0.4)
                end
                task.wait(0.8)
            else
                task.wait(0.25)
            end
            local exitRem = veh:FindFirstChild("Remotes") and veh.Remotes:FindFirstChild("ExitSeat")
            local exitDeadline = os.clock() + 3.5
            while alive() and hum.SeatPart ~= nil and os.clock() < exitDeadline do
                if not seat:GetAttribute("Entering") and not seat:GetAttribute("Exiting") then
                    if exitRem and exitRem:IsA("RemoteEvent") then
                        pcall(function() exitRem:FireServer() end)
                    else
                        hum.Jump = true
                    end
                end
                task.wait(0.25)
            end
        end
        toggleVehicleLock(veh, true)
        dualCoord.lastCarSitAt = os.clock()
        return true
    end

    local stashStatusLbl = nil
    local function setStashStatus(txt)
        if stashStatusLbl and stashStatusLbl.Set then
            pcall(function() stashStatusLbl:Set("Car Stash: " .. tostring(txt)) end)
        end
    end

    local function cabinetModeOn()
        local o = Options.AutoStashCabinetEnabled
        if not o then return false end
        if o._uiObj and o._uiObj.Get then return o._uiObj:Get() == true end
        return o.Value == true
    end

    local function getSavedCabinetPos()
        return typeof(savedSpots.cabinet) == "Vector3" and savedSpots.cabinet or nil
    end

    -- Live lookup of ALL garage cabinet prompts (the map has several SAIMAI_Cabinet models — one per garage/house).
    -- Picks the NEAREST cabinet to the player (fallback: saved garden/water/fishing spot), so auto-stash never
    -- walks across the map to a random far garage. Its position is remembered in savedSpots.cabinet as fallback.
    local cabinetPromptCache, cabinetPromptScanAt = nil, 0

    local function findCabinetPromptIn(root)
        if not root then return nil end
        if root:IsA("ProximityPrompt") and (root.Name == "SaimaiGarageTrunkPrompt" or string.find(root.Name, "GarageTrunk", 1, true)) then
            return root
        end
        local ok, list = pcall(function() return root:GetDescendants() end)
        if not ok or type(list) ~= "table" then return nil end
        for _, d in ipairs(list) do
            if d:IsA("ProximityPrompt") and (d.Name == "SaimaiGarageTrunkPrompt" or string.find(d.Name, "GarageTrunk", 1, true)) then
                return d
            end
        end
        return nil
    end

    local function cabinetPromptWorldPos(prompt)
        local n = prompt
        for _ = 1, 5 do
            n = n and n.Parent
            if not n or n == Workspace then break end
            if n:IsA("Attachment") then return n.WorldPosition end
            if n:IsA("BasePart") then return n.Position end
        end
        local cab = Workspace:FindFirstChild("SAIMAI_Cabinet")
        local mesh = cab and cab:FindFirstChild("SaimaiCabinetMesh", true)
        if mesh and mesh:IsA("BasePart") then return mesh.Position end
        return nil
    end

    local function collectCabinetPrompts()
        local list, seen = {}, {}
        pcall(function()
            for _, c in ipairs(Workspace:GetChildren()) do
                if c.Name == "SAIMAI_Cabinet" then
                    local pr = findCabinetPromptIn(c)
                    if pr and not seen[pr] then
                        local pos = cabinetPromptWorldPos(pr)
                        if pos then
                            seen[pr] = true
                            table.insert(list, { prompt = pr, pos = pos })
                        end
                    end
                end
            end
        end)
        return list
    end

    local function cabinetRefPos()
        local ch = LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp.Position end
        if typeof(savedSpots.garden) == "Vector3" then return savedSpots.garden end
        if typeof(savedSpots.water) == "Vector3" then return savedSpots.water end
        if typeof(savedSpots.fishing) == "Vector3" then return savedSpots.fishing end
        return nil
    end

    local function findCabinetStashPrompt(force)
        local now = os.clock()
        if not force and (now - cabinetPromptScanAt) < 0.75 then
            if cabinetPromptCache and cabinetPromptCache.Parent then
                local pos = cabinetPromptWorldPos(cabinetPromptCache)
                if pos then savedSpots.cabinet = pos end
                return cabinetPromptCache, pos or getSavedCabinetPos()
            end
            return nil, getSavedCabinetPos()
        end
        cabinetPromptScanAt = now
        local list = collectCabinetPrompts()
        if #list == 0 then
            cabinetPromptCache = nil
            -- No prompts streamed in: still pick the NEAREST SAIMAI_Cabinet model (remote calls need the model, not the prompt).
            local bestModel, bestModelPos, bestModelD = nil, nil, math.huge
            local refM = cabinetRefPos()
            pcall(function()
                for _, c in ipairs(Workspace:GetChildren()) do
                    if c.Name == "SAIMAI_Cabinet" and c:IsA("Model") then
                        local p = c:GetPivot().Position
                        local mesh = c:FindFirstChild("SaimaiCabinetMesh", true)
                        if mesh and mesh:IsA("BasePart") then p = mesh.Position end
                        if refM then
                            local d = Vector3.new(p.X - refM.X, 0, p.Z - refM.Z).Magnitude
                            if d < bestModelD then bestModelD, bestModel, bestModelPos = d, c, p end
                        elseif not bestModel then
                            bestModel, bestModelPos = c, p
                        end
                    end
                end
            end)
            if bestModelPos then
                savedSpots.cabinet = bestModelPos
                return nil, bestModelPos
            end
            return nil, getSavedCabinetPos()
        end
        local ref = cabinetRefPos()
        local best = list[1]
        if ref then
            local bestD = math.huge
            for _, ent in ipairs(list) do
                local d = (ent.pos - ref).Magnitude
                if d < bestD then
                    bestD, best = d, ent
                end
            end
        end
        cabinetPromptCache = best.prompt
        savedSpots.cabinet = best.pos
        return best.prompt, best.pos
    end

    -- Resolve SAIMAI_Cabinet Models: the hierarchy is SAIMAI_Cabinet (outer, Workspace child) > SAIMAI_Cabinet (inner) > mesh > prompt.
    -- The remote "openGarage"/"putGarage" actions take the cabinet Model (not the prompt); returns outer (preferred) and inner.
    local function resolveCabinetModels(prompt, pos)
        local outer, inner = nil, nil
        pcall(function()
            local n = prompt
            for _ = 1, 8 do
                n = n and n.Parent
                if not n or n == Workspace then break end
                if n.Name == "SAIMAI_Cabinet" and n:IsA("Model") then
                    if not inner then inner = n end
                    outer = n
                end
            end
            if not outer and typeof(pos) == "Vector3" then
                local bestD = 30
                for _, c in ipairs(Workspace:GetChildren()) do
                    if c.Name == "SAIMAI_Cabinet" and c:IsA("Model") then
                        local p = c:GetPivot().Position
                        local d = Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude
                        if d < bestD then bestD, outer = d, c end
                    end
                end
            end
        end)
        return outer, inner
    end
    local function resolveCabinetModel(prompt, pos)
        local outer, inner = resolveCabinetModels(prompt, pos)
        return outer or inner
    end

    -- Walk target: a REACHABLE floor point OUTSIDE the cabinet body, ~5-6 studs from the prompt (prompt range is 12
    -- and the cabinet mesh blocks standing closer). Picks the valid candidate nearest to the player. Returns Vector3 at HRP height.
    local function getCabinetStandPos(pos, prompt)
        if typeof(pos) ~= "Vector3" then return nil end
        local cab = resolveCabinetModel(prompt, pos)
        local boxCf, boxSize = nil, nil
        if cab then
            local okB, cf, sz = pcall(function() return cab:GetBoundingBox() end)
            if okB and typeof(cf) == "CFrame" and typeof(sz) == "Vector3" then boxCf, boxSize = cf, sz end
        end
        local ch = LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local refPos = (hrp and hrp:IsA("BasePart")) and hrp.Position or pos
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = {}
        if ch then table.insert(rp.FilterDescendantsInstances, ch) end
        if cab then table.insert(rp.FilterDescendantsInstances, cab) end
        local function insideCabinet(p)
            if not (boxCf and boxSize) then return false end
            local lpos = boxCf:PointToObjectSpace(p)
            return math.abs(lpos.X) <= (boxSize.X * 0.5 + 1.3) and math.abs(lpos.Z) <= (boxSize.Z * 0.5 + 1.3)
        end
        local best, bestScore = nil, nil
        for _, r in ipairs({ 5.5, 6.5, 4.6, 7.5 }) do
            for i = 0, 11 do
                local ang = (i / 12) * math.pi * 2
                local cand = Vector3.new(pos.X + math.cos(ang) * r, pos.Y + 3.0, pos.Z + math.sin(ang) * r)
                if not insideCabinet(cand) then
                    local hit = Workspace:Raycast(cand, Vector3.new(0, -30, 0), rp)
                    if hit then
                        local stand = Vector3.new(hit.Position.X, hit.Position.Y + 3.0, hit.Position.Z)
                        local d3 = (stand - pos).Magnitude
                        if d3 <= 8.2 then
                            local dRef = Vector3.new(stand.X - refPos.X, 0, stand.Z - refPos.Z).Magnitude
                            local score = dRef + d3 * 0.25
                            if bestScore == nil or score < bestScore then
                                best, bestScore = stand, score
                            end
                        end
                    end
                end
            end
        end
        return best or pos
    end

    local function canStashAnywhere()
        if getOwnVehicle() then return true end
        -- Refresh nearest-cabinet lookup (throttled to 0.75s): also updates savedSpots.cabinet to the nearest cabinet.
        local pr, cp = findCabinetStashPrompt()
        if pr ~= nil or cp ~= nil then return true end
        return getSavedCabinetPos() ~= nil
    end

    local function buildStashQueue(reason)
        local queue = {}
        local onlyFull = (reason ~= nil)
        for _, itemId in ipairs(STASH_ITEMS) do
            local cur, maxLim = getBagCountAndMax(itemId)
            if cur > 0 and (not onlyFull or cur >= math.max(1, maxLim - 1)) then
                table.insert(queue, { id = itemId, qty = cur, ratio = cur / math.max(1, maxLim) })
            end
        end
        if #queue == 0 and reason == "Bag full" then
            for _, itemId in ipairs(STASH_ITEMS) do
                local cur, maxLim = getBagCountAndMax(itemId)
                if cur > 0 then
                    table.insert(queue, { id = itemId, qty = cur, ratio = cur / math.max(1, maxLim) })
                end
            end
        end
        table.sort(queue, function(a, b)
            if a.ratio ~= b.ratio then return a.ratio > b.ratio end
            return a.qty > b.qty
        end)
        return queue
    end

    -- putFn(itemId, qty) -> ok, res (same "put" / "putGarage" response shape: { ok, msg, state })
    local function runStashQueue(queue, freeSpace, putFn)
        local stashedAny, trunkFull, errMsg = false, false, nil
        for _, entry in ipairs(queue) do
            if not alive() or not dualCoord.stashBusy or freeSpace <= 0 then break end
            local putQty = math.min(entry.qty, freeSpace)
            if putQty > 0 then
                local okPut, putRes = putFn(entry.id, putQty)
                if not (okPut and type(putRes) == "table" and putRes.ok) then
                    local m = (okPut and type(putRes) == "table" and type(putRes.msg) == "string") and putRes.msg or ""
                    if not string.find(m, "เต็ม", 1, true) then
                        task.wait(0.3)
                        okPut, putRes = putFn(entry.id, putQty)
                    end
                end
                if okPut and type(putRes) == "table" then
                    if putRes.ok then
                        stashedAny = true
                        if type(putRes.state) == "table" and (putRes.state.cap or putRes.state.capacity) then
                            local pCap = tonumber(putRes.state.cap) or tonumber(putRes.state.capacity) or 0
                            freeSpace = math.max(0, pCap - (tonumber(putRes.state.used) or 0))
                        else
                            freeSpace = math.max(0, freeSpace - putQty)
                        end
                        if freeSpace <= 0 then
                            trunkFull = true
                            break
                        end
                    elseif type(putRes.msg) == "string" then
                        errMsg = putRes.msg
                        if string.find(putRes.msg, "เต็ม", 1, true) then
                            trunkFull = true
                            break
                        end
                    end
                end
                task.wait(0.18)
            end
        end
        return stashedAny, trunkFull, errMsg, freeSpace
    end

    local function performCarStash(reason, alsoSitCar, source)
        if dualCoord.stashBusy then return end
        local veh = getOwnVehicle()
        local useCabinetFirst = cabinetModeOn()
        local cabPrompt, cabPos = findCabinetStashPrompt(true)
        local hasCabinet = (cabPrompt ~= nil) or (cabPos ~= nil)
        if not veh and not hasCabinet then
            setStashStatus(useCabinetFirst and "Cabinet not loaded (visit garage once)" or "No vehicle found")
            if reason then stopAllFarms("No vehicle to stash!") end
            return
        end
        local hrpStart = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        local returnPos = (hrpStart and hrpStart:IsA("BasePart")) and hrpStart.Position or nil
        dualCoord.stashBusy = true
        if dualCoord.stopFishingFn then pcall(dualCoord.stopFishingFn) end

        local isActiveFn = function() return alive() and dualCoord.stashBusy end
        local trunkFull, stashedAny, errMsg = false, false, nil
        local cabinetDone, vehicleDone = false, false

        local function stashViaVehicle()
            setStashStatus("Walking to trunk...")
            local trunkWorldPos = veh:GetPivot().Position
            if TrunkCfg and type(TrunkCfg.trunkOffset) == "function" then
                local okOff, off = pcall(TrunkCfg.trunkOffset, veh)
                if okOff and typeof(off) == "Vector3" then
                    trunkWorldPos = veh:GetPivot():PointToWorldSpace(off)
                end
            end
            local hrpV = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local distV = hrpV and (hrpV.Position - trunkWorldPos).Magnitude or 60
            if not (rpWalkNear(trunkWorldPos, 5.0, math.clamp(24 + distV / 8, 30, 120), isActiveFn) and VehicleTrunkRemote) then
                errMsg = "Could not reach trunk"
                return false
            end
            setStashStatus("Stashing items...")
            local okOpen, openRes = pcall(function() return VehicleTrunkRemote:InvokeServer("open", veh) end)
            if okOpen and type(openRes) == "table" and not openRes.ok and type(openRes.msg) == "string" and string.find(openRes.msg, "ใกล้", 1, true) then
                rpWalkNear(veh:GetPivot().Position, 5.0, 12, isActiveFn)
                okOpen, openRes = pcall(function() return VehicleTrunkRemote:InvokeServer("open", veh) end)
            end
            if not (okOpen and type(openRes) == "table" and openRes.ok) then
                if okOpen and type(openRes) == "table" and type(openRes.msg) == "string" then errMsg = openRes.msg end
                return false
            end
            local st = type(openRes.state) == "table" and openRes.state or {}
            local cap = tonumber(st.cap) or tonumber(st.capacity)
            local used = tonumber(st.used) or 0
            local freeSpace = cap and math.max(0, cap - used) or 99999
            if freeSpace <= 0 then
                trunkFull = true
            else
                task.wait(0.25)
                local sAny, sFull, sErr = runStashQueue(buildStashQueue(reason), freeSpace, function(itemId, qty)
                    return pcall(function() return VehicleTrunkRemote:InvokeServer("put", veh, itemId, qty) end)
                end)
                if sAny then stashedAny = true end
                if sFull then trunkFull = true end
                if sErr then errMsg = sErr end
            end
            pcall(function() VehicleTrunkRemote:InvokeServer("close") end)
            return true
        end

        -- SAIMAI_Cabinet flow (verified against the game's client):
        --   openGarage(cabinetModel, carName) -> { ok, msg?, state = { cap, used, items, model, ... } }
        --   putGarage(cabinetModel, carName, itemId, qty) -> { ok, msg?, state? }
        --   close
        -- carName comes from LocalPlayer attribute "SaimaiCarKeys" (JSON array of { id, car, exp }).
        -- There is no "listGarage" action; openGarage itself returns the per-car state.
        local function stashViaCabinet(prompt, pos)
            setStashStatus("Walking to garage cabinet...")
            if not pos then
                errMsg = "Cabinet position unknown"
                return false
            end
            local cabOuter, cabInner = resolveCabinetModels(prompt, pos)
            local cabModel = cabOuter or cabInner
            if not cabModel then
                errMsg = "Cabinet model not found"
                return false
            end
            -- Walk to a reachable floor point outside the cabinet; scale timeout with distance (no 30s cutoff on long routes).
            local function walkToCabinet(targetPos, targetPrompt, maxDist, tmoBase, tmoCap)
                local stand = getCabinetStandPos(targetPos, targetPrompt) or targetPos
                local chNow = LocalPlayer.Character
                local hrpNow = chNow and chNow:FindFirstChild("HumanoidRootPart")
                local dist = hrpNow and (hrpNow.Position - stand).Magnitude or 80
                local tmo = math.clamp((tmoBase or 24) + dist / 8, 24, tmoCap or 150)
                local okW = rpWalkNear(stand, maxDist, tmo, isActiveFn)
                if not okW then
                    -- The cabinet body blocks standing closer than ~7 studs; prompt range is 12 so accept if already close enough.
                    local chA = LocalPlayer.Character
                    local hrpA = chA and chA:FindFirstChild("HumanoidRootPart")
                    okW = hrpA ~= nil and (hrpA.Position - targetPos).Magnitude <= 9.5
                end
                return okW, stand
            end
            local okWalk1 = walkToCabinet(pos, prompt, 2.5, 24, 150)
            if not okWalk1 then
                errMsg = "Could not reach cabinet"
                return false
            end
            -- Best-effort: stream the prompt in (not required for the remote, only used to refine cabinet position).
            if not prompt then
                for _ = 1, 4 do
                    pcall(function()
                        if Workspace.RequestStreamAroundAsync then Workspace:RequestStreamAroundAsync(pos, 5) end
                    end)
                    task.wait(0.45)
                    if not alive() or not dualCoord.stashBusy then break end
                    local p2, pos2 = findCabinetStashPrompt(true)
                    if pos2 then pos = pos2 end
                    if p2 then
                        prompt = p2
                        local o2, i2 = resolveCabinetModels(prompt, pos)
                        cabOuter, cabInner = o2 or cabOuter, i2 or cabInner
                        cabModel = cabOuter or cabInner or cabModel
                        break
                    end
                end
                -- Prompt may have streamed in while we walked: re-align to its stand point if it moved.
                if prompt then
                    pcall(function()
                        local stand2 = getCabinetStandPos(pos, prompt)
                        local chNow = LocalPlayer.Character
                        local hrpNow = chNow and chNow:FindFirstChild("HumanoidRootPart")
                        if stand2 and hrpNow and (hrpNow.Position - stand2).Magnitude > 5.0 then
                            local d2 = (hrpNow.Position - stand2).Magnitude
                            rpWalkNear(stand2, 2.5, math.clamp(16 + d2 / 8, 16, 90), isActiveFn)
                        end
                    end)
                end
            end
            local o3, i3 = resolveCabinetModels(prompt, pos)
            cabOuter, cabInner = o3 or cabOuter, i3 or cabInner
            cabModel = cabOuter or cabInner or cabModel
            if not cabModel then
                errMsg = "Cabinet not loaded"
                return false
            end
            if not VehicleTrunkRemote then
                errMsg = "No VehicleTrunk remote"
                return false
            end
            local function callRemote(action, ...)
                local args = table.pack(...)
                return pcall(function() return VehicleTrunkRemote:InvokeServer(action, table.unpack(args, 1, args.n)) end)
            end
            -- Server rejects silently (nil) for bad args, rate-limits with "ทำรายการเร่งเกินไป", or asks to come closer with "ใกล้".
            local function isRateLimited(res)
                return type(res) == "table" and not res.ok and type(res.msg) == "string"
                    and (string.find(res.msg, "เร็ว", 1, true) ~= nil
                        or string.find(res.msg, "เร่ง", 1, true) ~= nil
                        or string.find(res.msg, "ถี่", 1, true) ~= nil)
            end
            local function needsCloser(ok, res)
                if not ok then return false end
                return res == nil or (type(res) == "table" and not res.ok and type(res.msg) == "string" and string.find(res.msg, "ใกล้", 1, true) ~= nil)
            end
            local function retryCloser(fn)
                local chR = LocalPlayer.Character
                local hrpR = chR and chR:FindFirstChild("HumanoidRootPart")
                if not (hrpR and (hrpR.Position - pos).Magnitude <= 8.5) then
                    rpWalkNear(pos, 7.5, 16, isActiveFn)
                    task.wait(0.2)
                end
                local okR, resR = fn()
                if okR and isRateLimited(resR) then
                    task.wait(1.2)
                    okR, resR = fn()
                end
                return okR, resR
            end
            setStashStatus("Stashing to garage...")
            -- Trigger the cabinet's custom prompt first when available (best-effort, guarded for executors without it).
            local function fireCabPrompt()
                if not prompt then return end
                pcall(function()
                    if type(fireproximityprompt) == "function" then
                        fireproximityprompt(prompt)
                    end
                end)
            end
            -- Candidate cabinet Models: Workspace-level outer SAIMAI_Cabinet first, then the inner SAIMAI_Cabinet Model.
            local modelsToTry = {}
            if cabOuter then table.insert(modelsToTry, cabOuter) end
            if cabInner and cabInner ~= cabOuter then table.insert(modelsToTry, cabInner) end
            if #modelsToTry == 0 then
                errMsg = "Cabinet model not found"
                return false
            end

            -- Open the cabinet prompt first so the server activates the garage session, then call listGarage
            -- to get the exact slot keys (e.g. "SAIMAI 10F GT3#96c2b988976f") of cars parked in the garage.
            fireCabPrompt()
            task.wait(0.25)
            local carNames = {}
            local activeCabModel = nil
            for _, modelTry in ipairs(modelsToTry) do
                local okL, listRes = callRemote("listGarage", modelTry)
                if needsCloser(okL, listRes) then
                    okL, listRes = retryCloser(function()
                        fireCabPrompt()
                        task.wait(0.25)
                        return callRemote("listGarage", modelTry)
                    end)
                end
                if okL and type(listRes) == "table" and listRes.ok and type(listRes.cars) == "table" then
                    activeCabModel = modelTry
                    local sortedCars = {}
                    for _, c in ipairs(listRes.cars) do
                        if type(c) == "table" then
                            local key = (type(c.slot) == "string" and #c.slot > 0 and c.slot)
                                or (type(c.model) == "string" and #c.model > 0 and c.model)
                                or nil
                            if key then
                                local free = (tonumber(c.cap) or 150) - (tonumber(c.used) or 0)
                                table.insert(sortedCars, { key = key, free = free })
                            end
                        end
                    end
                    table.sort(sortedCars, function(a, b) return a.free > b.free end)
                    for _, sc in ipairs(sortedCars) do
                        table.insert(carNames, sc.key)
                    end
                    break
                end
            end
            if #carNames == 0 then
                -- Fallback: SaimaiCarKeys attribute if listGarage returned empty
                pcall(function()
                    local raw = LocalPlayer:GetAttribute("SaimaiCarKeys")
                    if type(raw) == "string" and #raw > 0 then
                        local http = game:GetService("HttpService")
                        local okJ, data = pcall(function() return http:JSONDecode(raw) end)
                        if okJ and type(data) == "table" then
                            for _, ent in ipairs(data) do
                                local nm = type(ent) == "table" and (ent.slot or ent.car) or nil
                                if type(nm) == "string" and #nm > 0 then
                                    local dup = false
                                    for _, ex in ipairs(carNames) do
                                        if ex == nm then dup = true break end
                                    end
                                    if not dup then table.insert(carNames, nm) end
                                end
                            end
                        end
                    end
                end)
            end
            if #carNames == 0 then
                errMsg = "No garage car found"
                return false
            end
            if activeCabModel then
                modelsToTry = { activeCabModel }
                -- Server rate-limits back-to-back listGarage -> openGarage ("ทำรายการเร็วเกินไป")
                task.wait(1.1)
            end
            local function tryOpenCar(carName)
                for _, modelTry in ipairs(modelsToTry) do
                    local okO, openRes = callRemote("openGarage", modelTry, carName)
                    if okO and type(openRes) == "table" and not openRes.ok and type(openRes.msg) == "string" and string.find(openRes.msg, "เปิดตู้", 1, true) then
                        fireCabPrompt()
                        task.wait(0.35)
                        okO, openRes = callRemote("openGarage", modelTry, carName)
                    end
                    if needsCloser(okO, openRes) then
                        okO, openRes = retryCloser(function()
                            fireCabPrompt()
                            task.wait(0.25)
                            return callRemote("openGarage", modelTry, carName)
                        end)
                    elseif okO and isRateLimited(openRes) then
                        task.wait(1.25)
                        okO, openRes = callRemote("openGarage", modelTry, carName)
                    end
                    if okO and type(openRes) == "table" then
                        if openRes.ok then return modelTry, openRes end
                        -- Definitive server rejection for this car: don't retry with the inner model.
                        return nil, openRes
                    end
                    -- nil / call error: fall through and try the inner SAIMAI_Cabinet Model.
                end
                return nil, nil
            end
            -- Fill EVERY garage car that still has trunk space (not just the first non-full one):
            -- put into car A until its trunk is full, then move on to car B, C, ... until the bag items are stashed
            -- or every car is full.
            trunkFull = false
            local anyCarDone = false
            local queueLeft = buildStashQueue(reason)
            if #queueLeft == 0 then return true end
            for _, carName in ipairs(carNames) do
                if not alive() or not dualCoord.stashBusy then break end
                if #queueLeft == 0 then break end
                local modelUsed, openRes = tryOpenCar(carName)
                if modelUsed then
                    local st = type(openRes.state) == "table" and openRes.state or {}
                    local cap = tonumber(st.cap) or tonumber(st.capacity) or 0
                    local used = tonumber(st.used) or 0
                    local free = cap > 0 and math.max(0, cap - used) or 0
                    if free > 0 then
                        -- openGarage -> putGarage needs ~1s gap or the server answers "ทำรายการเร่งเกินไป".
                        task.wait(1.1)
                        local qNow = buildStashQueue(reason)
                        if #qNow > 0 then
                            local sAny, sFull, sErr = runStashQueue(qNow, free, function(itemId, qty)
                                local okP, resP = callRemote("putGarage", modelUsed, carName, itemId, qty)
                                if okP and isRateLimited(resP) then
                                    task.wait(1.15)
                                    okP, resP = callRemote("putGarage", modelUsed, carName, itemId, qty)
                                end
                                return okP, resP
                            end)
                            if sAny then stashedAny = true anyCarDone = true end
                            if sErr then errMsg = sErr end
                        end
                        callRemote("close")
                        -- Rebuild from live bag counts: anything still queued means this car filled up and
                        -- another car with free space should be tried next.
                        queueLeft = buildStashQueue(reason)
                        if #queueLeft > 0 then
                            trunkFull = true
                            task.wait(1.15)
                        else
                            trunkFull = false
                        end
                    else
                        -- This car's trunk is full: close and try the next car.
                        callRemote("close")
                        trunkFull = true
                        task.wait(1.15)
                    end
                else
                    errMsg = (type(openRes) == "table" and type(openRes.msg) == "string") and openRes.msg or errMsg
                    task.wait(1.15)
                end
            end
            if not anyCarDone then
                if trunkFull then errMsg = "Garage cars full" end
                return false
            end
            return true
        end

        if useCabinetFirst and hasCabinet then
            cabinetDone = stashViaCabinet(cabPrompt, cabPos)
        end
        if not cabinetDone and veh then
            local chF = LocalPlayer.Character
            local hrpF = chF and chF:FindFirstChild("HumanoidRootPart")
            local vehDist = hrpF and (hrpF.Position - veh:GetPivot().Position).Magnitude or 999
            -- With cabinet-first ON, never sprint across the map to a distant spawned car if the cabinet just failed.
            if (not useCabinetFirst) or vehDist <= 70 then
                vehicleDone = stashViaVehicle()
            else
                errMsg = errMsg or "Cabinet stash failed (car too far)"
            end
        end
        if not cabinetDone and not vehicleDone and hasCabinet and not useCabinetFirst then
            -- No spawned car, or car trunk unreachable: fall back to the nearest garage cabinet.
            cabPrompt, cabPos = findCabinetStashPrompt(true)
            cabinetDone = stashViaCabinet(cabPrompt, cabPos)
        end

        if alsoSitCar and veh then
            setStashStatus("Refreshing car timer...")
            sitAndLockVehicle(veh, isActiveFn)
        end

        local fOnNow = Options.AutoFishingEnabled and ((Options.AutoFishingEnabled._uiObj and Options.AutoFishingEnabled._uiObj.Get and Options.AutoFishingEnabled._uiObj:Get() == true) or Options.AutoFishingEnabled.Value == true)
        local gOnNow = Options.AutoGardenEnabled and ((Options.AutoGardenEnabled._uiObj and Options.AutoGardenEnabled._uiObj.Get and Options.AutoGardenEnabled._uiObj:Get() == true) or Options.AutoGardenEnabled.Value == true)
        if (cabinetDone or vehicleDone) and not (trunkFull and reason == "Bag full") and (fOnNow or gOnNow) then
            local retTarget = (fOnNow and (dualCoord.customFishingSpot or dualCoord.fishingSpot or returnPos))
                or (gOnNow and (savedSpots.garden or returnPos))
                or returnPos
            if retTarget then
                if fOnNow and not dualCoord.fishingSpot then dualCoord.fishingSpot = retTarget end
                local hrpRet = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrpRet and (hrpRet.Position - retTarget).Magnitude > 4.5 then
                    setStashStatus("Returning to farm spot...")
                    pcall(rpWalkNear, retTarget, 2.5, 28, isActiveFn)
                end
            end
        end

        dualCoord.stashBusy = false
        if trunkFull then
            dualCoord.trunkFullAt = os.clock()
            if reason == "Bag full" then
                setStashStatus("Trunk & Bag Full!")
                stopAllFarms("Car & Bag Full!")
            else
                setStashStatus("Trunk Full! (Fishing continues)")
            end
        elseif reason == "Bag full" and not stashedAny and getFullFarmItem(0) then
            setStashStatus(errMsg or "Stash failed")
            stopAllFarms(errMsg or reason)
        else
            if stashedAny then
                dualCoord.trunkFullAt = nil
            elseif reason then
                dualCoord.trunkFullAt = os.clock() - 150
            end
            setStashStatus(stashedAny and (cabinetDone and "Stashed to Garage OK" or "Stashed OK") or (errMsg or "Ready"))
        end
    end

    local function triggerBagFull(reason, source)
        local stashOn = Options.AutoStashEnabled and (
            (Options.AutoStashEnabled._uiObj and Options.AutoStashEnabled._uiObj.Get and Options.AutoStashEnabled._uiObj:Get() == true)
            or Options.AutoStashEnabled.Value == true
        )
        local trunkCooling = dualCoord.trunkFullAt and (os.clock() - dualCoord.trunkFullAt <= 180)
        if stashOn and not trunkCooling and canStashAnywhere() and not dualCoord.stashBusy then
            task.spawn(function()
                local okP, errP = pcall(performCarStash, "Bag full", false, source)
                if not okP then
                    dualCoord.stashBusy = false
                    setStashStatus("Stash error: " .. tostring(errP):sub(1, 30))
                end
            end)
            return
        end
        if trunkCooling then setStashStatus("Trunk & Bag Full!") end
        stopAllFarms(trunkCooling and "Car & Bag Full!" or reason)
    end

    rpWalkNear = function(targetPos, maxDist, timeoutSec, isActiveFn, noAutoJump, allowWater)
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) then return false end
        local function xzDist(a, b)
            local dx, dz = a.X - b.X, a.Z - b.Z
            return math.sqrt(dx * dx + dz * dz)
        end
        if (hrp.Position - targetPos).Magnitude <= maxDist then return true end

        local deadline = os.clock() + (timeoutSec or 14)
        local waypoints = {}
        local function isCharInWater(pos)
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            return (pos.Y < targetPos.Y - 3.0)
                or (c and c:GetAttribute("SaimaiInWater") == true)
                or (h and h:GetState() == Enum.HumanoidStateType.Swimming)
        end
        local function buildPath(fromPos)
            local out = {}
            local pathOpts = (allowWater or isCharInWater(fromPos))
                and { AgentRadius = 2.4, AgentHeight = 5, AgentCanJump = true }
                or { AgentRadius = 2.6, AgentHeight = 5, AgentCanJump = true, Costs = { Water = math.huge } }
            local path = PathfindingService:CreatePath(pathOpts)
            local okPath = pcall(function() path:ComputeAsync(fromPos, targetPos) end)
            if okPath and path.Status == Enum.PathStatus.Success then
                local raw = path:GetWaypoints()
                for i = 2, #raw do table.insert(out, raw[i]) end
            end
            return out
        end
        if (hrp.Position - targetPos).Magnitude > 6 then
            waypoints = buildPath(hrp.Position)
        end
        if #waypoints == 0 then
            table.insert(waypoints, { Position = targetPos, Action = Enum.PathWaypointAction.Walk })
        end

        local obsRayParams = RaycastParams.new()
        obsRayParams.FilterType = Enum.RaycastFilterType.Exclude
        obsRayParams.FilterDescendantsInstances = { char }
        local lastObsCheck, obsSteerDir, lastRepath = 0, nil, 0

        local vim = nil
        if not KrozUI.IsMobile then pcall(function() vim = game:GetService("VirtualInputManager") end) end
        local function setSprint(on)
            if vim then pcall(function() vim:SendKeyEvent(on, Enum.KeyCode.LeftShift, false, game) end) end
        end

        local wpIndex, arrived = 1, false
        -- Start jump cooldown now: a character standing still at walk start has ~0 velocity
        -- and must not be treated as "stuck" (that caused a hop every time a walk began).
        local lastJump = os.clock()
        local stuckPos = hrp.Position
        local stuckAt = os.clock()
        local curMoveDir = Vector3.zero
        local playingSprint = false
        local function setLocoAnim(c, clipName, blend)
            if not (c and c.Parent) then return end
            if c:GetAttribute("Saimai_LocoAnim") ~= clipName then
                c:SetAttribute("Saimai_LocoAnim", clipName)
            end
            if SaimaiMotorPlayer and type(SaimaiMotorPlayer.play) == "function" then
                pcall(SaimaiMotorPlayer.play, c, "loco", clipName, { speed = 1, loop = true, blendIn = blend or 0.1 })
            end
        end
        setSprint(true)
        local conn
        local function stopWalk()
            if conn then conn:Disconnect() conn = nil end
        end
        conn = RunService.Stepped:Connect(function()
            if not alive() or (isActiveFn and not isActiveFn()) or os.clock() >= deadline or not canRpActSafely() then
                arrived = false
                stopWalk()
                return
            end
            char = LocalPlayer.Character
            hrp = char and char:FindFirstChild("HumanoidRootPart")
            hum = char and char:FindFirstChildOfClass("Humanoid")
            if not (hrp and hum) then
                stopWalk()
                return
            end
            if (hrp.Position - targetPos).Magnitude <= maxDist then
                arrived = true
                curMoveDir = Vector3.zero
                hum:Move(Vector3.zero, false)
                if char:GetAttribute("Saimai_LocoAnim") == "LocoSprint" then char:SetAttribute("Saimai_LocoAnim", "LocoIdle") end
                stopWalk()
                return
            end
            local wp = waypoints[wpIndex] or { Position = targetPos, Action = Enum.PathWaypointAction.Walk }
            local isLast = (wpIndex >= #waypoints)
            local reachDist = isLast and math.max(0.9, maxDist * 0.8) or 5.0
            if wp.Action == Enum.PathWaypointAction.Jump
                and os.clock() - lastJump > 0.6
                and hum.FloorMaterial ~= Enum.Material.Air
                and hum:GetState() ~= Enum.HumanoidStateType.Jumping
                and hum:GetState() ~= Enum.HumanoidStateType.Freefall then
                lastJump = os.clock()
                hum.Jump = true
            end
            if not isLast and xzDist(hrp.Position, wp.Position) <= reachDist then
                wpIndex = wpIndex + 1
                wp = waypoints[wpIndex] or wp
            elseif isLast and xzDist(hrp.Position, wp.Position) <= reachDist then
                arrived = true
                curMoveDir = Vector3.zero
                hum:Move(Vector3.zero, false)
                if char:GetAttribute("Saimai_LocoAnim") == "LocoSprint" then char:SetAttribute("Saimai_LocoAnim", "LocoIdle") end
                stopWalk()
                return
            end
            local flat = Vector3.new(wp.Position.X - hrp.Position.X, 0, wp.Position.Z - hrp.Position.Z)
            if flat.Magnitude > 0.05 then
                local dir = flat.Unit
                local nowObs = os.clock()
                if nowObs - lastObsCheck >= 0.08 then
                    lastObsCheck = nowObs
                    obsSteerDir = nil
                    obsRayParams.FilterDescendantsInstances = { char }
                    local fwdRay = Workspace:Raycast(hrp.Position, dir * 4.5, obsRayParams)
                    if fwdRay and fwdRay.Instance and fwdRay.Instance.CanCollide and math.abs(fwdRay.Normal.Y) < 0.55 then
                        local rightVec = Vector3.new(-dir.Z, 0, dir.X)
                        local rHit = Workspace:Raycast(hrp.Position, (dir * 0.5 + rightVec * 0.85).Unit * 5.0, obsRayParams)
                        local lHit = Workspace:Raycast(hrp.Position, (dir * 0.5 - rightVec * 0.85).Unit * 5.0, obsRayParams)
                        local rClear = (not rHit or not rHit.Instance.CanCollide) and 6.0 or rHit.Distance
                        local lClear = (not lHit or not lHit.Instance.CanCollide) and 6.0 or lHit.Distance
                        local side = (rClear >= lClear) and rightVec or -rightVec
                        obsSteerDir = (dir * 0.35 + side * 0.95).Unit
                    elseif not allowWater and not isCharInWater(hrp.Position) and xzDist(hrp.Position, targetPos) > 2.2 then
                        local edgeRay = Workspace:Raycast(hrp.Position + dir * 3.5 + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), obsRayParams)
                        if not edgeRay or edgeRay.Material == Enum.Material.Water then
                            local rightVec = Vector3.new(-dir.Z, 0, dir.X)
                            local rEdge = Workspace:Raycast(hrp.Position + (dir * 0.4 + rightVec * 0.9).Unit * 3.5 + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), obsRayParams)
                            local lEdge = Workspace:Raycast(hrp.Position + (dir * 0.4 - rightVec * 0.9).Unit * 3.5 + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), obsRayParams)
                            local rSafe = rEdge and rEdge.Material ~= Enum.Material.Water
                            local lSafe = lEdge and lEdge.Material ~= Enum.Material.Water
                            if rSafe or lSafe then
                                local side = rSafe and rightVec or -rightVec
                                obsSteerDir = (dir * 0.3 + side * 0.95).Unit
                            end
                        end
                    end
                end
                curMoveDir = obsSteerDir or dir
                hum:Move(curMoveDir, false)
                local lookCf = CFrame.lookAt(hrp.Position, hrp.Position + curMoveDir)
                hrp.CFrame = hrp.CFrame:Lerp(lookCf, 0.35)
                local remDist = xzDist(hrp.Position, targetPos)
                if remDist <= 6.5 then
                    hum.WalkSpeed = 12
                    if playingSprint or char:GetAttribute("Saimai_LocoAnim") ~= "LocoWalk" then
                        playingSprint = false
                        setLocoAnim(char, "LocoWalk", 0.12)
                    end
                else
                    local infStamOn = Options.InfStaminaEnabled and ((Options.InfStaminaEnabled._uiObj and Options.InfStaminaEnabled._uiObj.Get and Options.InfStaminaEnabled._uiObj:Get() == true) or Options.InfStaminaEnabled.Value == true)
                    if (tonumber(LocalPlayer:GetAttribute("Stamina")) or 100) > 8 or infStamOn then
                        if hum.WalkSpeed < 23 then hum.WalkSpeed = 23.5 end
                    end
                    if not playingSprint or char:GetAttribute("Saimai_LocoAnim") ~= "LocoSprint" then
                        playingSprint = true
                        setLocoAnim(char, "LocoSprint", 0.1)
                    end
                end
            end
            -- Stuck = no real position progress while trying to move (not just low velocity).
            local nowStuck = os.clock()
            if xzDist(hrp.Position, stuckPos) >= 0.6 then
                stuckPos = hrp.Position
                stuckAt = nowStuck
            end
            local grounded = hum.FloorMaterial ~= Enum.Material.Air
                and hum:GetState() ~= Enum.HumanoidStateType.Jumping
                and hum:GetState() ~= Enum.HumanoidStateType.Freefall
            if grounded and curMoveDir.Magnitude > 0.1 and (nowStuck - stuckAt) > 1.0 then
                if nowStuck - lastRepath > 1.6 and xzDist(hrp.Position, targetPos) > 6 then
                    lastRepath = nowStuck
                    local newWps = buildPath(hrp.Position)
                    if #newWps > 0 then
                        waypoints = newWps
                        wpIndex = 1
                    end
                end
                -- Only hop when an actual wall/obstacle blocks the way, not on open ground.
                local wallHit = Workspace:Raycast(hrp.Position, curMoveDir * 3.2, obsRayParams)
                local blocked = wallHit and wallHit.Instance and wallHit.Instance.CanCollide
                    and math.abs(wallHit.Normal.Y) < 0.55
                if not noAutoJump and blocked and nowStuck - lastJump > 1.2 then
                    lastJump = nowStuck
                    stuckAt = nowStuck
                    stuckPos = hrp.Position
                    hum.Jump = true
                end
            end
        end)
        while conn and conn.Connected do task.wait(0.05) end
        stopWalk()
        setSprint(false)
        setLocoAnim(LocalPlayer.Character, "LocoIdle", 0.14)
        if hum and hum.Parent then hum:Move(Vector3.zero, false) end
        return arrived
    end

    trackConn(LocalPlayer.Idled:Connect(function()
        if not alive() then return end
        local fOn = Options.AutoFishingEnabled and Options.AutoFishingEnabled.Value == true
        local gOn = Options.AutoGardenEnabled and Options.AutoGardenEnabled.Value == true
        if not (fOn or gOn) then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end))

    -- One merged "Roleplay" menu; categories switch with in-page tabs (Fishing | Garden | Car & Stash).
    local function addRpSection(catId, titleText, badge, col)
        local sec = addSection(RPPage, titleText, badge, col)
        if rpRegisterSection then rpRegisterSection(catId, sec) end
        return sec
    end
    -- Status/Waypoint cards placed FIRST, automation switches below (distinct Vanderlin layout)
    local fishSpotSec = addRpSection("fishing", "Pier Status & Waypoints", "STATUS", 1)
    local fishMainSec = addRpSection("fishing", "Auto Rod Loop", "FISH", 1)
    local fishEatSec = addRpSection("fishing", "Sustenance", "EAT", 2)
    local gardenSpotSec = addRpSection("garden", "Plot Status & Anchors", "STATUS", 1)
    local gardenMainSec = addRpSection("garden", "Plot Automation", "PLOT", 1)
    local carActSec = addRpSection("car", "Storage Status", "STATUS", 1)
    local carMainSec = addRpSection("car", "Vault & Trunk Guard", "VAULT", 1)
    local raidInfoSec = addRpSection("raid", "Heist Telemetry", "STATUS", 1)
    local raidMainSec = addRpSection("raid", "Safe Cracker", "HEIST", 1)
    if rpApplyCategory then rpApplyCategory("fishing") end
    stashStatusLbl = carActSec and carActSec:AddLabel({ Text = "Car Stash: Ready" }) or nil

    addToggle(carMainSec, "AutoStashEnabled", {
        Title = "Auto Deposit & Car Lock",
        Description = "Auto-transfers farm items, prevents car despawn & locks doors",
        Default = false,
    }):OnChanged(function(v)
        dualCoord.trunkFullAt = nil
        if v then
            if not dualCoord.stashBusy then
                task.spawn(function()
                    local veh = getOwnVehicle()
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local inOwnCar = veh and hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(veh)
                    if veh and not inOwnCar and veh:GetAttribute("Lock") ~= true then
                        toggleVehicleLock(veh, true)
                    end
                end)
            end
        else
            dualCoord.stashBusy = false
            setStashStatus("Idle")
        end
    end)
    addToggle(carMainSec, "AutoStashCabinetEnabled", {
        Title = "Garage Vault Shortcut (ตู้ลัดการาจ)",
        Description = "Prioritizes SAIMAI_Cabinet vault transfer without spawning a vehicle",
        Default = true,
    })
    local HungerCfg = loadSharedMod("HungerConfig")
    local RainbowRemotesFolder = ReplicatedStorage:FindFirstChild("RainbowRemotes")
    local UseSkinItemRemote = RainbowRemotesFolder and RainbowRemotesFolder:FindFirstChild("UseSkinItem")
    local lastAutoEatAt = 0

    local function tryAutoEat()
        if not alive() or not canRpActSafely() then return end
        if os.clock() - lastAutoEatAt < 4.0 then return end
        local hunger = tonumber(LocalPlayer:GetAttribute("SaimaiHunger"))
        if not hunger or hunger > 55 then return end
        if not (UseSkinItemRemote and UseSkinItemRemote:IsA("RemoteFunction")) then
            local rf = ReplicatedStorage:FindFirstChild("RainbowRemotes")
            UseSkinItemRemote = rf and rf:FindFirstChild("UseSkinItem")
            if not (UseSkinItemRemote and UseSkinItemRemote:IsA("RemoteFunction")) then return end
        end
        local candidates = {}
        local seen = {}
        local function addCand(id, dataName)
            if seen[id] then return end
            local cnt = getBagCountAndMax(dataName or id)
            if cnt <= 0 then return end
            local fill = (HungerCfg and type(HungerCfg.fillFor) == "function" and HungerCfg.fillFor(dataName or id))
                or (HungerCfg and HungerCfg.Food and HungerCfg.Food[dataName or id]) or 0
            if fill > 0 then
                seen[id] = true
                table.insert(candidates, { id = id, fill = fill })
            end
        end
        if RPItemsMod and type(RPItemsMod.SkinItems) == "table" then
            for _, item in ipairs(RPItemsMod.SkinItems) do
                if item and item.id then addCand(item.id, item.dataName or item.id) end
            end
        end
        for _, id in ipairs({ "Food", "Fried Pork", "Fried Banana", "Tea", "Lemon Tea", "Coke", "Strawberry Juice", "Water", "FailFood" }) do
            addCand(id, id)
        end
        if #candidates == 0 then
            if hunger <= 10 then
                pcall(function() stopAllFarms("No food left!") end)
                pcall(function() LocalPlayer:Kick("ไม่มีอาหารแล้วเว้ย") end)
            end
            return
        end
        local missing = 100 - hunger
        table.sort(candidates, function(a, b)
            local aFits = a.fill <= (missing + 10)
            local bFits = b.fill <= (missing + 10)
            if aFits ~= bFits then return aFits end
            if aFits then return a.fill > b.fill end
            return a.fill < b.fill
        end)
        local pick = candidates[1]
        if pick.fill >= 90 and hunger > 25 then return end
        lastAutoEatAt = os.clock()
        pcall(function() UseSkinItemRemote:InvokeServer(pick.id) end)
    end

    addToggle(fishEatSec, "AutoEatEnabled", {
        Title = "Auto Refill Hunger (กินอาหาร/น้ำ)",
        Description = "Automatically consumes food or drinks when hunger falls below 55%",
        Default = false,
    }):OnChanged(function(v)
        if v then task.spawn(tryAutoEat) end
    end)
    addButton(carActSec, {
        Title = "Deposit Inventory Now",
        Callback = function()
            dualCoord.trunkFullAt = nil
            task.spawn(function()
                local okP, errP = pcall(performCarStash, nil, false)
                if not okP then
                    dualCoord.stashBusy = false
                    setStashStatus("Stash error: " .. tostring(errP):sub(1, 30))
                end
            end)
        end,
    })

    local cachedNotice, cachedSubLbl, cachedTimerLbl = nil, nil, nil
    local cachedRemoveCard, cachedSmStorage = nil, nil
    isVehicleClearBannerActive = function()
        if not (cachedSmStorage and cachedSmStorage.Parent) then
            cachedSmStorage = ReplicatedStorage:FindFirstChild("ServerMessagesStorage")
        end
        if cachedSmStorage then
            local clearAt = cachedSmStorage:GetAttribute("VehicleClearAt")
            if type(clearAt) == "number" then
                local rem = clearAt - Workspace:GetServerTimeNow()
                if rem >= -1 and rem <= 30 then
                    return true
                end
            end
        end

        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local sm = pg and pg:FindFirstChild("ServerMessages")
        local ui = sm and sm:FindFirstChild("ServerMessages_UI")

        if not (cachedRemoveCard and cachedRemoveCard.Parent) then
            cachedRemoveCard = ui and ui:FindFirstChild("SaimaiRemoveCarCard") or nil
        end
        if cachedRemoveCard and cachedRemoveCard.Visible then
            for _, d in ipairs(cachedRemoveCard:GetDescendants()) do
                if d:IsA("TextLabel") then
                    local mm, ss = string.match(tostring(d.Text or ""), "^%s*(%d+):(%d+)%s*$")
                    if mm and ss then
                        local rem = (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0)
                        if rem >= 0 and rem <= 30 then
                            return true
                        end
                    end
                end
            end
        end

        if not (cachedNotice and cachedNotice.Parent) then
            cachedNotice = ui and ui:FindFirstChild("SaimaiBlushNotice") or nil
            cachedSubLbl = cachedNotice and cachedNotice:FindFirstChild("SubLabel", true) or nil
            cachedTimerLbl = cachedNotice and cachedNotice:FindFirstChild("TimerText", true) or nil
        end
        if not (cachedNotice and cachedNotice.Visible) then return false end
        if cachedSubLbl and cachedSubLbl:IsA("TextLabel") then
            local t = tostring(cachedSubLbl.Text or "")
            if string.find(t, "VEHICLE CLEAR", 1, true) and not string.find(t, "เรียบร้อย", 1, true) then
                if string.find(t, "กำลังลบ", 1, true) then
                    return true
                end
                if cachedTimerLbl and cachedTimerLbl:IsA("TextLabel") then
                    local mm, ss = string.match(tostring(cachedTimerLbl.Text or ""), "(%d+):(%d+)")
                    if mm and ss then
                        local rem = (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0)
                        return rem >= 0 and rem <= 30
                    end
                end
            end
        end
        return false
    end

    task.spawn(function()
        while alive() do
            task.wait(2.5)
            if not alive() then break end
            if not dualCoord.stashBusy and canRpActSafely() then
                local carGuardOn = Options.AutoStashEnabled and ((Options.AutoStashEnabled._uiObj and Options.AutoStashEnabled._uiObj.Get and Options.AutoStashEnabled._uiObj:Get() == true) or Options.AutoStashEnabled.Value == true)
                local autoEatOn = Options.AutoEatEnabled and ((Options.AutoEatEnabled._uiObj and Options.AutoEatEnabled._uiObj.Get and Options.AutoEatEnabled._uiObj:Get() == true) or Options.AutoEatEnabled.Value == true)
                local fOn = Options.AutoFishingEnabled and ((Options.AutoFishingEnabled._uiObj and Options.AutoFishingEnabled._uiObj.Get and Options.AutoFishingEnabled._uiObj:Get() == true) or Options.AutoFishingEnabled.Value == true)
                local gOn = Options.AutoGardenEnabled and ((Options.AutoGardenEnabled._uiObj and Options.AutoGardenEnabled._uiObj.Get and Options.AutoGardenEnabled._uiObj:Get() == true) or Options.AutoGardenEnabled.Value == true)

                if autoEatOn then
                    pcall(tryAutoEat)
                end

                if carGuardOn and not dualCoord.stashBusy then
                    local veh = getOwnVehicle()
                    local seat = veh and veh:FindFirstChild("Chassis") and veh.Chassis:FindFirstChild("VehicleSeat")
                    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                    local inOwnCar = veh and hum and hum.SeatPart and hum.SeatPart:IsDescendantOf(veh)
                    local isEntering = seat and (seat:GetAttribute("Entering") == true or seat:GetAttribute("Exiting") == true)
                    local isLocked = veh and veh:GetAttribute("Lock") == true
                    if veh and isLocked then
                        dualCoord.lastVehUnlockedAt = nil
                    elseif veh and not isLocked and not dualCoord.lastVehUnlockedAt then
                        dualCoord.lastVehUnlockedAt = os.clock()
                    end
                    local unlockGrace = dualCoord.lastVehUnlockedAt and (os.clock() - dualCoord.lastVehUnlockedAt < 8.0)
                    if veh and not inOwnCar and not isEntering and not isLocked and not unlockGrace then
                        pcall(toggleVehicleLock, veh, true)
                    end
                end

                local didStash = false
                local trunkCooling = dualCoord.trunkFullAt and (os.clock() - dualCoord.trunkFullAt <= 180)
                if carGuardOn and not trunkCooling and (fOn or gOn) then
                    local fullId = getFullFarmItem(1)
                    if fullId and canStashAnywhere() then
                        didStash = true
                        local okS, errS = pcall(performCarStash, "Near full: " .. fullId, false)
                        if not okS then
                            dualCoord.stashBusy = false
                            setStashStatus("Stash error: " .. tostring(errS):sub(1, 30))
                        end
                    end
                end

                if not didStash and not dualCoord.stashBusy and carGuardOn then
                    local clearUrgent = isVehicleClearBannerActive() and (os.clock() - dualCoord.lastCarSitAt > 60)
                    if clearUrgent then
                        local veh = getOwnVehicle()
                        if veh then
                            dualCoord.stashBusy = true
                            if dualCoord.stopFishingFn then pcall(dualCoord.stopFishingFn) end
                            setStashStatus("Vehicle Clear! Sitting & Locked...")
                            pcall(sitAndLockVehicle, veh, function() return alive() and dualCoord.stashBusy end, true)
                            dualCoord.lastCarSitAt = os.clock()
                            dualCoord.stashBusy = false
                            setStashStatus("Ready")
                        end
                    end
                end
            end
        end
    end)

    -- Submodule A: Auto Fishing
    if RPSet2Folder then
        local Request = RPSet2Folder:WaitForChild("Request", 10)
        local Push = RPSet2Folder:WaitForChild("Push", 10)
        local okCfg, RPSet2Config = pcall(require, SharedFolder and SharedFolder:WaitForChild("RPSet2Config", 10))
        if not okCfg or type(RPSet2Config) ~= "table" then RPSet2Config = {} end

        local fState = {
            enabled = false, status = "Idle", caught = 0, missed = 0,
            baitCount = nil, level = nil, activeToken = nil, fishingState = "idle",
            lastActionAt = 0, lastCatchAt = 0,
        }
        local fishStatusLbl = fishSpotSec:AddLabel({ Text = "Fishing: Idle | Caught: 0 | Bait: -" })
        rpFishBusyFn = function()
            return fState.enabled and (fState.fishingState ~= "idle" or fState.activeToken ~= nil)
        end

        local function invokeRP(action, ...)
            if not Request then return { ok = false, msg = "Missing Request" } end
            local args = table.pack(...)
            local ok, res = pcall(function() return Request:InvokeServer(action, table.unpack(args, 1, args.n)) end)
            return (ok and type(res) == "table") and res or { ok = false, msg = "Request failed" }
        end

        local function inFishingZone()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not (hrp and hrp:IsA("BasePart")) then return false end
            if type(RPSet2Config.inFishingZone) == "function" then
                local ok, inside = pcall(RPSet2Config.inFishingZone, hrp.Position)
                if ok then return inside == true end
            end
            local zone = Workspace:FindFirstChild("SaimaiFishingZone")
            if zone and zone:IsA("BasePart") then
                local rel = zone.CFrame:PointToObjectSpace(hrp.Position)
                local h = zone.Size * 0.5
                return math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z
            end
            return false
        end

        local lastFishText = ""
        local function updateFishStatus()
            local baitText = fState.baitCount ~= nil and tostring(fState.baitCount) or "-"
            local lvlText = fState.level ~= nil and tostring(fState.level) or "-"
            local txt = string.format("Fishing: %s | Caught: %d (Miss: %d) | Bait: %s (Lv.%s)", fState.status, fState.caught, fState.missed, baitText, lvlText)
            if txt ~= lastFishText then
                lastFishText = txt
                if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
                pcall(function() fishStatusLbl:Set(txt) end)
            end
        end

        local function applyFishTable(tbl)
            if type(tbl) ~= "table" then return end
            if tbl.level ~= nil then fState.level = tbl.level end
            local b = tbl.baitCount or tbl.bait or tbl.baits or tbl.Balt
            if type(b) == "number" then fState.baitCount = b end
        end

        local function refreshFishState()
            local res = invokeRP("fishState")
            if type(res) == "table" and res.level ~= nil then applyFishTable(res) end
            updateFishStatus()
        end

        local function solveTimingGame(spec)
            local gameToken = spec.token
            if type(spec.startsAt) == "number" and gameToken ~= nil then
                -- Current game flow: needle pos = fishNeedle(serverTime - startsAt + phase, period).
                -- Each tap must be sent as Request "fishTap" (tapToken) and returns { ok, retry, miss }.
                local segments = math.max(1, tonumber(spec.segments) or 1)
                local timeLimit = tonumber(spec.timeLimit) or 6
                local startsAt = spec.startsAt
                local phase = tonumber(spec.phase) or 0
                local minGap = tonumber(spec.minGap) or 0.1
                local ping = 0.08
                pcall(function() ping = LocalPlayer:GetNetworkPing() end)
                local latencyComp = math.clamp((tonumber(ping) or 0.08) * 0.5, 0.02, 0.12)
                local tapToken = gameToken
                local segIdx = 1
                local missCount = 0
                local lastSendRel = -1
                local attempts = 0
                local function serverRel()
                    return workspace:GetServerTimeNow() - startsAt
                end
                while alive() and fState.enabled and fState.activeToken == gameToken and segIdx <= segments do
                    local nowRel = serverRel()
                    if nowRel > timeLimit - 0.02 then break end
                    local period = tonumber(type(spec.periods) == "table" and spec.periods[segIdx]) or tonumber(spec.period) or 2.2
                    local center = tonumber(type(spec.centers) == "table" and spec.centers[segIdx]) or tonumber(spec.center) or 0.5
                    period = math.max(0.2, period)
                    center = math.clamp(center, 0.05, 0.95)
                    -- needle(t) hits zone center at t = center*period/2 - phase (rising)
                    -- and t = (2-center)*period/2 - phase (falling), repeating every period.
                    local earliestRel = math.max(nowRel + 0.01, lastSendRel + minGap + 0.02)
                    local tRising = center * period * 0.5 - phase
                    local tFall = (2 - center) * period * 0.5 - phase
                    local targetRel = nil
                    for _, tt in ipairs({ tRising, tFall }) do
                        local k = math.ceil((earliestRel + latencyComp - tt) / period)
                        local cand = tt + k * period
                        if targetRel == nil or cand < targetRel then targetRel = cand end
                    end
                    local sendAtRel = targetRel - latencyComp
                    if sendAtRel > timeLimit - 0.02 then break end
                    while true do
                        if not alive() or not fState.enabled or fState.activeToken ~= gameToken then return end
                        local remain = sendAtRel - serverRel()
                        if remain <= 0 then break end
                        if remain > 0.06 then
                            task.wait(math.min(0.04, remain - 0.04))
                        else
                            RunService.Heartbeat:Wait()
                        end
                    end
                    lastSendRel = serverRel()
                    attempts = attempts + 1
                    local res = invokeRP("fishTap", tapToken)
                    if type(res) == "table" and res.ok then
                        local newMiss = tonumber(res.miss) or missCount
                        local missed = (newMiss > missCount)
                        missCount = newMiss
                        if res.retry ~= nil then
                            tapToken = res.retry
                            if not missed then
                                segIdx = segIdx + 1
                            end
                        else
                            break
                        end
                    else
                        task.wait(0.06)
                    end
                    if attempts >= 16 then break end
                end
                if not alive() or not fState.enabled then return end
                if fState.activeToken == gameToken then
                    fState.status = "Reeling..."
                    updateFishStatus()
                end
                return
            end

            -- Legacy server flow (press timestamps submitted as one result)
            local token, t0, baseTime, presses = gameToken, os.clock(), 0, {}
            for seg = 1, (tonumber(spec.segments) or 1) do
                if not alive() or not fState.enabled or fState.activeToken ~= token then return end
                local period = (spec.periods and spec.periods[seg]) or 2.2
                local center = math.clamp((spec.centers and spec.centers[seg]) or 0.5, 0.05, 0.95)
                local halfW = math.clamp(((spec.widths and spec.widths[seg]) or spec.zoneWidth or 0.24) * 0.5, 0.04, 0.30)
                local hitPos = math.clamp(center - halfW * 0.68, 0.05, 0.95)
                local c1, c2 = hitPos * period * 0.5, (2 - hitPos) * period * 0.5
                local dt = (c1 >= 0.12 and c1) or (c2 >= 0.12 and c2) or (c1 + period)
                local targetTime = baseTime + dt
                while os.clock() - t0 < targetTime do
                    if not alive() or not fState.enabled or fState.activeToken ~= token then return end
                    if (targetTime - (os.clock() - t0)) > 0.04 then task.wait(0.02) else RunService.Heartbeat:Wait() end
                end
                local hitT = os.clock() - t0
                table.insert(presses, hitT)
                baseTime = hitT
            end
            if not alive() or not fState.enabled or fState.activeToken ~= token then return end
            fState.status = "Reeling..."
            updateFishStatus()
            local res = invokeRP("fishGameResult", token, { presses = presses })
            if type(res) == "table" and res.level ~= nil then applyFishTable(res) end
        end

        if Push then
            trackConn(Push.OnClientEvent:Connect(function(payload, maybeData)
                if not alive() then return end
                local data = type(payload) == "table" and payload or (type(maybeData) == "table" and maybeData or {})
                local kind = type(payload) == "table" and data.kind or payload
                if kind == "fishCast" then
                    fState.fishingState = "wait"
                    fState.lastActionAt = os.clock()
                    if fState.enabled then fState.status = "Waiting for Bite..." updateFishStatus() end
                elseif kind == "fishGame" and type(data.spec) == "table" then
                    local spec = data.spec
                    fState.fishingState = "bite"
                    fState.activeToken = spec.token
                    fState.lastActionAt = os.clock()
                    if fState.enabled then
                        fState.status = "Minigame"
                        updateFishStatus()
                        task.spawn(function()
                            if spec.id == "timing" or spec.id == nil then solveTimingGame(spec) end
                        end)
                    end
                elseif kind == "fishGameEnd" then
                    if fState.activeToken == data.token then fState.activeToken = nil end
                    if fState.fishingState == "bite" then fState.fishingState = "idle" end
                    fState.lastActionAt = os.clock()
                elseif kind == "toast" and fState.enabled then
                    local msg = tostring(data.msg or "")
                    if isBagFullMessage(msg) then triggerBagFull(msg) end
                elseif kind == "fishCatch" then
                    fState.activeToken = nil
                    fState.fishingState = "idle"
                    fState.lastCatchAt = os.clock()
                    fState.lastActionAt = os.clock()
                    if type(data.state) == "table" then applyFishTable(data.state) end
                    if data.missed then fState.missed = fState.missed + 1 else fState.caught = fState.caught + 1 end
                    fState.status = fState.enabled and "Recasting..." or "Idle"
                    updateFishStatus()
                    if fState.enabled then
                        task.delay(0.02, function()
                            if alive() and fState.enabled and fState.fishingState == "idle" and fState.activeToken == nil and canRpActSafely() and inFishingZone() and not dualCoord.gardenBusy and not (dualCoord.isGardenEngaged and dualCoord.isGardenEngaged()) and not dualCoord.stashBusy then
                                fState.lastActionAt = os.clock()
                                local res = invokeRP("fishCast")
                                if res.ok then
                                    if dualCoord.gardenBusy or dualCoord.stashBusy or not fState.enabled then
                                        fState.fishingState = "idle"
                                        fState.activeToken = nil
                                        fState.status = dualCoord.gardenBusy and "Paused (Garden)" or (dualCoord.stashBusy and "Paused (Car Stash)" or "Idle")
                                        updateFishStatus()
                                        invokeRP("fishStop")
                                    else
                                        fState.fishingState = "wait" applyFishTable(res) fState.status = "Waiting for Bite..." updateFishStatus()
                                    end
                                end
                            end
                        end)
                    end
                end
            end))
        end

        table.insert(dualCoord.stopAllFns, function(reason)
            if fState.enabled then
                fState.enabled = false
                fState.stopReason = "Bag Full"
                if Options.AutoFishingEnabled and Options.AutoFishingEnabled.SetValue then Options.AutoFishingEnabled:SetValue(false, true) end
                fState.activeToken = nil
                fState.fishingState = "idle"
                fState.status = "Stopped (Bag Full)"
                updateFishStatus()
                task.spawn(function() invokeRP("fishStop") end)
                if KrozWin and KrozWin.Notify then KrozWin:Notify({ Title = "Bag Full", Text = tostring(reason or "Inventory full!"), Duration = 4 }) end
            end
        end)

        dualCoord.stopFishingFn = function()
            local wasBusy = fState.fishingState ~= "idle" or fState.activeToken ~= nil
            fState.activeToken = nil
            fState.fishingState = "idle"
            if wasBusy then
                fState.status = "Paused (Garden)"
                updateFishStatus()
            end
            -- Always send fishStop when auto-fishing is on: a fishCast invoke may be in flight
            -- while fishingState is still "idle", so checking state alone misses it.
            if wasBusy or fState.enabled then
                task.spawn(function() invokeRP("fishStop") end)
            end
        end

        local function isToggleOn(opt)
            if not opt then return false end
            if opt._uiObj and opt._uiObj.Get then
                return opt._uiObj:Get() == true
            end
            return opt.Value == true
        end

        local function stepFishing()
            local optOn = isToggleOn(Options.AutoFishingEnabled)
            if optOn ~= fState.enabled then
                fState.enabled = optOn
                if fState.enabled then
                    fState.status = "Starting..."
                    task.spawn(refreshFishState)
                else
                    fState.activeToken = nil
                    fState.fishingState = "idle"
                    fState.status = "Idle"
                    task.spawn(function() invokeRP("fishStop") end)
                end
                updateFishStatus()
            end
            if not fState.enabled then return end
            if dualCoord.customFishingSpot then
                dualCoord.fishingSpot = dualCoord.customFishingSpot
            end
            local curHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local spotRef = dualCoord.customFishingSpot or dualCoord.fishingSpot
            local distToSpotXZ = (spotRef ~= nil and curHrp ~= nil)
                and Vector3.new(curHrp.Position.X - spotRef.X, 0, curHrp.Position.Z - spotRef.Z).Magnitude
                or 0
            local offHeight = (spotRef ~= nil and curHrp ~= nil)
                and math.abs(curHrp.Position.Y - spotRef.Y) > 3.5
                or false
            local spotTol = dualCoord.customFishingSpot and 2.5 or 4.0
            local needWalkToSpot = (not inFishingZone()) or (spotRef ~= nil and curHrp ~= nil and (distToSpotXZ > spotTol or offHeight))
            local gardenEngaged = dualCoord.gardenBusy or (dualCoord.isGardenEngaged and dualCoord.isGardenEngaged())
            if gardenEngaged or dualCoord.stashBusy then
                fState.status = dualCoord.stashBusy and "Paused (Car Stash)" or "Paused (Garden)"
                updateFishStatus()
                return
            elseif not canRpActSafely() then
                fState.status = "Paused (" .. tostring(rpActBlockReason() or "Busy") .. ")"
                updateFishStatus()
                return
            elseif needWalkToSpot then
                if fState.fishingState ~= "idle" or fState.activeToken ~= nil then
                    fState.activeToken = nil
                    fState.fishingState = "idle"
                    invokeRP("fishStop")
                end
                if not dualCoord.fishingSpot then
                    local zone = Workspace:FindFirstChild("SaimaiFishingZone")
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if zone and zone:IsA("BasePart") and hrp then
                        local rp = RaycastParams.new()
                        rp.FilterType = Enum.RaycastFilterType.Exclude
                        rp.FilterDescendantsInstances = { char }
                        local toZone = Vector3.new(zone.Position.X - hrp.Position.X, 0, zone.Position.Z - hrp.Position.Z)
                        local dir = toZone.Magnitude > 0.1 and toZone.Unit or Vector3.new(1, 0, 0)
                        for d = 10, 140, 10 do
                            local ray = Workspace:Raycast(hrp.Position + dir * d + Vector3.new(0, 18, 0), Vector3.new(0, -40, 0), rp)
                            if ray and ray.Material ~= Enum.Material.Water then
                                local standPos = ray.Position + Vector3.new(0, 3, 0)
                                local rel = zone.CFrame:PointToObjectSpace(standPos)
                                local h = zone.Size * 0.5
                                if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z then
                                    dualCoord.fishingSpot = standPos
                                    break
                                end
                            end
                        end
                    end
                end
                if dualCoord.fishingSpot then
                    fState.status = dualCoord.customFishingSpot and "Returning to Saved Spot..." or "Returning to Pier..."
                    updateFishStatus()
                    if not rpWalkNear(dualCoord.fishingSpot, 2.5, 28, function() return isToggleOn(Options.AutoFishingEnabled) and not dualCoord.gardenBusy and not (dualCoord.isGardenEngaged and dualCoord.isGardenEngaged()) and not dualCoord.stashBusy end) then
                        return
                    end
                    local afterHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if afterHrp and dualCoord.customFishingCFrame then
                        local look = dualCoord.customFishingCFrame.LookVector
                        local flatLook = Vector3.new(look.X, 0, look.Z)
                        if flatLook.Magnitude > 0.05 then
                            afterHrp.CFrame = CFrame.lookAt(afterHrp.Position, afterHrp.Position + flatLook.Unit)
                        end
                    end
                else
                    fState.status = "Go to Pier Zone"
                    updateFishStatus()
                    return
                end
            end
            if fState.activeToken ~= nil and (os.clock() - fState.lastActionAt > 14) then
                fState.activeToken = nil
                fState.fishingState = "idle"
            end
            if fState.activeToken == nil then
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrp and not dualCoord.fishingSpot then dualCoord.fishingSpot = hrp.Position end
                local now = os.clock()
                if fState.fishingState == "bite" and (now - fState.lastActionAt > 1.5) then
                    fState.fishingState = "idle"
                end
                local idleWait = (fState.lastCatchAt > 0 and now - fState.lastCatchAt < 0.2) and false or true
                if fState.fishingState == "idle" and idleWait and (now - fState.lastActionAt >= 0.25) then
                    fState.lastActionAt = now
                    fState.status = "Casting..."
                    updateFishStatus()
                    local res = invokeRP("fishCast")
                    if res.ok then
                        if dualCoord.gardenBusy or dualCoord.stashBusy or not fState.enabled then
                            -- Garden/stash took over while the cast invoke was in flight: cancel it.
                            fState.fishingState = "idle"
                            fState.activeToken = nil
                            fState.status = dualCoord.gardenBusy and "Paused (Garden)" or (dualCoord.stashBusy and "Paused (Car Stash)" or "Idle")
                            invokeRP("fishStop")
                        else
                            fState.fishingState = "wait"
                            applyFishTable(res)
                            fState.status = "Waiting for Bite..."
                        end
                    else
                        local msg = tostring(res.msg or "Cast failed")
                        fState.status = msg
                        if isBagFullMessage(msg) then
                            triggerBagFull(msg)
                        elseif string.find(msg, "เหยื่อ", 1, true) then
                            fState.enabled = false
                            fState.stopReason = "No Bait"
                            if Options.AutoFishingEnabled and Options.AutoFishingEnabled.SetValue then Options.AutoFishingEnabled:SetValue(false, true) end
                            fState.status = "Stopped (No Bait)"
                            if KrozWin and KrozWin.Notify then KrozWin:Notify({ Title = "Out of Bait", Text = msg, Duration = 4 }) end
                        end
                    end
                    updateFishStatus()
                elseif fState.fishingState == "wait" and (now - fState.lastActionAt > 12) then
                    fState.fishingState = "idle"
                    fState.lastActionAt = now - 2.0
                end
            end
        end

        task.spawn(function()
            while alive() do
                task.wait(fState.enabled and (dualCoord.stashBusy and 0.2 or 0.25) or 1.0)
                if not alive() then break end
                local okS, errS = pcall(stepFishing)
                if not okS then
                    fState.status = "Err: " .. tostring(errS):sub(1, 35)
                    updateFishStatus()
                end
            end
        end)

        addToggle(fishMainSec, "AutoFishingEnabled", {
            Title = "Continuous Fishing",
            Description = "Auto-cast, center-hit minigame & auto-stop when bag is full",
            Default = false,
        }):OnChanged(function(v)
            fState.enabled = v == true
            fState.lastActionAt = 0
            fState.activeToken = nil
            fState.fishingState = "idle"
            if fState.enabled then
                fState.stopReason = nil
                if dualCoord.customFishingSpot then
                    dualCoord.fishingSpot = dualCoord.customFishingSpot
                elseif inFishingZone() then
                    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then dualCoord.fishingSpot = hrp.Position end
                end
                fState.status = "Starting..."
                task.spawn(refreshFishState)
            else
                fState.activeToken = nil
                fState.fishingState = "idle"
                dualCoord.fishingSpot = dualCoord.customFishingSpot
                if fState.stopReason then
                    fState.status = "Stopped (" .. tostring(fState.stopReason) .. ")"
                    fState.stopReason = nil
                else
                    fState.status = "Idle"
                end
                task.spawn(function() invokeRP("fishStop") end)
            end
            updateFishStatus()
        end)

        addButton(fishSpotSec, {
            Title = "Save Pier Position",
            Callback = function()
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                dualCoord.customFishingSpot = hrp.Position
                dualCoord.customFishingCFrame = hrp.CFrame
                dualCoord.fishingSpot = hrp.Position
                savedSpots.fishing = hrp.Position
                savedSpots.fishingCFrame = hrp.CFrame
                KrozWin:Notify({ Title = "Fishing", Text = inFishingZone() and "Fishing spot saved (exact)!" or "Saved (outside Pier Zone)", Duration = 2 })
            end,
        })
        addButton(fishSpotSec, {
            Title = "Reset Pier Position",
            Callback = function()
                dualCoord.customFishingSpot = nil
                dualCoord.customFishingCFrame = nil
                savedSpots.fishing = nil
                savedSpots.fishingCFrame = nil
                if not fState.enabled then dualCoord.fishingSpot = nil end
                KrozWin:Notify({ Title = "Fishing", Text = "Fishing spot cleared", Duration = 2 })
            end,
        })
        task.spawn(refreshFishState)
    else
        fishSpotSec:AddLabel({ Text = "Fishing: Available in Roleplay server only." })
    end

    -- Submodule B: Full Auto Garden
    if SaimaiGardenFolder then
        local GardenRules = require(SaimaiGardenFolder:WaitForChild("GardenRules", 10))
        local GardenEvent = SaimaiGardenFolder:WaitForChild("GardenEvent", 10)
        local GardenRequest = SaimaiGardenFolder:WaitForChild("GardenRequest", 10)

        local gState = {
            enabled = false, status = "Idle", seq = 0, serverState = nil,
            activeJob = nil, jobStartedAt = 0, harvested = 0, watered = 0,
            anchorPos = savedSpots.garden, customAnchorPos = savedSpots.garden,
            seaSpot = savedSpots.water, customSeaSpot = savedSpots.water,
            lastPlantFail = 0, lastRestoreFail = 0, restoreFails = 0, lastSeaFail = 0, skipUntil = {},
        }
        local gardenStatusLbl = gardenSpotSec:AddLabel({ Text = "Garden: Idle | Plots: -/6 | Can: -/6" })

        -- Garden is "engaged" while busy or briefly after releasing, so fishing does not
        -- start walking back to the pier during short garden gaps (prevents ping-pong).
        dualCoord.isGardenEngaged = function()
            if dualCoord.gardenBusy then return true end
            return dualCoord.gardenIdleAt ~= nil and (os.clock() - dualCoord.gardenIdleAt) < 2.5
        end

        local function setGardenerActive()
            dualCoord.gardenBusy = true
            dualCoord.gardenIdleAt = nil
            if dualCoord.stopFishingFn then pcall(dualCoord.stopFishingFn) end
        end

        local function getItemValue(name)
            for _, fName in ipairs({ "PlayerData", "Inventory", "Backpack", "Data", "Stats" }) do
                local f = LocalPlayer:FindFirstChild(fName)
                local obj = f and f:FindFirstChild(name)
                if obj and obj:IsA("ValueBase") then return tonumber(obj.Value) or 0 end
            end
            return nil
        end

        local lastGardenText = ""
        local function updateGardenStatus()
            local plotsCount = (gState.serverState and type(gState.serverState.plots) == "table") and #gState.serverState.plots or "-"
            local canVal = (gState.serverState and gState.serverState.can ~= nil) and gState.serverState.can or "-"
            local txt = string.format("Garden: %s | Plots: %s/%d | Can: %s/%d | Harvest: %d", gState.status, tostring(plotsCount), GardenRules.limit or 6, tostring(canVal), GardenRules.capacity or 6, gState.harvested)
            if txt ~= lastGardenText then
                lastGardenText = txt
                if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
                pcall(function() gardenStatusLbl:Set(txt) end)
            end
        end

        local gcSendFn, gcSeqIdx, gcBusyIdx, gcScannedAt = nil, nil, nil, 0
        local function syncFromGardenClient()
            if gcSendFn and gcSeqIdx and debug and type(debug.getupvalue) == "function" then
                local okV, curSeq = pcall(debug.getupvalue, gcSendFn, gcSeqIdx)
                if okV and type(curSeq) == "number" and curSeq > gState.seq then gState.seq = curSeq end
                return gState.serverState ~= nil
            end
            if os.clock() - gcScannedAt < 5 then return gState.serverState ~= nil end
            gcScannedAt = os.clock()
            if type(getgc) ~= "function" or not (debug and type(debug.getupvalues) == "function" and type(debug.setupvalue) == "function") then return false end
            pcall(function()
                for _, fn in ipairs(getgc(false)) do
                    if type(fn) == "function"
                        and (type(islclosure) ~= "function" or islclosure(fn))
                        and (type(isexecutorclosure) ~= "function" or not isexecutorclosure(fn)) then
                        local okI, info = pcall(debug.getinfo, fn)
                        if okI and info and info.source and string.find(info.source, "GardenClient") then
                            local okU, ups = pcall(debug.getupvalues, fn)
                            if okU and type(ups) == "table" then
                                local seqIdx, seqVal, busyIdx
                                for idx, v in pairs(ups) do
                                    if type(v) == "table" and v.plots ~= nil and v.can ~= nil then
                                        gState.serverState = v
                                    elseif info.name == "send" then
                                        -- GardenClient.send upvalues: seq counter = integer >= 0,
                                        -- busy lock (u20) = false or os.clock() (float).
                                        if type(v) == "number" and v >= 0 and v < 1000000 and math.floor(v) == v then
                                            if seqIdx == nil or v < seqVal then seqIdx, seqVal = idx, v end
                                        elseif busyIdx == nil and (type(v) == "boolean" or type(v) == "number") then
                                            busyIdx = idx
                                        end
                                    end
                                end
                                if info.name == "send" and seqIdx then
                                    gcSendFn, gcSeqIdx, gcBusyIdx = fn, seqIdx, busyIdx
                                    if seqVal > gState.seq then gState.seq = seqVal end
                                end
                            end
                        end
                    end
                end
            end)
            return gState.serverState ~= nil
        end

        local function sendGarden(action, arg)
            if not syncFromGardenClient() then
                gState.status = "Unsafe Executor (No GC Sync)"
                return false
            end
            if gcSendFn and gcSeqIdx then
                -- Call the real GardenClient.send (clearing its busy lock first) so its own
                -- seq counter increments exactly like the game UI and the server accepts it.
                if gcBusyIdx and debug and type(debug.setupvalue) == "function" then
                    pcall(debug.setupvalue, gcSendFn, gcBusyIdx, false)
                end
                local okCall = pcall(gcSendFn, action, arg)
                local okV, curSeq = pcall(debug.getupvalue, gcSendFn, gcSeqIdx)
                if okV and type(curSeq) == "number" and curSeq > gState.seq then gState.seq = curSeq end
                if okCall then return true end
            end
            gState.seq = gState.seq + 1
            if gcSendFn and gcSeqIdx and debug and type(debug.setupvalue) == "function" then
                pcall(debug.setupvalue, gcSendFn, gcSeqIdx, gState.seq)
            end
            pcall(function() GardenRequest:FireServer(gState.seq, action, arg) end)
            return true
        end

        local function getMyPlots()
            local folder = Workspace:FindFirstChild("SaimaiCarrotPlots")
            if not folder then return {} end
            local now, list = Workspace:GetServerTimeNow(), {}
            for _, child in ipairs(folder:GetChildren()) do
                local w, a, s = child:GetAttribute("Watered"), child:GetAttribute("Age"), child:GetAttribute("Stamp")
                if w and a and s and child:GetAttribute("Owner") == LocalPlayer.UserId then
                    local pos = child:GetAttribute("Position")
                    local paused = child:GetAttribute("Paused") == true
                    if not paused then a = math.min(GardenRules.total or 360, w * (GardenRules.dose or 120), a + math.max(0, now - s)) end
                    if pos then
                        table.insert(list, { name = child.Name, pos = pos, n = w, age = a, fed = child:GetAttribute("Fed") == true, paused = paused })
                    end
                end
            end
            return list
        end

        local plantSpotCache, plantSpotFailAt, plantSpotFailMsg = nil, 0, nil
        local function checkPlantSpot(pos)
            local grounded = (type(GardenRules.ground) == "function" and GardenRules.ground(pos)) or pos
            if not grounded then return nil, "no ground" end
            local ok, resPos, err = pcall(GardenRules.resolve, grounded)
            if not ok then return nil, "resolve error" end
            if not resPos then return nil, tostring(err or "invalid spot") end
            local folder = Workspace:FindFirstChild("SaimaiCarrotPlots")
            if folder then
                for _, c in ipairs(folder:GetChildren()) do
                    local p = c:GetAttribute("Position")
                    if p and GardenRules.overlap(resPos, p) then return nil, "spot occupied" end
                end
            end
            return resPos
        end

        local function findPlantSpot(anchor)
            if plantSpotCache then
                local resPos = checkPlantSpot(plantSpotCache)
                if resPos then return resPos end
                plantSpotCache = nil
            end
            local now = os.clock()
            if plantSpotFailAt > 0 and (now - plantSpotFailAt) < 8 and plantSpotFailMsg then
                return nil, plantSpotFailMsg
            end
            local base = anchor or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character.HumanoidRootPart.Position)
            if not base then return nil, "no anchor" end
            local offsets = { Vector3.new(0, 0, 0) }
            for ring = 1, 2 do
                local d = ring * 6.2
                for _, off in ipairs({
                    Vector3.new(d, 0, d), Vector3.new(-d, 0, d), Vector3.new(d, 0, -d), Vector3.new(-d, 0, -d),
                    Vector3.new(d, 0, 0), Vector3.new(-d, 0, 0), Vector3.new(0, 0, d), Vector3.new(0, 0, -d),
                }) do
                    table.insert(offsets, off)
                end
            end
            local lastReason = nil
            for _, off in ipairs(offsets) do
                local resPos, err = checkPlantSpot(base + off)
                if resPos then
                    plantSpotCache, plantSpotFailAt, plantSpotFailMsg = resPos, 0, nil
                    return resPos
                end
                lastReason = lastReason or err
            end
            plantSpotFailAt = os.clock()
            plantSpotFailMsg = lastReason or "no valid spot"
            return nil, plantSpotFailMsg
        end

        local seaSpotCache = nil
        local function findSeaSpot()
            local canCheck = type(GardenRules.sea) == "function"
            local function valid(p)
                if not (p and canCheck) then return false end
                local ok, hit = pcall(GardenRules.sea, p)
                return ok and hit ~= nil
            end
            if gState.customSeaSpot and valid(gState.customSeaSpot) then return gState.customSeaSpot end
            if gState.customSeaSpot and canCheck then
                -- Saved water spot is no longer valid (water moved/edge changed): probe around it.
                local c = gState.customSeaSpot
                for r = 2, 12, 2 do
                    for deg = 0, 330, 30 do
                        local rad = math.rad(deg)
                        local cand = Vector3.new(c.X + math.cos(rad) * r, c.Y, c.Z + math.sin(rad) * r)
                        local g = (type(GardenRules.ground) == "function" and GardenRules.ground(cand)) or cand
                        if valid(g) then gState.seaSpot = g return g end
                    end
                end
            end
            if seaSpotCache and valid(seaSpotCache) then return seaSpotCache end
            if gState.seaSpot and valid(gState.seaSpot) then seaSpotCache = gState.seaSpot return gState.seaSpot end
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return nil end
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances = { char }
            for r = 6, 120, 8 do
                for deg = 0, 330, 30 do
                    local rad = math.rad(deg)
                    local ray = Workspace:Raycast(Vector3.new(hrp.Position.X + math.cos(rad) * r, hrp.Position.Y + 8, hrp.Position.Z + math.sin(rad) * r), Vector3.new(0, -35, 0), rp)
                    if ray and ray.Material ~= Enum.Material.Water then
                        local standPos = ray.Position + Vector3.new(0, 3, 0)
                        if valid(standPos) then
                            gState.seaSpot = standPos
                            seaSpotCache = standPos
                            return standPos
                        end
                    end
                end
            end
            return nil
        end

        local function waitJobEnd(timeoutSec)
            local startDeadline = os.clock() + 1.2
            while alive() and gState.enabled and gState.activeJob == nil and os.clock() < startDeadline do task.wait(0.05) end
            if gState.activeJob == nil then return false end
            local deadline = os.clock() + (timeoutSec or 7)
            while alive() and gState.enabled and gState.activeJob ~= nil and os.clock() < deadline do task.wait(0.15) end
            gState.activeJob = nil
            return true
        end

        table.insert(dualCoord.stopAllFns, function(reason)
            if gState.enabled then
                gState.enabled = false
                gState.stopReason = "Bag Full"
                if Options.AutoGardenEnabled and Options.AutoGardenEnabled.SetValue then Options.AutoGardenEnabled:SetValue(false, true) end
                gState.activeJob = nil
                dualCoord.gardenBusy = false
                dualCoord.gardenIdleAt = nil
                gState.status = "Stopped (Bag Full)"
                updateGardenStatus()
                if KrozWin and KrozWin.Notify then KrozWin:Notify({ Title = "Bag Full", Text = tostring(reason or "Inventory full!"), Duration = 4 }) end
            end
        end)

        trackConn(GardenEvent.OnClientEvent:Connect(function(kind, a)
            if not alive() then return end
            if kind == "state" and type(a) == "table" then
                gState.serverState = a
                updateGardenStatus()
            elseif kind == "job" and type(a) == "table" then
                gState.activeJob = a
                gState.jobStartedAt = os.clock()
            elseif kind == "message" then
                gState.activeJob = nil
                local msg = tostring(a or "")
                if gState.enabled and isBagFullMessage(msg) then triggerBagFull(msg) end
            elseif kind == "stop" then
                if gState.activeJob and (a == nil or gState.activeJob.token == a) then
                    if gState.activeJob.action == "harvest" then gState.harvested = gState.harvested + 1
                    elseif gState.activeJob.action == "water" then gState.watered = gState.watered + 1 end
                    gState.activeJob = nil
                    updateGardenStatus()
                end
            end
        end))

        local function stepGarden()
            local optOn = (Options.AutoGardenEnabled and Options.AutoGardenEnabled._uiObj and Options.AutoGardenEnabled._uiObj.Get)
                and (Options.AutoGardenEnabled._uiObj:Get() == true)
                or (Options.AutoGardenEnabled and Options.AutoGardenEnabled.Value == true)
            if optOn ~= gState.enabled then
                gState.enabled = optOn
                gState.activeJob = nil
                if gState.enabled then
                    gState.stopReason = nil
                    syncFromGardenClient()
                    if gState.customAnchorPos then gState.anchorPos = gState.customAnchorPos end
                    gState.status = "Starting..."
                else
                    dualCoord.gardenBusy = false
                    dualCoord.gardenIdleAt = nil
                    if gState.stopReason then
                        gState.status = "Stopped (" .. tostring(gState.stopReason) .. ")"
                        gState.stopReason = nil
                    else
                        gState.status = "Idle"
                    end
                end
                updateGardenStatus()
            end
            if not gState.enabled then dualCoord.gardenBusy = false return end
            if dualCoord.stashBusy then
                gState.status = "Paused (Car Stash)"
                updateGardenStatus()
                dualCoord.gardenBusy = false
                return
            end
            local blockedReason = rpActBlockReason()
            if blockedReason then
                gState.status = "Paused (" .. tostring(blockedReason) .. ")"
                updateGardenStatus()
                dualCoord.gardenBusy = false
                return
            end
            if gState.activeJob ~= nil then
                if os.clock() - gState.jobStartedAt > 8 then gState.activeJob = nil else return end
            end
            if not gState.serverState then syncFromGardenClient() end
            local gardenBag = GardenRules.bag or 25
            local carrotCount = getItemValue("Carrot")
            if carrotCount and carrotCount >= gardenBag then
                -- Bag already full: stop immediately with a clear reason (or hand off to Auto Stash)
                -- instead of waiting for a ripe plot and silently flipping the toggle off.
                gState.status = string.format("Bag Full (Carrot %d/%d)", carrotCount, gardenBag)
                updateGardenStatus()
                triggerBagFull(string.format("Carrot bag full %d/%d", carrotCount, gardenBag))
                return
            end
            local myPlots = getMyPlots()
            if not gState.anchorPos then
                gState.anchorPos = (#myPlots > 0 and myPlots[1].pos) or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character.HumanoidRootPart.Position)
            end

            local nowClk = os.clock()
            local ripePlot
            for _, p in ipairs(myPlots) do
                if p.age >= (GardenRules.total or 360) and (gState.skipUntil[p.name] or 0) <= nowClk then ripePlot = p break end
            end
            if ripePlot then
                local carrots = getItemValue("Carrot")
                if carrots and carrots >= (GardenRules.bag or 25) then triggerBagFull("Carrot bag full!") return end
                setGardenerActive()
                gState.status = "Harvesting..."
                updateGardenStatus()
                if rpWalkNear(ripePlot.pos, 6.0, 14, function() return gState.enabled end) and gState.enabled then
                    sendGarden("harvest", ripePlot.name) waitJobEnd(5) sendGarden("state", nil)
                else
                    gState.skipUntil[ripePlot.name] = os.clock() + 12
                end
                return
            end

            local unplacedId
            if gState.serverState and type(gState.serverState.plots) == "table" then
                for _, p in ipairs(gState.serverState.plots) do if p.pos == nil then unplacedId = p.id break end end
            end
            local plotCount = (gState.serverState and type(gState.serverState.plots) == "table") and #gState.serverState.plots or #myPlots
            local seeds = getItemValue("CarrotSeed")
            local restoreCooldown = math.min(60, 10 + (gState.restoreFails or 0) * 10)
            local restoreReady = unplacedId ~= nil and (nowClk - gState.lastRestoreFail >= restoreCooldown)
            -- A restore that cannot place must not block normal plant/water/feed on existing plots,
            -- so restore only runs on its own (backoff) slot; plant placeholders count toward limit.
            local plantReady = (not unplacedId) and (plotCount < (GardenRules.limit or 6)) and (seeds == nil or seeds >= 1) and (nowClk - gState.lastPlantFail > 10)
            if plantReady or restoreReady then
                local spot, spotErr = findPlantSpot(gState.anchorPos)
                if spot then
                    local doRestore = unplacedId ~= nil
                    setGardenerActive()
                    gState.status = doRestore and "Restoring..." or "Planting..."
                    updateGardenStatus()
                    if rpWalkNear(spot, 6.0, 14, function() return gState.enabled end) and gState.enabled then
                        sendGarden(doRestore and "restore" or "plant", { pos = spot, id = doRestore and unplacedId or nil })
                        local jobOk = waitJobEnd(7)
                        if not jobOk then
                            if doRestore then
                                gState.lastRestoreFail = os.clock()
                                gState.restoreFails = (gState.restoreFails or 0) + 1
                            else
                                gState.lastPlantFail = os.clock()
                            end
                        elseif doRestore then
                            gState.lastRestoreFail = 0
                            gState.restoreFails = 0
                        end
                        sendGarden("state", nil)
                    else
                        if doRestore then
                            gState.lastRestoreFail = os.clock()
                            gState.restoreFails = (gState.restoreFails or 0) + 1
                        else
                            gState.lastPlantFail = os.clock()
                        end
                    end
                    return
                else
                    -- No valid plant spot: report why instead of failing silently, and back off.
                    gState.status = "No plant spot: " .. tostring(spotErr or "invalid")
                    if unplacedId then
                        gState.lastRestoreFail = os.clock()
                        gState.restoreFails = (gState.restoreFails or 0) + 1
                    else
                        gState.lastPlantFail = os.clock()
                    end
                    updateGardenStatus()
                end
            end

            local waterPlot
            for _, p in ipairs(myPlots) do
                if not p.paused and GardenRules.canWater(p) and (gState.skipUntil[p.name] or 0) <= nowClk then waterPlot = p break end
            end
            if waterPlot then
                local canLvl = gState.serverState and tonumber(gState.serverState.can) or 6
                if canLvl < 1 then
                    local seaClk = os.clock()
                    if seaClk - (gState.lastSeaFail or 0) >= 8 then
                        setGardenerActive()
                        gState.status = "Refilling Water..."
                        updateGardenStatus()
                        -- maxDist 5.5 stays inside GardenRules.scoopRadius (9); allowWater lets pathfinding reach the bank.
                        local sea = findSeaSpot()
                        if sea and rpWalkNear(sea, 5.5, 16, function() return gState.enabled end, false, true) and gState.enabled then
                            sendGarden("fill", nil) waitJobEnd(4) sendGarden("state", nil)
                            return
                        end
                        gState.lastSeaFail = os.clock()
                        gState.seaSpot = nil
                        seaSpotCache = nil
                        gState.skipUntil[waterPlot.name] = os.clock() + 12
                    end
                    gState.status = "Walk near sea"
                    updateGardenStatus()
                    task.wait(0.6)
                    return
                else
                    setGardenerActive()
                    gState.status = "Watering..."
                    updateGardenStatus()
                    if rpWalkNear(waterPlot.pos, 6.0, 14, function() return gState.enabled end) and gState.enabled then
                        sendGarden("water", waterPlot.name) waitJobEnd(5) sendGarden("state", nil)
                    else
                        gState.skipUntil[waterPlot.name] = os.clock() + 12
                    end
                    return
                end
            end

            local fert = getItemValue("GardenFertilizer")
            if fert == nil or fert >= 1 then
                local feedPlot
                for _, p in ipairs(myPlots) do
                    if not p.paused and p.n > 0 and not p.fed and (gState.skipUntil[p.name] or 0) <= os.clock() then feedPlot = p break end
                end
                if feedPlot then
                    setGardenerActive()
                    gState.status = "Fertilizing..."
                    updateGardenStatus()
                    if rpWalkNear(feedPlot.pos, 6.0, 14, function() return gState.enabled end) and gState.enabled then
                        sendGarden("feed", feedPlot.name) waitJobEnd(4) sendGarden("state", nil)
                    else
                        gState.skipUntil[feedPlot.name] = os.clock() + 12
                    end
                    return
                end
            end

            dualCoord.gardenBusy = false
            dualCoord.gardenIdleAt = os.clock()
            local extra = ""
            if plantSpotFailMsg and (os.clock() - plantSpotFailAt < 8) then extra = extra .. " | No spot: " .. tostring(plantSpotFailMsg) end
            if unplacedId and (os.clock() - gState.lastRestoreFail) < restoreCooldown then
                extra = extra .. string.format(" | Restore retry %ds", math.max(1, math.ceil(restoreCooldown - (os.clock() - gState.lastRestoreFail))))
            end
            gState.status = "Growing..." .. extra
            updateGardenStatus()
            task.wait(1.0)
        end

        task.spawn(function()
            while alive() do
                task.wait(gState.enabled and 0.45 or 1.2)
                if not alive() then break end
                local okG, errG = pcall(stepGarden)
                if not okG then
                    dualCoord.gardenBusy = false
                    gState.status = "Err: " .. tostring(errG):sub(1, 35)
                    updateGardenStatus()
                end
            end
        end)

        addToggle(gardenMainSec, "AutoGardenEnabled", {
            Title = "Full Auto Planting & Harvest",
            Description = "Full auto plant → water → fertilize → harvest (Dual Mode with Fishing)",
            Default = false,
        }):OnChanged(function(v)
            gState.enabled = v == true
            gState.activeJob = nil
            syncFromGardenClient()
            if gState.enabled then
                gState.stopReason = nil
                if gState.customAnchorPos then gState.anchorPos = gState.customAnchorPos end
                gState.status = "Starting..."
            else
                dualCoord.gardenBusy = false
                dualCoord.gardenIdleAt = nil
                if gState.stopReason then
                    gState.status = "Stopped (" .. tostring(gState.stopReason) .. ")"
                    gState.stopReason = nil
                else
                    gState.status = "Idle"
                end
            end
            updateGardenStatus()
        end)

        addButton(gardenSpotSec, {
            Title = "Save Plot Anchor",
            Callback = function()
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                gState.customAnchorPos, gState.anchorPos, savedSpots.garden = hrp.Position, hrp.Position, hrp.Position
                KrozWin:Notify({ Title = "Garden", Text = "Garden spot saved!", Duration = 2 })
            end,
        })
        addButton(gardenSpotSec, {
            Title = "Save Water Point",
            Callback = function()
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                gState.customSeaSpot, gState.seaSpot, savedSpots.water = hrp.Position, hrp.Position, hrp.Position
                KrozWin:Notify({ Title = "Garden", Text = "Water refill spot saved!", Duration = 2 })
            end,
        })
        addButton(gardenSpotSec, {
            Title = "Reset Plot Anchors",
            Callback = function()
                gState.customAnchorPos, gState.anchorPos, savedSpots.garden = nil, nil, nil
                gState.customSeaSpot, gState.seaSpot, savedSpots.water = nil, nil, nil
                KrozWin:Notify({ Title = "Garden", Text = "Garden & Water spots cleared", Duration = 2 })
            end,
        })
        -- Lazy-sync GardenClient only when Auto Garden is enabled (avoids startup getgc hitch)
        updateGardenStatus()
    else
        gardenSpotSec:AddLabel({ Text = "Plot Farm: Available in Roleplay server only." })
    end

    -- Submodule C: Auto Store Raid (งัดตู้ร้าน)
    local storeRaidFolder = ReplicatedStorage:FindFirstChild("SaimaiStoreRaid")
    local raidEvent = storeRaidFolder and storeRaidFolder:FindFirstChild("Event")
    if raidEvent and raidEvent:IsA("RemoteEvent") then
        local raidStatusLbl = raidInfoSec:AddLabel({ Text = "Store Raid: Idle" })
        local raidToken = 0
        local cachedPressFn = nil
        local cachedRaidEvFn = nil
        local cachedRaidTblIdx = nil
        local raidConnsScanned = false

        local function isRaidEnabled()
            return (Options.AutoStoreRaidEnabled and Options.AutoStoreRaidEnabled._uiObj and Options.AutoStoreRaidEnabled._uiObj.Get)
                and (Options.AutoStoreRaidEnabled._uiObj:Get() == true)
                or (Options.AutoStoreRaidEnabled and Options.AutoStoreRaidEnabled.Value == true)
        end

        local function findStoreRaidRuntime(sid, pinN)
            if type(getconnections) ~= "function" or type(debug) ~= "table" or type(debug.getupvalues) ~= "function" then
                return cachedPressFn, nil
            end
            if not raidConnsScanned then
                raidConnsScanned = true
                pcall(function()
                    for _, conn in ipairs(getconnections(raidEvent.OnClientEvent)) do
                        local fn = conn.Function
                        if type(fn) == "function" then
                            local okI, info = pcall(debug.getinfo, fn)
                            if okI and info and type(info.source) == "string" and info.source:find("StoreRaidClient", 1, true) then
                                cachedRaidEvFn = fn
                                break
                            end
                        end
                    end
                end)
                pcall(function()
                    for _, conn in ipairs(getconnections(UserInputService.InputBegan)) do
                        local fn = conn.Function
                        if type(fn) == "function" then
                            local okI, info = pcall(debug.getinfo, fn)
                            if okI and info and type(info.source) == "string" and info.source:find("StoreRaidClient", 1, true) then
                                local okU, ups = pcall(debug.getupvalues, fn)
                                if okU and type(ups) == "table" then
                                    for _, v in pairs(ups) do
                                        if type(v) == "function" then
                                            local okPI, pInfo = pcall(debug.getinfo, v)
                                            if okPI and pInfo and pInfo.name == "press" then
                                                cachedPressFn = v
                                                break
                                            end
                                        end
                                    end
                                end
                                break
                            end
                        end
                    end
                end)
            end
            if not cachedRaidEvFn then return cachedPressFn, nil end
            if cachedRaidTblIdx and type(debug.getupvalue) == "function" then
                local okV, v = pcall(debug.getupvalue, cachedRaidEvFn, cachedRaidTblIdx)
                if okV and type(v) == "table" and rawget(v, "sid") == sid and rawget(v, "n") == pinN and type(rawget(v, "startAt")) == "number" then
                    return cachedPressFn, v
                end
            end
            local activeTbl = nil
            local okU, ups = pcall(debug.getupvalues, cachedRaidEvFn)
            if okU and type(ups) == "table" then
                for idx, v in pairs(ups) do
                    if type(v) == "table" and rawget(v, "sid") == sid and rawget(v, "n") == pinN and type(rawget(v, "startAt")) == "number" then
                        cachedRaidTblIdx = idx
                        activeTbl = v
                        break
                    end
                end
            end
            return cachedPressFn, activeTbl
        end

        addToggle(raidMainSec, "AutoStoreRaidEnabled", {
            Title = "Auto Safe Lockpick",
            Description = "Perfect-hit assist for the store lockpick minigame",
            Default = false,
        }):OnChanged(function(v)
            raidToken = raidToken + 1
            raidStatusLbl:Set(v and "Store Raid: Ready" or "Store Raid: Idle")
        end)

        trackConn(raidEvent.OnClientEvent:Connect(function(kind, data)
            if not alive() or type(data) ~= "table" then return end
            if kind == "done" or kind == "abort" then
                raidToken = raidToken + 1
                raidStatusLbl:Set(isRaidEnabled() and "Store Raid: Ready" or "Store Raid: Idle")
                return
            elseif kind == "result" then
                if isRaidEnabled() then
                    raidStatusLbl:Set(string.format("Store Raid: %s (%d/%d)", data.hit and "Hit" or "Miss", tonumber(data.hits) or 0, tonumber(data.misses) or 0))
                end
                return
            elseif kind ~= "check" then
                return
            end

            if not isRaidEnabled() then return end

            raidToken = raidToken + 1
            local tok = raidToken
            local targetDeg = (tonumber(data.zone) or 0) + (tonumber(data.width) or 0) * 0.5
            local speed = math.max(1, tonumber(data.speed) or 180)
            local fallbackStartAt = os.clock() + (tonumber(data.delay) or 1)
            local sid, pinN = data.sid, data.n
            local roundTbl = nil
            local roundPressFn = cachedPressFn

            raidStatusLbl:Set(string.format("Store Raid: Pin #%s...", tostring(pinN or "?")))

            local stepConn
            stepConn = trackConn(RunService.Heartbeat:Connect(function()
                if tok ~= raidToken or not alive() or not isRaidEnabled() then
                    if stepConn then pcall(function() stepConn:Disconnect() end) stepConn = nil end
                    return
                end
                if not roundTbl then
                    roundPressFn, roundTbl = findStoreRaidRuntime(sid, pinN)
                end
                if roundTbl and roundTbl.sent == true then
                    if stepConn then pcall(function() stepConn:Disconnect() end) stepConn = nil end
                    return
                end
                local startAt = (roundTbl and roundTbl.startAt) or fallbackStartAt
                local curSpeed = (roundTbl and tonumber(roundTbl.speed)) or speed
                local deg = (os.clock() - startAt) * curSpeed
                if deg >= targetDeg then
                    if stepConn then pcall(function() stepConn:Disconnect() end) stepConn = nil end
                    if roundPressFn then
                        pcall(roundPressFn)
                    else
                        if roundTbl then roundTbl.sent = true end
                        pcall(function() raidEvent:FireServer("press", sid, pinN, deg > 360 and -1 or deg) end)
                    end
                end
            end))
        end))
    else
        raidInfoSec:AddLabel({ Text = "Shop Heist: Available in Roleplay server only." })
    end
end
end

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
            pcall(function()
                if opt._fireArg then
                    opt:SetValue(val, true)
                else
                    opt:SetValue(val)
                end
            end)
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

-- Subtle footer credit at bottom of Settings
create("TextLabel", {
    Name = "CreditFooter",
    Text = "Cr.KROZ Community",
    Font = FONT_MED,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(244, 242, 246),
    TextTransparency = 0.1,
    TextXAlignment = Enum.TextXAlignment.Right,
    BackgroundTransparency = 1,
    Size = UDim2.new(1, -4, 0, 14),
    LayoutOrder = 999,
    ZIndex = 4,
    Parent = SettingsTab.Frame,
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
