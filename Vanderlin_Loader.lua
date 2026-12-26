--[[
    VANDERLIN 7789GANG - Script Loader
    Theme   : Red / Black (matches "Vanderlin Script Loader Interface")
    Mobile  : PC / Android / iOS / Android Emulators (touch drag, large targets)
    Key     : key-vanderlin
    Logo    : asset 140112582615696 (stored as Decal -> rendered via rbxthumb, with text fallback)

    Script target:
      Set CONFIG.ScriptURL below, or from another script set:
        getgenv().VANDERLIN_SCRIPT_URL = "https://.../script.lua"
      (Or set getgenv().VANDERLIN_SCRIPT_SOURCE = "<lua code>" to load raw code.)
]]

local CONFIG = {
    Version = "1.0.0",
    Brand = "VANDERLIN",
    SubBrand = "7789GANG",
    LogoAsset = "rbxassetid://140112582615696",
    -- Asset 140112582615696 is a Decal; its thumbnail URI renders in ImageLabel
    LogoThumb = "rbxthumb://type=Asset&id=140112582615696&w=420&h=420",

    -- Key: "key-vanderlin" (split so it is not one plain literal)
    MasterKey = table.concat({ "key", "-", "vander", "lin" }),

    -- Where to load the script from after key verification.
    ScriptURL = "https://raw.githubusercontent.com/Orinn1/VANDERLIN/refs/heads/main/Vanderlin_Hub_UI.lua",

    KeyFile = "Vanderlin_Key.txt",
    GuiName = "VanderlinLoaderGui",
    ToggleName = "VanderlinLoaderToggle",
    BaseSize = Vector2.new(720, 420),
}

-- Services (guarded)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local function getEnv()
    if type(getgenv) == "function" then
        local ok, g = pcall(getgenv)
        if ok and type(g) == "table" then return g end
    end
    if type(_G) == "table" then return _G end
    return {}
end

local G = getEnv()

-- Mobile detection (reliable on emulators: GetPlatform first, then touch/keyboard fallback)
local IS_MOBILE = false
do
    local ok, plat = pcall(function() return UserInputService:GetPlatform() end)
    if ok and (plat == Enum.Platform.Android or plat == Enum.Platform.IOS) then
        IS_MOBILE = true
    else
        local ok2, touchOnly = pcall(function()
            return UserInputService.TouchEnabled
                and (not UserInputService.KeyboardEnabled or not UserInputService.MouseEnabled)
        end)
        IS_MOBILE = ok2 and touchOnly == true
    end
end

-- Palette (Obsidian / Crimson Metallic — matches Vanderlin 7789GANG concept)
local Theme = {
    WindowBg = Color3.fromRGB(11, 10, 12),
    WindowBgHi = Color3.fromRGB(22, 16, 19),
    PanelBg = Color3.fromRGB(16, 15, 18),
    PanelStroke = Color3.fromRGB(64, 59, 66),
    Divider = Color3.fromRGB(132, 32, 38),
    BorderRed = Color3.fromRGB(218, 38, 46),
    Accent = Color3.fromRGB(190, 22, 30),
    AccentBright = Color3.fromRGB(238, 46, 54),
    AccentDark = Color3.fromRGB(98, 9, 14),
    TextPrimary = Color3.fromRGB(244, 242, 246),
    TextSecondary = Color3.fromRGB(184, 180, 188),
    TextMuted = Color3.fromRGB(122, 118, 128),
    Good = Color3.fromRGB(68, 228, 106),
    Bad = Color3.fromRGB(244, 74, 74),
    IconLight = Color3.fromRGB(228, 228, 234),
}

local P = Theme
local function pickFont(name, fallback)
    local ok, f = pcall(function() return Enum.Font[name] end)
    if ok and f ~= nil then return f end
    return fallback
end
local FONT_BOLD = pickFont("GothamBold", 0)
local FONT_REG = pickFont("Gotham", 0)
local FONT_BLACK = pickFont("GothamBlack", 0)

-- Connections registry
local conns = {}
local destroyed = false
local function track(conn)
    conns[#conns + 1] = conn
    return conn
end
local function disconnectAll()
    for i = #conns, 1, -1 do
        pcall(function() conns[i]:Disconnect() end)
        conns[i] = nil
    end
end

-- Optional executor API wrappers
local function readKeyFile()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
    local ok, exists = pcall(isfile, CONFIG.KeyFile)
    if not ok or not exists then return nil end
    local ok2, data = pcall(readfile, CONFIG.KeyFile)
    if ok2 and type(data) == "string" then return (data:gsub("[\r\n]+", "")) end
    return nil
end

local function writeKeyFile(key)
    if type(writefile) ~= "function" then return end
    pcall(writefile, CONFIG.KeyFile, tostring(key))
end

local function setClipboardSafe(text)
    if type(setclipboard) ~= "function" then return false end
    local ok = pcall(setclipboard, tostring(text))
    return ok
end

-- Create helper (sets Parent last)
local function create(class, props, children)
    local inst = Instance.new(class)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                inst[k] = v
            end
        end
    end
    if children then
        for _, ch in ipairs(children) do
            if ch then ch.Parent = inst end
        end
    end
    if props and props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

local function corner(inst, px)
    return create("UICorner", { CornerRadius = UDim.new(0, px or 10), Parent = inst })
end

local function stroke(inst, color, thick, transparency)
    return create("UIStroke", {
        Color = color,
        Thickness = thick or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = inst,
    })
end

local function resolveParent()
    if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
    local parent = nil
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then parent = h end
    end
    if not parent then
        local ok, cg = pcall(function() return game:GetService("CoreGui") end)
        if ok and cg then parent = cg end
    end
    if not parent then
        local ok, pg = pcall(function()
            local lp = Players.LocalPlayer
            return lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5))
        end)
        if ok then parent = pg end
    end
    return parent
end

-- Remove any previous Vanderlin UI (gethui / CoreGui / PlayerGui)
local function destroyPrevious()
    local places = {}
    local function add(p)
        if p and typeof(p) == "Instance" then places[#places + 1] = p end
    end
    add(resolveParent())
    pcall(function() add(game:GetService("CoreGui")) end)
    pcall(function()
        local lp = Players.LocalPlayer
        if lp then add(lp:FindFirstChildOfClass("PlayerGui")) end
    end)
    for _, place in ipairs(places) do
        for _, name in ipairs({ CONFIG.GuiName, CONFIG.ToggleName }) do
            local old = place:FindFirstChild(name)
            if old then pcall(function() old:Destroy() end) end
        end
    end
end

destroyPrevious()

local parentGui = resolveParent()
if not parentGui then
    warn("[VANDERLIN] No GUI parent available (gethui/CoreGui/PlayerGui).")
    return
end

local RUN_ID = (tonumber(os.clock() * 1000000) or 0) + math.random(1000, 9999)
G.VANDERLIN_LOADER_RUN_ID = RUN_ID

-- Forward declarations (referenced by alive() before the UI is built)
local screenGui
local toggleGui

local function alive()
    if destroyed then return false end
    if G.VANDERLIN_LOADER_RUN_ID ~= RUN_ID then return false end
    local ok, par = pcall(function() return screenGui and screenGui.Parent end)
    return ok and par ~= nil
end

--=====================================================================
-- UI BUILD
--=====================================================================

screenGui = create("ScreenGui", {
    Name = CONFIG.GuiName,
    Enabled = true,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 2147483000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = parentGui,
})

local main = create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(CONFIG.BaseSize.X, 344),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = false,
    Visible = false,
    Parent = screenGui,
})

-- Inner clipped card body (allows the hero logo to break out above the top border cleanly)
local cardBg = create("Frame", {
    Name = "CardBg",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = P.WindowBg,
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 1,
    Parent = main,
})
local mainCorner = corner(cardBg, 16)
create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 13, 16)),
        ColorSequenceKeypoint.new(0.45, Color3.fromRGB(11, 10, 12)),
        ColorSequenceKeypoint.new(0.85, Color3.fromRGB(14, 9, 11)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 10, 14)),
    }),
    Rotation = 128,
    Parent = cardBg,
})

