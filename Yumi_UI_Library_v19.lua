--[[
    YumiUI - Roblox Luau UI Library
    Inspired by the Yumi Hub v19 prototype.
    Icons: Lucide Roblox assets indexed by https://www.icons.rest/

    Usage:
        local YumiUI = loadstring(game:HttpGet("YOUR_RAW_URL"))()
        local Window = YumiUI:CreateWindow({Title = "My Hub", Subtitle = "v1.0"})
        local Main = Window:Tab({Name = "Main"})
        local Section = Main:Section("General")
        Section:Button({Name = "Click me", Callback = function() print("clicked") end})
        Section:Toggle({Name = "Enabled", Default = false, Callback = function(v) print(v) end})

    For a Roblox ModuleScript, use: local YumiUI = require(path.To.YumiUI)
]]

local YumiUI = {}
YumiUI.__index = YumiUI
YumiUI.Window = {}
YumiUI.Tab = {}
YumiUI.Section = {}
YumiUI.Version = "1.0.0"

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local THEMES = {
    OLED = {Background=Color3.fromRGB(10,13,20), Panel=Color3.fromRGB(17,21,31), Panel2=Color3.fromRGB(21,27,39), Panel3=Color3.fromRGB(27,34,48), Stroke=Color3.fromRGB(42,52,70), Text=Color3.fromRGB(239,244,255), Muted=Color3.fromRGB(137,150,174), Accent=Color3.fromRGB(75,174,255), Good=Color3.fromRGB(91,220,153), Bad=Color3.fromRGB(255,102,112)},
    Midnight = {Background=Color3.fromRGB(13,17,30), Panel=Color3.fromRGB(22,28,46), Panel2=Color3.fromRGB(29,37,59), Panel3=Color3.fromRGB(39,49,76), Stroke=Color3.fromRGB(58,72,105), Text=Color3.fromRGB(240,244,255), Muted=Color3.fromRGB(151,164,190), Accent=Color3.fromRGB(112,145,255), Good=Color3.fromRGB(91,220,153), Bad=Color3.fromRGB(255,102,112)},
    Ocean = {Background=Color3.fromRGB(8,20,28), Panel=Color3.fromRGB(13,31,42), Panel2=Color3.fromRGB(19,42,55), Panel3=Color3.fromRGB(26,57,72), Stroke=Color3.fromRGB(39,78,94), Text=Color3.fromRGB(235,250,255), Muted=Color3.fromRGB(133,169,181), Accent=Color3.fromRGB(49,202,218), Good=Color3.fromRGB(91,220,153), Bad=Color3.fromRGB(255,102,112)},
    Violet = {Background=Color3.fromRGB(17,12,27), Panel=Color3.fromRGB(27,20,42), Panel2=Color3.fromRGB(37,28,57), Panel3=Color3.fromRGB(49,37,73), Stroke=Color3.fromRGB(73,55,102), Text=Color3.fromRGB(246,240,255), Muted=Color3.fromRGB(172,151,194), Accent=Color3.fromRGB(174,112,255), Good=Color3.fromRGB(91,220,153), Bad=Color3.fromRGB(255,102,112)},
    Light = {Background=Color3.fromRGB(239,243,249), Panel=Color3.fromRGB(255,255,255), Panel2=Color3.fromRGB(246,248,252), Panel3=Color3.fromRGB(231,236,245), Stroke=Color3.fromRGB(211,219,232), Text=Color3.fromRGB(29,38,54), Muted=Color3.fromRGB(105,117,137), Accent=Color3.fromRGB(40,126,224), Good=Color3.fromRGB(30,165,104), Bad=Color3.fromRGB(220,70,80)},
}

