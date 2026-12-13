--[[
    YUMI UI LIBRARY v1.0
    Reusable Roblox Luau UI Library (ModuleScript).
    Place this ModuleScript in ReplicatedStorage as "Yumi".
    All visual elements are described with Lua property tables through node().
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Yumi = {}
Yumi.__index = Yumi

Yumi.Config = {
    Theme = "OLED",
    Window = { Size = UDim2.fromOffset(570, 430), MinSize = Vector2.new(320, 280) },
    FloatingButton = { Size = 48 },
    Spacing = { Window = 12, Section = 9, Control = 7 },
    Radius = { Window = 11, Card = 8, Control = 6 },
}

Yumi.Themes = {
    OLED = {
        Background = Color3.fromRGB(0, 0, 0), Panel = Color3.fromRGB(10, 10, 10),
        Panel2 = Color3.fromRGB(17, 17, 17), Panel3 = Color3.fromRGB(25, 25, 25),
        Stroke = Color3.fromRGB(43, 43, 43), Text = Color3.fromRGB(245, 245, 245),
        Muted = Color3.fromRGB(145, 145, 145), Accent = Color3.fromRGB(145, 105, 255),
    },
    Midnight = {
        Background = Color3.fromRGB(13, 17, 27), Panel = Color3.fromRGB(19, 25, 38),
        Panel2 = Color3.fromRGB(25, 33, 49), Panel3 = Color3.fromRGB(34, 44, 64),
        Stroke = Color3.fromRGB(53, 67, 91), Text = Color3.fromRGB(239, 243, 250),
        Muted = Color3.fromRGB(145, 158, 180), Accent = Color3.fromRGB(112, 151, 255),
    },
    Ocean = {
        Background = Color3.fromRGB(8, 20, 27), Panel = Color3.fromRGB(13, 31, 40),
        Panel2 = Color3.fromRGB(19, 43, 54), Panel3 = Color3.fromRGB(27, 57, 69),
        Stroke = Color3.fromRGB(43, 83, 94), Text = Color3.fromRGB(235, 248, 250),
        Muted = Color3.fromRGB(139, 174, 181), Accent = Color3.fromRGB(42, 190, 190),
    },
    Violet = {
        Background = Color3.fromRGB(20, 13, 29), Panel = Color3.fromRGB(29, 19, 41),
        Panel2 = Color3.fromRGB(39, 26, 54), Panel3 = Color3.fromRGB(52, 35, 70),
        Stroke = Color3.fromRGB(77, 54, 98), Text = Color3.fromRGB(248, 241, 255),
        Muted = Color3.fromRGB(177, 157, 192), Accent = Color3.fromRGB(174, 112, 255),
    },
    Crimson = {
        Background = Color3.fromRGB(24, 10, 14), Panel = Color3.fromRGB(36, 15, 20),
        Panel2 = Color3.fromRGB(49, 20, 27), Panel3 = Color3.fromRGB(65, 27, 35),
        Stroke = Color3.fromRGB(91, 43, 52), Text = Color3.fromRGB(255, 241, 243),
        Muted = Color3.fromRGB(184, 145, 152), Accent = Color3.fromRGB(239, 76, 105),
    },
    Forest = {
        Background = Color3.fromRGB(10, 20, 15), Panel = Color3.fromRGB(16, 31, 22),
        Panel2 = Color3.fromRGB(22, 43, 30), Panel3 = Color3.fromRGB(31, 57, 39),
        Stroke = Color3.fromRGB(48, 82, 57), Text = Color3.fromRGB(239, 250, 241),
        Muted = Color3.fromRGB(151, 181, 158), Accent = Color3.fromRGB(91, 198, 119),
    },
    Ember = {
        Background = Color3.fromRGB(25, 16, 10), Panel = Color3.fromRGB(38, 24, 14),
        Panel2 = Color3.fromRGB(52, 33, 18), Panel3 = Color3.fromRGB(68, 44, 23),
        Stroke = Color3.fromRGB(94, 62, 35), Text = Color3.fromRGB(255, 247, 235),
        Muted = Color3.fromRGB(190, 164, 137), Accent = Color3.fromRGB(245, 151, 67),
    },
    Light = {
        Background = Color3.fromRGB(239, 241, 246), Panel = Color3.fromRGB(255, 255, 255),
        Panel2 = Color3.fromRGB(247, 248, 251), Panel3 = Color3.fromRGB(232, 235, 242),
        Stroke = Color3.fromRGB(214, 219, 229), Text = Color3.fromRGB(30, 34, 44),
        Muted = Color3.fromRGB(111, 119, 135), Accent = Color3.fromRGB(105, 83, 220),
    },
}

local function node(className, name, props, parent, children)
    local object = Instance.new(className)
    object.Name = name or className
    for property, value in pairs(props or {}) do object[property] = value end
    object.Parent = parent
    for _, child in ipairs(children or {}) do
        node(child.ClassName, child.Name, child.Properties, object, child.Children)
    end
    return object
end

local function round(object, radius)
    node("UICorner", "Corner", { CornerRadius = UDim.new(0, radius or 7) }, object)
end

local function outline(object, color, transparency)
    node("UIStroke", "Outline", {
        Color = color, Transparency = transparency or 0, Thickness = 1
    }, object)
end

local function makeLabel(parent, text, size, color, font)
    return node("TextLabel", "Label", {
        BackgroundTransparency = 1, Text = tostring(text or ""), TextColor3 = color,
        Font = font or Enum.Font.Gotham, TextSize = size or 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.new(1, 0, 0, 20),
    }, parent)
end

function Yumi.new(options)
    options = options or {}
    local self = setmetatable({}, Yumi)
    self.Player = Players.LocalPlayer
    self.ThemeName = options.Theme or Yumi.Config.Theme
    self.Theme = Yumi.Themes[self.ThemeName] or Yumi.Themes.OLED
    self.Tabs = {}
    self.Connections = {}
    self.Destroyed = false

    local gui = node("ScreenGui", "YumiLibrary", {
        ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Global,
        DisplayOrder = options.DisplayOrder or 50,
    }, self.Player:WaitForChild("PlayerGui"))
    self.Gui = gui

    local floating = node("TextButton", "YumiOpenButton", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0),
        Size = UDim2.fromOffset(48, 48), BackgroundColor3 = self.Theme.Panel,
        Text = options.FloatingText or "Y", TextColor3 = self.Theme.Text,
        Font = Enum.Font.GothamBold, TextSize = 19, AutoButtonColor = false,
        ZIndex = 80,
    }, gui)
    round(floating, 12); outline(floating, self.Theme.Stroke)
    self.FloatingButton = floating

    local main = node("Frame", "Window", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = options.Size or Yumi.Config.Window.Size,
        BackgroundColor3 = self.Theme.Background, BorderSizePixel = 0,
        ClipsDescendants = false,
    }, gui)
    round(main, 11); outline(main, self.Theme.Stroke)
    node("UISizeConstraint", "SizeLimit", {
        MinSize = Yumi.Config.Window.MinSize, MaxSize = Vector2.new(1100, 820),
    }, main)
    self.Window = main

    local top = node("Frame", "TopBar", {
        BackgroundColor3 = self.Theme.Panel, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 48),
    }, main)
    round(top, 11)
    local title = makeLabel(top, options.Title or "Yumi Hub", 15, self.Theme.Text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(15, 0); title.Size = UDim2.new(1, -30, 1, 0)
    if options.Subtitle then
        title.Position = UDim2.fromOffset(15, 2)
        title.Size = UDim2.new(1, -30, 0, 22)
        local subtitle = makeLabel(top, options.Subtitle, 9, self.Theme.Muted)
        subtitle.Position = UDim2.fromOffset(15, 24)
        subtitle.Size = UDim2.new(1, -30, 0, 15)
    end

    local nav = node("ScrollingFrame", "Tabs", {
        BackgroundColor3 = self.Theme.Panel, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 49), Size = UDim2.new(1, 0, 0, 43),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
    }, main)
    node("UIListLayout", "TabLayout", {
        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7),
    }, nav)
    node("UIPadding", "TabPadding", {
        PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
    }, nav)
    self.TabBar = nav

    local pages = node("Frame", "Pages", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 100),
        Size = UDim2.new(1, -20, 1, -110),
    }, main)
    self.Pages = pages
    floating.Activated:Connect(function() main.Visible = not main.Visible end)

    -- Touch/mouse dragging.
    local dragging, dragInput, dragStart, startPosition
    top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPosition = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    top.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    local dragConnection = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
    table.insert(self.Connections, dragConnection)
    return self
