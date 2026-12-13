--[[
    YUMI UI LIBRARY
    Reusable Roblox Luau UI library based on the original Yumi Hub interface.
    Place this code in a ModuleScript and require it from a LocalScript.
]]

local Yumi = {}
Yumi.Version = "1.0.0"

function Yumi.CreateWindow(options)
    options = options or {}

    local Players = game:GetService("Players")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local player = Players.LocalPlayer
    assert(player, "Yumi UI Library must be required from a LocalScript")

-- Declarative UI builder: interface nodes are described with Lua tables.
-- Vector-like values (UDim2, Vector2, Color3, Enum) stay native Roblox datatypes.
local function createNode(definition, parent)
    assert(type(definition) == "table", "UI node definition must be a table")
    local object = Instance.new(assert(definition.ClassName, "UI node requires ClassName"))
    if definition.Name then object.Name = definition.Name end
    for property, value in pairs(definition.Properties or {}) do
        object[property] = value
    end
    object.Parent = parent or definition.Parent
    for _, childDefinition in ipairs(definition.Children or {}) do
        createNode(childDefinition, object)
    end
    return object
end

local UIConfig = {
    Theme = options.Theme or "OLED",
    Window = {
        MinSize = Vector2.new(280, 300),
        MaxSize = Vector2.new(1100, 820),
        DefaultScale = Vector2.new(0.82, 0.78),
        CompactScale = Vector2.new(0.78, 0.74),
    },
    FloatingButton = { Size = Vector2.new(48, 48), LeftPadding = 8 },
    Spacing = { Outer = 8, Card = 10, Section = 8, ContentHorizontal = 12 },
    Radius = { Small = 7, Medium = 10 },
}

local guiName = options.Name or "YumiUI"
local old = game:GetService("CoreGui"):FindFirstChild(guiName)
if old then old:Destroy() end

local gui = createNode({
    ClassName = "ScreenGui",
    Name = guiName,
    Properties = {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Global,
        DisplayOrder = 50,
    },
})
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end

-- Dedicated top-most layer for dropdown popups, declared as a UI table.
local popupLayer = createNode({
    ClassName = "Frame",
    Name = "PopupLayer",
    Properties = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0, 0),
        ZIndex = 190,
        ClipsDescendants = false,
    },
}, gui)

-- Fluent-style notification stack (bottom-right corner).
local notificationHolder = createNode({
    ClassName = "Frame",
    Name = "NotificationHolder",
    Properties = {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.fromOffset(310, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 100,
    },
}, gui)
local notificationLayout = Instance.new("UIListLayout")
notificationLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notificationLayout.FillDirection = Enum.FillDirection.Vertical
notificationLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
notificationLayout.SortOrder = Enum.SortOrder.LayoutOrder
notificationLayout.Padding = UDim.new(0, 8)
notificationLayout.Parent = notificationHolder

local C = {
    bg = Color3.fromRGB(10, 13, 20),
    panel = Color3.fromRGB(17, 21, 31),
    panel2 = Color3.fromRGB(21, 27, 39),
    panel3 = Color3.fromRGB(27, 34, 48),
    stroke = Color3.fromRGB(42, 52, 70),
    text = Color3.fromRGB(239, 244, 255),
    muted = Color3.fromRGB(137, 150, 174),
    accent = Color3.fromRGB(75, 174, 255),
    accent2 = Color3.fromRGB(63, 224, 220),
    green = Color3.fromRGB(91, 220, 153),
    red = Color3.fromRGB(255, 102, 112),
}

local function corner(obj, radius)
    local x = Instance.new("UICorner")
    x.CornerRadius = UDim.new(0, radius or 10)
    x.Parent = obj
    return x
end

local function stroke(obj, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or C.stroke
    s.Transparency = transparency or 0
    s.Thickness = thickness or 1
    s.Parent = obj
    return s
end

local function label(parent, text, size, color, font)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Text = text
    t.TextColor3 = color or C.text
    t.TextSize = size or 14
    t.Font = font or Enum.Font.Gotham
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextYAlignment = Enum.TextYAlignment.Center
    t.Parent = parent
    return t
end

local function showNotification(titleText, messageText, accentColor, duration)
    accentColor = accentColor or C.accent
    duration = duration or 3.2

    local toast = Instance.new("Frame")
    toast.Name = "FluentNotification"
    toast.Size = UDim2.fromOffset(294, 0)
    toast.AutomaticSize = Enum.AutomaticSize.Y
    toast.BackgroundColor3 = C.panel2
    toast.BackgroundTransparency = 0.04
    toast.BorderSizePixel = 0
    toast.ClipsDescendants = true
    toast.ZIndex = 101
    toast.Parent = notificationHolder
    corner(toast, 7)
    stroke(toast, C.stroke, 0.12, 1)

    local body = Instance.new("Frame")
    body.Name = "NotificationContent"
    body.BackgroundTransparency = 1
    body.Size = UDim2.new(1, 0, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.ZIndex = 102
    body.Parent = toast
    local bodyPadding = Instance.new("UIPadding")
    bodyPadding.PaddingLeft = UDim.new(0, 13)
    bodyPadding.PaddingRight = UDim.new(0, 13)
    bodyPadding.PaddingTop = UDim.new(0, 10)
    bodyPadding.PaddingBottom = UDim.new(0, 16)
    bodyPadding.Parent = body

    local horizontal = Instance.new("UIListLayout")
    horizontal.FillDirection = Enum.FillDirection.Horizontal
    horizontal.HorizontalAlignment = Enum.HorizontalAlignment.Left
    horizontal.VerticalAlignment = Enum.VerticalAlignment.Center
    horizontal.Padding = UDim.new(0, 10)
    horizontal.SortOrder = Enum.SortOrder.LayoutOrder
    horizontal.Parent = body

    local icon = Instance.new("ImageLabel")
    icon.Name = "NotificationIcon"
    icon.BackgroundTransparency = 1
    icon.Image = "rbxassetid://86817768619372"
    icon.ImageColor3 = accentColor
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Size = UDim2.fromOffset(19, 19)
    icon.LayoutOrder = 1
    icon.ZIndex = 102
    icon.Parent = body

    local textStack = Instance.new("Frame")
    textStack.Name = "TextContent"
    textStack.BackgroundTransparency = 1
    textStack.Size = UDim2.new(1, -29, 0, 0)
    textStack.AutomaticSize = Enum.AutomaticSize.Y
    textStack.LayoutOrder = 2
    textStack.ZIndex = 102
    textStack.Parent = body
    local stackLayout = Instance.new("UIListLayout")
    stackLayout.FillDirection = Enum.FillDirection.Vertical
    stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
    stackLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    stackLayout.Padding = UDim.new(0, 2)
    stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
    stackLayout.Parent = textStack

    local heading = Instance.new("TextLabel")
    heading.Name = "Title"
    heading.BackgroundTransparency = 1
    heading.Size = UDim2.new(1, 0, 0, 18)
    heading.Font = Enum.Font.GothamSemibold
    heading.Text = titleText or "Yumi Hub"
    heading.TextColor3 = C.text
    heading.TextSize = 13
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextYAlignment = Enum.TextYAlignment.Center
    heading.TextTruncate = Enum.TextTruncate.AtEnd
    heading.LayoutOrder = 1
    heading.ZIndex = 102
    heading.Parent = textStack

    local message = Instance.new("TextLabel")
    message.Name = "Message"
    message.BackgroundTransparency = 1
    message.Size = UDim2.new(1, 0, 0, 0)
    message.AutomaticSize = Enum.AutomaticSize.Y
    message.Font = Enum.Font.Gotham
    message.Text = messageText or "Notification"
    message.TextColor3 = C.muted
    message.TextSize = 11
    message.TextWrapped = true
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.TextYAlignment = Enum.TextYAlignment.Center
    message.LayoutOrder = 2
    message.ZIndex = 102
    message.Parent = textStack

    local progressTrack = Instance.new("Frame")
    progressTrack.Name = "TimerTrack"
    progressTrack.AnchorPoint = Vector2.new(0.5, 1)
    progressTrack.Position = UDim2.new(0.5, 0, 1, -5)
    progressTrack.Size = UDim2.new(1, -16, 0, 4)
    progressTrack.BackgroundColor3 = C.panel3
    progressTrack.BorderSizePixel = 0
    progressTrack.ZIndex = 103
    progressTrack.Parent = toast
    corner(progressTrack, 999)

    local progress = Instance.new("Frame")
    progress.Name = "TimerBar"
    progress.Size = UDim2.fromScale(1, 1)
    progress.BackgroundColor3 = accentColor
    progress.BorderSizePixel = 0
    progress.ZIndex = 104
    progress.Parent = progressTrack
    corner(progress, 999)

    toast.Position = UDim2.fromOffset(24, 0)
    toast.BackgroundTransparency = 1
    TweenService:Create(toast, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.04
    }):Play()
    TweenService:Create(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 1, 0)
    }):Play()

    task.delay(duration, function()
        if not toast or not toast.Parent then return end
        local out = TweenService:Create(toast, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.fromOffset(24, 0), BackgroundTransparency = 1
        })
        out:Play()
        out.Completed:Connect(function()
            if toast then toast:Destroy() end
        end)
    end)
    return toast
