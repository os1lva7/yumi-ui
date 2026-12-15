local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local Yumi = { Version = "1.5.0", Options = {}, Windows = {} }
local Icons = {}
Yumi.Icons = Icons
Yumi.IconsUrl = "https://raw.githubusercontent.com/os1lva7/yumi-ui/refs/heads/main/icons.json"
Yumi.IconsCache = "YumiUI/icons.json"
Yumi.DefaultTheme = "OLED"
local resolveCache, iconWaiters = {}, {}
local ALIASES = {
    chevron = "chevron-down", sliders = "sliders-horizontal", refresh = "refresh-cw", close = "x",
    ["triangle-alert"] = "alert-triangle", ["circle-alert"] = "alert-circle", ["octagon-alert"] = "alert-octagon",
    ["circle-x"] = "xcircle", ["x-circle"] = "xcircle", ["square-x"] = "xsquare", ["x-square"] = "xsquare",
    ["octagon-x"] = "xoctagon", ["x-octagon"] = "xoctagon",
    ["circle-check"] = "check-circle", ["circle-check-big"] = "check-circle", ["square-check"] = "check-square",
    ["circle-help"] = "help-circle", ["circle-play"] = "play-circle", ["circle-pause"] = "pause-circle",
    ["circle-stop"] = "stop-circle", ["circle-plus"] = "plus-circle", ["circle-minus"] = "minus-circle",
    ["circle-arrow-up"] = "arrow-up-circle", ["circle-arrow-down"] = "arrow-down-circle",
    ["circle-arrow-left"] = "arrow-left-circle", ["circle-arrow-right"] = "arrow-right-circle",
    ["square-plus"] = "plus-square", ["square-minus"] = "minus-square", ["square-play"] = "play-square",
    ["home-icon"] = "home", house = "home", gear = "settings",
    ["loader-circle"] = "loader2", ["rotate-ccw-square"] = "rotate-ccw",
}
local function normalizeId(id)
    id = tostring(id)
    if id:find("^rbx") then return id end
    return "rbxassetid://" .. id
end
local function normalizeName(name)
    local n = tostring(name):lower()
    n = n:gsub("^lucide[%-:_]", "")
    n = n:gsub("[%s_]+", "-")
    return n
end
local function lookup(name)
    local n = normalizeName(name)
    local e = Icons[n]
    if e == nil and ALIASES[n] then e = Icons[ALIASES[n]] end
    if e == nil then e = Icons[(n:gsub("%-(%d+)$", "%1"))] end
    if e == nil then e = Icons[(n:gsub("(%a)(%d+)$", "%1-%2"))] end
    return e
end
local function resolveIconRaw(name)
    if name == nil or name == "" then return nil end
    local entry
    if type(name) == "number" then
        entry = name
    else
        local s = tostring(name)
        if s:find("^rbx") or s:find("^%d+$") then entry = s else entry = lookup(s) end
    end
    if entry == nil then return nil end
    if type(entry) == "table" then
        local id = entry.id or entry.Id or entry[1]
        if id == nil then return nil end
        local r = { Image = normalizeId(id) }
        if entry.x then
            r.Offset = Vector2.new(entry.x, entry.y or 0)
            r.Size = Vector2.new(entry.w or 48, entry.h or entry.w or 48)
        end
        return r
    end
    return { Image = normalizeId(entry) }
end
local function resolveIcon(name)
    if name == nil or name == "" then return nil end
    local key = tostring(name)
    local hit = resolveCache[key]
    if hit ~= nil then return hit or nil end
    local r = resolveIconRaw(name)
    resolveCache[key] = r or false
    return r
end
local function flushIconWaiters()
    local list = iconWaiters
    iconWaiters = {}
    for _, fn in ipairs(list) do pcall(fn) end
end
function Yumi:LoadIcons(source)
    local data = source
    if type(source) == "string" then
        local ok, decoded = pcall(function() return HttpService:JSONDecode(source) end)
        if not ok then
            warn("[YumiUI] JSON de ícones inválido: " .. tostring(decoded))
            return false
        end
        data = decoded
    end
    if type(data) ~= "table" then return false end
    if type(data.icons) == "table" then data = data.icons end
    if type(data.assetPaths) == "table" then data = data.assetPaths end
    for name, entry in pairs(data) do
        if type(name) == "string" and not name:find("[%u%s_:]") and name:sub(1, 6) ~= "lucide" then
            Icons[name] = entry
        else
            Icons[normalizeName(name)] = entry
        end
    end
    resolveCache = {}
    flushIconWaiters()
    return true
end
function Yumi:AddIcon(name, entry)
    if type(name) == "table" then
        for k, v in pairs(name) do Icons[normalizeName(k)] = v end
    else
        Icons[normalizeName(name)] = entry
    end
    resolveCache = {}
    flushIconWaiters()
end
function Yumi._iconsDone()
    Yumi.IconsReady = true
    flushIconWaiters()
end
local function httpGet(url)
    local fns = {
        function() return game:HttpGet(url) end,
        function() return game:HttpGet(url, true) end,
        function()
            local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request)
                or (syn and syn.request)
            if not req then error("sem request") end
            local r = req({ Url = url, Method = "GET" })
            return r and r.Body
        end,
    }
    for _, f in ipairs(fns) do
        local ok, raw = pcall(f)
        if ok and type(raw) == "string" and #raw > 2 then return raw end
    end
    return nil
end
local function writeIconsCache(raw)
    if typeof(writefile) ~= "function" then return end
    pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder("YumiUI") then
            makefolder("YumiUI")
        end
        writefile(Yumi.IconsCache, raw)
    end)
end
function Yumi:LoadIconsFromUrl(url, attempts)
    url = url or Yumi.IconsUrl
    local raw
    for attempt = 1, attempts or 3 do
        raw = httpGet(url)
        if raw then break end
        task.wait(0.4 * attempt)
    end
    if not raw then
        warn("[YumiUI] não consegui baixar os ícones")
        return false
    end
    if Yumi:LoadIcons(raw) then
        Yumi._iconsDone()
        writeIconsCache(raw)
        return true
    end
    if typeof(loadstring) == "function" then
        local lua = raw:gsub('"([^"\\]+)"%s*:%s*(%d+)', '["%1"]=%2')
        local fn = loadstring("return " .. lua)
        if fn then
            local ok, tbl = pcall(fn)
            if ok and type(tbl) == "table" and Yumi:LoadIcons(tbl) then
                Yumi._iconsDone()
                return true
            end
        end
    end
    return false
end
function Yumi:LoadIconsCached()
    local cached
    if typeof(isfile) == "function" and typeof(readfile) == "function" then
        local ok, data = pcall(function()
            return isfile(Yumi.IconsCache) and readfile(Yumi.IconsCache) or nil
        end)
        if ok and type(data) == "string" and #data > 2 then cached = data end
    end
    if cached and Yumi:LoadIcons(cached) then
        Yumi._iconsDone()
        task.spawn(function()
            local raw = httpGet(Yumi.IconsUrl)
            if raw and raw ~= cached then writeIconsCache(raw) end
        end)
        return true
    end
    task.spawn(function() Yumi:LoadIconsFromUrl() end)
    return false
end
function Yumi:GetIcon(name)
    local r = resolveIcon(name)
    return r and r.Image or nil
end
function Yumi:HasIcon(name) return resolveIcon(name) ~= nil end
function Yumi:SearchIcons(query, limit)
    query = normalizeName(query or "")
    local out = {}
    for name in pairs(Icons) do
        if query == "" or name:find(query, 1, true) then table.insert(out, name) end
    end
    table.sort(out)
    if limit and #out > limit then
        for i = #out, limit + 1, -1 do out[i] = nil end
    end
    return out