end

function Yumi:SetTheme(themeName)
    local theme = Yumi.Themes[themeName]
    assert(theme, "Unknown Yumi theme: " .. tostring(themeName))
    self.ThemeName, self.Theme = themeName, theme
    for _, obj in ipairs(self.Gui:GetDescendants()) do
        if obj:IsA("Frame") then
            if obj.Name == "Window" then obj.BackgroundColor3 = theme.Background
            elseif obj.Name == "TopBar" or obj.Name == "Tabs" then obj.BackgroundColor3 = theme.Panel
            elseif obj.Name:match("^Section_") then obj.BackgroundColor3 = theme.Panel
            elseif obj.Name == "Button" or obj.Name == "Toggle" or obj.Name == "Slider"
                or obj.Name == "Dropdown" or obj.Name == "Input" or obj.Name == "Keybind"
                or obj.Name == "Paragraph" or obj.Name == "InfoCard" then obj.BackgroundColor3 = theme.Panel2
            elseif obj.Name == "Fill" or obj.Name == "Timer" then obj.BackgroundColor3 = theme.Accent
            elseif obj.Name == "Track" or obj.Name == "Select" or obj.Name == "Switch" then obj.BackgroundColor3 = theme.Panel3 end
        elseif obj:IsA("TextLabel") then
            if obj.Name == "Label" then obj.TextColor3 = theme.Text end
        elseif obj:IsA("TextButton") then
            if obj.Name == "YumiOpenButton" then obj.BackgroundColor3 = theme.Panel; obj.TextColor3 = theme.Text
            elseif obj.Name:match("^Tab_") then obj.BackgroundColor3 = theme.Panel2; obj.TextColor3 = theme.Muted
            elseif obj.Name == "Action" or obj.Name == "Option" or obj.Name == "Key" then
                obj.TextColor3 = theme.Text
                if obj.Name == "Option" or obj.Name == "Key" then obj.BackgroundColor3 = theme.Panel3 end
            end
        elseif obj:IsA("TextBox") then
            obj.BackgroundColor3 = theme.Panel3; obj.TextColor3 = theme.Text; obj.PlaceholderColor3 = theme.Muted
        elseif obj:IsA("UIStroke") then obj.Color = theme.Stroke end
    end
    for _, tab in ipairs(self.Tabs) do
        local selected = tab.Page.Visible
        tab.Button.BackgroundColor3 = selected and theme.Panel3 or theme.Panel2
        tab.Button.TextColor3 = selected and theme.Text or theme.Muted
    end