end

local BUTTON_ICONS = {
    ["Run"] = "rbxassetid://76386816441302",
    ["Refresh status"] = "rbxassetid://112330254035751",
    ["Test notification"] = "rbxassetid://86817768619372",
    ["Reset interface position"] = "rbxassetid://112330254035751",
    ["Midnight"] = "rbxassetid://127369887384101",
    ["Ocean"] = "rbxassetid://127369887384101",
    ["Violet"] = "rbxassetid://127369887384101",
    ["Crimson"] = "rbxassetid://127369887384101",
    ["Forest"] = "rbxassetid://127369887384101",
    ["Ember"] = "rbxassetid://127369887384101",
    ["Light"] = "rbxassetid://127369887384101",
}

local function button(parent, text, size, bg)
    local b = Instance.new("TextButton")
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    b.Text = ""
    b:SetAttribute("ButtonText", text)
    b.TextSize = 13
    b.Font = Enum.Font.GothamMedium
    b.TextColor3 = C.text
    b.BackgroundColor3 = bg or C.panel3
    b.Size = size
    b.Parent = parent
    corner(b, 6)
    stroke(b, C.stroke, 0.03, 1.25)
    b:SetAttribute("HasOutline", true)
    local iconAsset = BUTTON_ICONS[text]
    local contentFrame = Instance.new("Frame")
    contentFrame.Name = "ButtonContent"
    contentFrame.BackgroundTransparency = 1
    contentFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    contentFrame.Position = UDim2.fromScale(0.5, 0.5)
    contentFrame.Size = UDim2.new(1, -16, 1, 0)
    contentFrame.Parent = b
    local contentLayout = Instance.new("UIListLayout")
    contentLayout.FillDirection = Enum.FillDirection.Horizontal
    contentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    contentLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
    contentLayout.Padding = UDim.new(0, 7)
    contentLayout.Parent = contentFrame
    if iconAsset then
        local icon = Instance.new("ImageLabel")
        icon.Name = "ButtonIcon"
        icon.BackgroundTransparency = 1
        icon.Image = iconAsset
        icon.ImageColor3 = C.text
        icon.ScaleType = Enum.ScaleType.Fit
        icon.Size = UDim2.fromOffset(16, 16)
        icon.LayoutOrder = 1
        icon.Parent = contentFrame
    end
    local textLabel = Instance.new("TextLabel")
    textLabel.Name = "ButtonCaption"
    textLabel.BackgroundTransparency = 1
    textLabel.AutomaticSize = Enum.AutomaticSize.X
    textLabel.Size = UDim2.fromOffset(0, 24)
    textLabel.Text = text
    textLabel.TextColor3 = C.text
    textLabel.TextSize = 13
    textLabel.Font = Enum.Font.GothamMedium
    textLabel.TextXAlignment = Enum.TextXAlignment.Center
    textLabel.TextYAlignment = Enum.TextYAlignment.Center
    textLabel.LayoutOrder = 2
    textLabel.Parent = contentFrame
    b.MouseEnter:Connect(function()
        local target = (b.Name == "Toggle" and b:GetAttribute("Active")) and C.accent or (bg or C.panel3):Lerp(C.accent, 0.14)
        TweenService:Create(b, TweenInfo.new(0.14), {BackgroundColor3 = target}):Play()
    end)
    b.MouseLeave:Connect(function()
        local target
        if b.Name == "Toggle" then
            target = b:GetAttribute("Active") and C.accent or C.panel3
        elseif b.Name == "DropdownOption" and b:GetAttribute("Selected") then
            target = C.accent
        else
            target = bg or C.panel3
        end
        TweenService:Create(b, TweenInfo.new(0.14), {BackgroundColor3 = target}):Play()
    end)
    return b
end

local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.new(0.82, 0, 0.78, 0)
main.BackgroundColor3 = C.bg
main.Parent = gui
corner(main, 12)
stroke(main, Color3.fromRGB(66, 86, 116), 0.08, 1)

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(280, 300)
sizeLimit.MaxSize = Vector2.new(1100, 820)
sizeLimit.Parent = main

local top = Instance.new("Frame")
top.Name = "TopBar"
top.Size = UDim2.new(1, 0, 0, 58)
top.BackgroundColor3 = Color3.fromRGB(13, 17, 26)
top.Parent = main
corner(top, 12)
local topCover = Instance.new("Frame")
topCover.BackgroundColor3 = top.BackgroundColor3
topCover.BorderSizePixel = 0
topCover.Position = UDim2.new(0, 0, 1, -18)
topCover.Size = UDim2.new(1, 0, 0, 18)
topCover.Parent = top

local logo = Instance.new("Frame")
logo.Position = UDim2.new(0, 18, 0.5, -15)
logo.Size = UDim2.fromOffset(30, 30)
logo.BackgroundColor3 = C.panel3
logo.Parent = top
corner(logo, 9)
local logoImage = Instance.new("ImageLabel")
logoImage.Name = "LogoImage"
logoImage.BackgroundTransparency = 1
logoImage.Image = "rbxassetid://81991038100021"
logoImage.ScaleType = Enum.ScaleType.Fit
logoImage.Size = UDim2.new(1, -4, 1, -4)
logoImage.Position = UDim2.fromOffset(2, 2)
logoImage.Parent = logo