end
pcall(function()
    local g = typeof(getgenv) == "function" and getgenv() or _G
    if not g.YumiNoIcons then Yumi:LoadIconsCached() end
end)
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local Themes = {
    Dark = {
        bg = rgb(13, 16, 23), top = rgb(13, 16, 23), panel = rgb(17, 21, 30), panel2 = rgb(22, 27, 38),
        panel3 = rgb(30, 36, 50), stroke = rgb(38, 45, 60), text = rgb(240, 244, 252), muted = rgb(128, 139, 160),
        accent = rgb(96, 165, 250), green = rgb(74, 222, 128), red = rgb(248, 113, 113), yellow = rgb(250, 204, 21),
    },
    OLED = {
        bg = rgb(0, 0, 0), top = rgb(0, 0, 0), panel = rgb(10, 10, 12), panel2 = rgb(16, 16, 20),
        panel3 = rgb(26, 26, 32), stroke = rgb(36, 36, 44), text = rgb(245, 245, 250), muted = rgb(125, 125, 140),
        accent = rgb(96, 165, 250), green = rgb(74, 222, 128), red = rgb(248, 113, 113), yellow = rgb(250, 204, 21),
    },
    Midnight = {
        bg = rgb(10, 13, 20), top = rgb(10, 13, 20), panel = rgb(17, 21, 31), panel2 = rgb(21, 27, 39),
        panel3 = rgb(27, 34, 48), stroke = rgb(42, 52, 70), text = rgb(239, 244, 255), muted = rgb(137, 150, 174),
        accent = rgb(75, 174, 255), green = rgb(91, 220, 153), red = rgb(255, 102, 112), yellow = rgb(250, 204, 21),
    },
    Violet = {
        bg = rgb(15, 12, 24), top = rgb(15, 12, 24), panel = rgb(21, 17, 33), panel2 = rgb(27, 22, 42),
        panel3 = rgb(37, 30, 58), stroke = rgb(56, 46, 84), text = rgb(246, 240, 255), muted = rgb(157, 143, 190),
        accent = rgb(167, 139, 250), green = rgb(74, 222, 128), red = rgb(248, 113, 113), yellow = rgb(250, 204, 21),
    },
    Crimson = {
        bg = rgb(20, 11, 14), top = rgb(20, 11, 14), panel = rgb(28, 16, 20), panel2 = rgb(36, 20, 26),
        panel3 = rgb(50, 28, 36), stroke = rgb(74, 40, 50), text = rgb(255, 240, 242), muted = rgb(185, 140, 150),
        accent = rgb(244, 63, 94), green = rgb(74, 222, 128), red = rgb(248, 113, 113), yellow = rgb(250, 204, 21),
    },
    Light = {
        bg = rgb(243, 245, 249), top = rgb(243, 245, 249), panel = rgb(255, 255, 255), panel2 = rgb(248, 249, 252),
        panel3 = rgb(233, 237, 244), stroke = rgb(216, 222, 233), text = rgb(24, 29, 40), muted = rgb(104, 114, 134),
        accent = rgb(37, 99, 235), green = rgb(22, 163, 74), red = rgb(220, 38, 38), yellow = rgb(202, 138, 4),
    },
}
Yumi.Themes = Themes
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local colorTweens = {}
local COLOR_PROPS = {
    BackgroundColor3 = true, TextColor3 = true, ImageColor3 = true, Color = true,
    ScrollBarImageColor3 = true, PlaceholderColor3 = true,
}
local function tween(inst, t, props, style, dir)
    local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    local hasColor = false
    for k in pairs(props) do
        if COLOR_PROPS[k] then hasColor = true break end
    end
    if hasColor then
        local rec = { tw = tw, inst = inst, props = props }
        colorTweens[rec] = true
        tw.Completed:Connect(function() colorTweens[rec] = nil end)
    end
    tw:Play()
    return tw
end
local function flushColorTweens()
    for rec in pairs(colorTweens) do
        colorTweens[rec] = nil
        pcall(function() rec.tw:Cancel() end)
        if rec.inst and rec.inst.Parent then
            for k, v in pairs(rec.props) do
                if not COLOR_PROPS[k] then pcall(function() rec.inst[k] = v end) end
            end
        end
    end