end

function Yumi:Notify(title, message, duration)
    duration = duration or 3
    local toast = node("Frame", "Notification", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -15, 1, -15),
        Size = UDim2.fromOffset(260, 68), BackgroundColor3 = self.Theme.Panel,
        BorderSizePixel = 0, ZIndex = 100,
    }, self.Gui)
    round(toast, 8); outline(toast, self.Theme.Stroke)
    local heading = makeLabel(toast, title, 12, self.Theme.Text, Enum.Font.GothamBold)
    heading.Position = UDim2.fromOffset(12, 8); heading.Size = UDim2.new(1, -24, 0, 18); heading.ZIndex = 101
    local body = makeLabel(toast, message, 11, self.Theme.Muted)
    body.Position = UDim2.fromOffset(12, 28); body.Size = UDim2.new(1, -24, 0, 25); body.ZIndex = 101
    local track = node("Frame", "TimerTrack", {
        Position = UDim2.new(0, 10, 1, -7), Size = UDim2.new(1, -20, 0, 3),
        BackgroundColor3 = self.Theme.Panel3, BorderSizePixel = 0, ZIndex = 102,
    }, toast); round(track, 5)
    local bar = node("Frame", "Timer", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = self.Theme.Accent,
        BorderSizePixel = 0, ZIndex = 103,
    }, track); round(bar, 5)
    TweenService:Create(bar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)}):Play()
    task.delay(duration, function() if toast.Parent then toast:Destroy() end end)