local title = label(top, options.Title or "Yumi", 17, C.text, Enum.Font.GothamBold)
title.Position = UDim2.new(0, 58, 0, 0)
title.Size = UDim2.new(0, 110, 1, 0)
local subtitle = label(top, options.Subtitle or "UI LIBRARY", 10, C.muted, Enum.Font.GothamMedium)
subtitle.Position = UDim2.new(0, 166, 0, 1)
subtitle.Size = UDim2.new(0, 130, 1, 0)

local nav = Instance.new("ScrollingFrame")
nav.Name = "Navigation"
nav.Position = UDim2.new(0, 14, 0, 72)
nav.Size = UDim2.new(1, -28, 0, 48)
nav.BackgroundColor3 = C.panel
nav.BorderSizePixel = 0
nav.ScrollBarThickness = 2
nav.ScrollBarImageColor3 = C.accent
nav.ScrollingDirection = Enum.ScrollingDirection.X
nav.CanvasSize = UDim2.new(0, 0, 0, 0)
nav.AutomaticCanvasSize = Enum.AutomaticSize.None
nav.Parent = main
corner(nav, 10)
stroke(nav, C.stroke, 0.25, 1)
local navLayout = Instance.new("UIListLayout")
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.Padding = UDim.new(0, 5)
navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = nav
navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    local needed = navLayout.AbsoluteContentSize.X + 14
    local viewport = nav.AbsoluteSize.X
    nav.CanvasSize = UDim2.fromOffset(math.max(needed, viewport), 0)
    navLayout.HorizontalAlignment = needed <= viewport and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left
end)
local navPad = Instance.new("UIPadding")
navPad.PaddingLeft = UDim.new(0, 6)
navPad.PaddingRight = UDim.new(0, 6)
navPad.Parent = nav

local content = Instance.new("ScrollingFrame")
content.Name = "Content"
content.Position = UDim2.new(0, 14, 0, 132)
content.Size = UDim2.new(1, -28, 1, -190)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = C.accent
content.CanvasSize = UDim2.new()
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = main

local pageLayout = Instance.new("UIListLayout")
pageLayout.Padding = UDim.new(0, 13)
pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
pageLayout.Parent = content
local pagePad = Instance.new("UIPadding")
pagePad.PaddingBottom = UDim.new(0, 12)
pagePad.PaddingLeft = UDim.new(0, 4)
pagePad.PaddingRight = UDim.new(0, 4)
pagePad.Parent = content

local footer = label(main, options.Footer or "YUMI UI LIBRARY", 10, C.muted, Enum.Font.GothamMedium)
footer.Position = UDim2.new(0, 14, 1, -37)
footer.Size = UDim2.new(0.6, 0, 0, 22)
local version = label(main, options.Version or Yumi.Version, 10, C.accent, Enum.Font.GothamBold)
version.TextXAlignment = Enum.TextXAlignment.Right
version.Position = UDim2.new(1, -114, 1, -37)
version.Size = UDim2.new(0, 100, 0, 22)

-- Dragging
local dragging, dragStart, startPos = false, nil, nil
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local function clearContent()
    for _, child in ipairs(content:GetChildren()) do
        if child ~= pageLayout and child ~= pagePad then child:Destroy() end
    end
end

local function section(text)
    local t = label(content, text:upper(), 11, C.muted, Enum.Font.GothamBold)
    t.Size = UDim2.new(1, 0, 0, 18)
    return t
end

local function card(parent, height)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = C.panel
    f.Size = UDim2.new(1, 0, 0, height or 92)
    f.Parent = parent or content
    corner(f, 10)
    stroke(f, C.stroke, 0.4, 1)
    return f
end

local function infoCard(parent, titleText, valueText, accentColor)
    local f = card(parent, 88)
    local dot = Instance.new("Frame")
    dot.Position = UDim2.new(0, 15, 0, 18)
    dot.Size = UDim2.fromOffset(8, 8)
    dot.BackgroundColor3 = accentColor or C.green
    dot.Parent = f
    corner(dot, 8)
    local t = label(f, titleText, 12, C.muted, Enum.Font.GothamMedium)
    t.Position = UDim2.new(0, 30, 0, 11)
    t.Size = UDim2.new(1, -42, 0, 22)
    local v = label(f, valueText, 22, C.text, Enum.Font.GothamBold)
    v.Position = UDim2.new(0, 15, 0, 39)
    v.Size = UDim2.new(1, -30, 0, 32)
    return f, v
end

local function grid(parent, columns)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, 0, 0, 88)
    holder.Parent = parent or content
    local layout = Instance.new("UIGridLayout")
    layout.CellPadding = UDim2.fromOffset(10, 0)
    layout.CellSize = UDim2.new(1 / columns, -10, 1, 0)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = holder
    local function fitGrid()
        local width = holder.AbsoluteSize.X
        local responsiveColumns = width < 340 and 1 or (width < 560 and 2 or columns)
        local gap = 8
        layout.CellPadding = UDim2.fromOffset(gap, gap)
        layout.CellSize = UDim2.new(1 / responsiveColumns, -gap, 0, 88)
        local count = 0
        for _, child in ipairs(holder:GetChildren()) do
            if child:IsA("GuiObject") and child ~= layout then count += 1 end
        end
        holder.Size = UDim2.new(1, 0, 0, math.max(1, math.ceil(count / responsiveColumns)) * 88)
    end
    holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
    task.defer(fitGrid)
    return holder
end

local function addToggle(parent, titleText, descText, default, callback)
    local row = card(parent, 68)
    local t = label(row, titleText, 14, C.text, Enum.Font.GothamSemibold)
    t.Position = UDim2.new(0, 15, 0, 9)
    t.Size = UDim2.new(1, -90, 0, 22)
    local d = label(row, descText, 11, C.muted)
    d.Position = UDim2.new(0, 15, 0, 34)
    d.Size = UDim2.new(1, -90, 0, 18)
    local toggle = button(row, "", UDim2.fromOffset(44, 24), default and C.accent or C.panel3)
    toggle.Name = "Toggle"
    toggle.Position = UDim2.new(1, -59, 0.5, -12)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(16, 16)
    knob.Position = default and UDim2.new(1, -20, 0.5, -8) or UDim2.new(0, 4, 0.5, -8)
    knob.BackgroundColor3 = Color3.fromRGB(245, 248, 255)
    knob.Parent = toggle
    corner(knob, 20)
    local state = default
    toggle:SetAttribute("Active", state)
    local function repaintToggle()
        toggle.BackgroundColor3 = state and C.accent or C.panel3
    end
    repaintToggle()
    toggle.Activated:Connect(function()
        state = not state
        toggle:SetAttribute("Active", state)
        TweenService:Create(toggle, TweenInfo.new(0.16), {BackgroundColor3 = state and C.accent or C.panel3}):Play()
        TweenService:Create(knob, TweenInfo.new(0.16), {Position = state and UDim2.new(1, -20, 0.5, -8) or UDim2.new(0, 4, 0.5, -8)}):Play()
        if callback then callback(state) end
    end)
    return function() return state end
end