-- Curated Lucide IDs from icons.rest. Unknown names safely fall back to "home".
-- Add or override entries with YumiUI:SetIcon(name, assetId).
local ICONS = {
    home=109841253338329, house=109841253338329, zap=109718589733073, bolt=134172358414310,
    eye=127234874352422, settings=123222732420633, cog=123222732420633,
    palette=127369887384101, chevron=71457658246709, ["chevron-down"]=88531529614731,
    check=86817768619372, sliders=133181135528313, play=76386816441302,
    refresh=112330254035751, rotate=112330254035751, bell=84691420588185,
    info=120620848266512, ["alert-circle"]=74115333842618, ["alert-triangle"]=112102474509324,
    x=116396312853810, close=116396312853810, search=111681831848531,
    user=87167719100614, users=103880524805720, shield=119765975153029,
    lock=119765975153029, unlock=71186154315213, star=72669221096319,
    heart=88525382655929, gamepad=75024649968329, joystick=75024649968329,
    monitor=72888027377165, smartphone=91920768368168, wifi=104941258142372,
    cloud=86452290950086, download=115854711953657,
    save=105021692319787, copy=116378866141355, trash=94712995845562,
    plus=101123124881873, minus=98163850412523, menu=135438142591878,
    more=72989868902667, ["more-horizontal"]=72989868902667, ["external-link"]=108297458644964,
    activity=137527339160230, chart=121570259716677, ["bar-chart"]=121570259716677,
    calendar=126460151885084, clock=118636480109240, timer=120164083411828,
    wrench=85345725497834, hammer=73956316105509, code=75851496262862,
    terminal=75828907654568, bug=75649814233484,
    map=131325044235094, pin=84152083728286, navigation=74005663669130,
    image=114022611279795, camera=114084146151777, video=99411215690870,
    music=88988800995482, volume=127607149758269,
    folder=111140800790677, file=74111869099427, book=74111869099427,
    bookmark=137439152875860, link=86131768436965, mail=77537514051485,
    message=79709292282995, send=105689000447775, filter=83186010624431,
    sort=79052928363256, list=101699539545687, grid=89644754139307,
    toggle=129483325318573, sun=139232691165198, moon=121221641564933,
    leaf=70846801126940, flame=113055182645565, crown=92253403464658,
    trophy=113055182645565,
}

local function iconAsset(name)
    local value = ICONS[string.lower(tostring(name or "home"))] or ICONS.home
    return "rbxassetid://" .. tostring(value)
end

function YumiUI:SetIcon(name, assetId)
    assert(type(name)=="string" and type(assetId)=="number", "SetIcon expects (string, numeric Roblox asset id)")
    ICONS[string.lower(name)] = assetId
end

function YumiUI:GetIcon(name)
    return iconAsset(name)
end

local function create(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props or {}) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    create("UICorner", {CornerRadius=UDim.new(0,radius or 8)}, obj)
end
local function outline(obj, color, transparency)
    return create("UIStroke", {Color=color, Transparency=transparency or 0.25, Thickness=1}, obj)