-- Metallic-silver top fading into glowing crimson bottom border (subtle living sweep on PC)
local borderFrame = create("Frame", {
    Name = "BorderFrame",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 5,
    Parent = main,
})
corner(borderFrame, 16)
local mainStroke = stroke(borderFrame, Color3.fromRGB(255, 255, 255), 1.4, 0.06)
local mainStrokeGrad = create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 124, 134)),
        ColorSequenceKeypoint.new(0.28, Color3.fromRGB(58, 34, 40)),
        ColorSequenceKeypoint.new(0.65, Color3.fromRGB(196, 28, 38)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(244, 58, 66)),
    }),
    Rotation = 90,
    Parent = mainStroke,
})

-- Clean outer crimson rim halo (no muddy grey shadow box)
local glowNear = create("Frame", {
    Name = "GlowNear",
    Size = UDim2.new(1, 2, 1, 2),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 0,
    Parent = main,
})
corner(glowNear, 17)
stroke(glowNear, P.Accent, 3.5, 0.88)

local uiScale = create("UIScale", { Scale = 1, Parent = main })

-- Responsive scaling (compact loader card on PC & phone)
local function updateScale()
    if not alive() then return end
    local ok, abs = pcall(function() return screenGui.AbsoluteSize end)
    if not ok or not abs or abs.X <= 0 or abs.Y <= 0 then return end
    local pad = IS_MOBILE and 16 or 32
    local sx = (abs.X - pad * 2) / CONFIG.BaseSize.X
    local sy = (abs.Y - pad * 2) / (CONFIG.BaseSize.Y + 28)
    local maxScale = IS_MOBILE and 0.78 or 0.70
    local s = math.min(sx, sy, maxScale)
    if s < 0.25 then s = 0.25 end
    uiScale.Scale = s
end
updateScale()
track(screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

-- Sleek tucked corner accents (clipped cleanly inside cardBg, never overlapping buttons)
create("Frame", {
    Name = "HeaderTint",
    Size = UDim2.new(1, 0, 0, 148),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(160, 20, 28),
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    ZIndex = 1,
    Parent = cardBg,
})
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.45),
        NumberSequenceKeypoint.new(0.55, 0.92),
        NumberSequenceKeypoint.new(1, 1),
    }),
    Rotation = 18,
    Parent = cardBg.HeaderTint,
})
-- Subtle soft crimson backlight behind logo crest
local logoBacklight = create("Frame", {
    Name = "LogoBacklight",
    Size = UDim2.fromOffset(230, 150),
    Position = UDim2.fromOffset(62, -4),
    BackgroundColor3 = Color3.fromRGB(185, 22, 34),
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = cardBg,
})
corner(logoBacklight, 999)
create("Frame", {
    Name = "BottomLeftAccent",
    Size = UDim2.fromOffset(52, 14),
    Position = UDim2.new(0, -18, 1, -12),
    Rotation = 42,
    BackgroundColor3 = P.Accent,
    BackgroundTransparency = 0.36,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = cardBg,
})
create("Frame", {
    Name = "BottomRightAccent",
    Size = UDim2.fromOffset(52, 14),
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, 18, 1, 2),
    Rotation = -42,
    BackgroundColor3 = P.Accent,
    BackgroundTransparency = 0.36,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = cardBg,
})

-- Minimal restrained footer
create("TextLabel", {
    Name = "FooterLeft",
    Text = "7789GANG  ·  PRIVATE",
    Font = FONT_BOLD,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(110, 102, 112),
    TextXAlignment = Enum.TextXAlignment.Left,
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 38, 1, -9),
    Size = UDim2.fromOffset(200, 14),
    ZIndex = 4,
    Parent = cardBg,
})
create("TextLabel", {
    Name = "FooterRight",
    Text = "v" .. CONFIG.Version,
    Font = FONT_REG,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(104, 98, 108),
    TextXAlignment = Enum.TextXAlignment.Right,
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -38, 1, -9),
    Size = UDim2.fromOffset(80, 14),
    ZIndex = 4,
    Parent = cardBg,
})

-- Header (drag region)
local header = create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 148),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
    ZIndex = 6,
    Parent = main,
})

-- Hero logo area (breaks out cleanly above the top border like the concept)
local logoArea = create("Frame", {
    Name = "LogoArea",
    Size = UDim2.fromOffset(314, 180),
    Position = UDim2.fromOffset(20, -24),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 8,
    Parent = header,
})

-- Text fallback logo (shown until the image actually loads)
local logoFallback = create("Frame", {
    Name = "LogoFallback",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = logoArea,
})
do
    create("Frame", {
        Size = UDim2.fromOffset(46, 4),
        Position = UDim2.fromOffset(16, 52),
        BackgroundColor3 = P.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = logoFallback,
    })
    create("Frame", {
        Size = UDim2.fromOffset(46, 4),
        Position = UDim2.fromOffset(242, 52),
        BackgroundColor3 = P.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = logoFallback,
    })
    local l1 = create("TextLabel", {
        Name = "LogoTextMain",
        Text = "VANDERLIN",
        Font = FONT_BLACK,
        TextSize = 44,
        TextScaled = true,
        TextColor3 = Color3.fromRGB(228, 32, 36),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(8, 24),
        Size = UDim2.fromOffset(288, 52),
        ZIndex = 3,
        Parent = logoFallback,
    })
    create("UITextSizeConstraint", { MaxTextSize = 44, MinTextSize = 18, Parent = l1 })
    stroke(l1, Color3.fromRGB(232, 230, 236), 1.4, 0.2)
    local l2 = create("TextLabel", {
        Name = "LogoTextSub",
        Text = "7789GANG",
        Font = FONT_BLACK,
        TextSize = 24,
        TextScaled = true,
        TextColor3 = Color3.fromRGB(246, 244, 246),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(76, 80),
        Size = UDim2.fromOffset(152, 32),
        ZIndex = 3,
        Parent = logoFallback,
    })
    create("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 12, Parent = l2 })
    stroke(l2, Color3.fromRGB(130, 16, 20), 1.4, 0.2)
end

local logo = create("ImageLabel", {
    Name = "Logo",
    Image = "",
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromScale(1, 1),
    ScaleType = Enum.ScaleType.Fit,
    ImageTransparency = 0,
    Visible = false,
    ZIndex = 4,
    Parent = logoArea,
})

-- Try Thumbnail URI first (renders Decal assets), then plain rbxassetid, else keep text fallback
do
    local candidates = { CONFIG.LogoThumb, CONFIG.LogoAsset }
    local function attempt(idx)
        if not alive() then return end
        local uri = candidates[idx]
        if not uri then
            logo.Visible = false
            logoFallback.Visible = true
            return
        end
        logo.Image = uri
        local function tryNext()
            if alive() then attempt(idx + 1) end
        end
        local okPre = pcall(function()
            local cp = game:GetService("ContentProvider")
            cp:PreloadAsync({ logo }, function(_, status)
                if not alive() then return end
                if status == Enum.AssetFetchStatus.Success then
                    logo.Visible = true
                    logoFallback.Visible = false
                else
                    tryNext()
                end
            end)
        end)
        if not okPre then
            tryNext()
        end
    end
    attempt(1)
end

-- Subtle vertical divider between logo and title
local titleDiv = create("Frame", {
    Name = "TitleDivider",
    Size = UDim2.fromOffset(1, 74),
    Position = UDim2.fromOffset(346, 38),
    BackgroundColor3 = Color3.fromRGB(165, 110, 118),
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    ZIndex = 7,
    Parent = header,
})
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.2, 0.15),
        NumberSequenceKeypoint.new(0.8, 0.15),
        NumberSequenceKeypoint.new(1, 1),
    }),
    Rotation = 90,
    Parent = titleDiv,
})

-- Title (clean, crisp typography)
local titleLabel = create("TextLabel", {
    Name = "Title",
    Text = "Vanderlin Script Loader",
    Font = FONT_BOLD,
    TextSize = 23,
    TextScaled = true,
    TextColor3 = P.TextPrimary,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(364, 42),
    Size = UDim2.fromOffset(252, 32),
    ZIndex = 7,
    Parent = header,
})
create("UITextSizeConstraint", { MaxTextSize = 23, MinTextSize = 14, Parent = titleLabel })