end

function Yumi:CreateTab(config)
    assert(type(config) == "table" and config.Name, "CreateTab expects {Name = string}")
    local tabName = config.Name
    local button = node("TextButton", "Tab_" .. tabName, {
        Size = UDim2.fromOffset(100, 29), BackgroundColor3 = self.Theme.Panel2,
        Text = config.Title or tabName, TextColor3 = self.Theme.Muted,
        Font = Enum.Font.GothamMedium, TextSize = 11, AutoButtonColor = false,
    }, self.TabBar)
    round(button, 6)
    local page = node("ScrollingFrame", "Page_" .. tabName, {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = self.Theme.Accent,
        Visible = #self.Tabs == 0,
    }, self.Pages)
    node("UIListLayout", "Layout", {
        Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder,
    }, page)
    node("UIPadding", "Padding", {
        PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3),
        PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 8),
    }, page)
    local tab = {Name = tabName, Button = button, Page = page, Window = self}
    table.insert(self.Tabs, tab)
    button.Activated:Connect(function()
        for _, item in ipairs(self.Tabs) do
            item.Page.Visible = item == tab
            item.Button.BackgroundColor3 = item == tab and self.Theme.Panel3 or self.Theme.Panel2
            item.Button.TextColor3 = item == tab and self.Theme.Text or self.Theme.Muted
        end
    end)
    if #self.Tabs == 1 then button.BackgroundColor3 = self.Theme.Panel3; button.TextColor3 = self.Theme.Text end
    function tab:CreateSection(sectionConfig)
        return self.Window:_CreateSection(self, sectionConfig or {})
    end
    return tab
end

function Yumi:_CreateSection(tab, config)
    local sectionFrame = node("Frame", "Section_" .. (config.Name or "Section"), {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = self.Theme.Panel, BorderSizePixel = 0,
    }, tab.Page)
    round(sectionFrame, 8); outline(sectionFrame, self.Theme.Stroke)
    local layout = node("UIListLayout", "Controls", {
        Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
    }, sectionFrame)
    node("UIPadding", "Padding", {
        PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
    }, sectionFrame)
    if config.Name then
        local heading = makeLabel(sectionFrame, config.Name, 11, self.Theme.Muted, Enum.Font.GothamBold)
        heading.Size = UDim2.new(1, 0, 0, 18); heading.LayoutOrder = 0
    end
    local section = {Frame = sectionFrame, Window = self}
    function section:AddButton(c) return self.Window:_AddButton(self, c) end
    function section:AddToggle(c) return self.Window:_AddToggle(self, c) end
    function section:AddSlider(c) return self.Window:_AddSlider(self, c) end
    function section:AddDropdown(c) return self.Window:_AddDropdown(self, c) end
    function section:AddInput(c) return self.Window:_AddInput(self, c) end
    function section:AddKeybind(c) return self.Window:_AddKeybind(self, c) end
    function section:AddParagraph(c) return self.Window:_AddParagraph(self, c) end
    function section:AddLabel(c) return self.Window:_AddLabel(self, c) end
    function section:AddInfoCard(c) return self.Window:_AddInfoCard(self, c) end
    function section:AddDivider() return self.Window:_AddDivider(self) end
    function section:AddActionButton(c) return self.Window:_AddButton(self, c) end
    function section:AddSelect(c) return self.Window:_AddDropdown(self, c) end
    return section