-- Reusable demo controls: action button, dropdown select, and draggable slider.
local function addActionButton(parent, titleText, descText, callback)
    local row = card(parent, 64)
    local t = label(row, titleText, 14, C.text, Enum.Font.GothamSemibold)
    t.Position = UDim2.new(0, 14, 0, 5)
    t.Size = UDim2.new(1, -150, 0, 24)
    local d = label(row, descText, 10, C.muted)
    d.Position = UDim2.new(0, 14, 0, 31)
    d.Size = UDim2.new(1, -150, 0, 18)
    local b = button(row, "Run", UDim2.fromOffset(112, 36), C.panel3)
    local function fitActionRow()
        local narrow = row.AbsoluteSize.X < 390
        if narrow then
            row.Size = UDim2.new(1, 0, 0, 104)
            t.Size = UDim2.new(1, -28, 0, 22)
            d.Size = UDim2.new(1, -28, 0, 18)
            b.Size = UDim2.new(1, -28, 0, 34)
            b.Position = UDim2.new(0, 14, 1, -42)
        else
            row.Size = UDim2.new(1, 0, 0, 64)
            t.Size = UDim2.new(1, -150, 0, 24)
            d.Size = UDim2.new(1, -150, 0, 18)
            b.Size = UDim2.fromOffset(112, 36)
            b.Position = UDim2.new(1, -126, 0.5, -18)
        end
    end
    row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitActionRow)
    task.defer(fitActionRow)
    b.Activated:Connect(function()
        if callback then callback() end
    end)
    return b
end

local lucideIcon -- forward declaration: addSelect is defined before the icon helper.

local function addSelect(parent, titleText, options, defaultValue, callback)
    local row = card(parent, 66)
    row.Name = "SelectCard"
    row.ClipsDescendants = false

    local title = label(row, titleText, 12, C.muted, Enum.Font.GothamSemibold)
    title.Position = UDim2.fromOffset(14, 5)
    title.Size = UDim2.new(1, -28, 0, 17)

    local selected = defaultValue or options[1]
    local expanded = false
    local optionButtons = {}
    local activeTween
    local maxListHeight = 196
    local optionHeight = 34
    local optionGap = 4
    local listPadding = 8

    -- Trigger: icon + centered selected value + animated chevron.
    local selector = Instance.new("TextButton")
    selector.Name = "SelectTrigger"
    selector.AutoButtonColor = false
    selector.Text = ""
    selector.BackgroundColor3 = C.panel2
    selector.BorderSizePixel = 0
    selector.Position = UDim2.fromOffset(14, 27)
    selector.Size = UDim2.new(1, -28, 0, 31)
    selector.ZIndex = 6
    selector.Parent = row
    corner(selector, 6)
    stroke(selector, C.stroke, 0.12, 1)

    local leadingIcon = lucideIcon(selector, "sliders", 15, C.accent)
    leadingIcon.Name = "SelectLeadingIcon"
    leadingIcon.AnchorPoint = Vector2.new(0, 0.5)
    leadingIcon.Position = UDim2.new(0, 10, 0.5, 0)
    leadingIcon.ZIndex = 7

    local valueLabel = label(selector, tostring(selected), 12, C.text, Enum.Font.GothamMedium)
    valueLabel.Name = "SelectValue"
    valueLabel.Position = UDim2.new(0, 34, 0, 0)
    valueLabel.Size = UDim2.new(1, -68, 1, 0)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Center
    valueLabel.TextYAlignment = Enum.TextYAlignment.Center
    valueLabel.ZIndex = 7

    local arrow = lucideIcon(selector, "chevron", 15, C.accent)
    arrow.Name = "SelectArrow"
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(1, -17, 0.5, 0)
    arrow.ZIndex = 7

    -- Transparent click-catcher dismisses the menu when tapping elsewhere.
    local outsideButton = Instance.new("TextButton")
    outsideButton.Name = "SelectOutsideButton"
    outsideButton.Text = ""
    outsideButton.AutoButtonColor = false
    outsideButton.BackgroundTransparency = 1
    outsideButton.BorderSizePixel = 0
    outsideButton.Size = UDim2.fromScale(1, 1)
    outsideButton.Position = UDim2.fromScale(0, 0)
    outsideButton.ZIndex = 191
    outsideButton.Visible = false
    outsideButton.Parent = popupLayer

    -- The popup itself lives in a dedicated overlay, never inside the
    -- scrolling page/card. This avoids clipping and low ZIndex issues.
    local list = Instance.new("ScrollingFrame")
    list.Name = "SelectOptions"
    list.BackgroundColor3 = C.panel2
    list.BackgroundTransparency = 0
    list.BorderSizePixel = 0
    list.Visible = false
    list.ZIndex = 192
    list.ClipsDescendants = true
    list.ScrollBarThickness = 4
    list.ScrollBarImageColor3 = C.accent
    list.ScrollingDirection = Enum.ScrollingDirection.Y
    list.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
    list.CanvasSize = UDim2.new(0, 0, 0, 0)
    list.AutomaticCanvasSize = Enum.AutomaticSize.None
    list.Parent = popupLayer
    corner(list, 7)
    stroke(list, C.stroke, 0.05, 1)

    local listPad = Instance.new("UIPadding")
    listPad.PaddingTop = UDim.new(0, listPadding)
    listPad.PaddingBottom = UDim.new(0, listPadding)
    listPad.PaddingLeft = UDim.new(0, 8)
    listPad.PaddingRight = UDim.new(0, 8)
    listPad.Parent = list

    local listLayout = Instance.new("UIListLayout")
    listLayout.FillDirection = Enum.FillDirection.Vertical
    listLayout.Padding = UDim.new(0, optionGap)
    listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    listLayout.VerticalAlignment = Enum.VerticalAlignment.Top
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = list

    local function getMenuHeight()
        local contentHeight = listPadding * 2
            + (#options * optionHeight)
            + (math.max(0, #options - 1) * optionGap)
        return math.min(contentHeight, maxListHeight)
    end

    local function updateListPosition()
        if not selector.Parent then return end

        local abs = selector.AbsolutePosition
        local triggerSize = selector.AbsoluteSize
        local viewport = gui.AbsoluteSize
        if viewport.X <= 0 or viewport.Y <= 0 then return end

        -- Slightly wider than the trigger, while respecting screen margins.
        local width = math.min(triggerSize.X + 24, math.max(150, viewport.X - 20))
        local height = getMenuHeight()
        local x = math.clamp(
            abs.X + (triggerSize.X - width) / 2,
            10,
            math.max(10, viewport.X - width - 10)
        )

        local belowY = abs.Y + triggerSize.Y + 6
        local aboveY = abs.Y - height - 6
        local y = belowY
        if belowY + height > viewport.Y - 10 and aboveY >= 10 then
            y = aboveY
        else
            y = math.clamp(belowY, 10, math.max(10, viewport.Y - height - 10))
        end

        list.Position = UDim2.fromOffset(x, y)
        list.Size = UDim2.fromOffset(width, height)
    end

    local function repaint()
        valueLabel.Text = tostring(selected)
        for _, entry in ipairs(optionButtons) do
            local chosen = entry.Button:GetAttribute("OptionValue") == tostring(selected)
            entry.Button:SetAttribute("Selected", chosen)
            entry.Button.BackgroundColor3 = chosen and C.accent or C.panel3
            entry.Button.TextColor3 = C.text
            entry.Check.ImageColor3 = chosen and C.text or C.muted
            entry.Check.Visible = chosen
        end
    end

    local function setExpanded(state)
        if expanded == state then return end
        expanded = state

        if activeTween then
            activeTween:Cancel()
            activeTween = nil
        end

        if state then
            updateListPosition()
            local targetSize = list.Size
            list.Visible = true
            outsideButton.Visible = true
            list.Size = UDim2.fromOffset(targetSize.X.Offset, 0)
            list.BackgroundTransparency = 0.12

            activeTween = TweenService:Create(
                list,
                TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                {
                    Size = targetSize,
                    BackgroundTransparency = 0
                }
            )
            activeTween:Play()
        else
            outsideButton.Visible = false
            local currentSize = list.Size
            activeTween = TweenService:Create(
                list,
                TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {
                    Size = UDim2.fromOffset(currentSize.X.Offset, 0),
                    BackgroundTransparency = 0.12
                }
            )
            activeTween:Play()
            activeTween.Completed:Connect(function()
                if not expanded and list.Parent then
                    list.Visible = false
                    updateListPosition()
                end
            end)
        end

        TweenService:Create(
            arrow,
            TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                Rotation = state and 180 or 0,
                ImageColor3 = state and C.text or C.accent
            }
        ):Play()
    end

    for index, option in ipairs(options) do
        local optionButton = Instance.new("TextButton")
        optionButton.Name = "DropdownOption"
        optionButton.AutoButtonColor = false
        optionButton.Text = tostring(option)
        optionButton.TextSize = 11
        optionButton.Font = Enum.Font.GothamMedium
        optionButton.TextColor3 = C.text
        optionButton.TextXAlignment = Enum.TextXAlignment.Center
        optionButton.TextYAlignment = Enum.TextYAlignment.Center
        optionButton.BackgroundColor3 = C.panel3
        optionButton.BorderSizePixel = 0
        optionButton.Size = UDim2.new(1, -16, 0, optionHeight)
        optionButton.LayoutOrder = index
        optionButton:SetAttribute("OptionValue", tostring(option))
        optionButton.ZIndex = 193
        optionButton.Parent = list
        corner(optionButton, 5)

        local checkIcon = lucideIcon(optionButton, "check", 13, C.muted)
        checkIcon.Name = "OptionCheck"
        checkIcon.AnchorPoint = Vector2.new(1, 0.5)
        checkIcon.Position = UDim2.new(1, -9, 0.5, 0)
        checkIcon.Visible = false
        checkIcon.ZIndex = 194
        table.insert(optionButtons, {Button = optionButton, Check = checkIcon})

        optionButton.MouseEnter:Connect(function()
            if not optionButton:GetAttribute("Selected") then
                TweenService:Create(optionButton, TweenInfo.new(0.1), {
                    BackgroundColor3 = C.panel
                }):Play()
            end
        end)
        optionButton.MouseLeave:Connect(function()
            local chosen = optionButton:GetAttribute("Selected")
            TweenService:Create(optionButton, TweenInfo.new(0.1), {
                BackgroundColor3 = chosen and C.accent or C.panel3
            }):Play()
        end)

        optionButton.Activated:Connect(function()
            selected = option
            repaint()
            setExpanded(false)
            if callback then
                callback(selected)
            end
        end)
    end

    local function updateCanvas()
        list.CanvasSize = UDim2.fromOffset(0, listLayout.AbsoluteContentSize.Y + listPadding * 2)
    end
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
    task.defer(updateCanvas)

    selector.Activated:Connect(function()
        setExpanded(not expanded)
    end)

    outsideButton.Activated:Connect(function()
        setExpanded(false)
    end)

    selector:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
        if expanded then updateListPosition() end
    end)
    selector:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if expanded then updateListPosition() end
    end)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if expanded then updateListPosition() end
    end)

    -- Close if the user scrolls the page while the popup is open.
    if parent:IsA("ScrollingFrame") then
        parent:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            if expanded then setExpanded(false) end
        end)
    end

    row.Destroying:Connect(function()
        if outsideButton then outsideButton:Destroy() end
        if list then list:Destroy() end
    end)

    repaint()
    return function() return selected end