end
local function corner(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
local function fire(cb, ...)
    if type(cb) ~= "function" then return end
    local ok, err = pcall(cb, ...)
    if not ok then warn("[YumiUI] erro em callback: " .. tostring(err)) end
end
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end
local function getGuiParent()
    local p
    if typeof(gethui) == "function" then
        local ok, r = pcall(gethui)
        if ok and r then p = r end
    end
    if not p then
        local ok, r = pcall(function() return game:GetService("CoreGui") end)
        if ok and r then p = r end
    end
    return p or LocalPlayer:WaitForChild("PlayerGui")
end
function Yumi:CreateWindow(opts)
    opts = opts or {}
    local Window = { Tabs = {}, ActiveTab = nil, _conns = {}, _binds = {}, _ids = {}, Visible = true }
    local centered = opts.CenterText ~= false
    local XA = centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    local HA = centered and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Left
    local WHITE = Color3.new(1, 1, 1)
    local T = {}
    local function loadTheme(name)
        local src = Themes[name] or Themes[Yumi.DefaultTheme] or Themes.OLED
        for k, v in pairs(src) do T[k] = v end
        Window.Theme = Themes[name] and name or (Themes[Yumi.DefaultTheme] and Yumi.DefaultTheme or "OLED")
    end
    loadTheme(opts.Theme or Yumi.DefaultTheme)
    local function bind(fn) fn(); table.insert(Window._binds, fn) end
    local function paint(inst, prop, key) bind(function() inst[prop] = T[key] end) end
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(Window._conns, c)
        return c
    end
    local function stroke(o, key, transparency, thickness)
        local s = new("UIStroke", {
            Transparency = transparency or 0, Thickness = thickness or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, o)
        paint(s, "Color", key or "stroke")
        return s
    end
    local function makeText(parent, str, size, colorKey, font, props)
        local l = new("TextLabel", {
            BackgroundTransparency = 1, BorderSizePixel = 0, Text = str or "", TextSize = size or 13,
            Font = font or Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true,
        })
        for k, v in pairs(props or {}) do l[k] = v end
        l.Parent = parent
        paint(l, "TextColor3", colorKey or "text")
        return l
    end
    local function paintWhite(inst)
        bind(function() inst.TextColor3 = Window.Theme == "Light" and T.text or WHITE end)
        return inst
    end
    local function colorize(inst, prop, colorKey)
        if typeof(colorKey) == "Color3" then
            inst[prop] = colorKey
        elseif colorKey then
            paint(inst, prop, T[colorKey] and colorKey or "accent")
        end
    end
    local function makeIcon(parent, name, size, colorKey, fallback)
        local r = resolveIcon(name)
        local inst
        if r then
            inst = new("ImageLabel", {
                BackgroundTransparency = 1, BorderSizePixel = 0, Image = r.Image,
                ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(size, size),
            })
            if r.Offset then
                inst.ImageRectOffset = r.Offset
                inst.ImageRectSize = r.Size
            end
            inst.Parent = parent
            colorize(inst, "ImageColor3", colorKey)
        else
            inst = new("TextLabel", {
                BackgroundTransparency = 1, BorderSizePixel = 0, Text = fallback or "", TextSize = size,
                Font = Enum.Font.GothamBold, Size = UDim2.fromOffset(size, size),
            })
            inst.Parent = parent
            colorize(inst, "TextColor3", colorKey)
        end
        return inst, r ~= nil
    end
    local function drawGlyph(parent, kind, size)
        local holder = new("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size),
        }, parent)
        local function bar(w, h, rot, pos)
            local f = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(w, h), Rotation = rot or 0, BorderSizePixel = 0,
            }, holder)
            corner(f, 1)
            paint(f, "BackgroundColor3", "muted")
            return f
        end
        if kind == "minus" then
            bar(size * 0.85, 1.6)
        elseif kind == "x" then
            bar(size, 1.6, 45)
            bar(size, 1.6, -45)
        elseif kind == "square" then
            local f = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(size * 0.8, size * 0.8), BackgroundTransparency = 1,
            }, holder)
            corner(f, 2)
            stroke(f, "muted", 0, 1.6)
        elseif kind == "search" then
            local c = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.42),
                Size = UDim2.fromOffset(size * 0.66, size * 0.66), BackgroundTransparency = 1,
            }, holder)
            corner(c, 99)
            stroke(c, "muted", 0, 1.6)
            bar(size * 0.4, 1.6, 45, UDim2.fromScale(0.82, 0.82))
        end
        return holder
    end
    local guiName = "YumiUI_" .. tostring(opts.Title or "Window"):gsub("%W", "")
    local guiParent = getGuiParent()
    local oldGui = guiParent:FindFirstChild(guiName)
    if oldGui then oldGui:Destroy() end
    local gui = new("ScreenGui", {
        Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100,
    })
    local okParent = pcall(function() gui.Parent = guiParent end)
    if not okParent or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    Window.Gui = gui
    local MIN_W, MIN_H, MARGIN = 280, 210, 8
    local PAD, TOP_H, NAV_Y, NAV_H, FOOT_H = 12, 44, 48, 48, 34
    local BODY_Y = NAV_Y + NAV_H + 8
    local function viewport()
        local v = gui.AbsoluteSize
        if v.X < 50 or v.Y < 50 then
            local cam = workspace.CurrentCamera
            v = cam and cam.ViewportSize or Vector2.new(1280, 720)
        end
        return v
    end
    local function clampSize(w, h)
        local vp = viewport()
        local maxW, maxH = math.max(MIN_W, vp.X - MARGIN * 2), math.max(MIN_H, vp.Y - MARGIN * 2)
        return math.clamp(w, math.min(MIN_W, maxW), maxW), math.clamp(h, math.min(MIN_H, maxH), maxH)
    end
    local function clampCenter(cx, cy, w, h)
        local vp = viewport()
        local hw, hh = w / 2, h / 2
        cx = math.clamp(cx, math.min(hw + MARGIN, vp.X / 2), math.max(vp.X - hw - MARGIN, vp.X / 2))
        cy = math.clamp(cy, math.min(hh + MARGIN, vp.Y / 2), math.max(vp.Y - hh - MARGIN, vp.Y / 2))
        return cx, cy
    end
    local WINDOW_W, WINDOW_H = 525, 385
    local startW, startH = clampSize(WINDOW_W, WINDOW_H)
    local startVp = viewport()
    local main = new("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(startVp.X / 2, startVp.Y / 2),
        Size = UDim2.fromOffset(startW, startH), BorderSizePixel = 0, ClipsDescendants = false,
    }, gui)
    corner(main, 12)
    paint(main, "BackgroundColor3", "bg")
    stroke(main, "stroke", 0.1, 1)
    local scale = new("UIScale", { Scale = 1 }, main)
    Window.Main = main
    local maximized = false
    local function setWindow(cx, cy, w, h)
        w, h = clampSize(w, h)
        cx, cy = clampCenter(cx, cy, w, h)
        main.Size = UDim2.fromOffset(w, h)
        main.Position = UDim2.fromOffset(cx, cy)
    end
    local popupLayer = new("Frame", {
        Name = "PopupLayer", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10,
    }, gui)
    local blocker = new("TextButton", {
        Name = "Blocker", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1,
    }, popupLayer)
    local notifHolder = new("Frame", {
        Name = "Notifications", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.fromOffset(math.min(310, viewport().X - 32), 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, ZIndex = 20,
    }, gui)
    new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
        VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right,
    }, notifHolder)
    local activePopup
    local function closePopup()
        if activePopup then
            local p = activePopup
            activePopup = nil
            p.close()
        end
    end
    connect(blocker.Activated, closePopup)
    connect(main:GetPropertyChangedSignal("Position"), closePopup)
    connect(main:GetPropertyChangedSignal("Size"), closePopup)
    local function makeDraggable(handle, target, onClick, afterMove)
        local dragging = false
        handle.Active = true
        connect(handle.InputBegan, function(input)
            if not isPress(input) or dragging then return end
            dragging = true
            local moved = false
            local startPos, startMouse = target.Position, input.Position
            local moveC, endC
            local function finish()
                dragging = false
                if moveC then moveC:Disconnect() end
                if endC then endC:Disconnect() end
            end
            moveC = UserInputService.InputChanged:Connect(function(changed)
                if not isMove(changed) then return end
                if changed.UserInputType == Enum.UserInputType.Touch and changed ~= input then return end
                if not handle.Parent then finish() return end
                local dx, dy = changed.Position.X - startMouse.X, changed.Position.Y - startMouse.Y
                if math.abs(dx) + math.abs(dy) > 4 then moved = true end
                if moved then
                    target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
                    if afterMove then afterMove() end
                end
            end)
            endC = UserInputService.InputEnded:Connect(function(ended)
                if isPress(ended) then
                    finish()
                    if onClick and not moved then onClick() end
                end
            end)
        end)
    end
    local top = new("Frame", { Name = "TopBar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TOP_H) }, main)
    makeDraggable(top, main, nil, function()
        if maximized then maximized = false end
        local p = main.Position
        local sz = main.AbsoluteSize / math.max(scale.Scale, 0.01)
        local cx, cy = clampCenter(p.X.Offset, p.Y.Offset, sz.X, sz.Y)
        main.Position = UDim2.fromOffset(cx, cy)
    end)
    local titleHolder = new("Frame", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -(PAD + 10 + 150 + 8), 1, 0),
        ClipsDescendants = true,
    }, top)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10),
    }, titleHolder)
    local LOGO_ID = opts.Icon or "81991038100021"
    do
        local logo = makeIcon(titleHolder, LOGO_ID, 22, nil, "")
        logo.LayoutOrder = 1
    end
    local titleLabel = makeText(titleHolder, opts.Title or "Yumi Hub", 14, "text", Enum.Font.GothamBold, {
        AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false, LayoutOrder = 2,
    })
    local subtitleLabel = makeText(titleHolder, opts.Subtitle or "", 12, "muted", Enum.Font.Gotham, {
        AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false, LayoutOrder = 3,
    })
    local controls = new("Frame", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0),
        Size = UDim2.new(0, 150, 1, 0),
    }, top)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    }, controls)
    local function controlButton(order, iconName, glyphKind, onClick)
        local b = new("TextButton", {
            AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(26, 26), LayoutOrder = order,
            BackgroundTransparency = 1, BorderSizePixel = 0,
        }, controls)
        corner(b, 7)
        paint(b, "BackgroundColor3", "panel3")
        local icon, found = makeIcon(b, iconName, 14, "muted", "")
        if found then
            icon.AnchorPoint = Vector2.new(0.5, 0.5)
            icon.Position = UDim2.fromScale(0.5, 0.5)
        else
            icon:Destroy()
            drawGlyph(b, glyphKind, 13)
        end
        connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundTransparency = 0 }) end)
        connect(b.MouseLeave, function() tween(b, 0.12, { BackgroundTransparency = 1 }) end)
        connect(b.Activated, onClick)
        return b
    end
    local sep = new("Frame", {
        Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, BackgroundTransparency = 0.45,
    }, top)
    paint(sep, "BackgroundColor3", "stroke")
    local nav = new("ScrollingFrame", {
        Name = "Navigation", Position = UDim2.fromOffset(PAD, NAV_Y), Size = UDim2.new(1, -PAD * 2, 0, NAV_H),
        BorderSizePixel = 0, ScrollBarThickness = 2, ScrollingDirection = Enum.ScrollingDirection.X,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    }, main)
    corner(nav, 10)
    paint(nav, "BackgroundColor3", "panel")
    paint(nav, "ScrollBarImageColor3", "accent")
    stroke(nav, "stroke", 0.2, 1)
    new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
    }, nav)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, nav)
    local searchBar = new("Frame", {
        Name = "SearchBar", Position = UDim2.fromOffset(PAD, BODY_Y - 2), Size = UDim2.new(1, -PAD * 2, 0, 30),
        BorderSizePixel = 0, Visible = false,
    }, main)
    corner(searchBar, 8)
    paint(searchBar, "BackgroundColor3", "panel")
    stroke(searchBar, "stroke", 0.2, 1)
    local searchBox = new("TextBox", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
        Text = "", PlaceholderText = "Search in this tab...", ClearTextOnFocus = false, TextSize = 13,
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
    }, searchBar)
    paint(searchBox, "TextColor3", "text")
    paint(searchBox, "PlaceholderColor3", "muted")
    local body = new("Frame", {
        Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, BODY_Y),
        Size = UDim2.new(1, -PAD * 2, 1, -(BODY_Y + FOOT_H)), ClipsDescendants = true,
    }, main)
    local footer = new("Frame", {
        Name = "Footer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, FOOT_H),
    }, main)
    if opts.ShowUser ~= false and LocalPlayer then
        local userRow = new("Frame", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD, 0), Size = UDim2.new(1, -(PAD + 40), 1, 0),
            ClipsDescendants = true,
        }, footer)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
        }, userRow)
        local avatar = new("ImageLabel", {
            BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), LayoutOrder = 1,
            Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48"):format(LocalPlayer.UserId),
        }, userRow)
        corner(avatar, 99)
        paintWhite(makeText(userRow, opts.UserText or LocalPlayer.DisplayName, 13, "text", Enum.Font.GothamMedium, {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false, LayoutOrder = 2,
        }))
    end
    local minimizeKey = opts.MinimizeKey or Enum.KeyCode.RightControl
    local grip = new("TextButton", {
        Name = "ResizeGrip", AutoButtonColor = false, Text = "", BackgroundTransparency = 1, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4), Size = UDim2.fromOffset(22, 22), ZIndex = 6,
    }, main)
    -- "." e ":" em labels separadas, coladas sem o espaçamento da fonte
    local gripParts = {}
    for k, char in ipairs({ ".", ":" }) do
        local part = new("TextLabel", {
            BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(k == 1 and 1 or 5, 1),
            Text = char, Font = Enum.Font.FredokaOne, TextSize = 28, ZIndex = 6,
        }, grip)
        paint(part, "TextColor3", "muted")
        table.insert(gripParts, part)
    end
    connect(grip.MouseEnter, function() for _, t in ipairs(gripParts) do tween(t, 0.12, { TextColor3 = T.text }) end end)
    connect(grip.MouseLeave, function() for _, t in ipairs(gripParts) do tween(t, 0.12, { TextColor3 = T.muted }) end end)
    do
        local resizing = false
        connect(grip.InputBegan, function(input)
            if not isPress(input) or resizing then return end
            resizing = true
            local rStart = input.Position
            local sz = main.AbsoluteSize / math.max(scale.Scale, 0.01)
            local p = main.Position
            local rW, rH = sz.X, sz.Y
            local rLeft, rTop = p.X.Offset - sz.X / 2, p.Y.Offset - sz.Y / 2
            maximized = false
            closePopup()
            local moveC, endC
            moveC = UserInputService.InputChanged:Connect(function(changed)
                if not isMove(changed) then return end
                if changed.UserInputType == Enum.UserInputType.Touch and changed ~= input then return end
                local dx, dy = changed.Position.X - rStart.X, changed.Position.Y - rStart.Y
                local w, h = clampSize(rW + dx, rH + dy)
                setWindow(rLeft + w / 2, rTop + h / 2, w, h)
            end)
            endC = UserInputService.InputEnded:Connect(function(ended)
                if isPress(ended) then
                    resizing = false
                    moveC:Disconnect()
                    endC:Disconnect()
                end
            end)
        end)
    end
    local function applyLayout()
        local w = main.AbsoluteSize.X / math.max(scale.Scale, 0.01)
        if subtitleLabel then subtitleLabel.Visible = w >= 480 end
    end
    connect(main:GetPropertyChangedSignal("AbsoluteSize"), applyLayout)
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
        local vp = viewport()
        notifHolder.Size = UDim2.fromOffset(math.min(310, vp.X - 32), 0)
        if maximized then
            main.Size = UDim2.fromOffset(vp.X - MARGIN * 2, vp.Y - MARGIN * 2)
            main.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
        else
            local p, sz = main.Position, main.Size
            setWindow(p.X.Offset, p.Y.Offset, sz.X.Offset, sz.Y.Offset)
        end
    end)
    applyLayout()
    function Window:Center()
        local vp = viewport()
        local sz = main.Size
        setWindow(vp.X / 2, vp.Y / 2, sz.X.Offset, sz.Y.Offset)
    end
    function Window:Toggle(state)
        if state == nil then state = not Window.Visible end
        Window.Visible = state
        main.Visible = state
        closePopup()
    end
    connect(UserInputService.InputBegan, function(input)
        if input.KeyCode == minimizeKey and not UserInputService:GetFocusedTextBox() then
            Window:Toggle()
        end
    end)
    function Window:SetMinimizeKey(key)
        minimizeKey = key
    end
    local floatBtn
    local function resolveFloatImage(src)
        if src == nil or src == "" then return nil end
        local r = resolveIcon(src)
        if r then return r end
        if type(src) == "string" and typeof(getcustomasset) == "function" then
            local okF, exists = pcall(function() return typeof(isfile) ~= "function" or isfile(src) end)
            if okF and exists then
                local ok, asset = pcall(getcustomasset, src)
                if ok and asset then return { Image = asset } end
            end
        end
        return nil
    end
    local function buildFloating(fbOpt)
        local oldPos
        if floatBtn then oldPos = floatBtn.Position; floatBtn:Destroy(); floatBtn = nil end
        if fbOpt == false then return end
        local cfg = type(fbOpt) == "table" and fbOpt or {}
        local size = cfg.Size or 46
        local radius = cfg.Corner or 12
        local fb = new("TextButton", {
            Name = "FloatingButton", AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(size, size),
            Position = cfg.Position or oldPos or UDim2.new(0, 10, 0.5, -size / 2), BorderSizePixel = 0, ZIndex = 15,
            ClipsDescendants = true,
        }, gui)
        corner(fb, radius)
        paint(fb, "BackgroundColor3", "panel2")
        stroke(fb, "stroke", 0.1, 1)
        floatBtn = fb
        local src = cfg.Image
        if src == nil and cfg.Text == nil then src = LOGO_ID end
        local r = resolveFloatImage(src)
        if r then
            local img = new("ImageLabel", {
                Name = "Image", BackgroundTransparency = 1, BorderSizePixel = 0, Image = r.Image,
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 1,
            }, fb)
            if r.Offset then
                img.ImageRectOffset = r.Offset
                img.ImageRectSize = r.Size
            end
            corner(img, radius)
        end
        local text = cfg.Text
        if text == nil and not r then text = tostring(opts.Title or "Y"):sub(1, 1):upper() end
        if text ~= nil and text ~= "" then
            local lbl = new("TextLabel", {
                Name = "Label", BackgroundTransparency = 1, BorderSizePixel = 0, Text = tostring(text),
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, ZIndex = 2,
                TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
                TextWrapped = true,
            }, fb)
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
                PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
            }, lbl)
            if cfg.TextSize then
                lbl.TextSize = cfg.TextSize
            else
                lbl.TextScaled = true
                lbl.MaxTextSize = 100
            end
            if cfg.TextColor then
                lbl.TextColor3 = cfg.TextColor
            elseif r then
                lbl.TextColor3 = Color3.new(1, 1, 1)
                lbl.TextStrokeTransparency = 0.35
                lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
            else
                paint(lbl, "TextColor3", "accent")
            end
        end
        makeDraggable(fb, fb, function() Window:Toggle() end)
    end
    local fbOpt = opts.FloatingButton
    if fbOpt ~= false and (fbOpt or UserInputService.TouchEnabled) then
        buildFloating(fbOpt)
    end
    function Window:SetFloatingButton(cfg)
        if cfg == nil then cfg = true end
        buildFloating(cfg)
    end
    function Window:SetTheme(name)
        if not Themes[name] then return end
        flushColorTweens()
        loadTheme(name)
        for _, fn in ipairs(Window._binds) do pcall(fn) end
    end
    function Window:SetTitle(t) titleLabel.Text = t end
    function Window:SetSubtitle(t) subtitleLabel.Text = t end
    local notifCount = 0
    function Window:Notify(n)
        n = n or {}
        local kind = n.Type or "info"
        local colorKey = ({ info = "accent", success = "green", warning = "yellow", error = "red" })[kind] or "accent"
        local iconName = ({ info = "info", success = "check", warning = "triangle-alert", error = "circle-x" })[kind]
        local duration = n.Duration or 4
        notifCount += 1
        local wrapper = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = notifCount,
        }, notifHolder)
        local hidden = notifHolder.AbsoluteSize.X + 40
        local toast = new("Frame", {
            Position = UDim2.fromOffset(hidden, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BorderSizePixel = 0, ClipsDescendants = true,
        }, wrapper)
        corner(toast, 14)
        paint(toast, "BackgroundColor3", "panel2")
        stroke(toast, "stroke", 0.05, 1)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
            PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
        }, toast)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10),
        }, toast)
        local row = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        }, toast)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10),
        }, row)
        local icon, found = makeIcon(row, iconName, 18, colorKey, "")
        icon.LayoutOrder = 1
        if not found then
            icon.Size = UDim2.fromOffset(18, 18)
            icon.Text = "●"
            icon.TextSize = 12
        end
        local stack = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, -28, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        }, row)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, stack)
        makeText(stack, n.Title or "Notification", 13, "text", Enum.Font.GothamSemibold, {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        })
        if n.Content and n.Content ~= "" then
            makeText(stack, n.Content, 12, "muted", Enum.Font.Gotham, {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
            })
        end
        local track = new("Frame", {
            Size = UDim2.new(1, 0, 0, 5), BorderSizePixel = 0, LayoutOrder = 2,
        }, toast)
        corner(track, 99)
        paint(track, "BackgroundColor3", "panel3")
        local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, track)
        corner(bar, 99)
        paint(bar, "BackgroundColor3", colorKey)
        tween(toast, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quart)
        tween(bar, duration, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
        task.delay(duration, function()
            if not toast.Parent then return end
            local out = tween(toast, 0.22, { Position = UDim2.fromOffset(hidden, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            out.Completed:Connect(function() wrapper:Destroy() end)
        end)
    end
    local Tab = {}
    Tab.__index = Tab
    local function nextOrder(self)
        self._order = (self._order or 0) + 1
        return self._order
    end
    local function register(self, frame, searchText)
        table.insert(self.Root.Elements, { Frame = frame, Text = tostring(searchText or ""):lower() })
    end
    local LEFT = Enum.TextXAlignment.Left
    local ICON_GAP = 10
    local function put(self, inst)
        local root = self.Root
        local q = root._queue
        if not q then
            q = {}
            root._queue = q
            task.defer(function()
                root._queue = nil
                for _, it in ipairs(q) do
                    pcall(function() it[1].Parent = it[2] end)
                end
            end)
        end
        q[#q + 1] = { inst, self.Container }
    end
    local function makeCard(self, minH)
        local card = new("Frame", {
            Name = "Card", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BorderSizePixel = 0, LayoutOrder = nextOrder(self),
        })
        corner(card, 10)
        paint(card, "BackgroundColor3", "panel")
        stroke(card, "stroke", 0.35, 1)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 15), PaddingRight = UDim.new(0, 15),
            PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
        }, card)
        new("UISizeConstraint", { MinSize = Vector2.new(0, minH or 58) }, card)
        put(self, card)
        return card
    end
    local function makeStack(parent, title, desc, width, align)
        align = align or XA
        local stack = new("Frame", {
            BackgroundTransparency = 1, Size = width or UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        }, parent)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, stack)
        local t = makeText(stack, title or "", 14, "text", Enum.Font.GothamBold, {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, TextXAlignment = align,
        })
        local d
        if desc and desc ~= "" then
            d = makeText(stack, desc, 12, "muted", Enum.Font.GothamMedium, {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, TextXAlignment = align,
            })
        end
        return stack, t, d
    end
    -- Slot de ícone: aceita nome Lucide, id numérico ou "rbxassetid://". Se os ícones
    -- ainda estiverem baixando, o ícone aparece sozinho assim que ficarem prontos.
    local function makeIconSlot(parent, size, order, defColor, onShow)
        local slot = new("Frame", {
            Name = "IconSlot", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size),
            LayoutOrder = order or 1, Visible = false,
        }, parent)
        local current, inst, color
        local function setIcon(name, newColor)
            if newColor ~= nil then color = newColor end
            current = name
            if inst then inst:Destroy(); inst = nil end
            slot.Visible = false
            if onShow then onShow(false) end
            if name == nil or name == "" then return end
            local function try()
                if current ~= name then return end
                if not resolveIcon(name) then
                    if not Yumi.IconsReady then table.insert(iconWaiters, try) end
                    return
                end
                if inst then inst:Destroy() end
                inst = makeIcon(slot, name, size, color or defColor or "accent", "")
                inst.AnchorPoint = Vector2.new(0.5, 0.5)
                inst.Position = UDim2.fromScale(0.5, 0.5)
                slot.Visible = true
                if onShow then onShow(true) end
            end
            try()
        end
        return slot, setIcon
    end
    -- Lado esquerdo de uma linha: [ícone] + título/descrição, alinhado à esquerda.
    local function makeLeft(parent, o, width)
        local size = o.IconSize or 20
        local left = new("Frame", {
            Name = "Left", BackgroundTransparency = 1, Size = width, AutomaticSize = Enum.AutomaticSize.Y,
        }, parent)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, ICON_GAP),
        }, left)
        local stack, titleLabel, descLabel
        local _, setIcon = makeIconSlot(left, size, 1, "accent", function(shown)
            if stack then stack.Size = UDim2.new(1, shown and -(size + ICON_GAP) or 0, 0, 0) end
        end)
        stack, titleLabel, descLabel = makeStack(left, o.Title, o.Description, UDim2.new(1, 0, 0, 0), LEFT)
        stack.LayoutOrder = 2
        setIcon(o.Icon, o.IconColor)
        return left, titleLabel, descLabel, setIcon
    end
    local function makeRow(self, o, rightWidth, rightHeight)
        local card = makeCard(self)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center,
        }, card)
        local row = new("Frame", {
            Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        }, card)
        local right
        if rightWidth then
            right = new("Frame", {
                BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(rightWidth, rightHeight or 30),
            }, row)
        end
        local _, titleLabel, descLabel, setIcon = makeLeft(row, o,
            UDim2.new(1, rightWidth and -(rightWidth + 14) or 0, 0, 0))
        register(self, card, (o.Title or "") .. " " .. (o.Description or ""))
        return card, right, titleLabel, descLabel, setIcon
    end
    local function saveOption(id, obj)
        if type(id) == "string" and id ~= "" then
            Yumi.Options[id] = obj
            table.insert(Window._ids, id)
        end
    end
    local function runChanged(obj, ...)
        for _, cb in ipairs(obj._callbacks) do fire(cb, ...) end
    end
    function Tab:AddHeader(o)
        o = o or {}
        local holder = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = nextOrder(self),
        })
        put(self, holder)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, holder)
        new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, holder)
        local title = makeText(holder, "", 24, "text", Enum.Font.GothamBold, {
            Size = UDim2.new(1, 0, 0, 30), RichText = true, TextWrapped = false, LayoutOrder = 1, TextXAlignment = XA,
        })
        local function renderTitle()
            local t = o.Title or ""
            if o.Highlight then
                t = t .. ('<font color="#%s">%s</font>'):format(T.accent:ToHex(), o.Highlight)
            end
            title.Text = t
        end
        bind(renderTitle)
        if o.Subtitle then
            makeText(holder, o.Subtitle, 12, "muted", Enum.Font.Gotham, {
                Size = UDim2.new(1, 0, 0, 18), TextWrapped = false, LayoutOrder = 2, TextXAlignment = XA,
            })
        end
        return { Frame = holder, SetHighlight = function(_, h) o.Highlight = h; renderTitle() end }
    end
    function Tab:AddSection(text)
        local l = makeText(nil, tostring(text):upper(), 11, "muted", Enum.Font.GothamBold, {
            Size = UDim2.new(1, 0, 0, 20), TextWrapped = false, LayoutOrder = nextOrder(self), TextXAlignment = XA,
        })
        put(self, l)
        return l
    end
    function Tab:AddParagraph(o)
        local card = makeCard(self)
        local _, title, desc = makeStack(card, o.Title, o.Content or o.Description)
        title.TextSize = 17
        paintWhite(title)
        if desc then
            desc.TextSize = 14
            paintWhite(desc)
        end
        register(self, card, (o.Title or "") .. " " .. (o.Content or o.Description or ""))
        return card
    end
    local function buildStatus(self, o)
        local card = new("Frame", {
            Name = "StatusCard", Size = UDim2.new(1, 0, 0, o.Height or 72), BorderSizePixel = 0,
            LayoutOrder = nextOrder(self),
        })
        put(self, card)
        corner(card, 10)
        paint(card, "BackgroundColor3", "panel")
        stroke(card, "stroke", 0.35, 1)
        new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, card)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder,
            HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 4),
        }, card)
        local header = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1 }, card)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 8),
        }, header)
        local dot
        local function resolveColor(c)
            if typeof(c) == "Color3" then return c end
            return T[c or "green"] or T.green
        end
        local dotColor = o.DotColor or "green"
        local _, setIcon = makeIconSlot(header, o.IconSize or 18, 1, "accent")
        if o.Icon then
            setIcon(o.Icon, o.IconColor)
        elseif o.Dot then
            dot = new("Frame", { Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0, LayoutOrder = 1 }, header)
            corner(dot, 99)
            bind(function() dot.BackgroundColor3 = resolveColor(dotColor) end)
        end
        local titleLabel = makeText(header, o.Title or "", 12, "muted", Enum.Font.GothamMedium, {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), TextWrapped = false, LayoutOrder = 2,
        })
        local valueLabel = paintWhite(makeText(card, tostring(o.Value or "-"), o.ValueSize or 18, "text", Enum.Font.GothamBold, {
            Size = UDim2.new(1, 0, 0, (o.ValueSize or 18) + 6), TextWrapped = false, LayoutOrder = 2,
            TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = LEFT,
        }))
        register(self, card, (o.Title or ""))
        local obj = { Frame = card }
        function obj:SetValue(v, color)
            valueLabel.Text = tostring(v)
            if color then
                valueLabel.TextColor3 = resolveColor(color)
            end
        end
        function obj:SetTitle(t) titleLabel.Text = t end
        function obj:SetIcon(name, color) setIcon(name, color) end
        function obj:SetDot(c)
            dotColor = c
            if dot then dot.BackgroundColor3 = resolveColor(c) end
        end
        return obj
    end
    function Tab:AddStatus(o)
        return buildStatus(self, o or {})
    end
    function Tab:AddGrid(columns, cellHeight)
        columns = columns or 2
        cellHeight = cellHeight or 74
        local gap = 10
        local holder = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, cellHeight), LayoutOrder = nextOrder(self),
        }, self.Container)
        local layout = new("UIGridLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder, CellPadding = UDim2.fromOffset(gap, gap),
        }, holder)
        local function fit()
            local w = holder.AbsoluteSize.X
            local cols = w < 380 and math.max(1, math.floor(columns / 2)) or columns
            layout.CellSize = UDim2.new(1 / cols, -(gap * (cols - 1)) / cols, 0, cellHeight)
        end
        connect(holder:GetPropertyChangedSignal("AbsoluteSize"), fit)
        connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            holder.Size = UDim2.new(1, 0, 0, layout.AbsoluteContentSize.Y)
        end)
        fit()
        return setmetatable({ Window = Window, Root = self.Root, Container = holder, _order = 0, IsGrid = true }, Tab)
    end
    function Tab:AddButton(o)
        o = o or {}
        local obj = { Type = "Button" }
        local function press(btn)
            tween(btn, 0.08, { BackgroundColor3 = T.accent:Lerp(T.panel3, 0.6) })
            task.delay(0.1, function()
                if btn.Parent then tween(btn, 0.15, { BackgroundColor3 = T.panel3 }) end
            end)
        end
        if o.Full then
            local btn = new("TextButton", {
                Name = "FullButton", AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 42),
                BorderSizePixel = 0, LayoutOrder = nextOrder(self),
            })
            put(self, btn)
            corner(btn, 9)
            paint(btn, "BackgroundColor3", "panel3")
            stroke(btn, "stroke", 0.1, 1.25)
            local content = new("Frame", {
                BackgroundTransparency = 1, Position = UDim2.fromOffset(15, 0), Size = UDim2.new(1, -30, 1, 0),
            }, btn)
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, ICON_GAP),
            }, content)
            local _, setIcon = makeIconSlot(content, o.IconSize or 18, 1, "accent")
            setIcon(o.Icon, o.IconColor)
            local cap = makeText(content, o.Title or "Button", 13, "text", Enum.Font.GothamBold, {
                AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false,
                TextXAlignment = LEFT, LayoutOrder = 2,
            })
            connect(btn.MouseEnter, function() tween(btn, 0.12, { BackgroundColor3 = T.panel3:Lerp(T.accent, 0.14) }) end)
            connect(btn.MouseLeave, function() tween(btn, 0.12, { BackgroundColor3 = T.panel3 }) end)
            connect(btn.Activated, function() press(btn); fire(o.Callback) end)
            register(self, btn, o.Title)
            obj.Frame, obj.Button = btn, btn
            function obj:SetTitle(t) cap.Text = t end
            function obj:SetIcon(name, color) setIcon(name, color) end
            function obj:Fire() fire(o.Callback) end
            return obj
        end
        local hasText = o.ButtonText ~= nil
        local card, right, titleLabel, descLabel, setIcon = makeRow(self, o, o.Width or (hasText and 112 or 36), hasText and 34 or 30)
        function obj:SetIcon(name, color) setIcon(name, color) end
        local btn = new("TextButton", {
            AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
        }, right)
        corner(btn, 7)
        paint(btn, "BackgroundColor3", "panel3")
        stroke(btn, "stroke", 0.1, 1.25)
        local content = new("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, -12, 1, 0),
        }, btn)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 7),
        }, content)
        local cap
        if hasText then
            if o.ButtonIcon then
                local ic, found = makeIcon(content, o.ButtonIcon, 15, "text", "")
                ic.LayoutOrder = 1
                if not found then ic:Destroy() end
            end
            cap = makeText(content, o.ButtonText, 13, "text", Enum.Font.GothamBold, {
                AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false,
                TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2,
            })
        else
            local ic = makeIcon(content, o.ButtonIcon or "play", 16, "accent", "▶")
            ic.LayoutOrder = 1
        end
        connect(btn.MouseEnter, function() tween(btn, 0.12, { BackgroundColor3 = T.panel3:Lerp(T.accent, 0.14) }) end)
        connect(btn.MouseLeave, function() tween(btn, 0.12, { BackgroundColor3 = T.panel3 }) end)
        connect(btn.Activated, function() press(btn); fire(o.Callback) end)
        obj.Frame, obj.Button = card, btn
        function obj:SetTitle(t) titleLabel.Text = t end
        function obj:SetDescription(t) if descLabel then descLabel.Text = t end end
        function obj:SetButtonText(t) if cap then cap.Text = t end end
        function obj:Fire() fire(o.Callback) end
        return obj
    end
    function Tab:AddToggle(id, o)
        o = o or {}
        local obj = { Type = "Toggle", Value = o.Default == true, _callbacks = {} }
        if o.Callback then table.insert(obj._callbacks, o.Callback) end
        local card, right, _, _, setIcon = makeRow(self, o, 44, 24)
        function obj:SetIcon(name, color) setIcon(name, color) end
        local track = new("TextButton", {
            Name = "Toggle", AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(44, 24), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
        }, right)
        corner(track, 99)
        local trackStroke = stroke(track, "stroke", 0, 1)
        local knob = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0,
        }, track)
        corner(knob, 99)
        local function render(animate)
            local on = obj.Value
            local goals = {
                { track, { BackgroundColor3 = on and T.accent or T.panel3 } },
                { trackStroke, { Color = on and T.accent or T.stroke } },
                { knob, {
                    Position = on and UDim2.new(1, -20, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
                    BackgroundColor3 = on and Color3.new(1, 1, 1) or T.muted,
                } },
            }
            for _, g in ipairs(goals) do
                if animate then
                    tween(g[1], 0.16, g[2])
                else
                    for k, v in pairs(g[2]) do g[1][k] = v end
                end
            end
        end
        bind(function() render(false) end)
        function obj:SetValue(v, silent)
            v = v == true
            if self.Value == v then return end
            self.Value = v
            render(true)
            if not silent then runChanged(self, v) end
        end
        function obj:OnChanged(cb) table.insert(self._callbacks, cb) end
        function obj:Toggle() self:SetValue(not self.Value) end
        function obj:Destroy() card:Destroy() end
        obj.Frame = card
        connect(track.Activated, function() obj:SetValue(not obj.Value) end)
        saveOption(id, obj)
        return obj
    end
    function Tab:AddDropdown(id, o)
        o = o or {}
        local values = o.Values or {}
        local multi = o.Multi == true
        local obj = { Type = "Dropdown", Multi = multi, Values = values, _callbacks = {} }
        if o.Callback then table.insert(obj._callbacks, o.Callback) end
        local ITEM_H, GAP, PAD, SEARCH_H, MAX_H = 32, 2, 6, 38, 250
        local searchable = o.Searchable
        if searchable == nil then searchable = #values > 7 end
        local card, right, _, _, setIcon = makeRow(self, o, o.Width or 190, 32)
        function obj:SetIcon(name, color) setIcon(name, color) end
        local trigger = new("TextButton", {
            Name = "DropdownTrigger", AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
        }, right)
        corner(trigger, 7)
        paint(trigger, "BackgroundColor3", "panel2")
        stroke(trigger, "stroke", 0.1, 1)
        local valueLabel = makeText(trigger, "", 12, "text", Enum.Font.GothamBold, {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -40, 1, 0), TextWrapped = false,
            TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = LEFT,
        })
        local arrow, setArrow, fbArrow
        arrow, setArrow = makeIconSlot(trigger, 14, 1, "muted", function(shown)
            arrow.Visible = true
            if fbArrow then fbArrow.Visible = not shown end
        end)
        arrow.AnchorPoint = Vector2.new(0.5, 0.5)
        arrow.Position = UDim2.new(1, -18, 0.5, 0)
        fbArrow = makeText(arrow, "v", 13, "muted", Enum.Font.GothamBold, {
            Size = UDim2.fromScale(1, 1), TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center,
        })
        arrow.Visible = true
        setArrow("chevron-down", "muted")
        local popup, scroller, searchBoxDD
        local topOffset = searchable and SEARCH_H or 0
        local selected = {}
        local entries = {}
        local isOpen = false
        local built = false
        local rebuild, place
        local function build()
            if built then return end
            built = true
            popup = new("Frame", {
                Name = "DropdownPopup", Visible = false, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2,
            }, popupLayer)
            corner(popup, 9)
            paint(popup, "BackgroundColor3", "panel2")
            stroke(popup, "stroke", 0.05, 1)
            if searchable then
                local sb = new("Frame", {
                    Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 28), BorderSizePixel = 0,
                }, popup)
                corner(sb, 6)
                paint(sb, "BackgroundColor3", "panel3")
                searchBoxDD = new("TextBox", {
                    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
                    Text = "", PlaceholderText = "Search...", ClearTextOnFocus = false, TextSize = 12,
                    Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
                }, sb)
                paint(searchBoxDD, "TextColor3", "text")
                paint(searchBoxDD, "PlaceholderColor3", "muted")
            end
            scroller = new("ScrollingFrame", {
                BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromOffset(0, topOffset), Size = UDim2.new(1, 0, 1, -topOffset),
            }, popup)
            paint(scroller, "ScrollBarImageColor3", "accent")
            new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) }, scroller)
            new("UIPadding", {
                PaddingTop = UDim.new(0, PAD), PaddingBottom = UDim.new(0, PAD),
                PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD),
            }, scroller)
            if searchBoxDD then
                connect(searchBoxDD:GetPropertyChangedSignal("Text"), function()
                    local q = searchBoxDD.Text:lower()
                    for _, e in ipairs(entries) do
                        e.Button.Visible = q == "" or tostring(e.Value):lower():find(q, 1, true) ~= nil
                    end
                    if isOpen then
                        local _, width, h = place()
                        tween(popup, 0.12, { Size = UDim2.fromOffset(width, h) })
                    end
                end)
            end
            rebuild()
        end
        local function refreshText()
            if multi then
                local out = {}
                for _, v in ipairs(values) do
                    if selected[v] then table.insert(out, tostring(v)) end
                end
                obj.Value = out
                valueLabel.Text = #out > 0 and table.concat(out, ", ") or (o.Placeholder or "None")
            else
                valueLabel.Text = obj.Value ~= nil and tostring(obj.Value) or (o.Placeholder or "Select...")
            end
        end
        local function paintEntry(e, animate)
            local on = selected[e.Value] == true
            e.Button.BackgroundColor3 = T.panel3
            e.Bar.BackgroundColor3 = T.accent
            local goals = { BackgroundTransparency = on and 0 or 1 }
            local barGoal = { Size = UDim2.fromOffset(3, on and 16 or 0) }
            if animate then
                tween(e.Button, 0.12, goals)
                tween(e.Bar, 0.15, barGoal)
            else
                for k, v in pairs(goals) do e.Button[k] = v end
                for k, v in pairs(barGoal) do e.Bar[k] = v end
            end
            if e.Check then e.Check.Visible = on end
        end
        local function paintAll(animate)
            for _, e in ipairs(entries) do paintEntry(e, animate) end
        end
        bind(function() paintAll(false) end)
        local function visibleCount()
            local n = 0
            for _, e in ipairs(entries) do
                if e.Button.Visible then n += 1 end
            end
            return n
        end
        local function targetHeight()
            local n = visibleCount()
            local content = n * ITEM_H + math.max(0, n - 1) * GAP + PAD * 2
            return math.min(topOffset + math.max(content, 40), MAX_H)
        end
        local function commit(v)
            if multi then
                selected[v] = (not selected[v]) or nil
            else
                selected = { [v] = true }
                obj.Value = v
            end
            refreshText()
            paintAll(true)
            runChanged(obj, obj.Value)
            if not multi then obj.Close() end
        end
        rebuild = function()
            if not built then return end
            for _, e in ipairs(entries) do e.Button:Destroy() end
            entries = {}
            for i, v in ipairs(values) do
                local btn = new("TextButton", {
                    AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, ITEM_H), BorderSizePixel = 0,
                    LayoutOrder = i,
                }, scroller)
                corner(btn, 6)
                local bar = new("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(3, 0), BorderSizePixel = 0,
                }, btn)
                corner(bar, 2)
                makeText(btn, tostring(v), 13, "text", Enum.Font.GothamBold, {
                    Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -44, 1, 0), TextWrapped = false,
                    TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = LEFT,
                })
                local check
                if multi then
                    check = makeIcon(btn, "check", 14, "accent", "✓")
                    check.AnchorPoint = Vector2.new(1, 0.5)
                    check.Position = UDim2.new(1, -10, 0.5, 0)
                end
                local e = { Value = v, Button = btn, Bar = bar, Check = check }
                table.insert(entries, e)
                connect(btn.MouseEnter, function()
                    if not selected[v] then btn.BackgroundColor3 = T.panel3; tween(btn, 0.1, { BackgroundTransparency = 0.6 }) end
                end)
                connect(btn.MouseLeave, function()
                    if not selected[v] then tween(btn, 0.1, { BackgroundTransparency = 1 }) end
                end)
                connect(btn.Activated, function() commit(v) end)
            end
            paintAll(false)
        end
        place = function()
            local abs, sz = trigger.AbsolutePosition, trigger.AbsoluteSize
            local layerPos, viewport = popupLayer.AbsolutePosition, popupLayer.AbsoluteSize
            local width = math.max(sz.X, 170)
            local h = targetHeight()
            local x = math.clamp(abs.X - layerPos.X + sz.X - width, 8, math.max(8, viewport.X - width - 8))
            local y = abs.Y - layerPos.Y + sz.Y + 6
            if y + h > viewport.Y - 8 then y = abs.Y - layerPos.Y - h - 6 end
            y = math.max(8, y)
            return Vector2.new(x, y), width, h
        end
        function obj.Open()
            if isOpen then return end
            closePopup()
            build()
            isOpen = true
            local pos, width, h = place()
            popup.Position = UDim2.fromOffset(pos.X, pos.Y)
            popup.Size = UDim2.fromOffset(width, 0)
            popup.Visible = true
            blocker.Visible = true
            tween(popup, 0.2, { Size = UDim2.fromOffset(width, h) }, Enum.EasingStyle.Quart)
            tween(arrow, 0.2, { Rotation = 180 })
            activePopup = { close = obj.Close }
        end
        function obj.Close()
            if not isOpen then return end
            isOpen = false
            if activePopup and activePopup.close == obj.Close then activePopup = nil end
            blocker.Visible = false
            tween(arrow, 0.2, { Rotation = 0 })
            tween(popup, 0.14, { Size = UDim2.fromOffset(popup.Size.X.Offset, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.15, function()
                if not isOpen and popup.Parent then popup.Visible = false end
            end)
            if searchBoxDD then searchBoxDD.Text = "" end
        end
        function obj:SetValue(v, silent)
            if multi then
                selected = {}
                if type(v) == "table" then
                    for _, item in ipairs(v) do selected[item] = true end
                end
            else
                selected = {}
                if v ~= nil then selected[v] = true end
                obj.Value = v
            end
            refreshText()
            paintAll(true)
            if not silent then runChanged(self, self.Value) end
        end
        function obj:SetValues(newValues, keep)
            values = newValues or {}
            self.Values = values
            if keep then
                for k in pairs(selected) do
                    if not table.find(values, k) then selected[k] = nil end
                end
            else
                selected = {}
                obj.Value = multi and {} or nil
            end
            rebuild()
            refreshText()
        end
        function obj:OnChanged(cb) table.insert(self._callbacks, cb) end
        function obj:Destroy() obj.Close(); if popup then popup:Destroy() end; card:Destroy() end
        obj.Frame = card
        if multi then
            obj.Value = {}
            if type(o.Default) == "table" then
                for _, v in ipairs(o.Default) do selected[v] = true end
            end
        elseif o.Default ~= nil then
            selected[o.Default] = true
            obj.Value = o.Default
        end
        refreshText()
        paintAll(false)
        connect(trigger.Activated, function()
            if isOpen then obj.Close() else obj.Open() end
        end)
        saveOption(id, obj)
        return obj
    end
    function Tab:AddSlider(id, o)
        o = o or {}
        local min, max = o.Min or 0, o.Max or 100
        local rounding = o.Rounding or 0
        local obj = { Type = "Slider", _callbacks = {} }
        if o.Callback then table.insert(obj._callbacks, o.Callback) end
        local card = makeCard(self, 70)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, card)
        local head = new("Frame", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1,
        }, card)
        local valueLabel = makeText(head, "", 13, "accent", Enum.Font.GothamBold, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(80, 20),
            TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false,
        })
        local _, _, _, setIcon = makeLeft(head, o, UDim2.new(1, -90, 0, 0))
        function obj:SetIcon(name, color) setIcon(name, color) end
        register(self, card, (o.Title or "") .. " " .. (o.Description or ""))
        local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2 }, card)
        local track = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0,
        }, holder)
        corner(track, 99)
        paint(track, "BackgroundColor3", "panel3")
        local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
        corner(fill, 99)
        paint(fill, "BackgroundColor3", "accent")
        local knob = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(14, 14), BorderSizePixel = 0,
        }, track)
        corner(knob, 99)
        paint(knob, "BackgroundColor3", "text")
        stroke(knob, "accent", 0, 2)
        local value = math.clamp(o.Default or min, min, max)
        local function setVisual()
            local a = (value - min) / math.max(max - min, 1e-9)
            fill.Size = UDim2.fromScale(a, 1)
            knob.Position = UDim2.new(a, 0, 0.5, 0)
            valueLabel.Text = tostring(value) .. (o.Suffix or "")
        end
        obj.Value = value
        setVisual()
        local function setValue(v, silent)
            local m = 10 ^ rounding
            v = math.clamp(math.floor(v * m + 0.5) / m, min, max)
            if v == value then return end
            value = v
            obj.Value = v
            setVisual()
            if not silent then runChanged(obj, v) end
        end
        local function fromX(x)
            local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            setValue(min + (max - min) * a)
        end
        local sliding = false
        connect(holder.InputBegan, function(input)
            if not isPress(input) or sliding then return end
            sliding = true
            closePopup()
            fromX(input.Position.X)
            local moveC, endC
            moveC = UserInputService.InputChanged:Connect(function(changed)
                if isMove(changed) then fromX(changed.Position.X) end
            end)
            endC = UserInputService.InputEnded:Connect(function(ended)
                if isPress(ended) then
                    sliding = false
                    moveC:Disconnect()
                    endC:Disconnect()
                end
            end)
        end)
        function obj:SetValue(v, silent) setValue(v, silent) end
        function obj:OnChanged(cb) table.insert(self._callbacks, cb) end
        function obj:Destroy() card:Destroy() end
        obj.Frame = card
        saveOption(id, obj)
        return obj
    end
    function Tab:AddInput(id, o)
        o = o or {}
        local obj = { Type = "Input", Value = o.Default or "", _callbacks = {} }
        if o.Callback then table.insert(obj._callbacks, o.Callback) end
        local card, right, _, _, setIcon = makeRow(self, o, o.Width or 190, 32)
        function obj:SetIcon(name, color) setIcon(name, color) end
        local frame = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, right)
        corner(frame, 7)
        paint(frame, "BackgroundColor3", "panel2")
        local frameStroke = stroke(frame, "stroke", 0.1, 1)
        local box = new("TextBox", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0),
            Text = obj.Value, PlaceholderText = o.Placeholder or "", ClearTextOnFocus = false, TextSize = 12,
            Font = Enum.Font.GothamBold, TextXAlignment = LEFT,
        }, frame)
        paint(box, "TextColor3", "text")
        paint(box, "PlaceholderColor3", "muted")
        connect(box.Focused, function() tween(frameStroke, 0.12, { Color = T.accent }) end)
        connect(box.FocusLost, function()
            tween(frameStroke, 0.12, { Color = T.stroke })
            local v = box.Text
            if o.Numeric then
                local n = tonumber(v)
                if not n then box.Text = tostring(obj.Value); return end
                v = n
            end
            obj.Value = v
            runChanged(obj, v)
        end)
        function obj:SetValue(v, silent)
            self.Value = v
            box.Text = tostring(v)
            if not silent then runChanged(self, v) end
        end
        function obj:OnChanged(cb) table.insert(self._callbacks, cb) end
        function obj:Destroy() card:Destroy() end
        obj.Frame = card
        saveOption(id, obj)
        return obj
    end
    local function paintTab(tab, animate)
        local on = Window.ActiveTab == tab
        local goals = {
            { tab.Button, { BackgroundTransparency = on and 0 or 0.35, BackgroundColor3 = on and T.panel3 or T.panel2 } },
            { tab.Stroke, { Transparency = on and 0.1 or 0.7 } },
            { tab.Caption, { TextColor3 = on and T.text or T.muted } },
        }
        if tab.IconInst then
            local prop = tab.IconInst:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
            table.insert(goals, { tab.IconInst, { [prop] = on and T.accent or T.muted } })
        end
        for _, g in ipairs(goals) do
            if animate then
                tween(g[1], 0.15, g[2])
            else
                for k, v in pairs(g[2]) do g[1][k] = v end
            end
        end
    end
    local function applySearch()
        local tab = Window.ActiveTab
        if not tab then return end
        local q = searchBox.Text:lower()
        for _, e in ipairs(tab.Elements) do
            e.Frame.Visible = q == "" or e.Text:find(q, 1, true) ~= nil
        end
    end
    connect(searchBox:GetPropertyChangedSignal("Text"), applySearch)
    function Window:SelectTab(tab)
        if type(tab) == "number" then tab = Window.Tabs[tab] end
        if not tab or Window.ActiveTab == tab then return end
        closePopup()
        local prev = Window.ActiveTab
        Window.ActiveTab = tab
        if prev then
            prev.Page.Visible = false
            paintTab(prev, true)
        end
        tab.Page.Visible = true
        paintTab(tab, true)
        applySearch()
    end
    function Window:AddTab(info)
        info = info or {}
        local tab = setmetatable({
            Window = Window, Title = info.Title or "Tab", Elements = {}, _order = 0,
        }, Tab)
        tab.Root = tab
        local btn = new("TextButton", {
            Name = "Tab_" .. tab.Title, AutoButtonColor = false, Text = "", AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 34), BorderSizePixel = 0, LayoutOrder = #Window.Tabs + 1,
        }, nav)
        corner(btn, 8)
        tab.Stroke = stroke(btn, "stroke", 1, 1)
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 6),
        }, btn)
        new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, btn)
        if info.Icon then
            local function fillTabIcon()
                if tab.IconInst or not btn.Parent then return end
                if not resolveIcon(info.Icon) then
                    if not Yumi.IconsReady then table.insert(iconWaiters, fillTabIcon) end
                    return
                end
                local ic = makeIcon(btn, info.Icon, 15, nil, "")
                ic.LayoutOrder = 1
                tab.IconInst = ic
                if tab.Button then paintTab(tab, false) end
            end
            fillTabIcon()
        end
        tab.Caption = makeText(btn, tab.Title, 12, "muted", Enum.Font.GothamMedium, {
            AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), TextWrapped = false,
            TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 2,
        })
        tab.Button = btn
        bind(function() paintTab(tab, false) end)
        connect(btn.MouseEnter, function()
            if Window.ActiveTab ~= tab then btn.BackgroundColor3 = T.panel2; tween(btn, 0.12, { BackgroundTransparency = 0.1 }) end
        end)
        connect(btn.MouseLeave, function()
            if Window.ActiveTab ~= tab then tween(btn, 0.12, { BackgroundTransparency = 0.35 }) end
        end)
        local page = new("ScrollingFrame", {
            Name = "Page_" .. tab.Title, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
            ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
        }, body)
        paint(page, "ScrollBarImageColor3", "accent")
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, page)
        new("UIPadding", {
            PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 8),
        }, page)
        connect(page:GetPropertyChangedSignal("CanvasPosition"), closePopup)
        tab.Page, tab.Container = page, page
        table.insert(Window.Tabs, tab)
        connect(btn.Activated, function() Window:SelectTab(tab) end)
        if not Window.ActiveTab then Window:SelectTab(tab) end
        return tab
    end
    controlButton(1, "search", "search", function()
        local open = not searchBar.Visible
        searchBar.Visible = open
        body.Position = open and UDim2.fromOffset(PAD, BODY_Y + 36) or UDim2.fromOffset(PAD, BODY_Y)
        body.Size = open and UDim2.new(1, -PAD * 2, 1, -(BODY_Y + 36 + FOOT_H)) or UDim2.new(1, -PAD * 2, 1, -(BODY_Y + FOOT_H))
        if open then
            searchBox:CaptureFocus()
        else
            searchBox.Text = ""
        end
    end)
    controlButton(2, "settings", "x", function()
        if opts.OnSettings then
            fire(opts.OnSettings)
        else
            for _, t in ipairs(Window.Tabs) do
                if t.Title:lower() == "settings" then Window:SelectTab(t) end
            end
        end
    end)
    controlButton(3, "minus", "minus", function() Window:Toggle(false) end)
    controlButton(4, "x", "x", function() Window:Destroy() end)
    function Window:Destroy()
        closePopup()
        for _, c in ipairs(Window._conns) do pcall(function() c:Disconnect() end) end
        for _, id in ipairs(Window._ids) do Yumi.Options[id] = nil end
        gui:Destroy()
    end
    table.insert(Yumi.Windows, Window)
    return Window
end
return Yumi