end

function Yumi:_ControlCard(section, name, height)
    local card = node("Frame", name, {
        Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = self.Theme.Panel2,
        BorderSizePixel = 0, LayoutOrder = 10 + #section.Frame:GetChildren(),
    }, section.Frame)
    round(card, 6)
    return card
end

function Yumi:_AddButton(section, c)
    c = c or {}
    local hasDescription = c.Description ~= nil or c.Desc ~= nil
    local card = self:_ControlCard(section, "Button", hasDescription and 58 or 38)
    local b = node("TextButton", "Action", {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, hasDescription and -17 or 0),
        BackgroundTransparency = 1, Text = c.Title or "Button",
        TextColor3 = self.Theme.Text, Font = Enum.Font.GothamMedium, TextSize = 12,
    }, card)
    if hasDescription then
        local desc = makeLabel(card, c.Description or c.Desc, 10, self.Theme.Muted)
        desc.Position = UDim2.new(0, 10, 1, -20)
        desc.Size = UDim2.new(1, -20, 0, 15)
    end
    b.Activated:Connect(function() if c.Callback then c.Callback() end end)
    return {Instance = card, Button = b, Click = function() if c.Callback then c.Callback() end end}
end

function Yumi:_AddLabel(section, c)
    c = type(c) == "table" and c or {Text = tostring(c)}
    local item = makeLabel(section.Frame, c.Text or c.Title or "", c.TextSize or 12,
        c.Color or self.Theme.Text, c.Font or Enum.Font.Gotham)
    item.Size = UDim2.new(1, -4, 0, c.Height or 22)
    item.TextWrapped = c.Wrapped == true
    return {Instance = item}
end

function Yumi:_AddParagraph(section, c)
    c = c or {}
    local card = self:_ControlCard(section, "Paragraph", 55)
    local title = makeLabel(card, c.Title or "Information", 12, self.Theme.Text, Enum.Font.GothamBold)
    title.Position = UDim2.fromOffset(10, 5)
    title.Size = UDim2.new(1, -20, 0, 18)
    local body = makeLabel(card, c.Content or c.Description or c.Text or "", 10, self.Theme.Muted)
    body.Position = UDim2.fromOffset(10, 25)
    body.Size = UDim2.new(1, -20, 0, 25)
    body.TextWrapped = true
    return {Instance = card, Title = title, Content = body}
end

function Yumi:_AddInfoCard(section, c)
    c = c or {}
    local card = self:_ControlCard(section, "InfoCard", 55)
    local title = makeLabel(card, c.Title or "Status", 10, self.Theme.Muted)
    title.Position = UDim2.fromOffset(10, 5)
    title.Size = UDim2.new(1, -20, 0, 16)
    local value = makeLabel(card, c.Value or c.Description or "—", 15, c.Color or self.Theme.Text, Enum.Font.GothamBold)
    value.Position = UDim2.fromOffset(10, 23)
    value.Size = UDim2.new(1, -20, 0, 23)
    return {Instance = card, Value = value, Set = function(v) value.Text = tostring(v) end}
end

function Yumi:_AddDivider(section)
    local line = node("Frame", "Divider", {
        Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = self.Theme.Stroke,
        BorderSizePixel = 0,
    }, section.Frame)
    return {Instance = line}
end