end
local function tween(obj, duration, props)
    local t = TweenService:Create(obj, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

function YumiUI:CreateWindow(options)
    options = options or {}
    local theme = THEMES[options.Theme or "OLED"] or THEMES.OLED
    local selfWindow = setmetatable({Theme=theme, ThemeName=options.Theme or "OLED", Tabs={}, ActiveTab=nil, Destroyed=false}, {__index=YumiUI.Window})
    local gui = create("ScreenGui", {Name=options.GuiName or "YumiUI", ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Global, DisplayOrder=options.DisplayOrder or 50}, nil)
    local ok = pcall(function() gui.Parent = options.Parent or game:GetService("CoreGui") end)
    if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    selfWindow.Gui = gui

    local main = create("Frame", {Name="Main", AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.5), Size=options.Size or UDim2.new(.82,0,.78,0), BackgroundColor3=theme.Background, BorderSizePixel=0, ClipsDescendants=false}, gui)
    round(main, 12); outline(main, theme.Stroke, .08)
    create("UISizeConstraint", {MinSize=options.MinSize or Vector2.new(280,300), MaxSize=options.MaxSize or Vector2.new(1100,820)}, main)
    selfWindow.Main = main

    local top = create("Frame", {Name="TopBar", Size=UDim2.new(1,0,0,58), BackgroundColor3=theme.Panel, BorderSizePixel=0}, main)
    round(top,12)
    local cover = create("Frame", {Position=UDim2.new(0,0,1,-16), Size=UDim2.new(1,0,0,16), BackgroundColor3=theme.Panel, BorderSizePixel=0}, top)
    local logo = create("ImageLabel", {Name="Logo", BackgroundTransparency=1, Image=options.Icon and iconAsset(options.Icon) or iconAsset("zap"), ImageColor3=theme.Accent, ScaleType=Enum.ScaleType.Fit, Position=UDim2.fromOffset(17,15), Size=UDim2.fromOffset(28,28)}, top)
    local title = create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(55,0), Size=UDim2.new(.55,0,1,0), Font=Enum.Font.GothamBold, Text=options.Title or "Yumi UI", TextColor3=theme.Text, TextSize=17, TextXAlignment=Enum.TextXAlignment.Left}, top)
    local subtitle = create("TextLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-16,0,0), Size=UDim2.new(0,130,1,0), Font=Enum.Font.GothamMedium, Text=options.Subtitle or YumiUI.Version, TextColor3=theme.Muted, TextSize=10, TextXAlignment=Enum.TextXAlignment.Right}, top)

    local nav = create("ScrollingFrame", {Name="Navigation", Position=UDim2.fromOffset(14,72), Size=UDim2.new(1,-28,0,46), BackgroundColor3=theme.Panel, BorderSizePixel=0, ScrollBarThickness=2, ScrollBarImageColor3=theme.Accent, ScrollingDirection=Enum.ScrollingDirection.X, CanvasSize=UDim2.new()}, main)
    round(nav,9)
    local navLayout = create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,5), VerticalAlignment=Enum.VerticalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder}, nav)
    create("UIPadding", {PaddingLeft=UDim.new(0,6), PaddingRight=UDim.new(0,6)}, nav)
    navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() nav.CanvasSize=UDim2.fromOffset(navLayout.AbsoluteContentSize.X+12,0) end)
    selfWindow.Nav = nav

    local content = create("ScrollingFrame", {Name="Content", Position=UDim2.fromOffset(14,130), Size=UDim2.new(1,-28,1,-174), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=theme.Accent, CanvasSize=UDim2.new(), AutomaticCanvasSize=Enum.AutomaticSize.Y}, main)
    local pageLayout = create("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, content)
    create("UIPadding", {PaddingLeft=UDim.new(0,3), PaddingRight=UDim.new(0,3), PaddingBottom=UDim.new(0,12)}, content)
    selfWindow.Content = content

    local footer = create("TextLabel", {BackgroundTransparency=1, Position=UDim2.new(0,14,1,-32), Size=UDim2.new(1,-28,0,20), Font=Enum.Font.GothamMedium, Text=options.Footer or "POWERED BY YUMI UI", TextColor3=theme.Muted, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, main)

    -- Dragging is shared by mouse and touch.
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    top.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            dragging=true; dragStart=input.Position; startPos=main.Position
            input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local d=input.Position-dragStart
            main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        end
    end)

    -- Floating default toggle button.
    local floating = create("ImageButton", {Name="ToggleButton", AutoButtonColor=false, Image=options.Icon and iconAsset(options.Icon) or iconAsset("zap"), ImageColor3=theme.Text, BackgroundColor3=theme.Panel2, Size=UDim2.fromOffset(46,46), Position=UDim2.new(0,8,.5,-23), ZIndex=220}, gui)
    round(floating,10); outline(floating,theme.Stroke,.15)
    floating.Activated:Connect(function() main.Visible=not main.Visible end)
    selfWindow.ToggleButton=floating

    local holder = create("Frame", {Name="Notifications", AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-14,1,-14), Size=UDim2.fromOffset(300,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, ZIndex=300}, gui)
    create("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, VerticalAlignment=Enum.VerticalAlignment.Bottom, HorizontalAlignment=Enum.HorizontalAlignment.Right, Padding=UDim.new(0,7), SortOrder=Enum.SortOrder.LayoutOrder}, holder)
    selfWindow.NotificationHolder=holder

    return selfWindow
end

function YumiUI.Window:SetTheme(name)
    local theme = THEMES[name]
    assert(theme, "Unknown theme: "..tostring(name))
    self.Theme, self.ThemeName = theme, name
    self.Main.BackgroundColor3 = theme.Background
    self.Nav.BackgroundColor3 = theme.Panel
    for _, tab in ipairs(self.Tabs) do
        tab.Button.BackgroundColor3 = theme.Panel2
        tab:RefreshTheme()
    end
    for _, obj in ipairs(self.Main:GetDescendants()) do
        if obj:IsA("TextLabel") then
            if obj.Name=="MutedText" then obj.TextColor3=theme.Muted else obj.TextColor3=theme.Text end
        elseif obj:IsA("UIStroke") then obj.Color=theme.Stroke end
    end
end

function YumiUI.Window:Tab(options)
    options = options or {}
    local window, theme = self, self.Theme
    local name = options.Name or ("Tab "..tostring(#self.Tabs+1))
    local button = create("TextButton", {Name=name.."Tab", AutoButtonColor=false, Text="", Size=UDim2.fromOffset(options.Width or 124,36), BackgroundColor3=theme.Panel2, BackgroundTransparency=.12, BorderSizePixel=0}, self.Nav)
    round(button,7); local border=outline(button,theme.Stroke,.48)
    local icon = create("ImageLabel", {Name="TabIcon", BackgroundTransparency=1, Image=iconAsset(options.Icon or "home"), ImageColor3=theme.Muted, Size=UDim2.fromOffset(17,17), Position=UDim2.new(0,12,.5,-8.5)}, button)
    local caption = create("TextLabel", {Name="TabTitle", BackgroundTransparency=1, Position=UDim2.fromOffset(34,0), Size=UDim2.new(1,-42,1,0), Font=Enum.Font.GothamMedium, Text=name, TextColor3=theme.Muted, TextSize=12, TextXAlignment=Enum.TextXAlignment.Center}, button)
    local page = create("Frame", {Name=name.."Page", BackgroundTransparency=1, Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, Visible=false}, window.Content)
    create("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, page)
    local tab = setmetatable({Window=window, Name=name, Button=button, Icon=icon, Caption=caption, Border=border, Page=page, Sections={}}, {__index=YumiUI.Tab})
    table.insert(self.Tabs,tab)
    function tab:RefreshTheme()
        local t=self.Window.Theme
        self.Button.BackgroundColor3=(self.Window.ActiveTab==self) and t.Panel3 or t.Panel2
        self.Icon.ImageColor3=(self.Window.ActiveTab==self) and t.Accent or t.Muted
        self.Caption.TextColor3=(self.Window.ActiveTab==self) and t.Text or t.Muted
        self.Border.Color=t.Stroke
    end
    local function selectTab()
        for _, item in ipairs(window.Tabs) do item.Page.Visible=false; item.Window.ActiveTab=nil; item:RefreshTheme() end
        page.Visible=true; window.ActiveTab=tab; tab:RefreshTheme(); window.Content.CanvasPosition=Vector2.new(0,0)
    end
    button.Activated:Connect(selectTab)
    if #self.Tabs==1 or options.Selected then selectTab() end
    return tab
end

function YumiUI.Tab:Section(title)
    local theme=self.Window.Theme
    local section = create("Frame", {Name="Section", BackgroundTransparency=1, Size=UDim2.new(1,0,0,24)}, self.Page)
    create("TextLabel", {Name="SectionTitle", BackgroundTransparency=1, Size=UDim2.new(1,0,1,0), Font=Enum.Font.GothamBold, Text=string.upper(title or "SECTION"), TextColor3=theme.Muted, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left}, section)
    local object=setmetatable({Tab=self, Window=self.Window, Container=section, Title=title}, {__index=YumiUI.Section})
    table.insert(self.Sections,object)
    return object
end

function YumiUI.Section:_card(height)
    local t=self.Window.Theme
    local frame=create("Frame", {Name="Control", BackgroundColor3=t.Panel, BorderSizePixel=0, Size=UDim2.new(1,0,0,height or 58)}, self.Tab.Page)
    round(frame,8); outline(frame,t.Stroke,.4)
    return frame
end
function YumiUI.Section:_text(frame, name, desc)
    local t=self.Window.Theme
    create("TextLabel", {Name="ControlTitle", BackgroundTransparency=1, Position=UDim2.fromOffset(14,7), Size=UDim2.new(1,-100,0,21), Font=Enum.Font.GothamSemibold, Text=name or "Control", TextColor3=t.Text, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left}, frame)
    if desc and desc~="" then create("TextLabel", {Name="MutedText", BackgroundTransparency=1, Position=UDim2.fromOffset(14,29), Size=UDim2.new(1,-100,0,17), Font=Enum.Font.Gotham, Text=desc, TextColor3=t.Muted, TextSize=10, TextXAlignment=Enum.TextXAlignment.Left}, frame) end
end

function YumiUI.Section:Button(options)
    options=options or {}; local frame=self:_card(options.Description and 68 or 54); self:_text(frame,options.Name,options.Description)
    local t=self.Window.Theme
    local b=create("TextButton", {Name="Action", AutoButtonColor=false, AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-12,.5,0), Size=UDim2.fromOffset(options.ButtonWidth or 104,34), BackgroundColor3=t.Panel3, BorderSizePixel=0, Text="",}, frame)
    round(b,6); outline(b,t.Stroke,.1)
    create("ImageLabel", {BackgroundTransparency=1, Image=iconAsset(options.Icon or "play"), ImageColor3=t.Text, Size=UDim2.fromOffset(15,15), Position=UDim2.new(.5,-32,.5,-7.5)}, b)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.new(.5,-10,0,0), Size=UDim2.new(.5,34,1,0), Font=Enum.Font.GothamMedium, Text=options.ButtonText or "Run", TextColor3=t.Text, TextSize=11, TextXAlignment=Enum.TextXAlignment.Center}, b)
    b.Activated:Connect(function() if options.Callback then options.Callback() end end)
    return b
end

function YumiUI.Section:Toggle(options)
    options=options or {}; local frame=self:_card(62); self:_text(frame,options.Name,options.Description)
    local t=self.Window.Theme; local value=options.Default==true
    local b=create("TextButton", {Name="Toggle", AutoButtonColor=false, Text="", AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-13,.5,0), Size=UDim2.fromOffset(42,23), BackgroundColor3=value and t.Accent or t.Panel3, BorderSizePixel=0}, frame)
    round(b,20)
    local knob=create("Frame", {Size=UDim2.fromOffset(15,15), Position=value and UDim2.new(1,-19,.5,-7.5) or UDim2.new(0,4,.5,-7.5), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0}, b); round(knob,20)
    local function set(v, silent) value=not not v; tween(b,.15,{BackgroundColor3=value and t.Accent or t.Panel3}); tween(knob,.15,{Position=value and UDim2.new(1,-19,.5,-7.5) or UDim2.new(0,4,.5,-7.5)}); if not silent and options.Callback then options.Callback(value) end end
    b.Activated:Connect(function() set(not value) end)
    return {Get=function() return value end, Set=set, Instance=b}
end

function YumiUI.Section:Dropdown(options)
    options=options or {}; local frame=self:_card(68); self:_text(frame,options.Name,options.Description)
    local t=self.Window.Theme; local list=options.Options or {}; local selected=options.Default or list[1]
    local trigger=create("TextButton", {Name="Dropdown", AutoButtonColor=false, Text="", Position=UDim2.new(1,-154,.5,-15), Size=UDim2.fromOffset(140,30), BackgroundColor3=t.Panel2, BorderSizePixel=0}, frame)
    round(trigger,6); outline(trigger,t.Stroke,.2)
    local valueLabel=create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(9,0), Size=UDim2.new(1,-30,1,0), Font=Enum.Font.GothamMedium, Text=tostring(selected or "Select"), TextColor3=t.Text, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left}, trigger)
    create("ImageLabel", {BackgroundTransparency=1, Image=iconAsset("chevron-down"), ImageColor3=t.Muted, AnchorPoint=Vector2.new(1,.5), Position=UDim2.new(1,-8,.5,0), Size=UDim2.fromOffset(13,13)}, trigger)
    local popup
    local function close() if popup then popup:Destroy(); popup=nil end end
    trigger.Activated:Connect(function()
        if popup then close(); return end
        popup=create("Frame", {Name="DropdownOptions", Position=UDim2.fromOffset(trigger.AbsolutePosition.X,trigger.AbsolutePosition.Y+trigger.AbsoluteSize.Y+4), Size=UDim2.fromOffset(140,math.min(#list*30,180)), BackgroundColor3=t.Panel2, BorderSizePixel=0, ZIndex=250}, self.Window.Gui)
        round(popup,6); outline(popup,t.Stroke,.1)
        local scroll=create("ScrollingFrame", {BackgroundTransparency=1, Size=UDim2.fromScale(1,1), CanvasSize=UDim2.fromOffset(0,#list*30), ScrollBarThickness=3, ZIndex=251}, popup)
        create("UIListLayout", {Padding=UDim.new(0,2)}, scroll)
        for _, option in ipairs(list) do
            local item=create("TextButton", {AutoButtonColor=false, Text=tostring(option), Font=Enum.Font.Gotham, TextSize=11, TextColor3=t.Text, BackgroundColor3=t.Panel3, BorderSizePixel=0, Size=UDim2.new(1,-8,0,28), ZIndex=252}, scroll)
            item.Activated:Connect(function() selected=option; valueLabel.Text=tostring(option); close(); if options.Callback then options.Callback(selected) end end)
        end
    end)
    return {Get=function() return selected end, Set=function(v,silent) selected=v; valueLabel.Text=tostring(v); if not silent and options.Callback then options.Callback(v) end end, Instance=trigger}
end

function YumiUI.Section:Slider(options)
    options=options or {}; local frame=self:_card(78); self:_text(frame,options.Name,options.Description)
    local t=self.Window.Theme; local min,max=options.Min or 0,options.Max or 100; local value=math.clamp(options.Default or min,min,max)
    local valueLabel=create("TextLabel", {BackgroundTransparency=1, AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-13,0,8), Size=UDim2.fromOffset(54,18), Font=Enum.Font.GothamBold, Text=tostring(value), TextColor3=t.Accent, TextSize=12, TextXAlignment=Enum.TextXAlignment.Right}, frame)
    local track=create("TextButton", {Name="SliderTrack", AutoButtonColor=false, Text="", Position=UDim2.new(0,14,0,53), Size=UDim2.new(1,-28,0,7), BackgroundColor3=t.Panel3, BorderSizePixel=0}, frame); round(track,8)
    local fill=create("Frame", {Size=UDim2.new((value-min)/math.max(max-min,1),0,1,0), BackgroundColor3=t.Accent, BorderSizePixel=0}, track); round(fill,8)
    local dragging=false
    local function setFromX(x,silent) value=math.floor(min+(max-min)*math.clamp((x-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1)+.5); local a=(value-min)/math.max(max-min,1); fill.Size=UDim2.new(a,0,1,0); valueLabel.Text=tostring(value); if not silent and options.Callback then options.Callback(value) end end
    track.Activated:Connect(function(input) setFromX(UserInputService:GetMouseLocation().X) end)
    track.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; setFromX(input.Position.X) end end)
    UserInputService.InputChanged:Connect(function(input) if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then setFromX(input.Position.X) end end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
    return {Get=function() return value end, Set=function(v,silent) setFromX(track.AbsolutePosition.X+track.AbsoluteSize.X*((math.clamp(v,min,max)-min)/math.max(max-min,1)),silent) end, Instance=track}
end

function YumiUI.Section:Label(options)
    options=type(options)=="string" and {Text=options} or (options or {})
    local t=self.Window.Theme
    local label=create("TextLabel", {Name="Label", BackgroundTransparency=1, Size=UDim2.new(1,0,0,options.Height or 24), Font=options.Bold and Enum.Font.GothamBold or Enum.Font.Gotham, Text=options.Text or "Label", TextColor3=options.Color or t.Muted, TextSize=options.TextSize or 12, TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left}, self.Tab.Page)
    return label
end

function YumiUI.Window:Notify(options)
    options=type(options)=="string" and {Title="Yumi UI",Description=options} or (options or {})
    local t=self.Theme; local duration=options.Duration or 3
    local toast=create("Frame", {Name="Notification", Size=UDim2.fromOffset(290,62), BackgroundColor3=t.Panel2, BorderSizePixel=0, ZIndex=301}, self.NotificationHolder)
    round(toast,8); outline(toast,t.Stroke,.1)
    create("ImageLabel", {BackgroundTransparency=1, Image=iconAsset(options.Icon or "bell"), ImageColor3=options.Color or t.Accent, Position=UDim2.fromOffset(12,13), Size=UDim2.fromOffset(20,20), ZIndex=302}, toast)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(42,8), Size=UDim2.new(1,-52,0,20), Font=Enum.Font.GothamBold, Text=options.Title or "Yumi UI", TextColor3=t.Text, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=302}, toast)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(42,29), Size=UDim2.new(1,-52,0,25), Font=Enum.Font.Gotham, Text=options.Description or "Notification", TextColor3=t.Muted, TextSize=10, TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=302}, toast)
    task.delay(duration,function() if toast and toast.Parent then tween(toast,.18,{BackgroundTransparency=1,Position=UDim2.new(1,20,0,0)}); task.wait(.2); if toast then toast:Destroy() end end end)
    return toast
end

function YumiUI.Window:Destroy()
    self.Destroyed=true
    if self.Gui then self.Gui:Destroy() end
end

YumiUI.Themes = THEMES
YumiUI.Icons = ICONS
return YumiUI