-- Status row: glowing green dot + "Status: Undetected"
do
    local dotHalo = create("Frame", {
        Name = "StatusDotHalo",
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.fromOffset(362, 86),
        BackgroundColor3 = P.Good,
        BackgroundTransparency = 0.78,
        BorderSizePixel = 0,
        ZIndex = 6,
        Parent = header,
    })
    corner(dotHalo, 10)
    local dot = create("Frame", {
        Name = "StatusDot",
        Size = UDim2.fromOffset(11, 11),
        Position = UDim2.fromOffset(366, 90),
        BackgroundColor3 = P.Good,
        BorderSizePixel = 0,
        ZIndex = 7,
        Parent = header,
    })
    corner(dot, 6)
    create("TextLabel", {
        Name = "StatusCaption",
        Text = "Status:",
        Font = FONT_REG,
        TextSize = 17,
        TextColor3 = P.TextSecondary,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(386, 84),
        Size = UDim2.fromOffset(58, 24),
        ZIndex = 7,
        Parent = header,
    })
    create("TextLabel", {
        Name = "StatusValue",
        Text = "Undetected",
        Font = FONT_BOLD,
        TextSize = 17,
        TextColor3 = P.Good,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(446, 84),
        Size = UDim2.fromOffset(160, 24),
        ZIndex = 7,
        Parent = header,
    })
end

-- Header divider line (faded crimson-metallic)
local headerDiv = create("Frame", {
    Name = "HeaderDivider",
    Size = UDim2.new(1, -2, 0, 1),
    Position = UDim2.new(0, 1, 0, 148),
    BackgroundColor3 = P.Divider,
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = cardBg,
})
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.65),
        NumberSequenceKeypoint.new(0.25, 0.1),
        NumberSequenceKeypoint.new(0.75, 0.1),
        NumberSequenceKeypoint.new(1, 0.65),
    }),
    Parent = headerDiv,
})

-- Helper: button visual states (no tweens -> mobile friendly)
local function attachButtonFx(btn, baseColor, hoverColor)
    track(btn.MouseEnter:Connect(function()
        if not alive() then return end
        btn.BackgroundColor3 = hoverColor or baseColor
    end))
    track(btn.MouseLeave:Connect(function()
        if not alive() then return end
        btn.BackgroundColor3 = baseColor
    end))
    track(btn.MouseButton1Down:Connect(function()
        if not alive() then return end
        btn.BackgroundColor3 = P.AccentBright
    end))
    track(btn.MouseButton1Up:Connect(function()
        if not alive() then return end
        btn.BackgroundColor3 = baseColor
    end))
end

-- Minimize button
local minimizeBtn = create("TextButton", {
    Name = "Minimize",
    Text = "–",
    Font = FONT_BOLD,
    TextSize = 20,
    TextColor3 = Color3.fromRGB(228, 226, 232),
    BackgroundColor3 = Color3.fromRGB(24, 22, 26),
    AutoButtonColor = false,
    Position = UDim2.new(1, -92, 0, 14),
    Size = UDim2.fromOffset(34, 28),
    ZIndex = 9,
    Parent = header,
})
corner(minimizeBtn, 6)
stroke(minimizeBtn, Color3.fromRGB(92, 88, 96), 1.2, 0.15)
attachButtonFx(minimizeBtn, Color3.fromRGB(24, 22, 26), Color3.fromRGB(40, 38, 44))

-- Close button
local closeBtn = create("TextButton", {
    Name = "Close",
    Text = "×",
    Font = FONT_BOLD,
    TextSize = 22,
    TextColor3 = Color3.fromRGB(248, 86, 92),
    BackgroundColor3 = Color3.fromRGB(34, 14, 17),
    AutoButtonColor = false,
    Position = UDim2.new(1, -50, 0, 14),
    Size = UDim2.fromOffset(34, 28),
    ZIndex = 9,
    Parent = header,
})
corner(closeBtn, 6)
stroke(closeBtn, Color3.fromRGB(196, 44, 52), 1.2, 0.12)
attachButtonFx(closeBtn, Color3.fromRGB(34, 14, 17), Color3.fromRGB(58, 18, 24))

--=====================================================================
-- KEY INPUT
--=====================================================================
local inputBox = create("Frame", {
    Name = "KeyBox",
    Position = UDim2.fromOffset(36, 172),
    Size = UDim2.new(1, -72, 0, 60),
    BackgroundColor3 = P.PanelBg,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = cardBg,
})
corner(inputBox, 9)
local inputStroke = stroke(inputBox, P.PanelStroke, 1.2, 0.1)
create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(11, 10, 13)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 18, 22)),
    }),
    Rotation = 90,
    Parent = inputBox,
})

-- Key icon (drawn from primitives, rotated like the reference)
do
    local keyWrap = create("Frame", {
        Name = "KeyIcon",
        Size = UDim2.fromOffset(34, 34),
        Position = UDim2.new(0, 14, 0.5, -17),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Rotation = -42,
        ZIndex = 3,
        Parent = inputBox,
    })
    local ring = create("Frame", {
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.fromOffset(0, 10),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = keyWrap,
    })
    corner(ring, 7)
    stroke(ring, P.IconLight, 2.6, 0.0)
    local shaft = create("Frame", {
        Size = UDim2.fromOffset(22, 3),
        Position = UDim2.fromOffset(11, 15.5),
        BackgroundColor3 = P.IconLight,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = keyWrap,
    })
    corner(shaft, 1)
    for _, tx in ipairs({ 24, 29 }) do
        local tooth = create("Frame", {
            Size = UDim2.fromOffset(3, 6),
            Position = UDim2.fromOffset(tx, 15.5),
            BackgroundColor3 = P.IconLight,
            BorderSizePixel = 0,
            ZIndex = 4,
            Parent = keyWrap,
        })
        corner(tooth, 1)
    end
end

local keyBox = create("TextBox", {
    Name = "KeyInput",
    Text = "",
    PlaceholderText = "Enter Key...",
    PlaceholderColor3 = Color3.fromRGB(126, 120, 124),
    Font = FONT_REG,
    TextSize = 19,
    TextColor3 = P.TextPrimary,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    BackgroundTransparency = 1,
    ClearTextOnFocus = false,
    ClipsDescendants = true,
    Position = UDim2.fromOffset(62, 0),
    Size = UDim2.new(1, -104, 1, 0),
    ZIndex = 3,
    Parent = inputBox,
})
local clearKeyBtn = create("TextButton", {
    Name = "ClearKey",
    Text = "×",
    Font = FONT_BOLD,
    TextSize = 18,
    TextColor3 = Color3.fromRGB(145, 138, 148),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(26, 26),
    Visible = false,
    ZIndex = 4,
    Parent = inputBox,
})
track(keyBox.Focused:Connect(function()
    if not alive() then return end
    inputStroke.Color = P.AccentBright
    inputStroke.Thickness = 1.5
end))
track(keyBox.FocusLost:Connect(function()
    if not alive() then return end
    if inputStroke.Color == P.AccentBright then
        inputStroke.Color = P.PanelStroke
        inputStroke.Thickness = 1.2
    end
end))

--=====================================================================
-- STATUS + PROGRESS
--=====================================================================
-- Sleek crimson arc spinner (gradient sweep around 3px ring)
local spinner = create("Frame", {
    Name = "Spinner",
    Size = UDim2.fromOffset(24, 24),
    Position = UDim2.fromOffset(36, 250),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Rotation = 0,
    Visible = false,
    ZIndex = 4,
    Parent = cardBg,
})
do
    local ring = create("Frame", {
        Name = "Ring",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = spinner,
    })
    corner(ring, 12)
    local rStroke = stroke(ring, P.AccentBright, 3.0, 0.0)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.0),
            NumberSequenceKeypoint.new(0.68, 0.15),
            NumberSequenceKeypoint.new(0.88, 0.92),
            NumberSequenceKeypoint.new(1, 1.0),
        }),
        Rotation = 0,
        Parent = rStroke,
    })
end

local statusLabel = create("TextLabel", {
    Name = "StatusText",
    Text = "Waiting for key...",
    Font = FONT_REG,
    TextSize = 16,
    TextColor3 = P.TextSecondary,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(70, 249),
    Size = UDim2.new(1, -106, 0, 26),
    TextTruncate = Enum.TextTruncate.AtEnd,
    Visible = false,
    ZIndex = 4,
    Parent = cardBg,
})