end

local function addSlider(parent, titleText, minValue, maxValue, defaultValue, callback)
    local row = card(parent, 82)
    local title = label(row, titleText, 13, C.text, Enum.Font.GothamSemibold)
    title.Position = UDim2.new(0, 14, 0, 5)
    title.Size = UDim2.new(0.75, 0, 0, 22)
    local valueLabel = label(row, tostring(defaultValue or minValue), 12, C.accent, Enum.Font.GothamBold)
    valueLabel.Position = UDim2.new(1, -58, 0, 5)
    valueLabel.Size = UDim2.new(0, 44, 0, 22)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    local track = Instance.new("Frame")
    track.Position = UDim2.new(0, 14, 0, 48)
    track.Size = UDim2.new(1, -28, 0, 8)
    track.BackgroundColor3 = C.panel3
    track.BorderSizePixel = 0
    track.Parent = row
    corner(track, 8)
    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = C.accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.Parent = track
    corner(fill, 8)
    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Size = UDim2.fromOffset(16, 16)
    knob.BackgroundColor3 = C.text
    knob.Parent = track
    corner(knob, 12)
    local value = math.clamp(defaultValue or minValue, minValue, maxValue)
    local sliding = false
    local function setValueFromX(x)
        local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = math.floor(minValue + (maxValue - minValue) * alpha + 0.5)
        local percent = (value - minValue) / math.max(maxValue - minValue, 1)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        knob.Position = UDim2.new(percent, 0, 0.5, 0)
        valueLabel.Text = tostring(value)
        if callback then callback(value) end
    end
    local function beginSlide(input)
        sliding = true
        setValueFromX(input.Position.X)
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then beginSlide(input) end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setValueFromX(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end)
    task.defer(function() setValueFromX(track.AbsolutePosition.X + track.AbsoluteSize.X * ((value - minValue) / math.max(maxValue - minValue, 1))) end)
    return function() return value end
end

local pages = {}
local activePage = nil
local firstPage = nil
local function showPage(name)
    if not pages[name] then return end
    activePage = name
    clearContent()
    for pageName, pageData in pairs(pages) do
        local selected = pageName == name
        pageData.Button.BackgroundColor3 = selected and C.panel3 or C.panel2
        pageData.Icon.ImageColor3 = selected and C.accent or C.muted
        pageData.Caption.TextColor3 = selected and C.text or C.muted
        pageData.Outline.Transparency = selected and 0.12 or 0.48
    end
    pages[name].Build()
    content.CanvasPosition = Vector2.new(0, 0)
end

-- Lucide Roblox image assets sourced from icons.rest.
-- icons.rest provides Roblox image IDs for the Lucide icon collection.
local LUCIDE = {
    home = "rbxassetid://109841253338329",
    zap = "rbxassetid://109718589733073",
    eye = "rbxassetid://127234874352422",
    settings = "rbxassetid://123222732420633",
    palette = "rbxassetid://127369887384101",
    chevron = "rbxassetid://71457658246709",
    check = "rbxassetid://86817768619372",
    sliders = "rbxassetid://133181135528313",
    play = "rbxassetid://76386816441302",
    refresh = "rbxassetid://112330254035751",
}

lucideIcon = function(parent, iconName, size, color)
    local icon = Instance.new("ImageLabel")
    icon.Name = "LucideIcon"
    icon.BackgroundTransparency = 1
    icon.Image = LUCIDE[iconName] or LUCIDE.home
    icon.ImageColor3 = color or C.muted
    icon.ScaleType = Enum.ScaleType.Fit
    icon.Size = UDim2.fromOffset(size or 20, size or 20)
    icon.Parent = parent
    corner(icon, 5)
    return icon