function Yumi:_AddToggle(section, c)
    c = c or {}; local value = c.Default == true
    local hasDescription = c.Description ~= nil or c.Desc ~= nil
    local card = self:_ControlCard(section, "Toggle", hasDescription and 58 or 42)
    local text = makeLabel(card, c.Title or "Toggle", 12, self.Theme.Text, Enum.Font.GothamMedium)
    text.Position = UDim2.fromOffset(10, hasDescription and 5 or 0)
    text.Size = UDim2.new(1, -65, 0, hasDescription and 22 or 42)
    if hasDescription then
        local desc = makeLabel(card, c.Description or c.Desc, 9, self.Theme.Muted)
        desc.Position = UDim2.fromOffset(10, 29)
        desc.Size = UDim2.new(1, -65, 0, 17)
    end
    local switch = node("TextButton", "Switch", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
        Size = UDim2.fromOffset(34, 19), BackgroundColor3 = value and self.Theme.Accent or self.Theme.Panel3,
        Text = "", AutoButtonColor = false,
    }, card); round(switch, 10)
    local knob = node("Frame", "Knob", {
        AnchorPoint = Vector2.new(0, 0.5), Position = value and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.new(1, 1, 1),
    }, switch); round(knob, 10)
    local function set(v)
        value = v == true
        TweenService:Create(switch, TweenInfo.new(.15), {BackgroundColor3 = value and self.Theme.Accent or self.Theme.Panel3}):Play()
        TweenService:Create(knob, TweenInfo.new(.15), {Position = value and UDim2.new(1, -16, .5, 0) or UDim2.new(0, 3, .5, 0)}):Play()
        if c.Callback then c.Callback(value) end
    end
    switch.Activated:Connect(function() set(not value) end)
    return {Instance = card, Get = function() return value end, Set = set}
end

function Yumi:_AddSlider(section, c)
    c = c or {}; local min, max = c.Min or 0, c.Max or 100
    local value = math.clamp(c.Default or min, min, max)
    local card = self:_ControlCard(section, "Slider", 54)
    local title = makeLabel(card, c.Title or "Slider", 11, self.Theme.Text)
    title.Position = UDim2.fromOffset(10, 3); title.Size = UDim2.new(1, -65, 0, 18)
    local number = makeLabel(card, tostring(value), 11, self.Theme.Muted)
    number.TextXAlignment = Enum.TextXAlignment.Right; number.Position = UDim2.new(1, -55, 0, 3); number.Size = UDim2.fromOffset(45, 18)
    local bar = node("TextButton", "Track", {
        Position = UDim2.new(0, 10, 0, 31), Size = UDim2.new(1, -20, 0, 7),
        BackgroundColor3 = self.Theme.Panel3, Text = "", AutoButtonColor = false,
    }, card); round(bar, 5)
    local fill = node("Frame", "Fill", {
        Size = UDim2.new((value-min)/math.max(max-min, 1), 0, 1, 0),
        BackgroundColor3 = self.Theme.Accent, BorderSizePixel = 0,
    }, bar); round(fill, 5)
    local function set(v)
        value = math.clamp(v, min, max)
        if c.Step and c.Step > 0 then value = min + math.floor((value - min) / c.Step + 0.5) * c.Step end
        local alpha = (value-min)/math.max(max-min, 1)
        fill.Size = UDim2.new(alpha, 0, 1, 0); number.Text = tostring(math.floor(value*100)/100) .. (c.Suffix or "")
        if c.Callback then c.Callback(value) end
    end
    local function update(input)
        local alpha = math.clamp((input.Position.X - bar.AbsolutePosition.X)/bar.AbsoluteSize.X, 0, 1)
        set(min + (max-min)*alpha)
    end
    local active = false
    bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then active = true; update(i) end end)
    UserInputService.InputChanged:Connect(function(i) if active and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then update(i) end end)
    UserInputService.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then active = false end end)
    return {Instance = card, Get = function() return value end, Set = set}
end