-- Progress bar (hidden until key is submitted)
local trackBar = create("Frame", {
    Name = "ProgressTrack",
    Position = UDim2.fromOffset(36, 286),
    Size = UDim2.new(1, -72, 0, 12),
    BackgroundColor3 = Color3.fromRGB(20, 17, 20),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 4,
    Parent = cardBg,
})
corner(trackBar, 6)
stroke(trackBar, Color3.fromRGB(64, 48, 52), 1, 0.15)

local clipBar = create("Frame", {
    Name = "ProgressClip",
    Position = UDim2.fromOffset(1, 1),
    Size = UDim2.new(1, -2, 1, -2),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 5,
    Parent = trackBar,
})
corner(clipBar, 5)

local fillBar = create("Frame", {
    Name = "ProgressFill",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(0.38, 0, 1, 0),
    BackgroundColor3 = P.AccentBright,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 6,
    Parent = clipBar,
})
corner(fillBar, 5)
create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 48, 54)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(186, 18, 26)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(142, 12, 18)),
    }),
    Rotation = 0,
    Parent = fillBar,
})

-- Diagonal hatch stripes inside the fill
local stripeHolder = create("Frame", {
    Name = "Stripes",
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.new(1, 140, 1, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ClipsDescendants = false,
    ZIndex = 7,
    Parent = fillBar,
})
do
    local stripeColor = Color3.fromRGB(98, 6, 10)
    for i = 0, 78 do
        create("Frame", {
            Size = UDim2.fromOffset(6, 30),
            Position = UDim2.fromOffset(i * 15 - 16, -9),
            Rotation = 28,
            BackgroundColor3 = stripeColor,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 7,
            Parent = stripeHolder,
        })
    end
end
-- Subtle top highlight sheen on progress fill
create("Frame", {
    Name = "FillGloss",
    Size = UDim2.new(1, 0, 0, 2),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = Color3.fromRGB(255, 220, 220),
    BackgroundTransparency = 0.78,
    BorderSizePixel = 0,
    ZIndex = 8,
    Parent = fillBar,
})

--=====================================================================
-- MAIN BUTTON
--=====================================================================
-- Deep crimson metallic button matching the concept
local verifyWrap = create("Frame", {
    Name = "VerifyWrap",
    Position = UDim2.fromOffset(36, 250),
    Size = UDim2.new(1, -72, 0, 62),
    BackgroundColor3 = P.Accent,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 6,
    Parent = cardBg,
})
corner(verifyWrap, 9)
local verifyStroke = stroke(verifyWrap, Color3.fromRGB(238, 66, 74), 1.4, 0.15)
create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 98, 104)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 28, 36)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(235, 58, 66)),
    }),
    Rotation = 15,
    Parent = verifyStroke,
})
create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(162, 18, 26)),
        ColorSequenceKeypoint.new(0.48, Color3.fromRGB(114, 11, 18)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(78, 7, 12)),
    }),
    Rotation = 90,
    Parent = verifyWrap,
})
-- Top half glass sheen
local btnShine = create("Frame", {
    Name = "Shine",
    Position = UDim2.fromScale(0, 0),
    Size = UDim2.new(1, 0, 0.52, 0),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BackgroundTransparency = 0.92,
    BorderSizePixel = 0,
    ZIndex = 7,
    Parent = verifyWrap,
})
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.15),
        NumberSequenceKeypoint.new(1, 1),
    }),
    Rotation = 90,
    Parent = btnShine,
})
-- Diagonal metallic sheen sweep across the Verify button (PC only)
local btnGleam = create("Frame", {
    Name = "Gleam",
    Position = UDim2.new(-0.35, 0, -0.4, 0),
    Size = UDim2.new(0.22, 0, 1.8, 0),
    Rotation = 22,
    BackgroundColor3 = Color3.fromRGB(255, 232, 234),
    BackgroundTransparency = 0.88,
    BorderSizePixel = 0,
    Visible = not IS_MOBILE,
    ZIndex = 7,
    Parent = verifyWrap,
})
create("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0.15),
        NumberSequenceKeypoint.new(1, 1),
    }),
    Parent = btnGleam,
})
local verifyBtn = create("TextButton", {
    Name = "VerifyButton",
    Text = "✓  Verify Key / Load Script",
    Font = FONT_BOLD,
    TextSize = 21,
    TextColor3 = Color3.fromRGB(255, 252, 252),
    BackgroundTransparency = 1,
    AutoButtonColor = false,
    Position = UDim2.fromScale(0, 0),
    Size = UDim2.fromScale(1, 1),
    ZIndex = 8,
    Parent = verifyWrap,
})
track(verifyBtn.MouseEnter:Connect(function()
    if alive() then btnShine.BackgroundTransparency = 0.88 end
end))
track(verifyBtn.MouseLeave:Connect(function()
    if alive() then btnShine.BackgroundTransparency = 0.94 end
end))
track(verifyBtn.MouseButton1Down:Connect(function()
    if alive() then btnShine.BackgroundTransparency = 0.78 end
end))
track(verifyBtn.MouseButton1Up:Connect(function()
    if alive() then btnShine.BackgroundTransparency = 0.9 end
end))