end

local function registerPage(name, iconName, build)
    assert(not pages[name], "A tab named '" .. tostring(name) .. "' already exists")
    if not firstPage then firstPage = name end

    local b = Instance.new("TextButton")
    b.Name = name:gsub("%s+", "") .. "Tab"
    b.AutoButtonColor = false
    b.Text = ""
    b.Size = UDim2.fromOffset(124, 36)
    b.BackgroundColor3 = C.panel2
    b.BackgroundTransparency = 0.18
    b.BorderSizePixel = 0
    b.Parent = nav
    corner(b, 7)
    local outline = stroke(b, C.stroke, 0.48, 1)

    local tabContent = Instance.new("Frame")
    tabContent.Name = "TabContent"
    tabContent.BackgroundTransparency = 1
    tabContent.AnchorPoint = Vector2.new(0.5, 0.5)
    tabContent.Position = UDim2.fromScale(0.5, 0.5)
    tabContent.Size = UDim2.new(1, -10, 1, 0)
    tabContent.Parent = b
    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tabLayout.Padding = UDim.new(0, 6)
    tabLayout.Parent = tabContent
    local icon = lucideIcon(tabContent, iconName, 17, C.muted)
    icon.LayoutOrder = 1
    icon.Name = "TabIcon"
    icon.Size = UDim2.fromOffset(17, 17)
    local caption = label(tabContent, name, 12, C.muted, Enum.Font.GothamMedium)
    caption.Name = "TabText"
    caption.AutomaticSize = Enum.AutomaticSize.X
    caption.Size = UDim2.fromOffset(0, 24)
    caption.TextXAlignment = Enum.TextXAlignment.Center
    caption.LayoutOrder = 2

    pages[name] = {Button = b, Icon = icon, Caption = caption, Content = tabContent, Outline = outline, Build = build}
    b.Activated:Connect(function() showPage(name) end)
end

local function updateTabSizing()
    local available = math.max(nav.AbsoluteSize.X - 14, 1)
    local count = 0
    for _ in pairs(pages) do count += 1 end
    local gap = 5
    local fitWidth = math.floor((available - gap * math.max(count - 1, 0)) / math.max(count, 1))
    local compact = fitWidth < 104
    local tabWidth = math.max(58, math.min(148, fitWidth))
    for _, data in pairs(pages) do
        data.Button.Size = UDim2.fromOffset(tabWidth, 36)
        data.Caption.Visible = not compact
        data.Icon.Size = UDim2.fromOffset(17, 17)
        data.Content.Size = UDim2.new(1, -10, 1, 0)
    end
    local contentWidth = count * tabWidth + math.max(count - 1, 0) * gap + 14
    local viewportWidth = nav.AbsoluteSize.X
    nav.CanvasSize = UDim2.fromOffset(math.max(contentWidth, viewportWidth), 0)
    navLayout.HorizontalAlignment = contentWidth <= viewportWidth and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left
end

nav:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTabSizing)

-- Responsive layout: fit the available viewport and reflow dashboard grids on narrow screens.
local resizing = false
local camera = workspace.CurrentCamera
local function updateResponsiveLayout()
    local viewport = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
    local mobile = viewport.X < 650
    local targetW = math.clamp(math.floor(viewport.X * (mobile and 0.94 or 0.72)), 280, 1100)
    local targetH = math.clamp(math.floor(viewport.Y * 0.82), 300, 820)
    if not resizing then
        main.Size = UDim2.fromOffset(math.min(targetW, viewport.X - 16), math.min(targetH, viewport.Y - 16))
    end
    title.TextSize = mobile and 15 or 17
    subtitle.Visible = viewport.X >= 430
    nav.Position = UDim2.new(0, mobile and 10 or 18, 0, 72)
    nav.Size = UDim2.new(1, mobile and -20 or -36, 0, 48)
    content.Position = UDim2.new(0, mobile and 10 or 18, 0, 132)
    content.Size = UDim2.new(1, mobile and -20 or -36, 1, mobile and -174 or -190)
    for _, obj in ipairs(content:GetDescendants()) do
        if obj:IsA("UIGridLayout") and obj.Parent and obj.Parent:IsA("Frame") then
            local holder = obj.Parent
            local childCount = 0
            for _, child in ipairs(holder:GetChildren()) do
                if child:IsA("GuiObject") and child ~= obj then childCount += 1 end
            end
            local columns
            if holder.Name == "ThemeGrid" then
                columns = holder.AbsoluteSize.X < 390 and 2 or 4
            else
                columns = holder.AbsoluteSize.X < 340 and 1 or (holder.AbsoluteSize.X < 560 and 2 or 3)
            end
            local rows = math.max(1, math.ceil(childCount / columns))
            local gap = 8
            obj.CellPadding = UDim2.fromOffset(gap, gap)
            obj.CellSize = UDim2.new(1 / columns, -gap, 0, 88)
            holder.Size = UDim2.new(1, 0, 0, rows * (holder.Name == "ThemeGrid" and 42 or 88))
        end
    end
    updateTabSizing()
end
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
end
main:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    task.defer(updateResponsiveLayout)
end)
content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    task.defer(updateResponsiveLayout)
end)