function Yumi:_AddDropdown(section, c)
    c = c or {}; local options = c.Options or {}; local value = c.Default
    local card = self:_ControlCard(section, "Dropdown", 42)
    local title = makeLabel(card, c.Title or "Dropdown", 11, self.Theme.Text)
    title.Position = UDim2.fromOffset(10, 0); title.Size = UDim2.new(.42, 0, 1, 0)
    local trigger = node("TextButton", "Select", {
        AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -8, .5, 0),
        Size = UDim2.new(.55, 0, 0, 27), BackgroundColor3 = self.Theme.Panel3,
        Text = tostring(value or "Select") .. "  ▾", TextColor3 = self.Theme.Text,
        Font = Enum.Font.Gotham, TextSize = 10, AutoButtonColor = false,
    }, card); round(trigger, 5)
    local list = node("ScrollingFrame", "Options", {
        Visible = false, Position = UDim2.new(0, 0, 1, 4), Size = UDim2.new(1, 0, 0, math.min(#options*29, 145)),
        BackgroundColor3 = self.Theme.Panel, BorderSizePixel = 0, ZIndex = 30,
        CanvasSize = UDim2.new(0, 0, 0, #options*29), ScrollBarThickness = 3,
        ScrollBarImageColor3 = self.Theme.Accent,
    }, trigger); round(list, 6); outline(list, self.Theme.Stroke)
    node("UIListLayout", "OptionsLayout", {Padding = UDim.new(0, 2)}, list)
    local function choose(option)
        value = option; trigger.Text = tostring(option) .. "  ▾"; list.Visible = false
        if c.Callback then c.Callback(option) end
    end
    for _, option in ipairs(options) do
        local opt = node("TextButton", "Option", {
            Size = UDim2.new(1, -6, 0, 27), BackgroundColor3 = self.Theme.Panel2,
            Text = tostring(option), TextColor3 = self.Theme.Text,
            Font = Enum.Font.Gotham, TextSize = 10, AutoButtonColor = false,
            ZIndex = 31,
        }, list); opt.Activated:Connect(function() choose(option) end)
    end
    trigger.Activated:Connect(function() list.Visible = not list.Visible end)
    return {Instance = card, Get = function() return value end, Set = choose}
end

function Yumi:_AddInput(section, c)
    c = c or {}
    local card = self:_ControlCard(section, "Input", 42)
    local box = node("TextBox", "InputField", {
        Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -12),
        BackgroundColor3 = self.Theme.Panel3, Text = c.Default or "",
        PlaceholderText = c.Placeholder or c.Title or "Type here",
        PlaceholderColor3 = self.Theme.Muted, TextColor3 = self.Theme.Text,
        Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false,
    }, card); round(box, 5)
    box.FocusLost:Connect(function(enter) if c.Callback then c.Callback(box.Text, enter) end end)
    return {Instance = card, Input = box, Get = function() return box.Text end}
end

function Yumi:_AddKeybind(section, c)
    c = c or {}; local key = c.Default or Enum.KeyCode.RightShift
    local card = self:_ControlCard(section, "Keybind", 42)
    local title = makeLabel(card, c.Title or "Keybind", 12, self.Theme.Text)
    title.Position = UDim2.fromOffset(10, 0); title.Size = UDim2.new(1, -100, 1, 0)
    local bind = node("TextButton", "Key", {
        AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -8, .5, 0),
        Size = UDim2.fromOffset(82, 26), BackgroundColor3 = self.Theme.Panel3,
        Text = key.Name, TextColor3 = self.Theme.Text, Font = Enum.Font.Gotham, TextSize = 10,
    }, card); round(bind, 5)
    local listening = false
    bind.Activated:Connect(function() listening = true; bind.Text = "Press key..." end)
    local connection = UserInputService.InputBegan:Connect(function(input, processed)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            key = input.KeyCode; listening = false; bind.Text = key.Name
        elseif not processed and input.KeyCode == key and c.Callback then c.Callback() end
    end)
    table.insert(self.Connections, connection)
    return {Instance = card, Get = function() return key end}
end

function Yumi:Destroy()
    if self.Destroyed then return end
    self.Destroyed = true
    for _, connection in ipairs(self.Connections) do connection:Disconnect() end
    if self.Gui then self.Gui:Destroy() end
end

return Yumi