--=====================================================================
-- DRAG (mouse + touch)
--=====================================================================
do
    local dragging = false
    local dragStart, startOffset
    local function canStart(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
    end
    track(header.InputBegan:Connect(function(input)
        if not alive() or not canStart(input) then return end
        dragging = true
        dragStart = input.Position
        startOffset = main.Position
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not alive() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if not isMouse and not isTouch then return end
        local delta = input.Position - dragStart
        local s = (uiScale and uiScale.Scale > 0) and uiScale.Scale or 1
        -- Position offsets are in the parent's coordinate space (already scaled by UIScale).
        main.Position = UDim2.new(
            startOffset.X.Scale,
            startOffset.X.Offset + delta.X / s,
            startOffset.Y.Scale,
            startOffset.Y.Offset + delta.Y / s
        )
    end))
    local function stopDrag(input)
        if not dragging then return end
        local ut = input.UserInputType
        if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
            dragging = false
        end
    end
    track(UserInputService.InputEnded:Connect(stopDrag))
end

--=====================================================================
-- STATE + LOGIC
--=====================================================================
local state = {
    busy = false,
    verified = false,
    progress = 0.38,
    spinConn = nil,
    spinAngle = 0,
    stripeOffset = 0,
}

local function stopAnim()
    if state.spinConn then
        pcall(function() state.spinConn:Disconnect() end)
        state.spinConn = nil
    end
end

local function startAnim()
    if state.spinConn or not alive() then return end
    local conn
    conn = RunService.Heartbeat:Connect(function(dt)
        if not alive() then
            stopAnim()
            return
        end
        if not state.busy then
            stopAnim()
            return
        end
        if dt > 0.2 then dt = 0.2 end
        -- Spinner rotation (~420 deg/s)
        state.spinAngle = (state.spinAngle + dt * 420) % 360
        spinner.Rotation = state.spinAngle
        -- Hatch stripes scrolling seamlessly (cycle 16px)
        state.stripeOffset = (state.stripeOffset + dt * 46) % 16
        stripeHolder.Position = UDim2.fromOffset(-state.stripeOffset - 16, 0)
    end)
    state.spinConn = conn
    conns[#conns + 1] = conn
end

local function setProgress(p)
    p = tonumber(p) or 0
    if p < 0 then p = 0 end
    if p > 1 then p = 1 end
    state.progress = p
    fillBar.Size = UDim2.new(p, 0, 1, 0)
end

local function setStatus(text, color)
    statusLabel.Text = tostring(text or "")
    statusLabel.TextColor3 = color or P.TextSecondary
end

local function setInputError(on)
    inputStroke.Color = on and P.Bad or P.PanelStroke
    inputStroke.Thickness = on and 2.0 or 1.4
end

local function setBusy(b)
    state.busy = b
    if b then
        startAnim()
    else
        stopAnim()
    end
end

-- Smoothly fill progress from current value to target
local function animateProgress(fromP, toP, seconds)
    local steps = math.max(6, math.floor((seconds or 0.8) / 0.05))
    local startT = os.clock()
    setProgress(fromP)
    for i = 1, steps do
        if not alive() then return false end
        local alpha = i / steps
        -- ease-out
        alpha = 1 - (1 - alpha) * (1 - alpha)
        setProgress(fromP + (toP - fromP) * alpha)
        task.wait(math.max(0, (seconds or 0.8) / steps))
        if not alive() then return false end
    end
    return true
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function normalizeKey(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s
end

local function isValidKey(key)
    return key == CONFIG.MasterKey
end

-- Fetch script text (executor-safe HTTP with instant GitHub CDN cache-bust)
local function httpGet(url)
    local fetchUrl = tostring(url or "")
    if fetchUrl ~= "" then
        local sep = string.find(fetchUrl, "?", 1, true) and "&" or "?"
        fetchUrl = fetchUrl .. sep .. "t=" .. tostring(os.time())
    end
    local reqFn = nil
    if type(request) == "function" then reqFn = request
    elseif type(http_request) == "function" then reqFn = http_request
    elseif type(syn) == "table" and type(syn.request) == "function" then reqFn = syn.request
    elseif type(http) == "table" and type(http.request) == "function" then reqFn = http.request end
    if reqFn then
        local ok, res = pcall(reqFn, {
            Url = fetchUrl,
            Method = "GET",
            Headers = { ["Cache-Control"] = "no-cache" },
        })
        if ok then
            if type(res) == "table" then
                local code = tonumber(res.StatusCode) or tonumber(res.statusCode)
                local body = res.Body ~= nil and res.Body or res.body
                if code == 0 then code = 200 end -- some executors report 0 on success
                if body ~= nil and (not code or (code >= 200 and code < 300)) then
                    return body
                end
                if code then return nil, "HTTP " .. tostring(code) end
            elseif type(res) == "string" and #res > 0 then
                return res
            end
        end
    end
    local ok, body = pcall(function() return game:HttpGet(fetchUrl) end)
    if ok and type(body) == "string" then
        return body
    end
    return nil, tostring(body or "HTTP request failed")
end

local function runScriptSource(source, label)
    if type(source) ~= "string" or #source == 0 then
        return false, "empty script"
    end
    local fn, compileErr
    if type(loadstring) == "function" then
        fn, compileErr = loadstring(source, label or "VanderlinScript")
    else
        fn, compileErr = (loadstring or load)(source, label or "VanderlinScript")
    end
    if not fn then
        return false, tostring(compileErr or "compile error")
    end
    local ok, err = pcall(fn)
    if not ok then
        return false, tostring(err)
    end
    return true
end

-- Loader hook: fetch + run the configured script. Returns ok, errOrCode.
local function loadScript()
    -- 1) raw source override (useful for testing / injectors)
    local rawSrc = (type(G.VANDERLIN_SCRIPT_SOURCE) == "string" and G.VANDERLIN_SCRIPT_SOURCE ~= "") and G.VANDERLIN_SCRIPT_SOURCE or nil
    if rawSrc then
        return runScriptSource(rawSrc, "VANDERLIN_RAW")
    end

    -- 2) URL from getgenv() or CONFIG
    local url = (type(G.VANDERLIN_SCRIPT_URL) == "string" and G.VANDERLIN_SCRIPT_URL ~= "") and G.VANDERLIN_SCRIPT_URL or CONFIG.ScriptURL
    if type(url) ~= "string" or url == "" then
        return false, "no_url"
    end
    if url:sub(1, 8) ~= "https://" and url:sub(1, 7) ~= "http://" then
        return false, "invalid_url"
    end
    local body, fetchErr = httpGet(url)
    if not body then
        return false, "fetch_failed: " .. tostring(fetchErr)
    end
    if type(G.VANDERLIN_LOADER_URL) ~= "string" or G.VANDERLIN_LOADER_URL == "" then
        G.VANDERLIN_LOADER_URL = url
    end
    return runScriptSource(body, "VANDERLIN_SCRIPT")
end

local function setLoadingRow(mode)
    -- mode: "hidden" | "status" | "loading"
    if mode == "loading" then
        spinner.Visible = true
        statusLabel.Visible = true
        statusLabel.Position = UDim2.fromOffset(70, 249)
        statusLabel.Size = UDim2.new(1, -106, 0, 26)
        trackBar.Visible = true
        verifyWrap.Position = UDim2.fromOffset(36, 322)
        main.Size = UDim2.fromOffset(CONFIG.BaseSize.X, CONFIG.BaseSize.Y)
    elseif mode == "status" then
        spinner.Visible = false
        statusLabel.Visible = true
        statusLabel.Position = UDim2.fromOffset(38, 246)
        statusLabel.Size = UDim2.new(1, -76, 0, 26)
        trackBar.Visible = false
        verifyWrap.Position = UDim2.fromOffset(36, 284)
        main.Size = UDim2.fromOffset(CONFIG.BaseSize.X, 376)
    else
        spinner.Visible = false
        statusLabel.Visible = false
        trackBar.Visible = false
        verifyWrap.Position = UDim2.fromOffset(36, 250)
        main.Size = UDim2.fromOffset(CONFIG.BaseSize.X, 344)
    end
end

local closeLoader

local function verifyAndLoad()
    if not alive() or state.busy then return end
    local key = normalizeKey(keyBox.Text)
    keyBox.Text = key

    if key == "" then
        setInputError(true)
        setLoadingRow("status")
        setStatus("Please enter your key.", P.Bad)
        return
    end

    setInputError(false)
    setLoadingRow("loading")
    setBusy(true)
    setStatus("Verifying key...", P.TextPrimary)
    setProgress(0.05)
    spinner.Rotation = 0

    task.spawn(function()
        -- ~1.3s verifying sweep (total ~2.0s when key is valid)
        local okAnim = animateProgress(0.05, 0.72, 1.3)
        if not alive() or not okAnim then return end

        if not isValidKey(key) then
            setInputError(true)
            setBusy(false)
            setLoadingRow("status")
            setStatus("Invalid key. Please check and try again.", P.Bad)
            return
        end

        -- Key OK: finish remaining ~0.7s to 100% (total ~2.0s)
        state.verified = true
        writeKeyFile(key)
        setStatus("Key verified ✓ · Loading script...", P.Good)
        local okAnim2 = animateProgress(0.72, 1.0, 0.7)
        if not alive() or not okAnim2 then return end

        local okLoad, errOrCode = loadScript()
        if not alive() then return end

        if okLoad then
            setBusy(false)
            setProgress(1.0)
            setStatus("Script loaded ✓", P.Good)
            task.delay(0.45, function()
                if not alive() then return end
                if not IS_MOBILE and uiScale then
                    pcall(function()
                        local TweenService = game:GetService("TweenService")
                        TweenService:Create(uiScale, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
                            Scale = uiScale.Scale * 0.86,
                        }):Play()
                    end)
                    task.wait(0.22)
                end
                if closeLoader then closeLoader() end
            end)
        elseif errOrCode == "no_url" then
            setBusy(false)
            setProgress(1.0)
            setStatus("Key verified ✓ - no script URL configured", P.Good)
            print("[VANDERLIN] Key verified. No script URL set yet (CONFIG.ScriptURL / getgenv().VANDERLIN_SCRIPT_URL).")
        else
            setBusy(false)
            setLoadingRow("status")
            local msg = tostring(errOrCode or "unknown error")
            if #msg > 64 then msg = msg:sub(1, 61) .. "..." end
            setStatus("Load failed: " .. msg, P.Bad)
            warn("[VANDERLIN] Load failed: " .. tostring(errOrCode))
        end
    end)
end

track(verifyBtn.Activated:Connect(function()
    verifyAndLoad()
end))

-- Enter key on keyboard / on-screen keyboard submits
track(keyBox.FocusLost:Connect(function(enterPressed)
    if enterPressed and alive() and not state.busy then
        verifyAndLoad()
    end
end))