-- Theme system: changes the main palette live without rebuilding the current page.
local themes = {
    Midnight = {
        bg = Color3.fromRGB(10, 13, 20), panel = Color3.fromRGB(17, 21, 31),
        panel2 = Color3.fromRGB(21, 27, 39), panel3 = Color3.fromRGB(27, 34, 48),
        stroke = Color3.fromRGB(42, 52, 70), text = Color3.fromRGB(239, 244, 255),
        muted = Color3.fromRGB(137, 150, 174), accent = Color3.fromRGB(112, 77, 171),
        accent2 = Color3.fromRGB(164, 125, 218)
    },
    Ocean = {
        bg = Color3.fromRGB(7, 18, 27), panel = Color3.fromRGB(11, 30, 43),
        panel2 = Color3.fromRGB(15, 39, 55), panel3 = Color3.fromRGB(21, 54, 72),
        stroke = Color3.fromRGB(38, 83, 105), text = Color3.fromRGB(230, 248, 255),
        muted = Color3.fromRGB(130, 174, 190), accent = Color3.fromRGB(54, 202, 235),
        accent2 = Color3.fromRGB(70, 224, 194)
    },
    Violet = {
        bg = Color3.fromRGB(17, 12, 25), panel = Color3.fromRGB(27, 20, 39),
        panel2 = Color3.fromRGB(36, 26, 52), panel3 = Color3.fromRGB(48, 34, 68),
        stroke = Color3.fromRGB(75, 57, 99), text = Color3.fromRGB(246, 239, 255),
        muted = Color3.fromRGB(174, 155, 197), accent = Color3.fromRGB(174, 125, 255),
        accent2 = Color3.fromRGB(224, 133, 239)
    },
    Crimson = {
        bg = Color3.fromRGB(22, 10, 16), panel = Color3.fromRGB(34, 16, 24),
        panel2 = Color3.fromRGB(46, 21, 32), panel3 = Color3.fromRGB(62, 27, 42),
        stroke = Color3.fromRGB(94, 48, 65), text = Color3.fromRGB(255, 239, 244),
        muted = Color3.fromRGB(190, 143, 158), accent = Color3.fromRGB(205, 72, 112),
        accent2 = Color3.fromRGB(235, 125, 151)
    },
    Forest = {
        bg = Color3.fromRGB(9, 19, 15), panel = Color3.fromRGB(15, 29, 23),
        panel2 = Color3.fromRGB(21, 39, 30), panel3 = Color3.fromRGB(29, 53, 40),
        stroke = Color3.fromRGB(48, 79, 59), text = Color3.fromRGB(235, 249, 239),
        muted = Color3.fromRGB(143, 177, 151), accent = Color3.fromRGB(88, 175, 119),
        accent2 = Color3.fromRGB(151, 210, 139)
    },
    Ember = {
        bg = Color3.fromRGB(22, 15, 10), panel = Color3.fromRGB(34, 23, 15),
        panel2 = Color3.fromRGB(47, 31, 19), panel3 = Color3.fromRGB(63, 41, 23),
        stroke = Color3.fromRGB(94, 65, 39), text = Color3.fromRGB(255, 245, 230),
        muted = Color3.fromRGB(190, 157, 125), accent = Color3.fromRGB(213, 130, 55),
        accent2 = Color3.fromRGB(241, 183, 91)
    },
    Light = {
        bg = Color3.fromRGB(231, 237, 245), panel = Color3.fromRGB(247, 249, 253),
        panel2 = Color3.fromRGB(237, 242, 249), panel3 = Color3.fromRGB(220, 230, 242),
        stroke = Color3.fromRGB(190, 203, 220), text = Color3.fromRGB(27, 39, 56),
        muted = Color3.fromRGB(94, 111, 133), accent = Color3.fromRGB(24, 119, 210),
        accent2 = Color3.fromRGB(0, 150, 160)
    },
    OLED = {
        bg = Color3.fromRGB(0, 0, 0), panel = Color3.fromRGB(5, 5, 7),
        panel2 = Color3.fromRGB(12, 12, 15), panel3 = Color3.fromRGB(22, 22, 27),
        stroke = Color3.fromRGB(48, 48, 58), text = Color3.fromRGB(248, 248, 252),
        muted = Color3.fromRGB(145, 145, 158), accent = Color3.fromRGB(0, 190, 255),
        accent2 = Color3.fromRGB(125, 90, 255)
    }
}
local currentTheme = UIConfig.Theme
local function applyTheme(themeName)
    local nextTheme = themes[themeName]
    if not nextTheme then return end
    for key, value in pairs(nextTheme) do C[key] = value end
    -- Repaint every UI object by semantic role; this also covers controls created on other tabs.
    main.BackgroundColor3 = C.bg
    top.BackgroundColor3 = C.panel
    topCover.BackgroundColor3 = C.panel
    logo.BackgroundColor3 = C.panel3
    logoImage.ImageColor3 = Color3.new(1, 1, 1)
    title.TextColor3 = C.text
    subtitle.TextColor3 = C.muted
    nav.BackgroundColor3 = C.panel
    nav.ScrollBarImageColor3 = C.accent
    content.ScrollBarImageColor3 = C.accent
    footer.TextColor3 = C.muted
    version.TextColor3 = C.accent
    for _, obj in ipairs(gui:GetDescendants()) do
        if obj:IsA("UIStroke") then
            obj.Color = C.stroke
        elseif obj:IsA("TextLabel") then
            if obj.Name == "ButtonCaption" then
                obj.TextColor3 = C.text
            elseif obj.Name == "TabText" then
                -- Updated below with selected state.
            elseif obj.Name == "FluentIcon" then
                -- Updated below with selected state.
            elseif obj.TextColor3 == Color3.fromRGB(239, 244, 255) or obj.TextColor3 == Color3.fromRGB(246, 239, 255) or obj.TextColor3 == Color3.fromRGB(230, 248, 255) or obj.TextColor3 == Color3.fromRGB(27, 39, 56) then
                obj.TextColor3 = C.text
            else
                obj.TextColor3 = C.muted
            end
        elseif obj:IsA("ImageLabel") then
            if obj.Name == "ResizeIcon" or obj.Name == "LogoImage" then
                obj.ImageColor3 = Color3.new(1, 1, 1)
            elseif obj.Name == "SelectLeadingIcon" or obj.Name == "SelectArrow" then
                obj.ImageColor3 = C.accent
            elseif obj.Name == "OptionCheck" then
                obj.ImageColor3 = obj.Visible and C.text or C.muted
            else
                obj.ImageColor3 = C.muted
            end
        elseif obj:IsA("TextButton") then
            if obj.Name == "SelectTrigger" then
                obj.BackgroundColor3 = C.panel2
            elseif obj.Name == "DropdownOption" then
                obj.BackgroundColor3 = obj:GetAttribute("Selected") and C.accent or C.panel3
                obj.TextColor3 = C.text
            elseif obj.Name == "Toggle" then
                obj.BackgroundColor3 = obj:GetAttribute("Active") and C.accent or C.panel3
            elseif obj.Name == "DropdownOption" then
                obj.BackgroundColor3 = C.panel3
                obj.TextColor3 = C.text
            else
                obj.BackgroundColor3 = C.panel3
                obj.TextColor3 = C.text
            end
        elseif obj:IsA("ScrollingFrame") then
            if obj.Name == "SelectOptions" then
                obj.BackgroundColor3 = C.panel2
                obj.ScrollBarImageColor3 = C.accent
            end
        elseif obj:IsA("Frame") then
            if obj.Name == "Main" then obj.BackgroundColor3 = C.bg
            elseif obj.Name == "TopBar" or obj.Name == "Navigation" or obj.Name == "Card" then obj.BackgroundColor3 = C.panel
            elseif obj.Name == "DropdownOption" then obj.BackgroundColor3 = C.panel2 end
        end
    end
    currentTheme = themeName
    for pageName, data in pairs(pages) do
        local selected = pageName == activePage
        data.Button.BackgroundColor3 = selected and C.panel3 or C.panel2
        data.Icon.ImageColor3 = selected and C.accent or C.muted
        data.Caption.TextColor3 = selected and C.text or C.muted
        data.Outline.Color = C.stroke
    end
end

-- OLED is the startup palette; apply it before building the Settings page.
applyTheme(UIConfig.Theme)

-- Floating reopen button: 48x48, rounded, draggable, anchored to the left side.
local resize
local reopen = Instance.new("ImageButton")
reopen.Name = "ReopenButton"
reopen.AutoButtonColor = false
reopen.Image = "rbxassetid://81991038100021"
reopen.ImageColor3 = Color3.new(1, 1, 1)
reopen.ScaleType = Enum.ScaleType.Fit
reopen.Size = UDim2.fromOffset(UIConfig.FloatingButton.Size.X, UIConfig.FloatingButton.Size.Y)
reopen.Position = UDim2.new(0, UIConfig.FloatingButton.LeftPadding, 0.5, -UIConfig.FloatingButton.Size.Y / 2)
reopen.BackgroundColor3 = C.panel2
reopen.Visible = true -- stays available while the main UI is open or hidden
reopen.ZIndex = 220
reopen.Parent = gui
corner(reopen, 10)
local reopenDrag, reopenStart, reopenPos = false, nil, nil
reopen.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        reopenDrag = false
        reopenStart = input.Position
        reopenPos = reopen.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if reopenStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - reopenStart
        if delta.Magnitude > 4 then reopenDrag = true end
        if reopenDrag then
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
            local x = math.clamp(reopenPos.X.Offset + delta.X, 0, viewport.X - 48)
            local y = math.clamp(reopenPos.Y.Offset + delta.Y, 0, viewport.Y - 48)
            reopen.Position = UDim2.new(0, x, 0, y)
        end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        reopenStart = nil
    end
end)
reopen.Activated:Connect(function()
    if not reopenDrag then
        -- The 48x48 logo button is a persistent open/close toggle.
        main.Visible = not main.Visible
    end
end)
-- Resize handle: works with mouse and touch (PC + mobile).
resize = Instance.new("TextButton")
resize.Name = "ResizeHandle"
resize.Size = UDim2.fromOffset(24, 24)
resize.Position = UDim2.new(1, -25, 1, -25)
resize.BackgroundColor3 = C.panel3
resize.BackgroundTransparency = 1
resize.Text = ".:"
resize.TextColor3 = C.text
resize.TextSize = 17
resize.Font = Enum.Font.GothamBold
resize.TextXAlignment = Enum.TextXAlignment.Center
resize.TextYAlignment = Enum.TextYAlignment.Center
resize.AutoButtonColor = false
resize.Parent = main
corner(resize, 7)
stroke(resize, C.stroke, 0.15, 1)
local resizeStart, startSize = nil, nil
resize.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        resizeStart = input.Position
        startSize = main.AbsoluteSize
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - resizeStart
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
        local w = math.clamp(startSize.X + delta.X, UIConfig.Window.MinSize.X, math.min(UIConfig.Window.MaxSize.X, viewport.X - 16))
        local h = math.clamp(startSize.Y + delta.Y, UIConfig.Window.MinSize.Y, math.min(UIConfig.Window.MaxSize.Y, viewport.Y - 16))
        main.Size = UDim2.fromOffset(w, h)
        task.defer(updateResponsiveLayout)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizing = false
    end
end)

-- Public library interface.
-- The original Yumi visuals, animations, dropdown overlay, responsive sizing,
-- drag/resize behavior, floating reopen button and theme engine are retained.

local window = {
    ScreenGui = gui,
    Main = main,
    Tabs = {},
}

function window:CreateTab(tabName, iconName)
    assert(type(tabName) == "string" and tabName ~= "", "Tab name must be a non-empty string")

    local tab = {
        Name = tabName,
        Icon = iconName or "home",
        Elements = {},
        Window = self,
    }

    local function buildTab()
        for _, renderElement in ipairs(tab.Elements) do
            renderElement()
        end
    end

    registerPage(tabName, tab.Icon, buildTab)
    table.insert(self.Tabs, tab)

    if not activePage then
        showPage(tabName)
    end

    local function addElement(renderElement)
        table.insert(tab.Elements, renderElement)
        if activePage == tabName then
            renderElement()
        end
    end

    function tab:AddSection(sectionName)
        addElement(function()
            section(sectionName)
        end)
        return self
    end

    function tab:AddParagraph(config)
        config = config or {}
        local paragraphTitle = config.Title or "Paragraph"
        local paragraphContent = config.Content or ""

        addElement(function()
            local item = card(content, 0)
            item.AutomaticSize = Enum.AutomaticSize.Y
            item.Size = UDim2.new(1, 0, 0, 0)

            local padding = Instance.new("UIPadding")
            padding.PaddingLeft = UDim.new(0, 14)
            padding.PaddingRight = UDim.new(0, 14)
            padding.PaddingTop = UDim.new(0, 11)
            padding.PaddingBottom = UDim.new(0, 11)
            padding.Parent = item

            local layout = Instance.new("UIListLayout")
            layout.FillDirection = Enum.FillDirection.Vertical
            layout.Padding = UDim.new(0, 5)
            layout.SortOrder = Enum.SortOrder.LayoutOrder
            layout.Parent = item

            local heading = label(item, paragraphTitle, 13, C.text, Enum.Font.GothamSemibold)
            heading.Size = UDim2.new(1, 0, 0, 20)
            heading.LayoutOrder = 1

            local body = label(item, paragraphContent, 11, C.muted, Enum.Font.Gotham)
            body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y
            body.TextWrapped = true
            body.LayoutOrder = 2
        end)

        return self
    end

    function tab:AddLabel(textValue)
        addElement(function()
            local item = label(content, tostring(textValue or ""), 12, C.text, Enum.Font.GothamMedium)
            item.Size = UDim2.new(1, 0, 0, 24)
        end)
        return self
    end

    function tab:AddButton(config)
        config = config or {}
        local control
        addElement(function()
            control = addActionButton(
                content,
                config.Title or "Button",
                config.Description or config.Desc or "",
                config.Callback
            )
        end)
        return {
            Instance = function() return control end,
        }
    end

    function tab:AddToggle(toggleName, config)
        if type(toggleName) == "table" then
            config = toggleName
            toggleName = config.Title
        end
        config = config or {}

        local getter
        local defaultValue = config.Default == true
        addElement(function()
            getter = addToggle(
                content,
                config.Title or toggleName or "Toggle",
                config.Description or config.Desc or "",
                defaultValue,
                config.Callback
            )
        end)

        return {
            GetValue = function()
                if getter then
                    return getter()
                end
                return defaultValue
            end,
        }
    end

    function tab:AddDropdown(dropdownName, config)
        if type(dropdownName) == "table" then
            config = dropdownName
            dropdownName = config.Title
        end
        config = config or {}

        local getter
        local values = config.Values or config.Options or {}
        local defaultValue = config.Default or values[1]
        addElement(function()
            getter = addSelect(
                content,
                config.Title or dropdownName or "Dropdown",
                values,
                defaultValue,
                config.Callback
            )
        end)

        return {
            GetValue = function()
                return getter and getter() or defaultValue
            end,
        }
    end

    function tab:AddSlider(sliderName, config)
        if type(sliderName) == "table" then
            config = sliderName
            sliderName = config.Title
        end
        config = config or {}

        local getter
        local minimum = config.Min or 0
        local maximum = config.Max or 100
        local defaultValue = config.Default or minimum
        addElement(function()
            getter = addSlider(
                content,
                config.Title or sliderName or "Slider",
                minimum,
                maximum,
                defaultValue,
                config.Callback
            )
        end)

        return {
            GetValue = function()
                return getter and getter() or defaultValue
            end,
        }
    end

    return tab
end

function window:Notify(config)
    config = config or {}
    return showNotification(
        config.Title or "Yumi",
        config.Content or config.Description or "",
        config.Color or C.accent,
        config.Duration or 3.2
    )
end

function window:SetTheme(themeName)
    applyTheme(themeName)
end

function window:SelectTab(tabName)
    showPage(tabName)
end

function window:Toggle()
    main.Visible = not main.Visible
end

function window:Hide()
    main.Visible = false
end

function window:Show()
    main.Visible = true
end

function window:Destroy()
    if gui then
        gui:Destroy()
    end
end

-- Start-up behavior from the original UI.
task.defer(updateTabSizing)

main.BackgroundTransparency = 1
main.Size = UDim2.new(0.78, 0, 0.74, 0)
TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
    BackgroundTransparency = 0,
    Size = UDim2.new(0.82, 0, 0.78, 0)
}):Play()

task.defer(updateResponsiveLayout)
return window
end

return Yumi