-- Typing clears error highlight & toggles minimal clear icon
track(clearKeyBtn.Activated:Connect(function()
    if not alive() or state.busy then return end
    keyBox.Text = ""
    clearKeyBtn.Visible = false
end))
track(keyBox:GetPropertyChangedSignal("Text"):Connect(function()
    if not alive() then return end
    clearKeyBtn.Visible = (#keyBox.Text > 0) and (not state.busy)
    if inputStroke.Color == P.Bad and keyBox.Text ~= "" then
        setInputError(false)
        if not state.busy and not state.verified then
            setLoadingRow("hidden")
        end
    end
end))

-- Subtle living border gradient & occasional metallic gleam on Verify button (PC only, auto-sleeps when hidden)
if not IS_MOBILE then
    -- Native Modal mouse unlocker while Loader key screen is visible on PC
    local loaderMouseBtn = create("TextButton", {
        Name = "LoaderMouseUnlocker",
        Text = "",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(0, 0),
        Modal = false,
        Visible = false,
        ZIndex = 1,
        Parent = screenGui,
    })
    local function syncLoaderMouse()
        local on = alive() and main.Visible and screenGui.Enabled
        pcall(function()
            loaderMouseBtn.Modal = on
            loaderMouseBtn.Visible = on
            if on then
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                UserInputService.MouseIconEnabled = true
            end
        end)
    end
    track(main:GetPropertyChangedSignal("Visible"):Connect(syncLoaderMouse))
    track(screenGui:GetPropertyChangedSignal("Enabled"):Connect(syncLoaderMouse))

    task.spawn(function()
        local TweenService = game:GetService("TweenService")
        local rot = 90
        local gleamAt = os.clock() + 2.2
        while alive() do
            if main.Visible and screenGui.Enabled then
                task.wait(0.08)
                if not alive() then break end
                rot = (rot + 2.2) % 360
                mainStrokeGrad.Rotation = rot
                if os.clock() >= gleamAt and btnGleam and btnGleam.Parent then
                    gleamAt = os.clock() + 4.8
                    btnGleam.Position = UDim2.new(-0.35, 0, -0.4, 0)
                    pcall(function()
                        TweenService:Create(
                            btnGleam,
                            TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                            { Position = UDim2.new(1.25, 0, -0.4, 0) }
                        ):Play()
                    end)
                end
            else
                task.wait(0.35)
            end
        end
    end)
end

--=====================================================================
-- FLOATING TOGGLE PILL (shown when minimized / closed panel)
--=====================================================================
toggleGui = create("ScreenGui", {
    Name = CONFIG.ToggleName,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 2147483001,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Enabled = false,
    Parent = parentGui,
})

local pill = create("TextButton", {
    Name = "VanderlinPill",
    Text = "VANDERLIN",
    Font = FONT_BLACK,
    TextSize = 14,
    TextColor3 = Color3.fromRGB(255, 238, 238),
    BackgroundColor3 = Color3.fromRGB(62, 14, 18),
    AutoButtonColor = false,
    AnchorPoint = Vector2.new(0, 0),
    Position = UDim2.fromOffset(16, 96),
    Size = UDim2.fromOffset(132, 44),
    ZIndex = 2,
    Parent = toggleGui,
})
corner(pill, 12)
stroke(pill, P.BorderRed, 1.6, 0.0)

-- Pill drag (tap restores)
do
    local dragging, moved = false, false
    local dragStart, startPos
    track(pill.InputBegan:Connect(function(input)
        if not alive() then return end
        local ut = input.UserInputType
        if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
        dragging = true
        moved = false
        dragStart = input.Position
        startPos = pill.Position
    end))
    track(UserInputService.InputChanged:Connect(function(input)
        if not dragging or not alive() then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        if not isMouse and not isTouch then return end
        local delta = input.Position - dragStart
        if math.abs(delta.X) > 6 or math.abs(delta.Y) > 6 then moved = true end
        pill.Position = UDim2.new(0, startPos.X.Offset + delta.X, 0, startPos.Y.Offset + delta.Y)
    end))
    track(UserInputService.InputEnded:Connect(function(input)
        if not dragging then return end
        local ut = input.UserInputType
        if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
        dragging = false
        if not moved and alive() then
            -- restore panel at its last position
            screenGui.Enabled = true
            toggleGui.Enabled = false
        end
    end))
end

local function minimizeToPill()
    if not alive() then return end
    local okPos, absPos = pcall(function() return main.AbsolutePosition end)
    screenGui.Enabled = false
    toggleGui.Enabled = true
    if okPos and absPos then
        local px = clamp(absPos.X, 4, math.max(4, (screenGui.AbsoluteSize.X or 800) - 150))
        local py = clamp(absPos.Y, 4, math.max(4, (screenGui.AbsoluteSize.Y or 600) - 60))
        pill.Position = UDim2.fromOffset(px, py)
    end
end

local function restoreFromPill()
    if not alive() then return end
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.fromScale(0.5, 0.5)
    screenGui.Enabled = true
    toggleGui.Enabled = false
end

-- Note: pill InputEnded handles restore; minimize button below
track(minimizeBtn.Activated:Connect(function()
    minimizeToPill()
end))

-- Close (destroy everything)
local function cleanupIntroBlur()
    pcall(function()
        local lgt = game:GetService("Lighting")
        local b = lgt and lgt:FindFirstChild("VanderlinIntroBlur")
        if b then b:Destroy() end
    end)
end

function closeLoader()
    if destroyed then return end
    destroyed = true
    stopAnim()
    disconnectAll()
    cleanupIntroBlur()
    pcall(function() screenGui:Destroy() end)
    pcall(function() toggleGui:Destroy() end)
    if G.VANDERLIN_LOADER_RUN_ID == RUN_ID then
        G.VANDERLIN_LOADER_RUN_ID = nil
        G.VANDERLIN_LOADER = nil
    end
end

track(closeBtn.Activated:Connect(function()
    closeLoader()
end))

--=====================================================================
-- CINEMATIC INTRO (Soft-Red Blur + Embers + Dual Rotating Rings + HUD Reticles + Logo Impact -> Loader)
--=====================================================================
local function playCinematicIntro(skipReveal)
    local TweenService = game:GetService("TweenService")
    local Lighting = game:GetService("Lighting")
    cleanupIntroBlur()

    local function tw(inst, dur, props, style, dir)
        pcall(function()
            TweenService:Create(
                inst,
                TweenInfo.new(dur, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out),
                props
            ):Play()
        end)
    end

    local introBlur = nil
    pcall(function()
        introBlur = Instance.new("BlurEffect")
        introBlur.Name = "VanderlinIntroBlur"
        introBlur.Size = 0
        introBlur.Parent = Lighting
    end)

    local introLayer = create("Frame", {
        Name = "IntroLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 18,
        Parent = screenGui,
    })

    -- Fullscreen soft crimson-red atmospheric tint over the blurred screen
    local introTint = create("Frame", {
        Name = "IntroTint",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(115, 16, 26),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 18,
        Parent = introLayer,
    })
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 4, 8)),
            ColorSequenceKeypoint.new(0.45, Color3.fromRGB(132, 18, 30)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 4, 7)),
        }),
        Rotation = 132,
        Parent = introTint,
    })

    -- Subtle floating crimson embers drifting upward across the blurred screen
    local emberCount = IS_MOBILE and 10 or 18
    local embers = {}
    for i = 1, emberCount do
        local sz = (i % 3 == 0) and 5 or ((i % 2 == 0) and 3 or 4)
        local sx = ((i * 53 + 17) % 92 + 4) / 100
        local sy = ((i * 37 + 29) % 70 + 25) / 100
        local em = create("Frame", {
            Name = "Ember" .. i,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(sx, sy),
            Size = UDim2.fromOffset(sz, sz),
            BackgroundColor3 = (i % 4 == 0) and Color3.fromRGB(255, 210, 214) or P.AccentBright,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 19,
            Parent = introLayer,
        })
        corner(em, 999)
        embers[i] = { frame = em, x = sx, y = sy, drift = 0.14 + (i % 5) * 0.04 }
    end

    -- Subtle cinematic top & bottom letterbox bars with thin crimson edge
    local topLetter = create("Frame", {
        Name = "TopLetterbox",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = Color3.fromRGB(7, 5, 7),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 19,
        Parent = introLayer,
    })
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = P.AccentBright,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = topLetter,
    })
    local botLetter = create("Frame", {
        Name = "BotLetterbox",
        AnchorPoint = Vector2.new(0, 1),
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(7, 5, 7),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ZIndex = 19,
        Parent = introLayer,
    })
    create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = P.AccentBright,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = botLetter,
    })
    -- Sleek micro-progress beam gliding across the bottom letterbox top edge
    local introBeam = create("Frame", {
        Name = "IntroBeam",
        Size = UDim2.new(0, 0, 0, 2),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = Color3.fromRGB(255, 110, 118),
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = botLetter,
    })
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, P.Accent),
            ColorSequenceKeypoint.new(0.85, P.AccentBright),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 242)),
        }),
        Parent = introBeam,
    })

    -- Top telemetry tags (Private Edition HUD feel)
    local tagLeft = create("TextLabel", {
        Text = "SYS // PRIVATE ACCESS",
        Font = FONT_BOLD,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(220, 170, 178),
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(22, 13),
        Size = UDim2.fromOffset(200, 18),
        ZIndex = 21,
        Parent = topLetter,
    })
    local tagRight = create("TextLabel", {
        Text = "BUILD 7789  ·  ENCRYPTED",
        Font = FONT_BOLD,
        TextSize = 11,
        TextColor3 = Color3.fromRGB(220, 170, 178),
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Right,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -22, 0, 13),
        Size = UDim2.fromOffset(220, 18),
        ZIndex = 21,
        Parent = topLetter,
    })

    -- Diagonal crimson laser light streaks sweeping across center on impact
    local function makeStreak(name, yOff, h, rot)
        local st = create("Frame", {
            Name = name,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(-0.35, 0, 0.5, yOff),
            Size = UDim2.new(0.9, 0, 0, h),
            Rotation = rot,
            BackgroundColor3 = P.AccentBright,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 19,
            Parent = introLayer,
        })
        create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.1),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = st,
        })
        return st
    end
    local streak1 = makeStreak("Streak1", -24, 3, -24)
    local streak2 = makeStreak("Streak2", 28, 2, -24)

    -- Shockwave rings expanding behind the logo
    local function makeShockRing(name)
        local r = create("Frame", {
            Name = name,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.45, 0),
            Size = UDim2.fromOffset(60, 60),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 19,
            Parent = introLayer,
        })
        corner(r, 999)
        local rs = stroke(r, P.AccentBright, 2.2, 1)
        return r, rs
    end
    local ring1, ring1Stroke = makeShockRing("ShockRing1")
    local ring2, ring2Stroke = makeShockRing("ShockRing2")

    -- Center logo splash container
    local splash = create("Frame", {
        Name = "IntroSplash",
        Size = UDim2.fromOffset(380, 340),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, -130, 0.5, 16),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 21,
        Parent = introLayer,
    })
    local splashScale = create("UIScale", { Scale = 0.70, Parent = splash })

    -- 4 L-shaped HUD corner reticles framing the logo
    local reticles = {}
    local function makeReticle(ax, ay, xPos, yPos)
        local box = create("Frame", {
            AnchorPoint = Vector2.new(ax, ay),
            Position = UDim2.fromScale(0.5, 0.42),
            Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1,
            ZIndex = 20,
            Parent = splash,
        })
        local hBar = create("Frame", {
            Size = UDim2.fromOffset(18, 2),
            Position = UDim2.fromScale(0, ay),
            AnchorPoint = Vector2.new(0, ay),
            BackgroundColor3 = Color3.fromRGB(232, 72, 82),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 20,
            Parent = box,
        })
        local vBar = create("Frame", {
            Size = UDim2.fromOffset(2, 18),
            Position = UDim2.fromScale(ax, 0),
            AnchorPoint = Vector2.new(ax, 0),
            BackgroundColor3 = Color3.fromRGB(232, 72, 82),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 20,
            Parent = box,
        })
        reticles[#reticles + 1] = { box = box, h = hBar, v = vBar, goal = UDim2.new(0.5, xPos, 0.42, yPos) }
    end
    makeReticle(0, 0, -132, -118)
    makeReticle(1, 0, 132, -118)
    makeReticle(0, 1, -132, 118)
    makeReticle(1, 1, 132, 118)

    -- Dual counter-rotating geometric crest rings behind logo
    local outerRing = create("Frame", {
        Name = "OuterCrestRing",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.42, 0),
        Size = UDim2.fromOffset(236, 236),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = splash,
    })
    corner(outerRing, 999)
    local outerRingStroke = stroke(outerRing, Color3.fromRGB(235, 58, 68), 1.6, 1)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.32, 0.92),
            NumberSequenceKeypoint.new(0.5, 0.05),
            NumberSequenceKeypoint.new(0.82, 0.92),
            NumberSequenceKeypoint.new(1, 0.05),
        }),
        Parent = outerRingStroke,
    })

    local innerRing = create("Frame", {
        Name = "InnerCrestRing",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.42, 0),
        Size = UDim2.fromOffset(204, 204),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = splash,
    })
    corner(innerRing, 999)
    local innerRingStroke = stroke(innerRing, Color3.fromRGB(255, 185, 190), 1.2, 1)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.2),
            NumberSequenceKeypoint.new(0.25, 0.96),
            NumberSequenceKeypoint.new(0.65, 0.2),
            NumberSequenceKeypoint.new(0.9, 0.96),
            NumberSequenceKeypoint.new(1, 0.2),
        }),
        Parent = innerRingStroke,
    })

    -- Soft crimson aura glow behind logo
    local aura = create("Frame", {
        Name = "LogoAura",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.42, 0),
        Size = UDim2.fromOffset(188, 188),
        BackgroundColor3 = P.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 20,
        Parent = splash,
    })
    corner(aura, 999)

    local splashLogo = create("ImageLabel", {
        Name = "SplashLogo",
        Image = CONFIG.LogoThumb,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.42, 0),
        Size = UDim2.fromOffset(244, 244),
        Rotation = -10,
        ScaleType = Enum.ScaleType.Fit,
        ImageTransparency = 1,
        ZIndex = 22,
        Parent = splash,
    })
    pcall(function()
        local cp = game:GetService("ContentProvider")
        cp:PreloadAsync({ splashLogo }, function(_, st)
            if st ~= Enum.AssetFetchStatus.Success and splashLogo and splashLogo.Parent then
                splashLogo.Image = CONFIG.LogoAsset
            end
        end)
    end)

    -- Crimson energy slash line expanding beneath logo
    local slashLine = create("Frame", {
        Name = "SlashLine",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.79, 0),
        Size = UDim2.fromOffset(0, 2),
        BackgroundColor3 = P.AccentBright,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        ZIndex = 22,
        Parent = splash,
    })
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.20, 0),
            NumberSequenceKeypoint.new(0.80, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = slashLine,
    })

    local splashTitle = create("TextLabel", {
        Name = "SplashTitle",
        Text = "V A N D E R L I N",
        Font = FONT_BLACK,
        TextSize = 22,
        TextColor3 = Color3.fromRGB(252, 246, 248),
        TextTransparency = 1,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0.84, 16),
        Size = UDim2.fromOffset(340, 26),
        ZIndex = 22,
        Parent = splash,
    })

    local splashSub = create("TextLabel", {
        Name = "SplashSub",
        Text = "7789GANG  ·  PRIVATE EDITION",
        Font = FONT_BOLD,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(242, 134, 144),
        TextTransparency = 1,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0.93, 16),
        Size = UDim2.fromOffset(340, 20),
        ZIndex = 22,
        Parent = splash,
    })

    local bottomHint = create("TextLabel", {
        Name = "BottomHint",
        Text = "ESTABLISHING SECURE CHANNEL...",
        Font = FONT_REG,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(224, 192, 198),
        TextTransparency = 1,
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -12),
        Size = UDim2.fromOffset(340, 18),
        ZIndex = 22,
        Parent = introLayer,
    })

    -- Smooth rotation loop for the dual crest rings (tracked + auto-disconnects on end/destroy)
    local ringSpinConn
    ringSpinConn = track(RunService.Heartbeat:Connect(function(dt)
        if not alive() or not outerRing.Parent then
            if ringSpinConn then pcall(function() ringSpinConn:Disconnect() end) end
            return
        end
        if dt > 0.1 then dt = 0.1 end
        outerRing.Rotation = (outerRing.Rotation + dt * 38) % 360
        innerRing.Rotation = (innerRing.Rotation - dt * 62) % 360
    end))

    local baseSplashScale = IS_MOBILE and 0.84 or 1.0
    local barH = IS_MOBILE and 32 or 44

    -- Phase 1 (0.0s -> 0.55s): Soft-red blur + cinema letterbox bars + floating embers
    if introBlur then tw(introBlur, 0.55, { Size = 22 }) end
    tw(introTint, 0.55, { BackgroundTransparency = 0.54 })
    tw(topLetter, 0.48, { Size = UDim2.new(1, 0, 0, barH) })
    tw(botLetter, 0.48, { Size = UDim2.new(1, 0, 0, barH) })
    tw(introBeam, 3.1, { Size = UDim2.new(1, 0, 0, 2) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    for _, em in ipairs(embers) do
        tw(em.frame, 0.7, { BackgroundTransparency = 0.25 })
        tw(em.frame, 3.2, { Position = UDim2.fromScale(em.x + (em.drift - 0.18) * 0.25, em.y - em.drift) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    end
    task.wait(0.22)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end

    -- Phase 2 (0.22s -> 1.0s): Diagonal laser streaks + Logo sweep-in + Shockwaves + HUD Reticles
    tw(streak1, 0.55, { Position = UDim2.new(1.35, 0, 0.5, -24), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(streak2, 0.65, { Position = UDim2.new(1.35, 0, 0.5, 28), BackgroundTransparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

    tw(splash, 0.68, { Position = UDim2.new(0.5, 0, 0.485, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    tw(splashScale, 0.68, { Scale = baseSplashScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    tw(splashLogo, 0.62, { ImageTransparency = 0, Rotation = 0 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(aura, 0.65, { BackgroundTransparency = 0.80 })
    tw(outerRingStroke, 0.6, { Transparency = 0.18 })
    tw(innerRingStroke, 0.6, { Transparency = 0.35 })
    tw(tagLeft, 0.5, { TextTransparency = 0.22 })
    tw(tagRight, 0.5, { TextTransparency = 0.22 })
    for _, rt in ipairs(reticles) do
        tw(rt.box, 0.58, { Position = rt.goal }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tw(rt.h, 0.45, { BackgroundTransparency = 0.22 })
        tw(rt.v, 0.45, { BackgroundTransparency = 0.22 })
    end

    -- Shockwave 1
    ring1Stroke.Transparency = 0.15
    tw(ring1, 0.82, { Size = UDim2.fromOffset(380, 380) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(ring1Stroke, 0.82, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    task.wait(0.24)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end

    -- Shockwave 2 + Crimson slash + Brand title/subtitle rise-in
    ring2Stroke.Transparency = 0.32
    tw(ring2, 0.88, { Size = UDim2.fromOffset(470, 470) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(ring2Stroke, 0.88, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    tw(slashLine, 0.48, { Size = UDim2.fromOffset(300, 2) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(splashTitle, 0.48, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.825, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    task.wait(0.18)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end
    tw(splashSub, 0.45, { TextTransparency = 0.05, Position = UDim2.new(0.5, 0, 0.915, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    tw(bottomHint, 0.45, { TextTransparency = 0.20 })

    -- Phase 3 (~2.1s showcase): Breathing aura, floating crest, live telemetry text
    tw(aura, 0.95, { Size = UDim2.fromOffset(236, 236), BackgroundTransparency = 0.74 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    tw(splashLogo, 0.95, { Position = UDim2.new(0.5, 0, 0.402, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    task.wait(0.98)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end

    bottomHint.Text = "VERIFYING 7789GANG SIGNATURE..."
    tw(aura, 0.95, { Size = UDim2.fromOffset(196, 196), BackgroundTransparency = 0.82 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    tw(splashLogo, 0.95, { Position = UDim2.new(0.5, 0, 0.42, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
    task.wait(0.95)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end

    bottomHint.Text = "ACCESS READY"
    bottomHint.TextColor3 = P.Good
    task.wait(0.28)
    if not alive() then pcall(function() ringSpinConn:Disconnect() end) cleanupIntroBlur() return end

    -- Phase 4 (~0.48s): Smooth cinematic exit + clear blur & crimson tint
    tw(splash, 0.44, { Position = UDim2.new(0.5, 110, 0.485, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    tw(splashScale, 0.44, { Scale = baseSplashScale * 0.88 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    tw(splashLogo, 0.38, { ImageTransparency = 1 })
    tw(aura, 0.36, { BackgroundTransparency = 1 })
    tw(outerRingStroke, 0.34, { Transparency = 1 })
    tw(innerRingStroke, 0.34, { Transparency = 1 })
    for _, rt in ipairs(reticles) do
        tw(rt.h, 0.30, { BackgroundTransparency = 1 })
        tw(rt.v, 0.30, { BackgroundTransparency = 1 })
    end
    for _, em in ipairs(embers) do
        tw(em.frame, 0.36, { BackgroundTransparency = 1 })
    end
    tw(splashTitle, 0.34, { TextTransparency = 1 })
    tw(splashSub, 0.32, { TextTransparency = 1 })
    tw(tagLeft, 0.30, { TextTransparency = 1 })
    tw(tagRight, 0.30, { TextTransparency = 1 })
    tw(bottomHint, 0.30, { TextTransparency = 1 })
    tw(slashLine, 0.32, { Size = UDim2.fromOffset(0, 2), BackgroundTransparency = 1 })
    tw(topLetter, 0.44, { Size = UDim2.new(1, 0, 0, 0) })
    tw(botLetter, 0.44, { Size = UDim2.new(1, 0, 0, 0) })
    if introBlur then tw(introBlur, 0.48, { Size = 0 }) end
    tw(introTint, 0.48, { BackgroundTransparency = 1 })

    task.wait(0.46)
    pcall(function() ringSpinConn:Disconnect() end)
    pcall(function() introLayer:Destroy() end)
    cleanupIntroBlur()
    if not alive() then return end

    if skipReveal then return end

    -- Phase 5: Reveal main Loader card with crisp pop-in
    updateScale()
    local targetScale = uiScale.Scale
    uiScale.Scale = targetScale * 0.88
    main.Position = UDim2.new(0.5, 0, 0.5, 20)
    main.Visible = true
    tw(uiScale, 0.32, { Scale = targetScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    tw(main, 0.32, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
end

--=====================================================================
-- INIT
--=====================================================================
do
    local savedKey = normalizeKey(readKeyFile())
    local hasSavedKey = isValidKey(savedKey)

    keyBox.Text = ""
    clearKeyBtn.Visible = false
    setProgress(0.05)
    setLoadingRow("hidden")
    task.spawn(function()
        local okIntro, errIntro = pcall(playCinematicIntro, hasSavedKey)
        if not okIntro then
            warn("[VANDERLIN] Intro fallback: " .. tostring(errIntro))
            cleanupIntroBlur()
            local il = screenGui and screenGui:FindFirstChild("IntroLayer")
            if il then pcall(function() il:Destroy() end) end
        end
        if not alive() then return end

        if hasSavedKey then
            state.verified = true
            local okLoad, errOrCode = loadScript()
            if not alive() then return end
            if okLoad then
                if closeLoader then closeLoader() end
                return
            end
            -- Fallback: if script fetch failed, show Loader with saved key prefilled so user can retry
            keyBox.Text = savedKey
            clearKeyBtn.Visible = true
            updateScale()
            main.Position = UDim2.fromScale(0.5, 0.5)
            main.Visible = true
            if errOrCode == "no_url" then
                setLoadingRow("status")
                setStatus("Saved key verified ✓ - no script URL configured", P.Good)
            else
                setLoadingRow("status")
                local msg = tostring(errOrCode or "unknown error")
                if #msg > 64 then msg = msg:sub(1, 61) .. "..." end
                setStatus("Load failed: " .. msg, P.Bad)
            end
        elseif not okIntro then
            updateScale()
            main.Position = UDim2.fromScale(0.5, 0.5)
            main.Visible = true
        end
    end)
end

-- Expose small control table for other scripts (e.g., hotkey toggle)
G.VANDERLIN_LOADER = {
    Version = CONFIG.Version,
    IsMobile = IS_MOBILE,
    Minimize = minimizeToPill,
    Restore = restoreFromPill,
    Close = closeLoader,
    VerifyAndLoad = verifyAndLoad,
    BypassKey = function(k)
        -- programmatic verification (e.g., from another verified script)
        if normalizeKey(k) == CONFIG.MasterKey then
            state.verified = true
            return true
        end
        return false
    end,
}

print(string.format("[VANDERLIN] Loader %s ready | Mobile=%s | Logo=%s", CONFIG.Version, tostring(IS_MOBILE), CONFIG.LogoAsset))
