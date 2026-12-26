local vm_append = function(dst, off, ...)
        local p = table.pack(...)
        table.move(p, 1, p.n, off + 1, dst)
        return dst
end
local vm_unpack = function(t)
        return table.unpack(t, 1, t.n)
end
local vm_copy_n = function(dst, off, src)
        for i = 1, src.n or #src do
                dst[off + i] = src[i]
        end
        return dst
end
local q = { Hf = function()
        return function()
                return nil
        end
end }
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LP = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G
if genv.SphinxSAEGui then
        pcall(function()
                genv.SphinxSAEGui:Destroy()
        end)
        genv.SphinxSAEGui = nil
end
local function guiParent()
        local ok, h = pcall(function()
                return gethui and gethui()
        end)
        if ok and h then
                return h
        end
        local ok2, c = pcall(function()
                return game:GetService("CoreGui")
        end)
        if ok2 and c then
                return c
        end
        return LP:WaitForChild("PlayerGui")
end
local RootGui = Instance.new("ScreenGui")
RootGui.Name = "SphinxSAE"
RootGui.ResetOnSpawn = false
RootGui.IgnoreGuiInset = true
RootGui.DisplayOrder = 60
RootGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
RootGui.Parent = guiParent()
genv.SphinxSAEGui = RootGui
local Sphinx = loadstring(game:HttpGet("https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/UI%20LITE"))()
local function clamp(v, a, b)
        if v < a then
                return a
        end
        if v > b then
                return b
        end
        return v
end
local function copy(t)
        if type(t) ~= "table" then
                return t
        end
        local o = {}
        for k, v in pairs(t) do
                o[k] = copy(v)
        end
        return o
end
local function parseNum(s)
        if type(s) == "number" then
                return s
        end
        s = tostring(s or ""):lower():gsub("[%s,]", "")
        if s == "" or s == "off" or s == "none" then
                return 0
        end
        if s == "no limit" or s == "nolimit" or s == "inf" or s == "max" then
                return 1000000000000
        end
        local n, suf = s:match("^([%d%.]+)([kmbt]?)$")
        n = tonumber(n)
        if not n then
                return nil
        end
        local mult = { k = 1e3, m = 1e6, b = 1e9, t = 1e12 }
        return n * (mult[suf] or 1)
end
local function fmtNum(v)
        v = tonumber(v) or 0
        if v >= 1e12 then
                return "No limit"
        end
        if v == 0 then
                return "0"
        end
        local units = { { 1e12, "t" }, { 1e9, "b" }, { 1e6, "m" }, { 1e3, "k" } }
        for _, u in ipairs(units) do
                if v >= u[1] then
                        local x = v / u[1]
                        if x == math.floor(x) then
                                return string.format("%d%s", x, u[2])
                        end
                        return string.format("%.2f%s", x, u[2]):gsub("0+$", ""):gsub("%.$", "")
                end
        end
        if v == math.floor(v) then
                return tostring(math.floor(v))
        end
        return string.format("%.2f", v)
end
local function colorOf(c, fallback)
        if typeof(c) == "Color3" then
                return c
        end
        if type(c) == "string" and c:sub(1, 1) == "#" then
                local ok, v = pcall(Color3.fromHex, c)
                if ok then
                        return v
                end
        end
        return fallback
end
local W = { N = Enum }
function W.rd(path)
        local ok, v = pcall(function()
                if isfile and isfile(path) then
                        return readfile(path)
                end
                return nil
        end)
        if ok then
                return v
        end
        return nil
end
function W.wr(path, data)
        pcall(function()
                local folder = path:match("^(.*)/[^/]+$")
                if folder and makefolder then
                        local cur = ""
                        for part in folder:gmatch("[^/]+") do
                                cur = cur == "" and part or cur .. "/" .. part
                                pcall(makefolder, cur)
                        end
                end
                writefile(path, data)
        end)
end
function W.enc(t)
        local ok, v = pcall(function()
                return HttpService:JSONEncode(t)
        end)
        return ok and v or "{}"
end
function W.dec(s)
        if type(s) ~= "string" or s == "" then
                return nil
        end
        local ok, v = pcall(function()
                return HttpService:JSONDecode(s)
        end)
        if ok then
                return v
        end
        return nil
end
function W.s2v(pos)
        pos = tonumber(pos) or 0
        if pos <= 0 then
                return 0
        end
        if pos >= 1000 then
                return 1000000000000
        end
        local v = 10 ^ (pos / 1000 * 12)
        local p = 10 ^ math.max(0, math.floor(math.log10(v)) - 1)
        return math.floor(v / p + 0.5) * p
end
local queuePending = {}
function W.q(fn)
        if type(fn) ~= "function" or queuePending[fn] then
                return
        end
        queuePending[fn] = true
        task.defer(function()
                queuePending[fn] = nil
                pcall(fn)
        end)
end
local Win = nil
local WinGui = nil
function W.Notify(title, msg, kind)
        title = tostring(title or "Sphinx")
        msg = tostring(msg or "")
        if Win and Win.Notify then
                local k = kind == "err" and "bad" or kind == "warn" and "warn" or "ok"
                if pcall(function()
                        Win:Notify(title, msg, k, 3)
                end) then
                        return
                end
                if pcall(function()
                        Win:Notify({ Title = title, Description = msg, Duration = 3 })
                end) then
                        return
                end
        end
end
local K = {
        Opts = {},
        ByPath = {},
        Tabs = {},
        TabByName = {},
        Sections = {},
        busy = true,
        ready = false,
        open = true,
        par = RootGui,
        dlg = RootGui,
        tl = { Text = "Sphinx" },
        t0 = os.clock(),
        setTab = { Sections = {} },
        QuickDefaults = { pins = {}, keys = {}, groups = {}, hud = true },
}
local stateData = W.dec(W.rd("ChilliLibrary/SAE_State.json")) or {}
local stateSaveAt = 0
local function saveState()
        local now = os.clock()
        if now - stateSaveAt < 0.2 then
                return
        end
        stateSaveAt = now
        W.wr("ChilliLibrary/SAE_State.json", W.enc(stateData))
end
function K:State(name, default)
        local obj = { Name = name, _value = stateData[name] }
        if obj._value == nil then
                obj._value = copy(default)
        end
        return setmetatable(obj, {
                __index = function(t, k)
                        if k == "Value" then
                                return rawget(t, "_value")
                        end
                        if k == "Set" then
                                return function(_, v)
                                        rawset(t, "_value", v)
                                        stateData[name] = v
                                        saveState()
                                end
                        end
                        return nil
                end,
                __newindex = function(t, k, v)
                        if k == "Value" then
                                rawset(t, "_value", v)
                                stateData[name] = v
                                saveState()
                        else
                                rawset(t, k, v)
                        end
                end,
        })
end
local tabIcons = {
        Farm = "sprout",
        Event = "calendar",
        ["Admin Abuse"] = "crown",
        Player = "user",
        Predictor = "search",
        Server = "server",
        Misc = "settings",
        ["Auto Hop"] = "wind",
}
local function sectionIcon(name)
        local n = name:lower()
        local map = {
                { "steal", "target" }, { "progression", "trending-up" }, { "mutation", "dna" },
                { "place", "egg" }, { "treadmill", "gauge" }, { "hatch", "egg" }, { "keep", "shield" },
                { "sell", "coins" }, { "fuse", "layers" }, { "favorite", "heart" }, { "priority", "list" },
                { "bounty", "crosshair" }, { "tundra", "snowflake" }, { "alien", "rocket" },
                { "star", "star" }, { "market", "store" }, { "butterfly", "bug" }, { "capture", "flag" },
                { "admin", "crown" }, { "instant", "zap" }, { "frozen", "snowflake" }, { "minigame", "gamepad-2" },
                { "cursed", "ghost" }, { "esp", "eye" }, { "movement", "move" }, { "character", "user" },
                { "combat", "swords" }, { "webhook", "bell" }, { "predictor", "search" }, { "server", "server" },
                { "performance", "activity" }, { "utility", "wrench" }, { "finder", "search" },
                { "quick", "zap" }, { "language", "globe" }, { "fish", "fish" }, { "config", "save" },
        }
        for _, m in ipairs(map) do
                if n:find(m[1], 1, true) then
                        return m[2]
                end
        end
        return "circle"
end
local function callTry(obj, names, variants)
        if not obj then
                return nil
        end
        for _, name in ipairs(names) do
                local fn = obj[name]
                if type(fn) == "function" then
                        for _, args in ipairs(variants) do
                                local ok, res = pcall(function()
                                        return fn(obj, table.unpack(args))
                                end)
                                if ok and res ~= nil then
                                        return res
                                end
                                if ok and res == nil then
                                        return true
                                end
                        end
                end
        end
        return nil
end
local function snapshotGuis()
        local set = {}
        for _, parent in ipairs({ guiParent(), LP:FindFirstChildOfClass("PlayerGui") }) do
                if parent then
                        for _, c in ipairs(parent:GetChildren()) do
                                set[c] = true
                        end
                end
        end
        return set
end
local function findNewGui(before)
        for _, parent in ipairs({ guiParent(), LP:FindFirstChildOfClass("PlayerGui") }) do
                if parent then
                        for _, c in ipairs(parent:GetChildren()) do
                                if not before[c] and c:IsA("LayerCollector") and c ~= RootGui then
                                        return c
                                end
                        end
                end
        end
        return nil
end
function W.Window(spec)
        spec = spec or {}
        local before = snapshotGuis()
        local variants = {
                { Title = "Sphinx", Tagline = "BornToLead", Tier = "Steal An Egg", ToggleKey = spec.Key or Enum.KeyCode.LeftControl, Size = UDim2.fromOffset(680, 430), ConfigFolder = "Sphinx/SAE", Folder = "Sphinx/SAE" },
                { Title = "Sphinx", Tagline = "BornToLead", ToggleKey = spec.Key or Enum.KeyCode.LeftControl, Size = UDim2.fromOffset(680, 430) },
                { Title = "Sphinx", Tagline = "BornToLead" },
        }
        for _, v in ipairs(variants) do
                local ok, res = pcall(function()
                        return Sphinx:CreateWindow(v)
                end)
                if ok and res then
                        Win = res
                        break
                end
                local ok2, res2 = pcall(function()
                        return Sphinx.CreateWindow(v)
                end)
                if ok2 and res2 then
                        Win = res2
                        break
                end
        end
        WinGui = findNewGui(before)
        if Win and Win.Gui and typeof(Win.Gui) == "Instance" then
                WinGui = Win.Gui
        end
        K.Win = Win
        K.par = WinGui or RootGui
        K.dlg = RootGui
        return K
end
local function getGroup()
        if K._group then
                return K._group
        end
        local g = callTry(Win, { "Group", "AddGroup", "CreateGroup" }, { { "Sphinx" }, { { Title = "Sphinx", Name = "Sphinx" } } })
        K._group = g
        return g
end
local function findTitleRow(title)
        local roots = {}
        if WinGui then
                roots[#roots + 1] = WinGui
        end
        for _, root in ipairs(roots) do
                for _, d in ipairs(root:GetDescendants()) do
                        if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text == title then
                                local cur = d
                                for _ = 1, 5 do
                                        if cur.Parent and cur.Parent:IsA("GuiObject") then
                                                cur = cur.Parent
                                                if cur:IsA("Frame") or cur:IsA("TextButton") then
                                                        return cur, d
                                                end
                                        else
                                                break
                                        end
                                end
                                return d.Parent, d
                        end
                end
        end
        return nil, nil
end
local function setHandleVisible(control, visible)
        local h = control._handle
        if h then
                if type(h.SetVisible) == "function" then
                        if pcall(function()
                                h:SetVisible(visible)
                        end) then
                                return
                        end
                        if pcall(function()
                                h.SetVisible(visible)
                        end) then
                                return
                        end
                end
                for _, field in ipairs({ "Frame", "Instance", "Root", "Element", "Container", "Object", "Row" }) do
                        local v = h[field]
                        if typeof(v) == "Instance" and v:IsA("GuiObject") then
                                v.Visible = visible
                                return
                        end
                end
                if typeof(h) == "Instance" and h:IsA("GuiObject") then
                        h.Visible = visible
                        return
                end
        end
        if not control._row or not control._row.Parent then
                control._row = findTitleRow(control.Name)
        end
        if control._row and control._row:IsA("GuiObject") then
                control._row.Visible = visible
        end
end
local function updateWhen(control)
        local visible = true
        for _, w in ipairs(control._when or {}) do
                local ok, res = pcall(w.fn, w.control.Value)
                if not ok or res ~= true then
                        visible = false
                        break
                end
        end
        control._visible = visible
        setHandleVisible(control, visible)
end
local function updateAllWhen()
        for _, c in ipairs(K.Opts) do
                if c._when and #c._when > 0 then
                        updateWhen(c)
                end
        end
end
local function setHandleValue(control, value)
        local h = control._handle
        if not h or control._fromLib then
                return
        end
        control._setting = true
        local display = value
        if control.Kind == "Slider" and control.Log then
                display = fmtNum(value)
        end
        if type(h.SetValue) == "function" then
                pcall(function()
                        h:SetValue(display)
                end)
        elseif type(h.Set) == "function" then
                pcall(function()
                        h:Set(display)
                end)
        elseif type(h.Update) == "function" then
                pcall(function()
                        h:Update(display)
                end)
        end
        pcall(function()
                h.Value = display
        end)
        control._setting = false
end
local function fireControl(control, silent)
        if silent then
                return
        end
        if control.Callback then
                pcall(control.Callback, control.Value)
        end
        for _, fn in ipairs(control.ls or {}) do
                pcall(fn, control.Value)
        end
        updateAllWhen()
        if K._quickRefresh then
                K._quickRefresh()
        end
end
local function normalize(control, value)
        if control.Kind == "Toggle" then
                return value == true
        end
        if control.Kind == "Dropdown" then
                if control.Multi then
                        if type(value) ~= "table" then
                                if value == nil then
                                        return {}
                                end
                                return { value }
                        end
                        local out, seen = {}, {}
                        for _, v in ipairs(value) do
                                if not seen[v] then
                                        seen[v] = true
                                        out[#out + 1] = v
                                end
                        end
                        return out
                end
                if type(value) == "table" then
                        return value[1] or control.Default
                end
                return value
        end
        if control.Kind == "Slider" then
                if control.Log then
                        local n = parseNum(value)
                        if n == nil then
                                return control.Value or 0
                        end
                        return n
                end
                local n = tonumber(value)
                if n == nil then
                        return control.Value or control.Default or 0
                end
                n = clamp(n, control.Min or n, control.Max or n)
                if control.Step and control.Step > 0 then
                        n = math.floor(n / control.Step + 0.5) * control.Step
                end
                return n
        end
        if control.Kind == "Input" then
                return tostring(value or "")
        end
        return value
end
local function newControl(section, kind, name, default, callback, desc, parent)
        local control = {
                Name = name,
                Kind = kind,
                Value = copy(default),
                Default = copy(default),
                Callback = callback,
                Description = desc,
                Section = section,
                Tab = section and section.Tab or nil,
                ls = {},
                _when = {},
                row = { lb = { Text = name } },
                Multi = false,
                Empty = false,
                Skip = false,
                Quick = true,
        }
        control.Path = (control.Tab and control.Tab.Name or "") .. " > " .. (section and section.Name or "") .. " > " .. name
        function control:Set(value, silent)
                if self.Kind == "Text" or self.Kind == "Label" then
                        self.Value = value
                        self.Text = value
                        local h = self._handle
                        if h then
                                if type(h.SetDescription) == "function" then
                                        pcall(function()
                                                h:SetDescription(tostring(value or ""))
                                        end)
                                elseif type(h.SetText) == "function" then
                                        pcall(function()
                                                h:SetText(tostring(value or ""))
                                        end)
                                elseif type(h.Set) == "function" then
                                        pcall(function()
                                                h:Set(tostring(value or ""))
                                        end)
                                end
                                pcall(function()
                                        h.Description = tostring(value or "")
                                end)
                        end
                        return self
                end
                self.Value = normalize(self, value)
                setHandleValue(self, self.Value)
                fireControl(self, silent)
                return self
        end
        function control:When(dep, fn)
                if dep then
                        self._when[#self._when + 1] = { control = dep, fn = fn or function(v)
                                return v == true
                        end }
                        task.defer(function()
                                updateWhen(self)
                        end)
                end
                return self
        end
        if parent and type(parent) == "table" and parent.Kind and parent.Kind ~= "Label" and parent.Kind ~= "Text" then
                control:When(parent)
        end
        K.Opts[#K.Opts + 1] = control
        K.ByPath[control.Path] = control
        if section then
                section.Controls[#section.Controls + 1] = control
        end
        return control
end
local function libCallback(control)
        return function(value)
                if control._setting then
                        return
                end
                control._fromLib = true
                control.Value = normalize(control, value)
                control._fromLib = false
                fireControl(control, false)
        end
end
local function createLibControl(section, control, spec)
        local acc = section and section.Acc
        if not acc then
                return nil
        end
        spec.Title = control.Name
        spec.Description = control.Description
        spec.Flag = control.Path
        local method = control.Kind
        if method == "Input" then
                method = "Textbox"
        end
        if method == "Text" or method == "Label" then
                method = "Paragraph"
        end
        if control.Kind == "Slider" and control.Log then
                method = "Textbox"
        end
        local fn = acc[method]
        if type(fn) ~= "function" and method == "Paragraph" then
                fn = acc.Label or acc.Text
        end
        if type(fn) ~= "function" then
                return nil
        end
        local ok, res = pcall(function()
                return fn(acc, spec)
        end)
        if ok then
                control._handle = res
                return res
        end
        local ok2, res2 = pcall(function()
                spec.Flag = nil
                return fn(acc, spec)
        end)
        if ok2 then
                control._handle = res2
                return res2
        end
        return nil
end
local Surface = {}
Surface.__index = Surface
local fallbackPanel = nil
local function getFallbackPanel()
        if fallbackPanel and fallbackPanel.Parent then
                return fallbackPanel
        end
        local frame = Instance.new("Frame")
        frame.Name = "Panels"
        frame.AnchorPoint = Vector2.new(1, 0)
        frame.Position = UDim2.new(1, -12, 0, 12)
        frame.Size = UDim2.fromOffset(380, 520)
        frame.BackgroundColor3 = Color3.fromRGB(11, 11, 15)
        frame.BackgroundTransparency = 0.15
        frame.BorderSizePixel = 0
        frame.Parent = RootGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = frame
        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -16, 0, 28)
        title.Position = UDim2.fromOffset(8, 4)
        title.BackgroundTransparency = 1
        title.Text = "Sphinx"
        title.TextColor3 = Color3.new(1, 1, 1)
        title.TextSize = 14
        title.Font = Enum.Font.GothamBold
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = frame
        local scroll = Instance.new("ScrollingFrame")
        scroll.Position = UDim2.fromOffset(8, 36)
        scroll.Size = UDim2.new(1, -16, 1, -44)
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.ScrollBarThickness = 4
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.Parent = frame
        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 8)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = scroll
        fallbackPanel = scroll
        return scroll
end
local function findSectionBody(section)
        if section._body and section._body.Parent then
                return section._body
        end
        local acc = section.Acc
        if acc then
                for _, field in ipairs({ "Body", "Content", "Container", "Frame", "Instance", "Root", "Element", "Object" }) do
                        local v = acc[field]
                        if typeof(v) == "Instance" and v:IsA("GuiObject") then
                                if v:FindFirstChildOfClass("UIListLayout") or v:IsA("ScrollingFrame") then
                                        section._body = v
                                        return v
                                end
                                for _, d in ipairs(v:GetDescendants()) do
                                        if d:IsA("ScrollingFrame") or (d:IsA("Frame") and d:FindFirstChildOfClass("UIListLayout")) then
                                                section._body = d
                                                return d
                                        end
                                end
                        end
                end
        end
        local row = findTitleRow(section.Name)
        if row then
                local cur = row
                for _ = 1, 4 do
                        if not cur then
                                break
                        end
                        for _, d in ipairs(cur:GetDescendants()) do
                                if d ~= row and (d:IsA("ScrollingFrame") or (d:IsA("Frame") and d:FindFirstChildOfClass("UIListLayout") and d.AbsoluteSize.Y > 40)) then
                                        section._body = d
                                        return d
                                end
                        end
                        cur = cur.Parent
                end
        end
        return nil
end
function Surface:TextSize()
        return self.unit
end
function Surface:Root()
        return self.content
end
function Surface:Query()
        if self.searchBox then
                return self.searchBox.Text or ""
        end
        return ""
end
function Surface:Dock()
        return self.dockHandle
end
function Surface:SetDock(lines, opts)
        self.dockLines = lines or 0
        self.dockOpts = opts or {}
        self:layout()
end
function Surface:SetContentLines(lines)
        self.contentLines = math.max(0, tonumber(lines) or 0)
        self:layout()
end
function Surface:OnResize(fn)
        self.onResize[#self.onResize + 1] = fn
        task.defer(function()
                self:resize(true)
        end)
end
function Surface:Attach(inst, parent)
        if typeof(inst) ~= "Instance" then
                return inst
        end
        local target = self.content
        if parent == self.dockHandle then
                target = self.dock
        elseif type(parent) == "table" and parent.Instance then
                target = parent.Instance
        elseif typeof(parent) == "Instance" then
                target = parent
        end
        inst.Parent = target
        if inst:IsA("GuiObject") and inst.Size.X.Scale == 0 and inst.Size.X.Offset == 0 then
                inst.Size = UDim2.new(1, 0, inst.Size.Y.Scale, inst.Size.Y.Offset)
        end
        self.attached[#self.attached + 1] = inst
        return inst
end
function Surface:layout()
        local style = self.style
        local titleLines = self.showTitle and 1.3 or 0
        local searchLines = self.spec.Search and 1.8 or 0
        local minLines = style.MinLines or 2
        local maxLines = style.MaxLines or 24
        local shown = clamp(self.contentLines, minLines, maxLines)
        if style.AutoHeight then
                shown = clamp(self.contentLines, minLines, maxLines)
        end
        local total = titleLines + searchLines + self.dockLines + shown
        self.outer.Size = UDim2.new(1, self.inBody and -4 or 0, 0, math.ceil(total * self.unit) + 8)
        local y = 4
        if self.titleLabel then
                self.titleLabel.Position = UDim2.fromOffset(8, y)
                self.titleLabel.Size = UDim2.new(1, -16, 0, titleLines * self.unit)
                y = y + titleLines * self.unit
        end
        if self.searchBox then
                self.searchBox.Position = UDim2.fromOffset(8, y)
                self.searchBox.Size = UDim2.new(1, -16, 0, 1.5 * self.unit)
                y = y + searchLines * self.unit
        end
        self.dock.Position = UDim2.fromOffset(4, y)
        self.dock.Size = UDim2.new(1, -8, 0, self.dockLines * self.unit)
        self.dock.Visible = self.dockLines > 0
        y = y + self.dockLines * self.unit
        if self.dockLines > 0 and self.dockOpts and self.dockOpts.Divider ~= false then
                self.divider.Visible = true
                self.divider.Position = UDim2.fromOffset(8, y - 1)
                self.divider.Size = UDim2.new(1, -16, 0, 1)
                self.divider.BackgroundColor3 = colorOf(self.dockOpts.DividerColor, Color3.fromRGB(70, 70, 85))
        else
                self.divider.Visible = false
        end
        self.content.Position = UDim2.fromOffset(4, y)
        self.content.Size = UDim2.new(1, -8, 0, shown * self.unit)
        self.content.CanvasSize = UDim2.new(0, 0, 0, math.ceil(self.contentLines * self.unit) + 4)
        self.content.ScrollBarThickness = self.contentLines > shown + 0.01 and 4 or 0
end
function Surface:resize(force)
        local width = self.outer.AbsoluteSize.X
        if width <= 0 then
                width = self.inBody and 420 or 364
        end
        local unit = clamp(width / 26, 11, 17) * (self.style.LineHeight and clamp(self.style.LineHeight / 1.1, 0.9, 1.15) or 1)
        if not force and math.abs(width - self.widthPx) < 1 and math.abs(unit - self.unit) < 0.01 then
                return
        end
        self.widthPx = width
        self.unit = unit
        self.widthUnits = width / unit
        self:layout()
        for _, el in ipairs(self.elements) do
                if not el._parentEl then
                        self:apply(el)
                end
        end
        for _, fn in ipairs(self.onResize) do
                pcall(fn, self, width, unit)
        end
end
function Surface:parentWidthUnits(el)
        local p = el._parentEl
        if p then
                local w = p.Spec.Width
                if w and w ~= 1 then
                        return w
                end
                if p.Instance and p.Instance.AbsoluteSize.X > 0 then
                        return p.Instance.AbsoluteSize.X / self.unit
                end
                return self:parentWidthUnits(p)
        end
        if el._parentInst == self.dock then
                return self.widthUnits - 0.5
        end
        return self.widthUnits - 0.5
end
function Surface:apply(el)
        local spec = el.Spec
        local inst = el.Instance
        local unit = self.unit
        local x = spec.X or 0
        local y = spec.Y or 0
        local pw = self:parentWidthUnits(el)
        local w = spec.Width
        if w == nil then
                w = math.max(0.5, pw - x)
        elseif w == 1 then
                w = math.max(0.5, pw - x - 0.5)
        end
        local h = spec.Height or 1
        inst.Position = UDim2.fromOffset(x * unit, y * unit)
        inst.Size = UDim2.fromOffset(w * unit, h * unit)
        inst.Visible = spec.Visible ~= false
        if spec.ZIndex then
                inst.ZIndex = spec.ZIndex
        end
        if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                inst.Text = tostring(spec.Text or "")
                inst.RichText = true
                inst.TextWrapped = spec.Wrap == true
                inst.TextSize = math.max(8, unit * 0.92 * (spec.Scale or 1) * (self.style.TextScale or 1))
                inst.TextColor3 = colorOf(spec.Color, colorOf(self.style.TextColor, Color3.new(1, 1, 1)))
                inst.TextStrokeTransparency = spec.TextStrokeTransparency
                if inst.TextStrokeTransparency == nil then
                        inst.TextStrokeTransparency = self.style.TextStrokeTransparency
                end
                if inst.TextStrokeTransparency == nil then
                        inst.TextStrokeTransparency = 0.7
                end
                local align = spec.Align
                if align == "Center" then
                        inst.TextXAlignment = Enum.TextXAlignment.Center
                elseif align == "Right" then
                        inst.TextXAlignment = Enum.TextXAlignment.Right
                else
                        inst.TextXAlignment = Enum.TextXAlignment.Left
                end
                if spec.VAlign == "center" or spec.VAlign == "Center" then
                        inst.TextYAlignment = Enum.TextYAlignment.Center
                elseif spec.VAlign == "bottom" or spec.VAlign == "Bottom" then
                        inst.TextYAlignment = Enum.TextYAlignment.Bottom
                else
                        inst.TextYAlignment = Enum.TextYAlignment.Top
                end
                if spec.Font then
                        if typeof(spec.Font) == "Font" then
                                pcall(function()
                                        inst.FontFace = spec.Font
                                end)
                        elseif typeof(spec.Font) == "EnumItem" then
                                pcall(function()
                                        inst.Font = spec.Font
                                end)
                        end
                else
                        inst.Font = Enum.Font.Gotham
                end
        end
        if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
                inst.Image = tostring(spec.Image or "")
                inst.ImageTransparency = spec.ImageTransparency or 0
        end
        if el.Kind ~= "Text" then
                local bg = spec.Background
                if bg ~= nil then
                        inst.BackgroundColor3 = colorOf(bg, Color3.fromRGB(20, 20, 28))
                        inst.BackgroundTransparency = spec.BackgroundTransparency or 0
                else
                        inst.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
                        inst.BackgroundTransparency = spec.BackgroundTransparency
                        if inst.BackgroundTransparency == nil then
                                inst.BackgroundTransparency = el.Kind == "Image" and 1 or 0.45
                        end
                end
        else
                inst.BackgroundTransparency = 1
        end
        if el._corner then
                el._corner.CornerRadius = UDim.new(0, (spec.Corner or 0) * unit)
        end
        if el._stroke then
                local hasStroke = spec.StrokeColor ~= nil or spec.StrokeThickness ~= nil
                el._stroke.Enabled = hasStroke
                if hasStroke then
                        el._stroke.Color = colorOf(spec.StrokeColor, Color3.fromRGB(90, 90, 110))
                        el._stroke.Thickness = math.max(0.5, (spec.StrokeThickness or 0.07) * unit)
                        el._stroke.Transparency = spec.StrokeTransparency or 0
                end
        end
        if spec.Gradient then
                if not el._gradient then
                        el._gradient = Instance.new("UIGradient")
                        el._gradient.Parent = inst
                end
                el._gradient.Enabled = true
                pcall(function()
                        el._gradient.Color = spec.Gradient
                end)
                el._gradient.Rotation = spec.GradientRotation or 0
        elseif el._gradient then
                el._gradient.Enabled = false
        end
        if el._fill then
                local frac = spec.Fill
                if frac == nil then
                        frac = spec.Value
                end
                if frac == nil then
                        frac = 1
                end
                frac = clamp(tonumber(frac) or 1, 0, 1)
                el._fill.Size = UDim2.new(frac, 0, 1, 0)
                el._fill.BackgroundColor3 = colorOf(spec.FillColor, Color3.fromRGB(167, 139, 250))
                el._fill.BackgroundTransparency = spec.FillTransparency or 0
        end
        for _, child in ipairs(el._children) do
                self:apply(child)
        end
end
function Surface:element(kind, spec)
        spec = spec or {}
        local class = "Frame"
        if kind == "Text" then
                class = "TextLabel"
        elseif kind == "Image" then
                class = "ImageLabel"
        elseif kind == "Button" then
                class = "TextButton"
        elseif kind == "Input" then
                class = "TextBox"
        end
        local inst = Instance.new(class)
        inst.Name = spec.Name or kind
        inst.BorderSizePixel = 0
        inst.ClipsDescendants = kind == "Bar"
        if kind == "Button" then
                inst.AutoButtonColor = false
                if spec.Callback then
                        inst.Activated:Connect(function()
                                pcall(spec.Callback)
                        end)
                end
        end
        local parentEl = nil
        local parentInst = self.content
        if type(spec.Parent) == "table" and spec.Parent.Instance then
                parentEl = spec.Parent
                parentInst = spec.Parent.Instance
        elseif typeof(spec.Parent) == "Instance" then
                parentInst = spec.Parent
        end
        inst.Parent = parentInst
        local el = {
                Kind = kind,
                Spec = spec,
                Instance = inst,
                _parentEl = parentEl,
                _parentInst = parentInst,
                _children = {},
        }
        if parentEl then
                parentEl._children[#parentEl._children + 1] = el
        end
        if spec.Corner ~= nil or kind == "Frame" or kind == "Image" or kind == "Bar" or kind == "Button" then
                el._corner = Instance.new("UICorner")
                el._corner.Parent = inst
        end
        el._stroke = Instance.new("UIStroke")
        el._stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        el._stroke.Parent = inst
        if kind == "Bar" then
                el._fill = Instance.new("Frame")
                el._fill.Name = "Fill"
                el._fill.BorderSizePixel = 0
                el._fill.Parent = inst
                local fc = Instance.new("UICorner")
                fc.CornerRadius = UDim.new(0, 6)
                fc.Parent = el._fill
        end
        local surface = self
        function el.Set(partial)
                if type(partial) == "table" then
                        for k, v in pairs(partial) do
                                el.Spec[k] = v
                        end
                end
                surface:apply(el)
        end
        function el.Get()
                return inst
        end
        self.elements[#self.elements + 1] = el
        self:apply(el)
        return el
end
function Surface:Frame(spec)
        return self:element("Frame", spec)
end
function Surface:Text(spec)
        return self:element("Text", spec)
end
function Surface:Image(spec)
        return self:element("Image", spec)
end
function Surface:Bar(spec)
        return self:element("Bar", spec)
end
function Surface:Button(spec)
        return self:element("Button", spec)
end
function Surface:Input(spec)
        return self:element("Input", spec)
end
local function newSurface(section, spec)
        local self = setmetatable({}, Surface)
        self.section = section
        self.spec = spec or {}
        self.style = self.spec.Style or {}
        self.showTitle = self.spec.ShowTitle ~= false and self.spec.Name ~= nil
        self.contentLines = self.style.MinLines or 2
        self.dockLines = 0
        self.dockOpts = {}
        self.unit = 15
        self.widthPx = 420
        self.widthUnits = 28
        self.elements = {}
        self.attached = {}
        self.onResize = {}
        local body = section and findSectionBody(section) or nil
        self.inBody = body ~= nil
        local outer = Instance.new("Frame")
        outer.Name = tostring(self.spec.Name or "Surface")
        outer.BackgroundColor3 = Color3.fromRGB(11, 11, 15)
        outer.BackgroundTransparency = self.style.BackgroundTransparency
        if outer.BackgroundTransparency == nil then
                outer.BackgroundTransparency = 0.35
        end
        outer.BorderSizePixel = 0
        outer.ClipsDescendants = true
        outer.LayoutOrder = 900 + #K.Opts
        outer.Parent = body or getFallbackPanel()
        self.outer = outer
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = outer
        if self.showTitle then
                local title = Instance.new("TextLabel")
                title.BackgroundTransparency = 1
                title.Text = tostring(self.spec.Name)
                title.TextColor3 = Color3.new(1, 1, 1)
                title.TextSize = 13
                title.Font = Enum.Font.GothamBold
                title.TextXAlignment = Enum.TextXAlignment.Left
                title.Parent = outer
                self.titleLabel = title
        end
        if self.spec.Search then
                local box = Instance.new("TextBox")
                box.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
                box.BackgroundTransparency = 0.2
                box.BorderSizePixel = 0
                box.Text = ""
                box.PlaceholderText = self.spec.SearchPlaceholder or "Search"
                box.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
                box.TextColor3 = Color3.new(1, 1, 1)
                box.TextSize = 13
                box.Font = Enum.Font.Gotham
                box.TextXAlignment = Enum.TextXAlignment.Left
                box.ClearTextOnFocus = false
                box.Parent = outer
                local bc = Instance.new("UICorner")
                bc.CornerRadius = UDim.new(0, 6)
                bc.Parent = box
                self.searchBox = box
                box:GetPropertyChangedSignal("Text"):Connect(function()
                        if self.spec.OnSearch then
                                pcall(self.spec.OnSearch, box.Text)
                        end
                end)
        end
        local dock = Instance.new("Frame")
        dock.Name = "Dock"
        dock.BackgroundTransparency = 1
        dock.BorderSizePixel = 0
        dock.ClipsDescendants = true
        dock.Visible = false
        dock.Parent = outer
        self.dock = dock
        self.dockHandle = { Instance = dock, Spec = { Width = 24, Height = 0 }, _children = {} }
        local divider = Instance.new("Frame")
        divider.Name = "Divider"
        divider.BorderSizePixel = 0
        divider.Visible = false
        divider.Parent = outer
        self.divider = divider
        local content = Instance.new("ScrollingFrame")
        content.Name = "Content"
        content.BackgroundTransparency = 1
        content.BorderSizePixel = 0
        content.ScrollBarThickness = 0
        content.ScrollBarImageColor3 = colorOf(self.style.ScrollBarColor, Color3.fromRGB(120, 120, 140))
        content.ScrollingDirection = Enum.ScrollingDirection.Y
        content.Parent = outer
        self.content = content
        self:layout()
        if self.spec.Build then
                pcall(self.spec.Build, self)
        end
        outer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                self:resize(false)
        end)
        task.defer(function()
                self:resize(true)
        end)
        return self
end
local Section = {}
Section.__index = Section
function Section:Toggle(name, default, callback, desc, parent)
        local control = newControl(self, "Toggle", name, default == true, callback, desc, parent)
        createLibControl(self, control, { Default = control.Value, Callback = libCallback(control) })
        return control
end
function Section:Dropdown(name, options, default, callback, multi, desc, parent)
        local control = newControl(self, "Dropdown", name, default, callback, desc, parent)
        control.Multi = multi == true
        control.Options = options or {}
        if control.Multi and type(control.Value) ~= "table" then
                control.Value = {}
                control.Default = {}
        end
        createLibControl(self, control, {
                Options = control.Options,
                Default = copy(control.Value),
                Multi = control.Multi,
                Callback = libCallback(control),
        })
        return control
end
function Section:Slider(name, min, max, default, callback, suffix, step, desc, parent)
        local isLog = suffix == "log"
        local actualDefault = isLog and W.s2v(default) or default
        local control = newControl(self, "Slider", name, actualDefault, callback, desc, parent)
        control.Min = min
        control.Max = max
        control.Step = step
        control.Suffix = suffix
        control.Log = isLog
        if isLog then
                createLibControl(self, control, {
                        Default = fmtNum(actualDefault),
                        Placeholder = "0 / 250k / 50m / 1.5b",
                        Callback = libCallback(control),
                })
        else
                createLibControl(self, control, {
                        Min = min,
                        Max = max,
                        Default = default,
                        Step = step or 1,
                        Suffix = suffix,
                        Callback = libCallback(control),
                })
        end
        return control
end
function Section:Text(name, text, parent)
        local control = newControl(self, "Text", name, text, nil, text, parent)
        control.Text = text
        control.Skip = true
        control.Quick = false
        createLibControl(self, control, { Description = tostring(text or "") })
        return control
end
function Section:Label(name, text, parent)
        local control = newControl(self, "Label", name, text or name, nil, nil, parent)
        control.Text = text or name
        control.Skip = true
        control.Quick = false
        createLibControl(self, control, { Description = "" })
        return control
end
function Section:Button(name, btnText, callback, desc, doneText)
        if type(btnText) == "function" then
                doneText = desc
                desc = callback
                callback = btnText
                btnText = name
        end
        local control = newControl(self, "Button", name, nil, callback, desc, nil)
        control.Skip = true
        control.Quick = false
        local spec = {
                Description = desc,
                Callback = function()
                        if callback then
                                pcall(callback)
                        end
                        if doneText then
                                W.Notify("Sphinx", doneText, "ok")
                        end
                end,
        }
        createLibControl(self, control, spec)
        return control
end
function Section:Input(name, placeholder, callback, desc, parent)
        local control = newControl(self, "Input", name, "", callback, desc, parent)
        createLibControl(self, control, {
                Default = "",
                Placeholder = placeholder,
                Callback = libCallback(control),
        })
        return control
end
function Section:Surface(spec)
        return newSurface(self, spec)
end
local Tab = {}
Tab.__index = Tab
function Tab:Section(name, open)
        if K.Sections[name] then
                return K.Sections[name]
        end
        local section = setmetatable({
                Name = name,
                Tab = self,
                Controls = {},
                Open = open == true,
        }, Section)
        local acc = nil
        if self.WinTab then
                acc = callTry(self.WinTab, { "Accordion", "AddAccordion", "CreateAccordion" }, {
                        { { Title = name, Icon = sectionIcon(name), Open = open == true } },
                        { { Title = name, Icon = sectionIcon(name) } },
                        { name },
                })
        end
        section.Acc = acc
        K.Sections[name] = section
        self.Sections[#self.Sections + 1] = section
        return section
end
function Tab:Select()
        K.Cur = self
        if self.WinTab then
                callTry(self.WinTab, { "Select", "Open", "Show" }, { {} })
        end
end
function K:Tab(name, side)
        if self.TabByName[name] then
                return self.TabByName[name]
        end
        local tab = setmetatable({ Name = name, Side = side, Sections = {} }, Tab)
        local group = getGroup()
        local winTab = nil
        if group and type(group) == "table" then
                winTab = callTry(group, { "Tab", "AddTab", "CreateTab" }, {
                        { { Title = name, Icon = tabIcons[name] or sectionIcon(name) } },
                        { name, tabIcons[name] or sectionIcon(name) },
                        { name },
                })
        end
        if not winTab and Win then
                winTab = callTry(Win, { "Tab", "AddTab", "CreateTab" }, {
                        { { Title = name, Icon = tabIcons[name] or sectionIcon(name), Group = "Sphinx" } },
                        { { Title = name, Icon = tabIcons[name] or sectionIcon(name) } },
                        { name, tabIcons[name] or sectionIcon(name) },
                        { name },
                })
        end
        tab.WinTab = winTab
        self.Tabs[#self.Tabs + 1] = tab
        self.TabByName[name] = tab
        if not self.Cur then
                self.Cur = tab
        end
        return tab
end
function K:Select(name)
        local tab = self.TabByName[name]
        if tab then
                tab:Select()
        end
end
function K:Goto(control)
        if control and control.Tab then
                control.Tab:Select()
        end
        if control and control.Section and control.Section.Acc then
                callTry(control.Section.Acc, { "SetOpen", "Open", "Expand" }, { { true }, {} })
        end
end
function K:Dialog(spec)
        spec = spec or {}
        if self._dialog then
                self._dialog:Destroy()
                self._dialog = nil
        end
        local shade = Instance.new("Frame")
        shade.Size = UDim2.new(1, 0, 1, 0)
        shade.BackgroundColor3 = Color3.new(0, 0, 0)
        shade.BackgroundTransparency = 0.45
        shade.BorderSizePixel = 0
        shade.ZIndex = 100
        shade.Parent = RootGui
        self._dialog = shade
        local card = Instance.new("Frame")
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.new(0.5, 0, 0.5, 0)
        card.Size = UDim2.fromOffset(360, spec.Tip and 230 or 200)
        card.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
        card.BorderSizePixel = 0
        card.ZIndex = 101
        card.Parent = shade
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 12)
        cc.Parent = card
        local function label(text, y, h, size, color, bold)
                local l = Instance.new("TextLabel")
                l.Position = UDim2.fromOffset(18, y)
                l.Size = UDim2.new(1, -36, 0, h)
                l.BackgroundTransparency = 1
                l.Text = tostring(text or "")
                l.TextColor3 = color
                l.TextSize = size
                l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
                l.TextWrapped = true
                l.TextXAlignment = Enum.TextXAlignment.Left
                l.TextYAlignment = Enum.TextYAlignment.Top
                l.ZIndex = 102
                l.Parent = card
                return l
        end
        label(spec.Warn or "", 14, 18, 12, Color3.fromRGB(255, 196, 90), true)
        label(spec.Title or "Sphinx", 34, 26, 18, Color3.new(1, 1, 1), true)
        label(spec.Body or "", 64, 62, 13, Color3.fromRGB(205, 205, 220), false)
        if spec.Tip then
                label(spec.Tip, 126, 34, 12, Color3.fromRGB(150, 150, 170), false)
        end
        local function button(text, x, bg, fn)
                local b = Instance.new("TextButton")
                b.Position = UDim2.new(x, x == 0 and 18 or -18, 1, -52)
                b.AnchorPoint = Vector2.new(x, 0)
                b.Size = UDim2.fromOffset(150, 36)
                b.BackgroundColor3 = bg
                b.BorderSizePixel = 0
                b.Text = tostring(text or "")
                b.TextColor3 = Color3.new(1, 1, 1)
                b.TextSize = 13
                b.Font = Enum.Font.GothamBold
                b.AutoButtonColor = false
                b.ZIndex = 102
                b.Parent = card
                local bc = Instance.new("UICorner")
                bc.CornerRadius = UDim.new(0, 8)
                bc.Parent = b
                b.Activated:Connect(function()
                        shade:Destroy()
                        if K._dialog == shade then
                                K._dialog = nil
                        end
                        if fn then
                                pcall(fn)
                        end
                end)
        end
        button(spec.Cancel or "Cancel", 0, Color3.fromRGB(42, 42, 56), spec.no)
        button(spec.Accept or "OK", 1, Color3.fromRGB(109, 72, 220), spec.ok)
end
function K:TopPick(current, options, default, callback)
        local section = self.Sections["Utility"] or self.Sections["Performance"]
        local handle = nil
        if section and section.Acc and type(section.Acc.Dropdown) == "function" then
                local ok, res = pcall(function()
                        return section.Acc:Dropdown({
                                Title = "Language",
                                Icon = "globe",
                                Options = options,
                                Default = current or default,
                                Flag = "Language",
                                Callback = function(v)
                                        if callback then
                                                pcall(callback, v)
                                        end
                                end,
                        })
                end)
                if ok then
                        handle = res
                end
        end
        return function(v)
                if handle then
                        if type(handle.SetValue) == "function" then
                                pcall(function()
                                        handle:SetValue(v)
                                end)
                        elseif type(handle.Set) == "function" then
                                pcall(function()
                                        handle:Set(v)
                                end)
                        end
                end
        end
end
local function makeDraggable(frame, handle)
        handle = handle or frame
        local dragging = false
        local startPos, startFrame
        handle.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        startPos = input.Position
                        startFrame = frame.Position
                end
        end)
        UserInputService.InputChanged:Connect(function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        local d = input.Position - startPos
                        frame.Position = UDim2.new(startFrame.X.Scale, startFrame.X.Offset + d.X, startFrame.Y.Scale, startFrame.Y.Offset + d.Y)
                end
        end)
        UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                end
        end)
end
function K:Quick()
        if self._quickGui then
                return
        end
        local pinsState = self:State("Quick Pinned Features", {})
        local pinned = {}
        local function loadPins()
                pinned = {}
                local saved = pinsState.Value
                if type(saved) == "table" and #saved > 0 then
                        for _, p in ipairs(saved) do
                                pinned[p] = true
                        end
                else
                        for _, p in ipairs(self.QuickDefaults.pins or {}) do
                                pinned[p] = true
                        end
                end
        end
        loadPins()
        local misc = self.TabByName["Misc"]
        if misc then
                local section = misc:Section("Quick Bar", false)
                local options = {}
                for _, c in ipairs(self.Opts) do
                        if c.Quick and (c.Kind == "Toggle" or c.Kind == "Slider" or c.Kind == "Dropdown") then
                                options[#options + 1] = c.Path
                        end
                end
                local defaults = {}
                for p in pairs(pinned) do
                        defaults[#defaults + 1] = p
                end
                if section.Acc and type(section.Acc.Dropdown) == "function" then
                        pcall(function()
                                section.Acc:Dropdown({
                                        Title = "Quick Pins",
                                        Icon = "zap",
                                        Options = options,
                                        Default = defaults,
                                        Multi = true,
                                        Flag = "Quick Pins",
                                        Callback = function(v)
                                                pinsState.Value = copy(v)
                                                loadPins()
                                                if K._quickRefresh then
                                                        K._quickRefresh()
                                                end
                                        end,
                                })
                        end)
                end
        end
        local bar = Instance.new("Frame")
        bar.Name = "QuickBar"
        bar.AnchorPoint = Vector2.new(0.5, 1)
        bar.Position = UDim2.new(0.5, 0, 1, -14)
        bar.Size = UDim2.fromOffset(320, 44)
        bar.BackgroundColor3 = Color3.fromRGB(11, 11, 15)
        bar.BackgroundTransparency = 0.18
        bar.BorderSizePixel = 0
        bar.ZIndex = 80
        bar.Parent = RootGui
        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 12)
        bc.Parent = bar
        local layout = Instance.new("UIListLayout")
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.Padding = UDim.new(0, 6)
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Parent = bar
        self._quickGui = bar
        makeDraggable(bar, bar)
        local function refresh()
                for _, c in ipairs(bar:GetChildren()) do
                        if c:IsA("GuiObject") then
                                c:Destroy()
                        end
                end
                local count = 0
                for _, control in ipairs(K.Opts) do
                        if pinned[control.Path] and count < 6 then
                                count = count + 1
                                local b = Instance.new("TextButton")
                                b.Size = UDim2.fromOffset(148, 34)
                                b.BackgroundColor3 = control.Kind == "Toggle" and control.Value and Color3.fromRGB(109, 72, 220) or Color3.fromRGB(30, 30, 42)
                                b.BorderSizePixel = 0
                                b.AutoButtonColor = false
                                b.ZIndex = 81
                                b.TextColor3 = Color3.new(1, 1, 1)
                                b.TextSize = 11
                                b.Font = Enum.Font.GothamBold
                                b.TextWrapped = true
                                local val = control.Value
                                if control.Kind == "Toggle" then
                                        val = val and "On" or "Off"
                                elseif control.Kind == "Slider" and control.Log then
                                        val = fmtNum(val)
                                elseif type(val) == "table" then
                                        val = table.concat(val, ", ")
                                end
                                b.Text = control.Name .. "\n" .. tostring(val)
                                b.Parent = bar
                                local corner = Instance.new("UICorner")
                                corner.CornerRadius = UDim.new(0, 8)
                                corner.Parent = b
                                b.Activated:Connect(function()
                                        if control.Kind == "Toggle" then
                                                control:Set(not control.Value)
                                        elseif control.Kind == "Dropdown" and not control.Multi then
                                                local opts = control.Options or {}
                                                local idx = table.find(opts, control.Value) or 0
                                                control:Set(opts[idx % #opts + 1])
                                        elseif control.Kind == "Slider" then
                                                local step = control.Step or 1
                                                local nextValue = (tonumber(control.Value) or 0) + step * 10
                                                if control.Max and nextValue > control.Max then
                                                        nextValue = control.Min or 0
                                                end
                                                control:Set(nextValue)
                                        end
                                end)
                        end
                end
                bar.Visible = count > 0 and K.QuickDefaults.hud ~= false
                bar.Size = UDim2.fromOffset(math.max(160, count * 154 + 12), 44)
        end
        self._quickRefresh = refresh
        refresh()
        UserInputService.InputBegan:Connect(function(input, processed)
                if processed then
                        return
                end
                for path, key in pairs(self.QuickDefaults.keys or {}) do
                        if input.KeyCode == Enum.KeyCode[key] then
                                local control = self.ByPath[path]
                                if control and control.Kind == "Toggle" then
                                        control:Set(not control.Value)
                                end
                        end
                end
        end)
end
function K:ConfigTab()
        if Win then
                local res = callTry(Win, { "SettingsTab", "AddSettingsTab", "ConfigTab" }, { { "SYSTEM" }, { { Title = "Settings", Group = "SYSTEM" } }, {} })
                if res then
                        return res
                end
        end
        return nil
end
function K:Float()
        if self._floatGui then
                return
        end
        local b = Instance.new("TextButton")
        b.Name = "Float"
        b.AnchorPoint = Vector2.new(1, 1)
        b.Position = UDim2.new(1, -16, 1, -72)
        b.Size = UDim2.fromOffset(46, 46)
        b.BackgroundColor3 = Color3.fromRGB(11, 11, 15)
        b.BackgroundTransparency = 0.12
        b.BorderSizePixel = 0
        b.Text = "S"
        b.TextColor3 = Color3.new(1, 1, 1)
        b.TextSize = 20
        b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        b.ZIndex = 90
        b.Parent = RootGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = b
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(167, 139, 250)
        stroke.Thickness = 1.2
        stroke.Parent = b
        self._floatGui = b
        makeDraggable(b, b)
        local moved = false
        local downAt = 0
        b.InputBegan:Connect(function()
                moved = false
                downAt = os.clock()
        end)
        b.InputChanged:Connect(function()
                moved = true
        end)
        b.Activated:Connect(function()
                if moved and os.clock() - downAt > 0.35 then
                        return
                end
                K.open = not K.open
                if Win then
                        if type(Win.Toggle) == "function" then
                                pcall(function()
                                        Win:Toggle()
                                end)
                        elseif type(Win.ToggleWindow) == "function" then
                                pcall(function()
                                        Win:ToggleWindow()
                                end)
                        elseif type(Win.SetVisible) == "function" then
                                pcall(function()
                                        Win:SetVisible(K.open)
                                end)
                        elseif WinGui then
                                WinGui.Enabled = K.open
                        end
                end
        end)
end
function K:Destroy()
        if self._dialog then
                pcall(function()
                        self._dialog:Destroy()
                end)
        end
        if Win and type(Win.Destroy) == "function" then
                pcall(function()
                        Win:Destroy()
                end)
        end
        if WinGui then
                pcall(function()
                        WinGui:Destroy()
                end)
        end
        pcall(function()
                RootGui:Destroy()
        end)
        if genv.SphinxSAEGui == RootGui then
                genv.SphinxSAEGui = nil
        end
end
function K:Finish()
        self.busy = true
        for _, control in ipairs(self.Opts) do
                if control.Kind == "Toggle" or control.Kind == "Dropdown" or control.Kind == "Slider" or control.Kind == "Input" then
                        if control.Callback then
                                pcall(control.Callback, control.Value)
                        end
                        for _, fn in ipairs(control.ls or {}) do
                                pcall(fn, control.Value)
                        end
                end
        end
        updateAllWhen()
        if self._quickRefresh then
                self._quickRefresh()
        end
        self.ready = true
        task.delay(2.5, function()
                K.busy = false
        end)
        W.Notify("Sphinx", "Loaded", "ok")
end
local y = { W, function()
        return ""
end }
      local u = {};
      pcall(makefolder, "ChilliLibrary");
      local A, G, f = 49, 0, 0;
      local h, x = os.clock(), {};
      local function D(j, S)
        pcall(writefile, "ChilliLibrary/SAE_LoadPart.txt", j);
        local Q, m = xpcall(S, function (S)
          return tostring(S) .. " | " .. tostring(debug.traceback()):sub(1, 400);
        end);
        if not (Q) then
          x[#x + 1] = j .. ": " .. tostring(m);
        end;
        G += 1;
        Q = math.floor(G / A * 9);
        if Q > f then
          f = Q;
          pcall(getgenv().SphinxHubLoadStep, Q);
          h = os.clock();
        end;
        if os.clock()- h > 0.05 then
          task.wait();
          h = os.clock();
        end;
      end;
      local A = game;
      local function G(f)
        return A:GetService(f);
      end;
      local f = G("Players");
      local h = G("ReplicatedStorage");
      local j = G("RunService");
      u[61] = j;
      local j = G("TeleportService");
      local S = G("HttpService");
      local Q = f.LocalPlayer;
      u[1] = Q;
      local Q = h:WaitForChild("Packages"):WaitForChild("Networking");
      u[39] = Q;
      local Q = Vector3.new;
      u[28] = Q;
      local Q = CFrame.new;
      u[27] = Q;
      local Q = Vector3.new(0.0, 0.0, 0.0);
      u[33] = Q;
      local Q = u[61].Heartbeat;
      local m = getgenv and getgenv() or _G;
      if m.SphinxHubSaeCleanup then
        pcall(m.SphinxHubSaeCleanup);
      end;
      local L, g, T = true, {}, {cleanup = {}, agFlash = function ()
      end };
      u[56] = L;
      u[20] = T;
      local function L(T, n)
        local B = T:Connect(n);
        g[#g + 1] = B;
        return B;
      end;
      u[23] = function ()
        return Q:Wait();
      end;
      local function T(n, B)
        local i = Instance.new(n);
        i.Name = S:GenerateGUID(false):gsub("-", ""):sub(1, 14);
        for n, C in next, B, nil do
          if n ~= "Parent" then
            i[n] = C;
          end;
        end;
        i.Parent = B.Parent;
        return i;
      end;
      local n = {Egg = "Client.EggState", Assets = "Data.Assets", Mut = "Shared.Modules.Mutations", Save = "Shared.Save", Cycle = "Shared.Util.AreaEggCycle", Wall = "Client.AreaEggResetWall", Plot = "Client.PlotState", Rec = "Shared.Util.EggRecords", Fuse = "Shared.Util.FuseKernel", Bases = "Data.Bases", Tread = "Data.Treadmills", Trails = "Data.Trails", Gears = "Data.Gears", Areas = "Data.Areas", Wisp = "Data.WispQuests", Cat = "Shared.Modules.ButterflyCatalog", Fmt = "Packages.FormatNumber.Simple"};
      local B = setmetatable({}, {__index = function (i, C)
        local F = h; for E in n[C]:gmatch("[^.]+") do
          F = F and (F:FindFirstChild(E));
        end; local n, E = pcall(require, F); if n then
          if E then
            rawset(i, C, E); return E;
          end;
        end;
      end });
      u[34] = B;
      u[9] = function (n, ...)
        local B = u[39];
        local i = B:FindFirstChild(n);
        if not i then
          return false;
        end;
        local n = coroutine.running();
        local B = table.pack(...);
        local C, F;
        local E = false;
        local function V(J)
          if C then
            return;
          end;
          C = J or { false, "timeout", n = 2};
          if J then
            if F then
              task.cancel(F);
            end;
          end;
          if E then
            task.spawn(n);
          end;
        end;
        task.spawn(function ()
          V(table.pack(pcall(i.InvokeServer, i, table.unpack(B, 1, B.n))));
        end);
        if not C then
          F, E = task.delay(15, V), true;
          coroutine.yield();
        else
        end;
        local n, B, i = table.unpack, C, C.n;
        return n(B, 1, i);
      end;
      local function n(B, ...)
        local i = u[39];
        local C = i:FindFirstChild(B);
        if C then
          pcall(C.FireServer, C, ...);
        end;
      end;
      u[22] = function (B, i, ...)
        local C = u[34];
        local F = C[B];
        if F then
          if not (F[i]) then
            return nil;
          end;
        else
          return nil;
        end;
        local B, C, E = pcall(F[i], ...);
        if B then
          return C, E;
        end;
        return nil;
      end;
      u[8] = function ()
        local B = u[1];
        local i, C = B.Character;
        if i then
          B = u[1];
          C = B.Character:FindFirstChildOfClass("Humanoid");
        else
          C = i;
        end;
        return C;
      end;
      u[15] = function ()
        local B = u[1];
        local i, C = B.Character;
        if i then
          B = u[1];
          C = B.Character:FindFirstChild("HumanoidRootPart");
        else
          C = i;
        end;
        return C;
      end;
      local function B()
        local i = u[8];
        local C = i();
        local i, F = C ~= nil and C.Health > 0;
        if i then
          C = u[15];
          F = C() ~= nil;
        else
          F = i;
        end;
        return F;
      end;
      local function i()
        return workspace:GetServerTimeNow();
      end;
      u[32] = function ()
        local C, C, C, F = u[1], u[1], pcall(u[1].GetNetworkPing, u[1]);
        return C and math.clamp(tonumber(F) or 0.2, 0, 1) or 0.2;
      end;
      local C;
      u[13] = C;
      u[26] = function (C)
        local F = u[15];
        local E = F();
        if E then
          if E.Anchored then
            F = u[20];
            if (F.hold or 0) == 0 then
              if not (u[13](function ()
                local E = u[56]; return E;
              end)) then
                return;
              end;
            end;
          end;
        else
          return;
        end;
        F = u[15];
        local E = F();
        if not E then
          return;
        end;
        pcall(function ()
          E.CFrame = C; local C = u[33];E.AssemblyLinearVelocity = C;C = u[33];E.AssemblyAngularVelocity = C;
        end);
      end;
      u[44] = function ()
        local C = u[8];
        local F = C();
        return math.max(F and F.WalkSpeed or 16, 16);
      end;
      u[54] = function (...)
        local C, F = {...}, workspace:FindFirstChild("World") or workspace:FindFirstChild("__OBJECTS");
        for E, E in ipairs(C) do
          F = F and (F:FindFirstChild(E));
        end;
        return F;
      end;
      local C;
      u[24] = function ()
        if not (C and C.Parent) then
          local F = u[54];
          local E = F("Areas", "SeparationLine");
          C = E and E:IsA("BasePart") and E or nil;
        end;
        local F, E = C and C.Position;
        if F then
          E = F;
        else
          local C = u[28];
          E = (C(552.2, 67.67, 0));
        end;
        return E;
      end;
      u[47] = function ()
        local C = u[54];
        local F = C("Machines", "RiftMachine", "Rift", "Meshes/VoidPortal_Cube.003");
        local E, V = F and (F:IsA("BasePart"));
        if E then
          C = nil;
          C, V = u[28], F.CFrame:PointToWorldSpace(u[28](- 26.776, 1.75, 18.665));
        else
          V = E;
        end;
        E = nil;
        if V then
          E = V;
        else
          F = u[28];
          E = (F(528.7, 70.57, - 364.11));
        end;
        return E;
      end;
      u[16] = function (C)
        local F, F = u[24], C.X < u[24]().X and C.Y < 1000;
        return F;
      end;
      u[66] = function ()
        local C = u[22];
        local F = C("Plot", "ResolvePlot");
        if type(F) == "table" then
          if F.PlotFolder then
            return F;
          end;
        end;
      end;
      local function C(F, E)
        pcall(firetouchinterest, F, E, 0);
        pcall(firetouchinterest, F, E, 1);
      end;
      u[29] = function ()
        local F, F = u[1], tonumber(u[1]:GetAttribute("RagdollEndTime")) or 0;
        return F > i();
      end;
      u[75] = function (F, ...)
        local E = u[9];
        local V, J = E(F, ...);
        return V and J ~= false;
      end;
      local function F(E)
        E = math.max(math.floor(E), 0);
        return E >= 3600 and ("%dh %02dm"):format(E // 3600, E % 3600 // 60) or ("%dm %02ds"):format(E // 60, E % 60);
      end;
      local E, V = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Cosmic", "Secret", "Eternal", "Divine"}, {};
      for J = #E, 1, - 1 do
        V[#V + 1] = E[J];
      end;
      local J, o = {Scrambled = "Scrambled", Golden = "Golden", Rainbow = "Rainbow", Silver = "Silver", Sakura = "Bloom", GreatBloom = "Spirit Bloom", Boss = "Fractured", Enchanted = "Enchanted", Monstrous = "Parasite", Nitro = "Nitro", Spectral = "Spectral", Alien = "Abducted", Musical = "Musical", DarkMatter = "Dark Matter", Thunderous = "Thunderous", Blacklisted = "Blacklisted", Copper = "Copper", Maple = "Maple", Arctic = "Arctic", Frostbite = "Frostbite", Aurora = "Aurora", Wanted = "Wanted"}, {"K", "M", "B", "T", "Qa", "Qi"};
      local function P(M)
        M = tonumber(M) or 0;
        local X = 0;
        while M >= 1000 and X < #o do
          M, X = M / 1000, X + 1;
        end;
        local p, w = X == 0 and tostring(math.floor(M));
        if p then
          w = p;
        else
          local p, e = string.format, M < 10 and "%.2f" or M < 100 and "%.1f";
          w = p(e or "%.0f", M);
        end;
        return w .. (o[X] or "");
      end;
      local function M(X)
        local p = u[34];
        local w = p.Assets;
        return w and w.Directory and w.Directory[X];
      end;
      local function X(p)
        local w = M(p);
        p = w and w.Rarity;
        return p and tonumber(p.RarityNumber or p.Rank) or 0;
      end;
      u[74] = function (p)
        local w = M(p);
        return w and w.DisplayName or tostring(p);
      end;
      local function p(w)
        local e, v = {}, {};
        local function b(U)
          if type(U) == "string" then
            if U ~= "" then
              if U ~= "Normal" then
                if U ~= "None" then
                  if not (v[U]) then
                    v[U] = true;
                    e[#e + 1] = U;
                  end;
                end;
              end;
            end;
          end;
        end;
        b(w.BaseMutation);
        if type(w.Mutations) == "table" then
          for U, I in next, w.Mutations, nil do
            b(type(U) == "string" and I == true and U or I);
          end;
        end;
        return e, v;
      end;
      local function w(e, v, b)
        local U = M(e);
        if not (U) then
          return 0;
        end;
        v = tonumber(v) or 1;
        local I, r = v > 5 and (v / 5) ^ 1.2 * 19.637875755794113 or v ^ 1.85, u[34];
        local v = r.Mut;
        e, r = pcall(function ()
          return v.EarningsFor(b or {});
        end);
        return (tonumber(U.EarningRate) or 0) * I * (e and tonumber(r) or 1);
      end;
      local function e(v, b)
        b = b or v.AssetCategory or v.Category;
        local U, I = p(v);
        local r = v.AssetScale or v.Scale;
        local c, z = {cat = b, r = X(b), v = w(b, r, U), s = tonumber(r) or 1, m = U, ms = I}, u[74];
        c.n = z(b);
        c.a = v.AreaId;
        return c;
      end;
      local v = {};
      vm_append(v, 0, Color3.fromRGB(190, 196, 220), Color3.fromRGB(120, 230, 140), Color3.fromRGB(110, 170, 255), Color3.fromRGB(190, 130, 255), Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 120, 150), Color3.fromRGB(110, 235, 255), Color3.fromRGB(240, 240, 255), Color3.fromRGB(255, 150, 90), Color3.fromRGB(255, 230, 140));
      local function b(U)
        local I = M(U);
        local r = I and I.Rarity and I.Rarity.Color;
        return (typeof(r) == "Color3" and select(3, r:ToHSV()) or 0) > 0.55 and r or v[math.clamp(X(U), 1, 10)];
      end;
      local U = {money = "rbxassetid://119640363267627", night = "rbxassetid://123238464128459", egg = "rbxassetid://97499770821177", pet = "rbxassetid://112223455192501", scrambled = "rbxassetid://91260564167870", tread = "rbxassetid://137134884810647", essence = "rbxassetid://114750647204247", net = "rbxassetid://131116540264095", Golden = "rbxassetid://98126365702697", Purple = "rbxassetid://121235713836098", Blue = "rbxassetid://89995151383384", Green = "rbxassetid://107744695034799", star = "rbxassetid://79133579432887", timer = "rbxassetid://132534369464516", check = "rbxassetid://104873662023098", arrow = "rbxassetid://94178052551280", trap = "rbxassetid://113747761726323", pin = "rbxassetid://74684257299345", wisp = "rbxassetid://115565045229337", wisp3 = "rbxassetid://135449361680117", potion = "rbxassetid://98847011195862", luck = "rbxassetid://108988481469824", x2 = "rbxassetid://128234882192727", medal = "rbxassetid://116272961700800", trophy = "rbxassetid://119210375463488", spectral = "rbxassetid://108054256583165", fractured = "rbxassetid://74755693699202", scramble = "rbxassetid://134710848063255", nitro = "rbxassetid://134287739122547"};
      u[67] = function ()
        local I = u[34];
        local r = I.Save;
        local I, c = pcall(function ()
          return r.Peek();
        end);
        return I and type(c) == "table" and c or nil;
      end;
      local I = {k = 1000, m = 1000000, b = 1000000000, t = 1000000000000, qa = 1000000000000000, qi = 1000000000000000000, sx = 1.0E21, sp = 1.0E24, oc = 1.0E27, no = 1.0E30, dc = 1.0E33};
      local function r(c)
        local z = u[1];
        local Y = z:FindFirstChild("leaderstats");
        z = Y and (Y:FindFirstChild(c));
        z = z and z.Value;
        if type(z) ~= "string" then
          return tonumber(z);
        end;
        Y, c = z:gsub("[^%w%.]", ""):match("^([%d%.]+)(%a*)");
        return tonumber(Y) and tonumber(Y) * (c == "" and 1 or I[c:lower()] or 0);
      end;
      u[18] = function ()
        local I, c = pcall(function ()
          local z = u[34]; return z.Egg.ReadFieldEggs();
        end);
        return I and type(c) == "table" and c.Records or {};
      end;
      local function I()
        local c = u[1];
        return c:FindFirstChildOfClass("Backpack");
      end;
      local function c()
        local z, Y = pcall(function ()
          local t, s = u[34], u[1]; return t.Egg.ReadOwnerEggs(s.UserId);
        end);
        return z and type(Y) == "table" and Y or {};
      end;
      local z, Y = 0, 99;
      local function t()
        local s = os.clock();
        if s- z < 0.2 then
          local k, K = Y, s- z;
          return k- K;
        end;
        local k = i();
        z = s;
        s = u[22];
        if s("Cycle", "IsNightPhase", k) then
          Y = 0;
          return 0;
        else
          local z = u[22];
          if z("Wall", "IsSealed") then
            Y = 0;
            return 0;
          end;
        end;
        s = u[22];
        local z = s("Cycle", "NextResetTime", k);
        Y = z and z- 10- k or 99;
        k = Y;
        return k;
      end;
      local z = {"None"};
      for Y, Y in next, J, nil do
        z[#z + 1] = Y;
      end;
      table.sort(z, function (Y, s)
        return Y == "None" or s ~= "None" and Y < s;
      end);
      local function Y(s, k)
        if s then
          if #s == 0 then
            return nil;
          end;
        else
          return nil;
        end;
        local K = {};
        for l, l in ipairs(s) do
          K[k and k[l] or l] = true;
        end;
        return K;
      end;
      local s, k = {}, {None = "None"};
      for K, l in ipairs(E) do
        s[l] = K;
      end;
      for K, l in next, J, nil do
        k[l] = K;
      end;
      u[70] = function (K, l)
        if K.rar then
          if not (K.rar[l.r]) then
            return false;
          end;
        end;
        if K.sp then
          local d, Z, O = K.sp, l.n;
          if Z then
            O = Z;
          else
            local Z = u[74];
            O = Z(l.cat);
          end;
          if not (d[O]) then
            return false;
          end;
        end;
        if K.no then
          local d, Z, O = K.no, l.n;
          if Z then
            O = Z;
          else
            local Z = u[74];
            O = Z(l.cat);
          end;
          if d[O] then
            return false;
          end;
        end;
        local d = K.rmin and K.rmin[l.r];
        if l.v < (d or K.minV or 0) then
          return false;
        elseif K.maxV then
          if l.v >= K.maxV then
            return false;
          end;
        end;
        if K.mut then
          if #l.m == 0 then
            return K.mut.None == true;
          end;
          for d, d in ipairs(l.m) do
            if K.mut[d] then
              return true;
            end;
          end;
          return false;
        end;
        return true;
      end;
      local K = W.Window({Title = "Sphinx", Game = A.GameId ~= 0 and A.GameId or A.PlaceId, Key = Enum.KeyCode.LeftControl});
      m.SphinxHubSaeCleanup = function ()
        u[56] = false;
        local l = u[20];
        for d, d in ipairs(l.cleanup) do
          pcall(d);
        end;
        for l, l in ipairs(g) do
          pcall(l.Disconnect, l);
        end;
        pcall(K.Destroy, K);
        m.SphinxHubSaeCleanup = nil;
      end;

      D("00_core#1", function ()
        local l, d, Z = {}, {}, {}; for O, R in next, J, nil do
          d[R] = O;
        end; for O, R in ipairs(E) do
          Z[R] = O;
        end; local function O(R)
          if l[R] == nil then
            local a = h:FindFirstChild("Assets") and h.Assets:FindFirstChild("UI") and h.Assets.UI:FindFirstChild("RarityGradients"); local N = a and (a:FindFirstChild(R));l[R] = N and (N:IsA("UIGradient") and N or N:FindFirstChild("RarityGradient") or N:FindFirstChildWhichIsA("UIGradient", true)) or false;
          end; return l[R] or nil;
        end; function K.OptStyle(l, R)
          local a = tostring(l):gsub("^%d+ %- ", ""):gsub("%s*%b()$", "");R = tostring(R or ""):lower(); if R:find("zone") then
            return;
          elseif R:find("area") then
            return;
          elseif R:find("spot") then
            return;
          elseif R:find("snowflake") then
            return;
          end; if Z[a] then
            return {grad = O(a), col = v[Z[a]]};
          end; local v, l = d[a]; if v then
            a = u[22];l = (a("Mut", "Get", v));
          else
            l = v;
          end;v = type(l) == "table" and (l.IconAssetId and "rbxassetid://" .. tostring(l.IconAssetId) or l.EggIcon); if v then
            return {img = v};
          end;
        end;
      end);
      local v = {};
      local function l(d, Z)
        v[d] = Z;
      end;
      L(Q, function ()
        if next(v) then
          local d = v;v = {}; for v, v in next, d, nil do
            pcall(v);
          end;
        end;
      end);
      u[20].press = function (v)
        return v.UserInputType == Enum.UserInputType.MouseButton1 or v.UserInputType == Enum.UserInputType.Touch;
      end;
      u[20].log = {};
      u[11] = function (v, d)
        local Z, O = u[20], u[20];
        Z.noteAt = os.clock();
        O.status = v;
        O = u[20];
        if O.lastNote ~= v then
          Z = u[20];
          Z.lastNote = v;
          local R, a = u[20];
          a, R.log[#u[20].log + 1] = u[20], ("%.1f %s"):format(os.clock(), tostring(v));
          a = u[20];
          if #a.log > 40 then
            table.remove(u[20].log, 1);
          end;
        end;
        Z, O = u[20], u[20];
        Z.warned = O.warned or {};
        if d == "warn" or d == "err" then
          if not (K.open) then
            O, Z = u[20], os.clock()- (u[20].warned[v] or - 1000000000);
            if Z > 60 then
              local d = u[20];
              d.warned[v] = os.clock();
              W.Notify("Sphinx", v);
            end;
          end;
        end;
      end;
      local function v(d, Z)
        W.Notify(d, Z);
      end;
      local function d(Z, O)
        return function (R)
          l(Z, function ()
            O:Set(R);
          end);
        end;
      end;
      local function Z(O, R, a)
        l(O, function ()
          for O, N in next, a, nil do
            R:Set(O, N);
          end;
        end);
      end;
      local function O()
        local R = u[20];
        if R.poke then
          local R = u[20];
          R.poke();
        end;
      end;

      D("00_core#2", function ()
        local R = {};pcall(function ()
          local a = u[34]; for N, _ in next, a.Assets.Directory, nil do
            N = type(_) == "table" and _.Rarity;_ = N and tonumber(N.RarityNumber or N.Rank); if _ then
              R[_] = R[_] or tostring(N.DisplayName or N._id or _);
            end;
          end;
        end); if not (next(R)) then
          for a, N in ipairs(E) do
            R[a] = N;
          end;
        end; local a = u[20];a.AREAS = {"Forest", "Desert", "Snow", "Lake", "Jungle", "Volcano", "Prehistoric", "Stormlands", "Cosmic", "Abyss Ocean", "Cherry Blossom", "Light Dark", "Titan Temple", "Enchanted Forest", "Alien", "Tundra"}; local a = u[20];a.allAreas = function (a)
          local N = u[20]; for _, _ in ipairs(N.AREAS) do
            if _ ~= "Alien" then
              if _ ~= "Stormlands" then
                if _ ~= "Tundra" then
                  if not (table.find(a, _)) then
                    return false;
                  end;
                end;
              end;
            end;
          end; return true;
        end; local a, N, _ = u[20], u[20], u[20];a.RANY = {"Any"};N.RNUM = {};_.RIDX = {};a = #E + 2; for qw = 1, a, 1 do
          if R[qw] then
            _, N = u[20];N, _.RANY[#u[20].RANY + 1] = u[20], R[qw]; local a, _ = u[20];_, a.RNUM[#u[20].RNUM + 1] = u[20], qw .. " - " .. R[qw];_ = u[20];_.RIDX[R[qw]] = qw;a = u[20];a.RIDX[qw .. " - " .. R[qw]] = qw;
          end;
        end; local R; local a = u[20];a.eggList = function ()
          if R then
            local a = R; return a;
          end; local a, _ = {}, {};pcall(function ()
            local qw = u[34]; for Hw, yw in next, qw.Assets.Directory, nil do
              local qw = type(yw) == "table" and yw.Rarity; local Ww = qw and tonumber(qw.RarityNumber or qw.Rank); if Ww then
                a[#a + 1] = {n = tostring(yw.DisplayName or Hw), r = Ww, rn = tostring(qw.DisplayName or qw._id or Ww), c = tostring(Hw)};
              end;
            end;
          end);table.sort(a, function (qw, Hw)
            return qw.r > Hw.r or qw.r == Hw.r and qw.n < Hw.n;
          end);R = {}; for qw, Hw in ipairs(a) do
            qw = Hw.n .. " [" .. Hw.rn .. "]";qw = if _[qw] then qw .. " (" .. Hw.c .. ")" else qw;_[qw] = true;Hw = R;Hw[#Hw + 1] = qw;
          end;_ = R; return _;
        end;N = u[20];N.nostat = {Set = function ()
        end, Icon = function ()
        end }; local R = u[20];R.minRar = function (R)
          local a = u[20]; local N = a.RIDX[tostring(R)]; if not (N) then
            return nil;
          end;a = {}; for R = N, 12, 1 do
            a[R] = true;
          end; return a;
        end; local R = u[20];R.maxRar = function (R)
          local a = u[20]; local N = a.RIDX[tostring(R)]; if not (N) then
            return nil;
          end;R = {}; for a = 1, N, 1 do
            R[a] = true;
          end; return R;
        end; local R = u[20];R.names = function (R)
          local a; for N, N in ipairs(type(R) == "table" and R or {}) do
            a = a or {};a[tostring(N):gsub(" %(.-%)$", ""):gsub(" %[[^%]]*%]$", "")] = true;
          end; return a;
        end;
      end);
      local R = {};
      u[25] = R;
      local function R(a, N, _, qw, Hw, yw, Ww)
        local uw = u[25];
        uw[_] = qw or false;
        local function uw(Aw)
          local Gw = u[25];
          Gw[_] = Aw;
          if Hw then
            Hw(Aw);
          end;
          O();
        end;
        return a:Toggle(N, qw, uw, yw, Ww);
      end;
      local function a(N, _, qw, Hw, yw, Ww, uw, Aw, Gw)
        local fw = u[25];
        fw[qw] = yw;
        local function fw(hw)
          local xw = u[25];
          xw[qw] = hw;
          if Ww then
            Ww(hw);
          end;
          O();
        end;
        return N:Dropdown(_, Hw, yw, fw, uw, Aw, Gw);
      end;
      local function N(_, qw, Hw, yw)
        local function yw(Ww, uw)
          if not (Ww) then
            return nil;
          end;
          local Aw, Gw = pcall(Ww, uw);
          return Aw and Gw or nil;
        end;
        return _, function (_)
          if _ then
            local Ww, uw = setmetatable, {__index = function (Aw, Aw)
              return yw(qw, Aw);
            end };
            _.Icons = Ww({}, uw);
            if Hw then
              Ww, uw = setmetatable, {__index = function (qw, qw)
                return yw(Hw, qw);
              end };
              _.Notes = Ww({}, uw);
            end;
          end;
          return _;
        end;
      end;
      local function _(qw, Hw, yw, Ww, uw, Aw, Gw, fw, hw, xw, Dw)
        local jw = u[25];
        jw[yw] = Gw == "log" and W.s2v(Aw) or Aw;
        local function jw(Sw)
          local Qw = u[25];
          Qw[yw] = Sw;
          if hw then
            hw(Sw);
          end;
        end;
        return qw:Slider(Hw, Ww, uw, Aw, jw, Gw, fw, xw, Dw);
      end;
      local qw, Hw = {};
      u[4] = Hw;
      local function Hw(yw)
        yw.at, yw.tok, yw.i = yw.at or 0, 0, #qw + 1;
        qw[yw.i] = yw;
        return yw;
      end;
      u[20].poke = function ()
        for yw, yw in ipairs(qw) do
          if yw.info then
            if not (yw.busy) then
              yw.at = 0;
            end;
          end;
        end;
      end;
      local function yw(Ww)
        Ww.tok = Ww.tok + 1;
        Ww.at = 0;
      end;
      local Ww = os.clock();
      L(u[1].CharacterAdded, function ()
        Ww = os.clock();
      end);
      local uw, Aw = {on = false }, {stolen = 0, last = "-", placed = 0, hatched = 0};
      u[46] = Aw;
      u[21] = function (Aw)
        local Gw, fw = uw.on;
        if Gw then
          local hw, xw = Aw == nil;
          if hw then
            local Dw = u[20];
            xw = not Dw.rag;
          else
            xw = hw;
          end;
          fw = xw or uw.uid == Aw;
        else
          fw = Gw;
        end;
        return fw;
      end;
      task.spawn(function ()
        local Aw = u[34]; local Gw = Aw.Egg; if Gw then
          if Gw.CarryChanged then
            L(Gw.CarryChanged, function (Aw)
              if type(Aw) == "table" then
                uw.on = Aw.IsCarrying == true;uw.uid = Aw.Uid;
              end;
            end);
          end;
        end;
      end);
      u[53] = function (uw, Aw, Gw)
        local fw = u[20];
        if fw.ready then
          local hw = u[20];
          hw.ready(Aw);
        end;
        if Gw then
        else
          fw = u[44];
          Gw = fw() * 0.92;
        end;
        fw = u[15];
        local hw, xw = fw(), u[20];
        if xw.hideTread then
          if hw then
            fw = u[47];
            if (uw- fw()).Magnitude < 30 then
              local Dw = u[20];
              Dw.hideTread((uw- hw.Position).Magnitude / Gw + 2);
            end;
          end;
        end;
        hw, xw = os.clock, 1 / 0;
        local Dw, jw, Sw = hw(), false, 0.016666666666666666;
        while Aw() do
          fw = u[15];
          hw = fw();
          if not hw then
            return false;
          end;
          if hw.Anchored then
            if not (u[13](Aw)) then
              return false;
            end;
          end;
          local Aw = uw- hw.Position;
          if Aw.Magnitude < 3 then
            local fw, Qw = u[26], u[27];
            fw(Qw(uw) * hw.CFrame.Rotation);
            return true;
          end;
          if Aw.Magnitude < xw- 3 then
            xw, Dw = Aw.Magnitude, os.clock();
          else
            local uw, fw = os.clock()- Dw > 4;
            if uw then
              local xw = u[20];
              fw = xw.respawn;
            else
              fw = uw;
            end;
            if fw then
              local fw, fw = u[20], os.clock()- (u[20].respawnAt or - 99);
              if fw < 10 then
                return false;
              end;
              uw = u[11];
              uw("Stuck in place, resetting the character");
              fw = u[20];
              fw.respawn();
              return false;
            elseif os.clock()- Dw > 1 then
              if jw then
              else
                local uw = u[9];
                uw("RF/Treadmill/AskDoff");
                local uw, fw, xw = u[26], u[27], u[47];
                uw(fw(xw() + u[28](0, 3, 0)));
                jw = true;
              end;
            else
            end;
          end;
          local uw, fw = u[26], u[27];
          uw(fw(hw.Position + Aw.Unit * math.min(Gw * Sw, Aw.Magnitude)) * hw.CFrame.Rotation);
          uw = nil;
          uw, Sw = u[23], math.clamp(u[23](), 0.004166666666666667, 0.05);
        end;
        return false;
      end;
      u[13] = function (uw)
        for Aw = 1, 4, 1 do
          Aw = u[15];
          local Gw = Aw();
          if not Gw then
            return false;
          end;
          if not (Gw.Anchored) then
            Aw = u[20];
            if not (Aw.onAdmin) then
              return true;
            end;
          end;
          Aw = u[20];
          local fw, hw = Aw.onAdmin, u[9];
          local xw, Dw, jw = hw("RF/Treadmill/AskDoff");
          hw = u[20];
          hw.onAdmin = false;
          if fw and not Gw.Anchored then
            Aw = os.clock() + 0.4;
            while os.clock() < Aw and (uw()) do
              hw = u[23];
              hw();
            end;
            return uw();
          end;
          if xw then
            if Dw == false then
              if not (tostring(jw):lower():find("wait")) then
                pcall(function ()
                  Gw.Anchored = false;
                end);
              end;
            end;
          end;
          jw, Aw = u[32], os.clock() + 0.6 + u[32]() * 2;
          while Gw.Parent and Gw.Anchored and os.clock() < Aw and (uw()) do
            fw = u[23];
            fw();
          end;
          if not (uw()) then
            return false;
          end;
        end;
        uw = u[15];
        local Aw = uw();
        return Aw ~= nil and not Aw.Anchored;
      end;
      u[14] = function (uw, Aw)
        local Gw = u[20];
        if Gw.inFuse then
          local fw = u[20];
          if fw.inFuse() then
            local fw = u[20];
            if not (fw.leaveFuse()) then
              return false;
            end;
          end;
        end;
        Gw = u[1];
        local fw = Gw:GetAttribute("InEnchantedTree");
        Gw = nil;
        if fw then
          local hw = u[20];
          Gw = hw.leaveTree;
        else
          Gw = fw;
        end;
        if Gw then
          fw = u[11];
          fw("Leaving the Enchanted Tree");
          local hw = u[20];
          hw.leaveTree();
          hw = os.clock() + 3;
          while true do
            local xw, Dw = os.clock() < hw and uw();
            if xw then
              local hw = u[1];
              Dw = (hw:GetAttribute("InEnchantedTree"));
            else
              Dw = xw;
            end;
            if not Dw then
              break;
            end;
            xw = u[23];
            xw();
          end;
        end;
        fw = u[15];
        local hw, xw = fw(), u[47];
        fw = xw();
        if not (hw) then
          return false;
        end;
        Gw = u[20];
        if Gw.hideTread then
          if not (Aw) then
            xw = u[16];
            if xw(hw.Position) then
              local Dw = u[20];
              Dw.hideTread(3);
            end;
          end;
        end;
        Gw, xw = not Aw;
        if Aw then
          xw = Gw;
        else
          local Dw = u[16];
          xw = Dw(hw.Position);
        end;
        if xw and (hw.Position- fw).Magnitude > 69 then
          Gw = u[11];
          Gw("Moving to the safe zone");
          local Gw, xw = u[53], u[28];
          if not (Gw(fw + xw(0, 3, 0), uw, 250)) then
            return false;
          end;
          Gw = os.clock() + 0.25;
          while os.clock() < Gw and (uw()) do
            Aw = u[15];
            hw = Aw();
            if hw then
              xw = u[33];
              hw.AssemblyLinearVelocity = xw;
            end;
            local uw = u[23];
            uw();
          end;
        end;
        return true;
      end;
      local function uw(Aw, Gw)
        if not (u[13](Gw)) then
          return false;
        end;
        local fw = u[15];
        local hw = fw();
        if not (hw) then
          return false;
        end;
        fw = u[16];
        if fw(hw.Position) then
          local xw = u[16];
          if not (xw(Aw)) then
            local xw = u[14];
            if not (xw(Gw)) then
              return false;
            end;
          end;
        else
          if hw.Position.Y > 1000 then
            local xw = u[14];
            if not (xw(Gw)) then
              return false;
            end;
          else
            local xw = u[1];
            if xw:GetAttribute("InEnchantedTree") then
              local xw = u[14];
              if not (xw(Gw)) then
                return false;
              end;
            end;
          end;
          local xw = u[15];
          hw = xw();
          if hw then
            xw = u[16];
            if not (xw(hw.Position)) then
              local xw = u[16];
              if xw(Aw) then
                local xw = u[47];
                local Dw, Dw = u[28], xw() + u[28](0, 3, 0);
                if (hw.Position- Dw).Magnitude > 1500 then
                  if t() > 0 then
                    xw = u[21];
                    if not (xw()) then
                      local hw = u[20];
                      if hw.ragTo then
                        local hw = u[20];
                        hw.ragTo(Dw, Gw);
                      end;
                    end;
                  end;
                end;
                xw = u[53];
                if not (xw(Dw, Gw, 400)) then
                  return false;
                end;
              end;
            end;
          end;
        end;
        fw = u[53];
        return fw(Aw, Gw);
      end;
      local function Aw()
        local Gw, fw = i(), u[22];
        if fw("Cycle", "IsNightPhase", Gw) then
          local hw = u[22];
          local xw, Dw = hw("Cycle", "NextResetTime", Gw), u[20];
          local jw, Sw = xw and xw + 5;
          if jw then
            Sw = jw;
          else
            hw = u[20];
            Sw = hw.fieldAt;
          end;
          Dw.fieldAt = Sw;
        end;
        fw = u[22];
        if fw("Wall", "IsSealed") then
          local hw = u[20];
          return math.max((hw.fieldAt or Gw)- Gw, 0.3);
        end;
        fw = u[20];
        local hw = (fw.fieldAt or 0)- Gw;
        return hw > 0 and hw or 0;
      end;
      local function Gw()
        local fw = workspace:GetAttribute("AdminBoost_Treadmill");
        if type(fw) == "number" then
          if fw > 1 then
            return true;
          end;
        end;
        fw = u[1];
        local hw = fw:FindFirstChild("PlayerGui");
        fw = hw and (hw:FindFirstChild("BottomUI"));
        fw = fw and (fw:FindFirstChild("BottomFrame"));
        fw = fw and (fw:FindFirstChild("Holder"));
        fw = fw and (fw:FindFirstChild("List"));
        fw = fw and (fw:FindFirstChild("AdminTreadmill"));
        return fw ~= nil and fw:IsA("GuiObject") and fw.Visible;
      end;
      u[17] = function (fw, hw, xw)
        local Dw, jw = false;
        while fw() do
          local Sw = Aw();
          if Sw <= 0 then
            if Dw then
              local Aw = os.clock() + (xw or 5);
              while os.clock() < Aw do
                if not (fw()) then
                  return false;
                end;
                local Aw = u[23];
                Aw();
              end;
            end;
            return true;
          end;
          Dw = true;
          local Aw = u[15];
          local fw = Aw();
          if fw then
            jw = jw or fw.Position;
            if (fw.Position- jw).Magnitude > 4 then
              local xw, Dw = u[26], u[27];
              xw(Dw(jw));
            else
              Aw = u[33];
              fw.AssemblyLinearVelocity = Aw;
            end;
          else
          end;
          Aw = u[11];
          Aw((hw or "Waiting") .. " - field opens in " .. math.ceil(Sw) .. "s");
          Aw = u[23];
          Aw();
        end;
        return false;
      end;
      local function Aw(fw)
        local hw = u[54];
        local xw = hw("Areas", "GuardAreas", tostring(fw), "Guard");
        fw = xw and (xw:FindFirstChild("HumanoidRootPart", true));
        return fw and fw:IsA("BasePart") and fw or nil;
      end;
      local function fw(hw, xw)
        local Dw = u[1];
        local jw, Sw, Qw = "FirstAreaEgg_" .. Dw.UserId, pairs, u[18];
        Dw = table.pack(Qw());
        local mw, Lw;
        for gw, Tw in Sw(vm_unpack(Dw)) do
          Qw = type(Tw) == "table" and (Tw.Uid or gw);
          gw = type(Qw) == "string" and not xw[Qw] and typeof(Tw.BottomCFrame) == "CFrame" and (Tw.State == nil or Tw.State == "Slot" or Tw.State == "Dropped");
          if gw then
            local xw = Qw:sub(1, #jw) == jw;
            local Dw = if Qw:sub(1, 13) == "FirstAreaEgg_" then xw and Qw:match("_([%w ]+:Slot_%d+)$") else
              if type(Tw.AreaId) == "string" then
                if type(Tw.NestId) == "string" then
                  Tw.AreaId .. ":" .. Tw.NestId
                else
                  nil
                else
                  nil;
                  local jw = xw and Dw and Dw:match("^([%w ]+):Slot_%d+$");
                  local Sw = Dw and (Aw(Tw.AreaId) or jw and Aw(jw) or xw and (Aw("Forest")));
                  if Sw then
                    jw, xw = Tw.BottomCFrame.Position, u[28];
                    local Aw = xw(jw.X- hw.X, 0, jw.Z- hw.Z).Magnitude;
                    if Aw <= 600 and (if mw then Aw < mw else not mw) then
                      mw, Lw = Aw, {uid = Qw, slot = Dw, guard = Sw, at = jw};
                    else
                    end;
                  else
                  end;
                else
                end;
              end;
              return Lw;
            end;
            local function Aw(hw, xw)
              local Dw = u[39];
              local jw, Sw = Dw:FindFirstChild("RE/GuardPatrol/ForestStrike"), u[15];
              Dw = Sw();
              if jw then
                if Dw then
                  Sw = u[34];
                  if Sw.Egg then
                    local Qw = u[21];
                    if Qw() then
                      return false;
                    else
                      local Qw = u[29];
                      if Qw() then
                        return false;
                      end;
                    end;
                  else
                    return false;
                  end;
                else
                  return false;
                end;
              else
                return false;
              end;
              local Qw = type(hw) == "function" and hw or function ()
                return hw;
              end;
              if not (u[13](xw)) then
                return false;
              end;
              local hw, mw = {}, u[20];
              mw.rag = true;
              Sw = nil;
              for Lw = 1, 3, 1 do
                mw = u[15];
                Lw = fw((mw() or Dw).Position, hw);
                if Lw then
                  if not (xw()) then
                    break;
                  end;
                else
                  break;
                end;
                local fw = 0;
                while true do
                  local gw = u[21];
                  local Tw = gw(Lw.uid);
                  if not ((if Tw then not Tw else fw < 2.5) and xw()) then
                    break;
                  end;
                  Tw = u[15];
                  gw = Tw();
                  Tw = nil;
                  if gw then
                    local nw = gw.Anchored;
                    if nw then
                      Tw = nw;
                    else
                      local nw = u[20];
                      Tw = nw.onAdmin;
                    end;
                  else
                    Tw = gw;
                  end;
                  if Tw then
                    if not (u[13](xw)) then
                      gw = u[20];
                      gw.rag = false;
                      return false;
                    end;
                  end;
                  Tw, gw = u[26], u[27];
                  Tw(gw(Lw.at + u[28](0, 3, 0)));
                  local gw, gw, gw, nw = u[34], pcall(u[34].Egg.CarryFieldEgg, Lw.uid, Lw.slot);
                  if gw ~= true then
                    if type(nw) == "string" then
                      if nw:lower():find("full") then
                        Tw = u[20];
                        Tw.rag = false;
                        return false;
                      end;
                    end;
                  end;
                  if gw ~= true then
                    if type(nw) == "string" then
                      if fw > 0.4 then
                        if not (nw:lower():find("closer")) then
                          break;
                        end;
                      end;
                    end;
                  end;
                  nw = u[23];
                  fw += nw();
                end;
                local fw = u[21];
                if fw(Lw.uid) then
                  Sw = Lw;
                  break;
                end;
                hw[Lw.uid] = true;
              end;
              if not Sw then
                Dw = u[20];
                Dw.rag = false;
                return false;
              end;
              local fw, Lw = false, u[1];
              local gw, Tw, nw, Bw = Lw:GetAttributeChangedSignal("RagdollEndTime"):Connect(function ()
                if fw then
                  return;
                else
                  local iw = u[29]; if not (iw()) then
                    return;
                  end;
                end; local iw = Qw(); if iw then
                  fw = true; local Cw, Fw = u[26], u[27];Cw(Fw(iw));
                end;
              end), pcall, jw.FireServer, {EggUid = Sw.uid};
              Bw.GuardCFrame = Sw.guard.CFrame;
              Tw(nw, jw, Bw);
              nw = 0;
              while true do
                Lw = not fw and nw < 3;
                if not (Lw and xw()) then
                  break;
                end;
                Dw = u[23];
                nw += Dw();
              end;
              gw:Disconnect();
              xw = u[21];
              if xw(Sw.uid) then
                mw = u[22];
                mw("Egg", "DropFieldEgg", "PlayerRequest");
              end;
              Bw = u[20];
              Bw.rag = false;
              if fw then
                Tw = u[20];
                if Tw.burst then
                  jw = u[20];
                  jw.burst();
                end;
                task.spawn(function ()
                  local xw = u[8]; local jw, Sw, mw = xw(), os.clock() + 1.5, {[Enum.HumanoidStateType.Freefall] = true, [Enum.HumanoidStateType.Physics] = true, [Enum.HumanoidStateType.Ragdoll] = true, [Enum.HumanoidStateType.FallingDown] = true, [Enum.HumanoidStateType.None] = true }; while jw and jw.Parent and os.clock() < Sw do
                    if mw[jw:GetState()] then
                      pcall(jw.ChangeState, jw, Enum.HumanoidStateType.GettingUp);
                    end; if jw.PlatformStand then
                      if not u[4] then
                        jw.PlatformStand = false;
                      end;
                    end;xw = u[23];xw();
                  end;
                end);
              end;
              Lw, hw = Qw(), u[15];
              gw = hw();
              Dw = fw and Lw ~= nil and gw ~= nil and (gw.Position- Lw).Magnitude <= 30;
              return Dw;
            end;
            u[20].ragTo = Aw;
            local function fw(hw, xw, Dw, jw, Sw)
              local Qw = u[20];
              if Qw.ready then
                local mw = u[20];
                mw.ready(xw);
              end;
              local mw, Lw, gw = os.clock() + (jw or 30), os.clock, 1 / 0;
              Qw, jw = Lw(), 1;
              while xw() and os.clock() < mw do
                Lw = u[15];
                local Tw = Lw();
                if not (Tw) then
                  return false;
                end;
                if Tw.Anchored then
                  if not (u[13](xw)) then
                    return false;
                  end;
                end;
                local Lw = u[28];
                local nw = Lw(hw.X- Tw.Position.X, 0, hw.Z- Tw.Position.Z);
                if nw.Magnitude <= (Dw or 6) then
                  Lw = u[33];
                  Tw.AssemblyLinearVelocity = Lw;
                  return true;
                end;
                if Tw.Anchored then
                  u[13](xw);
                end;
                if nw.Magnitude < gw- 5 then
                  gw, Qw = nw.Magnitude, os.clock();
                else
                end;
                Lw = nw.Unit;
                if os.clock()- Qw > 2 then
                  local hw = u[8];
                  local xw = hw();
                  if xw then
                    xw.Jump = true;
                  end;
                  hw = u[28];
                  Lw = (Lw + hw(- Lw.Z, 0, Lw.X) * jw).Unit;
                  if os.clock()- Qw > 3.5 then
                    Qw, jw = (os.clock()), - jw;
                  else
                  end;
                else
                end;
                local hw, xw;
                hw, xw, Tw.AssemblyLinearVelocity = u[44], u[28], Lw * math.min(u[44]() * (Sw or 0.95), nw.Magnitude / 0.05) + u[28](0, Tw.AssemblyLinearVelocity.Y, 0);
                Tw = u[23];
                Tw();
              end;
              Dw = u[15];
              jw = Dw();
              if jw then
                mw = u[33];
                jw.AssemblyLinearVelocity = mw;
              end;
              return false;
            end;
            local hw = {};
            local function xw(Dw, jw, Sw)
              if hw[Dw] then
                hw[Dw]:Disconnect();
                hw[Dw] = nil;
              end;
              if jw then
                hw[Dw] = L(jw, Sw);
              end;
            end;
            local hw, Dw, jw = {}, {}, {{"Farm", nil, {"+Auto Steal", "Auto Progression", "Auto Mutation", "Auto Place Egg", "Auto Treadmill", "Auto Hatch & Equip", "Keep Eggs", "Auto Sell", "Auto Fuse Machine", "Auto Favorite", "Priority Rotation", "Priority"}}, {"Event", nil, {"Bounty Hunt", "Tundra", "Alien Biome", "Shooting Star", "Black Market", "Butterfly Bloom"}}, {"Admin Abuse", "Right", {"Capture The Egg", "Admin Treadmill", "Instant Steal V3", "Frozen Crossing", "Minigame Eggs", "Cursed Island Wars"}}, {"Player", nil, {"ESP", "+Movement", "+Character", "+Combat"}}, {"Predictor", nil, {"Discord Webhook", "+Egg Predictor", "Fuse Predictor"}}, {"Server", nil, {"+Server"}}, {"Misc", nil, {"+Performance", "+Utility"}}, {"Auto Hop", nil, {"+Egg Finder"}}};
            for Sw, Qw in ipairs(jw) do
              Sw = K:Tab(Qw[1], Qw[2]);
              Dw[Qw[1]] = Sw;
              for jw, jw in ipairs(Qw[3]) do
                s = jw:sub(1, 1) == "+";
                jw = s and jw:sub(2) or jw;
                hw[jw] = Sw:Section(jw, s);
              end;
            end;
            local function jw(Sw)
              return K.open and K.Cur == Dw[Sw];
            end;

      D("02_admin#1", function ()
        local Sw = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold); local Qw, mw, Lw, gw, Tw, nw, Bw, iw, Cw, Fw = Font.new("rbxassetid://12187365977", Enum.FontWeight.Bold), 0.7, 2.1, 5.6, 0.95, 0.0909, 1.35, "#9AA3B5", "rbxassetid://116524274262912", 3.3; local Ew, Vw = {live = {"LIVE", "#4DFF7A"}, active = {"ACTIVE", "#4DFF7A"}, wait = {"WAITING", "#FFC24D"}, off = {"OFF", iw}}, {Treadmill = "rbxassetid://84421204509494", ["Sci-FiTreadmill"] = "rbxassetid://81563639782445", FlameTreadmill = "rbxassetid://103122274001487", CelebrityTreadmill = "rbxassetid://75188836342954", GoldenTreadmill = "rbxassetid://99555941892079", ["The FreezeTreadmill"] = "rbxassetid://97611802500180", ["Lucky BlockTreadmill"] = "rbxassetid://85546442623094", HackerTreadmill = "rbxassetid://114661675379027", DemonicTreadmill = "rbxassetid://99849961715962", AngelicTreadmill = "rbxassetid://104277706019985", AstralTreadmill = "rbxassetid://118444572497588"}; local function Jw(ow)
          return workspace:GetAttribute(ow);
        end; local function ow(Pw)
          local Mw = game; if not (Pw:IsDescendantOf(Mw)) then
            return false;
          end; while Pw do
            if Pw:IsA("GuiObject") then
              if not (Pw.Visible) then
                return false;
              end;
            end; if Pw:IsA("LayerCollector") then
              return Pw.Enabled;
            end;Pw = Pw.Parent;
          end; return false;
        end; local function Pw(Mw)
          local Xw = Mw.Set;Mw.Set = function (pw)
            local ww; for ew, vw in next, pw, nil do
              if Mw.Spec[ew] ~= vw then
                ww = ww or {};ww[ew] = vw;
              else
              end;
            end; if ww then
              Xw(ww);
            end;
          end; return Mw;
        end; local function Mw(Xw)
          return (tostring(Xw):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"));
        end; local function Xw(pw, ww)
          local ew, vw, bw, Uw, Iw, rw, cw, zw, Yw, tw, sw, kw, Kw, lw, dw; local function Zw()
            local Ow, Rw = math.max(1, tw- Fw- 0.5), Kw and lw; local aw = Rw and math.max(1, Ow- Bw- 0.3) or Ow;Uw.Set({Visible = Kw}); local Nw, _w = Iw.Set, {Visible = Kw};_w.Width = math.max(1, Ow- gw- 0.3);Nw(_w);Nw, _w = rw.Set, {Visible = Kw};_w.X = Fw + Ow- gw;Nw(_w);zw.Set({Visible = Kw, Width = aw});_w = nil; if Rw then
              local Nw, qn, Hn, yn = math.min, zw.Get().TextBounds.X, math.max, sw;_w = Fw + Nw(aw, qn / Hn(yn / math.max(tw, 1), 1)) + 0.25;
            else
              _w = Fw;
            end;Yw.Set({Visible = Rw, X = _w});Ow = 0.2 + (Kw and 2.6 or 0) + 0.15;vw.Set({Width = tw, Height = Ow});bw.Set({Height = Ow}); if Ow ~= kw then
              kw = Ow;ew:SetContentLines(Ow);
            end;
          end; local function kw()
            local Ow, Rw, aw, Nw, _w, qn = ww(); local ww, Hn = Ew[aw], qn ~= nil;bw.Set({Background = ww[2]});Uw.Set({Image = Nw, StrokeColor = ww[2]});aw, Nw = Iw.Set, {};Nw.Text = "<b>" .. Mw(Ow) .. "</b>";aw(Nw);rw.Set({StrokeColor = ww[2]});Nw, Ow = cw.Set, {Text = Mw(_w or ww[1])};Ow.Color = Color3.fromHex(ww[2]);Nw(Ow);Ow, _w = zw.Set, {};_w.Text = "<font color=\"" .. iw .. "\">" .. Mw(Rw) .. "</font>";Ow(_w); if Hn then
              Yw.Set({Image = qn});
            end; if lw ~= Hn then
              lw, Kw, dw = Hn, true, true;
            elseif Hn then
              lw, Kw, dw = Hn, true, true;
            elseif not (Kw) then
              lw, Kw, dw = Hn, true, true;
            end;
          end;pw:Surface({Name = "Status", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 2, MaxLines = 24, BackgroundTransparency = 0.5, TextColor = Color3.new(1, 1, 1), TextStrokeTransparency = 0.7}, Build = function (Ew)
            ew = Ew;vw = Pw(Ew:Frame({Width = 1, Height = 2, Corner = 0.35}));bw = Pw(Ew:Frame({Parent = vw, Width = 0.22, Height = 2, Corner = 0.11, Background = iw}));Uw = Pw(Ew:Image({Parent = vw, X = mw, Y = 0.45, Width = Lw, Height = Lw, Corner = 0.35, BackgroundTransparency = 0.45, StrokeThickness = nw, Visible = false }));Iw = Pw(Ew:Text({Parent = vw, X = Fw, Y = 0.5, Height = 1.1, Scale = 1.05, Wrap = false, Font = Sw, TextStrokeTransparency = 1, Visible = false }));rw = Pw(Ew:Frame({Parent = vw, Y = 0.55, Width = gw, Height = Tw, Corner = 0.3, BackgroundTransparency = 0.35, StrokeThickness = nw, Visible = false }));cw = Pw(Ew:Text({Parent = rw, Width = gw, Height = Tw, Scale = 0.78, Wrap = false, Align = "Center", VAlign = "center", Font = Qw, TextStrokeTransparency = 1}));zw = Pw(Ew:Text({Parent = vw, X = Fw, Y = 1.5999999999999999, Height = 1, Scale = 0.92, Wrap = false, Visible = false }));Yw = Pw(Ew:Image({Parent = vw, Y = 1.5999999999999999 + (1- Bw) / 2, Width = Bw, Height = Bw, Corner = 0.25, Visible = false }));Iw.Get().TextTruncate = Enum.TextTruncate.AtEnd;zw.Get().TextTruncate = Enum.TextTruncate.AtEnd;Ew:OnResize(function (Sw, Qw, mw)
              if Qw ~= sw then
                Sw = nil;Sw, sw = Qw / math.max(mw, 1), Qw;tw, dw = Sw, true;
              end;
            end);
          end }); local Sw = 1;L(Q, function (Qw)
            if ew then
              if not (ow(ew:Root())) then
                return;
              end;
            else
              return;
            end;Sw += Qw; if Sw >= 0.5 then
              Sw = 0;pcall(kw);
            end; if dw then
              dw = false;pcall(Zw);
            end;
          end);
        end; local function Sw()
          local Qw = Jw("AdminBoost_Treadmill"); return type(Qw) == "number" and Qw > 1 and "x" .. Qw or nil;
        end;Xw(hw["Capture The Egg"], function ()
          local Qw = u[25]; local mw, Lw = Qw.capture; if mw then
            Qw = u[20];Lw = Qw.capSt or "Waiting for Capture The Egg";
          else
            Lw = mw;
          end;Qw = Lw or "Off"; return "Capture The Egg", Qw == "Off" and "Turn on Capture The Egg below to join the event" or Qw, (Jw("Event_CaptureTheEgg") or Jw("Event_CaptureTheEggGameplay")) and "live" or Qw == "Off" and "off" or "wait", Cw;
        end);Xw(hw["Admin Treadmill"], function ()
          local Qw, mw, Lw, gw, Tw = Sw(), workspace:FindFirstChild("AdminTreadmill"), u[25]; if Lw.adminTread then
            if if Qw then
              not Qw
            else
              not mw then
                gw, Tw = "Waiting for the Admin Treadmill", "wait";
              else
                local nw = u[20]; if nw.onAdmin then
                  gw, Tw = "Running on the Admin Treadmill " .. (Qw or "on"), "active";
                else
                  gw, Tw = "Going to the Admin Treadmill " .. (Qw or "on"), "live";
                end;
              end;
            else
              gw, Tw = "Turn on Use Admin Treadmill below", "off";
            end;Lw = Vw.AngelicTreadmill; for Qw, Qw in ipairs(mw and mw:GetChildren() or {}) do
              if Vw[Qw.Name] then
                Lw = Vw[Qw.Name]; break;
              end;
            end; return "Admin Treadmill", gw, Tw, Lw;
            end);Xw(hw["Instant Steal V3"], function ()
              local Qw, mw = Sw(), u[25]; local Sw = mw.adminSteal; local Lw, gw = (if Sw then not Sw else "Toggle is off") or (if Qw then not Qw else "Needs Admin Treadmill to work"); if Lw then
                gw = Lw;
              else
                mw = u[25];Sw = mw.steal;gw = if Sw then not Sw else
                  "Turn on Auto Steal in the Farm tab";
                end;mw, Sw = gw or "Ready, waiting for an egg, " .. Qw, u[25]; if Sw.adminSteal then
                  if Qw ~= nil then
                    gw = u[25]; if gw.steal == true then
                      return "Instant Steal V3", mw, "active", U.tread, utf8.char(128994) .. " ACTIVE";
                    end;
                  end;
                end;gw = u[25]; return "Instant Steal V3", mw, "off", U.tread, utf8.char(128308) .. " INACTIVE", gw.adminSteal and not Qw and U.tread or nil;
              end);Xw(hw["Minigame Eggs"], function ()
                local Sw, Qw = Jw("Event_RedLightGreenLight") == true and "Red Light Green Light" or Jw("Event_TrexRun") == true and "T-Rex Run", u[20]; local mw, Lw, gw = Qw.mgSt or "Off", Sw or "Minigame Egg", u[25]; local Qw, Tw = gw.minigame and mw or "Turn on Auto Steal Minigame Egg below", u[25];gw = Tw.minigame; return Lw, Qw, (if gw then not gw else "off") or (mw == "Carrying the egg home" or mw:find("^Going for")) and "active" or Sw and "live" or "wait", Cw;
              end);
              end);
              local Sw, Qw = {links = {}, rig = 0, body = 0, at = 0}, {};
              u[3] = Sw;
              u[5] = Qw;
              u[5][Enum.HumanoidStateType.Running] = true;
              u[5][Enum.HumanoidStateType.RunningNoPhysics] = true;
              u[5][Enum.HumanoidStateType.Landed] = true;
              local Sw = {};
              vm_append(Sw, 0, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Physics);
              u[6] = function (Qw)
                workspace.CurrentCamera.CameraSubject = Qw;
                pcall(function ()
                  local mw;mw, require(u[1].PlayerScripts.PlayerModule):GetControls().humanoid = u[1], Qw;
                end);
                local Qw = u[1];
                local mw, Lw = Qw.Character;
                if mw then
                  Qw = u[1];
                  Lw = Qw.Character:FindFirstChild("Animate");
                else
                  Lw = mw;
                end;
                if Lw then
                  task.spawn(function ()
                    Lw.Enabled = false;task.wait();Lw.Enabled = true;
                  end);
                end;
              end;
              u[7] = function ()
                local Qw = u[3];
                for mw, mw in ipairs(Qw.links) do
                  mw:Disconnect();
                end;
                table.clear(u[3].links);
                local Qw, mw = u[3], u[3];
                Qw.o = nil;
                mw.c = nil;
              end;
              u[2] = function ()
                local Qw = u[3];
                local mw, Lw = Qw.c ~= nil;
                if mw then
                  local Qw, gw = u[3];
                  gw, Lw = u[1], Qw.c.Parent == u[1].Character;
                else
                  Lw = mw;
                end;
                return Lw;
              end;
              local function Qw()
                local mw = u[3];
                local Lw, gw = mw.o, u[3];
                local Tw, nw = gw.c, u[1];
                mw, gw = nw.Character, u[7];
                gw();
                if Lw then
                  if Tw then
                    if mw then
                      if Tw.Parent == mw then
                        Lw.Parent = mw;
                        gw = u[6];
                        gw(Lw);
                        Tw:Destroy();
                      end;
                    end;
                  end;
                end;
              end;
              local mw = q:Hf(1, 2, {[1] = u, [2] = u, [3] = u, [4] = u, [5] = u, [6] = u, [7] = u}, H, y, nil);
              local function Lw(gw)
                local Tw = ipairs;
                for nw, Bw in Tw(Sw) do
                  local Sw, iw, Cw = pcall, gw.SetStateEnabled, u[25];
                  local Fw, Ew = Cw.god;
                  if Fw then
                    Ew = Fw;
                  else
                    nw = u[20];
                    Ew = nw.godHunt;
                  end;
                  Sw(iw, gw, Bw, not Ew);
                end;
                Tw = u[25];
                if Tw.god then
                  if gw.Health > 0 then
                    if gw.Health < gw.MaxHealth then
                      gw.Health = gw.MaxHealth;
                    end;
                  end;
                end;
              end;

      D("05_swap#1", function ()
        local Sw, gw = false, false; local function Tw(nw)
          Sw = false; if not (nw) then
            return;
          end; local function Bw(iw)
            if iw:IsA("Humanoid") then
              iw.Died:Once(function ()
                Sw = true;
              end);
            end;
          end; for iw, iw in ipairs(nw:GetChildren()) do
            Bw(iw);
          end;nw.ChildAdded:Connect(Bw);
        end; local nw = u[1];Tw(nw.Character);nw = u[1];L(nw.CharacterRemoving, function ()
          gw = not Sw;
        end);nw = u[1];L(nw.CharacterAdded, function (Sw)
          local Bw = u[7];Bw();Tw(Sw); local Sw, Tw, Bw, iw = u[3], u[3], u[3], gw;Sw.gate, Tw.body, Bw.at = iw, os.clock(), os.clock() + 1;gw = false;
        end);nw = u[39]; local Sw = nw:FindFirstChild("RE/RigSync/Refresh"); if Sw then
          L(Sw.OnClientEvent, function ()
            local Sw = u[3];Sw.rig = os.clock();
          end);
        end;
      end);
      local function Sw()
        local gw = u[20];
        local Tw, nw = gw.invisBusy;
        if Tw then
          nw = Tw;
        else
          gw = u[25];
          local Bw = gw.moveTo == "Teleport";
          if Bw then
            local iw = u[25];
            nw = iw.steal;
          else
            nw = Bw;
          end;
        end;
        gw = nil;
        if nw then
          gw = nw;
        else
          Tw = u[20];
          local nw = Tw.realHum ~= nil;
          if nw then
            local Tw = u[20];
            gw = Tw.realHum();
          else
            gw = nw;
          end;
        end;
        return gw;
      end;
      u[20].ready = function (gw, Tw)
        local nw = os.clock() + (Tw or 1.5);
        while true do
          Tw = u[2];
          local Bw = Tw();
          if not ((if Bw then not Bw else not Sw()) and os.clock() < nw and gw()) then
            break;
          end;
          mw();
          Bw = u[2];
          if Bw() then
            return true;
          end;
          Bw = u[23];
          Bw();
        end;
        return true;
      end;
      local gw = Hw({name = "Shield", gap = 0.25});
      gw.on = function ()
        return true;
      end;
      gw.fn = function ()
        local gw = u[20];
        if gw.agBusy then
          return;
        end;
        l("swap", function ()
          if Sw() then
            local Sw = u[2]; if Sw() then
              Qw();
            end;
          else
            mw();
          end; local Sw = u[8]; local mw = Sw(); if mw then
            Lw(mw);
          end;
        end);
      end;
      u[20].tzTundra = function (Sw, mw)
        local gw = u[1];
        local Tw = mw:gsub("%.txt$", "_" .. gw.UserId .. ".txt");
        task.delay(6, function ()
          if isfile then
            if isfile(Tw) then
              return;
            end;
          end; local mw, mw = u[25], table.clone(u[25].tpZones or {}); if not (table.find(mw, "Tundra")) then
            mw[#mw + 1] = "Tundra"; local gw = u[25];gw.tpZones = mw;pcall(function ()
              Sw:Set(mw);
            end);
          end;pcall(writefile, Tw, "1");
        end);
        return Sw;
      end;
      local Sw = Hw({name = "Steal", mover = true, gap = 0.5, pri = 2, hold = true });
      Sw.on = function ()
        local mw = u[25];
        local gw, Tw = mw.steal;
        if gw then
          Tw = gw;
        else
          mw = u[20];
          local gw = mw.wispSteals ~= nil;
          if gw then
            local mw = u[20];
            Tw = mw.wispSteals();
          else
            Tw = gw;
          end;
        end;
        return Tw;
      end;

      D("10_steal#1", function ()
        local mw = {}; local gw, Tw = 0, u[39];mw[48] = gw; local gw = Tw:FindFirstChild("RE/EggWorld/FieldEggRedeemVerdict"); if gw then
          L(gw.OnClientEvent, function (nw)
            mw[48] = os.clock(); local Bw = u[46];Bw.stolen = Bw.stolen + 1; if Sw.cv then
              Bw = u[46]; if Sw.cv > (Bw.best or 0) then
                local iw, Cw = u[46], u[46];iw.best, Cw.bestCat = Sw.cv, type(nw) == "table" and nw.AssetCategory or nil;
              end;
            end; local iw, Cw, Fw = u[46], type(nw) == "table"; if Cw then
              Bw = nw.DisplayName; if Bw then
                Fw = Bw;
              else
                local Ew = u[74];Fw = Ew(nw.AssetCategory);
              end;
            else
              Fw = Cw;
            end;iw.last = Fw or "Egg";Fw = u[46];Fw.lastCat = type(nw) == "table" and nw.AssetCategory or nil;Fw = u[20]; if Fw.onSteal then
              Bw = u[20];Bw.onSteal(nw);
            end;
          end);
        end; local nw, Bw, iw, Cw = u[25], u[25], u[25], u[25];nw.runK = 1.14;Bw.pullSpd = 3300;iw.thief = true;Cw.carryK = 1;iw, nw = hw["Auto Steal"], u[20];nw.stealSec = iw; local Fw = u[20];Fw.stopSteal = function (Fw)
          local Ew, Vw = u[4] == Sw and Sw.plan, u[20]; local Jw = Vw.curUid or type(Ew) == "table" and not Ew.carry and Ew.Uid; if Fw then
            Vw = u[20];Vw.skip[Fw] = true; if Jw ~= Fw then
              return;
            end;
          end; if Jw then
            Vw = u[20];Vw.skip[Jw] = true;
          end;yw(Sw);Jw = u[20];Jw.curUid = nil;
        end; local Fw = u[20];Fw.retarget = function ()
          local Fw = u[20];Fw.fresh();Fw = u[20]; if Fw.curUid then
            local Fw = u[21]; if not (Fw()) then
              yw(Sw); local Fw = u[20];Fw.curUid = nil;
            end;
          end;
        end;Tw = u[20];Tw.autoSteal = R(iw, "Auto Steal", "steal", false, function (Fw)
          if Fw then
            local Ew = u[20]; if Ew.unblock then
              local Ew = u[20];Ew.unblock();
            end;
          else
            yw(Sw); local Ew = u[20];Ew.curUid = nil;table.clear(u[20].pick);
          end;Fw = u[20]; if Fw.hud then
            local Fw = u[20];Fw.hud.Sync();Fw = u[20];Fw.hud.Refresh();
          end;
        end); local Fw, Ew = Y({"Tundra", "Alien", "Enchanted Forest", "Light Dark", "Titan Temple"}), u[20];Ew.cmode = function (Ew)
          local Vw = u[25]; if Vw.moveTo == "Teleport" then
            local Jw = u[20]; if Jw.tpNow then
              return Ew and "Teleport" or "Tween";
            end;
          end;Ew = u[20]; if Ew.lagoonSteal then
            Vw = u[25]; if Vw.moveTo ~= "Teleport" then
              local Jw = u[25]; local ow, Pw = Jw.insDel == "Fast Tween"; if ow then
                Pw = ow;
              else
                Jw = u[25];Pw = Jw.insDel == "Instant Steps";
              end; return Pw and "Instant steps" or "Tween";
            end;
          end;Vw = u[25]; local Jw, ow = Vw.insDel == "Fast Tween" and "Fast tween"; if Jw then
            ow = Jw;
          else
            Ew = u[25];ow = Ew.insDel == "Instant Steps" and "Instant steps";
          end; return ow or "Tween";
        end;Cw = u[20];Cw.TZ = {"Prehistoric", "Cosmic", "Cherry Blossom", "Titan Temple", "Light Dark", "Enchanted Forest", "Alien", "Tundra"};Bw = u[20];Bw.TPM = {"Walk", "Quick Steps", "Fast Tween"}; local Ew = u[20];Ew.tpDel = function ()
          local Ew = u[20]; local Vw, Jw = Ew.tpOv; if Vw then
            Jw = Vw;
          else
            Ew = u[25];Jw = Ew.tpDel;
          end; return Jw;
        end; local Ew = u[20];Ew.tpCodium = function ()
          local Ew = u[20]; local Vw, Jw = Ew.tpDel() == "Quick Steps"; if Vw then
            Jw = Vw;
          else
            Ew = u[20];Jw = Ew.tpDel() == "Fast Tween";
          end; return Jw;
        end; local Ew = u[20];Ew.tpRapid = function ()
          local Ew = u[20]; return Ew.tpDel() == "Fast Tween";
        end; function K.pre(Ew)
          local function Vw(Jw)
            for ow, Pw in next, Ew, nil do
              ow = type(Pw) == "table" and Pw["Auto Steal"];Pw = type(ow) == "table" and ow[Jw]; if type(Pw) == "table" then
                return Pw, ow;
              end;
            end;
          end; local Ew, Jw = Vw("Instant Steal V2"); if Ew then
            if Ew.Value == true then
              Jw["Instant Steal"], Jw.Delivery = {Value = true }, {Value = "Fast Tween"};
            end;
          end; local ow, Pw, Pw = Vw("Fast Delivery"), Vw("Instant Steal"); if ow then
            if ow.Value == true then
              if Pw then
                if not (Pw.Delivery) then
                  Pw.Delivery = {Value = "Fast Tween"};
                end;
              end;
            end;
          end;Ew = Vw("V2 Tween Speed"); if Ew then
            if Jw then
              if not (Jw["Fast Tween Speed"]) then
                Jw["Fast Tween Speed"] = Ew;
              end;
            end;
          end;Jw, ow = Vw("Tween Speed"); if Jw then
            Ew = tonumber(Jw.Value); if Ew then
              if Ew > 120 then
                ow["Fast Tween Speed"] = ow["Fast Tween Speed"] or Jw;
              end;
            end;
          end;Pw, ow = Vw("Carry Speed"); if Pw then
            ow["Delivery Speed"] = ow["Delivery Speed"] or Pw;
          end;ow, Ew = Vw("Instant Steal Steps"); if ow then
            Ew["Step Count"] = Ew["Step Count"] or ow;
          end;Pw, Ew = Vw("Instant Steal"); if Ew and Pw.Value ~= true then
            Ew.Delivery = {Value = "Walk"};
          elseif Ew then
            if not (Ew.Delivery) then
              Ew.Delivery = {Value = "Instant Steps"};
            end;
          end;Jw, Pw = Vw("Delivery"); if Jw and (Jw.Value == "Codium Steps" or Jw.Value == "Quick Steps") then
            Pw["Teleport Delivery"] = Pw["Teleport Delivery"] or {Value = "Quick Steps"};Jw.Value = "Walk";
          end; if Jw then
            if Jw.Value == "Tween" then
              Jw.Value = "Walk";
            end;
          end;ow = Vw("Teleport Delivery"); if ow then
            if ow.Value == "Rapid Carry" then
              ow.Value = "Fast Tween";
            end;
          end;
        end; local function Ew(Vw)
          return function (Jw)
            return Jw == Vw;
          end;
        end;Bw = a(iw, "Move To Egg", "moveTo", {"Walk", "Teleport"}, "Walk"); local Vw, Jw = a(iw, "Delivery", "insDel", {"Walk", "Instant Steps", "Fast Tween"}, "Walk"):When(Bw, (Ew("Walk"))), a(iw, "Teleport Delivery", "tpDel", {"Walk", "Quick Steps", "Fast Tween"}, "Walk"):When(Bw, (Ew("Teleport")));pcall(function ()
          Jw.row.lb.Text = "Delivery";
        end);nw = u[20];nw.tzTundra(a(iw, "Teleport Zones", "tpZones", u[20].TZ, {"Titan Temple", "Light Dark", "Enchanted Forest", "Alien", "Tundra"}, nil, true):When(Bw, (Ew("Teleport"))), "ChilliLibrary/SAE_tzTundra.txt");iw:Slider("Delivery Speed", 80, 110, 100, function (Jw)
          local ow = u[25];ow.carryK = Jw / 100;
        end, "%", 1):When(Vw, (Ew("Walk")));_(iw, "Step Count", "stepsN", 1, 6, 3, nil, 1):When(Vw, (Ew("Instant Steps")));_(iw, "Fast Tween Speed", "pullSpd", 3000, 4500, 3300, nil, 50):When(Vw, (Ew("Fast Tween"))); local Jw, ow = {}, u[20];ow.stealFilter = Jw; local Pw, Mw = {["Best Rarity"] = "Best rarity", ["Biggest Weight"] = "Biggest", ["Best Mutation"] = "Best mutation", ["Highest Value"] = "Best value", ["Lowest Value"] = "Lowest value"}, u[25];Mw.order = "Best value";iw:Dropdown("Steal Priority", {"Best Rarity", "Biggest Weight", "Best Mutation", "Highest Value", "Lowest Value"}, "Highest Value", function (Xw)
          local pw = u[25];pw.order = Pw[Xw] or "Best value";O();
        end);ow = u[20];Mw, Vw, gw = ow.AREAS, u[20], function (Vw)
          local Pw = u[25];Pw.zones = nil;Pw = u[20]; if not (Pw.allAreas(Vw)) then
            local Pw = ipairs; for Xw, pw in Pw(Vw) do
              local Vw, Pw = u[25], u[25];Vw.zones = Pw.zones or {};Xw = u[25];Xw.zones[pw:gsub("%s", "")] = true;
            end; local Vw, Pw = u[25], u[25];Vw.zones = Pw.zones or {};
          end;O();
        end;iw:Dropdown("Target Areas", Mw, u[20].AREAS, gw, true);Cw = u[20]; local function Vw(Pw)
          local Xw = u[20];Jw.rar = Xw.minRar(Pw);O();
        end;iw:Dropdown("Min Rarity", Cw.RANY, "Any", Vw, false);iw:Slider("Min Steal Value", 0, 0, 0, function (Pw)
          Jw.minV = Pw > 0 and Pw or nil;O();
        end, "log"); local Pw, Xw, pw = {}, {}, u[20];Ew = #pw.RANY; for pw = 2, Ew, 1 do
          Mw = u[20];Cw, Vw, Tw = u[20], Mw.RIDX[u[20].RANY[pw]] or 0, u[20]; if Vw >= (Tw.RIDX.Cosmic or 7) then
            ow = nil;ow, Xw[#Xw + 1] = u[20], u[20].RANY[pw];
          end;
        end;Ew, ow = iw:Dropdown("Rarity Min Value", Xw, Xw[#Xw], function ()
        end, false, "Pick a rarity to set its own min value"), ipairs; for Tw, Tw in ow(Xw) do
          nw, gw, Vw = Tw .. " Min Value", function (Cw)
            local pw = u[20];Pw[pw.RIDX[Tw]] = Cw > 0 and Cw or nil;Jw.rmin = next(Pw) and Pw or nil;O();
          end, function (Cw)
            return Cw == Tw;
          end;iw:Slider(nw, 0, 0, 0, gw, "log", nil, "0 = use Min Steal Value"):When(Ew, Vw);
        end;ow = u[20]; local function gw(Tw)
          local Cw = u[20];Jw.sp = Cw.names(Tw);O();
        end;iw:Dropdown("Target Specific Eggs", ow.eggList, {}, gw, true);R(iw, "Steal Missing Index Eggs", "index", false);gw = hw["Instant Steal V3"];gw:Text("Instant Steal V3 Note", "Needs Admin Treadmill");R(gw, "Use Instant Steal V3", "adminSteal", true);mw[43] = function ()
          local Tw = u[25]; return Tw.dropSafe == true;
        end;mw[19] = function (Tw, Cw)
          local Ew = u[20];Ew.ready(Cw);Ew = u[8]; local ow, Pw = Ew(), u[44]; local pw, ww, ew, vw = Pw(), os.clock() + 60, os.clock, 1 / 0; local bw, Uw, Iw, rw = ew(), false, false, 0; while Cw() and os.clock() < ww do
            Pw = u[15];ew, Ew = Pw(), u[8]; local ww = Ew(); if ew then
              if not (ww) then
                break;
              end;
            else
              break;
            end; if ew.Anchored then
              if not (u[13](Cw)) then
                break;
              end;
            end; local Ew = u[28]; local cw = Ew(Tw.X- ew.Position.X, 0, Tw.Z- ew.Position.Z);Ew = cw.Magnitude; if Ew < vw- 5 then
              vw, bw = Ew, os.clock();
            else
              if if Uw then
                not Uw
              else
                os.clock()- bw > 0.8 then
                  local vw = u[9];vw("RF/Treadmill/AskDoff");Uw = true;
                else
                  if os.clock()- bw > 3 then
                    local vw = u[20]; if vw.respawn then
                      local vw = u[11];vw("Stuck in place, resetting the character");vw = u[20];vw.respawn(true); break;
                    end;
                  end;
                end;
              end; if Ew <= 2.5 and ew.Position.Y- Tw.Y < 4 then
                Iw = true; break;
              end; local vw, vw = u[25], math.max(math.min(pw * u[25].runK, Ew / 0.1), 16);ww.WalkSpeed = vw; if os.clock()- bw > 1 then
                if ww.FloorMaterial ~= Enum.Material.Air then
                  ww.Jump = true;
                end;
              end; if os.clock() >= rw then
                rw = os.clock() + 0.25;Ew = u[28];ww:MoveTo(Ew(Tw.X, ew.Position.Y, Tw.Z));
              else
              end;Ew = nil;Ew, ew.AssemblyLinearVelocity = u[28], cw.Unit * vw + u[28](0, ew.AssemblyLinearVelocity.Y, 0);ww = u[23];ww();
              end;Pw = u[8];Cw = Pw(); if Cw then
                Cw:MoveTo(Cw.RootPart and Cw.RootPart.Position or Tw); if Cw == ow then
                  Cw.WalkSpeed = pw;
                end;
              end;rw = u[15];Cw = rw(); if Cw then
                if Iw then
                  rw = u[28];Cw.AssemblyLinearVelocity = rw(0, Cw.AssemblyLinearVelocity.Y, 0);
                end;
              end; return Iw;
              end; local Tw, Cw = {}, u[20];Cw.camScr = false; local function Cw()
                local Ew, ow = workspace.CurrentCamera, u[8]; local Pw = ow(); if not (Ew and Pw) then
                  return;
                end;pcall(function ()
                  if Ew.CameraType ~= Enum.CameraType.Custom then
                    Ew.CameraType = Enum.CameraType.Custom;
                  end; if Ew.CameraSubject ~= Pw then
                    Ew.CameraSubject = Pw;
                  end;
                end);
              end;Bw = u[20];Bw.camHome = Cw;mw[40] = function (Ew)
                if Ew then
                  if Ew.done then
                    return;
                  end;
                else
                  return;
                end;Ew.done = true;Tw[Ew] = nil; local ow, ow = u[61], u[61];pcall(u[61].UnbindFromRenderStep, u[61], Ew.n);Cw();
              end;mw[41] = function (Ew)
                local ow, Pw = workspace.CurrentCamera, u[1]; local pw, ww = Pw.Character, u[15];Pw = ww(); if ow and pw then
                  if not Pw then
                    return;
                  end;
                else
                  return;
                end; local ew = {};ew.n = S:GenerateGUID(false);ew.t = os.clock() + 15;ew.ch = pw;Tw[ew] = true; local pw, vw, bw = ow.CFrame, Ew and Ew- Pw.Position; if vw then
                  bw = vw;
                else
                  ww = u[28];bw = (ww());
                end; local Ew = pw + bw;pcall(function ()
                  ow.CameraType = Enum.CameraType.Scriptable;ow.CFrame = Ew;
                end);bw, pw = u[61], u[61];pcall(u[61].BindToRenderStep, u[61], ew.n, Enum.RenderPriority.Last.Value + 50, function ()
                  if os.clock() > ew.t then
                    local Pw = mw[40]; return Pw(ew);
                  else
                    local Pw = u[1]; if Pw.Character ~= ew.ch then
                      local Pw = mw[40]; return Pw(ew);
                    end;
                  end; if ow.CameraType ~= Enum.CameraType.Scriptable then
                    ow.CameraType = Enum.CameraType.Scriptable;
                  end;ow.CFrame = Ew;
                end); return ew;
              end; local Ew = Hw({name = "CamGuard", gap = 0.3});Ew.on = function ()
                return true;
              end;Ew.fn = function ()
                if next(Tw) and not (u[4] and u[4].name == "Steal") then
                  local Ew = pairs; for ow in Ew(Tw) do
                    local Ew = mw[40];Ew(ow);
                  end;
                end; if next(Tw) then
                  return;
                else
                  local Ew = u[20]; if Ew.agBusy then
                    return;
                  end;
                end; local Ew = workspace.CurrentCamera; local ow = Ew and Ew.CameraSubject; if Ew then
                  local Pw = u[8]; if not (Pw()) then
                    return;
                  end;
                else
                  return;
                end; local Pw, pw = (if ow then not ow.Parent else not ow) or ow:IsA("Humanoid") and not ow:IsDescendantOf(workspace); if Pw then
                  pw = Pw;
                else
                  ow = u[20];pw = ow.camScr and Ew.CameraType == Enum.CameraType.Scriptable;
                end; if pw then
                  Ew = u[20];Ew.camScr = false;Cw();
                end;
              end;Xw = u[1];L(Xw.CharacterAdded, function ()
                local Ew = pairs; for ow in Ew(Tw) do
                  local Ew = mw[40];Ew(ow);
                end;task.delay(0.5, function ()
                  if not (next(Tw)) then
                    Cw();
                  end;
                end);
              end); local function Tw()
                local Cw = u[54]; local Ew = Cw("Build", "FuseBiomeZone"); return Ew and (Ew:FindFirstChild("ExitPart", true));
              end; local function Cw(Ew)
                pcall(function ()
                  firetouchinterest(u[15](), Ew, 0);firetouchinterest(u[15](), Ew, 1);
                end);
              end; local function Ew()
                local ow = u[1]; local Pw, pw = ow:GetAttribute("InEnchantedTree") == true; if Pw then
                  pw = Pw;
                else
                  ow = u[1];pw = ow:GetAttribute("InBossArena") == true;
                end;ow = nil; if pw then
                  ow = pw;
                else
                  Pw = u[20]; local pw = Pw.highOk ~= nil; if pw then
                    local Pw = u[20];ow = Pw.highOk();
                  else
                    ow = pw;
                  end;
                end; return ow;
              end;mw[10] = function ()
                local ow = u[15]; local Pw = ow();ow = nil; if Pw then
                  local pw = u[15];ow = pw().Position.Y > 1000;
                else
                  ow = Pw;
                end; return ow and not Ew();
              end;mw[12] = function (ow)
                local Pw, pw = Tw(), u[1]; local ww, ew = pw.Character, os.clock() + 12; while true do
                  local vw, bw = Pw and u[56]; if vw then
                    pw = u[1];bw = pw.Character == ww;
                  else
                    bw = vw;
                  end; local ww, Uw = bw and os.clock() < ew; if ww then
                    vw = mw[10];Uw = (vw());
                  else
                    Uw = ww;
                  end; if not Uw then
                    break;
                  end;ww, Uw = u[26], u[27];ww(Uw(Pw.Position));Cw(Pw);task.wait(ow or 0.1);
                end;pw = mw[10]; return not pw();
              end;iw, Bw = u[20], u[20];iw.inFuse = mw[10];Bw.leaveFuse = mw[12]; local Cw = u[20];Cw.fuseZone = function ()
                local Cw, ow = Tw(), u[15]; local Tw = ow(); return Tw ~= nil and Cw ~= nil and (Tw.Position- Cw.Position).Magnitude < 1200;
              end; local Tw = Hw({name = "FuseGuard", gap = 0.3}); local Cw;Tw.on = function ()
                return true;
              end;Tw.fn = function ()
                local Tw = u[20]; if Tw.fuseZone() then
                  Cw = Cw or os.clock(); if u[4] then
                    yw(u[4]);
                  end; if os.clock()- Cw > 600 then
                    local Tw = u[11];Tw("Leaving the portal zone");Tw = mw[12];Tw();
                  end; return;
                end;Cw = nil;
              end; local Tw = Hw({name = "NightHome", mover = true, soft = true, pri = 40, gap = 1, aux = true });Tw.on = function ()
                local Cw = u[25]; local ow, Pw = Cw.steal; if ow then
                  Pw = ow;
                else
                  Cw = u[25];Pw = Cw.bloom;
                end;ow = nil; if Pw then
                  ow = Pw;
                else
                  Cw = u[25];ow = Cw.star;
                end;Pw = nil; if ow then
                  Pw = ow;
                else
                  Cw = u[25];Pw = Cw.wisp;
                end; return Pw and t() <= 0;
              end;Tw.want = function ()
                local Cw = u[15]; local ow, Pw = Cw(), u[22]; if Tw.night == Pw("Cycle", "NextResetTime", i()) then
                  return;
                elseif ow then
                  Cw = u[21]; if Cw() then
                    return;
                  end;
                else
                  return;
                end;Cw = u[16]; if not (Cw(ow.Position)) then
                  if not (Ew()) then
                    local Cw, Ew = u[47], u[28]; return Cw() + Ew(0, 3, 0);
                  end;
                end;
              end;Tw.run = function (Cw, Ew)
                local ow = u[22];Tw.night = ow("Cycle", "NextResetTime", i());ow = u[11];ow("Night, back to the safe zone");uw(Cw, Ew);
              end; local Tw = u[20];Tw.legs = function ()
                local Tw, Cw = u[54], u[20]; local Ew = Tw("Areas", "GuardAreas", Cw.curArea or "");Ew = Ew and (Ew:GetAttribute("GuardEscapeSpeeds"));Tw = u[20]; local ow, Pw = Fw[Tw.curArea or ""] and 4; if ow then
                  Pw = ow;
                else
                  Tw, Cw = typeof(Ew) == "Vector2"; if Tw then
                    local Fw = u[44];Cw = Fw() * 0.9 < Ew.Y * 1.05;
                  else
                    Cw = Tw;
                  end;Pw = Cw and 2;
                end; return Pw or 1;
              end; local Tw = q:Hf(3, 4, {[8] = u, [9] = u, [10] = mw, [11] = u, [12] = mw, [13] = u, [14] = u, [15] = u, [16] = u, [17] = u, [18] = u, [19] = mw}, H, y, nil);mw[31] = function (Cw)
                local Fw, Ew, ow, Pw = ipairs, table.pack(workspace:GetChildren()), 12; for pw, ww in Fw(vm_unpack(Ew)) do
                  local Fw, Ew = ww.Name == "SmartPromptPart" and ww:IsA("BasePart") and ww:FindFirstChild("CarryAreaEgg"); if Fw then
                    pw = u[28];Ew = pw(ww.Position.X- Cw.X, 0, ww.Position.Z- Cw.Z).Magnitude;
                  else
                    Ew = Fw;
                  end; if Ew then
                    if Ew < ow then
                      ow, Pw = Ew, Fw;
                    else
                    end;
                  else
                  end;
                end; return Pw;
              end;mw[30] = function (Cw)
                local Fw, Fw, Ew = u[34], pcall(u[34].Egg.ReadFieldEgg, Cw); return not (Fw and type(Ew) == "table" and Ew.State == "GuardCarried");
              end; local Cw, Fw, Ew = q:Hf(5, 6, {[20] = u, [21] = u, [22] = u, [23] = u, [15] = u, [24] = u, [25] = u, [26] = u, [27] = u, [28] = u, [1] = u, [29] = u, [30] = mw, [31] = mw, [8] = u}, H, y, nil), {};mw[36] = Fw;mw[35] = Ew;Mw = u[27]; local Fw, Ew, ow = Mw(5846, 17010.1, 15699.4), 0, 2;mw[42] = Fw; local function Fw(Pw)
                local pw, ww = type(Pw) == "table" and rawget(Pw, "SampleHistory") ~= nil; if pw then
                  local ew;ew, ww = u[1], rawget(Pw, "Player") == u[1];
                else
                  ww = pw;
                end;pw = ww and rawget(Pw, "Character") == mw[35]; return pw;
              end;mw[37] = function ()
                local Pw, Pw = u[1], mw[35] == u[1].Character and #mw[36] > 0; if Pw then
                  return;
                elseif os.clock() < Ew then
                  return;
                end; local pw, ww = {}, u[1]; local ew, vw = ww.Character, os.clock() + ow;mw[36], mw[35], Ew = pw, ew, vw;Pw, vw, pw = u[61], pcall(getconnections, u[61].PostSimulation);ww, ew = ipairs, vw and pw or {}; for Pw, bw in ww(ew) do
                  pw, Pw = pcall(debug.getupvalues, bw.Function);vw, bw = next, pw and Pw or {}; for Pw, Pw in vw, bw, nil do
                    if Fw(Pw) then
                      if not (table.find(mw[36], Pw)) then
                        mw[36][#mw[36] + 1] = Pw;
                      end;
                    end;
                  end;
                end; if #mw[36] == 0 then
                  ew, ww = ipairs, table.pack(getgc(true)); for Pw, vw in ew(vm_unpack(ww)) do
                    if Fw(vw) then
                      mw[36][#mw[36] + 1] = vw;
                    end; if Pw % 40000 == 0 then
                      pw = u[23];pw();
                    end;
                  end;
                end;ow = #mw[36] > 0 and 2 or math.min(ow * 2, 120);
              end; local Fw = {"CandidateGroundedSample", "CandidateGroundedStartedAt", "HighestYSinceGround", "LastConfirmedGroundSample", "LastGameplayTrustedSample", "LastGoodSample", "LastObservedSample", "LastSample", "LastSupportedAt", "LastValidatedGroundedSample", "LastValidatedSample", "SupportStartedAt", "ValidationStartedAt", "PreMovementSafeSample", "CorrectionContext", "FirstSuspiciousAt"}; local function ow()
                local Pw = mw[36]; for pw, ww in ipairs(Pw) do
                  pw = rawget(ww, "Evidence"); if type(pw) == "table" then
                    pw.Speed = 0;pw.Teleport = 0;pw.Flight = 0;
                  end; for Pw, Pw in ipairs(Fw) do
                    rawset(ww, Pw, nil);
                  end; if rawget(ww, "ThreatLevel") == "Observing" then
                    rawset(ww, "ThreatLevel", "Trusted");
                  end; if rawget(ww, "MovementMode") == "Correcting" then
                    rawset(ww, "MovementMode", "Grounded");
                  end;
                end;
              end;iw = u[20];iw.trust = ow; local Fw; local function Pw()
                local pw = u[25]; if pw.moveTo == "Teleport" then
                  local pw = u[25]; if not (pw.steal) then
                    local pw = u[25]; if not (pw.boostOn) then
                      return;
                    end;
                  end;
                else
                  local pw = u[25]; if not (pw.boostOn) then
                    return;
                  end;
                end; local pw, pw = u[1], mw[35] ~= u[1].Character or #mw[36] == 0; if pw then
                  if not (Fw) then
                    if os.clock() >= Ew then
                      Fw = true;task.spawn(function ()
                        local Ew = mw[37];pcall(Ew);Fw = false;
                      end);
                    end;
                  end; return;
                end;ow();
              end;Bw = u[61];L(Bw.Heartbeat, Pw);iw = u[61];L(iw.Stepped, Pw);Vw = u[61];L(Vw.PreSimulation, Pw);gw = u[20];gw.tpFails = {}; local Bw = {Prehistoric = 2300, Cosmic = 4840, ["Cherry Blossom"] = 4840};mw[38] = Bw; local Bw, Fw, Ew, ow = q:Hf(7, 8, {[13] = u, [14] = u, [32] = u, [15] = u, [33] = u, [23] = u, [34] = u, [18] = u, [28] = u, [35] = mw, [1] = u, [36] = mw, [37] = mw, [38] = mw, [27] = u, [39] = u, [26] = u, [40] = mw, [21] = u, [19] = mw, [41] = mw, [11] = u, [42] = mw, [22] = u, [31] = mw, [24] = u, [43] = mw, [44] = u}, H, y, nil), u[20], u[20], u[20];mw[45] = Bw;Fw.tpFail = ow.tpFail or {};Ew.gotAt = {}; local Bw = u[20];Bw.tpLost = function (Bw)
                local Fw = u[20]; local ow = Fw.tpFail[Bw]; if ow then
                  if os.clock()- ow[2] > 120 then
                    Fw = u[20];Fw.tpFail[Bw] = nil;ow = nil;
                  else
                  end;
                else
                end; return ow and ow[1] or 0;
              end;task.spawn(function ()
                local Bw = u[34]; local Fw = Bw.Egg; if Fw then
                  if Fw.CarryChanged then
                    L(Fw.CarryChanged, function (Bw)
                      if type(Bw) == "table" then
                        if Bw.IsCarrying == true then
                          if Bw.Uid then
                            local Fw = u[20];Fw.gotAt[Bw.Uid] = os.clock();
                          end;
                        end;
                      end;
                    end);
                  end;
                end;
              end); local Bw, Fw = q:Hf(9, 10, {[20] = u, [45] = mw, [13] = u, [14] = u, [34] = u, [11] = u, [23] = u, [37] = mw, [36] = mw, [15] = u, [16] = u, [27] = u, [28] = u, [38] = mw, [1] = u, [18] = u, [19] = mw, [39] = u, [42] = mw, [40] = mw, [26] = u, [41] = mw, [21] = u, [22] = u, [30] = mw}, H, y, nil), u[20];Fw.stepTo = function (Fw, ow)
                local Pw = u[15]; local pw = Pw(); if not (pw) then
                  return false;
                end; local ww, ww, ew = u[44], math.max(u[44]() * 1.515, 40), u[28];Pw = ew(pw.Position.X, math.max(pw.Position.Y, Fw.Y), pw.Position.Z); while ow() do
                  ew = u[28];pw = ew(Fw.X- Pw.X, 0, Fw.Z- Pw.Z); if pw.Magnitude <= ww then
                    break;
                  end;Pw += pw.Unit * ww; local ew = 0; while ew < 0.1 and (ow()) do
                    local vw, bw = u[26], u[27];vw(bw(Pw));bw = u[23];ew += bw();
                  end;
                end; if not (ow()) then
                  return false;
                end;Pw, pw, ww = u[26], u[27], u[28];Pw(pw(Fw + ww(0, 3, 0))); return true;
              end;mw[50] = function (Fw, ow, Pw, pw, ww, ew)
                local vw; if ew then
                  vw = ew;
                else
                  local bw = u[20];vw = bw.cmode();
                end; local bw, Uw = vw == "Tween"; if bw then
                  ew = u[20]; local Iw = ew.agBusy; if Iw then
                    Uw = Iw;
                  else
                    local Iw;Iw, Uw = u[20], os.clock()- (u[20].agAt or - 99) < 3;
                  end;
                else
                  Uw = bw;
                end; while true do
                  ew = u[20]; local Iw, rw = ew.agBusy; if Iw then
                    bw = u[21];rw = (bw(Fw));
                  else
                    rw = Iw;
                  end; if not (rw and (ow())) then
                    break;
                  end;rw = u[23];rw();
                end;bw = u[15]; local Iw, rw = bw(), 0; if not (Iw) then
                  return;
                end; local cw, zw, Yw = Pw.X <= Iw.Position.X and 1 or - 1, u[20], u[20];bw, ew = Yw.flyY; if bw then
                  ew = bw;
                else
                  local tw, sw = vw == "Tween"; if tw then
                    Yw = u[24];sw = Yw().Y;
                  else
                    sw = tw;
                  end;ew = sw or Iw.Position.Y- 3;
                end;zw.flyY = ew;Yw = u[20];zw = Yw.flyY; if Uw then
                  Yw, bw = 0, 0; while true do
                    local Uw, tw = Yw < 10; if Uw then
                      ew = u[21];tw = (ew(Fw));
                    else
                      tw = Uw;
                    end; if not (tw and (ow())) then
                      break;
                    end;tw = u[29];Uw = tw();tw = nil; if Uw then
                      tw = Uw;
                    else
                      local sw = u[20];tw = sw.agBusy;
                    end; if tw then
                      Uw = u[23];bw, Yw = 0, Yw + Uw();
                    else
                      local Uw = u[23];bw += Uw(); if bw >= 0.25 then
                        break;
                      end;
                    end;
                  end; local Uw, tw = zw + 3, 0; while true do
                    local sw, kw = tw < 0.8; if sw then
                      local Kw = u[21];kw = (Kw(Fw));
                    else
                      kw = sw;
                    end; if not (kw and (ow())) then
                      break;
                    end;sw = u[15];Iw = sw(); if not (Iw) then
                      return;
                    end; local sw, kw, Kw, lw = Uw- Iw.Position.Y, u[28];Kw, lw, Iw.AssemblyLinearVelocity = u[44], u[25], kw(- cw * u[44]() * 0.57 * u[25].carryK, tw < 0.6 and math.clamp(sw / math.max(0.6- tw, 0.1), - 120, 120) or math.clamp(sw / 0.2, - 30, 30), 0);sw = u[23];tw = tw + sw();
                  end;rw = os.clock() + 1;
                else
                end;ew = pw; if vw == "Instant steps" then
                  pw = math.clamp(Iw.Position.Z, - 415, - 305); local Uw, tw, sw, sw, kw, Kw = Iw.Position.X, Iw.Position.Y + 42, u[44], math.max(u[44]() * 1.515, 40), math.max, u[20];bw, Yw = Kw.lagoonSteal; if bw then
                    Kw = u[25];Yw = Kw.moveTo ~= "Teleport";
                  else
                    Yw = bw;
                  end; local lw, dw = Yw and 1; if lw then
                    dw = lw;
                  else
                    Kw = u[25];dw = Kw.stepsN;
                  end;Kw, lw = kw(dw or 3, 1), {}; for Zw = 1, Kw- 1, 1 do
                    lw[Zw] = Uw- (Uw- Pw.X) * Zw / Kw;
                  end;Kw = 1; while true do
                    dw = u[21]; if not (dw(Fw) and (ow()) and (Uw- Pw.X) * cw > sw) then
                      break;
                    end;Uw -= sw * cw; if lw[Kw] then
                      if (Uw- lw[Kw]) * cw <= 0 then
                        local sw, dw, Zw = Kw + 1, u[26], u[27];dw(Zw(Uw, Pw.Y, pw) * ww);Zw = 0; while true do
                          dw = u[32]; local Ow, Rw = Zw < 0.19 + dw(); if Ow then
                            kw = u[21];Rw = (kw(Fw));
                          else
                            Rw = Ow;
                          end; if not Rw then
                            break;
                          end;Rw = u[23];Zw += Rw();
                        end;dw = u[22];dw("Egg", "DropFieldEgg", "PlayerRequest");Zw = 0; while true do
                          dw = u[21]; if not (dw(Fw) and Zw < 1.5) then
                            break;
                          end; local Ow = u[23];Zw += Ow();
                        end;dw = u[21]; if not (dw(Fw)) then
                          local Ow = u[20]; if not (Ow.stealChase(Fw, ow)) then
                            return;
                          end;
                        end;dw = u[15]; local Ow = dw();Uw, Zw = if Ow then Ow.Position.X else
                          Uw, 0; while Zw < 0.1 do
                            dw = u[23];Zw += dw();
                          end;Kw = sw;
                        else
                        end;
                      else
                      end; local sw = u[27]; local dw, Zw = sw(Uw, tw, pw) * ww, 0; while true do
                        local Uw, tw = Zw < 0.1; if Uw then
                          sw = u[21];tw = (sw(Fw));
                        else
                          tw = Uw;
                        end; if not tw then
                          break;
                        end;tw = u[26];tw(dw);tw = u[23];Zw += tw();
                      end;
                    end;kw = u[21]; if kw(Fw) then
                      lw, Kw = u[26], u[27];lw(Kw(Pw) * ww);
                    end; return;
                  end;pw = if vw ~= "Fast tween" then math.clamp(Iw.Position.Z, - 415, - 305) else ew;Yw = {}; if vw == "Fast tween" then
                    bw = u[20];ew = bw.legs(); for Uw = 1, ew- 1, 1 do
                      Yw[Uw] = Iw.Position.X- (Iw.Position.X- Pw.X) * Uw / ew;
                    end;
                  end;bw, ew = 1, 0.016666666666666666; while true do
                    local Uw = u[21]; if not (Uw(Fw) and (ow())) then
                      break;
                    end;Uw = u[15];Iw = Uw(); if not (Iw) then
                      return;
                    end; local tw, sw = u[20], Iw; if tw.agBusy then
                      Uw = u[23];Uw();
                    else
                      if vw == "Tween" then
                        if (sw.Position.X- Pw.X) * cw <= 36 then
                          Iw = sw; break;
                        end; local Uw = zw + 3; if math.abs(sw.Position.Y- Uw) > 2 then
                          local tw, tw, tw = u[1], u[1], u[27];pcall(u[1].Character.PivotTo, u[1].Character, u[27](sw.Position.X, Uw, sw.Position.Z) * sw.CFrame.Rotation);
                        end; local Uw, tw, kw = u[28];tw, kw, sw.AssemblyLinearVelocity = u[44], u[25], Uw(- cw, 0, math.clamp((pw- sw.Position.Z) * 0.03, - 0.3, 0.3)).Unit * u[44]() * 0.95 * u[25].carryK * (os.clock() < rw and 0.6 or 1);Uw = u[23];Uw();
                      else
                        local Uw = sw.Position; if (Uw.X- Pw.X) * cw <= 36 then
                          Iw = sw; break;
                        end; local rw = ew; if Yw[bw] and (Uw.X- Yw[bw]) * cw <= 0 then
                          bw += 1; local bw, Yw = u[26], u[27];bw(Yw(Uw.X, Pw.Y, Uw.Z) * ww); local tw, kw, Kw, lw = false, false, 0, 0; while true do
                            bw, Yw = lw < 0.1; if bw then
                              local dw = u[21];Yw = (dw(Fw));
                            else
                              Yw = bw;
                            end; if not Yw then
                              break;
                            end; local dw = u[23];lw += dw();
                          end;bw = u[34];Yw = bw.Egg.CarryChanged:Connect(function (dw)
                            if type(dw) == "table" then
                              if dw.IsCarrying then
                                if tw then
                                  kw = true;
                                end;
                              else
                                tw = true;
                              end;
                            end;
                          end);task.spawn(u[22], "Egg", "DropFieldEgg", "PlayerRequest");lw = 0;bw = false;Iw = sw; while true do
                            local dw = not kw and lw < 1.5; if not (dw and ow()) then
                              break;
                            end; if tw and not bw then
                              local tw, Zw = pairs, u[18];dw = table.pack(Zw()); for Zw, Ow in tw(vm_unpack(dw)) do
                                if type(Ow) == "table" and Ow.Uid == Fw and Ow.State == "Dropped" and typeof(Ow.BottomCFrame) == "CFrame" then
                                  bw = true;Zw = u[15];Iw = Zw(); if Iw then
                                    if (Ow.BottomCFrame.Position- Iw.Position).Magnitude > 6 then
                                      local tw, Zw = u[26], u[27];tw(Zw(Ow.BottomCFrame.Position + u[28](0, 3, 0)) * ww);
                                    end;
                                  end; break;
                                end;
                              end;
                            else
                            end; if Kw < 3 then
                              Kw += 1;task.spawn(function ()
                                local tw = u[22];tw("Egg", "CarryFieldEgg", Fw);Kw -= 1;
                              end);
                            else
                            end;dw = u[23];lw = lw + dw();
                          end;Yw:Disconnect();bw = nil; if kw then
                            Yw = u[21];bw = (Yw(Fw));
                          else
                            bw = kw;
                          end; if not bw then
                            Yw = u[20]; if not (Yw.stealChase(Fw, ow)) then
                              return;
                            end;
                          end;Yw = u[23];ew = (Yw()); continue;
                        end; local Fw, ow, bw = u[25], u[26], u[27];ow(bw(Uw.X- cw * math.min(Fw.pullSpd * rw, 250, (Uw.X- Pw.X) * cw), zw, Uw.Z + (pw- Uw.Z) * 0.03) * ww);ow = u[23];ew = (ow());
                      end;
                    end;Iw = sw;
                  end; if vw == "Tween" then
                    if Iw then
                      ew = u[33];Iw.AssemblyLinearVelocity = ew;
                    end;
                  end;
                end;mw[51] = function (Fw, ow)
                  local Pw = u[1]; local pw, ww, ew = Pw.Character, os.clock() + 10, 0; while true do
                    Pw = ow(); local vw; if Pw then
                      local bw = u[1];vw = bw.Character == pw;
                    else
                      vw = Pw;
                    end; local Pw, pw = vw and os.clock() < ww; if Pw then
                      vw = u[21];pw = not vw(Fw);
                    else
                      pw = Pw;
                    end; if not pw then
                      break;
                    end;pw, Pw = workspace:FindFirstChild(Fw), u[15];vw = Pw(); if pw then
                      if pw:IsA("Model") then
                        if not vw then
                          return false;
                        end;
                      else
                        return false;
                      end;
                    else
                      return false;
                    end; local ww, bw = pw:GetPivot().Position, u[28];pw = bw(ww.X- vw.Position.X, 0, ww.Z- vw.Position.Z); if pw.Magnitude > 600 then
                      return false;
                    end;bw, Pw = pairs, u[18]; local Uw = table.pack(Pw()); for Iw, rw in bw(vm_unpack(Uw)) do
                      if type(rw) == "table" then
                        if rw.Uid == Fw then
                          if rw.State == "Carried" then
                            Iw = u[1]; if (tonumber(rw.CarrierUserId) or 0) ~= Iw.UserId then
                              return false;
                            end;
                          end; break;
                        end;
                      end;
                    end;bw = u[29]; if bw() and pw.Magnitude > 8 then
                      local bw, Iw, rw = u[26], u[27], u[28];bw(Iw(ww + rw(0, 3, 0)));
                    elseif pw.Magnitude > 2 then
                      Uw = u[20]; if not (Uw.agBusy) then
                        local ww, bw;ww, bw, vw.AssemblyLinearVelocity = u[44], u[28], pw.Unit * math.min(u[44]() * 0.95, pw.Magnitude / 0.05) + u[28](0, vw.AssemblyLinearVelocity.Y, 0);
                      end;
                    end; if pw.Magnitude < 12 and ew < 2 then
                      ew += 1;task.spawn(function ()
                        local pw = u[22];pw("Egg", "CarryFieldEgg", Fw);ew -= 1;
                      end);
                    else
                    end;Pw = u[23];Pw();
                  end;ow = u[21]; return ow(Fw);
                end;nw = u[20];nw.stealChase = mw[51]; local nw;mw[52] = nw; local nw = q:Hf(11, 12, {[11] = u, [46] = u, [26] = u, [27] = u, [47] = u, [19] = mw, [21] = u, [32] = u, [48] = mw, [23] = u}, H, y, nil);mw[49] = nw; local nw = q:Hf(13, 14, {[20] = u, [21] = u, [23] = u, [1] = u, [24] = u, [15] = u, [47] = u, [28] = u, [43] = mw, [16] = u, [49] = mw, [11] = u, [46] = u, [50] = mw, [26] = u, [27] = u, [51] = mw, [32] = u, [22] = u, [41] = mw, [52] = mw, [40] = mw}, H, y, nil); local function Fw(ow)
                  local Pw = u[18]; for pw, pw in pairs(Pw()) do
                    if type(pw) == "table" then
                      if pw.Uid == ow then
                        return pw.State;
                      end;
                    end;
                  end;
                end;mw[52] = function (ow, Pw, pw, ww, ew)
                  if Fw(ow) == "Slot" then
                    return false, "Egg went back to its nest";
                  end; local vw = u[11];vw("Taking the egg back"); local bw, Uw, Iw, rw, cw, zw, Yw = os.clock() + 25, os.clock() + 1, 0, 0, 0, 0, ww;vw = 0; while true do
                    local tw = u[21]; local sw = tw(ow); if not ((if sw then not sw else os.clock() < bw) and Pw()) then
                      break;
                    end;tw = u[1]; if tw.Character ~= pw then
                      return false;
                    end; if os.clock() >= zw then
                      zw = os.clock() + 0.2;sw = Fw(ow); if sw == "Slot" then
                        return false, "Egg went back to its nest";
                      end; if sw == "GuardCarried" then
                        return false, "Guard is bringing it back";
                      end;
                    else
                    end;tw = workspace:FindFirstChild(ow); if tw then
                      if tw:IsA("Model") then
                        local Fw, zw, kw = pcall(tw.GetBoundingBox, tw); if Fw then
                          sw = u[28];Yw = sw(zw.X, zw.Y- kw.Y / 2, zw.Z);
                        else
                        end;
                      else
                      end;
                    else
                    end;sw = u[28]; if sw(Yw.X- ww.X, 0, Yw.Z- ww.Z).Magnitude > 400 then
                      return false, "Egg went back to its nest";
                    end;tw = u[15];sw = tw(); if sw and sw.Anchored then
                      u[13](Pw);
                    else
                      if cw > 0 and os.clock()- cw > 0.6 then
                        cw = 0;fw(Yw, function ()
                          local Fw = Pw(); local Pw; if Fw then
                            local zw = u[21];Pw = not zw(ow);
                          else
                            Pw = Fw;
                          end; return Pw;
                        end, 3, 3, 0.95);
                      else
                        if sw then
                          tw = u[8]; local Fw, Pw, zw, kw = tw(), u[26], u[27], u[28];Pw(zw(Yw + kw(0, (Fw and Fw.HipHeight or 2) + 1, 0)) * ew);
                        end;
                      end;
                    end; if os.clock() >= vw then
                      vw = os.clock() + 0.15; local Fw, Pw = fireproximityprompt; if Fw then
                        tw = mw[31];Pw = (tw(Yw));
                      else
                        Pw = Fw;
                      end; if Pw then
                        pcall(function ()
                          Pw.HoldDuration = 0;fireproximityprompt(Pw);
                        end);
                      end;
                    else
                    end; if Iw < 3 then
                      Iw += 1;task.spawn(function ()
                        local Fw = u[22]; local Pw, Pw = Fw("Egg", "CarryFieldEgg", ow);Iw -= 1;Pw = type(Pw) == "string" and Pw:lower() or ""; if Pw:find("gameplay area") then
                          if cw == 0 then
                            cw = os.clock();
                          end;
                        else
                          cw = 0;
                        end; if Pw:find("trusted") or Pw:find("closer") then
                          if rw == 0 then
                            rw = os.clock();
                          end;
                        else
                          rw = 0;
                        end;
                      end);
                    else
                    end; if rw > 0 then
                      if os.clock()- rw > 4 then
                        return false, "Server pulled you back";
                      end;
                    end; if os.clock() >= Uw then
                      Uw = os.clock() + 1;sw, tw = u[18], false; for Fw, Fw in pairs(sw()) do
                        tw = if type(Fw) == "table" then if Fw.Uid == ow then
                          Fw.State ~= "Slot"
                        else
                          tw
                        else
                          tw;
                        end; if not tw then
                          return false, "Egg went back to its nest";
                        end; else
                      end;tw = u[23];tw();
                    end;bw = u[21]; if not (bw(ow)) then
                      return false;
                    end;Yw = u[11];Yw("Crossing into base"); for Fw = 1, 2, 1 do
                      Fw, Yw, bw, pw = os.clock(), u[26], u[27], u[47];Yw(bw(pw()) * ew); while true do
                        local Pw, Pw, pw = u[32], os.clock()- Fw < 1.5 + u[32]() * 3 and mw[48] < Fw; if Pw then
                          vw = u[21];pw = (vw(ow));
                        else
                          pw = Pw;
                        end; if not pw then
                          break;
                        end;pw = u[23];pw();
                      end; if mw[48] >= Fw then
                        return true;
                      end;Fw = u[21]; if not (Fw(ow)) then
                        return nil;
                      end;Fw = u[11];Fw("Not counted yet, crossing again"); local ow, Pw = u[26], u[27];ow(Pw(ww) * ew);Pw = 0; while true do
                        ow = u[32]; if not (Pw < 0.3 + ow()) then
                          break;
                        end;Fw = u[23];Pw += Fw();
                      end;
                    end; return false;
                  end; local Fw, ow, Pw, pw, ww, ew, vw, bw, Uw, Iw, rw = q:Hf(15, 16, {[1] = u, [15] = u, [20] = u, [16] = u, [13] = u, [10] = mw, [12] = mw, [11] = u, [26] = u, [27] = u, [23] = u, [28] = u, [53] = u, [34] = u, [21] = u, [22] = u, [43] = mw, [24] = u, [32] = u, [54] = u}, H, y, nil), {}, {}, {}, 0, {}, 0, false, {}, 0, u[20];rw.indexMissing = function ()
                    if os.clock() > Iw then
                      Iw, Uw = os.clock() + 30, {}; local Iw, rw, rw, cw = next, u[34], type(u[34].Areas) == "table"; if rw then
                        local zw = u[34];cw = zw.Areas.Directory;
                      else
                        cw = rw;
                      end;rw = cw or {}; for zw, Yw in Iw, rw, nil do
                        zw, cw = ipairs, type(Yw) == "table" and type(Yw.DropTable) == "table" and Yw.DropTable or {}; for Iw, rw in zw(cw) do
                          Iw = type(rw) == "table" and (rw[1] or rw.Category); local cw = Iw and (M(Iw)); if cw then
                            if (tonumber(rw[2] or rw.Weight) or 1) > 0 then
                              if cw.DontRoll then
                                if Yw.IndexIncludeDontRoll then
                                  Uw[Iw] = true;
                                end;
                              else
                                Uw[Iw] = true;
                              end;
                            end;
                          end;
                        end;
                      end;pcall(function ()
                        local Iw, rw = ipairs, table.pack(require(h.Data.HalloweenIndex).GetSections()); for cw, cw in Iw(vm_unpack(rw)) do
                          local Iw, rw = ipairs, cw.Entries or {}; for cw, zw in Iw(rw) do
                            cw = Uw;cw[zw.AssetId] = true;
                          end;
                        end;
                      end);
                    end; local Iw = u[67]; local rw, cw = Iw(), {}; local Iw, zw = rw and type(rw.Index) == "table" and rw.Index or {}, Uw; for Uw in next, zw, nil do
                      if Iw[Uw] ~= true then
                        cw[Uw] = true;
                      end;
                    end; return cw;
                  end; local Uw = {}; local Iw, rw = - 1, u[20];rw.limitedMissing = function ()
                    if os.clock() > Iw then
                      Iw, Uw = os.clock() + 30, {}; local Iw = {"Flurry Finch", "Glacier Claw", "Rime Ram", "Glacierfin", "Snowbreaker", "Whiteout Ryu", "Splinterfang", "Black Ice Lizard", "Iceroot Boar", "Bergbreaker", "Nightclaw", "Blackglass Wyvern", "Polar Waddle", "Quartzback", "Spectrum Prowler", "Boreal Coil", "Prismtusk", "Borealis Hydra"}; for rw, rw in ipairs(Iw) do
                        if M(rw) then
                          Uw[rw] = true;
                        end;
                      end;
                    end; local Iw = u[67]; local rw, cw = Iw(), {}; local Iw, zw = rw and type(rw.Index) == "table" and rw.Index or {}, Uw; for Uw in next, zw, nil do
                      if Iw[Uw] ~= true then
                        cw[Uw] = true;
                      end;
                    end; return cw;
                  end; local Uw = u[20];Uw.missAll = function ()
                    local Uw = u[25]; local Iw, rw = Uw.placeIdx; if Iw then
                      Uw = nil;Uw, rw = u[20], table.clone(u[20].indexMissing());
                    else
                      rw = Iw;
                    end;Uw, Iw = rw or {}, u[25]; if Iw.placeLim then
                      local Iw, rw = next, u[20]; local cw, zw = rw.limitedMissing(); for rw in Iw, cw, zw do
                        Uw[rw] = true;
                      end;
                    end; return Uw;
                  end; local function Uw()
                    if os.clock() < vw then
                      local Iw = ew; return Iw;
                    end;vw, ew = os.clock() + 5, {}; local vw = u[67]; local Iw = vw(); if not (Iw) then
                      vw = ew; return vw;
                    end; local rw, cw, zw = type(Iw.Index) == "table" and Iw.Index or {}, {}, {"Inventory", "EggInventory"}; for Yw, Yw in ipairs(zw) do
                      for tw, tw in next, type(Iw[Yw]) == "table" and Iw[Yw] or {}, nil do
                        if type(tw) == "table" then
                          cw[tw.Category or tw.AssetCategory or ""] = true;
                        end;
                      end;
                    end;Iw = u[34];zw, vw = Iw.Areas, next;Iw = type(zw) == "table" and zw.Directory or {}; for Yw, tw in vw, Iw, nil do
                      zw, Yw = ipairs, type(tw) == "table" and type(tw.DropTable) == "table" and tw.DropTable or {}; for vw, Iw in zw(Yw) do
                        vw = type(Iw) == "table" and (Iw[1] or Iw.Category); local Yw = vw and (M(vw)); local sw, kw = Yw and (tonumber(Iw[2] or Iw.Weight) or 1) > 0; if sw then
                          Iw = Yw.DontRoll;kw = if Iw then tw.IndexIncludeDontRoll else
                            not Iw;
                          else
                            kw = sw;
                          end; if kw then
                            if rw[vw] ~= true then
                              if not (cw[vw]) then
                                ew[vw] = true;
                              end;
                            end;
                          end;
                        end;
                      end;zw = ew; return zw;
                    end;iw = u[20];iw.indexNeeds = Uw;Xw = u[20];Xw.pick = {};Vw = u[20];Vw.skip = {}; local iw, Vw = {["Lowest value"] = "lo", ["Best rarity"] = "r", ["Best mutation"] = "mv", Biggest = "s", Closest = "near"}, {}; local ew = workspace:FindFirstChild("AreaEggSlotsClient"); local function vw(Iw)
                      if Iw.State == "Dropped" or Iw.State == "Carried" then
                        local rw = workspace:FindFirstChild(Iw.Uid) or ew and ew:FindFirstChild(Iw.Uid); local ew, cw = pcall(function ()
                          return rw:GetPivot().Position;
                        end); if ew then
                          if cw then
                            return cw;
                          end;
                        end;
                      end; return Iw.BottomCFrame.Position;
                    end; local function ew(Iw, rw, cw, zw, Yw, tw)
                      local sw = Vw[rw]; if if sw then
                        sw.r ~= Iw
                      else
                        not sw then
                          sw = {r = Iw, e = e(Iw)};Vw[rw] = sw;
                        else
                        end; local kw, Kw, Kw = sw.e, u[20], table.find(u[20].pick, rw); local sw, lw = Kw and "pick" or cw and cw[kw.cat] and "index" or zw and (zw(kw)); if sw then
                          lw = sw;
                        else
                          cw = u[70];lw = cw(Jw, kw) and "filter";
                        end;sw, cw = Kw ~= nil; if sw then
                          cw = sw;
                        else
                          zw = u[20]; local Jw = zw.skip[rw]; local dw = if Jw then not Jw else
                            lw; if dw then
                              Jw = u[25]; local Zw = Jw.zones; local Jw = not Zw; if Zw then
                                local Zw = u[25];cw = Zw.zones[tostring(Iw.AreaId):gsub("%s", "")];
                              else
                                cw = Jw;
                              end;
                            else
                              cw = dw;
                            end;
                          end;kw.tg = cw or false;kw.kind = kw.tg and lw or nil;sw, zw = Iw.State == "Carried" and tonumber(Iw.CarrierUserId); if sw then
                            cw = u[1];zw = sw ~= cw.UserId;
                          else
                            zw = sw;
                          end;kw.held = zw and f:GetPlayerByUserId(sw) or nil; local Jw, cw, zw, dw = vw(Iw), kw.n, kw.tg; if zw then
                            sw = u[20];dw = (100- (sw.rank["Steal:" .. lw] or 9)) * 1000- (Kw or 0);
                          else
                            dw = zw;
                          end;zw, sw = dw or 0, - kw.v;kw.Uid = rw;kw.Pos = Jw;kw.Name = cw;kw.b = zw;kw.lo = sw; if Yw == "near" then
                            Iw = nil; if tw then
                              lw = u[28];Iw = - lw(kw.Pos.X- tw.X, 0, kw.Pos.Z- tw.Z).Magnitude;
                            else
                              Iw = tw;
                            end;kw.near = Iw or 0;
                          end; if Yw == "mv" then
                            if not (kw.mv) then
                              kw.mv = #kw.m > 0 and kw.v / math.max(w(kw.cat, kw.s, {}), 1) or 1;
                            end;
                          end; return kw;
                        end; local Jw = u[20];Jw.atSafe = function (Jw)
                          local Iw = u[25]; if Iw.dropSafe ~= true then
                            return false;
                          elseif type(Jw) ~= "table" then
                            return false;
                          elseif Jw.State == "Carried" then
                            return false;
                          end;Iw = workspace:FindFirstChild("AreaEggSlotsClient"); local rw = Iw and Iw:FindFirstChild(tostring(Jw.Uid)) or workspace:FindFirstChild(tostring(Jw.Uid));Iw = rw and rw:IsA("Model") and rw:GetPivot().Position or typeof(Jw.BottomCFrame) == "CFrame" and Jw.BottomCFrame.Position;Jw, rw = Iw ~= nil; if Jw then
                            local cw;cw, rw = u[24], Iw.X < u[24]().X + 50;
                          else
                            rw = Jw;
                          end; return rw;
                        end; local function Jw(Iw, rw)
                          local cw, zw = {}, os.clock(); if if Iw then
                            not Iw
                          else
                            t() <= 0 then
                              ww = zw; local Yw = bw; local tw, sw = not Yw; if Yw then
                                sw = tw;
                              else
                                local kw = u[22];sw = kw("Cycle", "IsNightPhase", i());
                              end; if sw then
                                bw, pw = true, {};tw, Yw = pairs, u[18]; local sw = table.pack(Yw()); for Yw, kw in tw(vm_unpack(sw)) do
                                  if type(kw) == "table" then
                                    if kw.Uid then
                                      Yw = pw;Yw[kw.Uid] = true;
                                    end;
                                  end;
                                end;
                              end; if not (rw) then
                                return cw;
                              end;
                            end; if zw- ww > 8 then
                              bw = false;
                            end; local bw = u[25]; local Yw, tw = bw.index and Uw(), u[20]; local Uw, sw = tw.wantEgg, u[25]; local kw = iw[sw.order] or "v";tw, sw, bw = zw- ww > 8, {}, u[15]; local ww = bw();bw = nil; if ww then
                              local Kw = u[15];bw = Kw().Position;
                            else
                              bw = ww;
                            end; local Kw, lw = pairs, u[18]; local dw, Zw = table.pack(lw()), 0; for Ow, Rw in Kw(vm_unpack(dw)) do
                              lw = type(Rw) == "table" and Rw.Uid;Ow, ww = type(lw) == "string"; if Ow then
                                local dw, aw = Rw.State == "Slot" or Rw.State == "Dropped" or Rw.State == "GuardCarried"; if dw then
                                  aw = dw;
                                else
                                  local Nw = u[20];aw = lw == Nw.mgUid and Rw.State ~= "Carried" and Rw.State ~= "Claimed";
                                end;dw = nil; if aw then
                                  dw = aw;
                                else
                                  local Nw; if Iw then
                                    local _w = u[20];Nw = lw == _w.curUid;
                                  else
                                    Nw = Iw;
                                  end;dw = Nw and Rw.State == "Carried";
                                end; if dw then
                                  ww = dw;
                                else
                                  local dw, Nw = Rw.State == "Carried"; if dw then
                                    aw = tonumber(Rw.CarrierUserId); local _w; if aw then
                                      _w = aw;
                                    else
                                      local aw = u[1];_w = aw.UserId;
                                    end; local aw = u[1];Nw = _w ~= aw.UserId;
                                  else
                                    Nw = dw;
                                  end; if Nw then
                                    dw = nil; if Iw then
                                      dw = Iw;
                                    else
                                      local aw = u[25];dw = aw.thief;
                                    end; local aw; if dw then
                                      aw = dw;
                                    else
                                      local dw;dw, aw = u[20], table.find(u[20].pick, lw);
                                    end; if aw then
                                      ww = aw;
                                    else
                                      local dw = u[20]; local aw = lw == dw.chaseUid; if aw then
                                        dw = nil;dw, ww = u[20], os.clock()- (u[20].chaseAt or 0) < 120;
                                      else
                                        ww = aw;
                                      end;
                                    end;
                                  else
                                    ww = Nw;
                                  end;
                                end;
                              else
                                ww = Ow;
                              end; local dw, aw = ww and not lw:find("^FirstAreaEgg") and typeof(Rw.BottomCFrame) == "CFrame"; if dw then
                                if Iw then
                                  aw = Iw;
                                else
                                  Ow = u[20];aw = not Ow.atSafe(Rw);
                                end;
                              else
                                aw = dw;
                              end; if aw then
                                sw[lw] = true;Zw = if pw[lw] then Zw + 1 else
                                  Zw;Ow, dw = u[20], table.find(u[20].pick, lw); local Ow; if Iw then
                                    Ow = Iw;
                                  else
                                    local aw; if dw then
                                      aw = dw;
                                    else
                                      local Nw = (ow[lw] or 0) < zw; if Nw then
                                        local _w = u[25];aw = not (_w.dropSafe == true and (Pw[lw] or 0) >= zw);
                                      else
                                        aw = Nw;
                                      end;
                                    end;Ow = aw and (tw or not pw[lw] or dw);
                                  end; if Ow then
                                    local pw = ew(Rw, lw, Yw, Uw, kw, bw); if Iw then
                                      cw[#cw + 1] = pw;
                                    elseif pw.tg then
                                      local ew = u[25]; if ew.steal then
                                        cw[#cw + 1] = pw;
                                      elseif pw.kind == "wisp" then
                                        cw[#cw + 1] = pw;
                                      elseif pw.kind == "pick" then
                                        cw[#cw + 1] = pw;
                                      end;
                                    end;
                                  end;
                                else
                                end;
                              end; if rw then
                                tw = u[20];tw.fieldFresh = Zw <= 2;
                              end; for pw in next, Vw, nil do
                                if not (sw[pw]) then
                                  Vw[pw] = nil;
                                end;
                              end;Kw = u[20];bw = #Kw.pick; for Vw = bw, 1, - 1 do
                                tw = u[20]; if not (sw[tw.pick[Vw]]) then
                                  table.remove(u[20].pick, Vw);
                                end;
                              end;ww, zw = next, u[20];tw = zw.skip; for Vw in ww, tw, nil do
                                if not (sw[Vw]) then
                                  zw = u[20];zw.skip[Vw] = nil;
                                end;
                              end;table.sort(cw, function (Vw, pw)
                                if Vw.b ~= pw.b then
                                  return Vw.b > pw.b;
                                end; if Vw[kw] ~= pw[kw] then
                                  return Vw[kw] > pw[kw];
                                end; return Vw.v > pw.v;
                              end); return cw;
                            end; local Vw = u[20];Vw.sortKey = function ()
                              local Vw = u[25]; return iw[Vw.order] or "v";
                            end; local Vw = u[20];Vw.stealSort = function (Vw)
                              local pw = u[25]; local ww = iw[pw.order] or "v";table.sort(Vw, function (pw, ew)
                                if pw.b ~= ew.b then
                                  return pw.b > ew.b;
                                end; if (pw[ww] or 0) ~= (ew[ww] or 0) then
                                  return (pw[ww] or 0) > (ew[ww] or 0);
                                end; return pw.v > ew.v;
                              end); return Vw;
                            end; local Vw; local pw = 0; local function ww()
                              if Vw then
                                if os.clock()- pw < 0.3 then
                                  local ew = Vw; return ew;
                                end;
                              end; local ew, bw, Uw = Jw(false), os;Uw, Vw = bw.clock(), ew;pw = Uw;Uw = Vw; return Uw;
                            end; local pw = u[20];pw.fresh = function ()
                              Vw = nil;
                            end; local Vw = u[20];Vw.targetsSoon = function ()
                              return Jw(false, true);
                            end; local Vw = u[20];Vw.allEggs = function ()
                              return Jw(true);
                            end;gw = u[20];gw.reach = Tw; local Vw = 115;pcall(function ()
                              Vw = tonumber(require(h.Shared.Types.Eggs).MAX_INVENTORY) or Vw;
                            end);gw = u[20];gw.bagMax = Vw; local gw = 0; local function Jw()
                              local pw = 0; for ew in pairs(c()) do
                                pw += 1;
                              end; local ew = Vw; return pw >= ew;
                            end; local function Vw(pw)
                              if os.clock()- gw < 1 then
                                return true;
                              end; local ew, bw = pairs, table.pack(c()); local Uw; for Iw, rw in ew(vm_unpack(bw)) do
                                if type(rw) == "table" then
                                  if rw.Placement then
                                  else
                                    local bw = u[20]; if bw.reserved[Iw] then
                                    else
                                      local bw = u[20]; local cw, zw = bw.protect; if cw then
                                        bw = u[20];zw = bw.protect(Iw, rw);
                                      else
                                        zw = cw;
                                      end; if zw then
                                      else
                                        bw = e(rw); if #bw.m == 0 then
                                          if bw.v < pw then
                                            cw = u[25]; if bw.v < (cw.bagMax or 1 / 0) then
                                              local rw = bw.v;pw, Uw = rw, Iw;
                                            else
                                            end;
                                          else
                                          end;
                                        else
                                        end;
                                      end;
                                    end;
                                  end;
                                else
                                end;
                              end; if not (Uw) then
                                return false;
                              end;n("RE/PetSatchel/SellSelection", {Eggs = {Uw}, Assets = {}});gw = os.clock();ew = u[11];ew("Sold a cheap egg to make room", "ok"); return true;
                            end; local gw; local pw = u[20];pw.bagCheck = function ()
                              gw = nil; local pw = u[25]; if pw.bagSell then
                                if Jw() then
                                  Vw(1 / 0);
                                end;
                              end;
                            end;Ew = u[34]; if Ew.Egg then
                              Mw = u[34]; if Mw.Egg.OwnerRefreshed then
                                Xw = u[34];L(Xw.Egg.OwnerRefreshed, function (Ew)
                                  local Mw = u[1]; if Ew == Mw.UserId then
                                    local Ew = u[25]; if Ew.bagSell then
                                      if not (gw) then
                                        gw = true;task.defer(u[20].bagCheck);
                                      end;
                                    end;
                                  end;
                                end);
                              end;
                            end; function Sw.ready()
                              if t() <= 0 then
                                return nil;
                              elseif (Sw.full or 0) > os.clock() then
                                return nil;
                              end; local gw = ww()[1]; if not (gw) then
                                return nil;
                              end; local Ew = u[20];Ew.stealNext = gw.kind;Ew = u[20]; return Ew.rank["Steal:" .. gw.kind] or 9;
                            end; local gw = u[20];gw.stealWants = function ()
                              local gw = Sw.inq == true or u[4] == Sw; return gw;
                            end; function Sw.want()
                              local gw = u[20];gw.curUid = nil;gw = t(); if gw <= 0 then
                                ww(); local Ew = u[11]; return Ew("Waiting for daytime");
                              end; if os.clock()- Ww < 1.5 then
                                return "wait";
                              end; if (Sw.full or 0) > os.clock() then
                                gw = u[11]; return gw(Sw.fullTx or "Bag full, retrying soon", "warn");
                              end;gw = ww();Sw.empty = #gw == 0 and (Sw.empty or os.clock()) or nil; if #gw == 0 then
                                local Ww = u[11]; return Ww("No egg matches your targets");
                              end; local Ww, Ew = ipairs; for Mw, Xw in Ww(gw) do
                                if Xw.held then
                                  Mw = u[20]; if Mw.bat() then
                                    Ew = Xw; break;
                                  end;
                                else
                                  Ew = Xw; break;
                                end;
                              end; if not (Ew) then
                                Ww = u[11]; return Ww("Matching eggs are in other players' hands");
                              end; if Jw() then
                                gw = u[25]; if gw.bagSell then
                                  if Vw(Ew.v) then
                                    return "wait";
                                  end;
                                end;Sw.full = os.clock() + 30; local Jw, Mw = u[11], u[25]; return Jw(Mw.bagSell and "Bag is full, no cheaper egg to sell" or "Bag full, place or sell eggs", "warn");
                              end;Ww, gw = u[20];gw, Ww.rank.Steal = u[20], u[20].rank["Steal:" .. Ew.kind] or 9; return Ew;
                            end; local function Ww(gw)
                              local Ew = u[18]; local Jw = Ew(); if type(Jw[gw]) == "table" then
                                return Jw[gw];
                              end; for Ew, Ew in pairs(Jw) do
                                if type(Ew) == "table" then
                                  if Ew.Uid == gw then
                                    return Ew;
                                  end;
                                end;
                              end;
                            end; local function gw(Ew)
                              local Jw = Ww(Ew); local Mw, Xw = Jw and Jw.State == "Carried" and f:GetPlayerByUserId(tonumber(Jw.CarrierUserId) or 0); if Mw then
                                Jw = u[1];Xw = Mw ~= Jw;
                              else
                                Xw = Mw;
                              end;Jw = Xw and Mw.Character and Mw.Character:FindFirstChild("HumanoidRootPart"); if Jw then
                                return Jw, Mw;
                              end;Xw = workspace:FindFirstChild(Ew); if not Xw then
                                return;
                              end;Jw, Mw = ipairs, table.pack(Xw:GetDescendants()); for pw, ew in Jw(vm_unpack(Mw)) do
                                if ew:IsA("JointInstance") or ew:IsA("WeldConstraint") or ew:IsA("RigidConstraint") then
                                  Ew, pw = ipairs, {ew.Part0, ew.Part1}; for Mw, ew in Ew(pw) do
                                    local pw, bw = ew and not ew:IsDescendantOf(Xw) and ew:FindFirstAncestorOfClass("Model"); if pw then
                                      Mw = u[1];bw = pw ~= Mw.Character;
                                    else
                                      bw = pw;
                                    end;Mw = bw and (f:GetPlayerFromCharacter(pw)); if Mw then
                                      return pw:FindFirstChild("HumanoidRootPart") or ew, Mw;
                                    end;
                                  end;
                                end;
                              end;Ew = Xw:FindFirstChild("Hitbox", true); local Mw, pw, ew, bw, Uw = Ew and Ew.Position or Xw:GetPivot().Position, ipairs, table.pack(f:GetPlayers()), 40; for Xw, Iw in pw(vm_unpack(ew)) do
                                Xw = u[1];Jw = Iw ~= Xw and Iw.Character and Iw.Character:FindFirstChild("HumanoidRootPart"); if Jw then
                                  if (Jw.Position- Mw).Magnitude < bw then
                                    Ew = (Jw.Position- Mw).Magnitude;bw, Uw = Ew, Iw;
                                  else
                                  end;
                                else
                                end;
                              end; if Uw then
                                return Uw.Character.HumanoidRootPart, Uw;
                              end;
                            end; local function Ew(Jw)
                              local Mw = Ww(Jw); local Xw, pw = Mw and Mw.State == "Carried"; if Xw then
                                Jw = nil;Jw, pw = u[1], (tonumber(Mw.CarrierUserId) or 0) ~= u[1].UserId;
                              else
                                pw = Xw;
                              end; return pw;
                            end; local Jw, Mw = {}, u[20];Mw.unblock = function ()
                              for Mw, Xw in next, ow, nil do
                                if Xw- os.clock() <= 20 then
                                  ow[Mw] = nil;
                                end;
                              end;table.clear(Jw);
                            end; local function Mw(Xw)
                              local pw = u[25]; local ew, bw = pw.moveTo == "Teleport"; if ew then
                                pw = u[20];bw = pw.tpCodium();
                              else
                                bw = ew;
                              end;pw = nil; if bw then
                                ew = nil;ew, pw = u[20], table.find(u[20].TZ, tostring(Xw.a)) ~= nil;
                              else
                                pw = bw;
                              end;ew = nil; if pw then
                                bw = nil;bw, ew = u[25], table.find(u[25].tpZones or {}, tostring(Xw.a)) ~= nil;
                              else
                                ew = pw;
                              end; return ew;
                            end; local function Xw(pw, ew, bw)
                              local Uw, Iw = pw.Uid, u[1]; local rw, cw = Iw.Character, u[8]; local zw, Yw = cw(), u[25];cw, Iw = Yw.thief or pw.kind == "pick"; if cw then
                                Iw = cw;
                              else
                                Yw = u[20];Iw = Uw == Yw.chaseUid;
                              end; if Iw then
                                if (Jw[Uw] or 0) > os.clock() then
                                  return false, "Taken by someone";
                                end;
                              else
                                return false, "Taken by someone";
                              end;Yw = u[20]; if not (Yw.bat()) then
                                return false, "No bat to take it back";
                              end;Yw = u[20]; if Yw.invisible() then
                                Iw = u[11];Iw("Turning visible to take " .. pw.Name .. " back");cw = u[20];cw.keepVis = os.clock() + 120; local tw = u[20]; if tw.body(false) then
                                  if not (ew()) then
                                    return false, "visible";
                                  end;
                                else
                                  return false, "visible";
                                end;
                              end; if u[13](ew) then
                                Yw = u[14]; if not (Yw(ew)) then
                                  return false, "Stuck on treadmill";
                                end;
                              else
                                return false, "Stuck on treadmill";
                              end;Yw, cw = gw(Uw), u[15];Iw = cw(); if Yw then
                                if Iw then
                                  if (Yw.Position- Iw.Position).Magnitude > 700 then
                                    cw = u[11];cw("Ragdoll jump to the carrier");Aw(function ()
                                      local tw = gw(Uw); local sw; if tw then
                                        local kw;kw, sw = u[28], tw.Position + u[28](0, 3, 0);
                                      else
                                        sw = tw;
                                      end; return sw;
                                    end, ew);
                                  end;
                                end;
                              end;Iw = u[20];Iw.godHunt = true; local tw;Iw = u[61]; local function sw(kw)
                                if tw then
                                  pcall(u[20].huntStep, tw[1], tw[2], kw);
                                end;
                              end; local kw, Kw, lw = Iw.PreSimulation:Connect(sw), os.clock(), false;sw, Iw = 0, 0; while true do
                                cw = ew(); local dw; if cw then
                                  local Zw = u[1];dw = Zw.Character == rw;
                                else
                                  dw = cw;
                                end; if not (dw and os.clock()- Kw < 90) then
                                  break;
                                end; local Zw, Ow = u[21], lw; if Zw(Uw) then
                                  lw = true; break;
                                end;Zw = Ww(Uw); if if Zw then
                                  Zw.State ~= "Carried"
                                else
                                  not Zw then
                                    lw = Zw ~= nil and (Zw.State == "Slot" or Zw.State == "Dropped" or Zw.State == "GuardCarried" and Mw(pw)); break;
                                  end;Zw, dw = gw(Uw); local gw, Rw = Zw and dw; if gw then
                                    local aw = u[16];Rw = not aw(Zw.Position);
                                  else
                                    Rw = gw;
                                  end;tw = Rw and {dw, Zw} or nil; if not tw and zw then
                                    zw.PlatformStand = false;
                                  end;sw = Zw and 0 or sw;Rw = u[11];Rw(Zw and (tw and ("Chasing %s for %s"):format(dw.DisplayName, pw.Name) or "The carrier reached their base") or "Looking for the egg carrier");dw = u[23];Rw = dw(); if Zw then
                                  else
                                    sw += Rw; if sw >= 3 then
                                      lw, Yw = Ow, Zw; break;
                                    end;
                                  end;Iw = Zw and not tw and Iw + Rw or 0; if Iw > 1.5 then
                                    Jw[Uw] = os.clock() + 60;lw, Yw = Ow, Zw; break;
                                  end;Yw = Zw;
                                end;tw = nil;kw:Disconnect();Kw = u[20];Kw.godHunt = false; if zw then
                                  zw.PlatformStand = false;
                                end;zw, sw = lw and (ew()); if zw then
                                  Kw = u[1];sw = Kw.Character == rw;
                                else
                                  sw = zw;
                                end; if sw then
                                  local function gw(tw)
                                    if typeof(tw.BottomCFrame) == "CFrame" then
                                      pw.Pos = tw.BottomCFrame.Position;
                                    end;pw.figY = nil; local tw, sw = Bw(pw, ew); if sw == "grabbed" then
                                      return true;
                                    end; return tw and "done" or false, sw;
                                  end; local function tw(sw)
                                    local dw = sw; if Mw(pw) then
                                      local Zw = 0;sw = dw; while Zw < 15 and (ew()) do
                                        sw = Ww(Uw); if sw then
                                          if not (sw.State == "GuardCarried") then
                                            break;
                                          end;
                                        else
                                          break;
                                        end; local Ow = u[11];Ow("Waiting for the guard to bring " .. pw.Name .. " back");Ow = u[23];Zw = Zw + Ow();
                                      end; if sw then
                                        if not (sw.State == "Slot") then
                                          return false, "Could not take the fallen egg";
                                        end;
                                      else
                                        return false, "Could not take the fallen egg";
                                      end; return gw(sw);
                                    end;sw = u[11];sw(pw.Name .. " went back to its nest, going for it");pw.Pos = dw.BottomCFrame.Position;dw, sw = Tw(pw, ew); if dw then
                                      return Cw(Uw, ew, pw.Pos);
                                    end; return dw, sw;
                                  end;Iw = u[21];zw, rw = Iw(Uw), Ww(Uw);kw = (if zw then not zw else
                                    rw) and (rw.State == "Slot" or rw.State == "GuardCarried" and Mw(pw)); if kw then
                                      zw = (tw(rw));
                                    else
                                      if zw then
                                      else
                                        if rw then
                                          Yw = u[11];Yw("The egg fell, taking it"); local Iw, Yw, sw, kw = vw(rw), u[26], u[27], u[28];Yw(sw(Iw + kw(0, 3, 0)));zw = (Cw(Uw, ew, Iw));
                                        else
                                        end;
                                      end; if zw then
                                        cw = u[22];cw("Egg", "DropFieldEgg", "PlayerRequest");Kw = 0; while true do
                                          local Iw = u[23];Kw += Iw();rw = Ww(Uw);Iw = u[32]; if Kw > 1 + Iw() or not rw or rw.State ~= "Carried" then
                                            break;
                                          end;
                                        end; if rw then
                                          if rw.State == "Dropped" then
                                            local Iw;zw, Iw = Cw(Uw, ew, vw(rw)), Ww(Uw);rw = Iw;
                                          else
                                          end;
                                        else
                                        end; local vw = u[21];zw = if vw(Uw) then zw else
                                          if rw then
                                            if rw.State == "Slot" then
                                              tw(rw)
                                            else
                                              if rw.State == "GuardCarried" then
                                                if Mw(pw) then
                                                  tw(rw)
                                                else
                                                  zw
                                                else
                                                  zw
                                                else
                                                  zw;
                                                else
                                                end;
                                              end; if zw == "done" then
                                                return true;
                                              end; if zw then
                                                tw = u[21]; if tw(Uw) then
                                                  local Mw = u[25]; if Mw.moveTo == "Teleport" then
                                                    local Mw = u[20]; if Mw.tpCodium() then
                                                      local Mw, vw = gw(rw or {}); return Mw == true or Mw == "done", vw;
                                                    end;
                                                  end;
                                                end;
                                              end; if zw then
                                                local gw, Mw = nw(Uw, ew); if not (gw) then
                                                  if ew() then
                                                    if (bw or 0) < 4 then
                                                      if Ew(Uw) then
                                                        return Xw(pw, ew, (bw or 0) + 1);
                                                      end;
                                                    end;
                                                  end;
                                                end; return gw, Mw;
                                              end;
                                            end;Jw[Uw] = math.max(Jw[Uw] or 0, os.clock() + 0.5); return false, lw and "Could not take the fallen egg" or "The carrier got away with the egg";
                                          end; function Sw.run(gw, Jw)
                                            local Mw = u[20];Mw.stealKind = gw.kind;Mw = u[20];Mw.flyY = nil;Mw = u[20];Mw.curArea = tostring(gw.a);Sw.cv = gw.v;Mw = u[20];Mw.curUid = gw.Uid;Mw = u[20]; if Mw.hud then
                                              local pw = u[20];pw.hud.Refresh();
                                            end;Mw = u[21]; local pw = Mw();Mw = nil; if pw then
                                              local ew = u[21];Mw = not ew(gw.Uid);
                                            else
                                              Mw = pw;
                                            end; if Mw then
                                              pw = u[22];pw("Egg", "DropFieldEgg", "PlayerRequest"); local ew = 0; while true do
                                                local vw = u[21]; if not (vw() and ew < 1.5) then
                                                  break;
                                                end;vw = u[23];ew += vw();
                                              end;
                                            end;Mw = u[46];Mw.cur = gw.Name;Mw = u[20]; if Mw.greenLight then
                                              pw = u[20];pw.greenLight(gw.Uid, Jw);
                                            end;Mw = u[1]; local ew, vw, bw, Uw, Iw, rw = Mw.Character, Jw, false;Mw = u[25]; local cw, zw = iw[Mw.order] or "v"; local function iw()
                                              if not (zw) then
                                                local Yw = u[21]; if not (Yw()) then
                                                  if os.clock() >= (Sw.bcAt or 0) then
                                                    Sw.bcAt = os.clock() + 0.3; local Yw = ww()[1]; if Yw then
                                                      if Yw.Uid ~= gw.Uid then
                                                        if not (Yw.held) then
                                                          if Yw.b > gw.b then
                                                            zw = Yw;
                                                          elseif Yw.b == gw.b then
                                                            if cw ~= "near" then
                                                              if (Yw[cw] or 0) > (gw[cw] or 0) then
                                                                zw = Yw;
                                                              elseif Yw[cw] == gw[cw] then
                                                                if Yw.v > gw.v then
                                                                  zw = Yw;
                                                                end;
                                                              end;
                                                            end;
                                                          end;
                                                        end;
                                                      end;
                                                    end;
                                                  end;
                                                end;
                                              end; local ww = if zw then not zw else Jw(); return ww;
                                            end;pw = u[25]; local ww, cw = pw.adminSteal; if ww then
                                              cw = ww;
                                            else
                                              pw = nil;pw, cw = u[20], gw.Uid == u[20].mgUid;
                                            end; if cw and (Gw()) then
                                              Uw = Fw(gw, Jw); if Uw then
                                                ww = mw[43]; if ww() then
                                                  Pw[gw.Uid] = os.clock() + 300;
                                                end;pw, Mw = u[11], mw[43];pw(Mw() and "Dropped " .. gw.Name .. " at the safe zone" or "Stole " .. gw.Name, "ok"); return;
                                              end; local Fw = u[21]; if Fw() then
                                                local Yw = u[22];Yw("Egg", "DropFieldEgg", "PlayerRequest");
                                              end; if Jw() then
                                                Fw = u[1]; if Fw.Character ~= ew then
                                                  return;
                                                end;
                                              else
                                                return;
                                              end;
                                            else
                                              local Fw = u[25]; if Fw.adminSteal then
                                                Jw = function ()
                                                  local Fw = u[21]; if not (Fw()) then
                                                    if Gw() then
                                                      bw = true; return false;
                                                    end;
                                                  end; return vw();
                                                end;
                                              else
                                              end;
                                            end;Mw = u[20];Mw.tpOv = nil;ww = u[20];cw, Mw = ww.tpLost(gw.Uid), u[20]; local Fw, Yw, tw, sw = Mw.tpCodium(), os.clock(), u[20], u[25];Mw, pw = sw.moveTo == "Teleport"; if Mw then
                                              ww = nil;ww, pw = u[20], table.find(u[20].TZ, tostring(gw.a)) ~= nil;
                                            else
                                              pw = Mw;
                                            end;sw = nil; if pw then
                                              Mw = nil;Mw, sw = u[25], table.find(u[25].tpZones or {}, tostring(gw.a)) ~= nil;
                                            else
                                              sw = pw;
                                            end;Mw = nil; if sw then
                                              ww = u[15];Mw = ww() ~= nil;
                                            else
                                              Mw = sw;
                                            end;tw.tpNow = Mw and not (Fw and cw >= 6);sw, pw, tw = u[20], u[20], u[20];Mw, ww = tw.tpNow and Fw and cw >= 2; if Mw then
                                              local kw, Kw = cw >= 5; if kw then
                                                tw = u[20];Kw = tw.TPM[1];
                                              else
                                                Kw = kw;
                                              end;kw = nil; if Kw then
                                                kw = Kw;
                                              else
                                                local lw = u[20]; local dw = lw.tpRapid(); if dw then
                                                  lw = u[20];kw = lw.TPM[2];
                                                else
                                                  kw = dw;
                                                end;
                                              end; if kw then
                                                ww = kw;
                                              else
                                                Kw = u[20];ww = Kw.TPM[3];
                                              end;
                                            else
                                              ww = Mw;
                                            end;sw.tpOv, pw.agForce = ww or nil, Fw and cw >= 5;ww, Mw = Fw and cw >= 2; if ww then
                                              tw = u[20];Mw = tw.tpOv or cw >= 6;
                                            else
                                              Mw = ww;
                                            end; if Mw then
                                              ww, pw, sw = u[11], cw >= 6 and "Walk"; if pw then
                                                sw = pw;
                                              else
                                                tw = u[20];sw = tw.tpOv;
                                              end; local kw = u[20];ww("Lost " .. cw .. " times, trying " .. sw .. (kw.agForce and " with Anti Guard" or ""));
                                            end; if Fw then
                                              if cw >= 6 then
                                                sw = u[20];sw.tpFail[gw.Uid][2] = os.clock();
                                              end;
                                            end; if gw.held then
                                              Iw = "Taken by someone";
                                            else
                                              ww = u[20]; if ww.tpNow then
                                                rw = true;tw, pw = Bw(gw, iw); if pw == "grabbed" then
                                                  Uw, Iw = nw(gw.Uid, Jw);
                                                else
                                                  Uw, Iw = tw, pw;
                                                end; if Uw then
                                                else
                                                  if Jw() then
                                                    sw = u[1]; if sw.Character == ew then
                                                      if Ew(gw.Uid) then
                                                        local kw, Kw = u[20], u[20];kw.chaseUid, Kw.chaseAt = gw.Uid, os.clock();Uw, Iw = Xw(gw, Jw);
                                                      else
                                                        local kw, Kw = Iw == "Dropped on the way"; if kw then
                                                          Mw = u[20];Kw = Mw.tpCodium();
                                                        else
                                                          Kw = kw;
                                                        end; if Kw then
                                                          kw = Ww(gw.Uid); if kw then
                                                            if kw.State == "Dropped" then
                                                              if typeof(kw.BottomCFrame) == "CFrame" then
                                                                gw.Pos = kw.BottomCFrame.Position;gw.figY = nil;Uw, Iw = Bw(gw, Jw);
                                                              else
                                                              end;
                                                            else
                                                            end;
                                                          else
                                                          end;
                                                        else
                                                          if Iw == "Dropped on the way" then
                                                            local Bw = mw[51]; if Bw(gw.Uid, Jw) then
                                                              Uw, Iw = nw(gw.Uid, Jw);
                                                            else
                                                            end;
                                                          else
                                                          end;
                                                        end;
                                                      end;
                                                    else
                                                    end;
                                                  else
                                                  end;
                                                end; local Bw = u[20];Bw.tpOv = nil; local kw, Kw = if Uw then not Uw else
                                                  Fw; if kw then
                                                    Bw = u[20];Kw = (Bw.gotAt[gw.Uid] or 0) >= Yw;
                                                  else
                                                    Kw = kw;
                                                  end;Bw = Kw and Ww(gw.Uid);kw = Bw and (Bw.State == "GuardCarried" or Bw.State == "Slot"); if kw then
                                                    Kw = u[20];Kw.tpFail[gw.Uid] = {cw + 1, os.clock()};
                                                  end;
                                                else
                                                  for Bw = 1, 2, 1 do
                                                    local kw, Kw = Tw(gw, iw); if kw then
                                                      Uw, Iw = kw, Kw; break;
                                                    elseif Kw == "Taken by someone" then
                                                      Uw, Iw = kw, Kw; break;
                                                    else
                                                      Bw = u[1]; if Bw.Character ~= ew then
                                                        Uw, Iw = kw, Kw; break;
                                                      elseif Jw() then
                                                        local Tw = u[29]; if not (Tw()) then
                                                          Uw, Iw = kw, Kw; break;
                                                        end;
                                                      else
                                                        Uw, Iw = kw, Kw; break;
                                                      end;
                                                    end;Bw = u[11];Bw("Knocked down, trying again");Uw, Iw = kw, Kw;
                                                  end; if Uw then
                                                    local Tw = u[18]; for Bw, Bw in pairs(Tw()) do
                                                      if type(Bw) == "table" then
                                                        if Bw.Uid == gw.Uid then
                                                          if Bw.State ~= "Slot" then
                                                            if Bw.State ~= "Dropped" then
                                                              local Tw, Bw = false, "Taken by someone";Uw, Iw = Tw, Bw;
                                                            else
                                                            end;
                                                          else
                                                          end;
                                                        else
                                                        end;
                                                      else
                                                      end;
                                                    end;
                                                  else
                                                  end;
                                                end;
                                              end;Mw = nil; if zw then
                                                Yw = u[21];Mw = not Yw();
                                              else
                                                Mw = zw;
                                              end; if Mw then
                                                tw = u[11];tw("Better egg: " .. tostring(zw.Name) .. ", switching"); return;
                                              end; if Iw == "Taken by someone" then
                                                ww, cw = u[20], u[20];ww.chaseUid, cw.chaseAt = gw.Uid, os.clock();Uw, Iw = Xw(gw, Jw);
                                              else
                                                if Uw then
                                                  if rw then
                                                  else
                                                    tw, Yw = Cw(gw.Uid, Jw, gw.Pos, true);Mw, Fw = nil; if tw then
                                                      Mw, Fw = nw(gw.Uid, Jw);
                                                    else
                                                      Mw, Fw = tw, Yw;
                                                    end; if Mw then
                                                      Uw, Iw = Mw, Fw;
                                                    else
                                                      if Jw() then
                                                        if Ew(gw.Uid) then
                                                          pw, iw = u[20], u[20];pw.chaseUid, iw.chaseAt = gw.Uid, os.clock();Uw, Iw = Xw(gw, Jw);
                                                        else
                                                          Uw, Iw = Mw, Fw;
                                                        end;
                                                      else
                                                        Uw, Iw = Mw, Fw;
                                                      end;
                                                    end;
                                                  end;
                                                else
                                                end;
                                              end;ww = nil; if bw then
                                                pw = u[21];ww = not pw();
                                              else
                                                ww = bw;
                                              end; if ww then
                                                if vw() then
                                                  tw = u[1]; if tw.Character == ew then
                                                    Fw = u[11];Fw("Admin treadmill is up, switching to Instant steal"); return Sw.run(gw, vw);
                                                  end;
                                                end;
                                              end;Mw = u[21]; if Mw() then
                                                sw = u[1]; if sw.Character == ew then
                                                  if not (Uw) then
                                                    ww = mw[43]; if not (ww()) then
                                                      Yw = u[22];Yw("Egg", "DropFieldEgg", "PlayerRequest");
                                                    end;
                                                  end;
                                                end;
                                              end; if Uw then
                                                tw = u[20]; if tw.chaseUid == gw.Uid then
                                                  Yw = u[20];Yw.chaseUid = nil;
                                                end;
                                              end; if not (Uw) then
                                                cw, iw, pw = Ww(gw.Uid), 0; if rw then
                                                  Fw = nil;Fw, pw = u[25], tostring(u[25].tpDel):lower() ~= "walk";
                                                else
                                                  pw = rw;
                                                end; if pw then
                                                  iw = 12;
                                                else
                                                  if cw then
                                                    if cw.State == "GuardCarried" then
                                                      sw = u[11];sw("Waiting for the guard to bring " .. gw.Name .. " back");
                                                    end;
                                                  end;
                                                end; while Jw() and iw < 12 do
                                                  ww = Ww(gw.Uid); if ww then
                                                    if not (ww.State == "GuardCarried") then
                                                      break;
                                                    end;
                                                  else
                                                    break;
                                                  end;tw = u[23];iw += tw();
                                                end;
                                              end; if Iw == "visible" then
                                                return;
                                              end;iw, pw, Fw = Iw == "Egg went back to its nest", u[20], table.find(u[20].pick, gw.Uid); if Uw then
                                                if Fw then
                                                  table.remove(u[20].pick, Fw);
                                                end;sw, Yw = u[11], mw[43];sw(Yw() and "Dropped " .. gw.Name .. " at the safe zone" or "Stole " .. gw.Name, "ok");ww = mw[43];Mw = ww() and Jw() and Ww(gw.Uid); if Mw then
                                                  if Mw.State == "Dropped" then
                                                    Pw[gw.Uid] = os.clock() + 300;
                                                  end;
                                                end;
                                              elseif Iw == nil and Uw == nil then
                                                cw = u[11];cw("Sent " .. gw.Name .. " home", "ok");
                                              else
                                                tw = Jw(); local Ww; if tw then
                                                  local mw = u[1];Ww = mw.Character == ew;
                                                else
                                                  Ww = tw;
                                                end; if Ww and (B()) then
                                                  if Iw == "The carrier got away with the egg" then
                                                    local Ww = u[20];Ww.chaseUid = nil;
                                                  elseif Iw == "No bat to take it back" then
                                                    local Ww = u[20];Ww.chaseUid = nil;
                                                  end; if Iw == "No bat to take it back" then
                                                    ow[gw.Uid] = os.clock() + 20;
                                                  end;Sw.fullTx = nil; if Iw == "Pet bag is full" then
                                                    Sw.full = os.clock() + 30;Sw.fullTx = "Pet bag is full, sell or fuse pets to steal again";
                                                  elseif Iw == "Bag is full" then
                                                    local Ww = u[25]; if Ww.bagSell and Vw(gw.v) then
                                                      ow[gw.Uid] = nil;
                                                    else
                                                      Sw.full = os.clock() + 30;
                                                    end;
                                                  end; local Ww = u[11];Ww((Iw or "Steal failed") .. " - " .. gw.Name, "warn"); if iw and os.clock() >= (Sw.pingAt or 0) then
                                                    Ww = 0; for mw = 1, 10, 1 do
                                                      mw = u[23];Ww += mw();
                                                    end; local mw, gw, Tw = 10 / math.max(Ww, 0.001), pcall(function ()
                                                      return G("Stats").Network.ServerStatsItem["Data Ping"]:GetValue();
                                                    end); local Ww = gw and Tw; if Ww then
                                                      Tw = Ww;
                                                    else
                                                      gw = u[32];Tw = gw() * 1000;
                                                    end; if Tw > 300 then
                                                      Sw.pingAt = os.clock() + 60;v("High ping: egg went back to nest", ("Your ping is %d ms. Hop to a server with lower ping."):format(Tw), "err");
                                                    elseif mw < 15 then
                                                      Sw.pingAt = os.clock() + 60;v("Low FPS: egg went back to nest", ("You run at %d FPS. Turn on Low graphics or close other apps."):format(mw), "err");
                                                    end;
                                                  end;
                                                end;
                                              end;
                                            end;
                                          end);

      D("10_steal#2", function ()
        local Ww = {}; local mw = u[20]; local gw, Tw, nw = mw.stealSec, K:State("Anti Guard Enabled", false), u[25];nw.antiGuard = Tw.Value == true;nw, mw = Tw.Value, function (Bw)
          if Tw.Value == true ~= Bw then
            Tw:Set(Bw);
          end;
        end; local Bw = gw:Toggle("Anti Guard", nw == true, mw);Tw.ls = { function (mw)
          local iw = u[25];iw.antiGuard = mw == true;mw = u[25]; if Bw.Value ~= mw.antiGuard then
            iw = u[25];Bw:Set(iw.antiGuard);
          end;iw = u[20]; if iw.hud then
            mw = u[20];mw.hud.Sync();
          end;
        end };nw = u[20];nw.agT = Tw; local mw;mw = R(gw, "Drop Eggs At Safe Zone", "dropSafe", false, function (gw)
          if gw then
            if K.busy then
              return;
            elseif not (K.ready) then
              return;
            end;
          else
            return;
          end;K:Dialog({Title = "Drop Eggs At Safe Zone", Warn = "WARNING", Body = "Eggs will be dropped in front of the safe zone. They will NOT be stolen into your base.", Cancel = "Cancel", Accept = "Turn On", no = function ()
            mw:Set(false);
          end });
        end); local function mw(gw)
          return gw > 0 and (math.random() * 2- 1) * gw or 0;
        end; local gw, Tw = {}, u[33];gw.off = Tw;gw.freeze = true;gw.hop = 0;gw.hold = 0;gw.steps = {{0}, {1.27, true }};gw.rel = 1.52;gw.busy = 2.5; local Tw, nw, Bw = false, false, {since = 0};Ww[62] = Tw;Ww[60] = function ()
          local Tw, iw, Cw, Fw = ipairs, {}, {}, u[28];vm_append(Cw, 0, "GearGiver_Slap", "Podium", Fw(- 16.415, 21.072, - 6.106)); local Fw, Ew = {}, u[28];vm_append(Fw, 0, "World", "Machines", "RiftMachine", "Rift", "Meshes/VoidPortal_Cube.003", Ew(- 26.776, 1.75, 18.665));vm_append(iw, 0, Cw, Fw); for Fw, Fw in Tw(iw) do
            Ew = workspace; for Tw = 1, #Fw- 1, 1 do
              Ew = Ew and Ew:FindFirstChild(Fw[Tw]);
            end; if Ew then
              if Ew:IsA("BasePart") then
                return Ew.CFrame:PointToWorldSpace(Fw[#Fw]);
              end;
            end;
          end;Cw = u[28]; return Cw(528.7, 70.57, - 364.11);
        end;Ww[59] = function (Tw)
          local iw = u[54]; local Cw = iw("Areas", "SeparationLine"); if Cw then
            if not (Cw:IsA("BasePart")) then
              return;
            end;
          else
            return;
          end; local Fw, Ew = Cw.CFrame, u[28]; local Vw, Vw = u[28], Ew(0, 1, 0):Cross(Cw.Size.X >= Cw.Size.Z and Fw.RightVector or Fw.LookVector) * u[28](1, 0, 1); if Vw.Magnitude <= 0.001 then
            return;
          end;Vw = Vw.Unit;iw, Ew = Fw.Position + ((Tw- Fw.Position):Dot(Vw) >= 0 and - Vw or Vw) * 8, u[28]; return Ew(iw.X, Tw.Y + 0.5, iw.Z);
        end;Ww[57] = function ()
          return gw;
        end;Ww[58] = function (gw)
          if gw.hop <= 0 then
            if gw.hold <= 0 then
              return gw.steps, gw.rel;
            end;
          end; local Tw, iw, Cw = {}, 0, 0; for Fw, Ew in ipairs(gw.steps) do
            iw, Cw = math.max(iw + math.max(Ew[1]- Cw, 0) + mw(Ew[2] and gw.hold or gw.hop), 0), Ew[1];Tw[Fw] = {iw, Ew[2]};
          end; return Tw, iw + math.max(gw.rel- Cw, 0);
        end; local mw;Ww[63] = mw; local mw = u[20];mw.place = function (...)
          local mw = Ww[63]; return mw(...);
        end;Ww[63] = function (mw, gw, Tw, iw)
          pcall(mw.PivotTo, mw, u[27](Tw)); if (gw.Position- Tw).Magnitude > 3 then
            pcall(function ()
              local Cw = u[27];gw.CFrame = Cw(Tw);
            end);
          end; if not (iw) then
            return;
          end; local gw, Tw = ipairs, table.pack(mw:GetDescendants()); for mw, mw in gw(vm_unpack(Tw)) do
            if mw:IsA("BasePart") then
              pcall(function ()
                local gw, Tw = u[33], u[33];mw.AssemblyLinearVelocity = gw;mw.AssemblyAngularVelocity = Tw;
              end);
            end;
          end;
        end;Ww[65] = function ()
          local mw = u[15]; local gw = mw(); for mw, mw in ipairs(gw and workspace:GetChildren() or {}) do
            if mw:IsA("Model") and mw:FindFirstChild("Hitbox") then
              for Tw, Tw in ipairs(mw:GetDescendants()) do
                if Tw:IsA("JointInstance") or Tw:IsA("WeldConstraint") or Tw:IsA("RigidConstraint") then
                  if Tw.Part0 == gw then
                    return mw;
                  elseif Tw.Part1 == gw then
                    return mw;
                  end;
                end;
              end;
            end;
          end;
        end; local function mw()
          local gw = Bw.dis; if not gw then
            return;
          end;Bw.dis = nil; local Tw, Tw = u[61], u[61];pcall(u[61].UnbindFromRenderStep, u[61], "SphinxAG");gw.beat:Disconnect();pcall(function ()
            gw.cam.CameraType = gw.type == Enum.CameraType.Scriptable and Enum.CameraType.Custom or gw.type;
          end); local gw = u[20];gw.camScr = false;gw = u[20];gw.camHome();
        end;Ww[64] = function ()
          local gw = workspace.CurrentCamera; if not gw or Bw.dis then
            return;
          end; local Tw = {cam = gw};Tw.type = gw.CameraType;Tw.cf = gw.CFrame; local iw = u[20];Bw.dis = Tw;iw.camScr = true; local function Cw()
            pcall(function ()
              gw.CameraType = Enum.CameraType.Scriptable;gw.CFrame = Tw.cf;
            end);
          end;Cw(); local gw, gw = u[61], u[61];pcall(u[61].BindToRenderStep, u[61], "SphinxAG", Enum.RenderPriority.Last.Value + 1, Cw);iw = u[61];Tw.beat = iw.Heartbeat:Connect(Cw);
        end;Ww[55] = function ()
          mw(); local mw = u[8]; local gw = mw(); if gw and gw.PlatformStand then
            pcall(function ()
              gw.PlatformStand = false;
            end);
          end;mw = u[20];mw.agBusy = false;
        end; local mw, gw = q:Hf(17, 18, {[1] = u, [15] = u, [8] = u, [20] = u, [55] = Ww, [56] = u, [57] = Ww, [58] = Ww, [59] = Ww, [60] = Ww, [61] = u, [33] = u, [62] = Ww, [63] = Ww, [64] = Ww, [54] = u, [65] = Ww}, H, y, nil), u[20];gw.agKick = function ()
          local gw = u[20]; if gw.agBusy then
            return;
          elseif not u[56] then
            return;
          end; local gw, Tw = u[20], u[20];gw.agBusy, Bw.since, Tw.agAt = true, os.clock(), os.clock();task.spawn(function ()
            if not (pcall(mw, os.clock())) then
              local mw = Ww[55];mw();
            end;
          end);
        end; local mw, gw, Tw = false, false, false; local function iw()
          local Cw = u[25]; local Fw, Ew = Cw.antiGuard; if Fw then
            Ew = Fw;
          else
            Cw = u[20];Ew = Cw.agForce and u[4] == Sw;
          end;Cw = nil; if Ew then
            Fw = u[20]; local Vw, Jw = Fw.tpNow; if Vw then
              local ow = u[25];Jw = ow.steal;
            else
              Jw = Vw;
            end;Vw = nil; if Jw then
              local ow = u[20];Vw = ow.tpCodium();
            else
              Vw = Jw;
            end;Cw = not Vw;
          else
            Cw = Ew;
          end;Fw = nil; if Cw then
            Ew = u[20];Fw = not Ew.agBusy;
          else
            Fw = Cw;
          end;Cw = nil; if Fw then
            Ew = u[20];Cw = not Ew.rag;
          else
            Cw = Fw;
          end;Fw = nil; if Cw then
            local Vw, Jw = u[4]; if Vw then
              Ew = u[4].name ~= "Steal"; if Ew then
                Jw = Ew;
              else
                local Ew = u[20]; local ow = Ew.cmode(true) ~= "Tween"; if ow then
                  Ew = u[20];Jw = Ew.cmode(true) ~= "Teleport";
                else
                  Jw = ow;
                end;
              end;
            else
              Jw = Vw;
            end;Fw = not Jw;
          else
            Fw = Cw;
          end; return Fw;
        end; local function Cw()
          local Fw = Tw;Tw = mw or gw; if Tw then
            if not (Fw) then
              if iw() then
                local Fw = u[20];Fw.agKick();
              end;
            end;
          end;
        end; local Fw, Fw = u[1], tostring(u[1].UserId); local function Ew()
          local Vw, Jw = Bw.area; if Vw then
            local ow = u[54];Jw = ow("Areas", "GuardAreas", Bw.area);
          else
            Jw = Vw;
          end;Vw = Jw and (Jw:FindFirstChild("Guard")); return Vw and Vw:GetAttribute("GuardState") ~= "Sleeping" and (Vw:GetAttribute("TargetPlayer") == Fw or Vw:GetAttribute("WakeTargetPlayer") == Fw);
        end;task.spawn(function ()
          local Fw = u[34]; local Vw = Fw.Egg; if Vw then
            if not (Vw.CarryChanged) then
              return;
            end;
          else
            return;
          end;L(Vw.CarryChanged, function (Fw)
            mw = type(Fw) == "table" and Fw.IsCarrying == true and Fw.GuardDisabled ~= true;Bw.area = mw and type(Fw.AreaId) == "string" and Fw.AreaId or nil;Bw.dirty = true;Fw = Ww[62]; if Fw then
              Bw.dirty = nil;Cw();
            end;
          end);
        end); local mw, Fw = 0, u[61];L(Fw.Heartbeat, function (Fw)
          local Vw = u[20]; if Vw.agBusy then
            local Jw, ow, ow, ow = os.clock()- Bw.since, Ww[57], Ww[57], math.max(Ww[57]().busy, Ww[57]().rel + 1); if Jw > ow then
              local Jw = Ww[55];Jw();
            end;
          end; if Bw.dirty then
            Bw.dirty = nil;Cw();
          end; if nw then
            if Tw then
              if os.clock()- (Bw.kAt or 0) > 0.3 then
                if iw() then
                  if Ew() then
                    Bw.kAt = os.clock();Vw = u[20];Vw.agKick();
                  end;
                end;
              end;
            end;
          end;mw += Fw;Vw = u[25]; if Vw.antiGuard then
            if mw < 0.03 then
              return;
            end;
          else
            Fw = u[20]; if Fw.agForce then
              if u[4] == Sw then
                if mw < 0.03 then
                  return;
                end;
              else
                return;
              end;
            else
              return;
            end;
          end;mw = 0;Fw = Ww[65];Vw = Fw() ~= nil; if Vw ~= gw then
            gw = Vw;Cw();
          end;
        end);table.insert(u[20].cleanup, Ww[55]);
      end);
      s = {Golden = Color3.fromRGB(255, 206, 84), Silver = Color3.fromRGB(205, 216, 236), Rainbow = Color3.fromRGB(255, 120, 220), Scrambled = Color3.fromRGB(186, 120, 255), Boss = Color3.fromRGB(255, 104, 104), Enchanted = Color3.fromRGB(104, 236, 255), Sakura = Color3.fromRGB(255, 166, 214), GreatBloom = Color3.fromRGB(176, 255, 166), Monstrous = Color3.fromRGB(150, 255, 110), Nitro = Color3.fromRGB(255, 150, 64), Spectral = Color3.fromRGB(110, 235, 220), Alien = Color3.fromRGB(181, 255, 165), Musical = Color3.fromRGB(255, 130, 210), DarkMatter = Color3.fromRGB(150, 110, 255)};

      D("12_hud#1", function ()
        local s = G("TweenService"); local Ww = Color3.fromRGB; local mw = UDim2.fromScale; local gw = UDim2.fromOffset; local Tw = Vector2.new; local nw = W.q; local Bw = TweenInfo.new; local iw = Enum.EasingStyle; local Cw = Enum.EasingDirection; local Fw, Ew, Vw = gethui and gethui() or G("CoreGui"), {"Best Rarity", "Biggest Weight", "Best Mutation", "Highest Value", "Lowest Value"}, {};Vw[Ew[1]] = "Rarity";Vw[Ew[2]] = "Weight";Vw[Ew[3]] = "Mutation";Vw[Ew[4]] = "Value";Vw[Ew[5]] = "Lowest";Vw.Index = "Index"; local Jw = K.ByPath["Farm > Auto Steal > Steal Priority"]; local ow, Pw = Jw and Jw.Value or Ew[4], false; if Jw then
          table.insert(Jw.ls, function (Mw)
            ow = Mw;
          end);
        end; local function Mw()
          return S:GenerateGUID(false):gsub("-", ""):sub(1, 14);
        end; local function Xw(pw, ww)
          return pw and (pw:FindFirstChild(ww));
        end; local function pw(ww)
          return ww:FindFirstChildOfClass("UIGradient");
        end; local function ww(ew)
          return (ew and ew.Value) == true;
        end; local function ew()
          local vw, bw, Uw, Iw = {}, {}, 0, u[20]; for rw, rw in ipairs(Iw.pick) do
            if not (bw[rw]) then
              bw[rw] = true;vw[#vw + 1] = rw;
            end;
          end;Iw = u[25]; if Iw.steal then
            local Iw, rw = u[20], u[20]; for cw, zw in ipairs(Iw.stealSort(rw.allEggs())) do
              if zw.tg then
                if bw[zw.Uid] then
                else
                  if Uw < 8 then
                    cw = Uw + 1;bw[zw.Uid] = true;vw[#vw + 1] = zw.Uid;Uw = cw;
                  else
                  end;
                end;
              else
              end;
            end;
          end;Uw = u[20]; return vw, Uw.curUid;
        end; local function vw()
          local bw = u[20];bw.rank.Steal = 0;bw = u[20]; if bw.order then
            local bw = u[20];bw.order();
          end;
        end; local function bw(Uw)
          local Iw, Iw = u[20], table.find(u[20].pick, Uw); if Iw then
            table.remove(u[20].pick, Iw);
          end;
        end; local function Uw(Iw)
          bw(Iw);table.insert(u[20].pick, 1, Iw); local rw = u[20];rw.skip[Iw] = nil;vw();rw = u[20];rw.retarget();
        end; local function Iw(rw)
          bw(rw); local bw = u[20];bw.stopSteal(rw);
        end; local function bw()
          local rw = u[25]; if not (rw.steal) then
            local rw = u[20]; if rw.autoSteal then
              local rw = u[20];rw.autoSteal:Set(true);
            end;
          end;
        end; local function rw(cw, zw)
          local Yw = ew(); local tw = table.find(Yw, cw);cw = tw and tw + zw; if cw then
            if not (Yw[cw]) then
              return;
            end;
          else
            return;
          end;Yw[tw], Yw[cw] = Yw[cw], Yw[tw]; local zw, sw = math.max(tw, cw), #Yw; for tw = 1, sw, 1 do
            cw = nil;cw, zw = u[20], if table.find(u[20].pick, Yw[tw]) then math.max(zw, tw) else zw;
          end;table.clear(u[20].pick);table.move(Yw, 1, zw, 1, u[20].pick);vw();
        end; local function cw()
          pcall(function ()
            local zw = Xw(G("SoundService"), "Gameplay"); local Yw = T("Sound", {SoundId = "rbxassetid://100671636189844", Volume = 3.4, PlaybackSpeed = 0.93 + math.random() * 0.13, SoundGroup = zw and zw:IsA("SoundGroup") and zw or nil, Parent = Fw});Yw:Play();G("Debris"):AddItem(Yw, 3);
          end);
        end; local zw = Bw(0.3, iw.Back, Cw.Out); local Yw = Bw(0.24, iw.Quad, Cw.In); local tw = Bw(0.22, iw.Quad, Cw.In); local sw = Bw(0.16, iw.Quad, Cw.Out); local function kw(Kw, lw, dw)
          local Zw = s:Create(Kw, lw, dw);Zw:Play(); return Zw;
        end; local function s(...)
          local Kw, lw = {...}, {}; for dw = 1, #Kw, 2 do
            lw[#lw + 1] = ColorSequenceKeypoint.new(Kw[dw], Kw[dw + 1]);
          end; return ColorSequence.new(lw);
        end; local function Kw(lw, dw, Zw, Ow, Rw)
          return {Color = ColorSequence.new(lw, dw), Rotation = Zw, Stroke = Ow, Light = Rw};
        end; local lw = {};lw.Hud = Kw(Ww(0, 118, 255), Ww(72, 204, 255), - 90, Ww(0, 28, 76), Ww(172, 226, 255));lw.Steal = Kw(Ww(60, 255, 0), Ww(136, 255, 0), - 90, Ww(11, 72, 0), Ww(190, 255, 180));lw.Queued = Kw(Ww(118, 118, 132), Ww(172, 172, 186), - 90, Ww(28, 28, 34), Ww(214, 214, 226));lw.Pri = Kw(Ww(255, 247, 0), Ww(255, 136, 0), 90, Ww(0, 0, 0), Ww(132, 112, 0));lw.Cancel = Kw(Ww(214, 17, 17), Ww(253, 20, 20), - 90, Ww(72, 0, 0), Ww(255, 103, 103));lw.Sphinx = {Color = s(0, Ww(132, 74, 255), 0.34, Ww(178, 74, 255), 0.6, Ww(255, 104, 206), 0.78, Ww(255, 168, 232), 1, Ww(146, 66, 255)), Rotation = - 115, Stroke = Ww(44, 10, 80), Light = Ww(226, 178, 255)}; local dw, Zw = s(0, Ww(255, 255, 255), 0.2, Ww(206, 212, 224), 0.42, Ww(74, 80, 94), 0.58, Ww(42, 46, 56), 0.78, Ww(158, 166, 182), 1, Ww(250, 252, 255)), {"", "K", "M", "B", "T", "Qa", "Qi", "Sx"}; local Ow, Rw, aw = "  " .. utf8.char(183) .. "  ", {}; local function Nw(_w)
          if Rw[_w] then
            return Rw[_w];
          end; local qn = M(_w);qn = type(qn) == "table" and qn or {}; local Hn = type(qn.Rarity) == "table" and qn.Rarity or nil; local yn = Hn and Hn.RarityGradient; if Hn then
            if typeof(yn) ~= "Instance" then
              if aw == nil then
                aw = Xw(Xw(Xw(h, "Assets"), "UI"), "RarityGradients") or false;
              end; local Wn = Xw(aw, tostring(Hn._id or Hn.DisplayName or ""));yn = (Xw(Wn, "RarityGradient"));
            else
            end;
          else
          end; local aw, Wn = ColorSequence.new(Hn and typeof(Hn.Color) == "Color3" and Hn.Color or Ww(255, 255, 255)), 90; if Hn and tostring(Hn.DisplayName or Hn._id or ""):upper() == "SECRET" then
            aw = dw;
          else
            if typeof(yn) == "Instance" then
              if yn:IsA("UIGradient") then
                local dw, un = yn.Color, yn.Rotation;aw, Wn = dw, un;
              else
              end;
            else
            end;
          end; local dw = qn.Icon;dw = if tonumber(dw) then "rbxassetid://" .. tostring(dw) else dw; local yn = {Name = tostring(qn.DisplayName or _w), Icon = dw and tostring(dw) or "", RarityNumber = Hn and tonumber(Hn.RarityNumber or Hn.Rank) or 0, GradientColor = aw, GradientRotation = Wn, EarningRate = tonumber(qn.EarningRate) or 0}; if yn.Icon ~= "" then
            Rw[_w] = yn;
          end; return yn;
        end; local function dw(Rw, aw)
          local _w, qn = tonumber(Rw.AssetScale) or 1, type(Rw.Mutations) == "table" and Rw.Mutations or {};qn = if #qn == 0 then if type(Rw.BaseMutation) == "string" then
            if Rw.BaseMutation ~= "" then
              {Rw.BaseMutation}
            else
              qn
            else
              qn
            else
              qn; local Hn, yn = pcall, u[34]; local Wn, un = yn.Mut; if Wn then
                Rw = u[34];un = Rw.Mut.EarningsFor;
              else
                un = Wn;
              end;yn, Wn = Hn(un, qn); return aw.EarningRate * (_w > 5 and (_w / 5) ^ 1.2 * 19.637875755794113 or _w ^ 1.85) * (yn and type(Wn) == "number" and Wn or 1);
            end; local function Rw(aw)
              local _w = 1; while aw >= 1000 and _w < #Zw do
                aw, _w = aw / 1000, _w + 1;
              end; return "$" .. (_w == 1 and tostring(math.floor(aw)) or ("%.1f"):format(math.floor(aw * 10) / 10)):gsub("%.0$", "") .. Zw[_w] .. "/s";
            end; local function Zw(aw, _w)
              if aw then
                if aw.Text ~= _w then
                  aw.Text = _w;
                end;
              end;
            end; local function aw(_w, qn)
              if _w.Visible ~= qn then
                _w.Visible = qn;
              end;
            end; local _w, qn, Hn, yn, Wn, un, An, Gn, fn, hn, xn, Dn, jn, Sn, Qn, mn, Ln, gn, Tn, nn, Bn, Cn, Fn = false, 0, false, false, false, 0, {}, {}, {}; local En, Vn, Jn, on, Pn, Mn = K:State("Steal Panel Open", true), false, false, false; local function Xn(pn, wn)
              An[#An + 1] = pn:Connect(wn);
            end; local function pn()
              local wn = u[1]; local en = wn:FindFirstChildOfClass("PlayerGui"); local vn, bn = Xw(en, "HUD"), Xw(en, "ActivePets");wn = Xw(vn, "GameHUD"); local Un = Xw(wn, "RightButtons"); local In, rn = Xw(Un, "EggsButton"), Xw(Un, "PetsButton"); if In then
                if rn then
                  if Xw(bn, "Frame") then
                    return {Hud = vn, GameHud = wn, Column = Un, Eggs = In, Pets = rn, ActivePets = bn, GrowingEggs = Xw(en, "GrowingEggs")};
                  end;
                end;
              end;
            end; local function wn(en)
              local vn, bn = pcall(en.Clone, en); if vn then
                if not (bn) then
                  return nil;
                end;
              else
                return nil;
              end; for en, en in ipairs(bn:GetDescendants()) do
                if en:IsA("LuaSourceContainer") then
                  en:Destroy();
                end;
              end; return bn;
            end; local function en(vn)
              vn.Name = Mw(); for bn, bn in ipairs(vn:GetDescendants()) do
                bn.Name = Mw();
              end;
            end; local Mw, vn, bn = 2.3120369911193848, setmetatable, {__mode = "k"}; local Un = vn({}, bn); local vn, bn; local function In(rn, cn, zn)
              local Yn, tn = 0, 86.24; if zn then
                Yn, tn = Qn and Qn.AbsoluteSize.X or 0, 556;
              else
                Yn = if Dn then Dn.Button.Size.X.Offset else
                  Yn;
                end; if Yn > 0 then
                  if rn.Parent then
                    rn.Thickness = cn * (Mw * Yn / tn);
                  end;
                end;
              end; local function rn()
                for cn, zn in pairs(Un) do
                  In(cn, zn[1], zn[2]);
                end;
              end; local function cn(zn, Yn)
                local tn = Yn and vn or bn;tn = if tn <= 0 then Mw else tn; for sn, kn in ipairs(zn:GetDescendants()) do
                  if kn:IsA("UIStroke") then
                    if kn.StrokeSizingMode ~= Enum.StrokeSizingMode.ScaledSize then
                      sn = kn.Thickness / tn;Un[kn] = {sn, Yn};In(kn, sn, Yn);
                    end;
                  end;
                end;
              end; local function Un(In)
                return {Button = In, Gradient = pw(In), Stroke = Xw(In, "UIStroke"), Light = Xw(In, "UIStrokeClr"), Label = Xw(In, "Label") or Xw(In, "TextLabel"), Scale = Xw(In, "BtnScale")};
              end; local function In(zn, Yn)
                if zn.Style == Yn then
                  return;
                end;zn.Style = Yn; if zn.Gradient then
                  zn.Gradient.Color, zn.Gradient.Rotation = Yn.Color, Yn.Rotation;
                end; if zn.Stroke then
                  zn.Stroke.Color = Yn.Stroke;
                end; if zn.Light then
                  zn.Light.Color = Yn.Light;
                end;
              end; local function zn(Yn)
                local tn = Yn.Button; local sn = Yn.Scale or T("UIScale", {Parent = tn}); local function Yn(kn)
                  return function ()
                    kw(sn, sw, {Scale = kn});
                  end;
                end;tn.MouseEnter:Connect((Yn(1.08)));tn.MouseLeave:Connect((Yn(1)));tn.MouseButton1Down:Connect((Yn(0.94)));tn.MouseButton1Up:Connect((Yn(1.08)));
              end; local sw = {}; local function Yn(tn)
                for sn, sn in ipairs(sw) do
                  pcall(sn.Cancel, sn);
                end;table.clear(sw); if not (tn) then
                  return;
                end; local function sn(kn, Kn, ln)
                  sw[#sw + 1] = kw(kn, Bw(Kn, iw.Sine, Cw.InOut, - 1, true), ln);
                end; local Bw = tn.Gradient; if Bw then
                  Bw.Offset = Tw(- 0.3, 0);sn(Bw, 2.4, {Offset = Tw(0.3, 0)});sn(Bw, 6, {Rotation = - 65});
                end; if tn.Light then
                  sn(tn.Light, 1.6, {Color = Ww(255, 245, 255)});
                end;
              end; local function Bw(iw, Cw)
                return iw and type(Cw) == "table" and type(Cw.Records) == "table" and Cw.Records;
              end; local function iw()
                local Cw = u[34]; local sw, tn = Cw.Egg; local sn, kn = false; if sw then
                  task.spawn(function ()
                    tn = Bw(pcall(sw.ReadFieldEggs));
                  end);Cw = setthreadidentity or set_thread_identity; if Cw then
                    pcall(Cw, 8);
                  end;
                end; if tn and next(tn) ~= nil then
                  return tn;
                end;task.spawn(function ()
                  local sw = u[9];kn, sn = Bw(sw("RF/EggWorld/AskFieldEggSnapshot")), true;
                end);Cw = os.clock(); while true do
                  local Bw = not sn and os.clock()- Cw < 4; if not Bw then
                    break;
                  end;Bw = u[23];Bw();
                end; return kn;
              end; local function Bw(Cw)
                local sw, tn = Xw(Xw(Cw, "Frame"), "Close"), 0; if sw then
                  if getconnections then
                    local sn, kn = pcall(getconnections, sw.Activated); local sw = tn; for tn, tn in ipairs(sn and type(kn) == "table" and kn or {}) do
                      sw = if pcall(function ()
                        tn:Fire();
                      end) then sw + 1 else sw;
                    end; if sw == 0 then
                      Cw.Enabled = false;
                    end;
                  else
                    Cw.Enabled = false;
                  end;
                else
                  Cw.Enabled = false;
                end;
              end; local function Cw()
                local sw, tn, sn = ipairs, {}, hn.ActivePets;vm_append(tn, 0, sn, hn.GrowingEggs);sn = false; for kn, kn in sw(tn) do
                  if kn.Enabled then
                    Bw(kn);sn = true;
                  else
                  end;
                end; return sn;
              end; local function Bw(sw, tn)
                local sn = hn.Column; if not (sn.Parent) then
                  return;
                end; if Cn then
                  Cn:Cancel();Cn = nil;
                end; local kn = sn.Position; local Kn = UDim2.new(kn.X.Scale, sw and math.ceil(sn.AbsoluteSize.X * 1.03) or 0, kn.Y.Scale, kn.Y.Offset); if tn then
                  sn.Position = Kn; return;
                end;Cn = kw(sn, sw and tw or zw, {Position = Kn});
              end; local tw = 0.849; local function sw(Cn, tn, sn, kn)
                local Kn = tn ~= nil;Cn.Rank = tn;aw(Cn.Steal.Button, not Kn);aw(Cn.Up.Button, Kn);aw(Cn.Down.Button, Kn);aw(Cn.Cancel.Button, Kn);aw(Cn.Badge, Kn);In(Cn.Star, tn == 1 and lw.Pri or lw.Queued); if Kn then
                  In(Cn.Up, tn > 1 and lw.Hud or lw.Queued);In(Cn.Down, tn < kn and lw.Hud or lw.Queued);Zw(Cn.Badge, "#" .. tn); local tn = sn and lw.Steal or lw.Pri; if Cn.BadgeStyle ~= tn then
                    Cn.BadgeStyle, Cn.BadgeG.Color, Cn.BadgeG.Rotation = tn, tn.Color, 90;
                  end;
                end;
              end; local function Cn(tn, sn, kn, Kn)
                if tn.v ~= sn then
                  tn.v = sn;In(tn, kn);Zw(tn.Label, Kn);
                end;
              end; local function tn()
                local sn = Fn; if not (sn) then
                  return;
                end; local kn = u[20]; local Kn, ln = ww(kn.autoSteal), u[20];kn = ww(ln.agT);Cn(sn.Toggle, Kn, Kn and lw.Steal or lw.Cancel, Kn and "Auto Steal: ON" or "Auto Steal: OFF");Cn(sn.Guard, kn, kn and lw.Steal or lw.Cancel, kn and "Anti Guard: ON" or "Anti Guard: OFF");kn = Pw and "Index" or ow; if gn then
                  if sn.Sort ~= kn then
                    sn.Sort = kn;Zw(gn.Label, "Sort: " .. (Vw[kn] or tostring(kn)));
                  end;
                end;
              end; local ww, Cn, sn = {}, {}, {}; local function kn()
                if not (Tn) then
                  return;
                end;tn(); local Kn, ln, dn = {}, {};task.spawn(function ()
                  local Zn, On, Rn = pcall(ew); if Zn then
                    ln, dn = On, Rn;
                  end;
                end); local ew, Zn = Pw; if ew then
                  local On = u[20];Zn = On.indexNeeds();
                else
                  Zn = ew;
                end; for On, On in pairs(fn) do
                  Kn[#Kn + 1] = On;
                end; local On, Rn, an = {}, {}, {}; local function Nn(_n)
                  if not (Rn[_n]) then
                    Rn[_n] = true;On[#On + 1] = _n;
                  end;
                end; if dn then
                  Nn(dn);
                end;ew = ln; for ln, ln in ipairs(ew) do
                  Nn(ln);
                end; for ln, Rn in ipairs(On) do
                  an[Rn] = ln;
                end;sn = On; local ln, Rn = #On, ow;table.sort(Kn, function (On, _n)
                  if Zn then
                    if Zn[On.Category] == true ~= (Zn[_n.Category] == true) then
                      return Zn[On.Category] == true;
                    end;
                  end; local Zn, qd = an[On.Uid], an[_n.Uid]; if Zn ~= nil ~= (qd ~= nil) then
                    return Zn ~= nil;
                  end; if Zn then
                    return Zn < qd;
                  end;qd, Zn = On.Style.RarityNumber, _n.Style.RarityNumber; if Rn == Ew[1] then
                    if qd ~= Zn then
                      return qd > Zn;
                    end;
                  end; if Rn == Ew[2] then
                    if On.Weight ~= _n.Weight then
                      return On.Weight > _n.Weight;
                    end;
                  end; if Rn == Ew[5] then
                    if On.Value ~= _n.Value then
                      return On.Value < _n.Value;
                    end;
                  end; if On.Value ~= _n.Value then
                    return On.Value > _n.Value;
                  end; return On.Uid < _n.Uid;
                end); local Zn, On, Rn = os.clock(), {}, {}; for _n, qd in ipairs(Kn) do
                  Nn = ww;ew = Nn[qd.Uid]; if ew and ew > Zn and Cn[qd.Uid] then
                    Rn[#Rn + 1] = qd;
                  else
                    _n = ww;_n[qd.Uid] = nil;On[#On + 1] = qd;
                  end;
                end;table.sort(Rn, function (ew, Kn)
                  return Cn[ew.Uid] < Cn[Kn.Uid];
                end); for ew, ew in ipairs(Rn) do
                  table.insert(On, math.clamp(Cn[ew.Uid], 1, #On + 1), ew);
                end;table.clear(Cn); for ew, Kn in ipairs(On) do
                  Cn[Kn.Uid] = ew;Zn = Gn[Kn.Uid]; if Zn then
                    if Zn.Frame.LayoutOrder ~= ew then
                      Zn.Frame.LayoutOrder = ew;
                    end;sw(Zn, an[Kn.Uid], Kn.Uid == dn, ln);
                  end;
                end;
              end; local function ew()
                if not (Tn) then
                  return;
                end; local sw = math.max(1, math.floor(Tn.AbsoluteSize.X / 4.426229508196721 + 0.5)); if sw == un then
                  return;
                end;un = sw; for Cn, Cn in pairs(Gn) do
                  Cn.Frame.Size = UDim2.new(1, 0, 0, sw);
                end;
              end; local function sw(Cn, Kn)
                local ln, dn = Cn.Button, function ()
                  Kn();nw(kn);
                end;ln.Activated:Connect(dn);
              end; local function Cn(Kn)
                local ln = nn:Clone(); local dn = ln.Spacer; local Zn = dn.TextLabel; local function On(Rn)
                  local an = Un(dn[Rn]);zn(an); return an;
                end; local Rn = {Frame = ln};Rn.Icon = Xw(dn, "Icon");Rn.Label = Zn;Rn.ValueLabel = dn.Value;Rn.DetailLabel = dn.Detail;Rn.Badge = dn.Rank;Rn.BadgeG = pw(dn.Rank);Rn.Gradient = pw(Zn) or T("UIGradient", {Parent = Zn});Rn.Steal = On("Unequip");Rn.Cancel = On("Cancel");Rn.Star = On("Star");Rn.Up = On("Up");Rn.Down = On("Down"); local function dn(Zn)
                  local function On()
                    local an = table.find(sn, Kn); local Nn; if an then
                      local _n = sn;Nn = _n[an + Zn];
                    else
                      Nn = an;
                    end; if Nn ~= nil then
                      rw(Kn, Zn);
                    elseif fn[Kn] then
                      rw(Kn, Zn);
                    end;
                  end; return On;
                end;sw(Rn.Up, (dn(- 1)));sw(Rn.Down, (dn(1)));sw(Rn.Steal, function ()
                  if Rn.Rank == nil then
                    local rw = u[20];rw.skip[Kn] = nil;rw = u[20]; if not (table.find(rw.pick, Kn)) then
                      table.insert(u[20].pick, Kn);
                    end;vw();bw();
                  end;
                end);sw(Rn.Cancel, function ()
                  local vw = ww;vw[Kn] = os.clock() + 4;Iw(Kn);
                end);sw(Rn.Star, function ()
                  Uw(Kn);bw();
                end);cn(ln, true);en(ln);ln.Size = UDim2.new(1, 0, 0, math.max(un, 1));ln.Visible = true;ln.Parent = Tn; return Rn;
              end; local function vw(bw, Uw)
                if Wn then
                  if not (Tn) then
                    return;
                  end;
                else
                  return;
                end; local Iw, rw = Gn[bw] or Cn(bw), Uw.Style;Gn[bw] = Iw; if Iw.Icon then
                  if Iw.Icon.Image ~= rw.Icon then
                    Iw.Icon.Image = rw.Icon;
                  end;
                end; if Iw.Category ~= Uw.Category then
                  Iw.Category = Uw.Category;Iw.Gradient.Color, Iw.Gradient.Rotation = rw.GradientColor, rw.GradientRotation;
                end;Zw(Iw.Label, rw.Name);Zw(Iw.ValueLabel, Rw(Uw.Value));Zw(Iw.DetailLabel, Uw.Detail);
              end; local function bw(Uw)
                local Iw = (Uw >= 1000 and "%.0f" or "%.2f"):format(Uw); local Uw, rw = Iw:match("^(%-?%d+)(%.%d+)$"); local sw, Rw = 1, Uw or Iw; while sw > 0 do
                  Rw, sw = Rw:gsub("^(%-?%d+)(%d%d%d)", "%1,%2");
                end; return Rw .. (rw or "") .. " Kg";
              end; local function Uw(Iw, rw)
                local sw, Rw, Rw = ("x%.2f"):format(rw), u[22], tonumber((u[22]("Rec", "WeightKgForScale", Iw, rw))); return Rw and sw .. Ow .. bw(Rw) or sw, Rw or 0;
              end; local function bw(Iw)
                local rw = iw(); if rw then
                  if Iw == qn then
                    if not (_w) then
                      return;
                    end;
                  else
                    return;
                  end;
                else
                  return;
                end; local iw, sw, Ow, Rw, Cn = {}, os.clock, pairs, - 1; local sn = sw(); for Kn, Kn in Ow(rw) do
                  local rw, Ow, ln = Kn.Uid, Kn.State, Kn.AssetCategory; if type(rw) == "string" and (Ow == "Slot" or Ow == "Dropped" or Ow == "Carried" or Ow == "GuardCarried") then
                    if type(ln) == "string" then
                      iw[rw] = true; local dn, Zn, On = Nw(ln), fn[rw], tonumber(Kn.AssetScale) or 1; if Zn then
                      else
                        Zn = {Uid = rw};fn[rw] = Zn;
                      end; if Zn.Detail == nil or Zn.Scale ~= On or Zn.Category ~= ln then
                        Zn.Scale = On;Zn.Detail, Zn.Weight = Uw(ln, On);
                      end;Zn.Category, Zn.Style, Zn.Value = ln, dn, dw(Kn, dn); if Ow ~= "Carried" then
                        if dn.Icon ~= "" then
                          if Zn.Value > Rw then
                            sw = Zn.Value;Rw, Cn = sw, Zn;
                          else
                          end;
                        else
                        end;
                      else
                      end;vw(rw, Zn);
                    else
                    end;
                  else
                  end; if os.clock()- sn > 0.006 then
                    Kn = u[23];Kn();sn = os.clock(); if Iw ~= qn then
                      return;
                    elseif not (_w) then
                      return;
                    end;
                  else
                  end;
                end; for vw in pairs(fn) do
                  if not (iw[vw]) then
                    fn[vw] = nil; if Gn[vw] then
                      Gn[vw].Frame:Destroy();Gn[vw] = nil;
                    end;
                  end;
                end; if jn then
                  if Cn then
                    if jn.Image ~= Cn.Style.Icon then
                      Iw = jn;Iw.Image = Cn.Style.Icon;
                    end;
                  end;
                end;kn();
              end; local iw = 0; local function vw(Uw)
                if Jn then
                  if os.clock()- iw < 10 then
                    on = true; return;
                  end;
                end; local Iw;Iw, Jn = os.clock(), true;iw = Iw;Iw = iw;pcall(bw, Uw); if iw == Iw then
                  Jn = false;
                end; if on then
                  on = false;Mn();
                end;
              end;Mn = function ()
                if Vn then
                  return;
                elseif not (_w) then
                  return;
                end;Vn = true; local iw = qn;task.delay(Wn and 0.08 or 1, function ()
                  Vn = false; if _w then
                    if iw == qn then
                      task.spawn(pcall, vw, iw);
                    end;
                  end;
                end);
              end; local function iw()
                local bw, Uw, Iw, rw, sw = UDim2.new, mn.X.Scale, math.ceil(Qn.AbsoluteSize.X * 1.392), mn.Y.Scale, mn.Y.Offset; return bw(Uw, Iw, rw, sw);
              end; local function bw(Uw)
                if Wn then
                  return;
                elseif not (Qn) then
                  return;
                end;Wn = true; if m.SphinxFinderPanelClose then
                  pcall(m.SphinxFinderPanelClose, true);
                end; if Uw then
                  En:Set(true);
                end; if Cw() then
                  Uw = u[23];Uw(); if Wn then
                    if not (Qn) then
                      return;
                    end;
                  else
                    return;
                  end;
                end;Bw(true);Sn.Enabled = true; if Bn then
                  Bn:Cancel();
                end;Uw = Qn;Uw.Position = iw();Bn = kw(Qn, zw, {Position = mn});rn();ew();task.spawn(pcall, vw, qn);
              end; local function Cw(Uw, Iw, rw)
                if Wn then
                  if not (Qn) then
                    return;
                  end;
                else
                  return;
                end;Wn = false; if Iw then
                  En:Set(false);
                end; if Bn then
                  Bn:Cancel();
                end; if rw then
                  Sn.Enabled = false; return;
                end; local Iw = kw(Qn, Yw, {Position = iw()});Bn = Iw;Iw.Completed:Connect(function (iw)
                  if iw == Enum.PlaybackState.Completed then
                    if Bn == Iw then
                      if not (Wn) then
                        if Sn then
                          local iw, Iw;iw, Iw, Sn.Enabled = Qn, mn, false;iw.Position = Iw;
                        end;
                      end;
                    end;
                  end;
                end); if Uw then
                  Bw(false);
                end;
              end; function m.SphinxStealPanelClose(iw)
                Cw(false, false, iw);
              end; function m.SphinxStealPanelFrame()
                local iw, Uw = Qn, Ln; return iw, Uw;
              end; local function iw(Uw)
                local Iw = T("ScreenGui", {Archivable = false, ResetOnSpawn = false, IgnoreGuiInset = Uw.IgnoreGuiInset, ZIndexBehavior = Uw.ZIndexBehavior, DisplayOrder = Uw.DisplayOrder});pcall(function ()
                  Iw.ScreenInsets = Uw.ScreenInsets;
                end); return Iw;
              end; local function Uw()
                if xn then
                  if xn.Parent then
                    return true;
                  end;
                end; local Iw = wn(hn.Pets); if not (Iw) then
                  return false;
                end; local rw = {"Notification", "ReadyNotification", "NightImage", "NightText", "ConsoleButton", "Badge"}; for zw, Yw in ipairs(rw) do
                  zw = Xw(Iw, Yw); if zw then
                    zw:Destroy();
                  end;
                end; local rw, zw = Un(Iw), Xw(Iw, "ImageLabel");Dn, jn = rw, zw; if Dn.Scale then
                  Dn.Scale.Scale = 1;
                end;In(Dn, lw.Sphinx);zn(Dn);Yn(Dn);Iw.AnchorPoint = Tw(0.5, 0.5);Iw.Visible = false;Iw.LayoutOrder = 0;Iw.Activated:Connect(function ()
                  cw();nw(function ()
                    if if Sn then
                      not Sn.Parent
                    else
                      not Sn then
                        pcall(Pn);nw(function ()
                          if Sn then
                            if not (Wn) then
                              pcall(bw, true);
                            end;
                          end;
                        end);
                      elseif Wn then
                        Cw(true, true);
                      else
                        bw(true);
                      end;
                    end);
                    end);cn(Iw);en(Iw);xn = iw(hn.Hud);Iw.Parent = xn;xn.Parent = Fw; return true;
                    end; local Iw, rw; local function zw(Yw, sw, kw)
                      if Yw.Position ~= sw then
                        Yw.Position = sw;
                      end; if Yw.Size ~= kw then
                        Yw.Size = kw;rn();
                      end;
                    end; local function Yw()
                      local sw, kw, dw = Dn.Button, hn.Eggs, hn.Pets; if kw.Parent then
                        if not (dw.Parent) then
                          return;
                        end;
                      else
                        return;
                      end; local Ow = kw.AbsoluteSize.X > 0; local Rw = hn.Hud.Enabled and hn.GameHud.Visible and hn.Column.Visible and kw.Visible and dw.Visible and Ow or (if Iw then not Iw else Ow) and dw.AbsoluteSize.X > 0; if Rw then
                        Ow = kw:FindFirstChildOfClass("UIScale"); local Rw = Ow and Ow.Scale or 1;Rw = if Rw <= 0 then 1 else
                          Rw; local Ow, Nw, Cn, Jn = kw.AbsolutePosition + kw.AbsoluteSize / 2, dw.AbsolutePosition + dw.AbsoluteSize / 2, kw.AbsoluteSize / Rw, xn.AbsolutePosition; local kw, dw = gw(Ow.X- Jn.X, Ow.Y- (Nw.Y- Ow.Y)- Jn.Y), gw(Cn.X, Cn.Y); if not (Wn) then
                            Iw, rw = kw, dw;
                          end;zw(sw, kw, dw);
                        elseif if Wn then
                          not Wn
                        else
                          Iw then
                            zw(sw, Iw, rw);
                          elseif not (Iw) then
                            return aw(sw, false);
                          end;aw(sw, true);
                        end; local function gw()
                          local Iw = hn.ActivePets.Frame; local rw = wn(Iw); if not (rw) then
                            return false;
                          end; local zw, sw = Xw(rw, "Header"), Xw(rw, "ScrollingFrame"); local kw, dw = Xw(rw, "Close"), Xw(sw, "Template"); local Ow = Xw(dw, "Spacer"); local Rw = Ow and (Ow:FindFirstChild("Unequip", true)); if Rw and Rw.Parent ~= Ow then
                            local aw = Rw.Parent;Rw.Parent, Rw.AnchorPoint = Ow, Tw(1, 0.5);aw:Destroy();
                          end; local aw = Xw(Ow, "TextLabel"); if zw and sw then
                            if kw then
                              if Rw then
                                if not (aw) then
                                  rw:Destroy(); return false;
                                end;
                              else
                                rw:Destroy(); return false;
                              end;
                            else
                              rw:Destroy(); return false;
                            end;
                          else
                            rw:Destroy(); return false;
                          end; for Nw, Nw in ipairs(sw:GetChildren()) do
                            if Nw ~= dw then
                              if Nw:IsA("GuiObject") then
                                if Nw.Name ~= "EmptyLast" then
                                  Nw:Destroy();
                                end;
                              end;
                            end;
                          end; local Nw = Xw(rw, "EquipBest"); if Nw then
                            Nw:Destroy();
                          end;Nw = rw:FindFirstChildOfClass("UIAspectRatioConstraint"); local Cn, Jn = Nw and Nw.AspectRatio or 1.25, G("UserInputService").MouseEnabled; local wn = not Jn; local sn, Kn = (if Jn then wn else 1.2) or 1, (if Jn then wn else 1.15) or 1;Jn = 0.86 / Kn; local ln = Jn / Cn;rw.Size = mw(0.3 * sn, 0.62 * sn * Kn);Nw = Nw or T("UIAspectRatioConstraint", {Parent = rw});Nw.AspectRatio, Nw.AspectType = Jn, Enum.AspectType.FitWithinMaxSize; local function dn(Zn)
                            return UDim2.new(Zn.X, UDim.new(Zn.Y.Scale * ln, Zn.Y.Offset));
                          end;zw.Size, zw.Position, kw.Size = dn(zw.Size), dn(zw.Position), dn(kw.Size); local Zn = sw.AnchorPoint.Y; local function On(Rn, an)
                            sw.Size, sw.Position = UDim2.new(sw.Size.X, UDim.new(an- Rn, 0)), UDim2.new(sw.Position.X, UDim.new(Rn + (an- Rn) * Zn, 0));
                          end;wn, sn = sw.Size.Y.Scale, sw.Position.Y.Scale;On((sn- wn * Zn) * ln, 1- (1- (sn + wn * (1- Zn))) * ln);wn = sw.Size.Y.Scale;sn, Nw, dn = sw.Position.Y.Scale- wn * Zn, 0.1 * ln, 0.02 * ln; local ln = T("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Tw(0.5, 0), Position = mw(0.5, sn + dn), Size = mw(0.9, Nw), Parent = rw});On(sn + dn * 1.5 + Nw, sn + wn); local function Zn(Rn)
                            if Rn then
                              pcall(Rn.Set, Rn, Rn.Value ~= true);
                            end;nw(tn);
                          end; local function Rn(an, Nn)
                            local _n = Rw:Clone();_n.Size = mw(0.48, 1);_n.LayoutOrder = an;_n.Parent = ln;_n.Activated:Connect(Nn); return Un(_n);
                          end;Fn = {Toggle = Rn(1, function ()
                            local an = u[20];Zn(an.autoSteal);
                          end), Guard = Rn(2, function ()
                            local an = u[20];Zn(an.agT);
                          end)};Kn = Fn.Toggle.Button;Kn.AnchorPoint, Kn.Position = Tw(0, 0.5), mw(0, 0.5);T("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0.03, 0), Parent = ln});Cn = pw(zw); if Cn then
                            Cn.Color = s(0, Ww(200, 18, 24), 0.53, Ww(255, 88, 90), 1, Ww(214, 28, 34));
                          end;Ln = Xw(zw, "Title");Zw(Ln, "Steal Panel"); local s = Xw(zw, "PlusEquip");gn = s and Un(s); if gn then
                            Jn, sn, zw = s.Size, s.Position, s.AnchorPoint.X;s.AnchorPoint, s.Position, s.Size = Tw(1, s.AnchorPoint.Y), UDim2.new(sn.X.Scale + Jn.X.Scale * (1- zw), sn.X.Offset + Jn.X.Offset * (1- zw), sn.Y.Scale, sn.Y.Offset), UDim2.new(Jn.X.Scale * 0.6, Jn.X.Offset * 0.6, Jn.Y.Scale, Jn.Y.Offset);In(gn, lw.Steal);Zw(gn.Label, "Sort: " .. (Vw[Pw and "Index" or ow] or tostring(ow)));zn(gn); local Ww = 0; local function Vw()
                              if os.clock()- Ww < 0.25 then
                                return;
                              end;Ww = os.clock(); local Ww = {Ew[4], "Index", Ew[1], Ew[2], Ew[3], Ew[5]}; local Cn = Ww[(table.find(Ww, Pw and "Index" or ow) or 1) % #Ww + 1];Pw = Cn == "Index";Cn = Pw and Ew[4] or Cn; if Pw then
                                ww = {};
                              end; if Jw then
                                pcall(Jw.Set, Jw, Cn);
                              end; if ow ~= Cn then
                                ow = Cn;O();
                              end;nw(kn);
                            end;pcall(function ()
                              s.Active = true;s.Interactable = true;s.AutoButtonColor = true;
                            end); for Ww, Ww in ipairs(s:GetDescendants()) do
                              if Ww:IsA("GuiObject") then
                                Ww.Active = false;
                              end;
                            end;s.Activated:Connect(Vw); local function Ww(Ew)
                              local Jw = u[20]; if Jw.press(Ew) then
                                Vw();
                              end;
                            end;s.InputBegan:Connect(Ww);
                          end; for s, s in ipairs(kw:GetDescendants()) do
                            if s:IsA("ImageLabel") then
                              s:Destroy();
                            elseif s:IsA("ImageButton") then
                              s:Destroy();
                            end;
                          end;Rn = Un(kw);On = Rn.Label; if On then
                            if On:IsA("TextLabel") then
                              On.Visible = true;On.RichText = false;On.Text = ">";
                            end;
                          end;zn(Rn); local function s()
                            cw();nw(function ()
                              Cw(true, true);
                            end);
                          end;kw.Activated:Connect(s);Jn = Rw:Clone();Jn.Name = "Cancel";Jn.Parent = Ow;T("UIAspectRatioConstraint", {AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height, Parent = Jn});On = Xw(Ow, "Icon"); if On then
                            On.AnchorPoint, On.Size, On.Position = Tw(0.5, 0.5), mw(0.2, 1.3), mw(0.1, 0.5);
                          end;aw.AnchorPoint, aw.Size, aw.Position = Tw(aw.AnchorPoint.X, 0.5), mw(0.38, 0.3), mw(0.415, 0.2);aw.Text = ""; local function s(Ww, Ew, Vw, Jw)
                            local ow = Ww:Clone();ow.Name = Ew;ow.Size = Vw;ow.Position = Jw; return ow;
                          end;zw = s(aw, "Value", mw(0.38, 0.23), mw(0.415, 0.48));dn = pw(zw) or T("UIGradient", {Parent = zw});dn.Color, dn.Rotation = lw.Steal.Color, lw.Steal.Rotation;zw.Parent = Ow;wn = s(zw, "Detail", mw(0.4, 0.3), mw(0.415, 0.78));sn = pw(wn);sn.Color, sn.Rotation = lw.Hud.Color, lw.Hud.Rotation;wn.Parent = Ow;wn, dn = Un(Rw), Un(Jn);Zw(wn.Label, "Steal");In(wn, lw.Steal);Zw(dn.Label, "X");In(dn, lw.Cancel);Jn.Visible, Rw.Position, Rw.Size = false, mw(tw, 0.6), mw(0.2, 0.56);kw, aw = ipairs, {{"Star", 9733, 0.955, true, lw.Queued}, {"Up", 9650, tw- 0.106, false, lw.Hud}, {"Down", 9660, tw, false, lw.Hud}}; for Ww, Ww in kw(aw) do
                            On = s(Jn, Ww[1], mw(0.1, 0.56), mw(Ww[3], 0.6));On.AnchorPoint, On.Visible = Tw(1, 0.5), Ww[4];On.Parent = Ow;wn = Un(On);Zw(wn.Label, utf8.char(Ww[2]));In(wn, Ww[5]);
                          end;Jn.AnchorPoint, Jn.Position, Jn.Size = Tw(1, 0), mw(0.99, 0.04), mw(0.06, 0.28);Jn.ZIndex = 8; for Ww, Ww in ipairs(Jn:GetDescendants()) do
                            if Ww:IsA("GuiObject") then
                              Ww.ZIndex = Ww.ZIndex + 8;
                            end;
                          end;Kn = s(zw, "Rank", mw(0.1, 0.36), mw(0.012, 0.03));Kn.AnchorPoint, Kn.TextXAlignment = Tw(0, 0), Enum.TextXAlignment.Left;Kn.ZIndex = 6;Kn.Visible = false;Kn.Text = "#1";Rn = pw(Kn);Rn.Color = lw.Pri.Color;Rn.Rotation = 90;Kn.Parent = Ow;dw.Visible = false;dw.Parent = nil;Nw = nil;Nw, nn, Tn, Qn = Iw.Position, dw, sw, rw;mn = Nw;rw.Position = mn;cn(rw, true);en(rw);Sn = iw(hn.ActivePets);Sn.Enabled = false;rw.Parent = Sn;Sn.Parent = Fw;Xn(sw:GetPropertyChangedSignal("AbsoluteSize"), ew);Xn(rw:GetPropertyChangedSignal("AbsoluteSize"), rn); return true;
                        end; local function s()
                          if not (_w) then
                            return;
                          end;_w, Vn, on = false, false, false;qn += 1; if Wn then
                            Wn = false; if not (hn.ActivePets.Enabled) then
                              if hn.GrowingEggs then
                                if not (hn.GrowingEggs.Enabled) then
                                  Bw(false, true);
                                end;
                              else
                                Bw(false, true);
                              end;
                            end;
                          end; if Bn then
                            Bn:Cancel();Bn = nil;
                          end; for Ww, Ww in ipairs(An) do
                            pcall(function ()
                              Ww:Disconnect();
                            end);
                          end;table.clear(An);table.clear(Gn);table.clear(fn); if Sn then
                            Sn:Destroy();
                          end; if nn then
                            nn:Destroy();
                          end;Sn, Qn, mn, Ln, gn, Tn, nn, Fn, hn, un = nil, nil, nil, nil, nil, nil, nil, nil, nil, 0;
                        end;Pn = function ()
                          if _w then
                            return;
                          end; local Ww = pn(); if not (Ww) then
                            if not (Hn) then
                              Hn = true;task.delay(2, function ()
                                Hn = false;Pn();
                              end);
                            end; return;
                          end;hn, _w = Ww, true;qn += 1; local mw = qn; local Tw, Bw = Ww.ActivePets.Frame:FindFirstChildOfClass("UIStroke"), Xw(Ww.Pets, "UIStrokeClr"); local iw, Fw = Tw and Tw.Thickness or Mw, Bw and (Bw:IsA("UIStroke")) and Bw.Thickness or Mw;vn, bn = iw, Fw; if Uw() then
                            if not (gw()) then
                              s(); return;
                            end;
                          else
                            s(); return;
                          end; if yn then
                            yn = false;task.spawn(bw);
                          end; local gw; local Bw, Fw = 0, u[61];Xn(Fw.RenderStepped, function (Ew)
                            Bw += Ew;Ew = hn.Eggs.AbsolutePosition; if Ew ~= gw then
                              gw, Bw = Ew, 0;Yw();
                            elseif Bw >= 0.25 then
                              gw, Bw = Ew, 0;Yw();
                            end;
                          end); if Tw then
                            Xn(Tw:GetPropertyChangedSignal("Thickness"), rn);
                          end;Fw, iw = ipairs, {Ww.ActivePets, Ww.GrowingEggs}; for gw, gw in Fw(iw) do
                            Xn(gw:GetPropertyChangedSignal("Enabled"), function ()
                              if gw.Enabled then
                                if Wn then
                                  Cw(false);
                                end;
                              end;
                            end);
                          end;iw = u[34];Tw = iw.Egg; for gw, Bw in ipairs(Tw and {"FieldRefreshed", "FieldShifted", "FieldGone", "FieldClaimed", "SnapshotRefreshed"} or {}) do
                            Fw = Tw[Bw]; if type(Fw) == "table" then
                              iw, gw = pcall(Fw.Connect, Fw, Mn); if iw then
                                if gw then
                                  An[#An + 1] = gw;
                                end;
                              end;
                            end;
                          end;Ww = Xw(workspace, "AreaEggSlotsClient"); if Ww then
                            Xn(Ww.ChildAdded, Mn);Xn(Ww.ChildRemoved, Mn);
                          end;task.spawn(function ()
                            local Ww = 0; while true do
                              Ww += task.wait(0.5); if _w then
                                if mw ~= qn then
                                  break;
                                end;
                              else
                                break;
                              end; local gw, Tw = hn, game; if not (gw.Eggs:IsDescendantOf(Tw) and hn.ActivePets:IsDescendantOf(game)) then
                                task.defer(function ()
                                  s();Pn();
                                end); break;
                              end; if Ww >= 2 then
                                Mn();Ww = 0;
                              else
                                if Wn then
                                  kn();
                                end;
                              end;
                            end;
                          end);task.spawn(pcall, vw, mw);
                        end;table.insert(u[20].cleanup, function ()
                          s(); if xn then
                            xn:Destroy();
                          end;Yn();xn, Dn, jn = nil, nil, nil;
                        end);task.defer(Pn);Kw = u[20];Kw.hud = {Sync = function ()
                          nw(tn);
                        end, Refresh = Mn};task.delay(1, function ()
                          if En:Get() ~= true then
                            return;
                          end; if _w then
                            if Sn then
                              if Wn then
                                yn = true;
                              else
                                task.spawn(bw);
                              end;
                            else
                              yn = true;
                            end;
                          else
                            yn = true;
                          end;
                        end);
                        end);

      D("14_pred#1", function ()
        local s, Ww = {EggState = "Egg", EggRecords = "Rec", Assets = "Assets", FuseKernel = "Fuse", Mutations = "Mut"}, {}; local mw, gw, Tw = Color3.fromRGB(255, 255, 255), {}; local nw, Bw, iw, Cw, Fw = u[20], u[20], setmetatable, {__index = function (Ew, Vw)
          if Vw == "Save" then
            Ew = u[34]; local Jw = Ew.Save; return Jw and setmetatable({Get = function (...)
              return Jw.Peek(...);
            end }, {__index = Jw});
          end; local Jw, ow = s[Vw]; if Jw then
            Ew = u[34];ow = Ew[s[Vw]];
          else
            ow = Jw;
          end; return ow;
        end };Fw, nw.PS = iw({}, Cw), Ww;Bw.GM = Fw;Ww.Seq = function (...)
          local s, nw = {...}, {}; for Bw = 1, #s, 4 do
            nw[#nw + 1] = ColorSequenceKeypoint.new(s[Bw], Color3.fromRGB(s[Bw + 1], s[Bw + 2], s[Bw + 3]));
          end; return ColorSequence.new(nw);
        end;Ww.NameFont, Ww.RarityFont = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold), Font.new("rbxassetid://12187365977", Enum.FontWeight.Bold);Ww.SecretGradient = Ww.Seq(0, 255, 255, 255, 0.2, 206, 212, 224, 0.42, 74, 80, 94, 0.58, 42, 46, 56, 0.78, 158, 166, 182, 1, 250, 252, 255);Ww.SecretRotation = 90;Ww.Paint = function (s, nw)
          return ("<font color=\"%s\">%s</font>"):format(s, nw);
        end;Ww.Bold = function (s)
          return "<b>" .. tostring(s) .. "</b>";
        end;Ww.Escape = function (s)
          return (tostring(s):gsub("[<>&]", {["<"] = "&lt;", [">"] = "&gt;", ["&"] = "&amp;"}));
        end; local s = Ww.Paint("#7A8CC0", "  " .. utf8.char(8226) .. "  ");Ww.Separator = function ()
          return s;
        end;Ww.FormatRate = function (s)
          s = tonumber(s) or 0; return s >= 1000000000000 and ("%.2fT/s"):format(s / 1000000000000) or s >= 1000000000 and ("%.2fB/s"):format(s / 1000000000) or s >= 1000000 and ("%.2fM/s"):format(s / 1000000) or s >= 1000 and ("%.1fK/s"):format(s / 1000) or ("%d/s"):format(math.floor(s));
        end;Ww.FormatWeight = function (s)
          s = tonumber(s) or 0; local nw = (s >= 1000 and "%.0f" or "%.2f"):format(s); local s, Bw, iw = nw:match("^(%-?%d+)(%.%d+)$");s = s or nw; repeat
            s, iw = s:gsub("^(%-?%d+)(%d%d%d)", "%1,%2");
          until iw == 0; return s .. (Bw or "") .. " Kg";
        end;Ww.FormatClock = function (s)
          s = math.max(0, math.floor(tonumber(s) or 0)); return ("%02dh %02dm %02ds"):format(s // 3600, s % 3600 // 60, s % 60);
        end;Ww.ScaleFactor = function (s)
          return s > 5 and (s / 5) ^ 1.2 * 19.637875755794113 or s ^ 1.85;
        end;Ww.MutationMultiplier = function (s)
          local nw, Bw = pcall(function ()
            local iw = u[34]; return iw.Mut.EarningsFor(type(s) == "table" and s or {});
          end); return nw and type(Bw) == "number" and Bw or 1;
        end; local s, nw = {Golden = "#FFD34D", Silver = "#E6EEF7", Sakura = "#FF9ED8", GreatBloom = "#7CFFC4", Boss = "#FF7A7A", Monstrous = "#C08BFF"}, {"#FF6B6B", "#FFB36B", "#FFF06B", "#6BFF8A", "#6BC8FF", "#B96BFF"};Ww.MutationText = function (Bw)
          local iw = {}; for Cw, Fw in ipairs(type(Bw) == "table" and Bw or {}) do
            local Bw = string.upper(J[Fw] or Fw); if Fw == "Rainbow" or Fw == "Prismatic" then
              local Ew = {}; for Vw = 1, #Bw, 1 do
                Ew[Vw] = Ww.Paint(nw[(Vw- 1) % 6 + 1], Bw:sub(Vw, Vw));
              end;iw[Cw] = Ww.Bold(table.concat(Ew));
            else
              iw[Cw] = Ww.Bold(Ww.Paint(s[Fw] or "#8FE3FF", Ww.Escape(Bw)));
            end;
          end; return table.concat(iw, " ");
        end; local function s(nw)
          if type(nw) == "table" then
            if typeof(nw.RarityGradient) == "Instance" then
              return nw.RarityGradient;
            end;
          end; if Tw == nil then
            local Bw = h:FindFirstChild("Assets"); local iw = Bw and (Bw:FindFirstChild("UI"));Tw = iw and iw:FindFirstChild("RarityGradients") or false;
          end; if Tw then
            if type(nw) ~= "table" then
              return nil;
            end;
          else
            return nil;
          end; local Bw = Tw; local Tw = Bw:FindFirstChild(tostring(nw._id or nw.DisplayName or "")); return Tw and Tw:FindFirstChild("RarityGradient") or nil;
        end; local function Tw(nw)
          return nw:lower():gsub("[^%a%d]", "");
        end; local function nw(Bw, iw)
          iw = Tw(iw); for Cw, Fw in pairs(Bw) do
            if type(Fw) == "table" then
              local Bw, Ew = ipairs, {Cw, Fw._id or "", Fw.DisplayName or "", type(Fw.Egg) == "table" and Fw.Egg.ModelName or ""}; for Cw, Cw in Bw(Ew) do
                Cw = tostring(Cw); if Cw ~= "" then
                  if Tw(Cw) == iw then
                    return Fw;
                  end;
                end;
              end;
            end;
          end;
        end;Ww.AssetInfo = function (Tw)
          local Bw = tostring(Tw); if gw[Bw] then
            return gw[Bw];
          end;Tw = u[34]; local iw, Cw = Tw.Assets; if iw then
            Tw = u[34];Cw = Tw.Assets.Directory;
          else
            Cw = iw;
          end;Cw = type(Cw) == "table" and Cw or {};Tw = Cw[Bw] or nw(Cw, Bw);Tw = type(Tw) == "table" and Tw or {};iw = type(Tw.Rarity) == "table" and Tw.Rarity or nil; local nw, Cw = iw and tostring(iw.DisplayName or iw._id or "Common") or "Common", iw and typeof(iw.Color) == "Color3" and iw.Color or mw; local mw = {Name = tostring(Tw.DisplayName or Bw), Category = Bw, Rarity = nw, Up = nw:upper(), RarityNumber = iw and tonumber(iw.RarityNumber or iw.Rank) or 0, Color = Cw, Hex = "#" .. Cw:ToHex():upper(), Gradient = s(iw), EarningRate = tonumber(Tw.EarningRate) or 0, Icon = type(Tw.Icon) == "string" and Tw.Icon ~= "" and Tw.Icon or nil };gw[Bw] = mw; return mw;
        end;Ww.Income = function (s, mw, gw)
          if type(mw) ~= "number" then
            return 0;
          elseif mw <= 0 then
            return 0;
          end; return math.max(math.round(s.EarningRate * Ww.ScaleFactor(mw) * Ww.MutationMultiplier(gw)), 1);
        end;Ww.IsShown = function (s)
          if typeof(s) ~= "Instance" then
            return false;
          elseif not (s:IsDescendantOf(A)) then
            return false;
          end; while s do
            if s:IsA("GuiObject") then
              if not (s.Visible) then
                return false;
              end;
            end; if s:IsA("LayerCollector") then
              return s.Enabled;
            end;s = s.Parent;
          end; return false;
        end;
      end);

      D("15_hop#1", function ()
        local s = "ChilliLibrary/SAE_AutoHop.json"; local Ww = W.dec(W.rd(s)) or {};Ww.Visited = type(Ww.Visited) == "table" and Ww.Visited or {}; local mw = Ww.Visited; local function gw()
          W.wr(s, W.enc(Ww) or "{}");
        end; local s = i()- 1800; for Tw, nw in next, mw, nil do
          if nw < s then
            mw[Tw] = nil;
          end;
        end;mw[A.JobId] = i();gw(); local Tw, nw, Bw, iw, Cw, Fw = {}, 0, false;L(j.TeleportInitFailed, function (Ew)
          local Vw = u[1]; if Ew == Vw then
            local Ew = u[20]; if Ew.hopping then
              Bw = false; if Cw then
                Tw[Cw] = true;
              end;task.spawn(Fw, u[20].hopping);
            end;
          end;
        end);s = u[1];L(s.OnTeleport, function (Ew)
          if Ew == Enum.TeleportState.Started then
            Bw = true;
          elseif Ew == Enum.TeleportState.InProgress then
            Bw = true;
          end;
        end); local function Ew(Vw)
          if iw then
            if os.clock()- nw < 60 then
              local Jw = iw; return Jw;
            end;
          end; local Jw, ow, Pw = {}, Vw == "Random" and 3 or 6, ""; for Mw = 1, ow, 1 do
            local Xw, pw = pcall(A.HttpGet, A, ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100%s"):format(A.PlaceId, Vw == "Most Players" and "Desc" or "Asc", Pw));Mw = W.dec(Xw and pw); if type(Mw) ~= "table" then
              break;
            end; for Xw, Xw in ipairs(Mw.data or {}) do
              if Xw.id ~= A.JobId then
                Jw[#Jw + 1] = Xw;
              end;
            end; if #Jw > 0 then
              if Vw ~= "Random" then
                break;
              elseif not (Mw.nextPageCursor) then
                break;
              end;
            elseif not (Mw.nextPageCursor) then
              break;
            end;Pw = "&cursor=" .. Mw.nextPageCursor;
          end;ow = nil;ow, iw = os.clock(), Jw;nw = ow; return Jw;
        end;Fw = function (nw)
          for Vw = 1, 2, 1 do
            local Jw, ow = ipairs, {2, 1}; for Pw, Mw in Jw(ow) do
              local Jw, ow, Xw = {}, ipairs, table.pack(Ew(nw)); for Ew, Ew in ow(vm_unpack(Xw)) do
                if (Ew.maxPlayers or 0)- (Ew.playing or 0) >= Mw then
                  Pw = Tw; if not (Pw[Ew.id]) then
                    if Vw == 1 then
                      if not (mw[Ew.id]) then
                        Jw[#Jw + 1] = Ew;
                      end;
                    else
                      Jw[#Jw + 1] = Ew;
                    end;
                  end;
                end;
              end; if #Jw > 0 then
                table.sort(Jw, function (Ew, Vw)
                  if nw == "Most Players" then
                    return Ew.playing > Vw.playing;
                  end; return Ew.playing < Vw.playing;
                end); local Ew = Jw[math.random(1, nw == "Random" and #Jw or math.min(#Jw, 100))];Mw, Pw, Xw = Ew.id, i(), Ew.id;mw[Mw] = Pw;Cw, Bw = Xw, false;gw();ow = u[20];ow.beforeTeleport();v("Server Hop", ("Joining a server with %d players"):format(Ew.playing or 0));pcall(j.TeleportToPlaceInstance, j, A.PlaceId, Ew.id, u[1]);task.delay(6, function ()
                  local mw = u[20]; if mw.hopping then
                    local mw = Cw; if mw == Ew.id then
                      if not (Bw) then
                        local mw = Tw;mw[Ew.id] = true;Fw(nw);
                      end;
                    end;
                  end;
                end); return true;
              end;
            end;Tw, iw = {}, nil;
          end; local mw = u[20];mw.hopping = nil; return false;
        end; local mw = u[20];mw.hop = function (mw)
          local Tw = u[20]; if Tw.hopping then
            return true;
          end; local nw, Bw = u[20]; if mw then
            Bw = mw;
          else
            Tw = u[25];Bw = Tw.hopMode;
          end;nw.hopping = Bw or "Least Players";nw = u[20]; return Fw(nw.hopping);
        end; local mw, Tw, nw, Bw, iw, Cw, Fw, Ew = hw["Egg Finder"], "Idle", "idle", {}; local function Vw(Jw, ow)
          Tw, nw = Jw, ow;
        end;Ew = R(mw, "Auto Hop", "autoHop", false, function (Jw)
          if not (Jw) then
            Vw("Idle", "idle"); return;
          end; if K.busy then
            return;
          elseif not (K.ready) then
            return;
          end;K:Dialog({Title = "Auto Hop", Warn = "WARNING", Body = "Auto Hop keeps joining new servers to find eggs that match its filters. Turn it off to stop.", Tip = "\"Steal Then Hop\" and \"After A Rare Spawns\" stop at night.", Cancel = "Cancel", Accept = "Turn On", no = function ()
            Ew:Set(false);
          end });
        end, "Joins new servers to find eggs that match the filters below");s = u[20]; local Jw = s.PS; local ow = Jw.Paint; local Pw = Jw.Bold; local Mw = Jw.Escape; local Xw, pw, ww, ew, vw, bw, Uw, Iw, rw, cw, zw, Yw, tw, sw, kw, Kw, lw, dw, Zw, Ow, Rw, aw = Color3.new(1, 1, 1), 3.8, 1.2, "No egg matches here", "After stealing a match", {idle = {"IDLE", "#9AA3B5"}, scan = {"SCANNING", "#7FD8FF"}, found = {"FILTER EGG HERE", "#4DFF7A"}, night = {"NIGHT", "#9C8CFF"}, rare = {"WAITING", "#FF7AE0"}, steal = {"AUTO STEAL BUSY", "#FFC24D"}, joining = {"JOINING SERVER", "#FF9A3D"}, race = {"RACING EVENT", "#FFD452"}, star = {"SHOOTING STAR", "#FFEE8C"}}, {Slot = {"ON NEST", "#4DFF7A"}, Dropped = {"DROPPED", "#FFC24D"}, Carried = {"BEING CARRIED", "#FF8A5C"}}, {}, {}, 0, 0, 1, false; local function Nw(_w)
          local qn = tostring(_w.Spec.Text or ""); local Hn = lw .. "|" .. qn:gsub("%d", "0"); if _w.WK == Hn then
            return _w.WU;
          end; local yn = _w.Get(); if yn.Text ~= qn then
            return;
          end; local Wn, un = yn.Size, yn.TextWrapped;yn.TextWrapped, yn.Size = false, UDim2.fromOffset(100000, math.max(1, Wn.Y.Offset));qn = yn.TextBounds.X;yn.Size = Wn;yn.TextWrapped = un; if qn <= 0 then
            return;
          end;_w.WK, _w.WU = Hn, qn / lw; return _w.WU;
        end; local function _w()
          if iw then
            local qn = u[25]; if qn.autoHop ~= true then
              aw, zw, cw = nil, 0, 2; return;
            end;
          else
            aw, zw, cw = nil, 0, 2; return;
          end; local qn = iw.Record; local Hn, yn, Wn = Jw.AssetInfo(qn.AssetCategory), tonumber(qn.AssetScale) or 1, type(qn.Mutations) == "table" and qn.Mutations or {};Wn = if #Wn == 0 then if type(qn.BaseMutation) == "string" then
            if qn.BaseMutation ~= "" then
              {qn.BaseMutation}
            else
              Wn
            else
              Wn
            else
              Wn;aw, zw, cw = {i = Hn, m = Wn, a = iw.Area, s = Uw[iw.State] or Uw.Slot, v = Hn.EarningRate * Jw.ScaleFactor(yn) * Jw.MutationMultiplier(Wn)}, Cw, 2;
            end; local function Uw()
              local qn = u[25]; local Hn = qn.autoHop == true;qn = Hn and nw or "idle"; local nw, yn, Wn = bw[qn], Hn and Tw or "Turn on Auto Hop to start hunting", aw ~= nil; local Tw = Color3.fromHex(nw[2]); if Hn then
                if qn ~= "night" then
                  local bw = u[25]; if bw.hopWhen ~= ew then
                    local bw = math.max(0, (Ww.Window or 0)- i());yn = if bw > 0 then yn .. ("  |  hop run %s left"):format(Jw.FormatClock(bw)) else
                      yn;
                    else
                    end;
                  else
                  end;
                else
                end;Iw.a({Background = nw[2]});Iw.t({Text = nw[1], Color = Tw});Hn, qn = Iw.v, {};qn.Text = ow("#9AA3B5", "Players ") .. Pw(ow("#FFFFFF", #f:GetPlayers() .. "/" .. f.MaxPlayers));Hn(qn);nw, Hn = Iw.d, {};Hn.Text = ow("#E6ECF5", Mw(yn));nw(Hn);Iw.b({FillColor = Tw}); if Wn ~= tw then
                  tw, cw = Wn, 2;Hn = kw; for bw, bw in ipairs(Hn) do
                    bw({Visible = Wn});
                  end;
                end; if not (Wn) then
                  return;
                end;Hn, qn = aw.i, aw.s; local bw, yn, un, An = Hn.Icon, Color3.fromHex(qn[2]), Hn.Rarity:upper(), Hn.Gradient;Wn = un == "SECRET";bw = bw and (if tonumber(bw) then "rbxassetid://" .. bw else bw);Tw = Wn and Jw.SecretGradient or An;Iw.i({Visible = bw ~= nil, Image = bw or "", StrokeColor = Hn.Color});Iw.n({Text = Mw(Hn.Name), Color = Tw ~= nil and Xw or Hn.Color, Gradient = Tw, GradientRotation = Wn and Jw.SecretRotation or typeof(An) == "Instance" and An:IsA("UIGradient") and An.Rotation or 0});Iw.h({StrokeColor = yn});Iw.x({Text = qn[1], Color = yn});An, Tw, nw = {}, Pw(ow("#4DFF7A", "$" .. Jw.FormatRate(aw.v))), Pw(ow(Wn and "#D0D6E2" or Hn.Hex, Mw(un)));vm_append(An, 0, Tw, nw, ow("#CDE7FF", Mw(aw.a)));yn = Jw.MutationText(aw.m); if yn ~= "" then
                  An[#An + 1] = yn;
                end; if zw > 1 then
                  An[#An + 1] = ow("#9FB8FF", zw .. " matches");
                end;Hn, nw = Iw.f, {};nw.Text = table.concat(An, Jw.Separator());Hn(nw);
              end; local function Tw()
                Rw = false; local nw, ow, Pw = math.max(1, Kw- 0.7- 0.5), Nw(rw.v), 2.6; if ow then
                  Iw.su = ow + 0.1;
                else
                  Rw = true;
                end;ow = math.min(Iw.su or 4, nw * 0.45); local Mw, bw = Iw.t, {};bw.Width = math.max(1, nw- ow- 0.3);Mw(bw);Iw.v({X = 0.7 + nw- ow, Width = math.max(0.5, ow)});Iw.d({Width = nw}); if tw then
                  bw, Mw = Nw(rw.x), math.max(1, Kw- pw- 0.5); if bw then
                    Iw.cu = bw + 0.9;
                  else
                    Rw = true;
                  end;bw = math.min(Iw.cu or 4, Mw * 0.5);Iw.l({Width = nw}); local nw, ow = Iw.n, {};ow.Width = math.max(1, Mw- bw- 0.3);nw(ow);ow, nw = Iw.h, {};nw.X, nw.Width = pw + Mw- bw, bw;ow(nw);Iw.x({Width = bw});Iw.f({Width = Mw});Pw = 5.9;
                else
                end;Iw.c({Width = Kw, Height = Pw});Iw.a({Height = Pw}); if Pw ~= Ow then
                  Ow = Pw;sw:SetContentLines(Pw);
                end;
              end;mw:Surface({Name = "Finder Status", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 2, MaxLines = 7, BackgroundTransparency = 0.5, TextColor = Xw, TextStrokeTransparency = 0.7}, Build = function (nw)
                sw = nw; local function ow(Pw, Mw, Xw)
                  Xw.Parent = Xw.Parent or rw.c;Xw.Wrap = false; local bw = nw[Mw](nw, Xw);rw[Pw] = bw;Iw[Pw] = function (Pw)
                    local Mw; for zw, tw in next, Pw, nil do
                      if Xw[zw] ~= tw then
                        Mw = Mw or {};Mw[zw] = tw;
                      else
                      end;
                    end; if Mw then
                      bw.Set(Mw);
                    end;
                  end;
                end;ow("c", "Frame", {Height = 2.6, Corner = 0.35});ow("a", "Frame", {Width = 0.22, Height = 2.6, Corner = 0.11, Background = "#9AA3B5"});ow("t", "Text", {X = 0.7, Y = 0.3, Height = ww, Scale = 1.2, Font = Jw.RarityFont, TextStrokeTransparency = 1});ow("v", "Text", {Y = 0.3, Height = ww, Align = "Right"});ow("d", "Text", {X = 0.7, Y = 0.3 + ww, Height = 1});ow("b", "Bar", {X = 0.7, Y = 2.6, Width = 1, Height = 0.3, Corner = 0.15, Background = "#2A2F3A", Visible = false });ow("l", "Frame", {X = 0.7, Y = 2.6, Height = 0.06, Background = "#FFFFFF", BackgroundTransparency = 0.85, Visible = false });ow("i", "Image", {X = 0.7, Y = 2.9, Width = 2.6, Height = 2.6, Corner = 0.35, BackgroundTransparency = 0.45, StrokeThickness = 0.0909, Visible = false });ow("n", "Text", {X = pw, Y = 2.9, Height = ww, Scale = 1.2, Font = Jw.NameFont, TextStrokeTransparency = 1, StrokeTransparency = 0.2, Visible = false });ow("h", "Frame", {Y = 2.9 + (ww- 0.95) / 2, Height = 0.95, Corner = 0.3, BackgroundTransparency = 0.35, StrokeThickness = 0.0909, Visible = false });ow("x", "Text", {Parent = rw.h, Height = 0.95, Scale = 0.78, Align = "Center", Font = Jw.RarityFont, TextStrokeTransparency = 1});ow("f", "Text", {X = pw, Y = 2.9 + ww, Height = 1, Visible = false });kw = {Iw.l, Iw.n, Iw.h, Iw.f, Iw.i};nw:OnResize(function (ow, Pw, Mw)
                  if Pw == dw then
                    if Mw == Zw then
                      return;
                    end;
                  end;ow = nil;ow, dw, Zw = Pw / math.max(Mw, 1), Pw, Mw;Kw, lw, cw = ow, Mw, 2;Mw, Pw = Iw.n, {};Pw.StrokeThickness = 0.9 / math.max(nw:TextSize(), 1);Mw(Pw);
                end);
              end });L(Q, function (nw)
                if sw then
                  if not (Jw.IsShown(sw:Root())) then
                    return;
                  end;
                else
                  return;
                end;Yw += nw; if Yw >= 1 then
                  Yw = 0;pcall(_w);
                end;pcall(Uw); if cw > 0 or Rw then
                  cw = math.max(cw- 1, 0);pcall(Tw);
                end;
              end); local Tw, nw = {["Until An Egg Matches"] = ew, ["Steal Then Hop"] = vw, ["After A Rare Spawns"] = "A rare egg spawned"}, u[25];nw.hopWhen = vw;mw:Dropdown("Hop Mode", {"Until An Egg Matches", "Steal Then Hop", "After A Rare Spawns"}, "Steal Then Hop", function (Jw)
                local ow, Pw, Mw = u[25], Tw[Jw]; if Pw then
                  Mw = Pw;
                else
                  Jw = u[25];Mw = Jw.hopWhen;
                end;ow.hopWhen = Mw;
              end, false, "When to move on to the next server", Ew);s, nw = {}, u[20];vm_append(s, 0, table.unpack(nw.RANY, 2));a(mw, "Rarity To Wait For", "hopRare", s, "Cosmic", nil, false, "For After A Rare Spawns: this rarity or higher", Ew); local Tw, Jw = R(mw, "Sync With Auto Steal Filters", "hopSync", true, nil, "Changing a filter here also changes it in Auto Steal, and back", Ew), {}; local function ow(Pw, Mw)
                local Xw = K.ByPath["Farm > Auto Steal > " .. Mw]; if not Xw then
                  return;
                end; local Mw;table.insert(Pw.ls, function (pw)
                  local ww = u[25]; if ww.hopSync then
                    if not (Mw) then
                      if not (K.busy) then
                        Mw = true;Xw:Set(pw);Mw = false;
                      end;
                    end;
                  end;
                end);table.insert(Xw.ls, function (pw)
                  local ww = u[25]; if ww.hopSync then
                    if not (Mw) then
                      Mw = true;Pw:Set(pw);Mw = false;
                    end;
                  end;
                end);Jw[#Jw + 1] = {Pw, Xw};
              end;nw = u[20];ow(mw:Dropdown("Min Rarity", nw.RANY, "Any", function (Pw)
                local Mw = u[20];Bw.rar = Mw.minRar(Pw);
              end, false, "Find eggs of the chosen rarity and every rarity above it", Ew), "Min Rarity");s = u[20];ow(mw:Dropdown("Target Areas", s.AREAS, u[20].AREAS, function (Pw)
                Fw = nil; local Mw = u[20]; if not (Mw.allAreas(Pw)) then
                  Fw = {}; for Mw, Xw in ipairs(Pw) do
                    Mw = Fw;Mw[Xw:gsub("%s", "")] = true;
                  end;
                end;
              end, true, nil, Ew), "Target Areas");nw = u[20]; local Pw, Mw = nw.eggList, function (Xw)
                local pw = u[20];Bw.sp = pw.names(Xw);
              end;ow(mw:Dropdown("Target Specific Eggs", Pw, {}, Mw, true, "Only look for these eggs (empty = all)", Ew), "Target Specific Eggs");ow(mw:Slider("Min Value To Find", 0, 0, 0, function (mw)
                Bw.minV = mw > 0 and mw or nil;
              end, "log", nil, "Skip eggs worth less than this. Drag or type 250k, 50m, 1.5b", Ew), "Min Steal Value");table.insert(Tw.ls, function (mw)
                if mw and not K.busy then
                  for mw, mw in ipairs(Jw) do
                    mw[1]:Set(mw[2].Value);
                  end;
                end;
              end); local function mw()
                local Tw = u[25]; local Ew, Jw = Tw.hopSync; if Ew then
                  Tw = u[20];Jw = Tw.stealFilter;
                else
                  Jw = Ew;
                end; return Jw or Bw;
              end;s = u[25]; if s.autoHop then
                task.delay(1, K.Select, K, "Auto Hop");
              end; local s, Tw = os.clock(); local function Bw()
                local Ew = u[22];Ww.Window = Ew("Cycle", "NextNightTime", i()) or i() + 300;
              end;nw = u[20]; local Ew, Jw = nw.onSteal, u[20];Jw.onSteal = function (nw)
                local Jw = u[25]; if Jw.hopWhen == vw then
                  if type(nw) == "table" then
                    local Jw, ow = {cat = nw.AssetCategory, r = X(nw.AssetCategory), v = 1 / 0, m = {}}, u[70]; if ow(mw(), Jw) then
                      Bw();gw();
                    end;
                  end;
                end; if Ew then
                  Ew(nw);
                end;
              end; local X = Hw({name = "Hopper", gap = 0.5});X.on = function ()
                local gw = u[25]; return gw.autoHop;
              end;X.fn = function ()
                local X = t(); if X <= 0 then
                  return Vw("Night, waiting for the field to reset", "night");
                end; if os.clock()- s < 12 then
                  return Vw("Looking around this server", "scan");
                end; local s = u[21]; if s() then
                  return Vw("Busy stealing", "steal");
                elseif u[4] then
                  if u[4].name == "Steal" then
                    return Vw("Busy stealing", "steal");
                  end;
                end;s = u[20]; if s.lock() then
                  return Vw("Busy with an event, hop waits", "race");
                end;s = u[20]; if s.starWants then
                  local gw = u[20]; if gw.starWants() then
                    return Vw("Catching a Shooting Star, hop waits", "star");
                  end;
                end; local gw, nw, nw, Ew = mw(), u[25], table.find(E, u[25].hopRare) or 7, u[25]; local mw, Jw = Ew.hopSync; if mw then
                  s = u[25];Jw = s.zones;
                else
                  Jw = mw;
                end;mw = nil; if Jw then
                  mw = Jw;
                else
                  Ew = u[25];s = Ew.hopSync;mw = if s then not s else
                    Fw;
                  end;Ew, Jw = pairs, u[18]; local Fw, ow, Pw, Mw, Xw = table.pack(Jw()), false, 0, 0; for pw, ww in Ew(vm_unpack(Fw)) do
                    if type(ww) == "table" then
                      if ww.State ~= "Claimed" then
                        if ww.Uid then
                          if ww.Uid:find("^FirstAreaEgg") then
                          else
                            pw = e(ww);ow = if pw.r >= nw then true else
                              ow;Jw = u[70]; if Jw(gw, pw) and (if mw then mw[tostring(ww.AreaId):gsub("%s", "")] else not mw) then
                                if ww.State == "Carried" then
                                  s = Pw + 1;Pw = s;
                                else
                                  local s = Mw + 1;Mw = s;
                                end;Xw = if if Xw then
                                  pw.v > Xw.v
                                else
                                  not Xw then
                                    {v = pw.v, Record = ww, Area = tostring(ww.AreaId), State = ww.State}
                                  else
                                    Xw;
                                  else
                                  end;
                                end; else
                                end;
                              else
                              end;
                            else
                            end;
                          end;gw = nil;gw, iw = Mw + Pw, Xw;Cw = gw; if ow then
                            Jw = u[25]; if Jw.hopWhen == "A rare egg spawned" then
                              Bw();
                            end;
                          end;Fw, Jw = Mw > 0; if Fw then
                            mw = u[25];Ew = mw.steal; if Ew then
                              Jw = Ew;
                            else
                              gw = u[25];Jw = gw.hopWhen == ew;
                            end;
                          else
                            Jw = Fw;
                          end; if Jw then
                            return Vw(Mw .. " matching egg(s) here", "found");
                          end; if Pw > 0 then
                            if os.clock()- (Tw or os.clock()) < 20 then
                              Tw = Tw or os.clock(); return Vw("Someone is carrying a match, waiting", "found");
                            end;
                          end;Tw = nil; if X < 12 then
                            return Vw("Night is close, staying", "night");
                          end;Jw = u[25]; if Jw.hopWhen ~= ew then
                            if i() > (Ww.Window or 0) then
                              return Vw("Waiting for a reason to hop", "rare");
                            end;
                          end;Vw("Hopping", "joining");Jw = u[20]; if not (Jw.hop("Least Players")) then
                            task.wait(1.5);
                          end;
                        end;
                      end);
                      u[20].reserved, u[20].penOut = {}, {};
                      local function X(s)
                        local Ww, Ww = u[20], table.clone(u[20].penOut);
                        for mw, mw in ipairs(type(s.EquippedAssets) == "table" and s.EquippedAssets or {}) do
                          Ww[mw] = true;
                        end;
                        return Ww;
                      end;
                      local function s()
                        local Ww = u[1];
                        local mw = Ww.Character;
                        Ww = mw and (mw:FindFirstChildOfClass("Tool"));
                        return Ww and (Ww:GetAttribute("UID"));
                      end;
                      local function Ww(mw)
                        local gw, Tw = workspace:FindFirstChild("PlacedEggRenders"), u[1];
                        local nw = Tw.UserId .. "_" .. mw;
                        mw, Tw = gw and (gw:FindFirstChild(nw));
                        if mw then
                          Tw = mw;
                        else
                          gw = u[20];
                          local mw = gw.hidden;
                          if mw then
                            local gw = u[20];
                            Tw = gw.hidden:FindFirstChild(nw);
                          else
                            Tw = mw;
                          end;
                        end;
                        return Tw;
                      end;
                      u[20].eggPos = function (mw)
                        local gw, Tw = Ww(mw), u[66];
                        local nw, Bw = Tw(), c()[mw];
                        Tw = type(Bw) == "table" and type(Bw.Placement) == "table" and Bw.Placement.LocalCFrame;
                        return gw and gw:GetPivot().Position or nw and nw.CenterPoint and typeof(Tw) == "CFrame" and (nw.CenterPoint.CFrame * Tw).Position or nil;
                      end;
                      local function mw(gw)
                        local Tw = u[75];
                        if not (Tw("RF/EggWorld/AskHatch", gw)) then
                          return false;
                        end;
                        task.wait(0.35);
                        Tw = u[9];
                        Tw("RF/EggWorld/AskFinishHatch", gw);
                        return true;
                      end;
                      local function gw(Tw, nw)
                        local Bw = ({Biggest = "s", ["Best rarity"] = "r"})[nw] or "v";
                        local iw = ({Smallest = "s", ["Lowest value"] = "v"})[nw];
                        table.sort(Tw, function (nw, Cw)
                          if iw then
                            return nw[iw] < Cw[iw];
                          end; if nw[Bw] ~= Cw[Bw] then
                            return nw[Bw] > Cw[Bw];
                          end; return nw.v > Cw.v;
                        end);
                        return Tw;
                      end;

      D("20_farm#1", function ()
        local Tw = Hw({name = "Place", mover = true, gap = 8, pri = 4, soft = true, bad = {}}); local nw = hw["Auto Place Egg"]; local Bw = d("pen", nw:Text("Pen Status", "Pen status unknown")); local iw = R(nw, "Auto Place Egg", "place", false, function (Cw)
          if not (Cw) then
            yw(Tw);
          end;
        end);R(nw, "Place And Hatch Missing Index Eggs", "placeIdx");R(nw, "Place And Hatch Limited Tundra Boss Index Eggs", "placeLim", false); local Cw, Fw, Ew, Vw = {Always = "Always", ["Steal Idle"] = "Steal is idle", ["After Steal"] = "Right after a steal", ["Night Only"] = "Only at night"}, {["Biggest Size"] = "Biggest", ["Highest Value"] = "Best value", ["Smallest Size"] = "Smallest", ["Lowest Value"] = "Lowest value", ["Backpack Order"] = "Backpack"}, u[25], u[25];Ew.placeWhen = "Always";Vw.placeFirst = "Best value";nw:Dropdown("Place Egg Rule", {"Always", "Steal Idle", "After Steal", "Night Only"}, "Always", function (Jw)
          local ow = u[25];ow.placeWhen = Cw[Jw] or "Always";
        end, false, nil, iw);nw:Dropdown("Place Egg Order", {"Biggest Size", "Highest Value", "Smallest Size", "Lowest Value", "Backpack Order"}, "Highest Value", function (Cw)
          local Jw = u[25];Jw.placeFirst = Fw[Cw] or "Best value";
        end, false, nil, iw); local Cw, Fw, Jw = {}, {}, u[20];Ew = #Jw.RANY; for Jw = 2, Ew, 1 do
          Vw = nil;Vw, Fw[#Fw + 1] = u[20], u[20].RANY[Jw];
        end; local function Ew(Vw)
          local Jw, ow = ipairs; for Pw, Mw in Jw(Vw) do
            ow = ow or {};Pw = u[20];ow[Pw.RIDX[Mw] or 0] = true;
          end;Cw.rar = ow;
        end;nw:Dropdown("Place Rarities", Fw, {}, Ew, true, "Only place eggs of the picked rarities (empty = all)", iw);Ew = u[20]; local function Fw(Vw)
          local Jw = u[20];Cw.sp = Jw.names(Vw);
        end;nw:Dropdown("Place Specific Eggs", Ew.eggList, {}, Fw, true, "Only place these eggs (empty = all)", iw);nw:Slider("Min Place Value", 0, 0, 0, function (Ew)
          Cw.minV = Ew > 0 and Ew or nil;
        end, "log", nil, "Skip eggs worth less than this (0 = off)", iw);nw:Slider("Max Place Value", 0, 0, 1000, function (nw)
          Cw.maxV = nw > 0 and nw < 1000000000000 and nw or nil;
        end, "log", nil, "Only place eggs worth less than this, keep the better ones (far right = no limit)", iw); local nw, iw = 0, u[20]; local Ew, Vw = iw.onSteal, u[20];Vw.onSteal = function (iw)
          nw = os.clock(); if Ew then
            Ew(iw);
          end;
        end; local function iw()
          local Ew = u[66]; local Vw, Jw, ow, Pw, Mw = Ew(), u[33], next, {}, u[20];vm_append(Pw, 0, workspace:FindFirstChild("PlacedEggRenders"), Mw.hidden);Mw = 0; for Xw, pw in ow, Pw, nil do
            Ew, Xw = ipairs, table.pack(pw:GetChildren()); for ow, Pw in Ew(vm_unpack(Xw)) do
              if Pw:IsA("Model") then
                pw, ow = u[1], Pw.Name:find(u[1].UserId .. "_", 1, true); if ow == 1 then
                  local Ew, ow = Mw + 1, Jw + Pw:GetPivot().Position;Mw, Jw = Ew, ow;
                else
                end;
              else
              end;
            end;
          end; if Mw > 0 then
            return Jw / Mw;
          end; return Vw and Vw.PetArea and Vw.PetArea.Position;
        end; local Ew = q:Hf(19, 20, {[66] = u, [28] = u, [27] = u}, H, y, nil); local function Vw(Jw)
          local ow = u[22]; if ow("Egg", "WearEggTool", Jw) == false then
            return false;
          end;ow = os.clock() + 2; while os.clock() < ow do
            if s() == Jw then
              return true;
            end; if os.clock() > ow- 1.3 then
              local ow, Pw = ipairs, I() and I():GetChildren() or {}; for Mw, Mw in ow(Pw) do
                if Mw:GetAttribute("UID") == Jw then
                  local Jw, Jw = u[8], u[8];pcall(u[8]().EquipTool, u[8](), Mw);
                end;
              end;
            end;task.wait(0.1);
          end; return false;
        end;Fw = u[20];Fw.wear = Vw; local function Fw()
          local Jw = u[25]; local ow = Jw.placeWhen; if ow == "Steal is idle" then
            Jw = u[25]; local Pw = Jw.steal; return if Pw then Sw.empty ~= nil else
              not Pw;
            end; if ow == "Right after a steal" then
              Jw = os.clock()- nw; return Jw < 12;
            end; if ow == "Only at night" then
              return t() < 14;
            end; return true;
          end; local function Sw()
            local nw, Jw, ow, Pw = c(), {}, {}, u[20]; local Mw, Xw, pw = Pw.missAll(), {}, 0; for ww, ew in pairs(nw) do
              if type(ew) == "table" then
                if ew.Placement then
                  ww = pw + 1;Xw[ew.AssetCategory or ew.Category or ""] = true;pw = ww;
                else
                end;
              else
              end;
            end;Pw = pairs; for ww, ew in Pw(nw) do
              if type(ew) == "table" then
                if not (ew.Placement) then
                  if (Tw.bad[ww] or 0) < os.clock() then
                    local vw = u[20]; if not (vw.reserved[ww]) then
                      local vw = u[20]; if not (vw.protect(ww, ew)) then
                        local vw = e(ew);vw.uid = ww; if Mw[vw.cat] and not Xw[vw.cat] then
                          Xw[vw.cat] = true;ow[#ow + 1] = vw;
                        else
                          local ww = u[25]; if ww.place then
                            local ww = u[70]; if ww(Cw, vw) then
                              Jw[#Jw + 1] = vw;
                            end;
                          end;
                        end;
                      end;
                    end;
                  end;
                end;
              end;
            end;Pw = u[67]; local ww, ew = Pw(), 0; for vw in next, ww and type(ww.EquippedAssets) == "table" and ww.EquippedAssets or {}, nil do
              ew += 1;
            end;Pw = 0; for vw, vw in pairs(nw) do
              Pw = if type(vw) == "table" then if vw.Placement then
                Pw
              else
                Pw + 1
              else
                Pw;
              end;Mw, Xw = pcall(function ()
                local vw = u[34]; return vw.Bases.GetAssetEquipCapacity(ww and tonumber(ww.BaseUpgradeLevel) or 0);
              end);Bw(Cw.maxV and Cw.maxV <= (Cw.minV or 0) and "Max Place Value must be above Min Place Value, nothing will be placed" or ("Eggs placed %d/%d  -  %d/%d pets equipped, %d in bag"):format(pw, 30, ew, Mw and tonumber(Xw) or 0, Pw)); return pw, Jw, nw, ow;
              end; local nw = Hw({name = "PlaceInfo", gap = 2, info = true });nw.on = function ()
                return jw("Farm");
              end;nw.fn = Sw;Tw.want = function ()
                local nw, Bw, Cw, Jw = Sw(); if nw >= 30 then
                  return;
                elseif #Bw + #Jw == 0 then
                  return;
                elseif #Jw == 0 then
                  if not (Fw()) then
                    return;
                  end;
                end; local Sw = u[25]; if Sw.placeFirst ~= "Backpack" then
                  local Sw = u[25];gw(Bw, Sw.placeFirst);
                end; for Sw, Fw in ipairs(Jw) do
                  table.insert(Bw, Sw, Fw);
                end; return {list = Bw, room = 30- nw, recs = Cw};
              end;Tw.run = function (Sw, nw)
                local Bw = iw(); if not (Bw) then
                  return;
                end; local iw = u[11];iw("Walking to your pen");iw = u[28]; if not (uw(Bw + iw(0, 3, 0), nw)) then
                  return;
                end; local Cw, Fw, Jw, ow = Ew(Sw.recs), math.min(Sw.room, #Sw.list), 0, 0; for Ew = 1, Fw, 1 do
                  if not (nw()) then
                    break;
                  end;iw = Sw.list[Ew]; if Vw(iw.uid) then
                    Ew = false; for nw = 1, 8, 1 do
                      Jw += 1;nw = Cw[Jw]; if not nw then
                        break;
                      end;Bw = u[75]; if Bw("RF/EggWorld/AskPlaceEgg", {Uid = iw.uid, LocalCFrame = nw[1]}) then
                        ow += 1; local nw = u[46];nw.placed = nw.placed + 1;Ew = true; break;
                      end;
                    end; if not Ew then
                      Tw.bad[iw.uid] = os.clock() + 60;
                    end;task.wait(0.25);
                  else
                    Tw.bad[iw.uid] = os.clock() + 20;
                  end;
                end;Sw = u[22];Sw("Egg", "DoffEggTool"); if ow > 0 then
                  Fw = u[11];Fw("Placed " .. ow .. " egg(s)", "ok");
                end;
              end;Tw.on = function ()
                local Sw = u[25]; local Tw, nw = Sw.place; if Tw then
                  nw = Tw;
                else
                  Sw = u[25];nw = Sw.placeIdx;
                end;Sw = nil; if nw then
                  Sw = nw;
                else
                  Tw = u[25];Sw = Tw.placeLim;
                end; return Sw;
              end;
              end);

      D("20_farm#2", function ()
        local Sw = Hw({name = "Hatch", gap = 2, bad = {}, info = true }); local Tw = hw["Auto Hatch & Equip"]; local nw, Bw = R(Tw, "Auto Hatch", "hatch", false), u[20]; local iw, Cw, Fw = Bw.nostat, {}, u[20]; local function Ew(Vw)
          local Jw = u[20];Cw.rar = Jw.minRar(Vw);
        end;Tw:Dropdown("Hatch Min Rarity", Fw.RANY, "Any", Ew, false, "Hatch eggs of the chosen rarity and every rarity above it", nw);Tw:Slider("Min Hatch Value", 0, 0, 0, function (Fw)
          Cw.minV = Fw > 0 and Fw or nil;
        end, "log", nil, "Skip eggs worth less than this (0 = off)", nw);Tw:Slider("Max Hatch Value", 0, 0, 1000, function (Fw)
          Cw.maxV = Fw > 0 and Fw < 1000000000000 and Fw or nil;
        end, "log", nil, "Only hatch eggs worth less than this, keep the better ones (far right = no limit)", nw);Bw = u[20]; local function Fw(Ew)
          local Vw = u[20];Cw.sp = Vw.names(Ew);
        end;Tw:Dropdown("Hatch Specific Eggs", Bw.eggList, {}, Fw, true, "Only hatch these eggs (empty = all)", nw);R(Tw, "Auto Equip Best", "equip", false, nil, "Equip Best when a better pet appears");Sw.on = function ()
          local Tw = u[25]; local nw, Bw = Tw.hatch; if nw then
            Bw = nw;
          else
            Tw = u[25];Bw = Tw.placeIdx;
          end;Tw = nil; if Bw then
            Tw = Bw;
          else
            nw = u[25];Tw = nw.placeLim;
          end; return Tw or (jw("Farm"));
        end;Sw.fn = function ()
          local Tw, nw, Bw = {}, pairs, table.pack(c()); for Fw, Ew in nw(vm_unpack(Bw)) do
            if type(Ew) == "table" then
              if Ew.Placement then
                local Vw = u[22]; if Vw("Egg", "IsReadyToHatch", Fw) == true then
                  Tw[#Tw + 1] = {Fw, Ew};
                end;
              end;
            end;
          end;Bw, nw = {["Ready now"] = tostring(#Tw)};nw, Bw.Hatched = u[46], tostring(u[46].hatched);Z("hs", iw, Bw);Bw = u[25]; if not (Bw.hatch) then
            nw = u[25]; if not (nw.placeIdx) then
              local iw = u[25]; if not (iw.placeLim) then
                return;
              end;
            end;
          end;nw = u[25]; if nw.hatch then
            if Cw.maxV then
              if Cw.maxV <= (Cw.minV or 0) then
                Bw = u[11];Bw("Max Hatch Value must be above Min Hatch Value, nothing will hatch", "warn");
              end;
            end;
          end;nw = u[20]; local iw, Fw, Ew = nw.missAll(), ipairs, 0; for Vw, Jw in Fw(Tw) do
            if Ew >= 4 then
              break;
            end;Bw, Vw = Jw[1], e(Jw[2]); local Tw, Fw = (Sw.bad[Bw] or 0) < os.clock(); if Tw then
              nw = u[25]; local ow, Pw = nw.hatch; if ow then
                local nw = u[70];Pw = (nw(Cw, Vw));
              else
                Pw = ow;
              end;Fw = Pw or iw[Vw.cat];
            else
              Fw = Tw;
            end; if Fw then
              Vw = u[20]; if Vw.protect(Bw, Jw[2]) then
              else
                Tw = Ew + 1; if mw(Bw) then
                  local mw = u[46];mw.hatched = mw.hatched + 1;
                else
                  Sw.bad[Bw] = os.clock() + 10;
                end;task.wait(0.2);Ew = Tw;
              end;
            else
            end;
          end;
        end; local Sw = Hw({name = "Equip", gap = 8});Sw.on = function ()
          local mw = u[25]; return mw.equip;
        end;Sw.fn = function ()
          local Sw = u[9]; local mw, Tw = Sw("RF/Haul/FetchWearBestStatus"); if mw then
            if Tw then
              Sw = u[9];Sw("RF/Haul/WearBest");
            end;
          end;
        end;
      end);

      D("20_farm#3", function ()
        local Sw, mw, Tw = hw["Keep Eggs"]; local nw, Bw = {}, u[20]; local iw = #Bw.RANY; for Cw = iw, 2, - 1 do
          Bw = nil;Bw, nw[#nw + 1] = u[20], u[20].RANY[Cw];
        end;Sw:Text("Keep Eggs Info", "Kept eggs are never placed, hatched or sold, in your bag or your pen.");iw = R(Sw, "Keep Matching Eggs", "keepOn", true); local function Bw(Cw)
          local Fw, Ew = ipairs; for Vw, Jw in Fw(Cw) do
            Ew = Ew or {};Vw = u[20];Ew[Vw.RIDX[Jw] or 0] = true;
          end;mw = Ew;O();
        end;Sw:Dropdown("Keep Rarities", nw, {}, Bw, true, nil, iw);Sw:Slider("Keep Min Value", 0, 0, 0, function (Sw)
          Tw = Sw > 0 and Sw or nil;O();
        end, "log", nil, nil, iw); local Sw = u[20];Sw.protect = function (Sw, nw)
          Sw = u[25]; if Sw.keepOn then
            if type(nw) ~= "table" then
              return false;
            elseif not (mw) then
              if not (Tw) then
                return false;
              end;
            end;
          else
            return false;
          end; local Sw, Bw, iw = e(nw), mw ~= nil; if Bw then
            nw = mw;iw = nw[Sw.r] == true;
          else
            iw = Bw;
          end;nw = iw or Tw ~= nil and Sw.v >= Tw; return nw;
        end;
      end);

      D("20_farm#4", function ()
        local Sw, mw, Tw = {Boss = "Fractured", Scrambled = "Scrambled", Enchanted = "Enchanted", Nitro = "Nitro", Spectral = "Spectral", Alien = "Abducted", DarkMatter = "Dark Matter", Thunderous = "Thunderous", Blacklisted = "Blacklisted", Copper = "Copper", GreatBloom = "Spirit Bloom", Maple = "Maple", Arctic = "Arctic", Frostbite = "Frostbite", Aurora = "Aurora", Wanted = "Wanted"}, {"Fractured", "Scrambled", "Enchanted", "Nitro", "Spectral", "Abducted", "Dark Matter", "Thunderous", "Blacklisted", "Copper", "Spirit Bloom", "Maple", "Arctic", "Frostbite", "Aurora", "Wanted"}, {};Tw.Fractured = U.fractured;Tw.Scrambled = U.scramble;Tw.Enchanted = U.essence;Tw.Nitro = U.nitro;Tw.Spectral = U.spectral;Tw.Abducted = "rbxassetid://99395515128275";Tw["Dark Matter"] = "rbxassetid://93377699933947";Tw.Blacklisted = "rbxassetid://110752639580758";Tw["Spirit Bloom"] = "rbxassetid://70859376044018";Tw.Arctic = "rbxassetid://119796579192511";Tw.Frostbite = "rbxassetid://128405260463736";Tw.Aurora = "rbxassetid://81294076004932";Tw.Wanted = "rbxassetid://130243271189082"; local function nw(Bw)
          if Tw[Bw] then
            return Tw[Bw];
          end; local iw, Cw, Fw = ipairs, {}, u[1];vm_append(Cw, 0, Fw.Character, I()); for Fw, Fw in iw(Cw) do
            for iw, iw in ipairs(Fw and Fw:GetChildren() or {}) do
              if iw:IsA("Tool") then
                if iw:GetAttribute("ItemType") == "MutationConsumable" then
                  if Sw[iw:GetAttribute("MutationId") or iw:GetAttribute("MutationTemplate") or "Boss"] == Bw then
                    if iw.TextureId ~= "" then
                      Tw[Bw] = iw.TextureId; return iw.TextureId;
                    end;
                  end;
                end;
              end;
            end;
          end;
        end; local Tw = {Boss = 10, Scrambled = 10, Nitro = 10, Enchanted = 100, Spectral = 25, Alien = 15, DarkMatter = 30, Thunderous = 100, Blacklisted = 25, Copper = 30, GreatBloom = 100, Maple = 10, Arctic = 100, Frostbite = 100, Aurora = 100, Wanted = 25};pcall(function ()
          local Bw, iw = h.Shared:FindFirstChild("BossMasteryFlags", true), h.Shared:FindFirstChild("ScrambleMutationFlags", true);Tw.Boss = require(Bw).MutationConsumableSuccessPercent:Get();Tw.Nitro = Tw.Boss;Tw.Scrambled = require(iw).SuccessPercent:Get(); for iw, Cw in next, require(h.Data.Items).ByMutationId, nil do
            Bw = Cw.SuccessPercent;Tw[iw] = tonumber(type(Bw) == "table" and Bw:Get() or Bw) or Tw[iw];
          end;
        end); local Bw = {}; for iw, Cw in next, Sw, nil do
          Bw[Cw] = iw;
        end; local iw, Cw = N(mw, nw, function (Fw)
          return Tw[Bw[Fw]] and Tw[Bw[Fw]] .. "% success";
        end); local Bw = {Arctic = true, Frostbite = true, Aurora = true }; local Fw = Hw({name = "Mutate", mover = true, gap = 1, pri = 3, soft = true, bad = {}});nw = hw["Auto Mutation"]; local Ew = R(nw, "Auto Mutate", "mutate", false, function (Vw)
          if not (Vw) then
            yw(Fw);
          end;
        end); local Vw, Jw = d("mst", nw:Text("Mutate Status", "Off", Ew)), {}; for ow in next, Sw, nil do
          Jw[ow] = true;
        end; local ow = nw:Dropdown("Mutations To Use", iw, mw, function (iw)
          for Pw, Mw in next, Sw, nil do
            Jw[Pw] = table.find(iw, Mw) ~= nil;
          end;
        end, true, nil, Ew);Cw(ow);task.delay(5, function ()
          local iw = "ChilliLibrary/SAE_alien.txt"; if u[56] and not (pcall(isfile, iw) and isfile(iw)) then
            local Pw = Jw.Alien; if if Pw then
              not Pw
            else
              next(Jw) then
                local Pw = table.clone(ow.Value or {});Pw[#Pw + 1] = "Abducted";l("addAlien", function ()
                  ow:Set(Pw);
                end);
              end;pcall(writefile, iw, "1");
            end;iw = "ChilliLibrary/SAE_darkmatter.txt"; if u[56] and not (pcall(isfile, iw) and isfile(iw)) then
              local Pw = Jw.DarkMatter; if if Pw then
                not Pw
              else
                next(Jw) then
                  local Pw = table.clone(ow.Value or {});Pw[#Pw + 1] = "Dark Matter";l("addDM", function ()
                    ow:Set(Pw);
                  end);
                end;pcall(writefile, iw, "1");
              end;iw = "ChilliLibrary/SAE_wanted.txt"; if u[56] and not (pcall(isfile, iw) and isfile(iw)) then
                local Pw = Jw.Wanted; if if Pw then
                  not Pw
                else
                  next(Jw) then
                    local Pw = table.clone(ow.Value or {});Pw[#Pw + 1] = "Wanted";l("addWanted", function ()
                      ow:Set(Pw);
                    end);
                  end;pcall(writefile, iw, "1");
                end;iw = "ChilliLibrary/SAE_storm.txt"; if u[56] and not (pcall(isfile, iw) and isfile(iw)) then
                  local Pw = table.clone(ow.Value or {}); for Mw in next, Bw, nil do
                    if not (table.find(Pw, Sw[Mw])) then
                      Pw[#Pw + 1] = Sw[Mw];
                    end;
                  end; if next(Jw) then
                    l("addStorm", function ()
                      ow:Set(Pw);
                    end);
                  end;pcall(writefile, iw, "1");
                end;
                end); local Bw, iw, ow = {}, {}, u[20]; local function Pw(Mw)
                  local Xw = u[20];Bw.rar = Xw.minRar(Mw);O();
                end;nw:Dropdown("Mutate Min Rarity", ow.RANY, "Any", Pw, false, "Only eggs of this rarity and above get mutated", Ew);nw:Slider("Mutate Min Value", 0, 0, 0, function (ow)
                  Bw.minV = ow > 0 and ow or nil;O();
                end, "log", nil, "Skip eggs worth less than this (0 = off)", Ew);mw = u[20]; local function ow(Mw)
                  local Xw = u[20];Bw.sp = Xw.names(Mw);O();
                end;nw:Dropdown("Mutate Target Eggs", mw.eggList, {}, ow, true, "Only mutate these eggs (empty = all)", Ew); local mw, ow = {["Highest Value"] = "Best value", ["Best Rarity"] = "Best rarity", ["Biggest Size"] = "Biggest"}, u[25];ow.mutFirst = "Best value";nw:Dropdown("Mutate Priority", {"Highest Value", "Best Rarity", "Biggest Size"}, "Highest Value", function (nw)
                  local ow = u[25];ow.mutFirst = mw[nw] or "Best value";
                end, false, "Which egg gets mutated first", Ew);Cw = u[20]; local mw = Cw.nostat; local function nw()
                  local Cw, Ew, ow, Mw, Xw, pw = {}, {Boss = 0, Scrambled = 0, Enchanted = 0, Nitro = 0, Spectral = 0, Alien = 0, DarkMatter = 0}, ipairs, {}, u[1], u[1];vm_append(Mw, 0, Xw.Character or (I()), pw.Character and (I())); for Xw, pw in ow(Mw) do
                    for ow, ow in ipairs(pw and pw:GetChildren() or {}) do
                      if ow:IsA("Tool") then
                        if ow:GetAttribute("ItemType") == "MutationConsumable" then
                          Xw = ow:GetAttribute("MutationId") or ow:GetAttribute("MutationTemplate") or "Boss";Cw[Xw] = Cw[Xw] or ow;Ew[Xw] = (Ew[Xw] or 0) + (tonumber(ow:GetAttribute("Uses")) or tonumber(ow.Name:match("%[X(%d+)%]")) or 1);
                        end;
                      end;
                    end;
                  end; return Cw, Ew;
                end;Pw = u[20];Pw.mutItems = nw; local Cw = Hw({name = "Bag", gap = 2, info = true });Cw.on = function ()
                  return jw("Farm");
                end;Cw.fn = function ()
                  local Cw, Cw = nw();Z("bag", mw, {Fractured = tostring(Cw.Boss), Scrambled = tostring(Cw.Scrambled), Enchanted = tostring(Cw.Enchanted), Nitro = tostring(Cw.Nitro), Spectral = tostring(Cw.Spectral), Abducted = tostring(Cw.Alien), ["Dark Matter"] = tostring(Cw.DarkMatter)});
                end; local function mw(Cw)
                  Cw = Cw or (nw()); if not (next(Cw)) then
                    Vw("No consumables in your bag"); return;
                  end; local Ew, ow, Pw = {}, pairs, table.pack(c()); for Mw, Xw in ow(vm_unpack(Pw)) do
                    local ow, pw = type(Xw) == "table" and Xw.Placement; if ow then
                      local ww = u[20];pw = not ww.reserved[Mw];
                    else
                      pw = ow;
                    end; if pw then
                      local pw, ww = e(Xw), false; for Xw, Xw in ipairs(pw.m) do
                        ww = ww or iw[Xw] == true;
                      end;ow = u[70]; if ow(Bw, pw) and not ww then
                        for Bw, iw in next, Cw, nil do
                          if Jw[Bw] then
                            if not (pw.ms[Bw]) then
                              if (Fw.bad[Mw .. Bw] or 0) < os.clock() then
                                pw.uid = Mw;pw.k = Bw;pw.tool = iw;Ew[#Ew + 1] = pw; break;
                              end;
                            end;
                          end;
                        end;
                      end;
                    end;
                  end; if #Ew == 0 then
                    Vw("Waiting  |  No egg to mutate"); return;
                  end;Vw(#Ew .. " egg(s) can be mutated");Pw = u[25]; return gw(Ew, Pw.mutFirst)[1];
                end; local gw = Hw({name = "MutateInfo", gap = 2, info = true });gw.on = function ()
                  return jw("Farm");
                end;gw.fn = function ()
                  mw();
                end;Fw.want = function ()
                  local gw = u[20]; local Bw = gw.mutPick; if Bw then
                    local iw, Cw = c()[Bw.uid], nw();gw = type(iw) == "table" and iw.Placement and e(iw); for iw, iw in ipairs(gw and Bw.ks or {}) do
                      if Cw[iw] then
                        if not (gw.ms[iw]) then
                          if (Fw.bad[Bw.uid .. iw] or 0) < os.clock() then
                            gw.uid, gw.k, gw.tool = Bw.uid, iw, Cw[iw];gw.pick = true; return gw;
                          end;
                        end;
                      end;
                    end;Cw = u[20];Cw.mutPick = nil;Fw.urgent = nil;Fw.soft = true;Vw(gw and "Done with " .. gw.n or "The chosen egg is gone");
                  end;Bw = u[25]; if not (Bw.mutate) then
                    return;
                  end;Bw = mw(nw()); if not Bw then
                    Fw.at = os.clock() + 5;
                  end; return Bw;
                end; local function gw(nw, Bw)
                  local iw, Cw = Ww(nw.uid), u[20]; local Ew = Cw.eggPos(nw.uid); if iw then
                  else
                    if Ew then
                      Vw("Going to " .. nw.n);Cw = u[28]; if not (uw(Ew + Cw(0, 3, 4), Bw)) then
                        return;
                      end; local Jw = iw; for ow = 1, 15, 1 do
                        Jw = Ww(nw.uid); if Jw then
                          break;
                        end;task.wait(0.2);
                      end;iw = Jw;
                    else
                    end;
                  end; if not (iw) then
                    Fw.bad[nw.uid .. nw.k] = os.clock() + 30; return Vw(nw.n .. " is not in your pen");
                  end;Cw = u[20]; if not (Cw.needBody()) then
                    return Vw("Turning visible to use " .. Sw[nw.k]);
                  end;Vw("Mutating " .. nw.n .. " with " .. Sw[nw.k]);Ew = u[11];Ew("Mutating " .. nw.n);Cw, Ew = u[28], iw:GetPivot().Position + u[28](0, 3, 4); if not (uw(Ew, Bw)) then
                    return;
                  end;Ew = u[8];Bw = Ew(); if Bw then
                    pcall(Bw.EquipTool, Bw, nw.tool);
                  end;Ew = u[1]; if nw.tool.Parent ~= Ew.Character then
                    pcall(function ()
                      local Ww;Ww, nw.tool.Parent = u[1], u[1].Character;
                    end);
                  end;task.wait(0.3); local Ww, iw = os.clock(), u[9]; local Cw, Ew = iw("RF/BossMastery/AskUseMutationConsumable", nw.uid); if Cw and type(Ew) == "table" and Ew.Success then
                    if Ew.Mutated then
                      Vw(nw.n .. " got " .. Sw[nw.k]);v("Mutated", nw.n .. " got " .. Sw[nw.k], "ok");
                    else
                      Vw(("%s roll missed on %s (%s%% chance)"):format(Sw[nw.k], nw.n, tostring(Tw[nw.k] or "?")));
                    end;
                  else
                    Fw.bad[nw.uid .. nw.k] = os.clock() + 600;Vw(("%s refused on %s: %s"):format(Sw[nw.k], nw.n, type(Ew) == "table" and tostring(Ew.Message or "no reason") or "no answer"));
                  end;task.wait(math.max(0, 1- (os.clock()- Ww))); if Bw then
                    pcall(Bw.UnequipTools, Bw);
                  end; return true;
                end;Fw.run = function (Ww, Sw)
                  if Ww.pick then
                    return gw(Ww, Sw);
                  end; local Tw; while Ww and (Sw()) do
                    Tw = gw(Ww, Sw);Ww = Tw and Sw() and mw();
                  end; return Tw;
                end;Fw.on = function ()
                  local Ww = u[25]; local Sw, mw = Ww.mutate; if Sw then
                    mw = Sw;
                  else
                    Ww = u[20];mw = Ww.mutPick ~= nil;
                  end; return mw;
                end;
                end);

      D("20_farm#5", function ()
        local Ww, Sw = Hw({name = "Treadmill", mover = true, gap = 2, pri = 9, soft = true }), u[20];Sw.treadT = R(hw["Auto Treadmill"], "Auto Treadmill", "tread", false, function (mw)
          if not (mw) then
            yw(Ww);
          end;
        end);R(hw["Admin Treadmill"], "Use Admin Treadmill", "adminTread", false, function (mw)
          if not (mw) then
            yw(Ww);
          end;
        end);R(hw["Auto Treadmill"], "Auto Watch Ads", "watchAds", false);Sw = u[20]; local mw, gw, Tw, nw, Bw = Sw.nostat, 0, 0, 0; local function iw()
          gw = os.clock(); local Cw = u[20];Cw.treadAt = gw;Cw = u[20]; if Cw.onAdmin then
            nw = 0;
          end;
        end; local Cw = Hw({name = "SpeedInfo", gap = 1, info = true });Cw.on = function ()
          return true;
        end;Cw.fn = function ()
          local Cw = u[67]; local Fw = Cw();Cw = Fw and tonumber(Fw.Money);Z("tst", mw, {["Speed power"] = Fw and P(Fw.SpeedPower) or "--", Cash = Cw and "$" .. P(Cw) or "--"});Fw = r("Speed"); if Fw then
            if Bw then
              if Fw > Bw then
                iw();
              end;
            end;
          end;Bw = Fw;
        end; local function r()
          local mw, Bw = workspace:FindFirstChild("AdminTreadmill"), u[25]; local Cw = Bw.adminTread and (mw or Gw()); if Cw then
            Bw = mw and (mw:FindFirstChild("Pad") or mw:FindFirstChildWhichIsA("BasePart", true)); local Fw, Ew = Bw and Bw.Position; if Fw then
              Ew = Fw;
            else
              local Fw = u[28];Ew = (Fw(540.05, 68.6, - 369.7));
            end; return Ew, true;
          end;mw = u[66];Cw, Bw = mw(), u[25]; local Fw, Ew = Bw.tread and Cw and Cw.PlotFolder:FindFirstChild("TreadmillBottom"); if Fw then
            mw = u[28];Ew = mw(Fw.Position.X, 72, Fw.Position.Z);
          else
            Ew = Fw;
          end; return Ew;
        end;Sw = u[39]; local mw, Bw = Sw:FindFirstChild("RE/Treadmill/SpeedGained"), u[39];Sw = Bw:FindFirstChild("RE/Treadmill/AssignedBeltShifted"); if mw then
          L(mw.OnClientEvent, iw);
        end; if Sw then
          L(Sw.OnClientEvent, function (Sw, mw, Bw, iw, Cw, Fw)
            Cw = u[20];iw, Bw = Cw.onAdmin, u[20];Bw.onAdmin = Sw ~= nil and Fw == true; if iw then
              Sw = u[20]; if not (Sw.onAdmin) then
                mw = u[25]; if not (mw.tread) then
                  if not (Gw()) then
                    task.spawn(u[9], "RF/Treadmill/AskDoff");
                  end;
                end;
              end;
            end;
          end);
        end;Ww.want = function ()
          local Sw = u[15]; local mw, Bw, iw = Sw(), r(); if mw then
            if not (Bw) then
              return;
            end;
          else
            return;
          end; if iw then
            Sw = u[20]; local iw = Sw.onAdmin; local Sw = (if iw then os.clock()- gw > 5 else
              not iw) and Bw or nil; return Sw;
            end; if mw.Anchored then
              return "wait";
            elseif os.clock()- gw < 3 then
              return "wait";
            end; return Bw;
          end;Ww.run = function (Sw, mw)
            local Bw, Bw = r(); if Bw then
              local r = u[20]; if r.onAdmin then
                nw += 1; if nw >= 3 then
                  local r = u[20]; if r.respawn then
                    nw = 0; local r = u[11];r("Admin treadmill will not take you, respawning", "warn");r = u[20]; return r.respawn();
                  end;
                end; local r = u[11];r("Admin treadmill speed is not going up, getting back on", "warn"); if not (u[13](mw)) then
                  return;
                end;
              end;
            end; local r = u[11];r(Bw and "Going to the admin treadmill" or "Going to the treadmill");r = u[28]; if not (uw(Sw + r(0, 1, 0), mw)) then
              return;
            end;r, Sw = u[20], u[20];r.hold = (Sw.hold or 0) + 1;Sw = os.clock() + (Bw and 2.5 or 3);gw = 0;r = false; while os.clock() < Sw and (mw()) and not r do
              if Bw then
                local nw = u[20];r = nw.onAdmin == true; if r then
                else
                  if os.clock() > Sw- 0.1 then
                    nw = u[9]; local iw, Cw, Fw = nw("RF/Treadmill/AskWearStill"); local Ew, Vw, Jw = iw and (Cw == true or type(Fw) == "string" and Fw:lower():find("already")) and true or false, u[20], u[20];Vw.onAdmin = Jw.onAdmin or Ew;r = Ew;
                  else
                  end;
                end; if not r then
                  nw = u[23];nw();
                end;
              else
                local nw = u[9]; local iw, Cw, Fw = nw("RF/Treadmill/AskWearStill");nw = u[15]; local Ew = nw();nw = Ew and Ew.Anchored or iw and (Cw == true or type(Fw) == "string" and Fw:lower():find("already"));r = nw or os.clock()- gw < 3; if not r then
                  task.wait(0.3);
                end;
              end;
            end;Sw = u[20];Sw.hold = Sw.hold- 1; if not (mw()) then
              Sw = u[13]; return Sw(function ()
                return true;
              end);
            end; if r then
              Tw = 0; if Bw then
                gw = os.clock();
              end;mw = u[11]; return mw(Bw and "Training on the admin treadmill" or "Training speed", "ok");
            end;Tw += 1; if Tw >= 2 then
              mw = u[20]; if mw.respawn then
                Tw = 0;Sw = u[11];Sw("Treadmill will not take you, respawning", "warn");r = u[20];r.respawn();
              end;
            end;
          end; local r = u[20];r.treadOn = function ()
            return Ww.on();
          end;Ww.on = function ()
            local r = u[25]; local Ww, Sw = r.tread; if Ww then
              Sw = Ww;
            else
              r = u[25];Sw = r.adminTread and (Gw() or workspace:FindFirstChild("AdminTreadmill") ~= nil);
            end; return Sw;
          end; local r, Ww = hw["Auto Progression"], {};R(r, "Auto Buy Trail", "trails", false);R(r, "Auto Upgrade Base", "upBase", false);R(r, "Auto Upgrade Treadmill", "upTread", false); local Gw = K.pre; function K.pre(Sw)
            if Gw then
              Gw(Sw);
            end; for Gw, Gw in next, Sw, nil do
              local Sw, mw = type(Gw) == "table" and Gw["Auto Progression"], type(Gw) == "table" and Gw["Auto Treadmill"]; if type(Sw) == "table" then
                if Sw["Auto Claim"] then
                  if not (Sw["Auto Claim Money"]) then
                    Sw["Auto Claim Money"] = Sw["Auto Claim"];
                  end;
                end;
              end; if type(Sw) == "table" then
                if type(mw) == "table" then
                  if Sw["Auto Watch Ads"] ~= nil then
                    if mw["Auto Watch Ads"] == nil then
                      mw["Auto Watch Ads"] = Sw["Auto Watch Ads"];
                    end;
                  end;
                end;
              end;
            end;
          end;R(r, "Auto Claim Money", "claimCash", false, function (Gw)
            Ww[1] = Gw;Gw = u[25];Gw.claimIndex = Ww[1] or Ww[2];
          end);r:Toggle("Auto Claim Index", false, function (r)
            Ww[2] = r;r = u[25];r.claimIndex = Ww[1] or Ww[2];
          end);task.spawn(function ()
            local r, Ww = game:GetService("AdService"), {egg = 0, cash = 0}; local function Gw()
              local Sw, mw = pcall(r.GetAdAvailabilityNowAsync, r, Enum.AdFormat.RewardedVideo); return Sw and mw and mw.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable;
            end; local function r(Sw, mw)
              local gw; local Tw, nw, Bw = Sw.OnClientEvent:Connect(function (iw)
                gw = iw == nil and true or iw;
              end), pcall(mw), os.clock(); while true do
                mw, Sw = nw and gw == nil and u[56]; if mw then
                  local iw = u[25];Sw = iw.watchAds;
                else
                  Sw = mw;
                end; if not (Sw and os.clock()- Bw < 120) then
                  break;
                end;task.wait(0.2);
              end;Tw:Disconnect();Tw = nw and gw; return Tw;
            end; while true do
              local Sw = u[56]; if not Sw then
                break;
              end;task.wait(3);Sw = u[25]; if Sw.watchAds and Gw() then
                local Sw, mw = os.clock(), h:FindFirstChild("AdEggBoostRemotes"); local gw = mw and (mw:FindFirstChild("AskAdGrowthBoost")); local Tw = mw and (mw:FindFirstChild("AdGrowthBoostResult")); if gw and Tw then
                  if Sw >= Ww.egg then
                    mw = r(Tw, function ()
                      local nw, Bw = gw:InvokeServer(); if nw == false then
                        error(tostring(Bw));
                      end;
                    end);Ww.egg = os.clock() + (type(mw) == "table" and mw.completed == true and 30 or 120); if type(mw) == "table" then
                      if mw.completed == true then
                        v("Ads", "Egg growth +5 min", "ok");
                      end;
                    end;
                  end;
                end;mw = workspace:FindFirstChild("RVBillboard_Cash_Reward");Sw = mw and (mw:FindFirstChild("Remotes")); local gw = Sw and (Sw:FindFirstChild("ShowAd"));mw, Tw = Sw and (Sw:FindFirstChild("AdResult")), u[25]; if Tw.watchAds then
                  if gw then
                    if mw then
                      if os.clock() >= Ww.cash then
                        if Gw() then
                          Sw = r(mw, function ()
                            gw:FireServer();
                          end);Ww.cash = os.clock() + (Sw and 30 or 120); if Sw then
                            v("Ads", "Cash ad watched", "ok");
                          end;
                        end;
                      end;
                    end;
                  end;
                end;
              end;
            end;
          end); local r = Hw({name = "Progress", gap = 5, fail = {}});r.on = function ()
            local Ww = u[25]; local Gw, Sw = Ww.claimCash; if Gw then
              Sw = Gw;
            else
              Ww = u[25];Sw = Ww.claimIndex;
            end;Ww = nil; if Sw then
              Ww = Sw;
            else
              Gw = u[25];Ww = Gw.upBase;
            end;Sw = nil; if Ww then
              Sw = Ww;
            else
              Gw = u[25];Sw = Gw.upTread;
            end;Gw = nil; if Sw then
              Gw = Sw;
            else
              Ww = u[25];Gw = Ww.trails;
            end; return Gw;
          end; local Ww = {{"LimitedEgg", "GravityDisruptor", "LimitedEgg", "MechaReroll"}, {"BrainrotEgg", "BeeLauncher", "BrainrotEgg"}, {"MonsterEgg", "BeeLauncher", "MonsterEgg", "Mecha"}};r.fn = function ()
            local Gw = u[67]; local Sw = Gw(); if not (Sw) then
              return;
            end; local mw, gw = tonumber(Sw.Money) or 0, u[25]; if gw.claimCash then
              Gw = u[9]; local Tw, nw = Gw("RF/AwayEarnings/FetchSummary"); if Tw then
                if type(nw) == "table" then
                  local Tw = tonumber(nw.ClaimableAmount); if Tw then
                    if Tw > 0 then
                      local Tw = u[9];Tw("RF/AwayEarnings/AskCollect", {Kind = "Claim"});
                    end;
                  end;
                end;
              end;
            end;gw = u[25]; if gw.claimIndex then
              local Tw, nw, Bw = type(Sw.Index) == "table" and Sw.Index or {}, type(Sw.IndexClaimedCategories) == "table" and Sw.IndexClaimedCategories or {}, next; for iw, Cw in Bw, Tw, nil do
                if Cw == true then
                  if nw[iw] ~= true then
                    Gw = u[9];Gw("RF/Codex/AskRedeemAll"); break;
                  end;
                end;
              end;Bw, nw = type(Sw.GearInventory) == "table" and Sw.GearInventory or {}, ipairs; for iw, Cw in nw(Ww) do
                if (r.fail[Cw[1]] or 0) < os.clock() and (tonumber(Bw[Cw[2]]) or 0) <= 0 then
                  iw = h.Data:FindFirstChild(Cw[3]); local Ww, nw = pcall(require, iw); local Bw, iw = true, false; if Ww then
                    if type(nw) == "table" then
                      local Ww, Fw, Ew, Vw = ipairs, {}, nw.Entries, Cw[4] and (nw[Cw[4] .. "Entries"] or type(nw[Cw[4]]) == "table" and nw[Cw[4]].Entries);vm_append(Fw, 0, Ew, Vw);Vw, Ew = iw, Bw; for nw, nw in Ww(Fw) do
                        for Ww, Ww in ipairs(type(nw) == "table" and nw or {}) do
                          Vw, Ew = true, if Tw[Ww.AssetId] then Ew else false;
                        end;
                      end; if Vw then
                        if Ew then
                          r.fail[Cw[1]] = os.clock() + 60;Fw = u[9];Fw("RF/Codex/AskRedeemLimitedEgg", Cw[1]);
                        end;
                      end;
                    end;
                  end;
                end;
              end;
            end;gw = u[25]; if gw.upBase then
              Gw = u[34]; local Ww, Tw = Gw.Bases, tonumber(Sw.BaseUpgradeLevel) or 1; local nw, Bw = Ww and Ww.BASES and Ww.BASES[Tw + 1], u[22];Ww = Bw("Bases", "GetMaxBaseLevel"); if nw then
                if mw >= (tonumber(nw.Cost) or 1 / 0) then
                  if Ww then
                    if Tw < Ww then
                      n("RE/Homestead/AskBaseTierRaise"); return;
                    end;
                  else
                    n("RE/Homestead/AskBaseTierRaise"); return;
                  end;
                end;
              end;
            end;Gw = u[25]; if Gw.upTread then
              gw = u[22]; local Ww = gw("Tread", "GetByUpgradeLevel", (tonumber(Sw.TreadmillUpgradeLevel) or 0) + 1); if type(Ww) == "table" then
                if Ww._id then
                  if mw >= (tonumber(Ww.Price) or 1 / 0) then
                    local Tw = u[9];Tw("RF/Treadmill/AskTierRaise", Ww._id); return;
                  end;
                end;
              end;
            end;gw = u[25]; if gw.trails then
              local Ww, gw, Tw = type(Sw.TrailInventory) == "table" and Sw.TrailInventory or {}, next, u[34]; local Sw, nw = Tw.Trails; if Sw then
                Tw = u[34];nw = Tw.Trails.Directory;
              else
                nw = Sw;
              end;Tw = nil; for Sw, Bw in gw, nw or {}, nil do
                Gw = type(Bw) == "table" and tonumber(Bw.Price);Sw = type(Bw) == "table" and Bw._id or Sw;Tw = if Gw then if Gw <= mw then
                  if Ww[Sw] ~= true then
                    if r.fail[Sw] then
                      Tw
                    else
                      if Tw then
                        if Gw < Tw[2] then
                          {Sw, Gw}
                        else
                          Tw
                        else
                          {Sw, Gw}
                        else
                          Tw
                        else
                          Tw
                        else
                          Tw;
                        end; if Tw then
                          nw = u[75]; if not (nw("RF/Trailwear/AskPurchase", Tw[1])) then
                            r.fail[Tw[1]] = true;
                          end;
                        end;
                      end;
                    end;
                  end);
                  u[68] = function (r, Ww)
                    local Gw, Sw, mw, gw = X(r), s(), {}, {};
                    for s, Tw in next, type(r.Inventory) == "table" and r.Inventory or {}, nil do
                      if type(Tw) == "table" then
                        if not (Tw.InFuse) then
                          if not (Tw.IsFavorite) then
                            if not (Gw[s]) then
                              local nw = e(Tw);
                              nw.uid = s;
                              mw[#mw + 1] = nw;
                            end;
                          end;
                        end;
                      end;
                    end;
                    Gw, r = pairs, Ww and {} or c();
                    for s, Tw in Gw(r) do
                      if type(Tw) == "table" then
                        if not (Tw.Placement) then
                          if s ~= Sw then
                            Ww = u[20];
                            if not (Ww.reserved[s]) then
                              local r = u[20];
                              if not (r.protect(s, Tw)) then
                                local r = e(Tw);
                                r.uid = s;
                                gw[#gw + 1] = r;
                              end;
                            end;
                          end;
                        end;
                      end;
                    end;
                    return mw, gw;
                  end;

      D("20_farm#6", function ()
        local r, s, Ww = Hw({name = "Sell", gap = 5, info = true }), hw["Auto Sell"], {"Rarity Only", "Value Only", "Rarity And Value", "Rarity Or Value"}; local function Gw(Sw, mw, gw, Tw)
          local nw = {rule = "Rarity And Value", mx = gw}; local Bw, iw = s:Text(Sw .. " Sell Preview", Sw .. " matches  -  0 " .. Sw:lower() .. "s"), R(s, "Auto Sell " .. Sw, mw, false, nil, Tw);s:Button("Sell " .. Sw .. "s Now", "Sell", function ()
            task.spawn(function ()
              local Cw = u[20]; local Fw, Ew = Cw.sellRun(mw == "sellPets" and "pets" or "eggs");v("Sold", (mw == "sellPets" and Fw or Ew) .. " " .. Sw:lower() .. "(s)");
            end);
          end, Sw == "Egg" and "Sell matching eggs once" or nil, "Sold!", iw); local Cw, Fw = Sw .. " Rule", function (Ew)
            nw.rule = Ew;
          end;s:Dropdown("Sell " .. Cw, Ww, "Rarity And Value", Fw, false, "Which checks must pass to sell", iw);Tw, Cw = Sw .. " Max Rarity", u[20]; local Ww, Ew = Cw.RNUM, u[20];Cw, Fw = Ew.RNUM[gw]; if Cw then
            Fw = Cw;
          else
            Ew = u[20];Fw = Ew.RNUM[1];
          end; local function Vw(Jw)
            local ow = u[20];nw.mx = ow.RIDX[Jw] or gw;
          end;Cw = Sw:lower() .. "s at or below this rarity";s:Dropdown(Tw, Ww, Fw, Vw, false, "Sell " .. Cw, iw);s:Slider(Sw .. " Sell Value", 0, 0, 0, function (gw)
            nw.v = gw;
          end, "log", nil, "Sell " .. Sw:lower() .. "s worth less than this (0 = off)", iw);R(s, "Keep Mutated " .. Sw .. "s", mw .. "Keep", Sw ~= "Egg", nil, "Never sell mutated " .. Sw:lower() .. "s", iw);Vw, Tw, Ew, Ww, Cw = "Blacklist Sell " .. Sw .. "s", u[20], u[20].eggList, function (mw)
            local gw = u[20];nw.no = gw.names(mw);
          end, Sw:lower() .. "s are never sold";s:Dropdown(Vw, Ew, {}, Ww, true, "These " .. Cw, iw); return nw, Bw;
        end; local s, Ww = Gw("Pet", "sellPets", 3); local Sw, mw = Gw("Egg", "sellEggs", 7, "Sell bag eggs matching the rules below"); local function gw(Tw, nw, Bw)
          local iw, Cw = {}, ipairs; for Fw, Ew in Cw(Tw) do
            local Tw, Cw = Ew.r <= (nw.mx or 0), (nw.v or 0) > 0 and Ew.v < nw.v;Fw = nw.rule == "Value Only" and Cw or nw.rule == "Rarity And Value" and Tw and (Cw or (nw.v or 0) <= 0) or nw.rule == "Rarity Or Value" and (Tw or Cw) or nw.rule == "Rarity Only" and Tw; if Fw then
              if not (nw.no and nw.no[Ew.n]) then
                Cw = u[25]; if Cw[Bw] then
                  if not (#Ew.m > 0) then
                    iw[#iw + 1] = Ew.uid;
                  end;
                else
                  iw[#iw + 1] = Ew.uid;
                end;
              end;
            end;
          end; return iw;
        end; local function Tw(nw)
          local Bw = u[67]; local iw = Bw(); if not (iw) then
            return 0, 0;
          end;Bw = u[68]; local Cw, Fw = Bw(iw); local Ew, Vw = gw(Cw, s, "sellPetsKeep"), gw(Fw, Sw, "sellEggsKeep"); local s = #Ew; local Sw, gw, Jw, ow = #Vw, 0, 0;Fw = c();pcall(function ()
            ow = require(h.Shared.Util.AssetItems);
          end); for Pw, Mw in ipairs(Ew) do
            Pw = iw.Inventory[Mw];Cw, Bw = pcall(ow.SalePrice, Pw);gw += Cw and tonumber(Bw) or e(Pw).v * 100;
          end;Cw = ipairs; for ow, Pw in Cw(Vw) do
            iw, ow, Bw = u[34], pcall(u[34].Rec.SellPrice, Fw[Pw]);Jw += ow and tonumber(Bw) or 0;
          end; local function Bw(iw)
            local ow = {"", "K", "M", "B", "T", "Qa", "Qi"}; local Pw = 1; while math.abs(iw) >= 1000 and Pw < #ow do
              iw, Pw = iw / 1000, Pw + 1;
            end; return (Pw == 1 and "$%.0f%s" or "$%.2f%s"):format(iw, ow[Pw]);
          end;l("sellTx", function ()
            Ww:Set(("Pet matches  -  %d pets for %s"):format(s, Bw(gw)));mw:Set(("Egg matches  -  %d eggs for %s"):format(Sw, Bw(Jw)));
          end); if nw then
            if nw == "pets" then
              Vw = {};
            else
              Ew = {};
            end;
          else
            Cw, Fw = u[25], u[25];Ew, Vw = if Cw.sellPets then Ew else
              {}, if Fw.sellEggs then Vw else
                {};
              end; for s = 1, math.max(#Ew, #Vw), 50 do
                n("RE/PetSatchel/SellSelection", {Eggs = {table.unpack(Vw, s, math.min(s + 49, #Vw))}, Assets = {table.unpack(Ew, s, math.min(s + 49, #Ew))}});task.wait(0.3);
              end; return #Ew, #Vw;
            end;r.on = function ()
              local s = u[25]; local Ww, Sw = s.sellPets; if Ww then
                Sw = Ww;
              else
                s = u[25];Sw = s.sellEggs;
              end; return Sw or (jw("Farm"));
            end;r.fn = Tw;Gw = u[20];Gw.sellRun = Tw;
          end);

      D("20_farm#7", function ()
        local r = Hw({name = "Favorite", gap = 3, pend = {}}); local s = hw["Auto Favorite"]; local Ww, Gw, Sw = d("favTx", s:Text("Favorite Preview", "Favorite matches  -  0 pets")), {}, {}; local mw = R(s, "Auto Favorite Pet", "fav", false, nil, "Favorite pets matching the rules below");s:Button("Favorite Pets Now", "Favorite", function ()
          local gw = u[20];gw.favNow = "rules";r.at = 0;
        end, "Favorite matching pets once", "Done!", mw); local gw = u[25];gw.favMatch = "All picked rules";s:Dropdown("Favorite Rule", {"Match Any", "Match All"}, "Match All", function (gw)
          local Tw = u[25];Tw.favMatch = gw == "Match Any" and "Any picked rule" or "All picked rules";
        end, false, "Pass any check or all checks", mw); local gw, Tw = {"Off"}, u[20]; for nw, nw in ipairs(Tw.RNUM) do
          gw[#gw + 1] = nw;
        end;s:Dropdown("Favorite Min Rarity", gw, "Off", function (nw)
          local Bw = u[20];Gw.rar = Bw.minRar(nw);
        end, false, "Favorite pets of the chosen rarity and every rarity above it (Off = skip)", mw);gw = {"Any Mutation"}; for nw = 2, #z, 1 do
          gw[#gw + 1] = z[nw];
        end; local function z(nw)
          Gw.any = table.find(nw, "Any Mutation") ~= nil;Gw.mut = Y(nw, k); if Gw.mut then
            Gw.mut["Any Mutation"] = nil; if not (next(Gw.mut)) then
              Gw.mut = nil;
            end;
          end;
        end;s:Dropdown("Favorite Mutations", gw, {}, z, true, "Mutation check (empty = skip)", mw);s:Slider("Min Favorite Value", 0, 0, 0, function (k)
          Gw.minV = k > 0 and k or nil;
        end, "log", nil, "Value check (0 = skip)", mw);z = u[20];Tw, gw = z.eggList, function (z)
          local k = u[20];Sw = k.names(z) or {};
        end;s:Dropdown("Always Favorite Species", Tw, {}, gw, true, "Always favorite these species", mw);R(s, "Auto Favorite Equipped", "favEq", false, nil, "Keep equipped pets favorited");R(s, "Auto Unfavorite Equipped", "unfav", false, nil, "Unfavorite equipped pets not in the rules");s:Button("Favorite Equipped Now", "Favorite", function ()
          local z = u[20];z.favNow = "eq";r.at = 0;
        end, "Favorite all equipped pets once", "Done!");s:Button("Unfavorite Equipped Now", "Unfavorite", function ()
          local z = u[20];z.favNow = "uneq";r.at = 0;
        end, "Unfavorite all equipped pets once", "Done!");r.on = function ()
          local z = u[25]; local s, k = z.fav; if s then
            k = s;
          else
            z = u[25];k = z.favEq;
          end;z = nil; if k then
            z = k;
          else
            s = u[25];z = s.unfav;
          end;k = nil; if z then
            k = z;
          else
            s = u[20];k = s.favNow ~= nil;
          end; return k or (jw("Farm"));
        end; local function z(s)
          local k, mw, gw = Sw, s.n; if mw then
            gw = mw;
          else
            local Tw = u[74];gw = Tw(s.cat);
          end; if k[gw] then
            return true;
          end;mw, gw = 0, 0; if Gw.rar then
            mw, gw = 1, gw + (Gw.rar[s.r] and 1 or 0);
          else
          end; if Gw.mut or Gw.any then
            mw += 1; local Tw, nw = Gw.any and #s.m > 0; if Tw then
              nw = Tw;
            else
              k = Gw.mut; if k then
                local Tw = u[70];nw = Tw({mut = Gw.mut}, s);
              else
                nw = k;
              end;
            end;gw = gw + (nw and 1 or 0);
          else
          end;k = Gw.minV; if k then
            if k > 0 then
              local Tw, nw = mw + 1, gw + (s.v >= Gw.minV and 1 or 0);mw, gw = Tw, nw;
            else
            end;
          else
          end;s, k = mw > 0; if s then
            local Tw = u[25];k = Tw.favMatch == "Any picked rule" and gw > 0 or gw == mw;
          else
            k = s;
          end; return k;
        end;r.fn = function ()
          local s = u[67]; local k = s(); if not (k) then
            return;
          end; local mw, gw, Tw = X(k), Gw.rar or Gw.mut or Gw.any or (Gw.minV or 0) > 0 or next(Sw) ~= nil, u[20]; local Gw, Sw = Tw.favNow, u[20];Sw.favNow = nil; local nw, Bw, iw, Cw, Fw, Ew = next, type(k.Inventory) == "table" and k.Inventory or {}, 0, 0, 0, 0; for Vw, Jw in nw, Bw, nil do
            if type(Jw) == "table" then
              if z(e(Jw)) then
                Sw = iw + 1;iw, Cw = Sw, if Jw.IsFavorite then Cw else
                  Cw + 1;
                else
                end;
              else
              end;Fw = if type(Jw) == "table" then if Jw.IsFavorite then
                Fw + 1
              else
                Fw
              else
                Fw; if Ew >= 25 then
                  break;
                end; if type(Jw) == "table" then
                  if (r.pend[Vw] or 0) < os.clock() then
                    Tw = u[25];k, s = (Tw.favEq or Gw == "eq") and mw[Vw]; if k then
                      s = k;
                    else
                      local k = u[25]; local Sw, Tw = k.fav; if Sw then
                        Tw = Sw;
                      else
                        k = u[25];Tw = k.unfav;
                      end;s = (Tw or Gw == "rules") and z(e(Jw));
                    end; local z; local k = Jw.IsFavorite; local Sw, Tw = not k; if k then
                      Tw = Sw;
                    else
                      local nw = u[25]; local Bw = (nw.favEq or Gw == "eq") and mw[Vw]; if Bw then
                        Tw = Bw;
                      else
                        nw = u[25];Tw = (nw.fav or Gw == "rules") and s;
                      end;
                    end; if Tw then
                      z = true;
                    else
                      if Jw.IsFavorite then
                        if mw[Vw] then
                          if Gw == "uneq" then
                            z = false;
                          else
                            Sw = u[25];z = if Sw.unfav then if gw then
                              if s then
                                z
                              else
                                false
                              else
                                z
                              else
                                z;
                              end;
                            else
                            end; else
                            end;
                          end; if z ~= nil then
                            k = Ew + 1;r.pend[Vw] = os.clock() + 4;n("RE/PetSatchel/WriteFavourite", Vw, z);task.wait(0.12);Ew = k;
                          else
                          end;
                        else
                        end;
                      else
                      end;
                    end;Ww(("Favorite matches  -  %d pets, %d to mark  |  %d favorited"):format(iw, Cw, Fw));
                  end;
                end);

      D("20_farm#8", function ()
        local r = {}; local z = Hw({name = "Fuse", gap = 2, bad = {}, info = true });r[69] = z; local z = hw["Auto Fuse Machine"]; local s = d("fuseTx", z:Text("Fuse Preview", "Fuse status unknown"));r[73] = s; local s, k, Ww, Gw = R(z, "Auto Fuse Machine", "fuse", false, nil, "Fuse 3 same pets into an egg, nonstop"), {["Lowest Rarity First"] = "Lowest rarity", ["Highest Rarity First"] = "Highest rarity", ["Most Copies First"] = "Most copies", ["Lowest Value First"] = "Lowest value"}, u[25], u[25];Ww.fuseFirst = "Lowest rarity";Gw.fuseUse = "Lowest value first";z:Dropdown("Fuse Priority Mode", {"Lowest Rarity First", "Highest Rarity First", "Most Copies First", "Lowest Value First"}, "Lowest Rarity First", function (Ww)
          local Gw = u[25];Gw.fuseFirst = k[Ww] or "Lowest rarity";
        end, false, nil, s);z:Dropdown("Pets To Use", {"Lowest To Highest", "Highest To Lowest"}, "Lowest To Highest", function (k)
          local Ww = u[25];Ww.fuseUse = k == "Highest To Lowest" and "Highest value first" or "Lowest value first";
        end, false, nil, s); local k, Ww, Gw = {}, u[20];r[71] = k;Gw, r[71].rar = u[20], Ww.maxRar(u[20].RNUM[6]);Ww = u[20]; local k, Gw, Gw, Sw = Ww.RNUM, u[20], u[20].RNUM, function (Ww)
          local mw, gw = r[71], u[20];mw.rar = gw.maxRar(Ww);
        end;z:Dropdown("Max Rarity to Fuse", k, Gw[6], Sw, false, nil, s);Gw = u[20]; local function k(Ww)
          local Sw, mw = r[71], u[20];Sw.sp = mw.names(Ww);
        end;z:Dropdown("Specific Species to Fuse", Gw.eggList, {}, k, true, "Only fuse these species (empty = all)", s);R(z, "Skip Mutated Pets", "fuseKeep", true, nil, nil, s);R(z, "Eject Incomplete Slots", "fuseEject", true, nil, "Take out pets that can't make a set", s); local z = {["Lowest rarity"] = function (s)
          return - s.r * 1000 + #s;
        end, ["Highest rarity"] = function (s)
          return s.r * 1000 + #s;
        end, ["Most copies"] = function (s)
          return #s;
        end, ["Lowest value"] = function (s)
          return - s.v;
        end };r[72] = z;r[69].on = function ()
          local z = u[25]; return z.fuse or jw("Farm");
        end;r[69].fn = q:Hf(21, 22, {[67] = u, [25] = u, [20] = u, [9] = u, [68] = u, [69] = r, [70] = u, [71] = r, [72] = r, [73] = r, [74] = u, [22] = u, [75] = u}, H, y, nil);
      end);

      D("21_eggs#1", function ()
        local H = Color3.fromRGB; local r = UDim2.fromScale; local z = UDim2.fromOffset; local s = Vector2.new; local k = UDim2.new; local Ww = UDim.new; local Gw = ColorSequence.new; local Sw = math.max; local mw, gw, Tw = math.floor, Enum, u[20]; local nw = Tw.PS; local Tw = Color3.new(1, 1, 1); local Bw; local iw, Cw, Fw = true; local Ew, Vw = nw.Seq, nw.FormatRate; local Jw = nw.FormatWeight; local ow = nw.Income; local Pw = nw.AssetInfo; local Mw = Hw({name = "GoTo", mover = true, gap = 0.5, pri = 0, soft = true });Mw.on = function ()
          local Xw = Bw; return Xw ~= nil;
        end;Mw.want = function ()
          local Xw = Bw; return Xw;
        end;Mw.run = function (Mw, Xw)
          local pw = u[28];uw(Mw + pw(0, 3, 4), Xw);Bw = nil;
        end; local function uw(Mw)
          return type(Mw) == "table" and Mw or {};
        end; local function Mw(Xw, pw, ww, ew, vw, bw)
          return Gw(H(Xw, pw, ww), H(ew, vw, bw));
        end; local function Xw(pw)
          return {TextScale = 0.84, LineHeight = 1.1, MinLines = 16, MaxLines = pw, BackgroundTransparency = 0.5, ScrollBarColor = H(170, 174, 184), TextColor = Tw, TextStrokeTransparency = 0.7};
        end; do
          local pw = Color3.new(0, 0, 0); local ww = H(18, 18, 26); local ew = H(214, 218, 236); local vw = H(62, 64, 84); local bw = Gw(Tw); local Uw = Mw(170, 255, 140, 40, 230, 90); local Iw = gw.TextXAlignment.Left; local rw = gw.TextTruncate.None; local cw = gw.AutomaticSize.X; local zw = gw.AutomaticSize.Y; local Yw, tw, sw = gw.SortOrder.LayoutOrder, {"Value", "Rarity", "Time Left"}, {};vm_append(sw, 0, {"All", "ALL", Mw(255, 255, 255, 176, 188, 220)}, {"Ready", "READY", Mw(170, 255, 150, 40, 220, 90)}, {"Growing", "GROWING", Mw(255, 232, 150, 255, 150, 40)}, {"Inventory", "IN BAG", Mw(180, 232, 255, 70, 160, 255)}); local kw = {};kw.Ready = {Mw(170, 255, 150, 30, 205, 85), "HATCH NOW"};kw.Growing = {Mw(255, 225, 120, 255, 130, 40), "FLY TO EGG"};kw.Inventory = {Mw(160, 225, 255, 60, 140, 255), "HOLD EGG"}; local Kw, lw = Ew(0, 255, 110, 110, 0.2, 255, 190, 90, 0.4, 255, 245, 110, 0.6, 120, 255, 150, 0.8, 110, 200, 255, 1, 200, 120, 255), {};lw.Golden = Mw(255, 246, 170, 255, 184, 0);lw.Silver = Mw(255, 255, 255, 160, 176, 200);lw.Sakura = Mw(255, 214, 236, 255, 110, 190);lw.GreatBloom = Mw(205, 255, 230, 60, 225, 150);lw.Boss = Mw(255, 190, 190, 255, 70, 70);lw.Monstrous = Mw(228, 204, 255, 150, 90, 255);lw.Scrambled = Mw(215, 255, 160, 40, 215, 170);lw.Rainbow = Kw;lw.Prismatic = Kw; local Kw, dw = Mw(215, 245, 255, 80, 190, 255), {};dw.ETERNAL = Ew(0, 196, 222, 255, 0.45, 246, 242, 255, 1, 214, 180, 255);dw.SECRET = Ew(0, 240, 243, 250, 0.3, 120, 128, 146, 0.52, 30, 32, 42, 0.74, 110, 118, 136, 1, 248, 250, 255); local Zw = Mw(255, 255, 255, 236, 240, 248); local Ow = Mw(255, 244, 190, 255, 196, 60); local Rw, aw = Mw(235, 250, 255, 110, 200, 255), {};aw.Sort = tw[1];aw.Spot = true;aw.Filter = "All"; local Nw, _w, qn, Hn, yn, Wn, un, An, Gn, fn, hn, xn, Dn, jn, Sn, Qn, mn, Ln, gn, Tn, nn, Bn, Cn, Fn = {}, {}, {}, {}, {}, 0, false, 0, 0, 0, 0; local function En(Vn, Jn)
            T("UICorner", {Parent = Vn, CornerRadius = Ww(Jn, 0)}); return Vn;
          end; local function Vn(Jn, on, Pn, Mn)
            return T("UIStroke", {Parent = Jn, Color = on, Thickness = Pn, Transparency = Mn or 0, ApplyStrokeMode = gw.ApplyStrokeMode.Border});
          end; local function Jn(on, Pn, Mn)
            return T("UIGradient", {Parent = on, Color = Pn, Rotation = Mn or 90});
          end; local function on(Pn, Mn, Xn, pn, wn, en, vn, bn)
            bn = bn or {};bn.Parent, bn.BackgroundTransparency, bn.Position, bn.Size = Pn, Xn or 0, r(pn, wn), r(en, vn); if Mn then
              bn.BackgroundColor3 = Mn;bn.BorderSizePixel = 0;
            end; return T("Frame", bn);
          end; local function Pn(Mn, Xn, pn, wn, en, vn, bn, Un, In)
            In = In or {};In.Parent, In.AnchorPoint, In.BackgroundTransparency, In.Position, In.Size, In.ScaleType = Mn, s(Xn, pn), 1, r(wn, en), r(vn, bn), In.ScaleType or gw.ScaleType.Fit;In.Image = Un; return T("ImageLabel", In);
          end; local function Mn(Xn, pn)
            pn.Parent = Xn;pn.AutoButtonColor = false;pn.Text = ""; return T("TextButton", pn);
          end; local function Xn(pn, wn, en, vn, bn, Un)
            local In = T("TextLabel", {Parent = pn, BackgroundTransparency = 1, TextColor3 = Tw, TextTruncate = gw.TextTruncate.AtEnd, Text = "", FontFace = nw.RarityFont, Position = r(wn, en), Size = r(vn, bn)}); for pn, wn in next, Un or {}, nil do
              In[pn] = wn;
            end;T("UIStroke", {Parent = In, Thickness = 1.5}); return In;
          end; local function pn(wn, en, vn)
            return T("UIListLayout", {Parent = wn, FillDirection = gw.FillDirection.Horizontal, VerticalAlignment = en and gw.VerticalAlignment.Center, HorizontalAlignment = vn, SortOrder = Yw, Padding = en and Ww(0, en)});
          end; local function wn(en, vn)
            if en.Text ~= vn then
              en.Text = vn;
            end;
          end; local function en(vn, bn)
            if vn.Visible ~= bn then
              vn.Visible = bn;
            end;
          end; local function vn(bn, Un)
            Un = Sw(6, mw(Un + 0.5)); if bn.TextSize ~= Un then
              bn.TextSize = Un;bn:FindFirstChildOfClass("UIStroke").Thickness = Sw(1, Un * 0.09);
            end; if bn.AutomaticSize == gw.AutomaticSize.None then
              local In = bn:FindFirstChildOfClass("UITextSizeConstraint"); if In then
              else
                In = T("UITextSizeConstraint", {Parent = bn, MinTextSize = 1});bn.TextScaled = true;
              end; if In.MaxTextSize ~= Un then
                In.MaxTextSize = Un;
              end;
            end;
          end; local function bn(Un, In)
            for rn = 1, #In, 2 do
              vn(In[rn], Un * In[rn + 1]);
            end;
          end; local function Un(In)
            if Hn[In] == nil then
              Hn[In] = false;pcall(function ()
                local rn = h.Assets.UI.RarityGradients:FindFirstChild(In); local cn = rn and (rn:IsA("UIGradient") and rn or rn:FindFirstChildWhichIsA("UIGradient", true)); if cn then
                  Hn[In] = cn.Color;
                end;
              end);
            end; return Hn[In];
          end; local function Hn(In, rn)
            local cn, zn = Un(rn), In:FindFirstChild("EdgePaint"); if not (cn) then
              if zn then
                zn:Destroy();
              end;In.Color = vw; return;
            end;In.Color = Tw;In.Transparency = 0;(zn or T("UIGradient", {Parent = In, Name = "EdgePaint", Rotation = 45})).Color = cn;
          end; local function Un(In, rn, cn)
            local zn = In:FindFirstChild("RarityPaint"); if zn then
              zn:Destroy();
            end;T("UIGradient", {Parent = In, Name = "RarityPaint", Color = rn, Rotation = cn});
          end; local function In(rn)
            local cn = dw[rn.Up] or rn.Tint; if cn then
              return cn;
            end; local dw, cn, zn, Yn = rn.Gradient, {}, {}, {}; if dw and (dw:IsA("UIGradient")) then
              for tn, sn in ipairs(dw.Color.Keypoints) do
                tn = sn.Value; if tn.R * 0.299 + tn.G * 0.587 + tn.B * 0.114 >= 0.45 then
                  cn[#cn + 1] = tn;
                end;
              end;
            end; if #cn == 0 then
              cn[1] = rn.Color;
            end;dw = math.min(#cn, 8); for tn = 1, dw, 1 do
              zn[tn] = cn[math.clamp(mw((tn- 1) * (#cn- 1) / Sw(dw- 1, 1) + 1.5), 1, #cn)]:Lerp(Tw, 0.36);
            end; if dw == 1 then
              zn[2] = zn[1];
            end; for dw, cn in ipairs(zn) do
              Yn[dw] = ColorSequenceKeypoint.new((dw- 1) / (#zn- 1), cn);
            end;rn.Tint = Gw(Yn); return rn.Tint;
          end; local function dw(rn, cn)
            local zn = rn.Keypoints; if cn <= zn[1].Time then
              return zn[1].Value;
            end; for rn = 2, #zn, 1 do
              local Yn, tn = zn[rn- 1], zn[rn]; if cn <= tn.Time then
                rn = tn.Time- Yn.Time; return Yn.Value:Lerp(tn.Value, rn > 0 and (cn- Yn.Time) / rn or 0);
              end;
            end; return zn[#zn].Value;
          end; local function rn(cn, zn, Yn)
            local tn, sn, kn = 90, zn.Gradient; if zn.Up == "SECRET" then
              kn = Yn and Zw or nw.SecretGradient;
            else
              if sn and (sn:IsA("UIGradient")) then
                kn, tn = sn.Color, sn.Rotation;
              else
                kn = Gw(zn.Color:Lerp(Tw, 0.35), zn.Color);
              end; local Zw = Yn == (math.cos(math.rad(tn)) < - 0.3 or math.sin(math.rad(tn)) < - 0.3) and 0.5 or 0; local zn, Yn = Zw + 0.5, {ColorSequenceKeypoint.new(0, dw(kn, Zw))}; for sn, sn in ipairs(kn.Keypoints) do
                if sn.Time > Zw + 0.001 then
                  if sn.Time < zn- 0.001 then
                    Yn[#Yn + 1] = ColorSequenceKeypoint.new((sn.Time- Zw) / (zn- Zw), sn.Value);
                  end;
                end;
              end;Yn[#Yn + 1] = ColorSequenceKeypoint.new(1, dw(kn, zn));kn = (Gw(Yn));
            end;Un(cn, kn, tn);
          end; local function Gw(dw, Zw)
            local cn, zn = pcall(function ()
              local Yn = u[34]; return Yn.Rec.EggIcon(dw);
            end); if cn then
              if type(zn) == "string" then
                if zn ~= "" then
                  return zn;
                end;
              end;
            end;cn = M(tostring(dw.AssetCategory)); return type(cn) == "table" and type(cn.Egg) == "table" and cn.Egg.Icon and tostring(cn.Egg.Icon) or Zw.Icon or "";
          end; local function dw(Zw, ...)
            local cn = u[22]; local zn = cn("Rec", Zw, ...); return type(zn) == "number" and zn or nil;
          end; local function Zw()
            local cn = u[34]; local zn = cn.Egg; local Yn, tn = pcall(function ()
              local sn = u[1]; return zn.ReadOwnerEggs(sn.UserId);
            end); if Yn then
              if type(tn) ~= "table" then
                return;
              end;
            else
              return;
            end; local sn, kn, Kn = i(), {}, pairs; for ln, dn in Kn(tn) do
              if type(dn) == "table" then
                local tn, Kn, Zn = Pw(dn.AssetCategory), tonumber(dn.AssetScale) or 0, uw(dn.Mutations);cn = {Id = ln, Info = tn, Scale = Kn, Weight = dw("WeightKg", dn) or 0, Mutations = Zn, Income = ow(tn, Kn, Zn), Status = "Inventory", Remaining = 1 / 0, Percent = 0, EggIcon = Gw(dn, tn)}; if dn.Placement ~= nil then
                  Zn, Kn = pcall(zn.IsReadyToHatch, ln); if Zn and Kn then
                    cn.Status = "Ready";cn.Remaining = 0;cn.Percent = 100;
                  else
                    cn.Status = "Growing";tn = u[34]; if tn.Rec then
                      Yn = u[34]; if Yn.Rec.GrowthSecondsRemaining then
                        local Gw, zn = dw("GrowthSecondsRemaining", dn, sn, dw("GrowthSpeedMultiplier", dn) or 1) or 0, dw("GrowthDuration", dn) or 0;cn.Remaining = Gw; if zn > 0 then
                          cn.Percent = math.clamp(mw((1- Gw / zn) * 100), 0, 100);
                        end;
                      end;
                    end;
                  end;
                end;kn[#kn + 1] = cn;
              end;
            end; return kn;
          end; local function Gw(dw, cn)
            if cn == "" then
              return true;
            end; local zn = ((dw.Info.Name .. " " .. dw.Info.Rarity .. " " .. dw.Status):lower()); for Yn, Yn in ipairs(dw.Mutations) do
              zn .. = " " .. tostring(Yn):lower();
            end; return zn:find(cn, 1, true) ~= nil;
          end; local function dw(cn, zn, Yn, tn)
            local sn, kn = ""; if #zn > 0 then
              local Kn = {}; for ln, dn in ipairs(zn) do
                if tn then
                  if ln >= tn then
                    if #zn > tn then
                      Kn[ln] = "+" .. #zn- tn + 1; break;
                    end;
                  end;
                end;Kn[ln] = tostring(J[dn] or dn):gsub("%s*[Mm]utation$", ""):upper();
              end;sn, kn = table.concat(Kn, Yn or " + "), lw[tostring(zn[1])] or Kw;
            else
            end;wn(cn, sn); if kn then
              if cn:GetAttribute("MutationKey") ~= sn then
                cn:SetAttribute("MutationKey", sn);(cn:FindFirstChild("MutationPaint") or T("UIGradient", {Parent = cn, Name = "MutationPaint", Rotation = 90})).Color = kn;
              end;
            end; return sn ~= "";
          end; local function Kw(lw, cn, zn, Yn, tn, sn)
            local kn = on(lw, nil, 1, cn, zn, Yn, tn); local function lw(cn, zn)
              local Yn = Xn(kn, 0, 0, 0, 1, {AutomaticSize = cw, LayoutOrder = cn, TextTruncate = rw});Jn(Yn, zn); return Yn;
            end; return {Layout = pn(kn, 8, sn), Size = lw(1, Ow), Weight = lw(2, Rw)};
          end; local function lw(Ow, Rw, cn, zn, Yn)
            local tn = En(on(Ow, H(8, 8, 12), 0.15, Rw, cn, zn, Yn, {ClipsDescendants = true }), 0.5);Vn(tn, pw, 1.5);Rw = En(on(tn, Tw, 0, 0, 0, 0, 1), 0.5);zn = Jn(Rw, bw, 0);En(on(Rw, Tw, 0.78, 0, 0.08, 1, 0.34), 0.5); return {Fill = Rw, Gradient = zn, Text = Xn(tn, 0, 0, 1, 1, {ZIndex = 3}), Alpha = - 1};
          end; local function Ow(Rw, cn, zn)
            return NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(Rw, cn), NumberSequenceKeypoint.new(1, zn)});
          end; local function Rw(cn, zn, Yn, tn, sn, kn)
            local Kn = T("UIGradient", {Parent = En(on(cn, ww, 0, 0, 0, 1, 1), zn), Rotation = 90, Transparency = Ow(Yn, tn, sn)});Pn(cn, 0, 0, 0, 0, 1, 1, "rbxassetid://90325592797235", {ImageColor3 = H(40, 40, 60), ImageTransparency = 0.88, ScaleType = gw.ScaleType.Tile, TileSize = r(0.34, kn)}); return Kn;
          end; local function cn(zn, Yn, tn, sn, kn, Kn)
            local ln = on(Yn, ww, 0.45, 1, tn, sn, kn, {AnchorPoint = s(1, 1)}); if Kn then
              T("UIAspectRatioConstraint", {Parent = ln});
            end;zn.CornerBack, zn.CornerStroke = En(ln, 0.5), Vn(ln, vw, 1, 0.5);zn.Corner = Pn(ln, 0.5, 0.5, 0.5, 0.5, 0.94, 0.94);
          end; local function zn(Yn)
            local tn = {}; local sn = En(on(Sn, ww, 0.04, 0, 0, 0, 0, {LayoutOrder = Yn, Visible = false }), 0.07);tn.Frame, tn.Stroke = sn, Vn(sn, vw, 1.5);tn.Art = En(on(sn, Tw, 0.1, 0, 0, 1, 0.55), 0.12);Rw(tn.Art, 0.12, 0.45, 0.86, 0, 0.42);tn.Image = Pn(sn, 0.5, 0, 0.5, 0.025, 0.92, 0.52);cn(tn, sn, 0.555, 0.27, 0.19, true);Yn = En(on(sn, ww, 0.1, 0.04, 0.03, 0.25, 0.09), 0.35);T("UIStroke", {Parent = Yn, Thickness = 1.5});tn.Rank = Xn(Yn, 0, 0, 1, 1);tn.Mutation = Xn(sn, 0.96, 0.035, 0.64, 0.08, {AnchorPoint = s(1, 0), TextXAlignment = gw.TextXAlignment.Right});tn.Name = Xn(sn, 0.04, 0.565, 0.92, 0.085);tn.Rarity = Xn(sn, 0.04, 0.648, 0.92, 0.062);tn.Value = Xn(sn, 0.04, 0.712, 0.92, 0.088);Jn(tn.Value, Uw);tn.Stats = Kw(sn, 0.04, 0.8, 0.92, 0.075, gw.HorizontalAlignment.Center);tn.Progress = lw(sn, 0.06, 0.888, 0.88, 0.085);tn.Select = on(sn, nil, 1, 0, 0, 1, 1, {Visible = false });En(tn.Select, 0.07);tn.SelectStroke = Vn(tn.Select, vw, 3);Hn(tn.SelectStroke, "Divine");Mn(sn, {BackgroundTransparency = 1, Size = r(1, 1), ZIndex = 20}).Activated:Connect(function ()
              if tn.Id ~= nil then
                xn, iw = tn.Id, true;
              end;
            end); return tn;
          end; local function Yn(tn)
            local sn = tn.Stats;bn(fn, {tn.Rank, 0.062, tn.Mutation, 0.06, tn.Name, 0.078, tn.Rarity, 0.056, tn.Value, 0.082, sn.Size, 0.062, sn.Weight, 0.062, tn.Progress.Text, 0.062});sn.Layout.Padding = Ww(0, Sw(4, mw(fn * 0.03)));tn.Stroke.Thickness, tn.SelectStroke.Thickness, tn.CornerStroke.Thickness = Sw(1.4, fn * 0.007), Sw(2.8, fn * 0.014), Sw(1, fn * 0.0035);
          end; local function tn(sn, kn)
            local Kn, ln, dn = kn.Info, tostring(kn.Id) .. "|" .. kn.Info.Category, false; if sn.Key ~= ln then
              sn.Key = ln;Un(sn.Art, In(Kn), 90);rn(sn.Name, Kn, true);rn(sn.Rarity, Kn, false);Hn(sn.Stroke, Kn.Up == "DIVINE" and "Divine" or "Secret");sn.Image.Image, sn.Corner.Image = Kn.Icon or kn.EggIcon, kn.EggIcon;wn(sn.Name, Kn.Name);wn(sn.Rarity, Kn.Up);dn = true;
            else
            end;en(sn.CornerBack, kn.EggIcon ~= "" and Kn.Icon ~= nil); return dn;
          end; local function Hn(Un, In)
            local rn, sn, kn = Un.Progress, kw[In.Status], In.Status == "Growing" and math.clamp(In.Percent / 100, 0.04, 1) or 1;wn(Un.Value, "$" .. Vw(In.Income));wn(Un.Stats.Size, ("x%.2f"):format(In.Scale));wn(Un.Stats.Weight, Jw(In.Weight)); if rn.Style ~= sn then
              rn.Style = sn;rn.Gradient.Color = sn[1];
            end; if math.abs(kn- rn.Alpha) > 0.001 then
              rn.Alpha = kn;rn.Fill.Size = r(kn, 1);
            end;sn, Un = rn.Text, In.Status == "Ready" and "READY" or In.Status ~= "Growing" and "IN BAG";wn(sn, Un or In.Remaining == 1 / 0 and "GROWING" or F(In.Remaining) .. "  " .. In.Percent .. "%");
          end; local function Un(In, rn, sn)
            In.Id = rn.Id;en(In.Frame, true);tn(In, rn);wn(In.Rank, "#" .. sn);dw(In.Mutation, rn.Mutations, "\10", 5);sn = r(0.64, 0.07 * Sw(1, #rn.Mutations)); if In.Mutation.Size ~= sn then
              In.Mutation.Size = sn;
            end;Hn(In, rn);en(In.Select, rn.Id == xn);
          end; local function In()
            local rn = gn.Focus; if not rn or Fn then
              return;
            end;Fn = true; local sn = tostring(rn.Id);pcall(function ()
              if rn.Status == "Inventory" then
                if not (pcall(function ()
                  local kn = u[34]; return kn.Egg.WearEggTool(sn);
                end)) then
                  local kn = u[9];kn("RF/EggWorld/AskWearTool", sn);
                end;
              elseif rn.Status == "Ready" then
                local rn = u[75]; if rn("RF/EggWorld/AskHatch", sn) then
                  task.wait(0.35); local rn = u[9];rn("RF/EggWorld/AskFinishHatch", sn);
                end;
              else
                local rn = workspace:FindFirstChild("PlacedEggRenders"); local kn; local Kn, ln = ipairs, rn and rn:GetChildren() or {}; for rn, rn in Kn(ln) do
                  if rn.Name:find(sn, 1, true) or rn:GetAttribute("Uid") == sn then
                    kn = rn; break;
                  end;
                end;Kn, ln = pcall(function ()
                  return kn:IsA("Model") and kn:GetPivot() or kn.CFrame;
                end); if Kn then
                  Bw = ln.Position;
                end;
              end;
            end);Fn, iw = false, true;
          end; local function Bw(Fn)
            gn = {}; local rn, sn, kn = En(on(nil, ww, 0.04, 0, 0, 1, 1, {Visible = false }), 0.1), gn, gn; local Kn = Vn(rn, vw, 1.5);sn.Frame = rn;kn.Stroke = Kn;kn = on(rn, Tw, 0.1, 0, 0, 0.3, 1);gn.Art = kn;T("UIAspectRatioConstraint", {Parent = kn, DominantAxis = gw.DominantAxis.Height});Kn = gn;Kn.Shade = Rw(En(kn, 0.1), 0.1, 0.5, 0.82, 0.25, 0.34);Kn = gn;Kn.Rays = Pn(kn, 0.5, 0.5, 0.5, 0.46, 1.9, 1.9, "rbxassetid://109516122757226");Pn(kn, 0.5, 0.5, 0.5, 0.9, 0.62, 0.14, "rbxassetid://10822615828", {ImageColor3 = H(20, 18, 34), ImageTransparency = 0.55, ScaleType = gw.ScaleType.Stretch});sn = gn;sn.Image = Pn(kn, 0.5, 0.5, 0.5, 0.47, 0.9, 0.9);cn(gn, kn, 1, 0.31, 0.31);Kn = on(rn, nil, 1, 0, 0, 0.6, 1);kn, sn = on(Kn, nil, 1, 0, 0.03, 0.72, 0.2, {ClipsDescendants = true }), gn;sn.Body, sn.NameRow = Kn, kn;pn(kn, 10);sn = gn;sn.Name = Xn(kn, 0, 0, 0, 1, {AutomaticSize = cw, LayoutOrder = 1, TextXAlignment = Iw});sn = gn;sn.NameLimit = T("UISizeConstraint", {Parent = sn.Name, MaxSize = s(400, 400)});sn = gn;sn.Rarity = Xn(kn, 0, 0.235, 0, 1, {AutomaticSize = cw, LayoutOrder = 2, TextTruncate = rw, TextXAlignment = Iw});kn = gn;kn.Mutation = Xn(Kn, 0, 0.235, 1, 0.12, {TextTruncate = rw, TextXAlignment = Iw});sn = gn;sn.Value = Xn(Kn, 0, 0.36, 1, 0.2, {TextXAlignment = Iw});Jn(gn.Value, Uw);kn = gn;kn.Stats = Kw(Kn, 0, 0.57, 1, 0.14);kn = gn;kn.Progress = lw(Kn, 0, 0.74, 1, 0.13);kn = gn;kn.Rank = Xn(Kn, 0, 0.885, 1, 0.11, {TextColor3 = ew, TextXAlignment = Iw});kn = Mn(Kn, {AnchorPoint = s(1, 0), BackgroundColor3 = Tw, BorderSizePixel = 0, Position = r(1, 0.03), Size = r(0.26, 0.2), ZIndex = 20});En(kn, 0.24);Vn(kn, pw, 1.5, 0.2);sn = gn;sn.ActionGradient = Jn(kn, bw);Kn = gn;Kn.ActionText = Xn(kn, 0.5, 0.5, 1.02, 1.12, {AnchorPoint = s(0.5, 0.5), TextTruncate = rw, ZIndex = 21}); local function gw()
              task.spawn(In);
            end;kn.Activated:Connect(gw);Dn:Attach(rn, Fn);
          end; local function gw(bw, rw, cw)
            local Kw = aw.Spot and bw ~= nil;en(gn.Frame, Kw);gn.Focus = Kw and bw or nil; local lw = Kw and 7.6 or 0; if gn.Dock ~= lw then
              gn.Dock = lw;Dn:SetDock(lw, {Gap = 0.35, Divider = false });
            end; if not (Kw) then
              return;
            end; if tn(gn, bw) then
              lw = bw.Info.Up == "SECRET";gn.Shade.Transparency = Ow(0.5, lw and 0.92 or 0.82, lw and 0.72 or 0.25);
            end;Kw, lw = dw(gn.Mutation, bw.Mutations, nil, 6), gn.Rarity;en(gn.Mutation, Kw); local dw = Kw and gn.NameRow or gn.Body; if lw.Parent ~= dw then
              lw.Parent, lw.Size = dw, r(0, Kw and 1 or 0.12);
            end;Hn(gn, bw);dw = kw[bw.Status]; if gn.ActionStyle ~= dw then
              lw = gn;lw.ActionStyle, lw.ActionGradient.Color = dw, dw[1];wn(gn.ActionText, dw[2]);
            end;wn(gn.Rank, ("#%d of %d eggs  by %s"):format(rw, cw, aw.Sort:lower()));
          end; local function bw(rw, cw)
            if rw <= 0 then
              return;
            elseif cw <= 0 then
              return;
            elseif An == rw then
              if Gn == cw then
                return;
              end;
            end;An, Gn = rw, cw; local kw, Kw, lw, dw = Sw(8, mw(cw * 0.7)), Sw(6, mw(cw * 0.45)), Sw(4, mw(cw * 0.25)), Sw(6, mw(rw * 0.012)); local Ow, Rw, Hn, An, Gn, Fn, In = lw * 2 + dw, rw- lw * 2- dw, jn, jn, gn.Frame, gn.Frame, z(lw, lw); local rn, cn, tn = k(1, - Ow, 0, 0), z(lw, lw), k(1, - Ow, 1, - lw * 2);Hn.Position = In;An.Size = rn;Gn.Position = cn;Fn.Size = tn;Ow = math.clamp(mw((Sw(1, Rw) + kw) / (cw * 8.2 + kw)), 4, 6);In = mw((Sw(1, Rw)- kw * (Ow- 1)) / Ow);fn = mw(In * 1.42);Fn, An, dw, rn, Ow, cn = Tn, Tn, nn, z(In, fn), z(kw, kw), Ww(0, kw);Fn.CellSize = rn;An.CellPadding = Ow;dw.Padding = cn;Fn, Hn, kw, rw = Qn, Bn, mn, Cn;Fn.Size, Hn.Padding, kw.Size, rw.Padding = k(1, 0, 0, mw(cw * 2.9)), Ww(0, Kw), k(1, 0, 0, mw(cw * 2.1)), Ww(0, Kw); for kw, kw in ipairs(_w) do
              kw.Frame.Size, kw.Limit.MaxTextSize, kw.Value:FindFirstChildOfClass("UIStroke").Thickness = k(kw.Share, - math.ceil(Kw * 4 / 5), 1, 0), Sw(8, mw(cw * 1.25)), Sw(1, cw * 1.25 * 0.08);vn(kw.Caption, cw * 0.74);
            end; for kw, kw in ipairs(qn) do
              kw.Button.Size = k(0.25, - math.ceil(Kw * 3 / 4), 1, 0);vn(kw.Text, cw * 0.92);
            end;vn(Ln, cw * 0.72);Gn = Ln;Gn.Size = k(1, 0, 0, mw(cw * 1.5)); for kw, kw in ipairs(Nw) do
              Yn(kw);
            end;cn, tn, rw = 7.6 * cw- lw * 2, gn.Stats, gn.ActionText;An = Sw(1, Rw- cn- cw * 1.1);gn.Body.Position, gn.Body.Size, gn.NameLimit.MaxSize = z(cn + cw * 0.7, 0), k(1, - (cn + cw * 1.1), 1, 0), s(Sw(40, An * 0.72 * 0.62), cn);lw, cw, Hn, In, Rw, Kw, Fn, rn = {}, gn.Name, gn.Mutation, gn.Rarity, gn.Value, tn.Size, tn.Weight, gn.Progress.Text;vm_append(lw, 0, cw, 0.16, Hn, 0.1, In, 0.1, Rw, 0.18, Kw, 0.105, Fn, 0.105, rn, 0.105, gn.Rank, 0.105);bn(cn, lw);tn.Layout.Padding = Ww(0, Sw(6, mw(cn * 0.05)));vn(rw, math.min(cn * 0.2 * 0.52, An * 0.26 / 7));rw:FindFirstChildOfClass("UIStroke").Thickness = Sw(1, rw.TextSize * 0.07);gn.Stroke.Thickness, gn.CornerStroke.Thickness = Sw(1.2, cn * 0.008), Sw(1, cn * 0.0045);
          end; local function s(k)
            Dn = k;jn = T("Frame", {AutomaticSize = zw, BackgroundTransparency = 1, Size = r(1, 0)});nn = T("UIListLayout", {Parent = jn, SortOrder = Yw});Qn = on(jn, nil, 1, 0, 0, 0, 0, {LayoutOrder = 1});Bn = pn(Qn);mn = on(jn, nil, 1, 0, 0, 0, 0, {LayoutOrder = 2});Cn = pn(mn);Sn = on(jn, nil, 1, 0, 0, 1, 0, {AutomaticSize = zw, LayoutOrder = 3});Tn = T("UIGridLayout", {Parent = Sn, SortOrder = Yw});Ln = Xn(jn, 0, 0, 0, 0, {LayoutOrder = 4, TextColor3 = ew}); local r, Ww = ipairs, {{U.egg, Mw(255, 255, 255, 190, 200, 225), "EGGS"}, {U.egg, sw[2][3], "READY"}, {U.night, sw[3][3], "GROWING"}, {"rbxassetid://70598530577515", sw[4][3], "IN BAG"}, {U.money, Uw, "TOTAL / S"}}; for Mw, Uw in r(Ww) do
              local rw = En(on(Qn, ww, 0.12, 0, 0, 0, 0, {LayoutOrder = Mw}), 0.22);Vn(rw, vw, 1.2);Pn(rw, 0, 0.5, 0.04, 0.5, 0.28, 0.78, Uw[1]); local cw = Xn(rw, 0.33, 0.06, 0.65, 0.54, {TextScaled = true, TextXAlignment = Iw});Jn(cw, Uw[2]);_w[Mw] = {Frame = rw, Value = cw, Caption = Xn(rw, 0.33, 0.58, 0.65, 0.36, {TextColor3 = ew, TextXAlignment = Iw, Text = Uw[3]}), Share = Mw == 5 and 0.28 or 0.18, Limit = T("UITextSizeConstraint", {Parent = cw, MinTextSize = 6})};
            end; for Mw, Uw in ipairs(sw) do
              Ww = Mn(mn, {BackgroundColor3 = Tw, BorderSizePixel = 0, LayoutOrder = Mw});En(Ww, 0.3);r = {Key = Uw[1], Title = Uw[2], Button = Ww, Stroke = Vn(Ww, vw, 1.2), Gradient = Jn(Ww, Uw[3]), Text = Xn(Ww, 0, 0, 1, 1)};Ww.Activated:Connect(function ()
                aw.Filter = Uw[1];iw = true;
              end);qn[Mw] = r;
            end;Bw(k:Dock());k:Attach(jn, k:Root());k:OnResize(function (r, r, k)
              pcall(bw, r, k);
            end);
          end; local function r()
            local k;task.spawn(function ()
              local Ww, Bw = pcall(Zw); if Ww then
                k = Bw;
              end;
            end); if k then
              yn, k = k, k;
            else
              k = yn;
            end; local Ww, Bw, Mw, bw, Uw = {All = #k, Ready = 0, Growing = 0, Inventory = 0}, aw.Sort, k, 0; for Iw, Iw in ipairs(Mw) do
              Ww[Iw.Status] += 1;bw, Uw = bw + Iw.Income, if Uw then if Iw.Income > Uw.Income then
                Iw
              else
                Uw
              else
                Iw;
              end; for Iw, rw in ipairs(sw) do
                wn(_w[Iw].Value, tostring(Ww[rw[1]]));
              end;wn(_w[5].Value, "$" .. Vw(bw)); for bw, bw in ipairs(qn) do
                Mw = aw.Filter == bw.Key;wn(bw.Text, bw.Title .. "  " .. Ww[bw.Key]); if bw.Active ~= Mw then
                  bw.Active, bw.Gradient.Enabled, bw.Button.BackgroundColor3, bw.Button.BackgroundTransparency, bw.Text.TextColor3, bw.Stroke.Color = Mw, Mw, Mw and Tw or ww, Mw and 0 or 0.15, Mw and Tw or ew, Mw and pw or vw;
                end;
              end;table.sort(k, function (pw, ww)
                if Bw == tw[2] then
                  if pw.Info.RarityNumber ~= ww.Info.RarityNumber then
                    return pw.Info.RarityNumber > ww.Info.RarityNumber;
                  end;
                end; if Bw == tw[3] then
                  if pw.Remaining ~= ww.Remaining then
                    return pw.Remaining < ww.Remaining;
                  end;
                end; if pw.Income ~= ww.Income then
                  return pw.Income > ww.Income;
                end; return tostring(pw.Id) < tostring(ww.Id);
              end); local Bw, pw, ww = Dn:Query():lower(), {}, k; for ew, ew in ipairs(ww) do
                if aw.Filter == "All" or ew.Status == aw.Filter then
                  if Gw(ew, Bw) then
                    pw[#pw + 1] = ew;
                  end;
                end;
              end;ww, Ww = k;Mw = 0; for Gw, ew in ipairs(ww) do
                if ew.Id == xn then
                  Ww, Mw = ew, Gw; break;
                end; if ew == Uw then
                  Ww, Mw = ew, Gw;
                else
                end;
              end;gw(Ww, Mw, #k);Mw, Ww = #pw, 0; for Gw = 1, Mw, 1 do
                ww = Nw[Gw]; if ww then
                else
                  if Ww >= 12 then
                    iw = true;Mw = Gw- 1; break;
                  end;Ww += 1;ww = zn(Gw);Nw[Gw] = ww; if fn > 0 then
                    Yn(ww);
                  end;
                end;Un(ww, pw[Gw], Gw);
              end; for Ww = Mw + 1, #Nw, 1 do
                en(Nw[Ww].Frame, false);Nw[Ww].Id = nil;
              end;Mw, ww = Ln, #k == 0 and "No eggs yet" or #pw > 0 and "";wn(Mw, ww or Bw ~= "" and ("No eggs match \"%s\""):format(Bw) or "No eggs in this filter");en(Ln, Ln.Text ~= "");
              end; local k, Ww = hw["Egg Predictor"], Dw.Predictor.page;k:Dropdown("Sort By", tw, tw[1], function (Gw)
                if table.find(tw, Gw) then
                  aw.Sort = Gw;iw = true;
                end;
              end);k:Toggle("Preview Card", true, function (Gw)
                aw.Spot = Gw == true;iw = true;
              end);k:Surface({Name = "Egg Predictor", Search = true, SearchPlaceholder = "Search eggs...", Layout = "free", OnSearch = function ()
                iw = true;
              end, Style = Xw(34), Build = function (k)
                s(k);iw = true;
              end });L(Q, function (s)
                local k = nw.IsShown(Ww) and Ww.AbsoluteSize.X > 0; local Ww = k and jn ~= nil and nw.IsShown(jn); if Ww then
                  if not (un) then
                    iw = true;
                  end;
                end;un = Ww; if not (k) then
                  return;
                end; if Ww then
                  if gn.Frame.Visible then
                    hn += s; if hn >= 0.05 then
                      gn.Rays.Rotation = (gn.Rays.Rotation + hn * 6) % 360;hn = 0;
                    end;
                  end;
                end;Wn += s; if Ww and iw or Wn >= 1 then
                  Wn = 0; if Ww then
                    iw = false;pcall(r);
                  end;pcall(Cw);
                end;Fw();
              end);
              end; do
                local r, s, k, Ww, Gw, Dw, gw, Bw = "#9FB8FF", "#4DFF7A", "#FFC24D", "#FFFFFF", "#CDE7FF", "#FFDF8A", 2.9, 0.0909; local Mw = nw.Paint; local pw = nw.Bold; local ww = nw.Escape; local ew = nw.MutationText; local vw = nw.Separator(); local bw, Uw, Iw, rw = Ew(0, 255, 255, 255, 0.5, 222, 238, 255, 1, 255, 255, 255), 3.15, {0, "#8F98A8", 0.3, "#C6CDDA", 0.85, "#FFFFFF", 1.45, "#7CFF9E", 1.9, "#4FE0FF", 2.85, "#6FA0FF", 3.8, "#C08BFF", 5.8, "#FF9A3D", 9.5, "#FF5C5C", 12, "#FFD34D", 20, "#FF4DE8"}; local Ew, cw, zw, Yw, tw, sw, kw = {}, {}, {}, {}, 0, 0, 0.06; local Kw = - 1; local lw = - 1; local dw, Zw, Ow, Rw, aw, Nw = - 1, 4, 3, false, 0; local _w, qn = 0.01, 150; local function Hn(yn, Wn)
                  return pw(Mw(yn, Wn));
                end; local function pw(yn)
                  return ("%.2fx"):format(yn);
                end; local function yn(Wn)
                  return ("%.2fx - %.2fx"):format(Wn.Min, Wn.Max);
                end; local function Wn(un, An)
                  local Gn = u[22]; local fn = Gn("Rec", "WeightKgForScale", un, An); return type(fn) == "number" and fn > 0 and fn or nil;
                end; local function un(An)
                  return An and vw .. Mw(Gw, Jw(An)) or "";
                end; local function An(Gn)
                  local fn = "#FFFFFF"; for hn = 1, #Iw, 2 do
                    fn = if Gn + 0.001 >= Iw[hn] then Iw[hn + 1] else fn;
                  end; return fn;
                end; local function Iw()
                  if Nw then
                    local Gn = Nw; return Gn;
                  end; local Gn, fn = pcall(function ()
                    local hn = u[34]; return (debug.getupvalues or getupvalues)(hn.Rec.DrawAssetScale);
                  end); local hn, xn = pairs, Gn and type(fn) == "table" and fn or {}; for Dn, jn in hn(xn) do
                    if type(jn) == "table" then
                      if type(jn.SCALE_BANDS) == "table" then
                        Gn, fn, Dn = jn.SCALE_BANDS, tonumber(jn.SCALE_DOUBLING_ODDS) or _w, tonumber(jn.SCALE_HARD_CAP) or qn;Nw, _w, qn = Gn, fn, Dn; break;
                      end; if type(jn[1]) == "table" then
                        if jn[1].min then
                          if jn[1].weight then
                            Nw = jn; break;
                          end;
                        end;
                      end;
                    end;
                  end; if not (Nw) then
                    xn = {0.85, 1.05, 2000, 1.45, 1.55, 250, 1.9, 2.1, 125, 2.85, 3.15, 62.5, 3.8, 4.2, 31.25, 0.3, 0.45, 18, 0.1, 0.2, 5, 5.8, 6.2, 15.625, 9.5, 12.5, 3, 12, 17, 0.05, 20, 35, 1.0E-4};Nw = {};fn = #xn; for Dn = 1, fn, 3 do
                      hn = Nw;hn[#hn + 1] = {min = xn[Dn], max = xn[Dn + 1], weight = xn[Dn + 2]};
                    end;
                  end;Gn = Nw; return Gn;
                end; local function Nw(Gn, fn, hn)
                  local xn = u[22]; local Dn = xn("Fuse", "BandWeightBias", Gn, fn, hn); if type(Dn) == "number" then
                    return Dn;
                  end;Dn = 0.6931471805599453; return math.exp(math.log((Gn[1] + Gn[2] + Gn[3]) / 3) / Dn * (math.log((fn + hn) / 2) / Dn) * 0.6);
                end; local function Gn()
                  local fn = u[67]; local hn = fn(); if not (hn) then
                    return;
                  end; local xn, Dn, jn, Sn = uw(hn.FusionSlots), uw(hn.Inventory), {}, hn.FusionEggReward; for Qn = 1, 3, 1 do
                    fn = Dn[xn[Qn]]; if type(fn) == "table" then
                      jn[#jn + 1] = {Category = fn.Category, Scale = tonumber(fn.Scale) or 1, Mutations = uw(fn.Mutations), Raw = fn};
                    end;
                  end; return {Items = jn, Locked = hn.FusionLocked == true, Duration = tonumber(hn.FusionDuration) or 0, Reward = Sn, Result = type(Sn) == "table" and type(Sn.Egg) == "table" and Sn.Egg or nil };
                end; local function fn(hn)
                  local xn = hn.Get(); if sw > 0 then
                    if xn.Text == tostring(hn.Spec.Text or "") then
                      return xn;
                    end;
                  end;Rw = true;
                end; local function hn(xn)
                  local Dn = fn(xn); if not (Dn) then
                    return;
                  end; local jn, Sn = Dn.Size, Dn.TextWrapped;Dn.TextWrapped = false;Dn.Size = z(100000, Sw(1, jn.Y.Offset));xn = Dn.TextBounds.X;Dn.Size = jn;Dn.TextWrapped = Sn; if xn > 0 then
                    Sn = sw; return xn / Sn;
                  end;Rw = true;
                end; local function xn(Dn, jn)
                  local Sn = fn(Dn); if not (Sn) then
                    return;
                  end;Dn = Sn.Size;Sn.Size = z(Sw(1, mw(jn * sw + 0.5)), 100000);jn = Sn.TextBounds.Y;Sn.Size = Dn; if jn > 0 then
                    Sn = sw; return jn / Sn;
                  end;Rw = true;
                end; local function z(mw, fn, Dn, jn, Sn)
                  local Qn, mn = rw, {Parent = mw, X = fn, Width = Dn, Height = Dn, Corner = 0.35, Background = "#000000", BackgroundTransparency = jn, StrokeThickness = Bw, StrokeTransparency = 0, ZIndex = Sn}; return Qn:Image(mn);
                end; local function mw(Bw, fn, Dn, jn)
                  local Sn, Qn = rw, {Parent = Bw, X = fn, Width = Dn, Height = 1.2, Scale = 1.2, Wrap = false, Gradient = bw, TextStrokeTransparency = 1, ZIndex = jn}; return Sn:Text(Qn);
                end; local function Bw(bw, fn, Dn, jn, Sn)
                  local Qn, mn = rw, {Parent = bw, X = fn, Width = Dn, Height = 1.2, Scale = 0.936, Wrap = false, Font = nw.RarityFont, TextStrokeTransparency = 1, StrokeTransparency = 0.08, StrokeThickness = Sn, ZIndex = jn}; return Qn:Text(mn);
                end; local function bw(fn, Dn)
                  fn.Set({Visible = Dn.Icon ~= nil, Image = Dn.Icon or "", StrokeColor = Dn.Color});
                end; local function fn(Dn, jn)
                  local Sn = jn.Up == "SECRET" and nw.SecretGradient or jn.Gradient;Dn.Set({Text = jn.Up, Color = Sn ~= nil and Tw or jn.Color, Gradient = Sn, GradientRotation = jn.Up == "SECRET" and nw.SecretRotation or nil });
                end; local function Tw(Dn)
                  local jn = rw:Frame({Name = "Slot", Background = "#000000", BackgroundTransparency = 0.74, Corner = 0.35, Width = 1, Height = 1, Visible = false }); local Sn, Qn = {Frame = jn, Icon = z(jn, 0.25, 2.3, 0.45), Name = mw(jn, Uw, 1), Rarity = Bw(jn, Uw, 1, nil, kw)}, rw;Sn.Detail = Qn:Text({Parent = jn, X = Uw, Y = 1.2, Width = Sw(1, tw- gw- 0.5), Height = 1, Wrap = true });Sn.Status = rw:Text({Parent = jn, Width = 1, Height = 1.2, Wrap = false, Align = "Right", Color = r});cw[Dn] = Sn; return Sn;
                end; local function Dn()
                  if tw <= 0 then
                    return;
                  end;Rw = false; local jn, Sn = Sw(1, tw- 5.8), hn(Ew.Rarity); if Sn then
                    Ow = Sn + 0.1;
                  end;Sn = hn(Ew.Name); if Sn then
                    Zw = math.min(Sn + 0.1, Sw(1, jn- Ow- 0.24));
                  end;Ew.Name.Set({Width = Zw}); local Qn, mn = Ew.Rarity.Set, {X = 5.8 + Zw + 0.24};mn.Width = Sw(0.5, math.min(Ow, jn- Zw- 0.24));Qn(mn);Ew.Info.Set({Width = jn});jn, mn = Sw(1, tw- gw- 0.5), 0; for gw, Zw in ipairs(Yw) do
                    if Zw.Handle then
                      gw = Zw.Gap and 0.5 or 0;Sn = xn(Zw.Handle, tw); if Sn then
                        Zw.Height = Sn;
                      end;Qn = Sw(1, Zw.Height or 1);Zw.Handle.Set({Y = mn + gw, Width = tw, Height = Qn});mn += Qn + 0.11 + gw;
                    else
                      local gw = Zw.Slot;Sn = xn(gw.Detail, jn); if Sn then
                        gw.DU = Sn;
                      end; local Zw = math.clamp(gw.DU or 1, 1, 4);Sn = hn(gw.Status); if Sn then
                        gw.SU = Sn + 0.23;
                      end; local Ow = math.min(jn * 0.42, Sw(2.73, gw.SU or 2.73)); local xn = Sw(1, jn- Ow- 0.24);Sn = hn(gw.Rarity); if Sn then
                        gw.RU = Sn + 0.1;
                      end; local Qn = math.min(gw.RU or 3, xn * 0.5);Sn = hn(gw.Name); if Sn then
                        gw.NU = Sn + 0.1;
                      end; local hn, Sn = math.min(Sw(1, gw.NU or 4), Sw(1, xn- Qn- 0.24)), Sw(Zw + 1.2, 2.3) + 0.36;xn = (Sn- Zw- 1.2) / 2;gw.Frame.Set({Y = mn, Width = tw, Height = Sn}); local Ln, gn = gw.Icon.Set, {};gn.Y = (Sn- 2.3) / 2;Ln(gn);gw.Name.Set({Y = xn, Width = hn});gw.Rarity.Set({X = Uw + hn + 0.24, Y = xn, Width = Sw(0.5, Qn)});gw.Detail.Set({Y = xn + 1.2, Width = jn, Height = Zw});gw.Status.Set({X = Uw + jn- Ow, Y = xn, Width = Sw(0.5, Ow)});mn += Sn + 0.22;
                    end;
                  end;mn = Sw(1, mn); if math.abs(mn- dw) > 0.01 then
                    dw = mn;rw:SetContentLines(mn);
                  end;
                end; local function gw(Uw, dw)
                  local Zw = Uw ~= nil;rw:SetDock(Zw and 5 or 0, {Gap = 0.22}); for Ow, Ow in next, Ew, nil do
                    Ow.Set({Visible = Zw});
                  end; if not (Zw) then
                    return;
                  end;bw(Ew.Icon, Uw); local Ow, hn = Ew.Name.Set, {};hn.Text = ww(Uw.Name);Ow(hn);fn(Ew.Rarity, Uw);hn, Ow = dw.Result, #dw.Items;Zw = Mw(Ww, ("Fusing %d of 3 pets"):format(Ow)); if hn then
                    Zw = (Hn(s, "Result locked in, claim it at the machine"));
                  else
                    if dw.Reward then
                      Zw = (Hn(s, "Fuse finished, claim your egg"));
                    else
                      if dw.Locked then
                        local xn = dw.Duration > 1000000000 and dw.Duration- i() or 0;Zw = Hn(k, xn > 0 and "Fusing" .. vw .. nw.FormatClock(xn) or "Fusing");
                      else
                      end;
                    end;
                  end; local nw, xn, jn = hn and (tonumber(hn.AssetScale) or 1), Ew.Info.Set, {};jn.Text = Hn(s, Vw(hn and ow(Uw, nw, hn.Mutations) or ow(Uw, dw.Items[1].Scale, dw.Items[1].Mutations))) .. "\10" .. Mw(Ww, hn and ("%.2fx fused egg"):format(nw) or ("%d/3 loaded"):format(Ow)) .. "\10" .. Zw;xn(jn);
                end;Cw = function ()
                  if not (rw) then
                    return;
                  end;aw = 2;table.clear(Yw); local nw, Cw = 0, 0; local function Uw(dw, Zw)
                    nw += 1; local Ow = zw[nw]; if Ow then
                    else
                      Ow = rw:Text({Name = "Line", Width = 1, Height = 1, Wrap = true, Visible = false });zw[nw] = Ow;
                    end;Ow.Set({Visible = true, Text = dw});Yw[#Yw + 1] = {Handle = Ow, Gap = Zw};
                  end; local function dw(Zw, Ow)
                    Uw(Hn(Ow, Zw), #Yw > 0);
                  end; local function Zw(Ow)
                    Uw(Mw(r, Ow));
                  end; local function Ow(hn, xn)
                    Uw(Mw(r, hn) .. "  " .. xn);
                  end; local function hn(xn)
                    Ow("Species", Hn(xn.Hex, "[" .. xn.Up .. "]") .. " " .. Hn(Ww, ww(xn.Name)));
                  end; local xn = Gn(); if xn then
                    if xn.Result then
                      local Gn = xn.Result; local jn, Sn, Qn = Pw(Gn.AssetCategory), tonumber(Gn.AssetScale) or 1, uw(Gn.Mutations);gw(jn, xn);dw("FUSE RESULT (CONFIRMED)", s);hn(jn);Ow("Size", Hn(An(Sn), pw(Sn)) .. un(Wn(Gn.AssetCategory, Sn)));Gn = ew(Qn);Ow("Mutation", Gn ~= "" and Gn or Mw(Ww, "Normal"));Ow("Income", Hn(s, Vw(ow(jn, Sn, Qn))));Zw("The server picks this egg when the fuse starts, it will not change");
                    else
                      if #xn.Items == 0 then
                        gw();Uw(Hn(Ww, "Machine is empty"));Zw("Load 3 pets of the same species to see the result odds");
                      else
                        local uw = xn.Items; local Gn, jn = uw[1].Category, Pw(uw[1].Category);gw(jn, xn);dw(("FUSE MACHINE STATUS (%d/3 PETS)"):format(#uw), Ww);hn(jn); for Pw = 1, 3, 1 do
                          local hn, Sn = uw[Pw], cw[Pw] or Tw(Pw);Sn.Frame.Set({Visible = true });Sn.Status.Set({Text = "SLOT " .. Pw}); if hn then
                            bw(Sn.Icon, jn); local Tw, bw = Sn.Name.Set, {};bw.Text = ww(jn.Name);Tw(bw);fn(Sn.Rarity, jn); local Tw, ww, bw = ew(hn.Mutations), Sn.Detail.Set, {};bw.Text = Hn(Dw, pw(hn.Scale)) .. un(Wn(hn.Category, hn.Scale)) .. vw .. Hn(s, Vw(ow(jn, hn.Scale, hn.Mutations))) .. vw .. (Tw ~= "" and Tw or Mw(r, "Normal"));ww(bw);
                          else
                            Sn.Icon.Set({Visible = false });Sn.Name.Set({Text = Mw(r, "Empty")});Sn.Rarity.Set({Text = ""});Sn.Detail.Set({Text = Mw(r, "Add a pet to this slot")});
                          end;Yw[#Yw + 1] = {Slot = Sn};Cw = Pw;
                        end; local Tw = 0; for Pw, Pw in ipairs(uw) do
                          Tw += Pw.Scale;
                        end; local Pw = Tw / #uw;Ow("Average Scale", Hn(Dw, pw(Pw)) .. un(Wn(Gn, Pw)));dw("PREDICTED SIZE PROBABILITIES", s); if #uw == 3 then
                          local Dw, Tw, pw, ww = {uw[1].Scale, uw[2].Scale, uw[3].Scale}, {}, {}, 0; for ew, bw in ipairs(Iw()) do
                            ew = bw.weight * Nw(Dw, bw.min, bw.max);ww += ew; local Iw, Yw = #Tw + 1, {Min = bw.min, Max = bw.max, Weight = ew};Yw.Color, Tw[Iw] = An(bw.min), Yw;
                          end;table.sort(Tw, function (ew, bw)
                            return ew.Weight > bw.Weight;
                          end); for ew, bw in ipairs(Tw) do
                            local Iw, Yw, Nw = ww > 0 and bw.Weight / ww * 100 or 0, Wn(Gn, bw.Min), Wn(Gn, bw.Max);Dw, ew = Hn(bw.Color, yn(bw)), Yw and Nw; local bw, Wn = ew and vw .. Mw(Gw, Jw(Yw) .. " - " .. Jw(Nw)) or "", Iw >= 10 and s or Iw >= 1 and k;Uw(Dw .. bw .. vw .. Hn(Wn or r, (Iw >= 1 and "%.1f%%" or "%.3f%%"):format(Iw)));
                          end;Ow("Size Doubling", Hn(k, ("%.2f%%"):format(_w * 100)) .. Mw(r, (" per roll, x2 again and again up to %dx"):format(qn))); local Gw, Jw = 0, 0; for ew, bw in ipairs(Tw) do
                            Dw, ew = ww > 0 and bw.Weight / ww or 0, Sw(bw.Max- bw.Min, 1.0E-9); local ww, Iw = math.clamp((bw.Max- Pw) / ew, 0, 1), _w;Gw += Dw * (ww + Iw * (math.clamp((bw.Max- Pw / 2) / ew, 0, 1)- ww));ew = (bw.Min + bw.Max) / 2;ww, Iw = (1- _w) * ow(jn, ew), _w;bw = Iw * ow(jn, math.min(ew * 2, qn));Jw = Jw + Dw * (ww + bw);
                          end;dw("RESULT PREDICTION", Ww);Ow("Bigger Than Average Input", Hn(Gw >= 0.5 and s or k, ("%.1f%%"):format(Gw * 100)));Ow("Expected Income", Hn(s, Vw(Jw)));Ow("Mutation", Mw(Ww, "Normal, input mutations are not kept")); for Ww, Gw in ipairs(uw) do
                            pw[Ww] = Gw.Raw;
                          end;Dw = u[22]; local Ww = Dw("Fuse", "PriceFor", pw); if type(Ww) == "number" then
                            Ow("Fuse Cost", Hn(k, (Vw(Ww):gsub("/s$", ""))));
                          end;Ww = Tw[1]; if Ww then
                            Ow("Estimated Value", Hn(s, Vw(ow(jn, Ww.Min)) .. " ~ " .. Vw(ow(jn, Ww.Max))) .. vw .. Mw(r, "at ") .. Hn(Ww.Color, yn(Ww))); for k, k in ipairs(Tw) do
                              Ww = if k.Max > Ww.Max then k else Ww;
                            end;Ow("Best Case", Hn(Ww.Color, yn(Ww)) .. "  " .. Hn(s, Vw(ow(jn, Ww.Max))));
                          end;
                        else
                          Zw(("Load %d more of the same species to see the odds"):format(3- #uw));
                        end;
                      end;
                    end;
                  else
                    gw();Uw(Hn(r, "Fuse machine data is not available yet"));
                  end;xn = nw + 1; for r = xn, #zw, 1 do
                    zw[r].Set({Visible = false });
                  end; for r = Cw + 1, #cw, 1 do
                    cw[r].Frame.Set({Visible = false });
                  end;Dn();aw = 2;
                end;Fw = function ()
                  if aw > 0 or Rw then
                    if aw > 0 then
                      aw -= 1;
                    end;pcall(Dn);
                  end;
                end;hw["Fuse Predictor"]:Surface({Name = "Fuse Predictor", Layout = "free", Style = Xw(42), Build = function (r)
                  rw = r;r:SetDock(5, {Gap = 0.22, DividerColor = H(170, 174, 184)}); local H = r:Dock();Ew.Icon, Ew.Name, Ew.Rarity, Ew.Info = z(H, nil, 5, 0.26, 8), mw(H, 5.8, nil, 9), Bw(H, 5.8, nil, 9), r:Text({Parent = H, X = 5.8, Y = 1.2, Height = 3.8, Wrap = false, ZIndex = 9});r:OnResize(function (H, H, z)
                    if H == Kw then
                      if z == lw then
                        return;
                      end;
                    end; local s, k = H / Sw(z, 1), 0.9 / Sw(r:TextSize(), 1);Kw, lw, tw, sw, aw, kw = H, z, s, z, 2, k;Ew.Rarity.Set({StrokeThickness = kw}); for H, H in ipairs(cw) do
                      H.Rarity.Set({StrokeThickness = kw});
                    end;
                  end);iw = true;
                end });
              end;
              end);

      D("22_prio#1", function ()
        local H = Color3.fromRGB; local r = UDim2.fromOffset; local z = UDim2.fromScale; local s, k = UDim2.new, Enum; local Ww = Color3.new(1, 1, 1); local uw = Color3.new(0, 0, 0); local Gw = H(62, 64, 84); local Dw = Vector2.new(0.5, 0.5); local Sw = Vector2.new(0, 0.5); local mw = Vector2.new(1, 0.5); local gw, Tw = k.TextXAlignment.Center, {};vm_append(Tw, 0, H(150, 255, 110), H(40, 200, 60)); local nw = {};vm_append(nw, 0, H(70, 72, 90), H(46, 48, 62)); local Bw = {};vm_append(Bw, 0, H(96, 100, 124), H(52, 54, 70)); local iw = {};vm_append(iw, 0, {H(255, 240, 150), H(255, 176, 30)}, {H(245, 248, 255), H(160, 170, 190)}, {H(255, 200, 150), H(190, 110, 50)}); local Cw = {};Cw.TextColor3 = H(196, 202, 222);Cw.TextTruncate = k.TextTruncate.AtEnd; local Fw = Font.new("rbxassetid://12187365977", k.FontWeight.Bold); local Ew, Vw = Font.new("rbxasset://fonts/families/GothamSSm.json", k.FontWeight.Medium), {}; local Jw, ow, Pw = {"StealFilter", "Steal Filter Eggs", U.egg, 77, 255, 122, "Steal:filter"}, {"Butterfly", "Butterfly Bloom", U.net, 120, 230, 255, "Bloom"}, {"Place", "Auto Place Egg", U.pet, 255, 194, 77};vm_append(Vw, 0, Jw, {"Star", "Shooting Star", "rbxassetid://118070800707365", 255, 238, 140}, {"Bounty", "Bounty Hunt", "rbxassetid://138991301048894", 200, 230, 255}, {"TundraFight", "Tundra Boss Fight", "rbxassetid://104395195274049", 140, 215, 255}, {"Market", "Black Market", "rbxassetid://110752639580758", 255, 90, 90}, {"Eclipse", "Cosmic Eclipse", "rbxassetid://93377699933947", 199, 125, 255}, {"Relic", "Alien Relics", "rbxassetid://99395515128275", 181, 255, 165}, ow, {"StealWisp", "Steal Wisp Quest Eggs", "rbxassetid://117266037162644", 150, 255, 220, "Steal:wisp"}, {"StealIndex", "Steal Missing Index Eggs", "rbxassetid://72512465543867", 127, 216, 255, "Steal:index"}, Pw, {"Essence", "Auto Mutate", U.essence, 90, 235, 255, "Mutate"}, {"Fish", "Alien Fishing", "rbxassetid://99395515128275", 120, 200, 255}, {"TundraForge", "Tundra Forge", "rbxassetid://131777461113935", 160, 220, 255}, {"Tundra", "Tundra Frost Hearts", "rbxassetid://104395195274049", 120, 190, 255}, {"Treadmill", "Treadmill", "rbxassetid://116351329433541", 255, 140, 70}); local Jw, Mw, Xw, pw, ww, ew, vw, bw, Uw, Iw, rw, cw, zw, Yw, tw, sw, kw, Kw, lw = {}, {}, "ChilliLibrary/SAE_Priority.json", {}, false, 0; for dw, Zw in ipairs(Vw) do
          Jw[dw], Mw[Zw[1]] = Zw[1], Zw;
        end; local dw, Zw = {}, u[20];Zw.rank = dw; local function Ow(Rw)
          for aw, Nw in ipairs(Rw) do
            dw[Mw[Nw][7] or Nw] = aw;
          end;dw["Steal:pick"], dw.Combat = 0, dw.Treadmill- 0.5;dw.Machine, dw.WispGo = dw.Bloom + 0.1, dw["Steal:wisp"] + 0.1;Rw = u[20];dw.Steal = #Rw.pick > 0 and 0 or math.min(dw["Steal:index"], dw["Steal:wisp"], dw["Steal:filter"]);
        end; local function dw(Rw, aw, Nw)
          local _w = Instance.new(Rw); for Rw, qn in next, Nw, nil do
            _w[Rw] = qn;
          end;_w.Parent = aw; return _w;
        end; local function Rw(aw, Nw, _w)
          local qn = aw:FindFirstChild("Paint") or dw("UIGradient", aw, {Name = "Paint"});qn.Color, qn.Rotation = ColorSequence.new(Nw[1], Nw[2]), _w or 90; return qn;
        end; local function aw(Nw, _w, qn)
          qn.BorderSizePixel = 0; return dw(Nw, _w, qn);
        end; local function Nw(_w, qn)
          dw("UICorner", _w, {CornerRadius = UDim.new(qn, 0)});
        end; local function _w(qn, Hn, yn, Wn)
          return dw("UIStroke", qn, {Color = Hn or uw, Thickness = yn or 1.5, Transparency = Wn or 0, ApplyStrokeMode = k.ApplyStrokeMode.Border});
        end; local function qn(Hn, yn)
          dw("UIStroke", Hn, {Color = uw, Thickness = yn, LineJoinMode = k.LineJoinMode.Round});
        end; local function uw(Hn, yn, Wn)
          local un = dw("TextLabel", Hn, {BackgroundTransparency = 1, TextColor3 = Ww, TextXAlignment = k.TextXAlignment.Left, TextYAlignment = k.TextYAlignment.Center, TextScaled = true, Text = "", FontFace = yn}); for Hn, yn in next, Wn, nil do
            un[Hn] = yn;
          end;dw("UITextSizeConstraint", un, {MaxTextSize = 18, MinTextSize = 1}); return un;
        end; local function Hn(yn, Wn)
          yn:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize = Wn;
        end; local function yn(Wn)
          for un, An in next, pw, nil do
            local Gn = bw[un];Rw(An.Badge, iw[Gn] or Bw);An.Number.Text, An.Title.Text = tostring(Gn), Mw[un][2];An.Stroke.Color, An.Stroke.Transparency, An.Paint.Enabled = Gn == 1 and Ww or Gw, Gn == 1 and 0 or 0.2, Gn == 1;An.Glow.BackgroundTransparency = un == lw and os.clock() < ew and 0.55 or 0.82; local Bw, fn = ipairs, An.Btn; for hn, xn in Bw(fn) do
              local Dn = hn == 1 and Gn > 1 or hn == 2 and Gn < #vw;xn.b.Active, xn.b.BackgroundTransparency = Dn, Dn and 0 or 0.55;Rw(xn.b, Dn and Tw or nw); for nw, nw in ipairs(xn) do
                nw.BackgroundColor3 = Dn and Ww or H(128, 132, 150);
              end;xn.s.Visible = Dn;
            end;Bw = kw;fn = r(Kw, Bw + (Gn- 1) * (tw + sw)); if Wn then
              if ww then
                G("TweenService"):Create(An.Frame, TweenInfo.new(0.22, k.EasingStyle.Quad, k.EasingDirection.Out), {Position = fn}):Play();
              else
                An.Frame.Position = fn;
              end;
            else
              An.Frame.Position = fn;
            end;An.Frame.ZIndex = un == lw and 2 or 1;
          end;
        end; local function nw(Bw, Wn, un)
          local function An(Gn)
            return math.floor(un * Gn);
          end; local Gn, fn, hn, xn, Dn, jn = math.max(160, Wn), An(3.1), An(5.2), math.max(6, An(0.45)), An(2.9), An(0.45);Kw, tw, sw = xn, Dn, jn;kw = Kw + fn + sw;jn, xn, Wn, Dn = Gn- Kw * 2- math.max(4, An(0.3)), Iw, Iw, r(Kw, Kw);Gn = r(jn, fn);xn.Position = Dn;Wn.Size = Gn;Gn = zw;Gn.Size = r(hn, An(1.9));Gn = rw;Gn.Size = s(0, jn- hn- Kw, 0, math.floor(fn * 0.56));Wn, xn, Dn, Gn = cw, cw, r(0, math.floor(fn * 0.58)), s(0, jn- hn- Kw, 0, math.floor(fn * 0.36));Wn.Position = Dn;xn.Size = Gn;Hn(rw, An(1.45));Hn(cw, An(0.82));Hn(Yw, An(0.95));Wn, hn, xn, fn = math.floor(tw * 0.56), math.floor(tw * 0.74), math.floor(tw * 0.6), An(0.6);Dn = fn + Wn + hn + An(1.1);Gn = math.max(20, jn- Dn- xn * 2- An(1.5)); for Sn, Sn in next, pw, nil do
            Sn.Frame.Size, Sn.Badge.Size, Sn.Badge.Position = r(jn, tw), r(Wn, Wn), s(0, fn, 0.5, 0);Sn.IconBack.Size, Sn.IconBack.Position = r(hn, hn), s(0, fn + Wn + An(0.5), 0.5, 0);Sn.Title.Position, Sn.Title.Size = s(0, Dn, 0.14, 0), s(0, Gn, 0.42, 0);Sn.Sub.Position, Sn.Sub.Size = s(0, Dn, 0.56, 0), s(0, Gn, 0.3, 0);Hn(Sn.Title, An(1.1));Hn(Sn.Sub, An(0.78));Hn(Sn.Number, math.floor(Wn * 0.7));Sn.Holder.Position = s(1, - fn, 0.5, 0);Sn.Holder:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, An(0.4)); for Hn, Hn in ipairs(Sn.Btn) do
              Hn.b.Size = r(xn, xn);
            end;
          end;yn(false);ww = true;jn = kw;xn, An = jn + #vw * (tw + sw) + Kw, Uw;An.Size = s(1, 0, 0, xn);Bw:SetContentLines(xn / un);
        end; local function Bw(ww, tw)
          local sw, kw = {}, {}; for Kw, Kw in ipairs(type(ww) == "table" and ww or {}) do
            if Mw[Kw] then
              if not (kw[Kw]) then
                kw[Kw] = true;sw[#sw + 1] = Kw;
              end;
            end;
          end; for Kw, Hn in ipairs(Jw) do
            if not (kw[Hn]) then
              ww = 1; for kw = Kw- 1, 1, - 1 do
                local Kw = table.find(sw, Jw[kw]); if Kw then
                  ww = Kw + 1; break;
                end;
              end;table.insert(sw, ww, Hn);
            end;
          end;vw, bw = sw, {}; for ww, kw in ipairs(sw) do
            bw[kw] = ww;
          end; if tw then
            return;
          end;W.wr(Xw, W.enc({Version = 2, Order = sw, Fish2 = true, Ecl2 = true, Tun4 = true })); if Uw then
            pcall(yn, true);
          end;pcall(function ()
            Ow(sw); local ww = u[20]; if ww.order then
              local ww = u[20];ww.order();
            end;
          end);
        end; local function ww(tw)
          local sw, kw = Mw[tw], {Btn = {}}; local Mw = H(sw[4], sw[5], sw[6]);kw.Frame = aw("Frame", Uw, {BackgroundColor3 = H(18, 18, 26), BackgroundTransparency = 0.05});Nw(kw.Frame, 0.22);kw.Stroke = _w(kw.Frame, Gw);kw.Paint = Rw(kw.Stroke, iw[1], 45);kw.Glow = aw("Frame", kw.Frame, {BackgroundColor3 = Mw, BackgroundTransparency = 0.82, Size = z(1, 1)});Nw(kw.Glow, 0.22); local Gw, iw = kw.Glow, {};iw.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.7), NumberSequenceKeypoint.new(1, 1)});dw("UIGradient", Gw, iw);dw("ImageLabel", kw.Frame, {BackgroundTransparency = 1, Image = "rbxassetid://90325592797235", ImageTransparency = 0.94, ScaleType = k.ScaleType.Tile, TileSize = r(46, 46), Size = z(1, 1)});kw.Badge = aw("Frame", kw.Frame, {AnchorPoint = Sw, BackgroundColor3 = Ww});Nw(kw.Badge, 0.3);_w(kw.Badge);kw.Number = uw(kw.Badge, Fw, {Size = z(1, 1), TextXAlignment = gw});qn(kw.Number, 1.6);kw.IconBack = aw("Frame", kw.Frame, {AnchorPoint = Sw, BackgroundColor3 = Mw, BackgroundTransparency = 0.72});Nw(kw.IconBack, 0.28);_w(kw.IconBack, Mw, 1, 0.45);dw("ImageLabel", kw.IconBack, {AnchorPoint = Dw, BackgroundTransparency = 1, Image = sw[3], Position = z(0.5, 0.5), ScaleType = k.ScaleType.Fit, Size = z(0.82, 0.82)});kw.Title = uw(kw.Frame, Fw, {});qn(kw.Title, 1.5);kw.Sub = uw(kw.Frame, Ew, Cw);kw.Holder = dw("Frame", kw.Frame, {AnchorPoint = mw, AutomaticSize = k.AutomaticSize.XY, BackgroundTransparency = 1});dw("UIListLayout", kw.Holder, {FillDirection = k.FillDirection.Horizontal, VerticalAlignment = k.VerticalAlignment.Center, SortOrder = k.SortOrder.LayoutOrder}); for r = 1, 2, 1 do
            local k = aw("TextButton", kw.Holder, {AutoButtonColor = false, BackgroundColor3 = Ww, LayoutOrder = r, Text = ""});iw = {b = k};Nw(k, 0.32);_w(k); for Sw = 1, 2, 1 do
              sw = Sw == 1;Sw = dw("Frame", k, {AnchorPoint = Dw, BackgroundTransparency = 1, Position = s(0.5, 0, 0.5, sw and 2 or 0), Size = z(0.56, 0.56), ZIndex = sw and 2 or 3}); for Mw = 1, 2, 1 do
                Gw = aw("Frame", Sw, {AnchorPoint = Dw, BackgroundColor3 = sw and H(18, 92, 30) or Ww, Position = z(Mw == 1 and 0.31 or 0.69, 0.5), Rotation = (Mw == 1 and - 45 or 45) * (r == 1 and 1 or - 1), Size = s(0.64, 0, 0.22, 0), ZIndex = sw and 2 or 3});Nw(Gw, 1); if not sw then
                  iw[Mw] = Gw;
                end;
              end; if sw then
                iw.s = Sw;
              end;
            end;kw.Btn[r] = iw;k.Activated:Connect(function ()
              local s = bw[tw]; local Gw = r == 1 and s- 1 or s + 1; if k.Active then
                if not (vw[Gw]) then
                  return;
                end;
              else
                return;
              end; local r = table.clone(vw);r[s] = r[Gw];r[Gw] = tw;Bw(r);Gw = nil;Gw, lw = os.clock() + 0.7, tw;ew = Gw;yn(true);task.delay(0.75, function ()
                if lw == tw then
                  if os.clock() >= ew then
                    pcall(yn, false);
                  end;
                end;
              end);
            end);
          end;pw[tw] = kw;
        end;Pw = W.dec(W.rd(Xw));Zw = type(Pw) == "table" and Pw.Version == 2 and type(Pw.Order) == "table"; local function r(s, k, Gw, Dw)
          local Sw = table.find(s, k); if Sw then
            table.remove(s, Sw); local Sw = table.find(s, Gw); local Gw, iw = table.insert, Sw and (Dw and Sw + 1 or Sw);Gw(s, iw or #s + 1, k);
          end;
        end; if Zw and not (Pw.Fish2 and Pw.Ecl2 and Pw.Tun4) then
          Vw = table.clone(Pw.Order); if not (Pw.Fish2) then
            r(Vw, "Fish", "Treadmill");
          end;r(Vw, "Eclipse", "Star", true);ow = {"TundraFight", "Tundra"}; for s, s in ipairs(ow) do
            if not (table.find(Vw, s)) then
              Vw[#Vw + 1] = s;
            end;
          end;r(Vw, "Star", "StealFilter", true);r(Vw, "TundraFight", "Star", true);r(Vw, "Tundra", "Treadmill");Bw(Vw);
        else
          Bw(Zw and Pw.Order, true);
        end;hw.Priority:Surface({Name = "Task Priority", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 6, MaxLines = 40, BackgroundTransparency = 1, TextColor = Ww, TextStrokeTransparency = 0.7}, Build = function (r)
          Uw = dw("Frame", nil, {BackgroundTransparency = 1, Size = z(1, 0)});Iw = dw("Frame", Uw, {BackgroundTransparency = 1});rw = uw(Iw, Fw, {Text = "TASK PRIORITY"});Rw(rw, Tw);qn(rw, 2);cw = uw(Iw, Ew, Cw);cw.Text = "Top goes first. A carried egg is always delivered first.";zw = aw("TextButton", Iw, {AnchorPoint = mw, AutoButtonColor = false, BackgroundColor3 = Ww, Position = z(1, 0.5), Text = ""});Nw(zw, 0.35);_w(zw);Rw(zw, {H(255, 196, 60), H(255, 60, 40)});Yw = uw(zw, Fw, {Text = "RESET", Size = z(1, 1), TextXAlignment = gw});qn(Yw, 1.5);zw.Activated:Connect(function ()
            lw, ew = nil, 0;Bw(Jw);
          end); local H = vw; for z, z in ipairs(H) do
            ww(z);
          end;r:Attach(Uw, r:Root());r:OnResize(function (H, r, z)
            nw(H, r, math.max(8, z));
          end);
        end }); local H, r = {pick = "picked egg", index = "missing index egg", wisp = "wisp egg", filter = "filter egg", wait = "egg at daybreak"}, {Market = "Black Market", Relic = "Alien Relics", Fish = "Alien Fishing", Star = "Shooting Star", Place = "Auto Place Egg", Mutate = "Auto Mutate", Bloom = "Butterfly Bloom", WispGo = "Wisp quest", Machine = "Butterfly machine", IslandWars = "Cursed Island Wars", Capture = "Capture The Egg", Tundra = "Tundra Boss", TundraFight = "Tundra Boss Fight", TundraForge = "Tundra Forge", Lab = "Abandoned Lab", Bounty = "Bounty Hunt", Crossing = "Frozen Crossing", Stage = "Wait for the field", NightHome = "Night, safe zone", GoTo = "Go to egg", Combat = "Auto hit", Banjo = "Banjo cricket"}; local z = d("prio", hw.Priority:Text("Task Queue", "Idle")); local function s(k, Ww)
          if k.name == "Steal" then
            local uw; if Ww then
              uw = Ww;
            else
              local Ww = u[20];uw = Ww.stealKind;
            end; return "Steal " .. (H[uw] or "egg");
          end; return r[k.name] or k.name;
        end; local H = Hw({name = "PrioInfo", gap = 1, info = true });H.on = function ()
          local r = jw("Farm"); local k; if r then
            k = r;
          else
            local r = u[25];k = r.farmHud;
          end; return k;
        end;H.fn = function ()
          local H = u[20]; local r, k, Ww, uw = H.queue or {}, {}, u[4]; if Ww then
            uw = Ww;
          else
            local Gw, Gw = u[20], os.clock()- (u[20].mvEnd or 0) < 2; if Gw then
              H = u[20];uw = H.lastMV;
            else
              uw = Gw;
            end;
          end;H, Ww = uw or nil, ipairs; for Gw, Gw in Ww(r) do
            if Gw ~= H then
              if Gw.name ~= "Stage" then
                if Gw.name ~= "NightHome" then
                  local Dw, Sw, mw = #k + 1, Gw.name == "Steal"; if Sw then
                    uw = u[20];mw = uw.stealNext;
                  else
                    mw = Sw;
                  end;k[Dw] = s(Gw, mw or nil);
                end;
              end;
            end;
          end;Ww, r = H and s(H, H.name == "Steal" and type(H.plan) == "table" and H.plan.kind or nil) .. (H.idle and " (waiting)" or ""); if Ww then
            r = Ww;
          else
            H = nil;H, r = u[20], os.clock()- (u[20].treadAt or 0) < 3 and "Treadmill";
          end;H, uw, Ww = r or "Idle", u[20], u[20];uw.doing = H;Ww.next = k;z("Doing now: " .. H .. " | Next 1: " .. (k[1] or "Nothing") .. " | Next 2: " .. (k[2] or "--") .. " | Next 3: " .. (k[3] or "--") .. (#k > 3 and " +" .. #k- 3 or ""));
        end;Ow(vw);
      end);
      local function H(r)
        local z, s, k = ipairs, {}, u[1];
        vm_append(s, 0, k.Character or (I()), I());
        for k, k in z(s) do
          for z, z in ipairs(k and k:GetChildren() or {}) do
            if z:IsA("Tool") then
              if r(z) then
                return z;
              end;
            end;
          end;
        end;
      end;
      local r, z = {}, {};
      local s, k = - 1000000000, false;
      u[20].weaponId, u[20].weaponName = {}, {};
      u[20].wVer = 0;
      local function Ww(uw, Gw, Dw)
        if r[uw] == nil then
          z[#z + 1] = uw;
        end;
        r[uw] = Gw;
        local Gw, Sw = u[20];
        Sw, Gw.weaponName[uw], u[20].weaponId[Dw] = u[20], Dw, uw;
        Sw = u[20];
        Sw.wVer = Sw.wVer + 1;
      end;
      local function uw()
        if k then
          return;
        elseif os.clock()- s < 5 then
          return;
        end;
        s = os.clock();
        local s = u[34];
        local Gw, Dw = s.Gears;
        if Gw then
          s = u[34];
          Dw = s.Gears.Directory;
        else
          Dw = Gw;
        end;
        if type(Dw) ~= "table" then
          return;
        end;
        for Gw, Sw in next, Dw, nil do
          s = type(Sw) == "table" and Sw.BatControllerData;
          if s or type(Sw) == "table" and Sw.ToolController == "Slap" or Gw == "Raygun" or tostring(Gw):lower():find("scrambl") then
            Ww(Gw, s and tonumber(s.RangeBonus) or - 1, type(Sw) == "table" and Sw.DisplayName or Gw);
          end;
        end;
        table.sort(z, function (s, Gw)
          return r[s] > r[Gw] or r[s] == r[Gw] and s < Gw;
        end);
        k = #z > 0;
      end;
      uw();
      local function s(k)
        return k:GetAttribute("GearName") or k.Name;
      end;
      u[20].weaponIcon = function (k)
        local Gw = u[34];
        local Dw, Sw = Gw.Gears;
        if Dw then
          Gw = u[34];
          Sw = Gw.Gears.Directory;
        else
          Sw = Dw;
        end;
        Gw, Dw = type(Sw) == "table";
        if Gw then
          local mw = u[20];
          Dw = Sw[mw.weaponId[k] or k];
        else
          Dw = Gw;
        end;
        return type(Dw) == "table" and Dw.Icon or nil;
      end;
      u[20].ownedWeapons = function ()
        uw();
        local k = u[67];
        local Gw = k();
        local Dw, Sw, mw, gw, Tw = type(Gw) == "table" and type(Gw.GearInventory) == "table" and table.clone(Gw.GearInventory) or {}, {}, ipairs, {}, u[1];
        vm_append(gw, 0, Tw.Character, I());
        for Gw, Gw in mw(gw) do
          for mw, mw in ipairs(Gw and Gw:GetChildren() or {}) do
            if mw:IsA("Tool") then
              Tw = s(mw);
              Dw[Tw] = true;
              if r[Tw] == nil then
                if mw:GetAttribute("IsBat") == true then
                  Ww(Tw, 0, Tw);
                end;
              end;
            end;
          end;
        end;
        k = ipairs;
        for Ww, Gw in k(z) do
          if Dw[Gw] then
            Ww = nil;
            Ww, Sw[#Sw + 1] = u[20], u[20].weaponName[Gw];
          end;
        end;
        return Sw;
      end;
      local function k(Ww)
        local Gw, Dw = r[s(Ww)] ~= nil or Ww:GetAttribute("IsBat") == true;
        if Gw then
          Dw = Gw;
        else
          local Gw = Ww:GetAttribute("ItemType");
          Dw = (if Gw then not Gw else
            not Ww:GetAttribute("GearName")) and (Ww.Name:lower():find("bat") or Ww.Name:lower():find("sword") or Ww.Name:lower():find("hammer"));
          end;
          return Dw;
        end;
        u[20].raygun = function (Ww)
          return Ww and s(Ww) == "Raygun";
        end;
        u[20].scrambler = function (Ww)
          local Gw, Dw = Ww and r[s(Ww)] == - 1;
          if Gw then
            local Sw = u[20];
            Dw = not Sw.raygun(Ww);
          else
            Dw = Gw;
          end;
          return Dw;
        end;
        local function Ww(Gw)
          local Dw, Sw = i() >= (tonumber(Gw:GetAttribute("CooldownEndTime")) or 0);
          if Dw then
            local mw = u[20];
            Sw = not (mw.raygun(Gw) and Gw:GetAttribute("CooldownActive") == true);
          else
            Sw = Dw;
          end;
          return Sw;
        end;
        u[20].wReady = Ww;
        local Gw = {i = 1, at = 0};
        u[20].bat = function ()
          uw();
          local uw, Dw, Sw, mw = {}, ipairs, {}, u[1];
          vm_append(Sw, 0, mw.Character or (I()), I());
          mw = nil;
          local gw = - 2;
          for Tw, nw in Dw(Sw) do
            local Bw, iw = ipairs, nw and nw:GetChildren() or {};
            for Cw, Fw in Bw(iw) do
              if Fw:IsA("Tool") then
                if k(Fw) then
                  nw, Tw = r[s(Fw)] or 0, u[25];
                  if Tw.weap then
                    Cw = u[25];
                    if Cw.weap[s(Fw)] then
                      if not (uw[s(Fw)]) then
                        uw[s(Fw)] = Fw;
                      end;
                    end;
                  end;
                  if nw >= 0 then
                    if mw then
                      if nw > gw then
                        mw, gw = Fw, nw;
                      else
                      end;
                    else
                      mw, gw = Fw, nw;
                    end;
                  else
                  end;
                else
                end;
              else
              end;
            end;
          end;
          Dw = {};
          for k, k in ipairs(z) do
            if uw[k] then
              Dw[#Dw + 1] = uw[k];
            end;
          end;
          if #Dw == 0 then
            return mw, math.max(gw, 0);
          end;
          if #Dw > 1 then
            if Gw.i > #Dw then
              Gw.i = 1;
            end;
            uw, mw = Gw.i % #Dw + 1, u[20];
            uw = if mw.raygun(Dw[uw]) then if Ww(Dw[uw]) then
              uw
            else
              uw % #Dw + 1
            else
              uw;
              local z, k, mw = os.clock()- Gw.at, Gw.i == 2;
              if k then
                Sw = u[25];
                mw = Sw.swapT2;
              else
                mw = k;
              end;
              k = nil;
              if mw then
                k = mw;
              else
                local Sw = u[25];
                k = Sw.swapT;
              end;
              local Sw, mw = z >= (k or 0.35);
              if Sw then
                mw = Sw;
              else
                z = Ww(Dw[Gw.i]);
                mw = if z then not z else
                  Ww(Dw[uw]);
                end;
                if mw then
                  Gw.i, Gw.at = uw, os.clock();
                end;
              else
                Gw.i = 1;
              end;
              uw = Dw[Gw.i];
              return uw, math.max(r[s(uw)] or 0, 0);
              end;

      D("31_bloom#1", function ()
        local r, z = {Radiant = "Golden", Amethyst = "Purple", Sapphire = "Blue", Emerald = "Green"}, {Green = 1, Blue = 2, Purple = 3, Golden = 4}; local s = Hw({name = "Bloom", mover = true, gap = 1, pri = 5, soft = true }); local k, Ww, uw = hw["Butterfly Bloom"], {{"Green", "rbxassetid://107744695034799", "#5BE873"}, {"Blue", "rbxassetid://89995151383384", "#5FA2FF"}, {"Purple", "rbxassetid://121235713836098", "#C27BFF"}, {"Golden", "rbxassetid://98126365702697", "#FFD452"}, {"Essence", "rbxassetid://114750647204247", "#6FF0FF"}}, {texts = {}, shown = {}};k:Surface({Name = "Butterflies", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 3.3, MaxLines = 3.3, AutoHeight = true, BackgroundTransparency = 0.35, TextColor = Color3.fromRGB(255, 255, 255), TextStrokeTransparency = 0.7}, Build = function (Gw)
          uw.st = Gw:Text({X = 0.7, Y = 0.15, Width = 1, Height = 1.1, Scale = 1, Wrap = false, Text = "Off", Color = "#FFFFFF", TextStrokeTransparency = 0.6}); local Dw, Sw = {}, 24; for mw, gw in ipairs(Ww) do
            local Tw = 0.7 + (mw- 1) * 4.7;Dw[mw] = Gw:Image({X = Tw, Y = 1.35, Width = 1.85, Height = 1.85, Image = gw[2], BackgroundTransparency = 1});uw.texts[gw[1]] = Gw:Text({X = Tw + 2.05, Y = 1.6, Width = 3, Height = 1.35, Scale = 1.2, Wrap = false, Text = "0", Color = gw[3], TextStrokeTransparency = 0.6});
          end;Gw:SetContentLines(3.3); function uw.lay()
            local mw, gw = {}, 0; for Tw, nw in ipairs(Ww) do
              mw[Tw] = 2.05 + #(uw.shown[nw[1]] or "0") * 0.62;gw += mw[Tw];
            end; local Tw, nw = math.max(0.5, (Sw- 1.4- gw) / (#Ww- 1)), 0.7; for gw, Bw in ipairs(Ww) do
              Dw[gw].Set({X = nw}); local Ww, Dw = uw.texts, Bw[1]; local Bw, iw = Ww[Dw].Set, {X = nw + 2.05};iw.Width = mw[gw]- 2.05 + 0.3;Bw(iw);nw += mw[gw] + Tw;
            end;
          end; local Ww;Gw:OnResize(function (Gw, Gw, Dw)
            if Gw ~= Ww then
              Ww = Gw;Sw = Gw / math.max(Dw, 1);uw.lay();
            end;
          end);
        end }); local Ww = R(k, "Auto Butterfly Bloom", "bloom", false, function (Gw)
          if not (Gw) then
            yw(s);
          end;
        end);a(k, "Catch Mode", "bfMode", {"Stand", "Chase", "Circle", "Patrol"}, "Stand", nil, false, nil, Ww);a(k, "Catch Priority", "bfPri", {"Rarest", "Nearest"}, "Rarest", nil, false, "Only for Chase mode", Ww); local Gw = {Golden = true, Purple = true, Blue = true, Green = true }; local Dw, Sw = N({"Radiant Butterfly", "Amethyst Butterfly", "Sapphire Butterfly", "Emerald Butterfly"}, function (mw)
          return U[r[mw:match("^(%a+)")]];
        end);Sw(k:Dropdown("Catch Butterflies", Dw, {"Radiant Butterfly", "Amethyst Butterfly", "Sapphire Butterfly", "Emerald Butterfly"}, function (Dw)
          Gw = {}; for mw, gw in ipairs(Dw) do
            mw = r[gw:match("^(%a+)")]; if mw then
              Gw[mw] = true;
            end;
          end;
        end, true, "Only for Chase mode", Ww));_(k, "Tween Speed  ", "bfSpeed", 100, 600, 320, "studs/s", 10, nil, nil, Ww); local Dw, mw, gw = {}, ipairs, {"Spawned", "Escaped"}; for Tw, Tw in mw(gw) do
          Ww = u[39];Sw = Ww:FindFirstChild("RE/Butterflies/" .. Tw); if Sw then
            L(Sw.OnClientEvent, function (Ww, Sw)
              local gw = type(Ww) == "table" and Ww or type(Sw) == "table" and Sw; if gw then
                if gw.Id then
                  Dw[gw.Id] = gw;
                end;
              end;
            end);
          end;
        end;k = u[39];mw = k:FindFirstChild("RE/Butterflies/Removed"); if mw then
          L(mw.OnClientEvent, function (Ww)
            Dw[Ww] = nil;
          end);
        end; local Ww, Sw = 14, 0;pcall(function ()
          Ww = tonumber(require(h.Shared.Flags.ButterflyFlags).NetReach:Get()) or Ww;
        end); local function gw()
          local Tw = tonumber(workspace:GetAttribute("ButterflyBloomEndsAt")); return workspace:GetAttribute("Event_ButterflyBloom") == true and (if Tw then i() < Tw else not Tw);
        end; local function Tw()
          local nw = tonumber(workspace:GetAttribute("ButterflyBloomEndsAt")); return math.min(nw and nw- i() or 1 / 0, t());
        end; local function nw()
          local Bw = u[15]; local iw, Cw, Fw = Bw(), Tw() > 25; if Cw then
            Fw = Cw;
          else
            if iw then
              Bw = nil;Bw, Fw = u[28], (iw.Position- u[28](7240, 74, - 364)).Magnitude < 300;
            else
              Fw = iw;
            end;
          end; return Fw;
        end; local function Bw()
          local iw = u[54]; return iw("Areas", "ButterflyBloom", "Bounds");
        end; local function iw()
          local Cw = u[67]; local Fw = Cw(); return Fw and type(Fw.Butterflies) == "table" and Fw.Butterflies or {};
        end; local function Cw()
          local Fw, Ew = iw().NetClaimed == true; if Fw then
            Ew = Fw;
          else
            local Fw = u[1];Ew = Fw:GetAttribute("EnchantedTreeUnlocked") == true;
          end; return Ew;
        end; local Fw = u[20];Fw.bloomWants = function ()
          local Fw = u[25]; return Fw.bloom and gw() and nw() and Cw();
        end; local function Fw(Ew)
          local Vw = u[20];Vw.bfSay = Ew;
        end; local function Ew(Vw)
          return Vw:GetAttribute("ButterflyNet") == true or Vw:GetAttribute("ItemType") == "ButterflyNet" or Vw.Name == "Butterfly Net";
        end; local Vw = RaycastParams.new();Vw.FilterType = Enum.RaycastFilterType.Exclude; local function Jw(ow)
          local Pw, Mw = {}, u[1];vm_append(Pw, 0, Mw.Character, workspace:FindFirstChild("ButterflyBloomSwarm"));Vw.FilterDescendantsInstances = Pw; local Xw, Xw, Xw, pw = u[28], u[28], workspace:Raycast(ow + u[28](0, 25, 0), u[28](0, - 120, 0), Vw), u[8];Mw = pw();pw = nil; if Xw then
            Pw = u[28];pw = Pw(ow.X, Xw.Position.Y + (Mw and Mw.HipHeight or 2) + 1, ow.Z);
          else
            pw = Xw;
          end; return pw or ow;
        end; local function Vw(ow)
          local Pw = u[54]; local Mw = Pw("Machines", "ButterflyStation", ow);ow = Mw and (Mw:FindFirstChild("Anchor") or Mw); return ow and (ow:IsA("BasePart") and ow.Position or ow:IsA("Model") and ow:GetPivot().Position);
        end; local function ow(Pw, Mw)
          local Xw, Xw = u[1], u[1];pcall(u[1].RequestStreamAroundAsync, u[1], Pw); local Xw, pw, ww = u[26], u[27], u[28];Xw(pw(Pw + ww(0, 3, 4)));pw = os.clock() + 0.6; while os.clock() < pw and (Mw()) do
            local Mw, Xw, pw = u[26], u[27], u[28];Mw(Xw(Pw + pw(0, 3, 4)));Mw = u[23];Mw();
          end;
        end; local function Pw(Mw)
          local Xw = u[20]; if Xw.hideTread then
            local pw = u[20];pw.hideTread(20);
          end; if u[13](Mw) then
            Xw = u[14]; if not (Xw(Mw)) then
              return false;
            end;
          else
            return false;
          end;Xw = u[15]; local pw, ww = Xw(), u[47]; local ew, ew = u[28], ww() + u[28](0, 3, 0); if pw then
            Xw = u[16]; if Xw(pw.Position) then
              if (pw.Position- ew).Magnitude > 6 then
                ww = u[53]; return ww(ew, Mw, 250);
              end;
            end;
          end; return true;
        end; local function Mw(Xw, pw)
          local ww = u[1]; local ew = ww.Character; local function vw()
            local bw = pw(); local pw; if bw then
              local Uw = u[1];pw = Uw.Character == ew;
            else
              pw = bw;
            end; return pw;
          end;ww = u[15]; local pw = ww(); if pw then
            ww = u[16]; if ww(pw.Position) then
              if not (Pw(vw)) then
                return false;
              end;
            end;
          end;ww = u[20]; return ww.reach(Xw, vw);
        end; local function Xw(pw)
          local ww = Vw("NetStand"); if ww then
            local ew = u[20]; if not (ew.enterTree(pw)) then
              return false;
            end;
          else
            return false;
          end; local ew = false; for vw = 1, 5, 1 do
            if not (pw()) then
              break;
            end;ow(ww, pw);vw = u[9]; local pw, bw = vw("RF/Butterflies/AskClaimNet");ew = pw and bw == true; if ew then
              break;
            end;task.wait(0.8);
          end;ww = u[20];ww.leaveTree(); return ew or iw().NetClaimed == true;
        end; local pw;pcall(function ()
          pw = require(h.Controllers.Game.AdminAbuseClientController.Events.ButterflyBloom.Swarm);
        end); local function ww(ew, vw)
          local bw, Uw; local Iw = u[34]; local rw, cw, zw = Iw.Cat, i(), {}; local function Yw(tw, sw, kw)
            if typeof(kw) ~= "Vector3" then
              return;
            else
              local Kw = Gw; if not (Kw[sw.Tier]) then
                return;
              end;
            end; local Gw, Gw, Gw = u[25], u[25], (kw- ew).Magnitude / u[25].bfSpeed- (u[25].bfPri ~= "Nearest" and (z[sw.Tier] or 0) * 1000 or 0)- (tw == vw and 1 or 0); if if bw then
              Gw < Uw
            else
              not bw then
                bw, Uw = {id = tw, p = kw, f = sw}, Gw;
              end;
            end; if pw then
              if pw.Each then
                pcall(function ()
                  local z = pw; for Gw, pw in z.Each() do
                    local z, ew = type(pw) == "table" and pw.Flight, type(pw) == "table" and pw.Body; if type(z) == "table" then
                      if typeof(ew) == "Instance" then
                        pw = z.Id or Gw;zw[pw] = true;Yw(pw, z, ew:IsA("BasePart") and ew.Position or ew:IsA("Model") and ew:GetPivot().Position);
                      end;
                    end;
                  end;
                end);
              end;
            end; if rw and not next(zw) then
              for z, Gw in next, Dw, nil do
                if not (zw[z]) then
                  local Dw, pw = pcall(rw.PositionAt, Gw, cw); if Dw then
                    Yw(z, Gw, pw);
                  end;
                end;
              end;
            end; if bw then
              local z, Gw = pcall(rw and rw.VelocityAt, bw.f, cw); local Dw, pw = z and typeof(Gw) == "Vector3"; if Dw then
                Iw = u[28];pw = Iw(Gw.X, 0, Gw.Z);
              else
                pw = Dw;
              end;z = nil; if pw then
                z = pw;
              else
                Dw = u[33];z = Dw;
              end;bw.v = z;
            end; return bw;
            end;s.want = function ()
              if not (gw()) then
                return Fw("Waiting for the next Butterfly Bloom");
              end; if not (Cw()) then
                return Fw("Needs the Enchanted Tree for the net, finish the wisp quest");
              end; if t() <= 0 then
                return Fw("Night, waiting");
              end; if not (nw()) then
                local z = table.pack(math.max(Tw(), 0)); return Fw(("Bloom ends in %ds, not worth the trip"):format(vm_unpack(z)));
              end; return Bw() or true;
            end;s.run = function (z, Gw)
              local Dw = u[20]; if not (Dw.needBody()) then
                local Tw = u[20]; if Tw.hideTread then
                  local Tw = u[20];Tw.hideTread(20);
                end; return;
              end;Dw = u[8]; local Tw = Dw(); if not (iw().NetClaimed) then
                Fw("Claiming the butterfly net"); if u[13](Gw) then
                  if not (Xw(Gw)) then
                    return Fw("Could not claim the net");
                  end;
                else
                  return Fw("Could not claim the net");
                end;
              end; local nw, Bw = typeof(z) == "Instance" and z.Position; if nw then
                Bw = nw;
              else
                Dw = u[28];Bw = (Dw(7240, 74, - 364));
              end;Dw = u[15]; local Cw = Dw(); local Xw; if Cw and (Cw.Position- Bw).Magnitude > 300 then
                if os.clock() < Sw then
                  return Fw("Ragdoll TP did not land, trying again soon");
                end;pcall(Tw.UnequipTools, Tw); if not (Pw(Gw)) then
                  return Fw("Stuck on treadmill");
                end;z = u[15];Cw = z(); if Cw then
                  nw = u[16]; if nw(Cw.Position) then
                    Dw = u[17]; if not (Dw(Gw, "Butterfly bloom")) then
                      return;
                    end;
                  end;
                end; if not (Pw(Gw)) then
                  return Fw("Stuck on treadmill");
                end; local pw = u[28]; local ew, vw = Jw(Bw + pw(0, 0, 6)), u[1]; local bw = vw.Character; local function Uw()
                  local Iw = Gw(); local rw; if Iw then
                    local cw = u[1];rw = cw.Character == bw;
                  else
                    rw = Iw;
                  end; return rw;
                end;vw = false; for Iw = 1, 2, 1 do
                  Fw(("Ragdoll TP to the bloom (try %d/2)"):format(Iw));vw = Aw(function ()
                    return ew;
                  end, Uw); if vw then
                    break;
                  elseif not (Uw()) then
                    break;
                  end;task.wait(0.5);
                end;pw = u[1]; if pw.Character ~= bw then
                  return Fw("Reset, going back to the safe zone");
                end;vw = vw or (if Gw() then if Mw({Pos = ew, Name = "the bloom"}, Gw) then
                  true
                else
                  vw
                else
                  vw);pw = u[1]; if pw.Character ~= bw then
                    return Fw("Reset, going back to the safe zone");
                  end; if not vw then
                    Sw = os.clock() + 10; return Fw("Ragdoll TP did not land, trying again soon");
                  end;Xw = Cw;
                else
                  Xw = Cw;
                end; local Sw, Cw, pw, ew = os.clock(), os.clock(), 0, u[61]; local vw, bw = L(ew.Stepped, function ()
                  local Uw = u[25]; if Uw.bfMode ~= "Stand" then
                    return;
                  elseif os.clock()- pw < 0.5 then
                    return;
                  end;pw = os.clock(); local pw, Uw = ipairs, table.pack(f:GetPlayers()); for Iw, rw in pw(vm_unpack(Uw)) do
                    Iw = u[1]; for pw, pw in ipairs(rw ~= Iw and rw.Character and rw.Character:GetChildren() or {}) do
                      if pw:IsA("BasePart") then
                        if pw.CanCollide then
                          pw.CanCollide = false;
                        end;
                      end;
                    end;
                  end;
                end), math.huge; local pw = os.clock(); local function Uw(Iw)
                  if Iw.Magnitude < bw- 2 or Iw.Magnitude < 8 then
                    local rw, cw, zw = Iw.Magnitude, os;zw, bw = cw.clock(), rw;pw = zw; return;
                  end; if os.clock()- pw > 1.5 then
                    bw = 1 / 0; local pw, bw = u[26], u[27];pw(bw(Xw.Position + Iw.Unit * math.min(30, Iw.Magnitude) + u[28](0, 6, 0)));
                  end;
                end;nw, z = 0; local pw, bw, Iw = 0;ew, Dw = 0; while Gw() and (gw()) and t() > 0 do
                  local rw = u[15];Xw = rw();rw = u[8];Tw = rw(); if Xw and Tw then
                    if (Xw.Position- Bw).Magnitude > 600 then
                      break;
                    end;
                  else
                    break;
                  end; if Xw.Anchored then
                    if not (u[13](Gw)) then
                      break;
                    end;
                  end; if os.clock() >= nw or not (z and z.Parent) then
                    nw, z = os.clock() + 0.5, (H(Ew));
                  else
                  end; if z then
                    rw = u[1]; if z.Parent ~= rw.Character then
                      pcall(Tw.EquipTool, Tw, z);
                    end;
                  end;rw = u[25]; local z, Gw = rw.bfMode == "Chase"; if z then
                    Gw = z;
                  else
                    rw = u[25];Gw = rw.bfMode == "Stick";
                  end; if Gw or os.clock() >= pw then
                    pw, Iw = os.clock() + 0.1, ww(Xw.Position, bw);
                  else
                  end;bw = Iw and Iw.id;Gw = u[25];rw, z = Gw.bfMode == "Stick" and "Chase"; if rw then
                    z = rw;
                  else
                    Gw = u[25];z = Gw.bfMode;
                  end; if os.clock() >= ew then
                    ew = os.clock() + 0.5;Fw(z == "Chase" and "Chasing butterflies" or "Catching butterflies");
                  else
                  end; if z == "Chase" then
                    Tw.PlatformStand = false;rw, Gw = Iw and Iw.p; if rw then
                      Gw = rw;
                    else
                      local nw = u[28];Gw = Jw(Bw + nw(0, 0, 6));
                    end; local nw = u[28]; local Fw, Ew = nw(Gw.X- Xw.Position.X, 0, Gw.Z- Xw.Position.Z), Xw.AssemblyLinearVelocity; if Dw then
                    else
                      nw = u[20]; local pw, ww = nw.normalWalk; if pw then
                        local ew = u[20];ww = ew.normalWalk(Tw);
                      else
                        ww = pw;
                      end;Dw = ww or math.max(Tw.WalkSpeed, 16);
                    end; if Iw and Fw.Magnitude <= 40 then
                      nw = u[28]; local pw, ww, ew = nw(Gw.X, math.max(Jw(Gw).Y, Gw.Y- Ww + 4), Gw.Z), Iw.v.Magnitude > 1 and Iw.v.Unit or Fw.Magnitude > 0.5 and Fw.Unit; if ww then
                        ew = ww;
                      else
                        local Ww = u[28];ew = Ww(Xw.CFrame.LookVector.X, 0, Xw.CFrame.LookVector.Z);
                      end; local Ww, nw = u[26], u[27];Ww(nw(pw, pw + ew));Xw.AssemblyLinearVelocity = Iw.v;Tw.WalkSpeed = math.max(Iw.v.Magnitude, 16);Tw:MoveTo(pw + Iw.v);Cw = os.clock();
                    else
                      if Fw.Magnitude > 2 then
                        local Ww, Ww = u[25], math.clamp(Fw.Magnitude * 8, 16, u[25].bfSpeed);Tw.WalkSpeed = Ww;Tw:MoveTo(Xw.Position + Fw); local nw;nw, Xw.AssemblyLinearVelocity = u[28], Fw.Unit * Ww + u[28](0, Ew.Y, 0);nw = u[28];Cw = if nw(Ew.X, 0, Ew.Z).Magnitude > Ww * 0.3 then os.clock() else
                          Cw;
                        else
                          Tw:MoveTo(Xw.Position);Cw = os.clock();
                        end;
                      end; if os.clock()- Cw > 0.5 then
                        Cw = os.clock();Tw.Jump = true;
                      else
                      end;Uw(Fw);Ew = u[23];Ew(); continue;
                    end;Tw.PlatformStand = true;rw = u[28]; local Ww, nw = Jw(Bw + rw(0, 0, 6)), os.clock()- Sw; if z == "Patrol" then
                      Gw, rw = u[28];rw, Ww = u[25], Jw(Bw + Gw(math.sin(nw * u[25].bfSpeed / 180) * 170, 0, 0));
                    else
                      if z == "Circle" then
                        local Cw, Fw, Ew = u[28];Fw, Ew, Ww = u[25], u[25], Jw(Bw + Cw(math.cos(nw * u[25].bfSpeed / 25 / 4) * 25, 0, math.sin(nw * u[25].bfSpeed / 25 / 4) * 25));
                      else
                      end;
                    end;rw = Ww- Xw.Position; if z == "Stand" then
                      Uw(rw);
                    end; if rw.Magnitude > 8 then
                      z = nil;z, Xw.AssemblyLinearVelocity = u[25], rw.Unit * math.min(u[25].bfSpeed, rw.Magnitude / 0.05);
                    else
                      nw, Gw = u[26], u[27];nw(Gw(Ww));
                    end;nw = u[23];nw();
                  end;vw:Disconnect(); if Tw then
                    Tw.PlatformStand = false;Sw = u[33];Tw:Move(Sw); if Dw then
                      Tw.WalkSpeed = Dw;
                    end;
                  end;
                  end;s.on = function ()
                    local z = u[25]; return z.bloom;
                  end;s.ready = function ()
                    local z = u[20]; return z.bloomWants() and t() > 0;
                  end; local z = Hw({name = "BloomInfo", gap = 1});z.on = function ()
                    return jw("Event");
                  end;z.fn = function ()
                    local z = iw(); local Ww, Gw = z.Counts or {}, u[20]; local Dw = Gw.bfRec or {}; local function Sw(Tw)
                      Tw = math.max(0, math.floor(Tw + 0.5)); return ("%d:%02d"):format(Tw // 60, Tw % 60);
                    end; local Tw, nw = tonumber(workspace:GetAttribute("ButterflyBloomEndsAt")), i(); local Bw, Cw = workspace:GetAttribute("Event_ButterflyBloom") == true and (Tw and "Butterfly Bloom live, " .. Sw(Tw- nw) .. " left" or "Butterfly Bloom live") or "Waiting for Butterfly Bloom", u[25];Sw = Cw.bloom;Tw, Gw = if Sw then not Sw else "Off  |  " .. Bw; if Tw then
                      Gw = Tw;
                    else
                      Sw, nw = u[4] == s; if Sw then
                        Cw = u[20];nw = Cw.bfSay;
                      else
                        nw = Sw;
                      end; if nw then
                        local s = u[20];Gw = s.bfSay .. "  |  " .. Bw;
                      else
                        Gw = nw;
                      end;
                    end; local s, Sw = Gw or Bw, {};Sw.Green = Ww.Green;Sw.Blue = Ww.Blue;Sw.Purple = Ww.Purple;Sw.Golden = Ww.Golden;Sw.Essence = z.Essence;l("bst", function ()
                      if not (uw.st) then
                        return;
                      end;uw.st.Set({Text = s}); local z; for s, Ww in next, uw.texts, nil do
                        local Gw = Dw[s] and ("%d/%d"):format(Sw[s] or 0, Dw[s]) or tostring(Sw[s] or 0); if uw.shown[s] ~= Gw then
                          uw.shown[s] = Gw;Ww.Set({Text = Gw});z = true;
                        else
                        end;
                      end; if z then
                        uw.lay();
                      end;
                    end);
                  end; local z, s, Ww = hw["Butterfly Bloom"], false, false; local function uw()
                    local Gw, Dw = u[25], u[25];Gw.bfTrade, Dw.bfSmart = s and not Ww, s and Ww;O();
                  end; local Gw, Dw = z:Toggle("Auto Trade Up", false, function (Sw)
                    s = Sw;uw();
                  end), {};k, mw = {"Emerald To Sapphire", "Sapphire To Amethyst", "Amethyst To Radiant"}, function (s)
                    Dw = {}; for Sw, Tw in ipairs(s) do
                      Sw = Dw;Sw[#Sw + 1] = r[Tw:match("^(%a+)")];
                    end;
                  end;z:Dropdown("Trade Up Tiers", k, {}, mw, true, nil, Gw);z:Toggle("Smart Trade For Essence", false, function (r)
                    Ww = r;uw();
                  end, nil, Gw);R(z, "Auto Craft Essence", "bfCraft", false); local r, s = {Green = 10, Blue = 10, Purple = 50}, {Green = 240, Blue = 115, Purple = 40, Golden = 1};pcall(function ()
                    local Ww, uw = require(h.Shared.Flags.ButterflyFlags), {Green = "GreenToBlueCost", Blue = "BlueToPurpleCost", Purple = "PurpleToGoldenCost"}; for Gw, Sw in next, uw, nil do
                      r[Gw] = tonumber(Ww[Sw]:Get()) or r[Gw];
                    end; for uw in next, s, nil do
                      s[uw] = tonumber(Ww["Essence" .. uw]:Get()) or s[uw];
                    end;
                  end);z = u[20];z.bfRec = s; local function z(Ww)
                    for uw, Gw in next, s, nil do
                      if (Ww[uw] or 0) < Gw then
                        return false;
                      end;
                    end; return true;
                  end; local function Ww(uw)
                    local Gw, Sw, mw, Tw = uw.Green or 0, uw.Blue or 0, uw.Purple or 0, uw.Golden or 0; for nw = 60, 1, - 1 do
                      uw = math.max(0, nw * s.Golden- Tw); local Tw = math.max(0, nw * s.Purple + r.Purple * uw- mw); local mw = math.max(0, nw * s.Blue + r.Blue * Tw- Sw); if Gw >= nw * s.Green + r.Green * mw then
                        return {Green = mw, Blue = Tw, Purple = uw};
                      end;
                    end;
                  end; local uw = Hw({name = "Machine", mover = true, gap = 20, pri = 6, soft = true });uw.on = function ()
                    local Gw = u[25]; local Sw, mw = Gw.bfTrade; if Sw then
                      mw = Sw;
                    else
                      Gw = u[25];mw = Gw.bfSmart;
                    end;Gw = nil; if mw then
                      Gw = mw;
                    else
                      Sw = u[25];Gw = Sw.bfCraft;
                    end; return Gw;
                  end;uw.want = function ()
                    if gw() then
                      return;
                    else
                      local Gw = u[1]; if Gw:GetAttribute("EnchantedTreeUnlocked") ~= true then
                        return;
                      end;
                    end; local Gw, Sw = iw().Counts or {}, u[25]; if Sw.bfCraft then
                      if z(Gw) then
                        return true;
                      end;
                    end;Sw = u[25]; if Sw.bfSmart then
                      local mw = Ww(Gw); return mw and mw.Green + mw.Blue + mw.Purple > 0 or nil;
                    end; local mw, gw = ipairs, Dw; for Tw, Tw in mw(gw) do
                      Sw = u[25]; if Sw.bfTrade then
                        local Sw, Sw = u[25], (Gw[Tw] or 0)- (u[25].bfCraft and s[Tw] or 0); if Sw >= r[Tw] then
                          return true;
                        end;
                      end;
                    end;
                  end; local function Gw(Sw)
                    local mw = u[1]; if mw:GetAttribute("InEnchantedTree") then
                      return true;
                    end;mw = u[54]; local gw = mw("Build", "EnchantedTreeInterior", "Markers", "EnterTrigger", "EnchantedTreeEntrance", "EnchantedTreePrompt");mw = gw and gw.Parent; local Tw = mw and (mw:IsA("Attachment") and mw.WorldPosition or mw:IsA("BasePart") and mw.Position); if not (Tw) then
                      return false;
                    end;mw = u[1]; local nw = mw.Character; local function Bw()
                      local Cw = Sw(); local Sw; if Cw then
                        local Fw = u[1];Sw = Fw.Character == nw;
                      else
                        Sw = Cw;
                      end; return Sw;
                    end; if not (Pw(Bw)) then
                      return false;
                    end;mw = u[15]; local Sw = mw(); if Sw then
                      mw = u[16]; if mw(Sw.Position) then
                        local Cw = u[17]; if not (Cw(Bw, "Enchanted Tree", 0.3)) then
                          return false;
                        end;
                      end;
                    end; if not (Pw(Bw)) then
                      return false;
                    end;mw = u[28];Sw = Tw + mw(0, 0, - 12); for Cw = 1, 2, 1 do
                      Cw = u[15];mw = Cw(); if mw then
                        if Bw() then
                          if t() > 0 then
                            if not ((mw.Position- Sw).Magnitude > 500) then
                              break;
                            end;
                          else
                            break;
                          end;
                        else
                          break;
                        end;
                      else
                        break;
                      end;Cw = u[11];Cw("Ragdoll TP to the Enchanted Tree");Cw = u[28];Aw(Sw + Cw(0, 3, 0), Bw);
                    end;mw = u[1]; if mw.Character ~= nw then
                      return false;
                    end;mw = u[15]; local nw = mw(); if nw then
                      if (nw.Position- Sw).Magnitude > 60 then
                        if not (Mw({Pos = Sw, Name = "the tree"}, Bw)) then
                          return false;
                        end;
                      end;
                    end; for Cw = 1, 4, 1 do
                      Bw, Sw, mw = u[26], u[27], u[28];Bw(Sw(Tw + mw(0, 3, - 6)));pcall(fireproximityprompt, gw);Cw = os.clock() + 4; while true do
                        local Sw, mw = os.clock() < Cw; if Sw then
                          nw = u[1];mw = not nw:GetAttribute("InEnchantedTree");
                        else
                          mw = Sw;
                        end; if not mw then
                          break;
                        end;Sw = u[23];Sw();
                      end;Cw = u[1]; if Cw:GetAttribute("InEnchantedTree") then
                        return true;
                      end;
                    end; return false;
                  end;k = u[20];k.enterTree = Gw; local k = u[20];k.leaveTree = function ()
                    local k = u[54]; local Sw = k("Build", "EnchantedTreeInterior", "Markers", "ExitTrigger"); if Sw then
                      if Sw:IsA("BasePart") then
                        k = u[1]; if not (k:GetAttribute("InEnchantedTree")) then
                          return;
                        end;
                      else
                        return;
                      end;
                    else
                      return;
                    end; local mw, gw = u[26], u[27];mw(gw(Sw.Position + Sw.CFrame.LookVector * (Sw.Size.Z / 2 + 3)));mw = u[23];mw();mw = u[26];mw(Sw.CFrame);mw = os.clock() + 1.5; while true do
                      k = u[1]; if not (k:GetAttribute("InEnchantedTree") and os.clock() < mw) then
                        break;
                      end;gw = u[23];gw();
                    end;gw = u[1]; if gw:GetAttribute("InEnchantedTree") then
                      mw = u[15];C(mw(), Sw);
                    end;
                  end; local function C(k, Sw, mw, ...)
                    local gw = Vw(Sw); if not (gw) then
                      return false;
                    end; for Tw = 1, 3, 1 do
                      ow(gw, mw);Sw = u[9]; local mw, gw, Tw = Sw(k, ...); if mw then
                        if gw ~= false then
                          return true;
                        end;
                      end; if not (tostring(Tw):lower():find("closer")) then
                        return false;
                      end;
                    end; return false;
                  end;uw.run = function (k, uw)
                    k = u[20]; if not (k.needBody()) then
                      return;
                    end; if u[13](uw) then
                      if not (Gw(uw)) then
                        k = u[11]; return k("Could not enter the tree", "warn");
                      end;
                    else
                      local Gw = u[11]; return Gw("Could not enter the tree", "warn");
                    end;k = u[25]; local Gw, Sw = k.bfSmart and Ww(iw().Counts or {}), ipairs;k = Gw and {"Green", "Blue", "Purple"} or {}; for Ww, mw in Sw(k) do
                      Ww = Gw[mw]; for gw = 1, Ww, 1 do
                        gw = u[25]; if gw.bfSmart then
                          if uw() then
                            if not (C("RF/Butterflies/AskTradeUp", "ButterflyMachine", uw, mw)) then
                              break;
                            end;
                          else
                            break;
                          end;
                        else
                          break;
                        end;task.wait(0.15);
                      end;
                    end;k, Gw = ipairs, u[25];Sw = Gw.bfSmart and {} or Dw; for Ww, Dw in k(Sw) do
                      while true do
                        Gw = u[25]; local Sw, mw = Gw.bfTrade and uw() and (iw().Counts or {})[Dw]; if Sw then
                          Ww = nil;Ww, mw = u[25], iw().Counts[Dw]- (u[25].bfCraft and s[Dw] or 0) >= r[Dw];
                        else
                          mw = Sw;
                        end; if not mw then
                          break;
                        end; if not (C("RF/Butterflies/AskTradeUp", "ButterflyMachine", uw, Dw)) then
                          break;
                        end;task.wait(0.15);
                      end;
                    end; for r = 1, 50, 1 do
                      k = u[25]; if k.bfCraft then
                        if uw() then
                          if not (z(iw().Counts or {})) then
                            break;
                          end;
                        else
                          break;
                        end;
                      else
                        break;
                      end; if not (C("RF/Butterflies/AskCraftEssence", "MutationShrine", uw)) then
                        break;
                      end;task.wait(0.3);
                    end;Gw = u[20];Gw.leaveTree();
                  end;
                  end);

      D("31_bloom#2", function ()
        local C, r = Hw({name = "Wisp", gap = 3}), hw["Butterfly Bloom"]; local z = d("wt", r:Text("Wisp Status", "Off"));R(r, "Auto Wisp", "wisp", false);R(r, "Auto Banjo Cricket", "banjo", false);r = u[20];r.wispSay = z;r = u[20]; local s = r.nostat;C.on = function ()
          local k = u[25]; return k.wisp or jw("Event");
        end;r = u[34]; local k = r.Wisp; local function Ww()
          local uw = u[67]; local Gw = uw();uw = Gw and Gw.WispCompanion; return Gw, type(uw) == "table" and uw or nil;
        end; local function uw(Gw)
          if Gw then
            if Gw.Accepted then
              if Gw.Unlocked then
                return;
              end;
            else
              return;
            end;
          else
            return;
          end; return (type(k) == "table" and k.List or {})[tonumber(Gw.Stage) or 1];
        end; local function Gw(Dw, Sw)
          return type(Dw.Progress) == "table" and tonumber(Dw.Progress[Sw.Id]) or 0;
        end; local function Dw(Sw, mw)
          return type(Sw.Claimed) == "table" and Sw.Claimed[mw.Id];
        end; local Sw = {}; local function mw(gw)
          if not (Sw[gw]) then
            local Tw = {};pcall(function ()
              for nw, nw in ipairs(require(h.Data.Areas.Configs[gw]).DropTable) do
                Tw[tostring(nw[1] or nw.Category)] = true;
              end;
            end);Sw[gw] = Tw;
          end; return Sw[gw];
        end; local Sw = {at = 0}; local function gw(Tw)
          if Sw.q == Tw then
            if os.clock()- Sw.at < 2 then
              local nw = Sw; return nw;
            end;
          end; local nw = u[67]; local Bw, iw = nw(), mw(type(Tw.Match) == "table" and Tw.Match.AreaId); local mw, Cw, Fw = X(Bw or {}), {}, {}; for X, Ew in next, Bw and type(Bw.Inventory) == "table" and Bw.Inventory or {}, nil do
            nw = type(Ew) == "table" and (Ew.Category or Ew.AssetCategory);nw = nw and tostring(nw); if nw then
              if iw[nw] then
                if not (Ew.IsFavorite) then
                  if not (Ew.InFuse) then
                    if not (mw[X]) then
                      Cw[nw] = Cw[nw] or {};table.insert(Cw[nw], X);Fw[nw] = (Fw[nw] or 0) + 1;
                    end;
                  end;
                end;
              end;
            end;
          end; for X, mw in pairs(c()) do
            X = type(mw) == "table" and tostring(mw.AssetCategory); if X then
              if iw[X] then
                Fw[X] = (Fw[X] or 0) + 1;
              end;
            end;
          end;Sw = {q = Tw, at = os.clock(), supply = 0}; for X, mw in next, Cw, nil do
            if #mw >= 3 then
              nw, iw = Sw, Sw;nw.ready = {mw[1], mw[2], mw[3]};iw.cat = X;
            end;
          end; for X, X in next, Fw, nil do
            Bw = Sw;Bw.supply = math.max(Sw.supply, X);
          end;nw = Sw; return nw;
        end; local function X(mw)
          local Tw, Tw = Ww(); local nw = uw(Tw); if nw then
            if Dw(Tw, nw) then
              return false;
            end;
          else
            return false;
          end; local Bw = type(nw.Match) == "table" and nw.Match or {}; if nw.Event == "PetFused" then
            return mw.a == Bw.AreaId and gw(nw).supply < 3;
          end; if nw.Event ~= "EggSecured" then
            return false;
          elseif Gw(Tw, nw) >= (tonumber(nw.Target) or 1) then
            return false;
          end; for Tw, iw in next, Bw, nil do
            if Tw == "AreaId" then
              if iw ~= mw.a then
                return false;
              end;
            elseif Tw == "Rarity" then
              nw = M(mw.cat);nw = nw and nw.Rarity; if nw then
                if not (nw.DisplayName == iw) then
                  if not (nw._id == iw) then
                    return false;
                  end;
                end;
              else
                return false;
              end;
            else
              return false;
            end;
          end; return true;
        end; local mw = u[20];mw.wispSteals = function ()
          local mw = u[25]; if not (mw.wisp) then
            return false;
          end; local Tw, Tw = Ww();mw = uw(Tw); if mw then
            if Dw(Tw, mw) then
              return false;
            end;
          else
            return false;
          end; if mw.Event == "EggSecured" then
            return Gw(Tw, mw) < (tonumber(mw.Target) or 1);
          end; return mw.Event == "PetFused" and gw(mw).supply < 3;
        end;r = u[20]; local mw, Tw = r.wantEgg, u[20];Tw.wantEgg = function (r)
          local Tw = u[25]; if Tw.wisp then
            if X(r) then
              return "wisp";
            end;
          end; return mw and (mw(r));
        end; local function X(...)
          local r = u[54]; local mw = r("Build", ...); return mw and (mw:IsA("BasePart") and mw.Position or mw:IsA("Model") and mw:GetPivot().Position);
        end; local function r(mw)
          local Tw = u[67]; local nw = Tw(); if not (nw) then
            return;
          end; if nw.FusionLocked then
            if type(nw.FusionEggReward) == "table" then
              Tw = u[9];Tw("RF/Fusery/FinishReveal");
            end; return z("Fusing for the wisp quest");
          end;Tw = gw(mw); if not (Tw.ready) then
            return z(Tw.supply >= 3 and "Hatching eggs for the fuse quest" or "Stealing eggs for the fuse quest");
          end; local gw, Bw = {}, {}; for iw, iw in ipairs(Tw.ready) do
            gw[iw] = true;
          end; local iw, Cw = ipairs, type(nw.FusionSlots) == "table" and nw.FusionSlots or {}; for Fw, Ew in iw(Cw) do
            if gw[Ew] then
              Bw[Ew] = true;
            else
              Fw = u[9];Fw("RF/Fusery/EjectPet", Ew);task.wait(0.35);
            end;
          end; if nw.FusionInfoAcknowledged == false then
            iw = u[9];iw("RF/Fusery/ConfirmBriefing");task.wait(0.35);
          end;mw, nw = ipairs, Tw.ready; for iw, iw in mw(nw) do
            if not (Bw[iw]) then
              gw = u[9];gw("RF/Fusery/LoadPet", iw);task.wait(0.35);
            end;
          end;Cw = u[9];Cw("RF/Fusery/BeginFuse");Sw.at = 0;Cw = u[74];z("Fusing 3 " .. Cw(Tw.cat) .. " for the wisp quest");
        end;C.fn = function ()
          local C, Sw = Ww(); if not (Sw) then
            return z("Reading quest");
          end; local Ww = type(k) == "table" and tonumber(k.StageCount) or 4; if Sw.Unlocked then
            Z("wst", s, {Stage = ("%d / %d"):format(Ww, Ww), Progress = "Complete"}); return z("Done, the Enchanted Tree is open");
          end; if not (Sw.Accepted) then
            Z("wst", s, {Stage = ("0 / %d"):format(Ww), Progress = "Not accepted"});
          end; local mw = uw(Sw); if mw then
            Z("wst", s, {Stage = ("%d / %d"):format(tonumber(Sw.Stage) or 1, Ww), Progress = ("%d / %d"):format(Gw(Sw, mw), tonumber(mw.Target) or 1)});
          end;mw = u[25]; if not (mw.wisp) then
            return z("Off");
          end; if C.FusionLocked then
            if type(C.FusionEggReward) == "table" then
              mw = u[9];mw("RF/Fusery/FinishReveal");
            end;
          end; if not (Sw.Accepted) then
            mw = type(k) == "table" and tonumber(k.RequiredSpeedPower) or 50000000000; if (tonumber(C.SpeedPower) or 0) < mw then
              return z("Needs " .. P(mw) .. " speed power to meet the wisp");
            end; local s = u[54]; local k = s("Build"); if k then
              if not (k:GetAttribute("EnchantedForestZoneRevealed")) then
                return z("Waiting for the Enchanted Forest to open");
              end;
            else
              return z("Waiting for the Enchanted Forest to open");
            end;s = u[20];s.wispGo = {X("EnchantedForestZone", "WispSpawn"), "Accept"}; return z("Going to accept the quest");
          end;mw = uw(Sw); if mw then
            if not (Dw(Sw, mw)) then
              if Gw(Sw, mw) >= (tonumber(mw.Target) or 1) then
                C = u[9];C("RF/WispCompanion/Request", "Claim", mw.Id); return z("Claimed " .. tostring(mw.Title));
              end;
            end;
          end; if (tonumber(Sw.Stage) or 1) >= Ww then
            if not (Sw.Returning) then
              C = u[9];C("RF/WispCompanion/Request", "BeginReturn");
            end; local C = u[20];C.wispGo = {X("EnchantedForestZone", "Zone13Props", "EnchantedTree", "WispAnchor") or X("EnchantedForestZone", "WispAnchor"), "Return"}; return z("Returning the wisp");
          end; if not mw then
            return z("Reading quest");
          end; if mw.Event == "PetFused" then
            return r(mw);
          end;z(tostring(mw.Title) .. (type(mw.Match) == "table" and mw.Match.Rarity and " - waiting for that egg in this server" or ""));
        end; local C = Hw({name = "WispGo", mover = true, gap = 3, pri = 4});C.on = function ()
          local X = u[25]; return X.wisp;
        end;C.want = function ()
          local X = u[20]; local r, z = X.wispGo; if r then
            X = u[20];z = X.wispGo[1];
          else
            z = r;
          end;X = nil; if z then
            r = u[20];X = r.wispGo;
          else
            X = z;
          end; return X or nil;
        end;C.run = function (C, X)
          local r = C[1]; if u[13](X) then
            local z = u[14]; if not (z(X)) then
              return;
            end;
          else
            return;
          end; local z = u[15]; local s = z(); if s then
            z = u[16]; if z(s.Position) then
              local k = u[17]; if not (k(X, "Wisp", 0.3)) then
                return;
              end;
            end;
          end;s, z = u[1], u[1];pcall(u[1].RequestStreamAroundAsync, u[1], r); local z = u[15]; local s = z(); if not (s) then
            return;
          end; if (s.Position- r).Magnitude > 1200 then
            if t() > 0 then
              z = u[28];Aw(r + z(0, 3, 3), X);
            end;
          end;z = u[15];s = z(); if s then
            if (s.Position- r).Magnitude > 40 then
              local s, k = u[20], u[28]; if not (s.stepTo(r + k(0, 0, 3), X)) then
                return;
              end;
            end;
          end;z = u[8]; local s, k = z(), 0; while true do
            local Ww, uw = s and X() and k < 3; if Ww then
              z = u[15];uw = (z());
            else
              uw = Ww;
            end;Ww = nil; if uw then
              local X = u[15];Ww = (X().Position- r).Magnitude > 6;
            else
              Ww = uw;
            end; if not Ww then
              break;
            end;s:MoveTo(r);k += task.wait(0.2);
          end;task.wait(0.5);z = u[9];z("RF/WispCompanion/Request", C[2]);C = u[20];C.wispGo = nil;
        end;
      end);

      D("34_star#1", function ()
        local C, X = {pay = nil, caught = 0, slipped = 0, askAt = 0, jumped = {}}, u[20];X.SS = C; local r = Hw({name = "Star", mover = true, gap = 0.5, pri = 2});X = hw["Shooting Star"]; local z = X:Text("Shooting Star Status", "Off"); local s = {Set = function (k, k, Ww)
          if k == "Status" then
            z:Set(Ww);
          end;
        end };R(X, "Auto Catch Shooting Star", "star", false, function (X)
          if not (X) then
            yw(r);
          end;
        end); local function X(z)
          if type(z) == "table" then
            if z.Id ~= nil then
              if C.pay then
                if not (C.pay.Id == z.Id) then
                  C.slipped = 0;
                end;
              else
                C.slipped = 0;
              end;C.pay = z;
            end;
          end;
        end; local function z()
          C.askAt = os.clock() + 15;task.spawn(function ()
            local k = u[9]; local Ww, uw = k("RF/ShootingStar/AskState"); if Ww then
              X(uw);
            end;
          end);
        end; local function k(Ww, uw)
          local Gw = u[39]; local Dw = Gw:FindFirstChild(Ww); if Dw then
            if Dw:IsA("RemoteEvent") then
              L(Dw.OnClientEvent, uw);
            end;
          end;
        end;k("RE/ShootingStar/Fall", X);k("RE/ShootingStar/Wander", function (X, Ww)
          if C.pay then
            if C.pay.Id == X then
              if type(Ww) == "table" then
                C.pay.Leg = Ww;
              end;
            end;
          end;
        end);k("RE/ShootingStar/Slipped", function (X)
          if C.pay then
            if C.pay.Id == X then
              C.slipped = C.slipped + 1;C.hold = nil;
            end;
          end;
        end);k("RE/ShootingStar/Claimed", function (X)
          if C.pay then
            if C.pay.Id == X then
              C.caught = C.caught + 1;C.pay = nil;yw(r);v("Shooting Star", "Caught a star", "ok");
            end;
          end;
        end);k("RE/ShootingStar/Expired", function (X)
          if C.pay then
            if C.pay.Id == X then
              C.pay = nil;yw(r);
            end;
          end;
        end);z(); local function X(k)
          local Ww = workspace:FindFirstChild("ShootingStarClient"); local uw = Ww and (Ww:FindFirstChild("Buddy"));Ww = uw and (uw:FindFirstChild("RootPart")); if Ww then
            if Ww:IsA("BasePart") then
              return Ww.Position;
            end;
          end;uw, Ww = i(), k.Leg; if type(Ww) == "table" then
            if typeof(Ww.From) == "Vector3" then
              if typeof(Ww.To) == "Vector3" then
                local Gw = tonumber(Ww.StartAt) or uw; local Dw = (tonumber(Ww.ArriveAt) or Gw)- Gw; local Sw, mw = Dw > 0 and math.clamp((uw- Gw) / Dw, 0, 1) or 1, Ww.To- Ww.From; local Gw, gw, Tw = Ww.From:Lerp(Ww.To, Sw), Sw < 1 and mw.Magnitude > 0.5; if gw then
                  Dw = u[28];Tw = Dw(mw.X, 0, mw.Z).Unit;
                else
                  Tw = gw;
                end; return Gw, Tw or nil;
              end;
            end;
          end;uw = k.Landing; if typeof(uw) == "CFrame" then
            return uw.Position;
          end; return typeof(uw) == "Vector3" and uw or nil;
        end; local function k(Ww)
          local uw = i(); return Ww and uw >= (tonumber(Ww.LandAt) or uw) and (tonumber(Ww.ExpiresAt) or 1 / 0) > uw;
        end; local Ww = u[20];Ww.starWants = function ()
          local Ww = u[25]; return Ww.star and k(C.pay);
        end;r.on = function ()
          if os.clock() >= C.askAt then
            z();
          end; if C.pay then
            if (tonumber(C.pay.ExpiresAt) or 1 / 0) <= i() then
              C.pay = nil;
            end;
          end; local Ww = u[25]; return Ww.star and k(C.pay);
        end;r.want = function ()
          local k = u[21]; if k() then
            return;
          end; return C.pay;
        end;r.run = function (k, Ww)
          local uw = u[1]; local Gw = uw.Character; local function Dw()
            local Sw, mw = Ww() and C.pay == k; if Sw then
              local Ww = u[1];mw = Ww.Character == Gw;
            else
              mw = Sw;
            end; return mw;
          end; if u[13](Dw) then
            uw = u[14]; if not (uw(Dw)) then
              return;
            end;
          else
            return;
          end;uw = u[15]; local Ww = uw();uw = nil; if Ww then
            local Gw = u[16];uw = Gw(Ww.Position);
          else
            uw = Ww;
          end; if uw then
            local Gw = u[17]; if not (Gw(Dw, "Shooting Star")) then
              return;
            end;
          end; local function Gw()
            local Sw = X(k); local mw; if Sw then
              local gw = u[28];mw = Sw + gw(0, 3, 3);
            else
              mw = Sw;
            end; return mw;
          end; local function Sw()
            local mw, gw = Gw(), u[15]; local Tw = gw(); return mw and Tw and (Tw.Position- mw).Magnitude or 1 / 0;
          end; if Sw() > 40 then
            if not (C.jumped[k.Id]) then
              C.jumped[k.Id] = true;uw = u[11];uw("Ragdoll jump to the star");Aw(Gw, Dw);
            end;
          end; if Dw() then
            if Sw() > 40 then
              uw = u[11];uw("Running to the star"); local mw = Gw(); local Gw; if mw then
                Gw = mw;
              else
                local mw = u[33];Gw = mw;
              end;fw(Gw, Dw, 30, 40);
            end;
          end;uw, Sw = (tonumber(k.HoldSeconds) or 1.6) + 0.3, u[32]; local Gw, mw = 0.5 + Sw() * 2, os.clock();Sw = false; local gw; local Tw = 0; while Dw() do
            local nw, Bw = X(k); local X = u[15];Ww = X();X = u[8]; local iw = X(); if nw then
              if Ww then
                if not (iw) then
                  return;
                end;
              else
                return;
              end;
            else
              return;
            end; if Ww.Anchored then
              u[13](Dw);
            end;X = u[28]; local Dw, Cw, Fw = nw + X(0, 3, 0), Bw and Bw * 2; if Cw then
              Fw = Cw;
            else
              X = u[28];Fw = (X(0, 0, 3));
            end;X = Dw + Fw- Ww.Position; if X.Magnitude > 60 then
              return;
            end;iw.PlatformStand = true; local Dw, Bw = X * 10, u[28]; local Fw = Bw(nw.X- Ww.Position.X, 0, nw.Z- Ww.Position.Z); if Dw.Magnitude > 200 then
              Dw = Dw.Unit * 200;
            else
            end;pcall(function ()
              if Fw.Magnitude > 0.05 then
                local Ew;Ew, Ww.CFrame = u[27], u[27](Ww.Position, Ww.Position + Fw.Unit);
              end; local Fw;Fw, Ww.AssemblyLinearVelocity, Ww.AssemblyAngularVelocity = u[33], Dw, u[33];
            end); if Sw then
              if C.hold then
                if if gw then
                  not gw
                else
                  os.clock()- C.hold >= uw then
                    Tw += 1;gw = os.clock();n("RE/ShootingStar/Catch", k.Id);iw = u[11];iw("Catching the star (try " .. Tw .. ")");
                  else
                    if gw then
                      if os.clock()- gw >= 2 then
                        C.hold = nil;n("RE/ShootingStar/Hold", k.Id, false); if Tw % 3 == 0 then
                          z();
                        end;
                      end;
                    end;
                  end;
                else
                  gw, C.hold = nil, os.clock();n("RE/ShootingStar/Hold", k.Id, true);Bw = u[11];Bw("Holding the star" .. (C.slipped > 0 and " (slipped " .. C.slipped .. ")" or ""));
                end;
                else mw = if X.Magnitude > 8 then os.clock() else mw;Sw = os.clock()- mw >= Gw; if not Sw then
                  nw = u[11];nw("At the star, letting the server catch up");
                end;
                end;Cw = u[23];Cw();
                end; if C.pay == k then
                  n("RE/ShootingStar/Hold", k.Id, false);
                end;C.hold = nil;
                end; local X = Hw({name = "StarInfo", gap = 1});X.on = function ()
                  local z = jw("Event"); local k; if z then
                    k = z;
                  else
                    local z = u[25];k = z.farmHud;
                  end; return k;
                end;X.fn = function ()
                  local X, z = C.pay, i(); local k, Ww, uw = X and (tonumber(X.LandAt) or z)- z, X and tonumber(X.ExpiresAt), {}; local Gw = u[4] == r and (Ww and "Catching, " .. F(math.max(Ww- z, 0)) .. " left" or "Catching");Ww, z = Gw or X and k > 0 and "Lands in " .. math.ceil(k) .. "s" or X and "Landed"; if Ww then
                    z = Ww;
                  else
                    X = u[25];z = X.star and "Waiting for a shooting star" .. (C.caught > 0 and " (caught " .. C.caught .. ")" or "");
                  end;uw.Status = z or "Off";uw.Caught = tostring(C.caught);Z("star", s, uw);
                end;
                end);

      D("35_stage#1", function ()
        local C = Hw({name = "Stage", mover = true, gap = 0.5, pri = 50, soft = true, aux = true }); local function X()
          local r = u[20]; local z, s = r.starWants; if z then
            r = u[20];s = r.starWants();
          else
            s = z;
          end; if s then
            return "field";
          else
            r = u[20]; if r.bloomWants then
              z = u[20]; if z.bloomWants() then
                return "field";
              end;
            end;
          end;s, r, z = u[20], pcall(u[20].targetsSoon); local s = u[25]; local k, Ww = s.steal and r and type(z) == "table"; if k then
            s = u[20];Ww = s.fieldFresh;
          else
            Ww = k;
          end; return (Ww and z[1] or nil) and "field" or nil;
        end;C.on = function ()
          local r = u[22]; local z = r("Cycle", "IsNightPhase", i()); local s, k = not z; if z then
            k = s;
          else
            r = u[22];k = r("Wall", "IsSealed") == true;
          end;z, s = k and 0.5 or 50, u[20]; if s.rank.Stage ~= z then
            r = u[20];r.rank.Stage = z;
          end; return k and X() ~= nil;
        end;C.want = function ()
          local r = u[21]; if not (r()) then
            local r = u[15]; if r() then
              return X();
            end;
          end;
        end;C.run = function (C, X)
          C = u[20]; if C.inFuse then
            local r = u[20]; if r.inFuse() then
              local r = u[11];r("Leaving the portal zone before the field opens");r = u[20];r.leaveFuse();
            end;
          end; if not (u[13](X)) then
            return;
          end;C = u[15]; local r, z = C(), u[47]; local s, s = u[28], z() + u[28](0, 3, 0); if r then
            z = u[16]; if z(r.Position) then
              if (r.Position- s).Magnitude > 8 then
                C = u[11];C("To the safe zone before the field opens"); local C = u[53]; if not (C(s, X, 250)) then
                  return;
                end;
              end;
            end;
          end;r = u[17];r(X, "Ready in the safe zone", 0);z = u[11];z("Field open, the top task goes first");
        end;
      end);

      D("36_admin#1", function ()
        local function C(X)
          local r, z = pcall(function ()
            local s = u[34]; return s.Egg.ReadFieldEgg(X);
          end); if r then
            if type(z) == "table" then
              return z;
            end;
          end;z = u[18];r = z(); if type(r[X]) == "table" then
            return r[X];
          end; for z, z in pairs(r) do
            if type(z) == "table" then
              if z.Uid == X then
                return z;
              end;
            end;
          end;
        end; local function X(r)
          return r and r:IsA("Model") and r:GetPivot().Position;
        end; local function r()
          local z, s = ipairs, {"CaptureTheEggSpawn", "AdminAbuseEggSpawn"}; for k, Ww in z(s) do
            k = u[54]; local z = k("Areas", Ww); if z then
              if z:IsA("BasePart") then
                return z.Position;
              end;
            end;
          end;
        end; local function z(s, k)
          local Ww = workspace:FindFirstChild("AreaEggSlotsClient"); return X(Ww and Ww:FindFirstChild(s)) or X(workspace:FindFirstChild(s)) or k and typeof(k.BottomCFrame) == "CFrame" and k.BottomCFrame.Position or (r());
        end; local function r(s)
          local k = tonumber(s and s.CarrierUserId); return k and k > 0 and k or nil;
        end; local function s(k, Ww)
          local uw = u[21]; local Gw = uw(k);uw = nil; if Gw then
            uw = Gw;
          else
            k = nil;k, uw = u[1], r(Ww) == u[1].UserId;
          end; return uw;
        end; local function k(Ww, uw, Gw)
          local Dw = u[15]; local Sw, mw = Dw(), u[8];Dw = mw(); if not (Sw) then
            return;
          end; if Dw then
            Dw.PlatformStand = true;
          end;Dw = Ww- Sw.Position; local gw, Tw = Dw.Magnitude > uw * Gw and Sw.Position + Dw.Unit * uw * Gw or Ww, u[28];Sw, Gw = Tw(Dw.X, 0, Dw.Z), u[26];uw, mw = Sw.Magnitude > 0.5 and CFrame.lookAt(gw, gw + Sw); if uw then
            mw = uw;
          else
            Ww = u[27];mw = (Ww(gw));
          end;Gw(mw);
        end; local function Ww(uw, Gw)
          local Dw, Sw, mw, gw, Tw = ipairs, table.pack(workspace:GetChildren()), 14; for nw, Bw in Dw(vm_unpack(Sw)) do
            nw = Bw.Name == "SmartPromptPart" and Bw:IsA("BasePart") and Bw:FindFirstChild("CarryAreaEgg"); if nw then
              if nw:IsA("ProximityPrompt") then
                local iw = u[28]; local Cw = iw(Bw.Position.X- Gw.X, 0, Bw.Position.Z- Gw.Z).Magnitude; if Cw < mw then
                  mw, gw, Tw = Cw, nw, Bw;
                else
                end;
              else
              end;
            else
            end;
          end;Gw, Sw = gw and workspace:FindFirstChild("AreaEggSlotsClient"), ipairs;Dw = Gw and Gw:GetChildren() or {}; for Gw, nw in Sw(Dw) do
            Gw = nw.Name ~= uw and X(nw); if Gw then
              nw = u[28]; if nw(Gw.X- Tw.Position.X, 0, Gw.Z- Tw.Position.Z).Magnitude + 1.5 < mw then
                return;
              end;
            end;
          end; return gw;
        end; local function X(uw, Gw)
          local Dw = u[8]; local Sw, mw = Dw(), u[1];Dw = mw.Character; if Sw then
            if Dw then
              if Dw:FindFirstChildWhichIsA("Tool") then
                pcall(Sw.UnequipTools, Sw);
              end;
            end;
          end;mw, Sw = os.clock() + 1.4, 0; while os.clock() < mw and (Gw()) do
            Dw = C(uw); if s(uw, Dw) then
              return true;
            end; if r(Dw) then
              return false;
            end; local Gw = z(uw, Dw); if Gw then
              local mw, gw, Tw = u[26], u[27], u[28];mw(gw(Gw + Tw(0, 2.5, 0))); if os.clock() >= Sw then
                Sw = os.clock() + 0.08; local Sw = fireproximityprompt and Ww(uw, Gw); if Sw then
                  pcall(function ()
                    Sw.HoldDuration = 0;fireproximityprompt(Sw);
                  end);
                else
                  task.spawn(u[22], "Egg", "CarryFieldEgg", uw, Dw and Dw.AreaId and Dw.NestId and Dw.AreaId .. ":" .. Dw.NestId);
                end;
              else
              end;
            else
            end;Gw = u[23];Gw();
          end; return s(uw, C(uw));
        end; local Ww = hw["Capture The Egg"]; local function uw(Gw)
          local Dw = u[20];Dw.capSt = Gw;
        end; local Gw = Hw({name = "Capture", mover = true, gap = 0.25, pri = - 1, urgent = true, ev = function ()
          return true;
        end }); local Dw = R(Ww, "Auto Capture Event Egg", "capture", false, function (Sw)
          if not (Sw) then
            yw(Gw);
          end;
        end);R(Ww, "Take It From The Holder", "capTake", true, nil, nil, Dw);_(Ww, "Hold Height", "capH", 20, 120, 45, "studs", 1, nil, nil, Dw);_(Ww, "Keep Away Distance", "capAway", 20, 150, 45, "studs", 1, nil, nil, Dw); local function Sw()
          local mw = workspace:GetAttribute("Event_CaptureTheEggUid"); return type(mw) == "string" and mw ~= "" and mw or nil;
        end; local mw = {}; local gw = - 9; local function Tw()
          if os.clock()- gw < 5 then
            local nw = mw; return nw;
          end; local nw;nw, mw = os.clock(), {};gw = nw;nw = u[54]; local gw, Bw = nw("Areas", "EggCarryBounds"), ipairs;nw = gw and gw:GetChildren() or {}; for iw, Cw in Bw(nw) do
            if Cw:IsA("BasePart") and Cw.Name ~= "SafeZone" and Cw.Position.Y > 0 and Cw.Size.X > 60 and Cw.Size.Z > 60 then
              gw = u[28]; local Bw, Fw = gw(1000000000, 0, 1000000000), u[28]; local gw, Ew, Vw, Jw = Fw(- 1000000000, 0, - 1000000000), Cw.Size / 2, ipairs, {- 1, 1}; for ow, Pw in Vw(Jw) do
                iw, Fw = ipairs, {- 1, 1}; for Mw, Xw in iw(Fw) do
                  Mw, ow = u[28], Cw.CFrame:PointToWorldSpace(u[28](Ew.X * Pw, 0, Ew.Z * Xw));Bw, gw = (Bw:Min(ow)), (gw:Max(ow));
                end;
              end;Jw = mw;Vw, Fw = #Jw + 1, {lo = Bw, hi = gw};Fw.y, Jw[Vw] = Cw.Position.Y + Ew.Y, Fw;
            end;
          end;nw = mw; return nw;
        end; local function mw(gw, nw)
          nw = nw or 0; for Bw, Bw in ipairs(Tw()) do
            if gw.X >= Bw.lo.X + nw then
              if gw.X <= Bw.hi.X- nw then
                if gw.Z >= Bw.lo.Z + nw then
                  if gw.Z <= Bw.hi.Z- nw then
                    return Bw;
                  end;
                end;
              end;
            end;
          end;
        end; local function gw(nw)
          local Bw, iw, Cw = ipairs, table.pack(f:GetPlayers()), 1 / 0; for Fw, Ew in Bw(vm_unpack(iw)) do
            Fw = u[1]; local Vw, Jw = Ew ~= Fw and Ew.Character and Ew.Character:FindFirstChild("HumanoidRootPart"), Ew.Character and Ew.Character:FindFirstChildOfClass("Humanoid");Cw = if Vw then if Jw then
              if Jw.Health > 0 then
                math.min(Cw, (Vw.Position- nw).Magnitude)
              else
                Cw
              else
                Cw
              else
                Cw;
              end;iw = u[54]; local Fw, Ew = iw("Areas", "GuardAreas"), ipairs;iw = Fw and Fw:GetChildren() or {}; for Vw, Jw in Ew(iw) do
                Vw = Jw:FindFirstChild("Guard") and Jw.Guard:FindFirstChild("HumanoidRootPart", true); if Vw then
                  Bw, Fw = nil;Bw, Fw, Cw = u[28], u[25], math.min(Cw, u[28](Vw.Position.X- nw.X, 0, Vw.Position.Z- nw.Z).Magnitude * u[25].capAway / 32);
                else
                end;
              end; return Cw;
            end; local function nw(Bw)
              local iw, Cw, Fw, Ew = ipairs, table.pack(Tw()), 1 / 0; local Tw, Vw = - 1; for Jw, ow in iw(vm_unpack(Cw)) do
                local iw, Cw = (ow.lo.Z + ow.hi.Z) / 2, (ow.hi.Z- ow.lo.Z) / 2; local Pw, Mw, Xw = math.min(40, math.max(0, Cw- 14)), ow.lo.X + 14, ow.hi.X- 14; for pw = Mw, Xw, 50 do
                  Jw, Cw = ipairs, {iw- Pw, iw, iw + Pw}; for iw, Pw in Jw(Cw) do
                    iw = u[28]; local Cw, Cw = u[25], iw(pw, ow.y + u[25].capH, Pw); local iw, Jw, ow = gw(Cw), (Cw- Bw).Magnitude, u[25]; if iw >= ow.capAway + 10 then
                      if Jw < Fw then
                        Fw, Ew = Jw, Cw;
                      else
                      end;
                    else
                    end; if iw > Tw then
                      Tw, Vw = iw, Cw;
                    else
                      if iw == Tw then
                        if Vw then
                          if Jw < (Vw- Bw).Magnitude then
                            Tw, Vw = iw, Cw;
                          else
                          end;
                        else
                        end;
                      else
                      end;
                    end;
                  end;
                end;
              end; return Ew or Vw;
            end; local Tw; local Bw, iw, Cw = 0, "", u[39];Dw = Cw:FindFirstChild("RE/EggCapture/StandingsRefreshed"); if Dw then
              L(Dw.OnClientEvent, function (Dw)
                local Cw = type(Dw) == "table" and (Dw.Entries or Dw.Standings or Dw); if type(Cw) ~= "table" then
                  return;
                end;iw = "";Dw = ipairs; for Fw, Ew in Dw(Cw) do
                  if type(Ew) == "table" then
                    local Dw = u[1]; if tonumber(Ew.UserId) == Dw.UserId then
                      iw = ("  %.1fs  #%d"):format(tonumber(Ew.Seconds) or 0, tonumber(Ew.Rank) or Fw); break;
                    end;
                  end;
                end;
              end);
            end;Gw.on = function ()
              local Dw = u[25]; return Dw.capture and Sw() ~= nil;
            end;Gw.want = function ()
              local Dw = Sw(); return Dw and C(Dw) and Dw;
            end;Gw.run = function (Gw, Dw)
              if not (u[13](Dw)) then
                return;
              end; local Cw = u[20];Cw.ready(Dw, 3); local Fw, Ew = 0.016666666666666666, 0; while Dw() do
                local Vw, Jw = C(Gw), u[15];Cw = Jw(); if Vw then
                  if not Cw then
                    break;
                  end;
                else
                  break;
                end; local ow, Pw = r(Vw), u[20];Pw.godHunt = false; if s(Gw, Vw) then
                  Jw = Tw; local Mw, Xw = not Jw; if Jw then
                    Pw = os.clock() >= Bw; if Pw then
                      local pw = mw(Tw, 13); local ww = not pw; if pw then
                        local pw;pw, Xw = u[25], gw(Tw) < u[25].capAway;
                      else
                        Xw = ww;
                      end;
                    else
                      Xw = Pw;
                    end;
                  else
                    Xw = Mw;
                  end; if Xw then
                    Tw = nw(Cw.Position);
                  end;Bw = os.clock() + 0.25; local gw, nw, Bw = mw(Cw.Position), Tw; if nw then
                    Bw = nw;
                  else
                    Xw, Mw = u[28];Mw, Bw = u[25], Xw(Cw.Position.X, (gw and gw.y or Cw.Position.Y) + u[25].capH, Cw.Position.Z);
                  end;k(Bw, 220, Fw);uw("Holding the event egg" .. iw);
                else
                  if ow then
                    Tw = nil; local gw = f:GetPlayerByUserId(ow); local nw; if gw then
                      local Bw = u[25];nw = Bw.capTake;
                    else
                      nw = gw;
                    end; local Bw; if nw then
                      local iw = u[20];Bw = iw.bat();
                    else
                      Bw = nw;
                    end;nw = nil; if Bw then
                      local iw = u[20];nw = iw.chase(gw, true);
                    else
                      nw = Bw;
                    end; if nw then
                      Bw = u[20];Bw.godHunt = true;uw("Taking the event egg from " .. gw.DisplayName);
                    else
                      local nw = z(Gw, Vw); if nw then
                        if mw(nw) then
                          local Bw = u[28];k(nw + Bw(0, 25, 0), 400, Fw);
                        end;
                      end; local Bw, iw = gw and gw.DisplayName or "Someone", u[25]; local gw, ow = iw.capTake; if gw then
                        nw = u[20];ow = not nw.bat();
                      else
                        ow = gw;
                      end;uw(Bw .. " has the event egg" .. (ow and ", get a bat to take it" or ""));
                    end;
                  else
                    if Vw.State == "Carried" then
                      uw("Someone has the event egg");
                    else
                      local gw = z(Gw, Vw); if not (gw) then
                        break;
                      end; local nw = u[28]; local Bw, iw = nw(gw.X- Cw.Position.X, 0, gw.Z- Cw.Position.Z).Magnitude, u[16];nw = iw(Cw.Position);iw = nil; if nw then
                        local Vw = u[16];iw = not Vw(gw);
                      else
                        iw = nw;
                      end;nw = nil; if iw then
                        local Vw = u[22]; local ow = Vw("Wall", "IsSealed"); if ow then
                          nw = ow;
                        else
                          Vw = u[22];nw = Vw("Cycle", "IsNightPhase", i());
                        end;
                      else
                        nw = iw;
                      end; if nw then
                        uw("Field wall is up, waiting to go out");
                      else
                        if Bw > 220 and os.clock() >= Ew then
                          uw("Ragdoll jump to the event egg");Ew = os.clock() + 4; if Aw(function ()
                            local nw = z(Gw, C(Gw)); local z; if nw then
                              local Vw = u[28];z = nw + Vw(0, 3, 0);
                            else
                              z = nw;
                            end; return z;
                          end, Dw) then
                            Ew = os.clock() + 2;uw("Landed, grabbing the event egg"); local z = os.clock() + 8; while os.clock() < z and (Dw()) do
                              local z = C(Gw); if z then
                                if s(Gw, z) then
                                  break;
                                elseif r(z) then
                                  break;
                                end;
                              else
                                break;
                              end;X(Gw, Dw);
                            end;
                          else
                          end;
                        else
                          if iw then
                            uw("Leaving the base for the event egg"); local r, z = u[53], u[28];r(gw + z(0, 2.5, 0), function ()
                              return Dw() and not s(Gw, C(Gw));
                            end, 400);
                          elseif Bw <= 220 then
                            uw("Grabbing the event egg");X(Gw, Dw);
                          else
                            local X = u[28];k(gw + X(0, 2.5, 0), 400, Fw);uw(("Going for the event egg  %d studs"):format(Bw));
                          end;
                        end;
                      end;
                    end;
                  end;
                end;Jw = nil;Jw, Fw = u[23], math.clamp(u[23](), 0.004166666666666667, 0.05);
              end; local X = u[20];Tw = nil;X.godHunt = false;X = u[15];Cw = X();X = Cw and mw(Cw.Position, - 4); if X and Cw.Position.Y > X.y + 8 then
                local r = u[28]; local z, s = r(Cw.Position.X, X.y + 3.5, Cw.Position.Z), os.clock() + 1.5; while true do
                  local Gw, Dw = os.clock() < s; if Gw then
                    r = u[15];Dw = (r());
                  else
                    Dw = Gw;
                  end;Gw = nil; if Dw then
                    local r = u[15];Gw = (r().Position- z).Magnitude > 1;
                  else
                    Gw = Dw;
                  end; if not Gw then
                    break;
                  end;k(z, 160, Fw);Gw = nil;Gw, Fw = u[23], math.clamp(u[23](), 0.004166666666666667, 0.05);
                end;
              end;X = u[8];Cw = X(); if Cw then
                Cw.PlatformStand = false;
              end;
            end; local X = Hw({name = "CaptureInfo", gap = 1});X.on = function ()
              return jw("Admin Abuse");
            end;X.fn = function ()
              local X, r = Sw() or workspace:GetAttribute("Event_CaptureTheEgg") or workspace:GetAttribute("Event_CaptureTheEggGameplay"), u[25]; if r.capture then
                if X then
                  if u[4] then
                    if u[4].name ~= "Capture" then
                      if Sw() then
                        uw("Waiting for " .. u[4].name .. " to finish");
                      elseif not u[4] then
                        uw("Looking for the event egg");
                      end;
                    elseif not u[4] then
                      uw("Looking for the event egg");
                    end;
                  elseif not u[4] then
                    uw("Looking for the event egg");
                  end;
                else
                  uw("Waiting for Capture The Egg");
                end;
              else
                uw("Off");
              end;
            end;Ww = hw["Minigame Eggs"]; local function X(r)
              local z = u[20];z.mgSt = r;
            end;R(Ww, "Auto Steal Minigame Egg", "minigame", true, nil, "Red Light Green Light, T-Rex Run"); local r = {{"RedLightGreenLight", "RLGL"}, {"TrexRun", "TrexRun"}}; local z, s, k = Hw({name = "Minigame", gap = 0.5}), false, 0; local function Ww()
              local uw = u[20]; if uw.mgUid then
                local Gw, Gw, Gw = u[20], u[20], table.find(u[20].pick, u[20].mgUid); if Gw then
                  table.remove(u[20].pick, Gw);
                end;Gw = u[20];Gw.mgUid = nil;
              end; if s then
                uw = u[21]; if not (uw()) then
                  local uw = u[20]; if uw.autoSteal then
                    s = false;l("mgSteal", function ()
                      local uw = u[20];uw.autoSteal:Set(false);
                    end);
                  end;
                end;
              end;
            end;z.on = function ()
              local uw = u[25]; local Gw, Dw = uw.minigame; if Gw then
                Dw = Gw;
              else
                uw = u[20];Dw = uw.mgUid ~= nil;
              end; return Dw;
            end;z.fn = function ()
              local z; for uw, uw in ipairs(r) do
                if workspace:GetAttribute("Event_" .. uw[1]) == true or typeof(workspace:GetAttribute(uw[2] .. "_EggPosition")) == "Vector3" then
                  z = uw[2]; break;
                end;
              end; local r = u[25]; if not (r.minigame and z) then
                Ww(); local uw = u[25]; return X(uw.minigame and "Waiting for Red Light Green Light or T-Rex Run" or "Off");
              end; local uw, Gw, Dw = workspace:GetAttribute(z .. "_CarrierUserId"), workspace:GetAttribute(z .. "_EggPosition"), u[1]; if uw == Dw.UserId then
                return X("Carrying the egg home");
              end; if type(uw) == "number" then
                if uw > 0 then
                  Dw = u[20];Dw.mgUid = nil; return X("Another player has the egg");
                end;
              end; if typeof(Gw) ~= "Vector3" then
                Ww(); return X("Waiting for the egg to land");
              end;Dw, r = pairs, u[18]; local Sw, mw, gw = table.pack(r()), 40; for Tw, nw in Dw(vm_unpack(Sw)) do
                uw = type(nw) == "table" and nw.State ~= "Carried" and nw.State ~= "Claimed" and (nw.BottomCFrame or nw.BoundsCFrame);r, Tw = typeof(uw) == "CFrame"; if r then
                  local Bw = u[28];Tw = Bw(uw.Position.X- Gw.X, 0, uw.Position.Z- Gw.Z).Magnitude;
                else
                  Tw = r;
                end; if Tw then
                  if Tw < mw then
                    local Bw = nw.Uid;mw, gw = Tw, Bw;
                  else
                  end;
                else
                end;
              end; if not (gw) then
                Ww(); return X("Egg landed, looking for it");
              end;Gw = u[20]; if Gw.atSafe then
                Dw = u[20]; if Dw.atSafe(C(gw)) then
                  Ww(); return X("The egg is at the safe zone");
                end;
              end;Gw = u[20]; if gw ~= Gw.mgUid or os.clock()- k > 2 then
                r, Dw = u[20], os.clock();r.mgUid = gw;k = Dw;uw, Sw = u[20], table.find(u[20].pick, gw); if Sw ~= 1 then
                  if Sw then
                    table.remove(u[20].pick, Sw);
                  end;table.insert(u[20].pick, 1, gw); local C = u[20];C.rank.Steal = 0;C = u[20];C.order();
                end; if u[4] then
                  if u[4].name == "Steal" then
                    local C = u[20]; if C.curUid ~= gw then
                      local C = u[21]; if not (C()) then
                        yw(u[4]);
                      end;
                    end;
                  end;
                end; local C = u[25]; if not (C.steal) then
                  local C = u[20]; if C.autoSteal then
                    s = true;l("mgSteal", function ()
                      local C = u[20];C.autoSteal:Set(true);
                    end);
                  end;
                end;
              end;X("Going for the " .. (z == "RLGL" and "Red Light Green Light" or "T-Rex Run") .. " egg");
            end; local C = u[20];C.greenLight = function (C, X)
              local r = os.clock() + 20; while true do
                local z = u[20]; if not (C == z.mgUid and workspace:GetAttribute("Event_RedLightGreenLight") == true and workspace:GetAttribute("RLGL_Light") ~= "Green" and os.clock() < r and (X())) then
                  break;
                end;z = u[11];z("Waiting for the green light");z = u[23];z();
              end;
            end;
            end);

      D("37_banjo#1", function ()
        local C, X, r, z, s, k, Ww = {listen = 0, wrong = 0, acks = {}, next = 0}, {}, u[28], u[28], u[28], u[28], u[28];vm_append(X, 0, r(6218.93, 17159.02, 16903.8), z(6257.93, 17159.02, 16912.8), s(6270.93, 17159.02, 16903.8), k(6244.93, 17159.02, 16918.8), Ww(6231.93, 17159.02, 16912.8));r = u[28]; local z, s = r(6244.93, 17159.02, 16880), u[28]; local k, Ww = s(6272.46, 17164.04, 16958.18), u[28]; local s, uw = Ww(6246.9, 17161, 16887), u[28]; local Ww, Gw = uw(6246.9, 17165, 16881.6), u[28]; local uw, Dw = Gw(5905.63, 17027.3, 15610.83), u[28]; local Sw, mw = Dw(6248.72, 17163, 16928), u[28]; local Dw = mw(6248.72, 17163, 16944); local mw = G("CollectionService"); local function gw()
          local Tw = u[67]; local nw = Tw(); return nw and type(nw.BanjoCricket) == "table" and nw.BanjoCricket or {};
        end; local function Tw(nw)
          local Bw, iw = pcall(function ()
            return require(h.Data.BanjoCricket).PlaybackSeconds(nw);
          end); return Bw and tonumber(iw) or nw * 0.65 + 0.5;
        end;r = u[39];Gw = r:FindFirstChild("RE/BanjoCricket/Effect"); if Gw then
          L(Gw.OnClientEvent, function (r)
            if type(r) ~= "table" then
              return;
            end; if r.Kind == "Playback" and type(r.Notes) == "table" then
              C.notes, C.listen = r.Notes, os.clock() + Tw(#r.Notes);
            elseif r.Kind == "Note" then
              table.insert(C.acks, {r.Mushroom, os.clock()}); if #C.acks > 40 then
                table.remove(C.acks, 1);
              end;
            elseif r.Kind == "Wrong" then
              C.wrong = os.clock();C.notes = nil;
            elseif r.Kind == "Reset" then
              C.notes = nil;
            elseif r.Kind == "Solved" then
              C.solved = true;
            end;
          end);
        end; local function r(Gw)
          for Tw, Tw in ipairs(mw:GetTagged("BanjoCricketMushroom")) do
            if Tw:GetAttribute("MushroomIndex") == Gw then
              local nw = Tw:FindFirstChild("Hitbox") or Tw:FindFirstChild("Hitbox Part"); local Bw, iw = pcall(function ()
                return nw and nw.Position or Tw:GetPivot().Position;
              end); if Bw then
                if iw then
                  return iw;
                end;
              end;
            end;
          end; return X[Gw];
        end; local function X()
          local Gw, Tw = pcall(function ()
            return mw:GetTagged("BanjoCricketNpc")[1]:GetPivot().Position;
          end); return Gw and Tw or k;
        end; local function k(...)
          local Gw = u[54]; local mw = Gw("Build", "EnchantedTreeInterior", "Markers", ...); return mw and mw:IsA("BasePart") and mw.Position;
        end; local function Gw()
          local mw = u[15]; local Tw = mw(); return Tw ~= nil and (Tw.Position- (k("Passages", "SecretRoomSpawn") or k("SecretRoomSpawn") or s)).Magnitude < 120;
        end; local function s(mw)
          local Tw, nw, Bw = RaycastParams.new(), {}, u[1];vm_append(nw, 0, Bw.Character);Tw.FilterDescendantsInstances, Tw.FilterType = nw, Enum.RaycastFilterType.Exclude; local Bw, Bw, Bw = u[28], u[28], workspace:Raycast(mw + u[28](0, 20, 0), u[28](0, - 80, 0), Tw);nw = nil; if Bw then
            Tw = nil;Tw, nw = u[28], Bw.Position + u[28](0, 3, 0);
          else
            nw = Bw;
          end; return nw or mw;
        end; local function mw(Tw)
          local nw = u[15]; local Bw = nw(); if Bw then
            nw = u[26];nw(CFrame.lookAt(Bw.Position, u[28](Tw.X, Bw.Position.Y, Tw.Z)));
          end;
        end; local function Tw(nw, Bw)
          local iw, Cw = r(nw), u[28]; local r = Cw(iw.X- z.X, 0, iw.Z- z.Z);Cw = r.Magnitude > 0.1 and r.Unit; if Cw then
            r = Cw;
          else
            local z = u[28];r = (z(0, 0, 1));
          end;Cw = u[53]; if not (Cw(s(iw + r * 6.5), Bw, 60)) then
            return false;
          end;mw(iw);Bw = u[20];Cw, iw = Bw.bat(), u[8];Bw = iw(); if Cw then
            if not Bw then
              return false;
            end;
          else
            return false;
          end;iw = u[1]; if Cw.Parent ~= iw.Character then
            pcall(Bw.EquipTool, Bw, Cw);task.wait(0.25);
          end;n("RE/BanjoCricket/Aim", nw);Bw = os.clock() + 2; while os.clock() < Bw and Cw:GetAttribute("CooldownActive") == true and i() < (tonumber(Cw:GetAttribute("CooldownEndTime")) or 0) do
            task.wait(0.05);
          end;pcall(Cw.Activate, Cw); return true;
        end; local function r(z, nw, Bw)
          local iw = os.clock() + Bw; while os.clock() < iw do
            if C.wrong > nw then
              return "wrong";
            end; for Bw, Bw in ipairs(C.acks) do
              if Bw[1] == z then
                if Bw[2] > nw then
                  return "ok";
                end;
              end;
            end;task.wait(0.05);
          end;
        end; local function z(nw)
          local Bw = os.clock() + 300;C.notes = nil; local iw, Cw = 0, 0; while nw() and os.clock() < Bw do
            local Bw = u[1]; if Bw:GetAttribute("InEnchantedTree") then
              if not (Gw()) then
                return false;
              end;
            else
              return false;
            end; if C.solved then
              return true;
            elseif gw().Solved == true then
              return true;
            end;Bw = C.notes; if Bw then
              if os.clock() < C.listen then
                task.wait(0.05);
              else
                Cw = 0;C.notes = nil; local Fw = u[11];Fw(("Playing back %d notes"):format(#Bw));Fw = ipairs; for Ew, Vw in Fw(Bw) do
                  Ew = nil; for Bw = 1, 2, 1 do
                    Bw = os.clock(); if not (Tw(Vw, nw)) then
                      break;
                    end;Ew = r(Vw, Bw, 1.6); if Ew then
                      break;
                    end;
                  end; if Ew ~= "ok" then
                    Vw = u[11];Vw("Missed a note, starting over", "warn"); break;
                  end;
                end;iw = os.clock();
              end;
            else
              if os.clock()- iw > 4 then
                Cw += 1; if Cw > 12 then
                  local r = u[11];r("The mushrooms do not answer", "warn"); return false;
                end; local r = u[11];r("Waking the mushrooms");Tw(4, nw);iw = os.clock();
              else
              end;task.wait(0.1);
            end;
          end; return false;
        end; local function r(Tw)
          if Gw() then
            return true;
          end; for nw = 1, 2, 1 do
            nw = u[54]; local Bw = nw("Build", "EnchantedTreeInterior", "SecretLeapHint", "Streaks"); local iw, Cw = Bw and Bw:IsA("BasePart") and Bw.Position or uw, u[15];Bw = Cw(); if not Bw then
              return false;
            end;nw = u[11];nw("Flying to the Secret Leap");nw, Cw = u[53], u[28]; if nw(Cw(Bw.Position.X, iw.Y + 18, Bw.Position.Z), Tw, 120) then
              local uw, Cw = u[53], u[28]; if not (uw(iw + Cw(0, 18, 0), Tw, 120)) then
                return false;
              end;
            else
              return false;
            end;nw = u[11];nw("Taking the Secret Leap");Bw = os.clock() + 8; while os.clock() < Bw and (Tw()) and not Gw() do
              task.wait(0.1);
            end; if Gw() then
              task.wait(1); return true;
            end;
          end; return false;
        end; local function uw(Tw)
          task.wait(5); for nw = 1, 3, 1 do
            local Bw, iw = X(), u[15];nw = iw(); if nw and (nw.Position- Bw).Magnitude > 9 then
              iw = u[11];iw("Going to Jitterbug"); local X = u[28]; local Cw = X(Dw.X- Bw.X, 0, Dw.Z- Bw.Z);X = Cw.Magnitude > 0.1 and Cw.Unit; if X then
                Cw = X;
              else
                local X = u[28];Cw = (X(0, 0, - 1));
              end; local X, Fw = ipairs, {s(Sw), s(Dw), s(Bw + Cw * 6)}; for s, Dw in X(Fw) do
                s = u[53]; if not (s(Dw, Tw, 60)) then
                  return false;
                end;
              end;mw(Bw);
            end;Bw = u[11];Bw("Claiming Cricket's Banjo");Bw = u[9];nw, iw = Bw("RF/BanjoCricket/AskClaim"); if iw == true then
              return true;
            elseif gw().Claimed == true then
              return true;
            end;task.wait(1);
          end; return gw().Claimed == true;
        end; local function X()
          local s = u[8]; local Dw = s(); local function Sw()
            return true;
          end; if Dw then
            pcall(Dw.UnequipTools, Dw);
          end; if Gw() then
            Dw, s = k("Passages", "SecretRoomExit") or Ww, u[53];s(Dw, Sw, 60); local k = os.clock() + 5; while os.clock() < k and (Gw()) do
              local k, Ww = u[26], u[27];k(Ww(Dw));task.wait(0.1);
            end;
          end;s = u[20];s.leaveTree();
        end; local s = Hw({name = "Banjo", mover = true, gap = 3, pri = 6, soft = true });s.on = function ()
          local k = u[25]; return k.banjo and not C.done;
        end; local function k(Ww)
          local Gw = u[20]; if Gw.wispSay then
            local Gw = u[20];Gw.wispSay("Banjo cricket: " .. Ww);
          end;
        end;s.want = function ()
          if gw().Claimed == true then
            C.done = true; return k("done, Cricket's Banjo is yours");
          end; local Ww = u[1]; if Ww:GetAttribute("EnchantedTreeUnlocked") ~= true then
            return k("needs the Enchanted Tree open (finish the wisp quest)");
          end;Ww = u[20]; if not (Ww.bat()) then
            return k("needs a bat in your bag");
          end; if os.clock() < C.next then
            return;
          end; return true;
        end;s.run = function (s, Ww)
          s = u[20]; if not (s.needBody()) then
            return k("leaving invisibility first");
          end;C.next = os.clock() + 15; if u[13](Ww) then
            s = u[20]; if not (s.enterTree(Ww)) then
              return k("could not get into the Enchanted Tree");
            end;
          else
            return k("could not get into the Enchanted Tree");
          end; if not (r(Ww)) then
            X(); return k("could not take the Secret Leap");
          end; if gw().Solved ~= true then
            if not (C.solved) then
              if not (z(Ww)) then
                X(); return k("puzzle not solved, trying again");
              end;
            end;
          end; if uw(Ww) then
            C.done = true;v("Banjo", "Cricket's Banjo claimed", "ok");k("done, Cricket's Banjo is yours");
          end;X();
        end;
      end);

      D("38_world#1", function ()
        local C, X, r, z, s = {cd = {}, shot = 0, at = 0}, {Prep = true, Match = true, SuddenDeath = true }, {Intro = true, Reveal = true, Prep = true, Match = true, SuddenDeath = true, Win = true, Outro = true }; local k = Hw({name = "Dawn", gap = 1});k.on = function ()
          local k = t() > 0; if k then
            if z == false then
              s = os.clock();
            end;
          end;z = k; return false;
        end; local z = u[20];z.dawnNow = function ()
          local z = os.clock()- (s or - 99); return z < 20;
        end; local z = u[20];z.stealDawn = function (z, k)
          local Ww, uw = os.clock()- (s or - 99), u[25]; local s, Gw = uw.steal; if s then
            uw = k and t() <= 0; if uw then
              Gw = uw;
            else
              local uw = Ww < 20; if uw then
                local Dw = Ww < 10; if Dw then
                  Gw = Dw;
                else
                  local Ww = u[20];Gw = Ww.stealWants();
                end;
              else
                Gw = uw;
              end;
            end;
          else
            Gw = s;
          end;s = nil; if Gw then
            k = u[20];s = (k.rank["Steal:filter"] or 9) < z;
          else
            s = Gw;
          end; return s;
        end; local function z(s)
          local k = u[28]; return k(s.X, 0, s.Z);
        end; local function s(k)
          if typeof(k) ~= "Instance" then
            return nil;
          end; if k:IsA("BasePart") then
            return k.Position;
          elseif k:IsA("Attachment") then
            return k.WorldPosition;
          elseif k:IsA("Model") then
            return k:GetPivot().Position;
          end; return k.Parent and s(k.Parent);
        end; local k = u[20];k.normalWalk = function (k)
          if k.WalkSpeed >= 16 then
            return k.WalkSpeed;
          end; local k, Ww = pcall(function ()
            local uw = u[67]; return require(h.Shared.Util.TreadmillUtil).SpeedPowerToWalkSpeed(uw().SpeedPower);
          end); return k and tonumber(Ww) and Ww >= 16 and Ww or 16;
        end; local function k(Ww)
          local uw = u[8]; local Gw = uw(); if Ww then
            if Gw then
              uw = u[1]; if Ww.Parent ~= uw.Character then
                pcall(Gw.EquipTool, Gw, Ww);
              end;
            end;
          end; return Ww;
        end; local function Ww(uw)
          local Gw = u[15]; local Dw = Gw(); if Dw and uw then
            local Gw = z(uw- Dw.Position); if Gw.Magnitude > 0.1 then
              pcall(function ()
                local uw = u[27];Dw.CFrame = uw(Dw.Position, Dw.Position + Gw.Unit);
              end);
            end;
          end;
        end; local function uw(Gw, Dw)
          local Sw = u[39]; local mw = Sw:FindFirstChild(Gw); if mw then
            if mw:IsA("RemoteEvent") then
              L(mw.OnClientEvent, Dw);
            end;
          end;
        end; local function Gw(Dw)
          if type(Dw) == "table" then
            C.snap, C.at = Dw, os.clock();
          end;
        end;C.me = function ()
          local Dw, Sw = C.snap, ipairs; local mw = Dw and type(Dw.Entries) == "table" and Dw.Entries or {}; for Dw, gw in Sw(mw) do
            if type(gw) == "table" then
              Dw = u[1]; if gw.UserId == Dw.UserId then
                return gw;
              end;
            end;
          end;
        end;C.held = function ()
          local Dw = C.snap; return Dw ~= nil and r[Dw.Phase] == true and os.clock()- C.at < 30 and C.me() ~= nil;
        end; local Dw, Sw = {Liftoff = true, Launch = true, Chase = true, Boss = true, Finale = true }, u[20];Sw.peteRaid = function ()
          return workspace:GetAttribute("PeteRaidLockdown") == true or workspace:GetAttribute("Event_PeteSpaceRaid") == true and Dw[workspace:GetAttribute("PeteRaidPhase") or ""] == true;
        end; local Dw = u[20];Dw.lock = function ()
          local Dw = u[20]; if Dw.peteRaid() then
            return "PeteRaid";
          end;Dw = u[20]; if Dw.fuseZone then
            local Dw = u[20]; if Dw.fuseZone() then
              return "FuseZone";
            end;
          end; if C.held() then
            return "IslandWars";
          end;
        end; local Dw = u[20];Dw.realHum = function ()
          local Dw = u[20]; local Sw, mw = Dw.peteRaid() or C.held(); if Sw then
            mw = Sw;
          else
            Dw = u[1];mw = Dw:GetAttribute("RaceId") ~= nil;
          end; return mw;
        end; local Dw = u[20];Dw.highOk = function ()
          local Dw = u[20]; return (Dw.lock() or "FuseZone") ~= "FuseZone";
        end; local Dw; local Sw, mw = 0, u[20];mw.hideTread = function (mw)
          Sw = math.max(Sw, os.clock() + mw); if Dw then
            return;
          end; local mw = {};Dw = mw; for gw, Tw in ipairs(workspace:FindFirstChild("Plots") and workspace.Plots:GetChildren() or {}) do
            gw = {"TreadmillBottom", "TreadmillUpgrade"}; for nw, Bw in ipairs(gw) do
              nw = Tw:FindFirstChild(Bw); for gw, gw in ipairs(nw and (nw:IsA("BasePart") and {nw} or nw:GetDescendants()) or {}) do
                if gw:IsA("BasePart") then
                  mw[#mw + 1] = {gw, gw.CanTouch, gw.CanCollide};gw.CanTouch = false;gw.CanCollide = false;
                end;
              end;
            end;
          end;task.spawn(function ()
            while true do
              local gw, Tw = os.clock(), Sw; if not (gw < Tw) then
                break;
              end;task.wait(0.2);
            end; for Sw, Sw in ipairs(mw) do
              if Sw[1].Parent then
                Sw[1].CanTouch, Sw[1].CanCollide = Sw[2], Sw[3];
              end;
            end;Dw = nil;
          end);
        end; local Dw = u[1];L(Dw.CharacterAdded, function ()
          local Sw = u[20];Sw.hideTread(6);
        end); local function Sw()
          local mw = u[9]; local gw, gw = mw("RF/IslandWars/Fetch");Gw(gw);
        end;uw("RE/LiveEvents/Began", function (mw)
          if mw == "CursedIslandWars" then
            C.sd = false;C.col = nil;task.spawn(Sw);
          end;
        end);uw("RE/LiveEvents/Ended", function (mw)
          if mw == "CursedIslandWars" then
            C.snap = nil;C.sd = false;C.col = nil;
          end;
        end); local mw = Hw({name = "IslandWarsInfo", gap = 5});mw.on = function ()
          return C.snap ~= nil and r[C.snap.Phase] == true;
        end;mw.fn = Sw;uw("RE/IslandWars/State", Gw);uw("RE/IslandWars/Moment", function (r, Gw, mw)
          if r == "Cooldown" and type(Gw) == "string" then
            C.cd[Gw] = tonumber(mw) or 0;
          elseif r == "SuddenDeath" or r == "EarlySuddenDeath" or r == "Warning" and tonumber(Gw) and tonumber(Gw) <= 15 then
            C.sd = true;
          elseif r == "CollapseWarn" and type(Gw) == "table" then
            C.col, C.colAt = Gw, os.clock();
          elseif r == "Win" then
            C.sd = false;
          elseif r == "Outro" then
            C.sd = false;
          end;
        end);task.spawn(function ()
          local r = u[9]; local Gw, Gw = r("RF/LiveEvents/FetchRunning"); if type(Gw) == "table" then
            if Gw.CursedIslandWars then
              Sw();
            end;
          end;
        end); local function r(Gw)
          pcall(function ()
            local Sw = require(h.Controllers.Game.AdminAbuseClientController.Events.CursedIslandWars.Input);C.k0 = C.k0 or Sw.Knock;Sw.Knock = Gw and function ()
            end
            or C.k0;
          end);
        end;table.insert(u[20].cleanup, function ()
          r(false);
        end); local function Gw()
          local Sw = u[15]; local mw = Sw(); if mw then
            if C.col then
              if not (os.clock()- C.colAt < 8) then
                return false;
              end;
            else
              return false;
            end;
          else
            return false;
          end;Sw = RaycastParams.new();Sw.FilterType = Enum.RaycastFilterType.Include;Sw.FilterDescendantsInstances = C.col; local gw, gw = u[28], workspace:Raycast(mw.Position, u[28](0, - 14, 0), Sw); return gw ~= nil;
        end; local function Sw(mw)
          return H(function (H)
            return H.Name == mw;
          end);
        end; local H = Hw({name = "IslandWars", mover = true, gap = 0.3, pri = - 2, urgent = true, hold = true, where = "any"});H.on = function ()
          local mw, gw, Tw = C.snap, C.me(), u[25]; return Tw.ciw and mw ~= nil and X[mw.Phase] == true and gw ~= nil and gw.State == "Alive" and os.clock()- C.at < 30;
        end;H.want = function ()
          return true;
        end;H.run = function (mw, gw)
          r(true); while gw() do
            local gw, Tw, nw = C.snap, C.me(), u[15];mw = nw(); if gw then
              if Tw then
                if mw then
                  if Tw.State == "Alive" then
                    if not (X[gw.Phase]) then
                      break;
                    end;
                  else
                    break;
                  end;
                else
                  break;
                end;
              else
                break;
              end;
            else
              break;
            end; local X, Bw, iw = Tw.Team == "Red" and "Blue" or "Red", i(), gw.Island and gw.Island:FindFirstChild("Centre");nw = s(iw and (iw:FindFirstChild("Top")));Tw = nw and (C.sd or gw.Phase == "SuddenDeath" or Gw()); if Tw then
              if z(mw.Position- nw).Magnitude > 18 then
                local Gw = u[11];Gw("Island Wars: moving to the centre"); local Gw, iw;Gw, iw, mw.AssemblyLinearVelocity = u[44], u[28], z(nw- mw.Position).Unit * math.max(u[44](), 30) + u[28](0, mw.AssemblyLinearVelocity.Y, 0);
              end;
            end;nw, Tw = 25; for z, Gw in ipairs(type(gw.Entries) == "table" and gw.Entries or {}) do
              z = type(Gw) == "table" and Gw.Team == X and Gw.State == "Alive" and typeof(Gw.Model) == "Instance" and Gw.Model:FindFirstChild("HumanoidRootPart");Gw = z and (z.Position- mw.Position).Magnitude; if Gw then
                if Gw < nw then
                  nw, Tw = Gw, z;
                else
                end;
              else
              end;
            end; local z = u[25];Tw = if z.ciwT == "Walls and crystal" then nil else Tw; if gw.Phase ~= "Prep" then
              local Gw, iw = Sw("Bat"), Sw("PumpkinLauncher"); if Tw and nw <= 10 and Gw and Bw >= (C.cd.Bat or 0) then
                z = u[11];z("Island Wars: hitting an enemy");k(Gw);Ww(Tw.Position);n("RE/IslandWars/Use", "Swing", Tw);C.cd.Bat = math.max(C.cd.Bat or 0, Bw + 0.75);
              elseif iw then
                if Bw >= (C.cd.PumpkinLauncher or 0) then
                  local z, Gw = type(gw.Barriers) == "table" and gw.Barriers[X], type(gw.Crystals) == "table" and gw.Crystals[X]; local Sw = Tw and Tw.Position + Tw.AssemblyLinearVelocity * (nw / 110) or z and (tonumber(z.Health) or 0) > 0 and typeof(z.Model) == "Instance" and s(z.Model:FindFirstChild("Hitbox") or z.Model) or Gw and (tonumber(Gw.Health) or 0) > 0 and typeof(Gw.Model) == "Instance" and s(Gw.Model:FindFirstChild("Pivot", true) or Gw.Model); if Sw then
                    Gw = u[11];Gw(Tw and "Island Wars: shooting an enemy" or "Island Wars: shooting the enemy base");k(iw);Ww(Sw);z = iw:FindFirstChild("Handle") and iw.Handle:FindFirstChild("Muzzle"); local s, k = z and z:IsA("Attachment") and z.WorldPosition; if s then
                      k = s;
                    else
                      local z;z, k = u[28], mw.Position + u[28](0, 1.5, 0);
                    end; if (Sw- k).Magnitude > 1 then
                      C.shot = C.shot + 1;n("RE/IslandWars/Use", "Launch", C.shot, k, (Sw- k).Unit);C.cd.PumpkinLauncher = math.max(C.cd.PumpkinLauncher or 0, Bw + 1.25);
                    end;
                  end;
                end;
              end;
            end;X = u[23];X();
          end; return true;
        end;uw = hw["Cursed Island Wars"]; local X = d("ciw", uw:Text("Cursed Island Wars Status", "Waiting for Cursed Island Wars"));R(uw, "Auto Play Cursed Island Wars", "ciw", true, function (z)
          r(z and C.held()); if not (z) then
            yw(H);
          end;
        end);Dw = u[25];Dw.ciwT = "Enemies and base";uw:Dropdown("Island Wars Target", {"Enemies And Base", "Walls And Crystal"}, "Enemies And Base", function (H)
          local r = u[25];r.ciwT = H == "Walls And Crystal" and "Walls and crystal" or "Enemies and base";
        end); local H = Hw({name = "WarsInfo", gap = 1});H.on = function ()
          return jw("Admin Abuse") or jw("Event");
        end;H.fn = function ()
          local H, r, z = C.snap, C.me(), u[25]; local C = z.ciw;X((if C then not C else "Off") or H and r and H.Phase .. " | Team " .. tostring(r.Team) .. " | " .. tostring(r.State) or H and "Watching, you are not on a team" or "Waiting for Cursed Island Wars");
        end;
      end);

      D("39_sky#1", function ()
        local H = select(2, pcall(require, h.Shared.Util.BlackMarket)); local C, X = select(2, pcall(require, h.Data.BlackMarket)), u[28]; local r = X(8455, 71, - 385); local z, s, k = Hw({name = "Market", mover = true, gap = 1, pri = 3}), {}, {}; for Ww, uw in ipairs(type(C) == "table" and C.Items or {}) do
          X, Ww = uw.StockMin or 1, uw.StockMax or 1; local Gw = (tostring(uw.DisplayName or uw.Id):gsub(" Mutation$", "") .. ((uw.Kind == "Mutation" or uw.Kind == "Item") and " Mutation" or "")) .. " (" .. ((Ww > 1 and "x" .. (X < Ww and X .. "-" or "") .. Ww .. " - " or "") .. math.floor(uw.PriceHours * 10 + 0.5) / 10 .. "h of income") .. ")";s[#s + 1] = Gw;k[Gw] = uw;
        end; local function Ww()
          local uw, Gw = {}, u[25]; for Dw, Sw in ipairs(Gw.bmItems or {}) do
            Dw = k[Sw]; if Dw then
              uw[Dw.Id] = Dw;
            end;
          end; return uw;
        end;C = hw["Black Market"]; local function uw()
          local Gw, Dw, Sw = {}, ipairs, u[20]; local mw = table.pack(Sw.ownedWeapons()); for gw, gw in Dw(vm_unpack(mw)) do
            Sw = u[20]; if Sw.weaponId[gw] ~= "Raygun" then
              Gw[#Gw + 1] = gw;
            end;
          end; return Gw;
        end; local function Gw(Dw)
          local Sw, mw, gw = ipairs, {}, u[1];vm_append(mw, 0, gw.Character, I()); for gw, gw in Sw(mw) do
            for Sw, Sw in ipairs(gw and gw:GetChildren() or {}) do
              if Sw:IsA("Tool") then
                if Sw:GetAttribute("GearName") == Dw then
                  return Sw;
                end;
              end;
            end;
          end;
        end; local function Dw(Sw, mw, gw)
          local Tw = u[1]; local nw, Bw, iw = "SAE_" .. gw .. "_" .. Tw.UserId .. ".txt", {};pcall(function ()
            for gw in readfile(nw):gmatch("[^\10]+") do
              Bw[gw] = true;
            end;
          end); local function gw()
            local Tw = {}; for Cw, Cw in ipairs(uw()) do
              if not (Bw[Cw]) then
                Tw[#Tw + 1] = Cw;
              end;
            end; return Tw;
          end; local function Tw()
            local Cw = gw(); local Fw, Ew, Ew = table.concat(Cw, "|"), u[25], table.concat(u[25][mw] or {}, "|"); if Fw ~= Ew then
              local Fw = u[25];Fw[mw] = Cw;pcall(function ()
                iw:Set(Cw, true);
              end);
            end; return Cw;
          end; local Cw, Cw, Fw = u[20], N(function ()
            task.defer(Tw); return uw();
          end, u[20].weaponIcon);iw = a(Sw, "Switch Weapons", mw, Cw, gw(), function (Sw)
            if K.busy then
              return;
            end; for mw, gw in ipairs(uw()) do
              mw = table.find(Sw, gw);Bw[gw] = if mw then nil else not mw;
            end;Sw = {}; for uw in next, Bw, nil do
              Sw[#Sw + 1] = uw;
            end;pcall(writefile, nw, table.concat(Sw, "\10"));
          end, true);Fw(iw);task.delay(5, Tw); local uw = {}; local Sw, mw = - 1; local gw, nw, Bw = 0, setmetatable, {__mode = "k"}; local iw, Cw, Fw = nw({}, Bw), setmetatable, {__mode = "k"}; local nw = Cw({}, Fw); local Bw; local function Cw(Fw)
            local Ew = u[1]; local Vw, Jw = Ew.Character, i(); if not (Vw) then
              return;
            end; if os.clock()- Sw > 0.5 then
              Sw, uw = os.clock(), {}; local Sw, ow = ipairs, table.pack(Tw()); for Tw, Pw in Sw(vm_unpack(ow)) do
                Ew, Tw = uw, u[20];Ew[#Ew + 1] = Gw(u[20].weaponId[Pw] or Pw);
              end; if #uw == 0 then
                Sw = u[20];ow = Sw.bat(); if ow then
                  local Gw = u[20]; if not (Gw.raygun(ow)) then
                    uw[1] = ow;
                  end;
                end;
              end;
            end; if Fw then
              Ew = u[8]; local Gw = Ew(); if Gw then
                if #uw == 0 then
                  return;
                end;
              else
                return;
              end; if Bw then
                if os.clock()- Bw[2] > 0.6 then
                  local Sw = Bw[3]; if typeof(Sw) == "Instance" then
                    if Sw == Fw then
                      if Sw.Parent then
                        if (tonumber(Sw:GetAttribute("Health")) or 1) > 0 then
                          nw[Bw[1]] = os.clock() + 300;
                        end;
                      end;
                    end;
                  end;Bw = nil;
                end;
              end; local function Sw(Tw)
                return Jw >= (tonumber(Tw:GetAttribute("CooldownEndTime")) or 0) and os.clock()- (iw[Tw] or - 9) > 0.7 and os.clock() > (nw[Tw] or 0);
              end; local Tw, nw = uw, 0; for Ew, Ew in ipairs(Tw) do
                nw = if Ew.Parent == Vw then nw + 1 else nw;
              end;Tw = nw == 1 and mw and mw.Parent == Vw and Sw(mw) and mw; if Tw then
              else
                local Ew, ow = mw and table.find(uw, mw) or 0, #uw; for Pw = 1, ow, 1 do
                  local ow = uw; local Mw = ow[(Ew + Pw- 1) % #uw + 1]; if Sw(Mw) then
                    Tw = Mw; break;
                  end;
                end;Ew = Tw or nw == 1 and mw and mw.Parent == Vw and mw;Tw = Ew or uw[1]; if nw > 1 or Tw.Parent ~= Vw then
                  if nw > 0 then
                    pcall(Gw.UnequipTools, Gw);
                  end;pcall(Gw.EquipTool, Gw, Tw);gw = os.clock();
                end;mw = Tw;
              end;Gw = Tw:GetAttribute("IsBat") ~= true; if os.clock()- gw > (Gw and 0 or 0.3) then
                if Sw(Tw) then
                  iw[Tw] = os.clock();pcall(Tw.Activate, Tw); if Gw then
                    Bw = Bw or {Tw, os.clock(), Fw};
                  end;
                end;
              end; return;
            end;Fw = uw; for uw, uw in ipairs(Fw) do
              if uw.Parent ~= Vw then
                if uw.Parent ~= nil then
                  uw.Parent = Vw;
                end;
              end; if uw.Parent == Vw then
                if Jw >= (tonumber(uw:GetAttribute("CooldownEndTime")) or 0) then
                  pcall(uw.Activate, uw);
                end;
              end;
            end;
          end; return Cw;
        end;X = u[20];X.wpick = Dw;Dw = {}; for X, uw in next, k, nil do
          if uw.Id == "BlacklistedMutation" then
            Dw[#Dw + 1] = X;
          elseif uw.Id == "SpiritBloomMutation" then
            Dw[#Dw + 1] = X;
          end;
        end; local X = d("bm", C:Text("Black Market Status", "Off"));R(C, "Auto Buy Black Market", "bm", false, function (uw)
          if not (uw) then
            yw(z);
          end;
        end); local uw, Gw = setmetatable, {__index = function (Sw, Sw)
          return k[Sw] and k[Sw].Icon;
        end };a(C, "Items To Buy", "bmItems", s, Dw, nil, true).Icons = uw({}, Gw);_(C, "Amount Per Item", "bmQty", 1, 5, 5, nil, 1);_(C, "Max Price", "bmMaxH", 0, 25, 0, "h", 1, nil, "Skip items that cost more than this many hours of your pet income (0 = any price)");R(C, "Unequip Pets For Lower Prices", "bmPets", false, nil, "Unequip before buying, Equip Best after");R(C, "Auto Use Free Rerolls", "bmRoll", false, nil, "Only uses rerolls you already have"); local function s()
          local k, k, uw = u[34], pcall(u[34].Save.Peek); return k and type(uw) == "table" and uw or {};
        end; local function k(uw, Gw, Sw)
          local mw = u[8]; local gw, Tw = mw(), os.clock(); if gw then
            gw.PlatformStand = true;
          end; repeat
            gw = u[26];gw(uw);mw = u[23];mw();
          until os.clock()- Tw >= Gw or Sw and Sw();gw = u[8];Gw = gw(); if Gw then
            Gw.PlatformStand = false;
          end;
        end; local function uw(Gw, Sw)
          local mw = u[28];Gw += mw(0, 3, 0);mw = u[15]; local gw = mw(); if gw then
            if (gw.Position- Gw).Magnitude > 300 then
              Aw(Gw, Sw);
            end;
          end;mw = u[15];gw = mw(); if gw then
            if (gw.Position- Gw).Magnitude > 30 then
              local mw, gw = u[26], u[27];mw(gw(Gw));
            end;
          end; return Sw();
        end; local function Gw(Sw, mw)
          local gw = u[15]; local Tw = gw();gw = nil; if Tw then
            local nw = u[16];gw = nw(Tw.Position);
          else
            gw = Tw;
          end; local nw, Bw = not gw; if gw then
            Tw = u[17];Bw = (Tw(Sw, mw));
          else
            Bw = nw;
          end; return Bw;
        end; local function Sw()
          return type(H) == "table" and H.LiveVisit();
        end; local mw, gw = {}, u[1]; local Tw, nw = "ChilliLibrary/SAE_BMPets_" .. gw.UserId .. ".txt", 0; local function gw()
          local Bw, iw = pcall(isfile, Tw); return Bw and iw;
        end; local function Bw()
          for iw = 1, 5, 1 do
            iw = u[9];iw("RF/Haul/WearBest");task.wait(1);iw = u[9]; local Cw, Cw = iw("RF/Haul/FetchWearBestStatus"); if not (Cw) then
              break;
            end;
          end;pcall(delfile, Tw);table.clear(u[20].penOut);
        end; if gw() then
          Dw = tostring(select(2, pcall(readfile, Tw))); for iw in Dw:gmatch("[^\10]+") do
            C = u[20];C.penOut[iw] = true;
          end;
        end;task.spawn(function ()
          while true do
            local C = u[56]; if not C then
              break;
            end; if os.clock() > nw then
              if gw() then
                Bw();
              end;
            end;task.wait(10);
          end;
        end); local function C(Dw)
          local iw = Ww()[Dw.Id]; local Ww, Cw = iw and (Dw.Stock or 0) > 0; if Ww then
            local Fw;Fw, Cw = u[25], (mw[Dw.Id] or 0) < (u[25].bmQty or 5);
          else
            Cw = Ww;
          end;Ww = nil; if Cw then
            local Fw = u[25]; local Ew = (Fw.bmMaxH or 0) == 0; if Ew then
              Ww = Ew;
            else
              Fw = nil;Fw, Ww = u[25], iw.PriceHours <= u[25].bmMaxH;
            end;
          else
            Ww = Cw;
          end; return Ww and (tonumber(s().Money) or 0) >= (Dw.Price or 1 / 0);
        end; local function Ww()
          local Dw, iw = Sw(); local Cw, Fw = s().BlackMarket, u[25]; return Fw.bmRoll and Dw and type(Cw) == "table" and Cw.VisitId == Dw and (tonumber(Cw.RerollCredits) or 0) > 0 and H.CanReroll(iw);
        end; local function Dw()
          local iw = s().BlackMarket; if type(iw) ~= "table" then
            return true;
          elseif iw.VisitId ~= Sw() then
            return true;
          end; for Cw, Cw in ipairs(iw.Offer or {}) do
            if C(Cw) then
              return true;
            end;
          end; return Ww();
        end;z.on = function ()
          local iw = u[25]; if not (iw.bm) then
            return false;
          end; local iw, Cw = Sw(); if not (iw) then
            X("Waiting for Slick Rick"); return false;
          end; if iw ~= mw.v then
            table.clear(mw);mw.v = iw;
          end;X(("Slick Rick is here, leaves in %ds"):format(math.max(0, math.floor((Cw or 0)- i())))); return (tonumber(s().SpeedPower) or 0) >= 250000000000 and Dw();
        end;z.want = function ()
          local Dw = u[21]; if not (Dw()) then
            return true;
          end;
        end;z.run = function (Dw, iw)
          if u[13](iw) then
            if not (Gw(iw, "Black Market")) then
              return;
            end;
          else
            return;
          end;Dw = H.Station and H.Station(); local H = Dw and Dw.Position or r;X("Going to Slick Rick"); if not (uw(H, iw)) then
            return;
          end; local r, uw = u[27], u[28];k(r(H + uw(0, 3, 6)), 0.4);Dw, uw, r = s().BlackMarket, Sw(), u[25];H = r.bmPets and type(Dw) == "table" and Dw.VisitId ~= uw and table.clone(s().EquippedAssets or {}) or {}; if #H > 0 then
            nw = os.clock() + 120;pcall(writefile, Tw, table.concat(H, "\10"));X("Taking pets out of the pen");uw = ipairs; for k, k in uw(H) do
              Dw = u[20];Dw.penOut[k] = true;
            end;r = ipairs; for k, Gw in r(H) do
              k = u[9];k("RF/PenRoster/AskDoff", Gw);
            end;
          end;Dw = u[9];r, H, uw = Dw("RF/BlackMarket/AskOpen"); if not H then
            X(tostring(uw or "Slick Rick closed"));z.at = os.clock() + 30; if gw() then
              Bw();
            end;nw = 0; return;
          end; repeat
            H, Dw = ipairs, (s().BlackMarket or {}).Offer or {}; for r, z in H(Dw) do
              while iw() and (C(z)) do
                uw = u[9]; local H, H, C = uw("RF/BlackMarket/AskBuy", z.Id);r = u[11];r(tostring(C or z.Id), H and "ok" or "warn"); if not (H) then
                  break;
                end;mw[z.Id] = (mw[z.Id] or 0) + 1;C = 0; while C < 0.5 do
                  H = u[23];C += H();
                end; for H, H in ipairs((s().BlackMarket or {}).Offer or {}) do
                  z = if H.Id == z.Id then H else z;
                end;
              end;
            end; if iw() then
              if not (Ww()) then
                break;
              end;
            else
              break;
            end; local H = u[9]; local C, C, r = H("RF/BlackMarket/AskReroll");H = u[11];H(tostring(r or "Rerolled"), C and "ok" or "warn"); if not (C) then
              break;
            end;H = mw.v;table.clear(mw);mw.v = H;H = 0; while H < 0.5 do
              C = u[23];H += C();
            end;
          until false; if gw() then
            X("Equipping best pets");Bw();
          end;nw = 0; return true;
        end;
      end);

      D("40_esp#1", function ()
        local H = hw.ESP; local C = gethui and gethui() or G("CoreGui"); local X = Color3.fromRGB; local r = UDim2.fromScale; local z = UDim2.fromOffset; local s = Vector2.new; local k = ColorSequenceKeypoint.new; local Ww = ColorSequence.new; local uw = math.floor; local Gw = math.max; local Dw = Color3.new(1, 1, 1); local Sw = Color3.new(0, 0, 0); local mw = 1 / 0; local gw = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold); local Tw = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular);R(H, "Inventory Values", "espInv", true); local function nw(...)
          local Bw, iw = {...}, {}; for Cw = 1, #Bw, 4 do
            iw[#iw + 1] = k(Bw[Cw], X(Bw[Cw + 1], Bw[Cw + 2], Bw[Cw + 3]));
          end; return Ww(iw);
        end; local Bw, iw, Cw = nw(0, 8, 8, 8, 1, 8, 8, 8), {t = nw(0, 255, 231, 158, 0.4, 255, 196, 66, 1, 214, 142, 12), s = nw(0, 122, 76, 0, 0.55, 62, 38, 0, 1, 20, 12, 0), o = X(255, 232, 152)}, {};Cw.t = nw(0, 255, 198, 132, 0.4, 255, 146, 40, 1, 206, 92, 0);Cw.s = nw(0, 112, 54, 0, 0.55, 56, 27, 0, 1, 18, 8, 0);Cw.o = X(255, 194, 112); local Fw, Ew, Vw = {t = nw(0, 255, 105, 105, 0.4, 255, 28, 40, 1, 184, 0, 18), s = nw(0, 124, 0, 15, 0.55, 61, 0, 9, 1, 18, 0, 3), o = X(255, 128, 138)}, {t = nw(0, 170, 255, 160, 0.45, 58, 255, 55, 1, 20, 109, 0), s = nw(0, 10, 52, 6, 1, 3, 16, 0), o = X(58, 255, 55)}, {};Vw.t = nw(0, 255, 255, 255, 0.5, 222, 222, 222, 1, 255, 255, 255);Vw.s = Bw; local function Jw(ow)
          return {t = Ww({k(0, ow:Lerp(Dw, 0.5)), k(0.4, ow:Lerp(Dw, 0.1)), k(1, ow:Lerp(Sw, 0.25))}), s = Ww({k(0, ow:Lerp(Sw, 0.55)), k(0.55, ow:Lerp(Sw, 0.75)), k(1, ow:Lerp(Sw, 0.92))})};
        end; local function k()
          local Ww = workspace.CurrentCamera; return Ww and Ww.ViewportSize.Y or 1080;
        end; local function Ww(ow)
          return Gw(6, uw(math.clamp(k() * 0.014, 13, 19) * ow));
        end; local function ow(Pw, Mw)
          return Gw(30, uw(Pw * Mw));
        end; local function Pw()
          return T("ScreenGui", {Parent = C, Archivable = false, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 48});
        end; local function C(Mw)
          return Mw and Mw.Parent and Mw or Pw();
        end; local function Mw(Xw)
          local pw = T("BillboardGui", {Parent = Xw, AlwaysOnTop = true, LightInfluence = 0, MaxDistance = mw});Xw = T("Frame", {Parent = pw, BackgroundTransparency = 1, BorderSizePixel = 0, Size = r(1, 1)});T("UIListLayout", {Parent = Xw, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}); return pw, Xw;
        end; local function Xw(pw)
          pw.BackgroundTransparency = 1;pw.Text = "";pw.TextScaled = true; return T("TextLabel", pw);
        end; local function pw(ww, ew, vw, bw, Uw, Iw)
          local rw = T("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round, Color = Dw, Transparency = ew});rw.Thickness = pcall(function ()
            rw.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize;
          end) and vw or bw;rw.Parent = ww; return T("UIGradient", {Parent = rw, Rotation = 90, Color = Uw}), T("UIGradient", {Parent = ww, Rotation = 90, Color = Iw});
        end; local function ww(ew, vw, bw, Uw)
          local Iw = T("Frame", {Parent = ew, BackgroundTransparency = 1, BorderSizePixel = 0, Size = r(1, Uw), LayoutOrder = bw});ew, bw = Xw({Parent = Iw, Size = r(1, 1), ZIndex = 2, FontFace = vw, Position = z(1, 1), TextColor3 = Sw, TextTransparency = 0.1}), Xw({Parent = Iw, Size = r(1, 1), ZIndex = 3, FontFace = vw, TextColor3 = Dw});vw, Uw = pw(bw, 0.05, 0.05, 1.2); return {h = Iw, sh = ew, l = bw, sg = vw, tg = Uw};
        end; local function ew(vw, bw, Uw)
          if vw.l.Text ~= bw then
            vw.l.Text, vw.sh.Text = bw, bw;
          end; if vw.p ~= Uw then
            vw.p, vw.tg.Color, vw.tg.Rotation, vw.sg.Color = Uw, Uw.t, Uw.r or 90, Uw.s;
          end;
        end; local function vw(bw, Uw, Iw, rw)
          return T("Highlight", {Adornee = bw, Parent = Uw, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, FillTransparency = 0.76, OutlineTransparency = 0.02, FillColor = Iw, OutlineColor = rw});
        end; local function bw(Uw)
          for Iw, Iw in ipairs(Uw) do
            pcall(function ()
              Iw:Disconnect();
            end);
          end;table.clear(Uw);
        end; local function Uw(Iw, rw, cw)
          local zw, Yw, tw = false, false, false; local function sw()
            if tw then
              return;
            elseif zw == Yw then
              return;
            end;Yw = zw; if zw then
              rw();
            else
              cw();
            end;
          end;table.insert(u[20].cleanup, function ()
            tw = true;cw();
          end); local function rw(cw)
            zw = cw;sw();task.delay(0.35, sw);
          end; return H:Toggle(Iw, false, rw);
        end; local function Iw(rw, cw, zw)
          H:Slider(rw, 50, 200, 75, function (rw)
            zw(rw / 100);
          end, "%", 5, nil, cw);
        end; do
          local rw = {3.2, 1.35, 1.2, 1, 1.1, 1}; local cw = Font.new("rbxassetid://12187365977", Enum.FontWeight.Bold); local zw, Yw = nw(0, 255, 255, 255, 0.2, 206, 212, 224, 0.42, 74, 80, 94, 0.58, 42, 46, 56, 0.78, 158, 166, 182, 1, 250, 252, 255), {};Yw.t = nw(0, 255, 255, 255, 0.5, 222, 238, 255, 1, 255, 255, 255);Yw.s = Bw; local tw = Jw(X(77, 255, 122)); local sw, kw = Jw(X(143, 227, 255)), {Golden = iw};kw.Sakura = Jw(X(255, 158, 216));kw.GreatBloom = Jw(X(124, 255, 196));kw.Boss = Jw(X(255, 122, 122));kw.Monstrous = Jw(X(192, 139, 255));kw.Silver = {t = nw(0, 255, 255, 255, 0.45, 214, 222, 232, 1, 150, 160, 175), s = nw(0, 60, 66, 78, 0.55, 30, 33, 40, 1, 10, 11, 14)};kw.Rainbow = {t = nw(0, 255, 107, 107, 0.2, 255, 179, 107, 0.4, 255, 240, 107, 0.6, 107, 255, 138, 0.8, 107, 200, 255, 1, 185, 107, 255), s = nw(0, 20, 20, 30, 1, 8, 8, 12), r = 0}; local Kw = u[39]; local lw, dw, Zw, Ow, Rw, aw, Nw, _w, qn, Hn, yn, Wn, un = Kw:FindFirstChild("RF/EggWorld/AskFieldEggSnapshot"), 0, 5, 0, {Icon = true, Name = true, Value = true }, 0.75, false, true, false, {}, {}, {}; local An, Gn, fn, hn, xn = false, 0, 0, false; local Dn, jn = false, false; local function Sn(Qn)
            local mn = yn[Qn]; if mn then
              return mn;
            end; local Ln = M(Qn);Ln = type(Ln) == "table" and Ln or nil; local gn = Ln and type(Ln.Rarity) == "table" and Ln.Rarity or nil; local Tn, nn = Jw(gn and typeof(gn.Color) == "Color3" and gn.Color or Dw), gn and gn.RarityGradient; if gn then
              if typeof(nn) ~= "Instance" then
                local Jw, Bn, Cn = ipairs, {"Assets", "UI", "RarityGradients", tostring(gn._id or gn.DisplayName or ""), "RarityGradient"}, h; for Fn, Fn in Jw(Bn) do
                  Cn = Cn and (Cn:FindFirstChild(Fn));
                end;nn = Cn;
              else
              end;
            else
            end; if typeof(nn) == "Instance" then
              if nn:IsA("UIGradient") then
                Tn.t, Tn.r = nn.Color, nn.Rotation;
              end;
            end; local Jw = gn and tostring(gn.DisplayName or gn._id or "") or "";mn = {n = gn and tonumber(gn.RarityNumber or gn.Rank) or 0, nm = Jw, rp = Jw:upper() == "SECRET" and {t = zw, s = Tn.s, r = 90} or Tn, dn = tostring(Ln and Ln.DisplayName or Qn), ic = Ln and Ln.Icon or nil };yn[Qn] = mn; return mn;
          end; local function Jw(zw)
            local yn, Qn = zw.Model; if typeof(yn) == "Instance" then
              Qn = yn:FindFirstChild("Hitbox", true) or yn:FindFirstChildWhichIsA("BasePart", true);
            else
              local mn = workspace:FindFirstChild("AreaEggSlotsClient");yn = mn and mn:FindFirstChild(zw.Uid);Qn = yn and yn:IsA("Model") and yn:FindFirstChild("Hitbox");
            end; return Qn and Qn:IsA("BasePart") and Qn or nil;
          end; local function zw(yn)
            yn = tonumber(yn) or 0; local Qn = 0; while math.abs(yn) >= 1000 and Qn < #o do
              yn, Qn = yn / 1000, Qn + 1;
            end; return (Qn == 0 and "%.0f" or "%.2f"):format(yn) .. (o[Qn] or "");
          end; local function yn(Qn)
            local mn = workspace.CurrentCamera; return mn and Qn * mn.ViewportSize.Y / (40 * math.tan(math.rad(mn.FieldOfView) * 0.5)) or mw;
          end; local function Qn(mn)
            local Ln, gn = mn.v, 0; for Tn, nn in ipairs(rw) do
              gn = if Ln[Tn] then gn + nn else gn;
            end;gn = Gw(gn, 1); for Tn, nn in ipairs(mn.hs) do
              nn.Visible, nn.Size = Ln[Tn], r(1, Ln[Tn] and rw[Tn] / gn or 0);
            end; local rw, Tn, nn = ow(120, aw), Gw(1, uw(Ww(aw) * gn)), 4.5 * aw; if mn.w ~= rw or mn.ht ~= Tn or mn.f ~= Nw then
              Ln = nil;Ln, mn.w, mn.ht = Nw, rw, Tn;mn.f = Ln;mn.b.Size, mn.b.MaxDistance = Nw and r(nn, nn * Tn / rw) or z(rw, Tn), Nw and yn(nn) or mw;
            end;
          end; local function rw()
            local yn, mn = Mw(xn); local Ln = T("Frame", {Parent = mn, BackgroundTransparency = 1, BorderSizePixel = 0}); local gn = T("ImageLabel", {Parent = Ln, AnchorPoint = s(0.5, 1), BackgroundTransparency = 1, Position = r(0.5, 1), Size = r(1, 1), ScaleType = Enum.ScaleType.Fit});T("UIAspectRatioConstraint", {Parent = gn, DominantAxis = Enum.DominantAxis.Height}); local Tn, nn = {b = yn, ic = gn, r = {}, hs = {Ln}, v = { false, true, false, false, false, false }}, {gw, cw, gw, gw, gw}; for cw, yn in ipairs(nn) do
              Tn.r[cw] = ww(mn, yn, cw, 0);Tn.hs[cw + 1] = Tn.r[cw].h;
            end;Qn(Tn); return Tn;
          end; local function cw(yn)
            return w(yn.AssetCategory, yn.AssetScale, type(yn.Mutations) == "table" and yn.Mutations);
          end; local function yn(mn, Ln, gn)
            local Tn, nn = {}, workspace:FindFirstChild("PlacedEggRenders"); local Bn; if nn then
              local Cn = u[22];Bn = Cn("Egg", "ReadOwnerEggs", mn.UserId);
            else
              Bn = nn;
            end; if type(Bn) ~= "table" then
              return Tn;
            end; local Cn, Fn = tostring(mn.UserId), {}; for En, En in ipairs(nn:GetChildren()) do
              if En.Name:find(Cn, 1, true) then
                Fn[#Fn + 1] = En;
              end;
            end; for En, Vn in next, Bn, nil do
              if type(Vn) == "table" and Vn.Placement ~= nil and type(Vn.AssetCategory) == "string" then
                local Bn, Jn = tostring(En); for En, En in ipairs(Fn) do
                  if En.Name:find(Bn, 1, true) or En:GetAttribute("Uid") == Bn then
                    Jn = En; break;
                  end;
                end; if Jn then
                  nn, Cn = pcall(function ()
                    return Jn:IsA("Model") and Jn:GetPivot() or Jn.CFrame;
                  end);mn = type(Vn.Mutations) == "table" and Vn.Mutations or {};Tn[#Tn + 1] = {Uid = gn .. Bn, AssetCategory = Vn.AssetCategory, AssetScale = Vn.AssetScale, Mutations = mn, BaseMutation = Vn.BaseMutation or mn[1], State = "Base", AreaId = Ln, BottomCFrame = nn and Cn or nil, Model = Jn};
                end;
              end;
            end; return Tn;
          end; local function mn(Ln, gn)
            local Tn = Ln.State ~= "Claimed" and gn.n >= Zw and not (Ow > 0 and cw(Ln) < Ow); return Tn;
          end; local function Ln(gn, Tn, nn)
            local Bn, Cn, Fn, En, Vn, Jn = Jw(Tn), Tn.BottomCFrame, gn.r, {}, {}, {}; local Jw = typeof(Cn) == "CFrame"; if Jw then
              local on = Bn or workspace.Terrain; if gn.a ~= on or gn.cf ~= Cn then
                gn.a, gn.cf, gn.b.Adornee = on, Cn, on; local Pn;Pn, gn.b.StudsOffsetWorldSpace = u[28], Cn.Position- on.Position + u[28](0, (Bn and Bn.Position.Y- Cn.Position.Y or 1) + 0.8, 0);
              end;
            end; local function Bn(on)
              if type(on) == "string" then
                if on ~= "" then
                  if on ~= "Normal" then
                    if not (Vn[on]) then
                      Vn[on] = true;En[#En + 1] = on;
                    end;
                  end;
                end;
              end;
            end;Bn(Tn.BaseMutation); for Vn, on in next, type(Tn.Mutations) == "table" and Tn.Mutations or {}, nil do
              Bn(type(Vn) == "string" and on == true and Vn or on);
            end; local Vn, on, Pn, Mn, Xn, pn, wn = tonumber(Tn.AssetScale) or 1, {}, Rw.Icon == true and nn.ic ~= nil, Rw.Name == true, Rw.Rarity == true and nn.nm ~= "", Rw.Mutation == true and En[1] ~= nil, Rw.Value;vm_append(on, 0, Pn, Mn, Xn, pn, wn == true, false); if on[1] then
              if gn.ic.Image ~= tostring(nn.ic) then
                gn.ic.Image = tostring(nn.ic);
              end;
            end; if on[2] then
              ew(Fn[1], nn.dn, Yw);
            end; if on[3] then
              ew(Fn[2], nn.nm:upper(), nn.rp);
            end; if on[4] then
              nn = {}; for Yw, pn in ipairs(En) do
                nn[Yw] = (J[pn] or pn):gsub("%s*[Mm]utation$", ""):upper();
              end;ew(Fn[3], table.concat(nn, " + "), kw[En[1]] or sw);
            end; if on[5] then
              ew(Fn[4], "$" .. zw(cw(Tn)) .. "/s", tw);
            end;wn, Bn = Rw.Weight; if wn then
              nn = u[22];Bn = nn("Rec", "WeightKgForScale", Tn.AssetCategory, Vn);
            else
              Bn = wn;
            end; if tonumber(Bn) then
              Jn[#Jn + 1] = zw(Bn) .. " kg";
            end; if Rw.Size then
              Jn[#Jn + 1] = ("x%.2f"):format(Vn);
            end;Vn = Rw["Sell Price"]; if Vn then
              Pn = u[22];Bn = (Pn("Rec", "SellPrice", Tn));
            else
              Bn = Vn;
            end; if tonumber(Bn) then
              Jn[#Jn + 1] = "$" .. zw(Bn);
            end;Xn, Pn = Rw.Distance and Jw; if Xn then
              Mn = u[15];Pn = (Mn());
            else
              Pn = Xn;
            end; if Pn then
              Jn[#Jn + 1] = ("%dm"):format(uw((Pn.Position- Cn.Position).Magnitude + 0.5));
            end; if Rw.Area then
              if Tn.AreaId ~= nil then
                Jn[#Jn + 1] = tostring(Tn.AreaId);
              end;
            end; if Rw.State then
              if Tn.State ~= nil then
                if Tn.State ~= "Slot" then
                  Jn[#Jn + 1] = tostring(Tn.State);
                end;
              end;
            end;on[6] = #Jn > 0; if on[6] then
              ew(Fn[5], table.concat(Jn, "  |  "), Vw);
            end; for Jw, cw in ipairs(gn.v) do
              if cw ~= on[Jw] then
                gn.v = on;Qn(gn); break;
              end;
            end;
          end; local function Jw(cw, zw, Yw)
            xn = C(xn); local tw = {}; local sw = os.clock(); local function kw(gn)
              local Tn = Sn(gn.AssetCategory); if An then
                if mn(gn, Tn) then
                  tw[gn.Uid] = true; local Sn, mn, nn = Hn, gn.Uid, Hn;Sn[mn] = nn[gn.Uid] or (rw());Sn = Hn;Ln(Sn[gn.Uid], gn, Tn);
                end;
              end;
            end; local function rw(Sn, mn, Ln)
              for gn, gn in ipairs(yn(Sn, mn, Ln)) do
                kw(gn);
              end;
            end; local yn = next; for Sn, Sn in yn, cw, nil do
              if type(Sn) == "table" then
                if type(Sn.Uid) == "string" then
                  if type(Sn.AssetCategory) == "string" then
                    kw(Sn);
                  end;
                end;
              end; if os.clock()- sw > 0.002 then
                Sn = u[23];Sn();sw = os.clock(); if zw ~= fn then
                  return;
                elseif Yw ~= Gn then
                  return;
                elseif not (An) then
                  return;
                end;
              else
              end;
            end; if An then
              if _w then
                zw = u[1];rw(zw, "Your Base", "base:");
              end;
            end; if An and qn then
              yn, cw = ipairs, table.pack(f:GetPlayers()); for sw, sw in yn(vm_unpack(cw)) do
                Yw = u[1]; if sw ~= Yw then
                  rw(sw, sw.DisplayName .. " Base", "base" .. sw.UserId .. ":");
                end;
              end;
            end;zw = Hn; for rw, cw in next, zw, nil do
              if not (tw[rw]) then
                Hn[rw] = nil;cw.b:Destroy();
              end;
            end; return true;
          end; local function rw()
            if An then
              if not (un) then
                return;
              end;
            else
              return;
            end;Dn = true; if jn then
              return;
            end;jn = true;task.defer(function ()
              while true do
                local cw = An and un and Dn; if not cw then
                  break;
                end;Dn = false;fn += 1; local cw, zw = pcall(Jw, un, fn, Gn); if cw then
                  if zw ~= true then
                    Dn = true;
                  end;
                end;zw = u[23];zw();
              end;jn = false;
            end);
          end; local function Jw(cw)
            return type(cw) == "table" and type(cw.Records) == "table" and cw.Records or nil;
          end; local function cw()
            local zw = Gn; if un then
              if next(Hn) == nil then
                rw();
              end;
            end; local Yw = u[22]; local tw = Jw(Yw("Egg", "ReadFieldEggs")); if tw then
            else
              if lw then
                if os.clock() >= dw then
                  dw = os.clock() + 30; local Yw, sw = pcall(lw.InvokeServer, lw);tw = Yw and Jw(sw) or nil;
                else
                end;
              else
              end;
            end; if zw ~= Gn then
              return;
            elseif not (An) then
              return;
            end; if tw then
              un = {}; for Jw, zw in next, tw, nil do
                un[Jw] = zw;
              end;
            end; if un then
              rw();
            end;
          end; local function Jw()
            if hn then
              return;
            end;hn = true;task.delay(0.5, function ()
              hn = false; if An then
                task.spawn(pcall, cw);
              end;
            end);
          end; local function zw()
            local Yw = Hn; for tw, tw in next, Yw, nil do
              tw.w = nil;Qn(tw);
            end;
          end; local function Yw()
            An = true; local tw, sw = Gn, u[34]; local kw = sw.Egg or {}; local function lw(dw, yn)
              task.spawn(function ()
                while true do
                  local un = Gn; if not (tw == un) then
                    break;
                  end;task.wait(dw); if tw == Gn then
                    yn();
                  end;
                end;
              end);
            end;sw = {"FieldRefreshed", "FieldShifted", "FieldGone", "FieldClaimed", "SnapshotRefreshed"}; for tw, dw in ipairs(sw) do
              tw = kw[dw]; if type(tw) == "table" then
                if tw.Connect then
                  local sw, dw = pcall(tw.Connect, tw, Jw); if sw then
                    if dw then
                      Wn[#Wn + 1] = dw;
                    end;
                  end;
                end;
              end;
            end;kw = {"AreaEggSlotsClient", "PlacedEggRenders"}; for tw, sw in ipairs(kw) do
              tw = workspace:FindFirstChild(sw); if tw then
                Wn[#Wn + 1] = tw.ChildAdded:Connect(Jw);Wn[#Wn + 1] = tw.ChildRemoved:Connect(Jw);
              end;
            end;lw(10, Jw);lw(1, function ()
              if Rw.Distance then
                rw();
              end;
            end);task.spawn(pcall, cw);
          end; local function Jw()
            An = false;Gn += 1;fn += 1;bw(Wn); local cw, tw = Hn, xn; local sw = os.clock();Hn, xn = {}, nil;task.spawn(function ()
              local kw = next; for lw, lw in kw, cw, nil do
                lw.b:Destroy(); if os.clock()- sw > 0.002 then
                  lw = u[23];lw();sw = os.clock();
                end;
              end; if tw then
                tw:Destroy();
              end;
            end);
          end;Kw = Uw("ESP Eggs", Yw, Jw);H:Toggle("ESP Fixed Size", false, function (cw)
            if Nw ~= cw then
              Nw = cw;zw();
            end;
          end, nil, Kw);H:Toggle("ESP Own Base Eggs", true, function (cw)
            _w = cw;rw();
          end, "Also show the eggs placed in your own base", Kw);H:Toggle("ESP Other Base Eggs", false, function (cw)
            qn = cw;rw();
          end, "Also show the eggs placed in other players bases", Kw); local cw, tw, sw, kw, lw, dw = {"Any"}, {Any = 0}, {}, {}, next, u[34];Jw, Yw = dw.Assets; if Jw then
            dw = u[34];Yw = dw.Assets.Directory;
          else
            Yw = Jw;
          end; for Nw, _w in lw, Yw or {}, nil do
            dw = type(_w) == "table" and _w.Rarity;Nw = type(dw) == "table" and tonumber(dw.RarityNumber or dw.Rank); if Nw then
              if not (sw[Nw]) then
                sw[Nw] = tostring(dw.DisplayName or dw._id or Nw);kw[#kw + 1] = Nw;
              end;
            end;
          end;table.sort(kw);dw = "Any"; for Yw, Yw in ipairs(kw) do
            Jw = ("%d - %s"):format(Yw, sw[Yw]);cw[#cw + 1] = Jw;tw[Jw] = Yw;dw = if Yw == 5 then Jw else dw;
          end;H:Dropdown("ESP Min Rarity", cw, dw, function (Jw)
            Zw = tw[Jw] or 0;rw();
          end, false, "Show eggs of the chosen rarity and every rarity above it", Kw);H:Dropdown("ESP Show Info", {"Icon", "Name", "Rarity", "Mutation", "Value", "Weight", "Size", "Sell Price", "Distance", "Area", "State"}, {"Icon", "Name", "Value"}, function (Jw)
            Rw = Y(Jw) or {};rw();
          end, true, nil, Kw);H:Slider("Min ESP Value", 0, 0, 0, function (Jw)
            Ow = Gw(0, uw(Jw / 1000)) * 1000;rw();
          end, "log", nil, nil, Kw);Iw("ESP Egg Size", Kw, function (Jw)
            aw = Jw;zw();
          end);
        end; do
          local Jw, rw, cw, zw = {Sleeping = Ew, Waking = iw, Chasing = Fw}, {}, {}; local Fw = 0.75; local function Ew(Yw)
            local tw, sw = Yw:GetAttribute("GuardState"), Yw:GetAttribute("TargetPlayer"); if tw == "Waking" then
              return "Waking Up";
            end; if tw == "Chasing" then
              local Yw, Yw = u[1], tostring(u[1].UserId); if sw == Yw then
                return "Chasing You";
              end;Yw = tonumber(sw) and f:GetPlayerByUserId(tonumber(sw)); return Yw and "Chasing " .. Yw.DisplayName or "Chasing";
            end; return tw and tostring(tw) or "Awake";
          end; local function Yw(tw, sw)
            local kw = Jw[sw:GetAttribute("GuardState")] or Cw;tw.hl.FillColor, tw.hl.OutlineColor = kw.o, kw.o;ew(tw.sr, Ew(sw), kw);
          end; local function Cw(Ew)
            Ew.b.Size = z(ow(115, Fw), uw(Ww(Fw) * 1.6));
          end; local function Ww(Ew)
            local Jw = rw[Ew]; if not (Jw) then
              return;
            end;rw[Ew] = nil;bw(Jw.cs);Jw.hl:Destroy();Jw.b:Destroy();
          end; local function Ew(Jw, ow)
            if rw[ow] then
              return;
            end; local tw = ow:FindFirstChild("HumanoidRootPart");tw = tw and tw:IsA("BasePart") and tw or ow.PrimaryPart or ow:FindFirstChildWhichIsA("BasePart", true); if not (tw) then
              return;
            end;zw = C(zw); local sw, kw, Kw, lw = vw(ow, zw), pcall(ow.GetBoundingBox, ow); local dw, Zw, Ow = if kw then if typeof(Kw) == "CFrame" then
              Kw.Position.Y + lw.Y * 0.5- tw.Position.Y + 1
            else
              6
            else
              6, Mw(zw);kw = u[28];Zw.Adornee, Zw.StudsOffsetWorldSpace = tw, kw(0, dw, 0);Kw, lw = ww(Ow, Tw, 1, 0.45), ww(Ow, Tw, 2, 0.55);ew(Kw, tostring(Jw) .. " Guard", Vw); local Tw = {hl = sw, b = Zw, sr = lw, cs = {}};rw[ow] = Tw;Cw(Tw);Yw(Tw, ow); local function Vw()
                Yw(Tw, ow);
              end;Tw.cs[1], Tw.cs[2] = ow:GetAttributeChangedSignal("GuardState"):Connect(Vw), ow:GetAttributeChangedSignal("TargetPlayer"):Connect(Vw);Tw.cs[3] = ow.AncestryChanged:Connect(function ()
                local Tw = workspace; if not (ow:IsDescendantOf(Tw)) then
                  Ww(ow);
                end;
              end);
            end;Bw = Uw("ESP Guards", function ()
              local Tw = u[54]; local Vw = Tw("Areas", "GuardAreas"); if not (Vw) then
                return;
              end; local function Tw(Jw)
                local function ow(Mw)
                  if Mw then
                    if Mw.Name == "Guard" then
                      if Mw:IsA("Model") then
                        Ew(Jw.Name, Mw);
                      end;
                    end;
                  end;
                end;ow(Jw:FindFirstChild("Guard"));cw[#cw + 1] = Jw.ChildAdded:Connect(ow);
              end; for Ew, Ew in ipairs(Vw:GetChildren()) do
                Tw(Ew);
              end;cw[#cw + 1] = Vw.ChildAdded:Connect(Tw);
            end, function ()
              bw(cw); for Tw in next, rw, nil do
                Ww(Tw);
              end; if zw then
                zw:Destroy();zw = nil;
              end;
            end);Iw("ESP Guard Size", Bw, function (Ww)
              Fw = Ww; for Ww, Ww in next, rw, nil do
                Cw(Ww);
              end;
            end);
            end; do
              local Ww = G("TextService"); local Tw = nw(0, 138, 255, 205, 0.5, 125, 225, 255, 1, 210, 135, 255); local Bw, Cw, Fw, Ew = nw(0, 7, 73, 66, 1, 35, 17, 79), false, 0; local nw, Vw, Jw, ow, Mw, ww = {}, {}, {}, {}, 0.75, {Name = true, Tool = true }; local function ew(rw)
                rw = tostring(rw or ""); return rw:match("^%d+$") and "rbxassetid://" .. rw or rw;
              end; local function rw(cw)
                if not (cw) then
                  return "";
                end; local zw = ew(cw.TextureId); if zw ~= "" then
                  return zw;
                end; local Yw = {"Icon", "Image", "Thumbnail", "TextureId"}; for tw, sw in ipairs(Yw) do
                  tw = cw:GetAttribute(sw); if type(tw) == "string" then
                    if ew(tw) ~= "" then
                      return ew(tw);
                    end;
                  end;
                end; for Yw, Yw in ipairs(cw:GetDescendants()) do
                  zw = if Yw:IsA("Decal") then ew(Yw.Texture) else if Yw:IsA("Texture") then
                    ew(Yw.Texture)
                  else
                    if Yw:IsA("ImageLabel") then
                      ew(Yw.Image)
                    else
                      if Yw:IsA("ImageButton") then
                        ew(Yw.Image)
                      else
                        zw; if zw ~= "" then
                          return zw;
                        end;
                      end; return "";
                    end; local function ew(cw, zw)
                      local Yw = cw .. "@" .. zw; if ow[Yw] then
                        return ow[Yw];
                      end; local tw = T("GetTextBoundsParams", {Text = cw, Font = gw, Size = zw, Width = 1000}); local sw, kw = pcall(Ww.GetTextBoundsAsync, Ww, tw);tw:Destroy();ow[Yw] = sw and kw.X or (utf8.len(cw) or #cw) * zw * 0.56; return ow[Yw];
                    end; local function Ww(ow, cw, zw, Yw)
                      return Xw({Parent = ow, AnchorPoint = s(0, 0.5), FontFace = gw, ZIndex = cw, TextColor3 = zw, TextTransparency = Yw});
                    end; local function gw(ow, Xw)
                      local cw = T("ImageLabel", {Parent = ow, AnchorPoint = s(0, 0.5), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = Xw});T("UIAspectRatioConstraint", {Parent = cw}); return cw;
                    end; local function s(ow)
                      local Xw, cw, zw, Yw = Gw(1, uw(math.clamp(k() * 0.024, 26, 35) * Mw)), ww.Name == true or ww.Username == true, ww.Avatar == true, ww.Tool == true and ow.ti.Image ~= ""; local k, tw, sw, kw, Kw = zw and uw(Xw * 0.72) or 0, Yw and uw(Xw * 0.82) or 0, uw(Xw * 0.7), Gw(1, uw(Xw * 0.04)), ww.Username == true and ow.pl.Name or ow.pl.DisplayName;ow.n.Text, ow.s.Text = Kw, Kw; local lw, dw = cw and uw(math.clamp(ew(Kw, sw) + 4, sw, 230)) or 0, k > 0 and k + kw or 0;Kw = cw and dw + lw or k; local uw = Kw > 0 and Kw + kw or 0;kw = Gw(Yw and uw + tw or Kw, 1); local Gw, ew, Kw, Zw = 1 / kw, 1 / Xw, r(lw / kw, sw / Xw), r(tw / kw, tw / Xw);ow.b.Size, ow.a.Visible, ow.n.Visible, ow.s.Visible, ow.ti.Visible, ow.ts.Visible = z(kw, Xw), zw, cw, cw, Yw, Yw;ow.a.Position, ow.a.Size = r(0, 0.5), r(k / kw, k / Xw);ow.n.Position, ow.n.Size = r(dw / kw, 0.5), Kw;ow.s.Position, ow.s.Size = r(dw / kw + Gw, 0.5 + ew), Kw;ow.ti.Position, ow.ti.Size = r(uw / kw, 0.5), Zw;ow.ts.Position, ow.ts.Size = r(uw / kw + Gw, 0.5 + ew), Zw;
                    end; local function k(uw, Gw, ow, Xw)
                      local ew, cw = vw(Gw, Ew, X(0, 67, 148), X(72, 207, 255)), Xw or ow;Xw, Gw = {Parent = Ew, Adornee = cw, AlwaysOnTop = true, LightInfluence = 0, MaxDistance = mw, Size = z(1, 1)}, u[28];Xw.StudsOffsetWorldSpace = Gw(0, cw ~= ow and math.clamp(ow.Position.Y- cw.Position.Y + 3.1, 3.8, 6) or 3.1, 0);ow = T("BillboardGui", Xw);cw = T("Frame", {Parent = ow, Size = r(1, 1), BackgroundTransparency = 1});Xw = gw(cw, 2);Xw.ScaleType = Enum.ScaleType.Crop;T("UICorner", {Parent = Xw, CornerRadius = UDim.new(1, 0)}); local r, z = Ww(cw, 1, X(7, 19, 34), 0.05), Ww(cw, 2, Dw);pw(z, 0, 0.044, 1.4, Bw, Tw);Gw = gw(cw, 1);Gw.ImageColor3 = Sw;Gw.ImageTransparency = 0.35; local X = {pl = uw, hl = ew, b = ow, a = Xw, s = r, n = z, ts = Gw, ti = gw(cw, 2)};s(X); return X;
                    end; local function X(r)
                      if r.nh then
                        if r.nh.Parent then
                          r.nh.NameDisplayDistance = r.nd;
                        end;
                      end;r.nh = nil;r.nd = nil;
                    end; local function r(z, Ww)
                      local uw = Ww:FindFirstChildOfClass("Humanoid"); if not (uw) then
                        return;
                      end; if z.nh ~= uw then
                        X(z);z.nh, z.nd = uw, uw.NameDisplayDistance;
                      end;uw.NameDisplayDistance = 0;
                    end; local function z(Ww)
                      bw(Ww.cc); if Ww.t then
                        Ww.t.hl:Destroy();Ww.t.b:Destroy();Ww.t = nil;
                      end;X(Ww);Ww.ch = nil;
                    end; local function X(Ww)
                      Ww.v = Ww.v + 1;z(Ww);
                    end; local function z(Ww)
                      if Ww.t then
                        if not (Ww.ch) then
                          return;
                        end;
                      else
                        return;
                      end; local uw = rw(Ww.ch:FindFirstChildOfClass("Tool"));Ww.t.ti.Image, Ww.t.ts.Image = uw, uw;s(Ww.t);
                    end; local function Ww(uw, Gw, Dw)
                      X(uw); local Sw = uw.v; if Cw then
                        if not Dw then
                          return;
                        end;
                      else
                        return;
                      end;uw.ch = Dw;task.spawn(function ()
                        local mw = Dw:FindFirstChild("Head") or Dw:WaitForChild("Head", 5); if Cw then
                          if uw.v ~= Sw then
                            return;
                          elseif mw then
                            if mw:IsA("BasePart") then
                              local gw = workspace; if not (Dw:IsDescendantOf(gw)) then
                                return;
                              end;
                            else
                              return;
                            end;
                          else
                            return;
                          end;
                        else
                          return;
                        end;Ew = C(Ew); local C = Dw:FindFirstChild("HumanoidRootPart");uw.t = k(Gw, Dw, mw, C and C:IsA("BasePart") and C or nil);r(uw, Dw);C = uw.cc; local function k()
                          task.defer(function ()
                            if Cw then
                              if uw.v == Sw then
                                z(uw);
                              end;
                            end;
                          end);
                        end;C[#C + 1] = Dw.ChildAdded:Connect(function (gw)
                          if gw:IsA("Tool") then
                            k();
                          elseif gw:IsA("Humanoid") then
                            r(uw, Dw);
                          end;
                        end);C[#C + 1] = Dw.ChildRemoved:Connect(function (r)
                          if r:IsA("Tool") then
                            k();
                          end;
                        end);C[#C + 1] = Dw.AncestryChanged:Connect(function ()
                          if uw.v == Sw then
                            local r = workspace; if not (Dw:IsDescendantOf(r)) then
                              X(uw);
                            end;
                          end;
                        end);z(uw);C, mw = Gw.UserId, Jw[Gw.UserId]; if mw == nil then
                          local r, z = pcall(f.GetUserThumbnailAsync, f, C, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100);mw = r and z or "";Jw[C] = mw;
                        else
                        end; if Cw then
                          if uw.v == Sw then
                            if uw.t then
                              uw.t.a.Image = mw;
                            end;
                          end;
                        end;
                      end);
                    end; local function C(r)
                      local z = nw[r]; if not (z) then
                        return;
                      end;X(z);bw(z.pc);nw[r] = nil;
                    end; local function r(z)
                      local k = u[1]; if z == k then
                        return;
                      elseif nw[z] then
                        return;
                      end; local k = {v = 0, cc = {}, pc = {}};nw[z] = k;k.pc[1] = z.CharacterAdded:Connect(function (uw)
                        Ww(k, z, uw);
                      end);k.pc[2] = z.CharacterRemoving:Connect(function (uw)
                        if k.ch == uw then
                          X(k);
                        end;
                      end);Ww(k, z, z.Character);
                    end; local function X()
                      for z, z in next, nw, nil do
                        if z.t then
                          s(z.t);
                        end;
                      end;
                    end;iw = Uw("ESP Players", function ()
                      Cw = true;Fw += 1; local z = Fw;Ew = Pw(); for s, s in ipairs(f:GetPlayers()) do
                        r(s);
                      end;Vw[#Vw + 1] = f.PlayerAdded:Connect(r);Vw[#Vw + 1] = f.PlayerRemoving:Connect(C); local r = workspace.CurrentCamera; if r then
                        Vw[#Vw + 1] = r:GetPropertyChangedSignal("ViewportSize"):Connect(X);
                      end;task.spawn(function ()
                        while true do
                          local r = Fw; if not (z == r) then
                            break;
                          end;task.wait(1); if z == Fw then
                            for z, s in next, nw, nil do
                              local k, uw = z.Character, s.t and s.t.b;r = uw and uw.Parent and uw.Adornee and uw.Adornee:IsDescendantOf(workspace); if k then
                                uw = workspace; if k:IsDescendantOf(uw) then
                                  if s.ch ~= k then
                                    Ww(s, z, k);
                                  elseif r then
                                  else
                                    Ww(s, z, k);
                                  end;
                                end;
                              end;
                            end;
                          end;
                        end;
                      end);
                    end, function ()
                      Cw = false;Fw += 1;bw(Vw); for r in next, nw, nil do
                        C(r);
                      end; if Ew then
                        Ew:Destroy();Ew = nil;
                      end;
                    end);H:Dropdown("ESP Player Info", {"Name", "Username", "Avatar", "Tool"}, {"Name", "Tool"}, function (H)
                      ww = Y(H) or {};X();
                    end, true, nil, iw);Iw("ESP Player Size", iw, function (H)
                      Mw = H;X();
                    end);
                  end;
                end);

      D("40_esp#2", function ()
        local H = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold); local C, X, r; local function z()
          C = T("ScreenGui", {Parent = gethui and gethui() or G("CoreGui"), ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 49, Enabled = false });X, r = T("Frame", {Parent = C, BackgroundTransparency = 1, ClipsDescendants = true }), {};
        end;z(); local s = false;table.insert(u[20].cleanup, function ()
          s = true;C:Destroy();
        end); local k, Ww = setmetatable, {__mode = "k"}; local uw = k({}, Ww); local Gw; local Dw, Sw = 0, {"K", "M", "B", "T", "Qa", "Qi"}; local function mw(gw)
          local Tw = 0; while gw >= 1000 and Tw < #Sw do
            gw, Tw = gw / 1000, Tw + 1;
          end; return (gw >= 100 and tostring(math.floor(gw + 0.5)) or ("%.1f"):format(gw):gsub("%.0$", "")) .. (Sw[Tw] or "") .. "/s";
        end;k, Ww = setmetatable, {__mode = "k"}; local Sw = k({}, Ww); local function k(gw, Tw, nw, Bw)
          if nw > 4 then
            return;
          elseif Bw[gw] then
            return;
          end;Bw[gw] = true; if type(gw) == "function" then
            if islclosure then
              if not (islclosure(gw)) then
                return;
              end;
            end; local iw, Cw = pcall(debug.getupvalues, gw); for Fw, Ew in next, iw and Cw or {}, nil do
              Fw = k(Ew, Tw, nw + 1, Bw); if Fw then
                return Fw;
              end;
            end;
          elseif type(gw) == "table" then
            if rawget(gw, "Frame") == Tw then
              return gw;
            end; for iw, Cw in next, gw, nil do
              if type(Cw) == "table" or type(Cw) == "function" then
                iw = k(Cw, Tw, nw + 1, Bw); if iw then
                  return iw;
                end;
              end;
            end;
          end;
        end; local function gw()
          local Tw = u[1]; local nw = Tw.PlayerGui:FindFirstChild("BackpackGui");Tw = nw and (nw:FindFirstChild("Backpack")); if Tw then
            if getconnections then
              if debug then
                if not (debug.getupvalues) then
                  return;
                end;
              else
                return;
              end;
            else
              return;
            end;
          else
            return;
          end; local Bw, iw = {}, Tw:FindFirstChild("Main");iw = iw and (iw:FindFirstChild("Inventory"));iw = iw and (iw:FindFirstChild("ScrollingFrame")); local Cw, Fw = ipairs, {Tw:FindFirstChild("Hotbar"), iw}; for iw, Ew in Cw(Fw) do
            for Cw, Cw in ipairs(Ew and Ew:GetChildren() or {}) do
              if Cw:IsA("GuiButton") then
                iw = Sw[Cw]; if iw == nil or type(iw) == "number" and os.clock()- iw > 30 then
                  Tw, nw = pcall(getconnections, Cw.Activated); for Fw, Fw in ipairs(Tw and nw or {}) do
                    iw = Fw.Function and k(Fw.Function, Cw, 0, {}); if iw then
                      break;
                    end;
                  end;Sw[Cw] = iw or os.clock();
                else
                end; if type(iw) == "table" then
                  Bw[#Bw + 1] = iw;
                end;
              end;
            end;
          end; return Bw;
        end; local function k(Sw, Tw)
          local nw, Bw = pcall(Sw.GetAttribute, Sw, Tw); return nw and Bw or nil;
        end; local function Sw(Tw)
          local nw, Bw = ("%s|%s|%s|%s"):format(tostring(k(Tw, "Category")), tostring(k(Tw, "Scale")), tostring(k(Tw, "BaseMutation")), tostring(k(Tw, "Mutations"))), uw[Tw]; if Bw then
            if Bw[1] == nw then
              return Bw[2];
            end;
          end; local iw, Cw = {}, {}; local function Fw(Ew)
            Ew = type(Ew) == "string" and Ew:match("^%s*(.-)%s*$") or ""; if Ew ~= "" then
              if Ew ~= "Normal" then
                if Ew ~= "None" then
                  if not (Cw[Ew]) then
                    Cw[Ew] = true;iw[#iw + 1] = Ew;
                  end;
                end;
              end;
            end;
          end;Fw(k(Tw, "BaseMutation")); for Cw in tostring(k(Tw, "Mutations") or ""):gmatch("[^,]+") do
            Fw(Cw);
          end;Fw = k(Tw, "Scale"); if Fw then
          else
            local Cw, Ew, Ew = tonumber(k(Tw, "Weight")), u[22], tonumber(u[22]("Rec", "WeightKgForScale", k(Tw, "Category"), 1));Fw = Cw and Ew and Ew > 0 and (Cw / Ew) ^ 0.3333333333333333 or 1;
          end;Bw = w(k(Tw, "Category"), Fw, iw);uw[Tw] = {nw, Bw}; return Bw;
        end; local function uw()
          local Tw = T("TextLabel", {BackgroundTransparency = 1, FontFace = H, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "", ZIndex = 5});T("UIGradient", {Parent = Tw, Rotation = 90, Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(196, 255, 176)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(88, 255, 74)), ColorSequenceKeypoint.new(1, Color3.fromRGB(32, 176, 14))})}); local H = T("UIStroke", {Parent = Tw, Color = Color3.new(1, 1, 1), Thickness = 1.6, Transparency = 0.05, LineJoinMode = Enum.LineJoinMode.Round});T("UIGradient", {Parent = H, Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(10, 70, 0), Color3.fromRGB(2, 22, 0))}); return {l = Tw, k = H};
        end; local function H(Tw, nw)
          while Tw and Tw ~= nw do
            if Tw:IsA("GuiObject") then
              if not (Tw.Visible) then
                return false;
              end;
            end;Tw = Tw.Parent;
          end; return Tw == nw;
        end;Ww = u[61];L(Ww.RenderStepped, function ()
          if s then
            return;
          end; if C.Parent == nil or X.Parent ~= C then
            pcall(C.Destroy, C);z();
          end; local z = u[1]; local s = z:FindFirstChildOfClass("PlayerGui"); local Ww, Tw = s and (s:FindFirstChild("BackpackGui")), u[25]; if not (Tw.espInv and Ww and Ww:IsA("ScreenGui") and Ww.Enabled) then
            if C.Enabled then
              C.Enabled = false;
            end; return;
          end; if os.clock() > Dw then
            Dw = os.clock() + 2;Gw = gw() or Gw;
          end; if not (Gw) then
            return;
          end; local Dw, gw, nw, Bw, iw, Cw, Fw = C, C, C, C, Ww.IgnoreGuiInset, Ww.ScreenInsets, Ww.DisplayOrder + 1;Dw.Enabled = true;gw.IgnoreGuiInset = iw;nw.ScreenInsets = Cw;Bw.DisplayOrder = Fw;Cw = Ww:FindFirstChild("Backpack");Cw = Cw and (Cw:FindFirstChild("Main"));Cw = Cw and (Cw:FindFirstChild("Inventory"));Cw = Cw and (Cw:FindFirstChild("ScrollingFrame"));gw, Dw = Cw ~= nil and H(Cw, Ww), C.AbsolutePosition;X.Visible = gw; if gw then
            Fw, Tw, s, z = Cw.AbsolutePosition- Dw, Cw.AbsoluteSize, X, X;nw, Bw = UDim2.fromOffset(Fw.X, Fw.Y), UDim2.fromOffset(Tw.X, Tw.Y);s.Position = nw;z.Size = Bw;
          end;nw, z = {}, Gw; for Gw, Ew in next, z, nil do
            Bw, Fw = type(Ew) == "table" and rawget(Ew, "Frame"), type(Ew) == "table" and rawget(Ew, "Tool");Gw = typeof(Bw) == "Instance" and (typeof(Fw) == "Instance" and Fw.Parent ~= nil or type(Fw) == "table" and type(rawget(Fw, "GetAttribute")) == "function"); if Gw and (k(Fw, "ItemType") or "Asset"):sub(1, 5) == "Asset" and k(Fw, "Category") then
              iw = Cw ~= nil and Bw:IsDescendantOf(Cw);Tw = (if iw then gw else
                not iw) and H(Bw, Ww) and Sw(Fw) or 0; if Tw > 0 then
                  local H = r[Ew] or uw();r[Ew] = H;nw[Ew] = true; local z = iw and X or C; if H.l.Parent ~= z then
                    if not (pcall(function ()
                      H.l.Parent = z;
                    end)) then
                      r[Ew] = nil; continue;
                    end;
                  end; local C, X = Bw.AbsolutePosition- (iw and Cw.AbsolutePosition or Dw), Bw.AbsoluteSize;H.l.Position, H.l.Size = UDim2.fromOffset(C.X + X.X * 0.06, C.Y + X.Y * 0.05), UDim2.fromOffset(X.X * 0.88, X.Y * 0.23);H.k.Thickness = math.clamp(X.Y / 52, 1, 2.2);s = mw(Tw); if H.l.Text ~= s then
                    H.l.Text = s;
                  end;H.l.Visible = true;
                end;
              end;
            end;Bw = r; for H, C in next, Bw, nil do
              if not (nw[H]) then
                if C.l.Visible then
                  C.l.Visible = false;
                end;
              end;
            end;
          end);
        end);

      D("41_move#1", function ()
        local H, C = hw.Movement, false;R(H, "Speed Boost", "boostOn", false, function (X)
          xw("boost", X and Q, function ()
            local X = u[8]; local r, z = X(), u[15];X = z(); if u[4] then
              C = false; return;
            elseif r then
              if X then
                if X.Anchored then
                  C = false; return;
                elseif r.Sit then
                  C = false; return;
                elseif r.PlatformStand then
                  C = false; return;
                else
                  z = u[29]; if z() then
                    C = false; return;
                  end;
                end;
              else
                C = false; return;
              end;
            else
              C = false; return;
            end; local s, k = r.MoveDirection, X.AssemblyLinearVelocity.Y; if s.Magnitude > 0.1 then
              local Ww, uw, Gw, Gw, Gw = u[28], s.X, u[25], u[28];Gw, C = Ww(uw, 0, s.Z).Unit * u[25].boost + u[28](0, k, 0), true;X.AssemblyLinearVelocity = Gw;
            elseif C then
              r, z = u[28];z, C = r(0, k, 0), false;X.AssemblyLinearVelocity = z;
            end;
          end);
        end);_(H, "Boost Speed", "boost", 20, 1000, 350, "studs/s", 5); local C, X = false, 0;L(Q, function ()
          local r = u[8]; local z, s = r(), u[15]; local k, Ww = s(), z and z.Jump or false;r, s = Ww and k; if r then
            local uw = C; local Gw = not uw; if uw then
              local uw = u[25];s = uw.jump and os.clock() > X;
            else
              s = Gw;
            end;
          else
            s = r;
          end; if s then
            X = os.clock() + 0.25; local X, s = k.Anchored and not u[4]; if X then
              r = u[20];s = (r.hold or 0) == 0;
            else
              s = X;
            end;X = nil; if s then
              local r;r, X = u[20], os.clock() > (u[20].doffAt or 0) + 0.6;
            else
              X = s;
            end; if X then
              s = u[20];s.doffAt = os.clock();task.spawn(u[9], "RF/Treadmill/AskDoff");
            else
              local X = u[25]; if X.jump then
                if not (k.Anchored) then
                  z:ChangeState(Enum.HumanoidStateType.Jumping);
                end;
              end;
            end;
          end;C = Ww;
        end);R(H, "Infinite Jump", "jump", false);H = u[25];H.god = false; local C, X = pcall(require, h.Shared.Modules.Ragdoll); local r = {};r[Enum.HumanoidStateType.Physics] = true;r[Enum.HumanoidStateType.Ragdoll] = true;r[Enum.HumanoidStateType.FallingDown] = true; local function z()
          local s = u[1]; local k, Ww = s.Character, u[8]; local uw, Gw = Ww(), u[15];s = Gw(); if k then
            if uw then
              if s then
                Ww = u[20]; if Ww.agBusy then
                  return;
                end;
              else
                return;
              end;
            else
              return;
            end;
          else
            return;
          end;Gw, Ww = s.AssemblyLinearVelocity, u[28]; local Dw, Sw = Ww(Gw.X, 0, Gw.Z), u[44];Ww = Sw() + 5;Dw = if Dw.Magnitude > Ww then Dw.Unit * Ww else Dw;Sw = u[28];s.AssemblyLinearVelocity = Sw(Dw.X, math.min(Gw.Y, 0), Dw.Z); if C then
            pcall(X.ClearClientRagdoll);pcall(X.Unragdoll, k);
          end; for s, s in ipairs(k:GetDescendants()) do
            if s:IsA("BallSocketConstraint") then
              s:Destroy();
            elseif s:IsA("NoCollisionConstraint") then
              s:Destroy();
            elseif s:IsA("HingeConstraint") then
              s:Destroy();
            elseif s:IsA("Motor6D") then
              if not (s.Enabled) then
                s.Enabled = true;
              end;
            elseif s:IsA("AnimationConstraint") then
              if not (s.Enabled) then
                s.Enabled = true;
              end;
            end;
          end; if r[uw:GetState()] then
            uw:ChangeState(Enum.HumanoidStateType.Running);
          end; if not u[4] then
            uw.PlatformStand = false;
          end;workspace.CurrentCamera.CameraSubject = uw;
        end; local function r()
          local s = u[20]; if s.rag then
            return;
          end;task.spawn(function ()
            for s = 1, 15, 1 do
              pcall(z);task.wait(0.033);
            end;
          end);
        end;H = u[20];H.burst = r; local H, z = hw.Character, u[20];z.prot = H;R(H, "Invisibility", "invis", false, function (z)
          local s = u[20]; if s.invPin then
            local s = u[20];s.invPin(z);
          end;
        end, "Makes you invisible to other players");R(H, "Anti Ragdoll", "antiRag", true, function (z)
          local s; if z then
            local k = u[1];s = (k:GetAttributeChangedSignal("RagdollEndTime"));
          else
            s = z;
          end;xw("ragAttr", s, function ()
            local s = u[29]; if s() then
              r();
            end;
          end);xw("ragRemote", z and C and X.ClientRagdollRemote and X.ClientRagdollRemote.OnClientEvent, r);
        end); local C = {}; local function X(r)
          local z = u[1]; if r:GetAttribute("Owner") == z.Name then
            return;
          end; local z, s = ipairs, {r, table.unpack(r:GetDescendants())}; for r, r in z(s) do
            if r:IsA("BasePart") then
              if r.CanTouch then
                C[r] = true;r.CanTouch = false;
              end;
            end;
          end;
        end; local r = G("CollectionService");R(H, "Anti Trap", "traps", true, function (z)
          xw("trap", z and r:GetInstanceAddedSignal("PlacedTrap"), function (s)
            task.defer(pcall, X, s);
          end); if z then
            for z, z in ipairs(r:GetTagged("PlacedTrap")) do
              pcall(X, z);
            end;
          else
            local X = C; for r in next, X, nil do
              if r.Parent then
                r.CanTouch = true;
              end;
            end;C = {};
          end;
        end, "Traps from other players cannot catch you"); local C, X, r, z = {}, {ClaimLostPart = true, CatchPrompt = true }, {}, false; local function s(k)
          if not (k:IsA("ProximityPrompt")) then
            return;
          end; if k.Name == "CatchPrompt" then
            local Ww, uw = ipairs, getconnections and getconnections(k.PromptButtonHoldEnded) or {}; for Gw, Gw in Ww(uw) do
              if not (r[Gw]) then
                r[Gw] = true;pcall(Gw.Disable, Gw);
              end;
            end;
          elseif k.HoldDuration > 0 then
            if not (X[k.Name]) then
              local X = C;X[k] = X[k] or k.HoldDuration;k.HoldDuration = 0;
            end;
          end;
        end; local function X(k)
          if k.Name ~= "CatchPrompt" then
            return;
          elseif z then
            return;
          end;s(k);z = true;task.spawn(function ()
            local Ww = u[9]; local uw, Gw = Ww("RF/ShootingStar/AskState"); if uw and type(Gw) == "table" and Gw.Id then
              local uw, Dw = os.clock(), true; while true do
                local Sw, mw = os.clock()- uw, tonumber; if not (Sw < (mw(Gw.HoldSeconds) or 1.6) + 0.3) then
                  break;
                end;Ww = u[15];Sw, mw = Ww(), k.Parent; local Ww = Sw and mw and mw:IsA("BasePart"); if if Ww then
                  (Sw.Position- mw.Position).Magnitude > k.MaxActivationDistance + 2
                else
                  not Ww then
                    Dw = false; break;
                  end;task.wait(0.1);
                end; if Dw then
                  n("RE/ShootingStar/Catch", Gw.Id);
                else
                  n("RE/ShootingStar/Hold", Gw.Id, false);
                end;
                end;z = false;
                end);
                end;R(H, "Instant Prompts", "prompts", true, function (z)
                  local k = G("ProximityPromptService");xw("prompt", z and k.PromptShown, s);xw("starTap", z and k.PromptButtonHoldBegan, X); if not (z) then
                    k = C; for X, z in next, k, nil do
                      if X.Parent then
                        X.HoldDuration = z;
                      end;
                    end; local X = r; for z in next, X, nil do
                      pcall(z.Enable, z);
                    end;C, r = {}, {};
                  end;
                end); local C = {idle = {}}; local function X()
                  C.act = {}; local r, r, z = u[1], pcall(getconnections, u[1].Idled); for s, s in ipairs(r and z or {}) do
                    local k, Ww = pcall(debug.getupvalues, s.Function); for s, s in next, k and Ww or {}, nil do
                      if typeof(s) == "Instance" then
                        if s.ClassName == "TeleportService" then
                          return;
                        end;
                      end;
                    end;
                  end;r, z = pcall(getgc, false); for s, k in ipairs(r and z or {}) do
                    if s % 120 == 0 then
                      task.wait();
                    end; if type(k) == "function" then
                      if islclosure(k) then
                        local r, z = pcall(debug.info, k, "s"); if r then
                          if type(z) == "string" then
                            if z:find("AntiAFK", 1, true) then
                              local r, r = pcall(debug.info, k, "n"); if r == "markActive" or r == "reportActiveFromInput" then
                                C.act[#C.act + 1] = k;
                              end;
                            end;
                          end;
                        end;
                      end;
                    end;
                  end;
                end; local function r(z)
                  if z then
                    local z, s, k = ipairs, getconnections; if s then
                      local Ww;Ww, k = u[1], getconnections(u[1].Idled);
                    else
                      k = s;
                    end; for s, s in z(k or {}) do
                      if pcall(s.Disable, s) then
                        C.idle[#C.idle + 1] = s;
                      end;
                    end; return;
                  end; for z, z in ipairs(C.idle) do
                    pcall(z.Enable, z);
                  end;C.idle = {};C.act = nil;
                end;R(hw.Utility, "Anti AFK", "afk", true, r);table.insert(u[20].cleanup, function ()
                  r(false);
                end); local z = Hw({name = "Afk", gap = 120, at = os.clock() + 60});z.on = function ()
                  local s = u[25]; return s.afk;
                end;z.fn = function ()
                  r(true); if not (C.act) then
                    X();
                  end; for X, X in ipairs(C.act) do
                    pcall(X);
                  end;
                end;H = u[1];L(H.CharacterAdded, function ()
                  local H = u[25]; if H.afk then
                    task.delay(1, r, true);
                  end;
                end);
                end);

      D("41_move#2", function ()
        local H = u[20]; local C, C = H.prot; local X, r = false; local z = u[20];z.invPin = function (z)
          xw("invisPin", z and Q, C);
        end; local function z()
          local s = u[1]; local k = s.Character; return k ~= nil and k:GetAttribute("InvisApplied") == true;
        end; local s, k = u[20], u[20];s.invisible = z;k.keepVis = 0; local function k(Ww)
          local uw = u[8]; local Gw = uw(); if Gw then
            pcall(Gw.UnequipTools, Gw);
          end; for uw, uw in ipairs(Ww:GetChildren()) do
            if uw:IsA("Tool") then
              if I() then
                uw.Parent = I();
              end;
            end;
          end; for Ww = 1, 3, 1 do
            Gw = u[23];Gw();
          end;
        end; local function Ww()
          local uw = u[1]; local Gw, Dw = uw.Character, u[8]; local Sw = Dw(); if not (Gw and Sw) then
            return;
          end;Dw, uw = u[20], u[20];Dw.invisBusy, uw.respawnAt = true, os.clock();Qw();k(Gw);uw = u[9];uw("RF/Treadmill/AskDoff");pcall(function ()
            Sw:SetStateEnabled(Enum.HumanoidStateType.Dead, true);Sw.BreakJointsOnDeath = true;Sw.RequiresNeck = true;Sw.Health = 0;Sw:ChangeState(Enum.HumanoidStateType.Dead);Gw:BreakJoints();
          end);Dw = os.clock() + 60; while true do
            uw = u[1]; if not (uw.Character == Gw and os.clock() < Dw) then
              break;
            end;n("RE/RigSync/AskRigWipe", Gw); local k = os.clock() + 8; while true do
              local uw = u[1]; if not (uw.Character == Gw and os.clock() < k) then
                break;
              end;task.wait(0.2);
            end;
          end;Dw = u[20];Dw.invisBusy = X;
        end;s = u[20];s.respawn = Ww; local k = false; local function uw()
          if k then
            return;
          end;k = true; local k, Gw = ipairs, {"RE/GearSatchel/Lost", "RE/GearSatchel/Gained", "RE/RigSync/ProbeSatchel", "RE/RigSync/SeedSatchel", "RE/RigSync/CorrectionBegan", "RE/RigSync/Refresh", "RE/ToolTrigger/Trigger", "RE/BatSwing/Trigger"}; for Dw, Sw in k(Gw) do
            Dw = u[39]; local Gw = Dw:FindFirstChild(Sw); if Gw then
              L(Gw.OnClientEvent, function ()
              end);
            end;
          end;k = I(); if k then
            L(k.ChildAdded, function ()
            end);L(k.ChildRemoved, function ()
            end);
          end;
        end; local function k(Gw)
          local Dw = u[20];Dw.invisBusy = true; local Sw, mw = Gw:WaitForChild("Humanoid", 10), Gw:WaitForChild("HumanoidRootPart", 10);Gw:WaitForChild("Head", 10); if Sw then
            if not (mw) then
              Dw = u[20];X = false;Dw.invisBusy = false; return;
            end;
          else
            local gw = u[20];X = false;gw.invisBusy = false; return;
          end;task.wait(0.05);pcall(Sw.UnequipTools, Sw);pcall(Sw.UnequipTools, Sw); for gw = 1, 2, 1 do
            pcall(replicatesignal, Sw.ServerBreakJoints);
          end; local gw, Tw = Sw.HipHeight, mw.CFrame;mw.Anchored = true;Sw.HipHeight = 999; for nw, nw in ipairs(Gw:GetDescendants()) do
            if nw:IsA("Accessory") then
              nw.Parent = nil;
            elseif nw:IsA("BasePart") then
              if nw ~= mw then
                if not (nw:FindFirstAncestorOfClass("Accessory")) then
                  nw.Parent = nil;
                end;
              end;
            end;
          end;task.wait(0.12);Sw, Dw = Instance.new("Part"), u[28];Sw.Name, Sw.Size = "RightHand", Dw(0.2, 0.2, 0.2);Sw.Transparency = 1;Sw.CanCollide = false;Sw.CanTouch = false;Sw.CanQuery = false;Sw.Massless = true;Sw.Parent = Gw; local Dw, nw = Instance.new("Motor6D"), u[27];Dw.Name, Dw.C0 = "RightWrist", nw(1.2, 0, 0);Dw.Part0 = mw;Dw.Part1 = Sw;Dw.Parent = mw;mw.CanCollide = false;task.delay(0.2, function ()
            if mw.Parent then
              mw.CanCollide = true;
            end;
          end); for Sw, Sw in ipairs(Gw:GetChildren()) do
            if Sw:IsA("Humanoid") then
              Sw.AutomaticScalingEnabled = false;Sw.HipHeight = gw;
            end;
          end;Gw:SetAttribute("InvisHip", gw); if mw.Position.Y > Tw.Y + 5 then
            mw.CFrame = Tw;
          end;Dw = u[33];mw.AssemblyLinearVelocity = Dw;mw.Anchored = false;Gw:SetAttribute("InvisApplied", true);gw = u[20];gw.invisSettle = os.clock() + 1;nw = u[20];X = false;nw.invisBusy = false;task.delay(1, uw);
        end; local function uw()
          local Gw, Dw = u[4]; if Gw then
            Dw = Gw;
          else
            local Sw = u[20]; local mw = Sw.queue; if mw then
              Sw = u[20];Dw = Sw.queue[1];
            else
              Dw = mw;
            end;
          end; local Sw, mw = Dw ~= nil; if Sw then
            Gw = u[20];mw = Gw.needVis ~= nil;
          else
            mw = Sw;
          end;Sw = nil; if mw then
            Gw = u[20];Sw = Gw.needVis(Dw, Dw.plan);
          else
            Sw = mw;
          end; return Sw;
        end; local function Gw()
          local Dw = u[25]; local Sw, mw = Dw.invis; if Sw then
            Dw = nil;Dw, mw = u[20], os.clock() >= u[20].keepVis;
          else
            mw = Sw;
          end;Sw = nil; if mw then
            Dw = nil;Dw, Sw = u[20], os.clock()- (u[20].flipAt or - 99) > 20;
          else
            Sw = mw;
          end;Dw = nil; if Sw then
            mw = u[20]; local gw, Tw = mw.lock; if gw then
              local mw = u[20];Tw = mw.lock();
            else
              Tw = gw;
            end;Dw = not Tw;
          else
            Dw = Sw;
          end; return Dw and not uw();
        end;s = u[20];s.invisWant = Gw; local s = u[20];s.needBody = function ()
          local s, Dw = u[20];Dw, s.keepVis = u[20], math.max(u[20].keepVis, os.clock() + (z() and 25 or 5)); return not z();
        end; local s, Dw = {}, u[20];Dw.body = function (Dw)
          if z() == Dw then
            return true;
          end; local Sw = os.clock(); while s[1] and Sw- s[1] > 60 do
            table.remove(s, 1);
          end; local mw; if Dw then
            local gw = u[25];mw = not gw.invis;
          else
            mw = Dw;
          end; if mw then
            return false;
          else
            local gw = u[21]; if gw() then
              return false;
            elseif #s >= 6 then
              return false;
            end;
          end;mw = nil;mw, s[#s + 1] = u[20], Sw;r = Dw;mw.flipAt = Sw;Sw = u[11];Sw(Dw and "Turning invisible" or "Turning visible");Ww();Sw = os.clock() + 15; while true do
            local s, Ww = u[56] and os.clock() < Sw; if s then
              mw = u[20]; local Sw = mw.invisBusy or X; if Sw then
                Ww = Sw;
              else
                local Sw;Sw, Ww = u[20], os.clock() < (u[20].invisSettle or 0);
              end;
            else
              Ww = s;
            end; if not Ww then
              break;
            end;task.wait(0.1);
          end; return z() == Dw;
        end;H = u[1];L(H.CharacterAdded, function (H)
          local s, Ww = u[20];Ww, s.invisSettle = u[20], math.max(u[20].invisSettle or 0, os.clock() + 1);s = r;r = nil;s = if s == nil then (Gw()) else s; if s then
            Ww = u[20];X = true;Ww.invisBusy = true;task.defer(function ()
              if not (pcall(k, H)) then
                local H = u[20];X = false;H.invisBusy = false;
              end;
            end);
          end;
        end);C = function ()
          local H = u[1]; local C = H.Character; if C then
            if not (C:GetAttribute("InvisApplied")) then
              return;
            end;
          else
            return;
          end; local r, s = C:FindFirstChild("RightHand"), C:FindFirstChildOfClass("Tool");C = s and (s:FindFirstChild("Handle")); if r and C then
            for k, k in ipairs(r:GetChildren()) do
              if k:IsA("JointInstance") then
                if k.Name == "RightGrip" then
                  k.Enabled = false;
                end;
              end;
            end;C.CFrame = r.CFrame;H = u[33];C.AssemblyLinearVelocity = H;
          end;r = u[8];H, s = r(), u[15];r = s(); if H then
            if r then
              if u[4] then
                if H then
                  H.AutoRotate = true;
                end;
              elseif r.Anchored then
                if H then
                  H.AutoRotate = true;
                end;
              elseif H.MoveDirection.Magnitude > 0.1 then
                H.AutoRotate = false;r.CFrame = CFrame.lookAt(r.Position, r.Position + H.MoveDirection);
              elseif H then
                H.AutoRotate = true;
              end;
            elseif H then
              H.AutoRotate = true;
            end;
          elseif H then
            H.AutoRotate = true;
          end;
        end; local H = Hw({name = "Invis", gap = 1});H.on = function ()
          local C = u[25]; return C.invis or z();
        end;H.fn = function ()
          local H, C = u[4]; if H then
            C = H;
          else
            local r = u[20];C = r.invisBusy;
          end; local r, s = C or X or carrying(); if r then
            s = r;
          else
            H = u[20];C = H.lock; if C then
              local X = u[20];s = X.lock();
            else
              s = C;
            end;
          end; if s then
            return;
          else
            C, H = u[20], os.clock()- (u[20].mvEnd or 0); if H < 1 then
              return;
            else
              local C, X = u[20], u[20]; if (C.queueAt or 0) < (X.mvEnd or 0) + 0.2 then
                return;
              end;
            end;
          end; if z() then
            H = u[25]; if H.invis then
              s = u[20]; if os.clock() < s.keepVis then
                r = u[20];r.body(false);
              elseif uw() then
                local H = u[20];H.body(false);
              end;
            else
              local H = u[20];H.body(false);
            end;
          elseif Gw() then
            local H = u[20];H.body(true);
          end;
        end;
      end);

      D("42_combat#1", function ()
        local H, C, X, r, z, s = hw.Combat, u[25], u[25], u[25], u[25], u[25];C.skipFr = true;X.hitLead = - 275;r.hitSweep = 60;z.hitMax = 750;s.chase = 400; local k, Ww, uw = 0, 0, 0; local function Gw(Dw, Sw)
          local mw = u[1]; if Dw == mw then
            return;
          elseif Dw.Parent ~= f then
            return;
          end;mw = Dw.Character; local gw, Tw = mw and (mw:FindFirstChildOfClass("Humanoid")), mw and (mw:FindFirstChild("HumanoidRootPart")); if gw then
            if Tw then
              if gw.Health <= 0 then
                return;
              elseif mw:GetAttribute("IsTrapped") then
                return;
              elseif Dw:GetAttribute("InBossArena") then
                return;
              else
                local mw = u[16]; if mw(Tw.Position) then
                  return;
                end;
              end;
            else
              return;
            end;
          else
            return;
          end; if not (Sw) then
            if (tonumber(Dw:GetAttribute("RagdollEndTime")) or 0) > i() then
              return;
            end;
          end; return Tw;
        end; local function Dw(Sw)
          if Sw then
          else
            local mw = u[20]; local gw, gw = mw.bat();Sw = gw;
          end; return (17 + (Sw or 0)) * (workspace:GetAttribute("DragonEggEventActive") and 2.5 or 1)- 1;
        end; local function Sw(mw, gw)
          if workspace:GetAttribute("PvPDisabled") then
            return;
          end; local Tw = u[20]; local nw, Bw = Tw.bat();Tw = u[15]; local iw, Cw = Tw(), Dw(Bw); if nw then
            if iw then
              Bw = u[20]; if not (Bw.needBody()) then
                return;
              end;
            else
              return;
            end;
          else
            return;
          end;Bw = u[8]; local Fw, Ew = Bw(), u[1]; if nw.Parent ~= Ew.Character then
            if Fw then
              pcall(Fw.EquipTool, Fw, nw);
            end;
          end;Tw = u[1]; if nw.Parent ~= Tw.Character then
            return;
          end;Ew = u[20]; if Ew.scrambler(nw) then
            if os.clock()- uw > 0.3 then
              uw = os.clock();pcall(nw.Activate, nw);
            end; return;
          end;Tw = u[20]; if Tw.raygun(nw) then
            Ew = u[20]; if Ew.wReady(nw) then
              if (gw.Position- iw.Position).Magnitude < 19 then
                if os.clock()- uw > 0.3 then
                  uw = os.clock();pcall(nw.Activate, nw);
                end;
              end;
            end; return;
          end;Ew = u[32];Bw, Fw = Ew(), iw.Position- iw.AssemblyLinearVelocity * 0.18; if (gw.Position + gw.AssemblyLinearVelocity * Bw- Fw).Magnitude > Cw then
            if (gw.Position- Fw).Magnitude > Cw then
              return;
            end;
          end; if i() < (tonumber(nw:GetAttribute("CooldownEndTime")) or 0)- Bw * 0.5 then
            return;
          end; if os.clock()- Ww < math.max(0.12, Bw * 1.5) then
            return;
          end;Ww = os.clock();k += 1;gw = u[1];n("RE/BatSwing/Trigger", mw, ("%d:%d:%d"):format(gw.UserId, k, math.floor(i() * 1000)));pcall(nw.Activate, nw);
        end; local k = u[20];k.chase = function (k, Ww)
          local uw, mw = Gw(k, Ww), u[15]; local gw, Tw = mw(), u[8];Ww = Tw(); if uw then
            if gw then
              if not Ww then
                return false;
              end;
            else
              return false;
            end;
          else
            return false;
          end;Ww.PlatformStand = true;mw, Ww, Tw = u[32], u[28], uw.Position + uw.AssemblyLinearVelocity * (u[32]() + 0.2) + u[28](0, 1.5, 0); local Ww, mw = uw.AssemblyLinearVelocity + (Tw- gw.Position) / 0.12, u[25]; if Ww.Magnitude > mw.chase * 1.8 then
            Tw = nil;Tw, Ww = u[25], Ww.Unit * u[25].chase * 1.8;
          else
          end;Tw = nil;Tw, gw.CFrame = u[28], CFrame.lookAt(gw.Position, u[28](uw.Position.X, gw.Position.Y, uw.Position.Z));mw = u[33];gw.AssemblyLinearVelocity = Ww;gw.AssemblyAngularVelocity = mw;Sw(k, uw); return true;
        end;X, z = setmetatable, {__mode = "k"}; local k, Ww = X({}, z), u[20];Ww.huntStep = function (z, Ww, uw)
          local mw = u[15]; local gw, Tw = mw(), u[8];mw = Tw(); if gw then
            if not mw then
              return;
            end;
          else
            return;
          end;mw.PlatformStand = true;Tw = k[z] or {};k[z] = Tw; local k, k = u[28], Ww.AssemblyLinearVelocity * u[28](1, 0, 1);Tw.s = Tw.s and Tw.s:Lerp(k, 0.25) or k; if Tw.s.Magnitude > 1 then
            Tw.hd = (Tw.hd and Tw.hd:Lerp(Tw.s.Unit, 0.25) or Tw.s.Unit).Unit;
          end; local nw, Bw, Bw, iw, Cw = Tw.s.Magnitude, u[28], (gw.Position- Ww.Position) * u[28](1, 0, 1), Tw.hd; if iw then
            Cw = iw;
          else
            mw = Bw.Magnitude > 0.1 and Bw.Unit; if mw then
              Cw = mw;
            else
              k = u[28];Cw = (k(0, 0, 1));
            end;
          end;k, iw = u[32], u[25]; local Fw, Ew, Vw = Ww.Position + Tw.s * (k() + 0.38 + iw.hitLead / 1000), nw > 1 and Tw.s.Unit * 3.6; if Ew then
            Vw = Ew;
          else
            k = u[33];Vw = k;
          end;k, iw = Fw + Vw, u[28];mw = iw(- Cw.Z, 0, Cw.X);mw = if mw:Dot(gw.Position- k) < 0 then - mw else mw;Vw = os.clock() * 2 * 3.141592653589793; local Fw, Fw, Fw, Jw = u[25], u[28], k + Cw * (math.sin(Vw / 1.1) * 0.5 + 0.5) * math.max(5, math.min(Dw() * 0.7, 6 + nw * 0.07)) * u[25].hitSweep / 100 + mw * (nw < 35 and 3 or 1.5) + u[28](0, math.sin(Vw / 0.8) * 2.5, 0), u[29];Vw, iw = Jw() and 1500 or Bw.Magnitude > 60 and 1000; if Vw then
            iw = Vw;
          else
            Cw, Ew, mw = nil;Cw, Ew, mw, iw = u[25], u[25], u[25], math.min(u[25].chase + nw, math.max(u[25].chase, u[25].hitMax));
          end;Ew = Tw.s + (Fw- gw.Position) / math.max(0.12, uw);Ew = if Ew.Magnitude > iw then Ew.Unit * iw else Ew;Cw, Bw = u[28], (Ww.Position- gw.Position) * u[28](1, 0, 1); if Bw.Magnitude > 0.05 then
            gw.CFrame = CFrame.lookAt(gw.Position, gw.Position + Bw.Unit);
          end;Bw, mw = u[28];mw, gw.AssemblyLinearVelocity = u[33], Ew + Bw(0, workspace.Gravity * uw * 0.5, 0);gw.AssemblyAngularVelocity = mw;Sw(z, Ww);
        end;r, X = setmetatable, {__mode = "k"}; local z = r({}, X); local function k(Ww)
          task.spawn(function ()
            local uw, uw, uw, mw = u[1], u[1], pcall(u[1].IsFriendsWith, u[1], Ww.UserId);z[Ww] = uw and mw;
          end);
        end;xw("friends", f.PlayerAdded, k); for Ww, Ww in ipairs(f:GetPlayers()) do
          k(Ww);
        end; local function Ww(uw)
          local mw = u[25]; return not (mw.skipFr and z[uw]);
        end; local function z(uw, mw)
          local gw = u[15]; local Tw, nw = gw(), uw or 1 / 0; if not (Tw) then
            return;
          end;uw, gw = nil; for Bw, iw in ipairs(f:GetPlayers()) do
            Bw = (if mw then mw[iw] else not mw) and Ww(iw) and Gw(iw); if Bw then
              if (Bw.Position- Tw.Position).Magnitude < nw then
                local Ww = (Bw.Position- Tw.Position).Magnitude;nw, uw, gw = Ww, iw, Bw;
              else
              end;
            else
            end;
          end; return uw, gw;
        end; local Ww = 0; local uw = Hw({name = "Combat", mover = true, gap = 0.5, pri = 7, soft = true }); local Gw, mw, gw = d("hitSt", H:Text("Hit Status", "Idle")), {}; local function Tw(nw, Bw)
          if nw.Value then
            local iw = u[25]; if iw.invis then
              l("hg" .. Bw, function ()
                nw:Set(false);
              end);v(Bw, "Turn off Invisibility first, both cannot be on at the same time"); return true;
            end;
          end;
        end; local function nw(Bw)
          for iw, iw in ipairs(mw) do
            if iw ~= Bw then
              if iw.Value then
                iw:Set(false);
              end;
            end;
          end;
        end; local Bw = {"Nearest player", "Egg holders", "Chosen player"}; local function iw()
          local Cw, Fw = u[25], u[25];Cw.combat = false;Fw.hitWho = nil;Cw = ipairs; for Fw, Ew in Cw(mw) do
            if Ew.Value then
              if Fw <= 3 then
                local Ew, Vw = u[25], u[25];Ew.combat, Vw.hitWho = true, Bw[Fw];
              end;
            end;
          end;Cw = u[25]; if not (Cw.combat) then
            yw(uw);
          end;O();
        end;s = {"Auto Hit Nearest Player", "Auto Hit Egg Holders", "Auto Hit Specific Player"}; for O, Bw in ipairs(s) do
          local Cw;Cw = H:Toggle(Bw, false, function (Fw)
            if Tw(Cw, Bw) then
              return;
            end; if Fw then
              nw(Cw);
            end;iw();
          end);mw[O] = Cw;
        end; local function O()
          local Bw, iw, Cw = {}, ipairs, table.pack(f:GetPlayers()); for Fw, Ew in iw(vm_unpack(Cw)) do
            Fw = u[1]; if Ew ~= Fw then
              Bw[#Bw + 1] = Ew.Name;
            end;
          end;table.sort(Bw); return #Bw > 0 and Bw or {"No Players"};
        end;H:Dropdown("Hit Player", O, nil, function (Bw)
          gw = Bw;
        end, false, nil, mw[3]); local Bw;Bw = H:Toggle("Hit Aura", false, function (iw)
          if Tw(Bw, "Hit Aura") then
            return;
          end; if iw then
            nw(Bw);
          end; local Tw = u[25];Tw.aura = iw;xw("aura", iw and Q, function ()
            if os.clock()- Ww < 0.05 then
              return;
            elseif u[4] then
              if u[4].name == "Steal" then
                return;
              elseif u[4].name == "Bloom" then
                return;
              end;
            end;Ww = os.clock(); local Ww, Tw = z(Dw() + 6); if Ww then
              Sw(Ww, Tw);
            end;
          end);
        end);mw[4] = Bw;O = u[20];s, C, k = u[20], N(O.ownedWeapons, u[20].weaponIcon); local function s(O)
          local Ww = u[25];Ww.weap = nil;Ww = ipairs; for Dw, Sw in Ww(O) do
            if Dw <= 2 then
              local O, Ww = u[25], u[25];O.weap = Ww.weap or {};Ww, O = u[25];O, Ww.weap[u[20].weaponId[Sw] or Sw] = u[20], true;
            end;
          end;
        end;X = H:Dropdown("Swap Weapons", C, {}, s, true, "Pick up to 2 weapons you own to switch between while hitting (empty = best bat only)");k(X);r = u[25];r.swapT = 0.35;H:Slider("Weapon 1 Hold", 0.2, 1.5, 0.3, function (r)
          local s = u[25];s.swapT = r;
        end, "s", 0.01, nil, X);H:Slider("Weapon 2 Hold", 0.2, 1.5, 0.4, function (r)
          local s = u[25];s.swapT2 = r;
        end, "s", 0.01, nil, X);C = H:Label("Chase Settings", "Chase Settings");_(H, "Hit Tween Speed", "chase", 100, 1000, 400, "studs/s", 10, nil, nil, C);_(H, "Hit Max Speed", "hitMax", 100, 1000, 750, "studs/s", 10, nil, nil, C);_(H, "Hit Lead", "hitLead", - 400, 100, - 275, nil, 1, nil, "Stand further ahead of the target (+) or closer to them (-)", C);_(H, "Hit Sweep", "hitSweep", 0, 250, 60, "%", 1, nil, "How far you move back and forth in front of the target", C);H:Button("Add/Remove Hits On Quick Bar 2", "Add", function ()
          local H, C = K:State("Quick Pinned Features", {}), K:State("Quick Pin Groups", {}); local X, r, s, k, O, Ww = table.clone(type(H.Value) == "table" and H.Value or {}), table.clone(type(C.Value) == "table" and C.Value or {}), {}, ipairs, {mw[1], mw[2], Bw}, true; for Dw, Dw in k(O) do
            s[#s + 1] = Dw.Path;Ww = if table.find(X, Dw.Path) then if tonumber(r[Dw.Path]) == 2 then
              Ww
            else
              false
            else
              false;
            end; for O, O in ipairs(s) do
              k = table.find(X, O); if Ww then
                if k then
                  table.remove(X, k);
                end;r[O] = nil;
              else
                if not k then
                  X[#X + 1] = O;
                end;r[O] = 2;
              end;
            end;C.Value = r;H:Set(X);
            end, "Pin or unpin the hit toggles on Quick Bar 2", "Done!"); local H = Hw({name = "HitInfo", gap = 1, info = true });H.on = function ()
              return jw("Player");
            end;H.fn = function ()
              local H, C = u[4] == uw and "Chasing"; if H then
                C = H;
              else
                local X = u[25];C = X.combat and "Looking for a target";
              end;H = nil; if C then
                H = C;
              else
                local C = u[25];H = C.aura and "Hit Aura on";
              end;Gw(H or "Idle");
            end; local function H()
              local C, X, r = {}, pairs, u[18]; local s = table.pack(r()); for k, O in X(vm_unpack(s)) do
                r, k = type(O) == "table" and O.State == "Carried" and tonumber(O.CarrierUserId); if r then
                  O = u[1];k = r ~= O.UserId;
                else
                  k = r;
                end;O = k and (f:GetPlayerByUserId(r)); if O then
                  C[O] = true;
                end;
              end; return C;
            end; local function C()
              local X = u[25]; if X.hitWho == "Egg holders" then
                return z(nil, H());
              end;X = u[25]; if X.hitWho == "Chosen player" then
                local H = gw and f:FindFirstChild(gw); return H and z(nil, {[H] = true });
              end; return z();
            end;uw.on = function ()
              local H = u[25]; return H.combat;
            end;uw.want = function ()
              return C();
            end;uw.run = function (H, X)
              local r = u[20]; if r.needBody() then
                if u[13](X) then
                  local z = u[14]; if not (z(X)) then
                    return;
                  end;
                else
                  return;
                end;
              else
                return;
              end;r = os.clock(); while X() do
                if os.clock()- r > 0.3 then
                  r, H = os.clock(), C(); if not (H) then
                    break;
                  end;
                else
                end; local C = u[20]; if not (C.chase(H)) then
                  break;
                end;C = u[23];C();
              end;X = u[8];r = X(); if r then
                r.PlatformStand = false;
              end;
            end;
            end);

      D("43_alien#1", function ()
        local H, C = {}, u[20];C.Alien = H; local function X(r)
          local z = h; for s in r:gmatch("[^.]+") do
            z = z and (z:FindFirstChild(s));
          end; local r, s = pcall(require, z); return r and s or nil;
        end; local r = X("Shared.Util.Fishing"); local z = X("Shared.Util.AlienRods"); local s = X("Shared.Util.AlienLagoon"); local k = X("Shared.Util.AlienGate"); local O = X("Data.FishingMastery"); local Ww = X("Shared.Flags.AlienLagoonFlags"); local uw = Hw({name = "Fish", mover = true, gap = 1, pri = 12, soft = true, vis = true }); local Gw = Hw({name = "Relic", mover = true, gap = 3, pri = 11, vis = true }); local Dw, Dw = {{"Fish", "rbxassetid://96888243646490"}, {"Pearls", s and s.VoidPearl and s.VoidPearl.Icon or "rbxassetid://71951635524856"}, {"Relics", "rbxassetid://80751573593122"}}, hw["Alien Biome"]; local Sw = d("alien", Dw:Text("Alien Status", "Off"));R(Dw, "Auto Cosmic Eclipse", "alEclipse", false, nil, "Goes into the Lagoon and fishes whenever the Kraken shows up");H.fishT = R(Dw, "Auto Fishing", "fish", false, function (mw)
          if not (mw) then
            yw(uw);
          end;
        end);a(Dw, "Cast Luck", "alLuck", {"x1.5 Perfect", "x1.2", "x1.1", "x1.0 Fastest"}, "x1.5 Perfect");H.dd = a(Dw, "Fishing Spot", "alSpot", {"Alien Dock", "Alien Lagoon", "Spot 1", "Spot 2", "Spot 3"}, "Alien Dock", function ()
          H.sp = nil;
        end);Dw:Button("Save Spot Here", "Save", function ()
          H.save();
        end, nil, "");R(Dw, "Auto Claim Mastery", "alClaim", false);R(Dw, "Auto Trade Pearls", "alTrade", false);R(Dw, "Auto Socket Relics", "alRelic", false, function (mw)
          if not (mw) then
            yw(Gw);
          end;
        end);R(Dw, "Auto Get Alien Rod", "alRod", false);R(Dw, "Fast Lagoon Trips", "alFast", true, nil, "Enter and leave the Lagoon faster");Dw = hw["Priority Rotation"]; local mw = d("alRot", Dw:Text("Rotation Status", "Off")); local gw, Tw = R(Dw, "Priority Rotation", "rot", false, function (nw)
          if nw then
            H.ask();
          end;
        end), u[20];Tw.rotOpt = gw;Tw = a(Dw, "Rotate Between", "rotSet", {"Fishing", "Tundra Frost Hearts", "Treadmill"}, {"Fishing", "Treadmill"}, nil, true, nil, gw);a(Dw, "Rotation Switch", "rotMode", {"Timer", "Every Day"}, "Timer", nil, nil, nil, gw); local function nw(Bw)
          local function iw()
            local Cw, Cw = u[25], table.find(u[25].rotSet or {}, Bw); return Cw ~= nil;
          end; return iw;
        end;_(Dw, "Fishing Minutes", "rotFishMin", 1, 120, 5, " min", 1, nil, nil, gw):When(Tw, (nw("Fishing")));_(Dw, "Tundra Minutes", "rotTundraMin", 1, 120, 5, " min", 1, nil, nil, gw):When(Tw, (nw("Tundra Frost Hearts")));_(Dw, "Treadmill Minutes", "rotTreadMin", 1, 120, 5, " min", 1, nil, nil, gw):When(Tw, (nw("Treadmill")));H.t0 = os.clock();H.ask = function ()
          local nw = u[25]; local Bw, iw, Cw = nw.rotSet or {}, {}, {}; if table.find(Bw, "Fishing") then
            nw = u[25]; if not (nw.fish) then
              iw[#iw + 1], Cw[#Cw + 1] = "Auto Fishing", H.fishT;
            end;
          end; if table.find(Bw, "Tundra Frost Hearts") then
            nw = u[25]; if not (nw.tb) then
              local Fw = u[25]; if not (Fw.tbFarm) then
                local Fw;Fw, iw[#iw + 1], Cw[#Cw + 1] = u[20], "Auto Farm Frostbound", u[20].tbF;
              end;
            end;
          end; if table.find(Bw, "Treadmill") then
            nw = u[20]; local Bw, Fw = nw.treadOn; if Bw then
              local Ew = u[20];Fw = Ew.treadOn();
            else
              Fw = Bw;
            end; if not (Fw) then
              Bw = nil;Bw, iw[#iw + 1], Cw[#Cw + 1] = u[20], "Auto Treadmill", u[20].treadT;
            end;
          end; if os.clock()- H.t0 < 8 then
            return;
          elseif #iw == 0 then
            return;
          end; local function Bw()
            for Fw, Fw in ipairs(Cw) do
              if Fw then
                Fw:Set(true);
              end;
            end;
          end;nw = table.concat(iw, " and ") .. (#iw > 1 and " are" or " is") .. " off. Turn " .. (#iw > 1 and "them" or "it") .. " on now so Priority Rotation can start?";K:Dialog({Title = "Priority Rotation", Warn = "Not ready yet", Body = nw, Cancel = "Not Now", Accept = "Turn On", ok = Bw});
        end; local function nw()
          return tostring(workspace:GetAttribute("LiveEventFlag_AlienBiomeOpen")) == "true";
        end; local function Bw(iw, Cw)
          local Fw = Ww and Ww[iw]; return type(Fw) == "table" and tonumber(Fw.Value) or Cw;
        end; local function Ww()
          local iw = u[67]; local Cw = iw(); return Cw ~= nil and (tonumber(Cw.SpeedPower) or 0) >= Bw("MinSpeedPower", 250000000000);
        end; local function iw()
          local Cw = u[67]; local Fw = Cw(); return z ~= nil and Fw ~= nil and (z.OwnedTier(Fw.GearInventory or {}) or 0) >= 1;
        end; local function Cw(Fw)
          local Ew, Vw, Jw, ow, Pw = {}, ipairs, {}, u[1], u[1];vm_append(Jw, 0, ow.Character, Pw:FindFirstChildOfClass("Backpack")); for ow, ow in Vw(Jw) do
            for Vw, Vw in ipairs(ow and ow:GetChildren() or {}) do
              if Vw:IsA("Tool") then
                if Fw(Vw) then
                  Ew[#Ew + 1] = Vw;
                end;
              end;
            end;
          end; return Ew;
        end;gw = u[1]; local Fw, Ew, Vw = "SAE_AlienFishLog_" .. gw.UserId .. ".json"; local function Jw()
          pcall(writefile, Fw, S:JSONEncode(Ew)); if H.onLog then
            pcall(H.onLog, Ew);
          end;
        end; local function ow()
          if Ew then
            local Pw = Ew; return Pw;
          end; local Pw, Mw = pcall(function ()
            local Xw = table.pack(readfile(Fw)); return S:JSONDecode(vm_unpack(Xw));
          end);Ew = Pw and type(Mw) == "table" and Mw or {};Pw = {"eggs", "muts", "pets", "top", "img"}; for Fw, Fw in ipairs(Pw) do
            Mw = Ew;Mw[Fw] = type(Ew[Fw]) == "table" and Ew[Fw] or {};
          end; local Fw, Pw, Xw, pw = Ew, Ew, tonumber(Ew.n) or 0, tonumber(Ew.pearls) or 0;Fw.n = Xw;Pw.pearls = pw;Fw, Mw = next, type(Ew.it) == "table" and Ew.it or {}; for ww, ew in Fw, Mw, nil do
            Pw = ww:find("Egg$") and Ew.eggs or ww:find("Mutation") and Ew.muts;Xw = Pw or Ew.pets;Xw[ww] = (Xw[ww] or 0) + (tonumber(ew.c) or 0);Ew.img[ww] = ew.img;
          end;Ew.it = nil;H.seen = {};Xw, Pw, pw = next, c(); for Fw in Xw, Pw, pw do
            H.seen[Fw] = true;
          end;pw = Ew; return pw;
        end; local function Fw()
          local Pw = u[67]; local Mw = (Pw() or {}).AlienLagoon or {}; return tonumber(Mw.VoidPearls), tonumber(Mw.MutationConsumables);
        end; local function Pw(Mw)
          if not (Vw) then
            Vw = {}; local Xw, pw = next, u[34]; local ww, ew = pw.Assets; if ww then
              pw = u[34];ew = pw.Assets.Directory;
            else
              ew = ww;
            end;ww = ew or {}; for vw, bw in Xw, ww, nil do
              pw = type(bw) == "table" and type(bw.Egg) == "table" and bw.Egg; if pw then
                if pw.DisplayName then
                  local Uw, Iw, rw = Vw, pw.DisplayName, {img = bw.Icon or pw.Icon, cat = vw};rw.rar, Uw[Iw] = type(bw.Rarity) == "table" and bw.Rarity.DisplayName or nil, rw;
                end;
              end;
            end;ww, pw = next, u[34];Xw, ew = pw.Gears; if Xw then
              pw = u[34];ew = pw.Gears.Directory;
            else
              ew = Xw;
            end;pw = ew or {}; for vw, bw in ww, pw, nil do
              if type(bw) == "table" then
                if bw.DisplayName then
                  ew, vw, Xw = Vw, bw.DisplayName, Vw;ew[vw] = Xw[bw.DisplayName] or {img = bw.Icon};
                end;
              end;
            end;
          end; local Xw = Vw[Mw] or {}; local Vw = Xw.img or Ew and Ew.img[Mw]; return type(Vw) == "number" and "rbxassetid://" .. Vw or Vw and tostring(Vw) or "", Xw.rar or Mw:find("Relic") and "Relic" or Mw:find("Mutation") and "Mutation" or nil, Xw.cat;
        end; local function Vw(Mw)
          local Xw, Xw, Xw = Pw(Mw); local pw, ww, ew = next, c(); for vw, bw in pw, ww, ew do
            if not (H.seen[vw]) then
              H.seen[vw] = true; if type(bw) == "table" then
                if Xw then
                  if tostring(bw.AssetCategory) == Xw then
                    local pw = u[34]; local ww, ew, vw, Uw = pw.Assets.Directory[Xw], tonumber(bw.AssetScale) or 1, pcall(function ()
                      return require(h.Shared.Modules.Mutations).EarningsFor(bw.Mutations or {});
                    end); local Xw, Iw, rw = (tonumber(ww and ww.EarningRate) or 0) * (ew > 5 and (ew / 5) ^ 1.2 * 19.637875755794113 or ew ^ 1.85) * (vw and tonumber(Uw) or 1), pcall(function ()
                      return require(h.Shared.Util.EggRecords).WeightKg(bw);
                    end);ww = Ew.top[Mw]; if type(ww) ~= "table" or Xw > (tonumber(ww.v) or 0) then
                      Uw, pw = Ew.top, {v = Xw, s = ew};pw.kg, Uw[Mw] = Iw and tonumber(rw) or nil, pw;Jw();
                    end;Iw = u[20]; if Iw.fishPost then
                      Uw = u[20];Uw.fishPost(bw);
                    end; return;
                  end;
                end;
              end;
            end;
          end;
        end; local function Ew(Mw)
          local Xw, pw, ww, ew = ow(), tostring(Mw.DisplayName or "?"), tonumber(Mw.Amount) or 1, Mw.Icon;Xw.n = Xw.n + 1; if ew then
            if not (Xw.img[pw]) then
              Xw.img[pw] = type(ew) == "number" and "rbxassetid://" .. ew or tostring(ew);
            end;
          end; if pw:find("Pearl") then
            Xw.pearls = Xw.pearls + ww;
          elseif pw:find("Egg$") then
            Xw.eggs[pw] = (Xw.eggs[pw] or 0) + ww;task.delay(0.8, Vw, pw);
          else
            Mw = pw:find("Mutation") and Xw.muts or Xw.pets;Mw[pw] = (Mw[pw] or 0) + ww;
          end;Jw();
        end; local function Vw(Jw)
          local Mw, Xw, pw = - 1; for ww, ew in next, Jw.top, nil do
            if type(ew) == "table" and (if Xw then (tonumber(ew.v) or 0) > Xw else not Xw) then
              Xw, pw = tonumber(ew.v) or 0, ww;
            else
            end;
          end; if pw then
          else
            local Xw, ww = next, Jw.eggs; for ew in Xw, ww, nil do
              local Xw, Xw, Xw = Pw(ew); local ww; if Xw then
                local vw = u[34];ww = vw.Assets;
              else
                ww = Xw;
              end; local vw; if ww then
                local bw = u[34];vw = bw.Assets.Directory[Xw];
              else
                vw = ww;
              end;ww = vw and type(vw.Rarity) == "table" and tonumber(vw.Rarity.RarityNumber or vw.Rarity.Rank) or 0; if ww > Mw then
                Mw, pw = ww, ew;
              else
              end;
            end;
          end; if not (pw) then
            return nil;
          end; local Mw, Xw, ww = Pw(pw); return pw:gsub(" Egg$", ""), Xw, Jw.top[pw], Mw, ww;
        end; local function Jw(Mw)
          Mw = tonumber(Mw) or 0; local Xw, pw, ww = {"", "K", "M", "B", "T", "Qa", "Qi"}, 1, Mw >= 1 and math.floor(math.log10(Mw)) + 1 or 1; if ww >= 4 then
            pw = math.min(math.floor((ww- 3) / 3) + 2, #Xw);Mw = Mw / 1000 ^ (pw- 1);
          else
          end; return (pw == 1 and ("%d"):format(Mw) or ("%.2f"):format(Mw)) .. Xw[pw];
        end; local function Mw(Xw)
          return "$" .. Jw(Xw) .. "/s";
        end; local function Xw(pw)
          return (tonumber(pw.kg) or 0) > 0 and Jw(pw.kg) .. " kg" or ("x%.2f"):format(pw.s);
        end; local function Jw(pw)
          return (tostring(math.floor(tonumber(pw) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""));
        end; local function pw(ww)
          local ew = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal); local vw, bw, Uw, Iw, rw, cw, zw, Yw, tw, sw, kw = Font.new("rbxassetid://12187365977", Enum.FontWeight.Bold, Enum.FontStyle.Normal), 0.7, 2.1, 2.6, 4.6, 0.95, 0.0909, "#9AA3B5", 12, {{131116540264095, "Catches", "FFFFFF"}, {71951635524856, "Pearls", "D59BFF"}, {97499770821177, "Eggs", "8CE8FF"}, {93377699933947, "Mutations", "B48CFF"}}, {W = 0, U = 0, Want = true, Rows = {}, Stats = {}, N = 0}; local function Kw(lw)
            return (tostring(lw or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"));
          end; local function lw(dw)
            pcall(function ()
              local Zw = dw.Get(); if Zw then
                if Zw:IsA("TextLabel") then
                  Zw.TextTruncate = Enum.TextTruncate.AtEnd;
                end;
              end;
            end);
          end; local function dw(Zw)
            local Ow; if Zw then
              local Rw = u[34];Ow = Rw.Assets;
            else
              Ow = Zw;
            end; local Rw; if Ow then
              local aw = u[34];Rw = aw.Assets.Directory[Zw];
            else
              Rw = Ow;
            end;Zw = Rw and type(Rw.Rarity) == "table" and Rw.Rarity.Color; if typeof(Zw) ~= "Color3" then
              return "#FFFFFF";
            end; local Ow, Rw, aw = Zw:ToHSV(); return "#" .. (if aw < 0.7 then Color3.fromHSV(Ow, math.min(Rw, 0.6), Rw < 0.15 and 1 or 0.95) else Zw):ToHex();
          end; local function Zw(Ow)
            local Rw = {Icon = Ow:Image({Parent = kw.Frame, X = 0, Y = 0, Width = Uw, Height = Uw, Corner = 0.35, Background = "#000000", BackgroundTransparency = 0.45, StrokeThickness = zw, StrokeTransparency = 0, Visible = false }), Name = Ow:Text({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1.1, Scale = 1.05, Wrap = false, Font = ew, TextStrokeTransparency = 1, Visible = false }), Chip = Ow:Frame({Parent = kw.Frame, X = 0, Y = 0, Width = rw, Height = cw, Corner = 0.3, Background = "#000000", BackgroundTransparency = 0.35, StrokeThickness = zw, StrokeTransparency = 0, Visible = false })};Rw.ChipText = Ow:Text({Parent = Rw.Chip, X = 0, Y = 0, Width = rw, Height = cw, Scale = 0.78, Wrap = false, Align = "Center", VAlign = "center", Font = vw, TextStrokeTransparency = 1});Rw.Detail = Ow:Text({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1, Scale = 0.92, Wrap = false, Visible = false });lw(Rw.Name);lw(Rw.Detail); return Rw;
          end; local function zw(lw, Ow, Rw, aw, Nw)
            lw.Icon.Set({Visible = Nw, X = bw, Y = Ow + 0.25, Width = Uw, Height = Uw}); local _w, qn = lw.Name.Set, {Visible = Nw, X = Rw, Y = Ow + 0.3};qn.Width, qn.Height = math.max(1, aw- rw- 0.3), 1.1;_w(qn);lw.Chip.Set({Visible = Nw, X = Rw + aw- rw, Y = Ow + 0.35, Width = rw, Height = cw});lw.ChipText.Set({X = 0, Y = 0, Width = rw, Height = cw});lw.Detail.Set({Visible = Nw, X = Rw, Y = Ow + 1.4, Width = aw, Height = 1});
          end; local function rw()
            if kw.S then
              if kw.U <= 0 then
                return;
              end;
            else
              return;
            end; local cw = math.max(4, kw.U- bw * 2); local lw = cw / 4; for Ow, Rw in ipairs(kw.Stats) do
              local aw = bw + (Ow- 1) * lw;Rw.Icon.Set({X = aw, Y = 0.35, Width = 1.7, Height = 1.7}); local Ow, Nw = Rw.Val.Set, {X = aw + 2, Y = 0.25};Nw.Width, Nw.Height = math.max(1, lw- 2.1), 1.1;Ow(Nw);Ow, Nw = Rw.Lab.Set, {X = aw + 2, Y = 1.3};Nw.Width, Nw.Height = math.max(1, lw- 2.1), 0.9;Ow(Nw);
            end;lw = bw + Uw + 0.5; local Uw, Ow = math.max(1, kw.U- lw- 0.5), 2.6;kw.Div1.Set({X = bw, Y = 2.45, Width = cw, Height = 0.06});kw.BestTag.Set({Visible = kw.HasBest, X = bw, Y = 2.7, Width = cw, Height = 1});kw.BestBg.Set({Visible = kw.HasBest, X = bw- 0.25, Y = 3.6500000000000004, Width = cw + 0.5, Height = Iw + 0.15}); if kw.HasBest then
              zw(kw.Best, 3.7, lw, Uw, true);Ow += 1.1 + Iw + 0.75;
            else
              zw(kw.Best, Ow, lw, Uw, false);
            end;kw.Div2.Set({Visible = kw.HasBest and kw.N > 0, X = bw, Y = Ow- 0.35, Width = cw, Height = 0.06});kw.EggTag.Set({Visible = kw.N > 0, X = bw, Y = Ow- 0.1, Width = cw, Height = 1});Ow = if kw.N > 0 then Ow + 1 else Ow; for Rw, aw in ipairs(kw.Rows) do
              zw(aw, Ow + (Rw- 1) * Iw, lw, Uw, Rw <= kw.N);
            end;lw = Ow + math.max(kw.N, kw.HasBest and 0 or 1) * Iw + 0.15;kw.Empty.Set({Visible = kw.N == 0 and not kw.HasBest, X = bw, Y = Ow + 0.6, Width = cw, Height = 1});kw.Frame.Set({X = 0, Y = 0, Width = kw.U, Height = lw}); if math.abs(lw- (kw.H or - 1)) > 0.01 then
              kw.H = lw;kw.S:SetContentLines(lw);
            end;
          end; local function bw(Uw)
            local Iw, cw = {}, 0; for zw, zw in next, Uw.muts, nil do
              cw += zw;
            end; local zw = 0; for lw, lw in next, Uw.eggs, nil do
              zw += lw;
            end; local lw, Ow = Fw(); local Fw, Rw = ipairs, {Uw.n, lw or Uw.pearls, zw, Ow or cw}; for cw, zw in Fw(Rw) do
              Ow, lw = kw.Stats[cw].Val.Set, {};lw.Text = "<font color=\"#" .. sw[cw][3] .. "\"><b>" .. Jw(zw) .. "</b></font>";Ow(lw);
            end;Rw, Fw = ipairs, {Uw.eggs, Uw.pets}; for cw, zw in Rw(Fw) do
              for aw, Nw in next, zw, nil do
                Ow, cw, lw = Pw(aw);Iw[#Iw + 1] = {n = aw, k = Nw, img = Ow, rar = cw, col = dw(lw)};
              end;
            end;table.sort(Iw, function (Pw, cw)
              return Pw.k > cw.k or Pw.k == cw.k and Pw.n < cw.n;
            end); local Pw, cw, zw, aw, Nw = Vw(Uw);kw.HasBest = Pw ~= nil; if Pw then
              Fw, Ow, Rw = dw(Nw), kw.Best.Icon.Set, {};Rw.Image, Rw.StrokeColor = aw or "", Fw;Ow(Rw);Uw, lw = kw.Best.Name.Set, {};lw.Text = "<b>" .. Kw(Pw) .. "</b>";Uw(lw);kw.Best.Chip.Set({StrokeColor = Fw});kw.Best.ChipText.Set({Text = Kw(cw or ""), Color = Color3.fromHex(Fw)}); local Vw, dw = kw.Best.Detail.Set, {};dw.Text = zw and "<font color=\"#3CFF5A\"><b>" .. Mw(zw.v) .. "</b></font>" .. (zw.s and "  <font color=\"" .. Yw .. "\">" .. Xw(zw) .. "</font>" or "") or "";Vw(dw);
            end;kw.N = math.min(#Iw, tw); for Vw = 1, kw.N, 1 do
              cw, lw = Iw[Vw], kw.Rows[Vw];lw.Icon.Set({Image = cw.img or "", StrokeColor = cw.col});Pw, Fw = lw.Name.Set, {};Fw.Text = "<b>" .. Kw(cw.n) .. "</b>";Pw(Fw);lw.Chip.Set({StrokeColor = cw.col});Rw, Uw = lw.ChipText.Set, {Text = "x" .. Jw(cw.k)};Uw.Color = Color3.fromHex(cw.col);Rw(Uw);Ow, Vw = lw.Detail.Set, {};Vw.Text = "<font color=\"" .. cw.col .. "\"><b>" .. Kw(cw.rar or "") .. "</b></font>";Ow(Vw);
            end;kw.Want = true;
          end;kw.Canvas = ww:Surface({Name = "Fishing History", Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 2, MaxLines = 40, AutoHeight = true, BackgroundTransparency = 0.5, TextColor = Color3.fromRGB(255, 255, 255), TextStrokeTransparency = 0.7}, Build = function (Fw)
            kw.S = Fw;kw.Frame = Fw:Frame({X = 0, Y = 0, Width = 1, Height = 2, Background = "#000000", BackgroundTransparency = 1}); for Vw, Jw in ipairs(sw) do
              local Pw, Mw, Xw = kw.Stats, {}, {Parent = kw.Frame, X = 0, Y = 0, Width = 1.7, Height = 1.7, Image = "rbxassetid://" .. Jw[1], Background = "#000000", BackgroundTransparency = 1};Mw.Icon = Fw:Image(Xw);Xw = {Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1.1, Scale = 1.1, Wrap = false, Font = ew, TextStrokeTransparency = 1};Mw.Val = Fw:Text(Xw);Xw = {Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 0.9, Scale = 0.78, Wrap = false, Text = "<font color=\"" .. Yw .. "\">" .. Jw[2] .. "</font>", TextStrokeTransparency = 1};Mw.Lab = Fw:Text(Xw);Pw[Vw] = Mw;
            end;kw.Div1 = Fw:Frame({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 0.06, Background = "#FFFFFF", BackgroundTransparency = 0.85});kw.BestTag = Fw:Text({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1, Scale = 0.82, Wrap = false, Font = vw, Text = "<font color=\"#FFD27A\">BEST EGG</font>", TextStrokeTransparency = 1, Visible = false });kw.BestBg = Fw:Frame({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1, Corner = 0.4, Background = "#FFD27A", BackgroundTransparency = 0.88, StrokeColor = "#FFD27A", StrokeThickness = 0.0909, StrokeTransparency = 0.35, Visible = false });kw.Best = Zw(Fw);kw.EggTag = Fw:Text({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1, Scale = 0.82, Wrap = false, Font = vw, Text = "<font color=\"#8CE8FF\">EGGS CAUGHT</font>", TextStrokeTransparency = 1, Visible = false });kw.Div2 = Fw:Frame({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 0.06, Background = "#FFFFFF", BackgroundTransparency = 0.85, Visible = false }); for Vw = 1, tw, 1 do
              kw.Rows[Vw] = Zw(Fw);
            end;kw.Empty = Fw:Text({Parent = kw.Frame, X = 0, Y = 0, Width = 1, Height = 1, Scale = 0.92, Wrap = false, Align = "Center", Text = "<font color=\"" .. Yw .. "\">No eggs caught yet</font>", Visible = false });Fw:OnResize(function (Fw, Fw, Vw)
              if Fw ~= kw.W then
                kw.W, kw.U = Fw, Fw / math.max(Vw, 1);kw.Want = true;
              end;
            end);kw.Dirty = kw.L ~= nil;
          end });ww = u[61];L(ww.Heartbeat, function ()
            if kw.Dirty then
              if kw.S then
                if kw.L then
                  kw.Dirty = false;pcall(bw, kw.L);
                end;
              end;
            end; if kw.Want then
              if kw.S then
                kw.Want = false;pcall(rw);
              end;
            end;
          end); return function (Fw)
            kw.L = Fw;kw.Dirty = true;
          end;
        end;H.onLog = pw(hw["Alien Biome"]);H.onLog((ow())); local Fw, Vw = {{"fish", "Fishing", "rotFishMin"}, {"tundra", "Tundra Frost Hearts", "rotTundraMin"}, {"tread", "Treadmill", "rotTreadMin"}}, {Fish = "fish", Tundra = "tundra", Treadmill = "tread"}; local function Jw(Pw)
          if Pw == "fish" then
            local Mw = u[25]; return Mw.fish and nw() and Ww() and iw();
          elseif Pw == "tundra" then
            local Pw = u[20]; local Mw, Xw = Pw.tundraAvail ~= nil; if Mw then
              Pw = u[20];Xw = Pw.tundraAvail();
            else
              Xw = Mw;
            end; return Xw;
          else
            local Pw = u[20]; local Mw, Xw = Pw.treadOn ~= nil; if Mw then
              Pw = u[20];Xw = Pw.treadOn();
            else
              Xw = Mw;
            end; return Xw;
          end;
        end; local function Pw()
          local Mw = u[25]; if not (Mw.rot) then
            H.cur = nil;H.left = nil;H.nx = nil;H.skip = nil; return nil;
          end; local Xw, ww, ew = {}, {}, ipairs; for vw, bw in ew(Fw) do
            vw = u[25]; if table.find(vw.rotSet or {}, bw[2]) then
              if Jw(bw[1]) then
                Xw[#Xw + 1] = bw;
              else
                ww[#ww + 1] = bw[2];
              end;
            end;
          end;H.skip = #ww > 0 and table.concat(ww, ", ") or nil; if #Xw == 0 then
            H.cur = nil;H.left = nil;H.nx = nil; return nil;
          end;ew = nil; for Fw, Jw in ipairs(Xw) do
            ew = if Jw[1] == H.cur then Fw else ew;
          end; if ew then
            ww = u[25]; if ww.rotMode == "Every Day" then
              Mw = math.floor(i() / 300); if H.day ~= Mw then
                ew = ew % #Xw + 1;H.day = Mw;
              else
              end;
            else
              if os.clock() >= (H.endAt or 0) then
                ew = ew % #Xw + 1; local Fw;Fw, H.endAt = u[25], os.clock() + (tonumber(u[25][Xw[ew][3]]) or 5) * 60;
              else
              end;
            end;
          else
            local Fw = ipairs;ew = 1; for Jw, Mw in Fw(Xw) do
              ew = if u[4] then if Vw[u[4].name] == Mw[1] then
                Jw
              else
                ew
              else
                ew;
              end;Fw = nil;Fw, H.endAt, H.day = u[25], os.clock() + (tonumber(u[25][Xw[ew][3]]) or 5) * 60, math.floor(i() / 300);
              end;H.cur, H.nx = Xw[ew][1], #Xw > 1 and Xw[ew % #Xw + 1][2] or nil;ww = u[25];H.left = ww.rotMode ~= "Every Day" and math.max((H.endAt or 0)- os.clock(), 0) or nil; return H.cur;
              end;Dw = u[20];Dw.rotTurn = Pw; local function Dw(Fw, Vw)
                local Jw = os.clock() + Fw; while os.clock() < Jw do
                  if not (Vw()) then
                    return false;
                  end;Fw = u[23];Fw();
                end; return true;
              end; local function Fw()
                local Vw = u[1]; return Vw:GetAttribute("InAlienLagoon") == true;
              end;H.tripBusy = function ()
                local Vw = H.trip; if not (Vw) then
                  return false;
                end; if Vw.k == "Enter" == Fw() then
                  H.trip = nil; return false;
                elseif os.clock()- Vw.at > 45 then
                  H.trip = nil; return false;
                end; return true;
              end; local Vw, Jw = {}, u[61];L(Jw.Stepped, function ()
                if H.nc then
                  local Jw, Mw = ipairs, u[1]; local Xw, ww = Mw.Character; if Xw then
                    Mw = u[1];ww = Mw.Character:GetDescendants();
                  else
                    ww = Xw;
                  end; for Mw, Mw in Jw(ww or {}) do
                    if Mw:IsA("BasePart") then
                      if Mw.CanCollide then
                        Vw[Mw] = true;Mw.CanCollide = false;
                      end;
                    end;
                  end;
                end; if u[4] == uw then
                  local Jw, Mw = ipairs, table.pack(f:GetPlayers()); for Xw, ww in Jw(vm_unpack(Mw)) do
                    Xw = u[1]; if ww ~= Xw and ww.Character then
                      for Jw, Jw in ipairs(ww.Character:GetChildren()) do
                        if Jw:IsA("BasePart") then
                          if Jw.CanCollide then
                            Jw.CanCollide = false;
                          end;
                        end;
                      end;
                    end;
                  end;
                end;
              end); local function Jw(Mw, Xw, ww)
                H.nc = true; local ew, ew, vw = u[44], math.min(u[44]() * 0.9, 150), 0.016666666666666666; while Xw() and (Fw()) do
                  local bw = u[15]; local Uw = bw(); if not (Uw) then
                    break;
                  end;bw = Mw- Uw.Position; if bw.Magnitude <= (ww or 3) then
                    local Iw, rw = u[26], u[27];Iw(rw(Mw) * Uw.CFrame.Rotation); break;
                  end; local Iw = u[33];Uw.AssemblyLinearVelocity = Iw; local Iw, rw = u[26], u[27];Iw(rw(Uw.Position + bw.Unit * math.min(ew * vw, bw.Magnitude)) * Uw.CFrame.Rotation);Iw = nil;Iw, vw = u[23], math.clamp(u[23](), 0.004166666666666667, 0.05);
                end;H.nc = false; for vw in next, Vw, nil do
                  if vw.Parent then
                    vw.CanCollide = true;
                  end;
                end;table.clear(Vw);ew = u[15]; local Vw = ew(); return Xw() and Vw ~= nil and (Mw- Vw.Position).Magnitude <= (ww or 3) + 1;
              end; do
                pw = u[39];C, gw = pw:FindFirstChild("RE/AlienLagoon/Travel"), u[39]; local Vw, Mw = gw:FindFirstChild("RF/AlienLagoon/Arrive"), u[39]; local gw = Mw:FindFirstChild("RF/AlienLagoon/Leave"); if C then
                  L(C.OnClientEvent, function (Mw)
                    if Mw == "Cancel" then
                      H.trip = nil;
                    end;
                  end);
                end; if C then
                  if Vw then
                    L(C.OnClientEvent, function (C, Mw)
                      if type(Mw) ~= "number" then
                        return;
                      else
                        local Xw = u[25]; if not (Xw.alFast) then
                          return;
                        end;
                      end; local Xw = H.ownTrip; if Xw then
                        if Xw.k == C then
                          if not (os.clock()- Xw.at < 10) then
                            return;
                          end;
                        else
                          return;
                        end;
                      else
                        return;
                      end;H.ownTrip = nil; if C == "Exit" then
                        if gw then
                          task.spawn(function ()
                            pcall(gw.InvokeServer, gw, Mw);
                          end); return;
                        end;
                      end; if C ~= "Enter" then
                        return;
                      end;task.spawn(function ()
                        for C = 1, 24, 1 do
                          local C, gw = pcall(Vw.InvokeServer, Vw, Mw); if C then
                            if gw == true then
                              return;
                            elseif Fw() then
                              return;
                            end;
                          elseif Fw() then
                            return;
                          end;task.wait(0.25);
                        end;
                      end);
                    end);
                  end;
                end;
              end;H.leave = function (C)
                local gw = workspace:FindFirstChild("AlienLagoonGuide"); local Vw = gw and (gw.PrimaryPart or gw:FindFirstChild("RootPart")); if not (Vw) then
                  return false;
                end; if os.clock()- (H.exitAt or - 99) < 20 then
                  while Fw() and os.clock()- H.exitAt < 20 do
                    if not (C()) then
                      return false;
                    end;gw = u[23];gw();
                  end; if not (Fw()) then
                    return Dw(1, C);
                  end;
                end;gw = u[11];gw("Leaving the Alien Lagoon"); for Mw = 1, 10, 1 do
                  if not (Fw()) then
                    return Dw(1, C);
                  end;Mw, gw = u[28], Vw.Position + u[28](0, 3, 0); if not (Jw(gw, C, 4)) then
                    if not (Fw()) then
                      return Dw(1, C);
                    end; return false;
                  end; if not (Dw(0.3, C)) then
                    return false;
                  end; local gw = u[9]; local Vw, Vw, Mw = gw("RF/AlienLagoon/Request"); if Vw == "Exit" then
                    H.ownTrip, H.trip = {k = "Exit", at = os.clock()}, {k = "Exit", at = os.clock()};H.exitAt = os.clock(); while H.tripBusy() do
                      if not (C()) then
                        return false;
                      end;gw = u[23];gw();
                    end; local Xw = Fw(); return if Xw then not Xw else
                      Dw(1, C);
                    end; if Vw ~= "TooFar" then
                      if Vw ~= "Busy" then
                        if not (tostring(Mw):lower():find("recover")) then
                          gw = u[11];gw("Lagoon: " .. tostring(Mw or Vw), "warn"); return false;
                        end;
                      end;
                    end;
                  end; return false;
                end; local function C(gw, Vw, Mw)
                  local Xw = u[15]; local pw = Xw(); if Fw() then
                    if pw then
                      if (pw.Position- gw).Magnitude < 3000 then
                        return Jw(gw, Vw, Mw or 6);
                      end;
                    end; if not (H.leave(Vw)) then
                      return false;
                    end;
                  end;Xw = u[1]; local Jw = Xw.Character; local function ww()
                    local ew = Vw(); local Vw; if ew then
                      local vw = u[1];Vw = vw.Character == Jw;
                    else
                      Vw = ew;
                    end; return Vw;
                  end; if u[13](ww) then
                    Xw = u[14]; if not (Xw(ww)) then
                      return false;
                    end;
                  else
                    return false;
                  end;pw = u[15];Xw = pw(); if Xw then
                    pw = u[16]; if pw(Xw.Position) then
                      local Vw = u[17]; if not (Vw(ww, "Alien")) then
                        return false;
                      end;
                    end;
                  end;pw = u[15];Xw = pw(); if Xw then
                    if (Xw.Position- gw).Magnitude > 300 then
                      pw = u[28];Aw(gw + pw(0, 3, 0), ww);
                    end;
                  end; return ww() and fw(gw, ww, Mw or 6, 40);
                end; local gw = {["x1.5 Perfect"] = 0.875, ["x1.2"] = 1, ["x1.1"] = 0.5, ["x1.0 Fastest"] = 0.02}; local function Vw()
                  local Jw = u[25]; return 1.2 * (gw[Jw.alLuck] or 0.875) ^ 0.7142857142857143;
                end; local function gw(Jw)
                  local Mw, Xw = pcall(require, h.Controllers.Game.FishingController[Jw]); return Mw and Xw or nil;
                end; local function Jw(Mw)
                  local Xw, pw = pcall(Mw and Mw.Acquire); return Xw and type(pw) == "function" and pw or function ()
                  end;
                end; local function Mw(Xw)
                  local pw = workspace.CurrentCamera; local ww = pw:WorldToViewportPoint(Xw); return Vector2.new(ww.X / pw.ViewportSize.X, ww.Y / pw.ViewportSize.Y);
                end;Tw = u[1]; local Xw = "SAE_AlienSpots_" .. Tw.UserId .. ".json"; local Tw, pw = pcall(function ()
                  local ww = table.pack(readfile(Xw)); return S:JSONDecode(vm_unpack(ww));
                end); local ww = Tw and type(pw) == "table" and pw or {}; local function Tw(pw)
                  for ew = 0, 15, 1 do
                    local vw, bw, Uw = r.Probe, r.Aim, CFrame.Angles; local Iw, rw = Uw(0, ew * 3.141592653589793 / 8, 0).LookVector, r.ChargeAt; local ew, cw, zw = bw(pw, Iw, rw(Vw())), {}, u[1];vm_append(cw, 0, u[1].Character, H.deck);Uw = vw(ew, cw); if Uw.Water then
                      return Uw.Point;
                    end;
                  end;
                end; local function pw()
                  local ew, vw, bw = tostring, H.dd and H.dd.Value; if vw then
                    bw = vw;
                  else
                    local vw = u[25];bw = vw.alSpot;
                  end; return ew(bw);
                end; local ew = X("Shared.Util.CosmicEclipse"); local function X()
                  local vw = u[25]; if vw.alEclipse then
                    if not (ew) then
                      return;
                    end;
                  else
                    return;
                  end; local bw, Uw = pcall(ew.Current); if bw then
                    if type(Uw) == "table" then
                      if Uw.Active then
                        local Iw, rw = pcall(ew.StockLeft); if Iw then
                          if rw == 0 then
                            return nil;
                          end;
                        end; return Uw;
                      end;
                    end;
                  end;Uw, bw = pcall(ew.ScheduledWindow, i());vw = Uw and type(bw) == "table" and tonumber(bw.StartsAt);vw = vw and (if i() >= (tonumber(bw.EndsAt) or 0) then vw + 1800 else vw); return vw and vw > i() and vw- i() <= 30 and {StartsAt = vw} or nil;
                end; local function vw(bw)
                  local Uw = X(); local Iw = Uw and not Uw.Active and tonumber(Uw.StartsAt); if Iw then
                    if Iw- i() > math.max(7, (H.cyc or 7.5) + 0.5) then
                      return true;
                    end;
                  else
                    return true;
                  end;Uw = u[11];Uw("Kraken soon: waiting to cast"); while true do
                    if not (bw()) then
                      return false;
                    end; local Uw, rw = pcall(ew.Current); if Uw and type(rw) == "table" and rw.Active then
                      break;
                    elseif i() > Iw + 5 then
                      break;
                    end;rw = u[23];rw();
                  end; return Dw(0.5, bw);
                end; local function bw()
                  local Uw = ww[pw():match("%d") or ""]; return pw() == "Alien Lagoon" or type(Uw) == "table" and (tonumber(Uw[1]) or 0) <= - 10000 or X() ~= nil;
                end;H.save = function ()
                  local Uw = u[15]; local Iw, rw = Uw(), pw():match("%d"); if rw then
                  else
                    rw = "1"; for cw = 3, 1, - 1 do
                      rw = if ww[tostring(cw)] then rw else tostring(cw);
                    end;
                  end; if not (Iw and r and Tw(Iw.Position)) then
                    return v("Fishing", "No water in reach here", "warn");
                  end;ww[rw] = {Iw.Position.X, Iw.Position.Y, Iw.Position.Z};pcall(writefile, Xw, S:JSONEncode(ww));Uw = u[25];Uw.alSpot = "Spot " .. rw;H.sp = nil;pcall(H.dd.Set, H.dd, u[25].alSpot);v("Fishing", "Spot " .. rw .. " saved" .. (Fw() and " in the Alien Lagoon" or ""), "ok");
                end; local function Xw(Uw)
                  local Iw; for rw, rw in ipairs(Uw and Uw:GetDescendants() or {}) do
                    Iw = if rw:IsA("BasePart") then if Iw then
                      if rw.Size.X * rw.Size.Z > Iw.Size.X * Iw.Size.Z then
                        rw
                      else
                        Iw
                      else
                        rw
                      else
                        Iw;
                      end; return Iw;
                    end; local Uw = RaycastParams.new();Uw.FilterType = Enum.RaycastFilterType.Exclude;Uw.RespectCanCollide = true; local function Iw()
                      local rw, cw = Fw(), u[15]; local zw = cw(); local Yw, tw = X() ~= nil, u[25]; local sw = tw.alLuck .. pw() .. tostring(rw) .. tostring(Yw);cw = (if Yw then not Yw else ww[pw():match("%d") or ""]) or nil; if H.sp then
                        if H.sp.k == sw then
                          if H.sp.pad then
                            if H.deck then
                              if H.deck.Parent then
                                return H.sp;
                              end;
                            end;
                          else
                            return H.sp;
                          end;
                        end;
                      end;Yw = type(cw) == "table" and tonumber(cw[3]) and (cw[1] > - 10000 or rw); if Yw then
                        tw = u[28]; local ww = tw(cw[1], cw[2], cw[3]); local kw = r and (Tw(ww));H.sp = kw and {at = ww, aim = kw, k = sw} or nil; return H.sp;
                      end; if bw() then
                        if not (rw) then
                          return;
                        end; local function ww()
                          local kw = r and zw and Tw(zw.Position); if kw then
                            H.sp = {at = zw.Position, aim = kw, k = sw}; return H.sp;
                          end;
                        end;cw = workspace:FindFirstChild("AlienLagoon");tw, Yw = cw and (cw:FindFirstChild("Water", true)), u[28]; local zw, kw, Kw, lw = Yw(- 14000, 0, 16000), ipairs, tw and tw:GetDescendants() or {}; for dw, dw in kw(Kw) do
                          if dw:IsA("BasePart") then
                            if lw then
                              local Zw, Ow = u[28];Ow, lw = u[28], if Zw(dw.Position.X- zw.X, 0, dw.Position.Z- zw.Z).Magnitude < u[28](lw.Position.X- zw.X, 0, lw.Position.Z- zw.Z).Magnitude then dw else
                                lw;
                              else
                                lw = dw;
                              end;
                            else
                            end;
                          end; if r then
                            if not (lw) then
                              return ww();
                            end;
                          else
                            return ww();
                          end;zw, Kw = {}, u[1];vm_append(zw, 0, Kw.Character, tw);Uw.FilterDescendantsInstances = zw;zw, kw, Kw = math.max(lw.Size.X, lw.Size.Z) / 2, ipairs, {5, 10, 16}; for dw, Zw in kw(Kw) do
                            for kw = 0, 345, 15 do
                              dw = CFrame.Angles(0, math.rad(kw), 0).LookVector; local Kw, Kw, Kw = u[28], u[28], workspace:Raycast(u[28](lw.Position.X, lw.Position.Y + 80, lw.Position.Z) + dw * (zw + Zw), u[28](0, - 160, 0), Uw);kw = nil; if Kw then
                                local Uw;Uw, kw = u[28], Tw(Kw.Position + u[28](0, 3, 0));
                              else
                                kw = Kw;
                              end; if kw then
                                local Uw, zw = {};zw, Uw.at = u[28], Kw.Position + u[28](0, 3, 0);Uw.aim = kw;Uw.k = sw;H.sp = Uw; return H.sp;
                              end;
                            end;
                          end; return ww();
                        end;rw = workspace.World.Build:FindFirstChild("AlienBiomeZone");cw = Xw(rw and rw:FindFirstChild("Dock", true)); if r then
                          if not cw then
                            return;
                          end;
                        else
                          return;
                        end; if H.deck ~= cw then
                          H.deck, H.dc0 = cw, cw.CanCollide;
                        end; local Xw, ww, Uw, zw, kw = math.max(cw.Size.X, cw.Size.Z), cw.Position.Y + cw.Size.Y / 2 + 3, cw.Size.X > cw.Size.Z and cw.CFrame.RightVector or cw.CFrame.LookVector, ipairs, {0.4, - 0.4, 0, 0.2, - 0.2}; for Kw, Kw in zw(kw) do
                          tw = u[28];rw, Yw = u[28], tw(cw.Position.X, ww, cw.Position.Z) + u[28](Uw.X, 0, Uw.Z) * Xw * Kw;Kw = Tw(Yw); if Kw then
                            H.sp = {at = Yw, aim = Kw, k = sw, pad = true }; return H.sp;
                          end;
                        end;
                      end;table.insert(u[20].cleanup, function ()
                        if H.deck then
                          pcall(function ()
                            H.deck.CanCollide = H.dc0;
                          end);
                        end;
                      end); local function Tw(Xw, ww)
                        local Uw = u[8]; local rw, cw = Uw(), u[15]; local zw, Yw, tw = cw(), - 1; for sw, kw in ipairs(Cw(r.IsRod)) do
                          sw = z and z.TierOf(kw:GetAttribute("GearName")) or 0; if sw > Yw then
                            Yw, tw = sw, kw;
                          else
                          end;
                        end; if rw then
                          if zw then
                            if not (tw) then
                              return;
                            end;
                          else
                            return;
                          end;
                        else
                          return;
                        end;zw = u[1]; if tw.Parent ~= zw.Character then
                          pcall(rw.EquipTool, rw, tw); if not (Dw(0.3, ww)) then
                            return;
                          end;
                        end; if Xw.pad then
                          if H.deck then
                            H.deck.CanCollide = true;
                          end;
                        end;zw, cw = u[26], u[27];zw(cw(Xw.at, u[28](Xw.aim.X, Xw.at.Y, Xw.aim.Z))); local z, Yw, sw = Vw(), gw("Ui"), gw("Line"); local gw = Jw(Yw);Uw, cw = pcall(require, h.Shared.Flags.FishingFlags);n("RE/Fishing/Hold");rw, zw = os.clock(), false; while os.clock()- rw < z do
                          if not (ww()) then
                            if Yw then
                              pcall(Yw.ShowCharge, false);
                            end;gw();n("RE/Fishing/Cancel"); return;
                          end; local Vw, Jw = (os.clock()- rw- z + 0.25) / 0.2, u[1]; local kw, Kw = Jw.Character; if kw then
                            Jw = u[1];Kw = Jw.Character:FindFirstChild("Head");
                          else
                            Kw = kw;
                          end; if Yw then
                            if Vw >= 0 then
                              if Kw then
                                if zw then
                                else
                                  pcall(Yw.ShowCharge, true, Uw and cw.PerfectMin:Get() or 0.8, Uw and cw.PerfectMax:Get() or 0.95);zw = true;
                                end;kw = r.ChargeAt(z) * math.min(Vw, 1);pcall(Yw.SetCharge, kw, r.LuckText(r.LuckFor(kw)), r.IsPerfect(kw), Mw(Kw.Position));
                              else
                              end;
                            else
                            end;
                          else
                          end;kw = u[23];kw();
                        end;rw = u[1];Uw, zw = rw.Character; if Uw then
                          cw = u[1];zw = cw.Character:FindFirstChild("Head");
                        else
                          zw = Uw;
                        end; if Yw then
                          pcall(Yw.ShowCharge, false); if zw then
                            if r.IsPerfect(r.ChargeAt(z)) then
                              pcall(Yw.Perfect, Mw(zw.Position + u[28](0, 2.6, 0)));
                            end;
                          end;
                        end;cw = u[9];rw, zw, Uw = cw("RF/Fishing/Cast", z, Xw.aim); if type(zw) ~= "table" then
                          gw();H.fail = (H.fail or 0) + 1;H.sp = nil;cw = u[11];cw("Fishing: " .. tostring(Uw or "no answer"), "warn"); return;
                        end;H.fail = 0; local r = tw:FindFirstChild("RodTip", true); local Vw, Jw = r and r:IsA("Attachment") and r.WorldPosition; if Vw then
                          Jw = Vw;
                        else
                          Uw = nil;Uw, Jw = u[28], Xw.at + u[28](0, 4, 0);
                        end; local Mw, rw = false; if sw then
                          Mw, rw = pcall(sw.Spawn, r, Jw);
                        else
                        end;rw = Mw and rw; local Mw, tw, kw = rw or nil, true, false; if Mw then
                          task.spawn(function ()
                            pcall(sw.Fly, Mw, Jw, Xw.aim, 0.75, function ()
                              local Jw = tw; return Jw;
                            end); local Jw = os.clock(); while true do
                              local rw = tw and Mw.Parent; if not rw then
                                break;
                              end;pcall(kw and sw.Thrash or sw.Float, Mw, Xw.aim, kw and 1 or os.clock()- Jw, 0);task.wait(kw and 0.06 or nil);
                            end;
                          end);
                        end; local function Jw(Xw)
                          tw = false; if Mw then
                            task.spawn(function ()
                              pcall(sw.Return, Mw, r, 0.3);Mw:Destroy();
                            end);
                          end;task.delay(Xw and 3 or 0.8, gw);
                        end; if not (Dw(tonumber(zw.Wait) or 4, ww)) then
                          n("RE/Fishing/Cancel", zw.Id);Jw(); return;
                        end; if zw.Mode == "Nothing" or zw.Mode == "Hint" or zw.Mode == "Quest" or zw.Mode == "GhostFish" then
                          n("RE/Fishing/Cancel", zw.Id);Jw();Vw = u[11];Vw("Nothing bit this time"); return Dw(1.05, ww);
                        end;kw = true;Uw, Vw, z = 0.9 + math.random() * 0.4, os.clock(), false; while os.clock()- Vw < Uw do
                          if not (ww()) then
                            if Yw then
                              pcall(Yw.ShowReel, false);
                            end;n("RE/Fishing/Cancel", zw.Id);Jw(); return;
                          end;cw = math.min((os.clock()- Vw- Uw + 0.3) / 0.3, 1); if Yw then
                            if cw >= 0 then
                              if z then
                              else
                                pcall(Yw.ShowReel, true, "Click Fast!");z = true;
                              end;pcall(Yw.SetReel, cw, math.floor(cw * 16), "Click Fast!");pcall(Yw.PunchReel);
                            else
                            end;
                          else
                          end; local r = u[23];r();
                        end; if Yw then
                          pcall(Yw.ShowReel, false);
                        end;Vw = u[9]; local r, r, gw = Vw("RF/Fishing/Reel", zw.Id, "Caught", math.ceil((0.7 + 0.3 * Uw) / 0.075) + 2);Uw = r and type(gw) == "table"; if not Uw then
                          cw = u[11];cw("The fish got away", "warn");
                        end; if Uw then
                          Ew(gw);H.n = (H.n or 0) + 1;z = u[11];z(("Caught %s x%s"):format(tostring(gw.DisplayName), tostring(gw.Amount or 1)), "ok"); if Yw then
                            task.spawn(pcall, Yw.Reveal, gw, 2.6);
                          end;
                        end;Jw(Uw); return Dw(1.05, ww);
                      end; local r = u[20];r.lagoonGate = function (r, z)
                        while H.tripBusy() do
                          if not (z()) then
                            return false;
                          end; local gw = u[23];gw();
                        end; if r == uw then
                          return true;
                        elseif not (Fw()) then
                          return true;
                        end; if r.name == "Steal" then
                          local r = u[20];r.lagoonSteal = true;
                        end; return H.leave(z);
                      end; local function r()
                        if nw() then
                          if Ww() then
                            if Fw() then
                              local z = u[21]; if z() then
                                return;
                              end;
                            elseif t() > 0 then
                              local z = u[21]; if z() then
                                return;
                              end;
                            else
                              return;
                            end;
                          else
                            return;
                          end;
                        else
                          return;
                        end; if not (iw()) then
                          local z = u[25]; return z.alRod and s and "rod" or nil;
                        end; local z = u[25]; if not (z.fish) then
                          if not (X()) then
                            return;
                          end;
                        end;z = u[67]; local gw = z(); if bw() then
                          if not (Fw()) then
                            if s then
                              if ((gw and gw.FishingMastery or {}).Caught or 0) >= Bw("FishRequired", 20) then
                                local gw, Ew = os.clock() > (H.enterNo or 0); if gw then
                                  z = u[20];Ew = not z.better(uw);
                                else
                                  Ew = gw;
                                end; return Ew and "enter" or nil;
                              end;
                            end;
                          end;
                        end;z = Iw(); if not z then
                          if Fw() then
                            if bw() then
                              return "load";
                            end;
                          end;
                        end; return z;
                      end;uw.on = function ()
                        local z = u[25]; local gw, Ew = z.fish; if gw then
                          Ew = gw;
                        else
                          z = u[25];Ew = z.alRod;
                        end;z = nil; if Ew then
                          z = Ew;
                        else
                          gw = u[25];z = gw.alEclipse;
                        end; return z and (nw());
                      end;uw.ready = function ()
                        local z, gw = Pw(), u[20]; local Ew, Vw = gw.rank or {}, X(); if z and z ~= "fish" and not Vw then
                          return false;
                        elseif os.clock() <= (H.retry or 0) then
                          return false;
                        elseif r() == nil then
                          return false;
                        end; if Vw then
                          return Ew.Eclipse or (Ew.Steal or 1) + 0.1;
                        end; return z == "fish" and math.min(Ew.Fish or 12, (Ew.Treadmill or 9)- 0.5) or true;
                      end;uw.want = function ()
                        return r();
                      end;uw.run = function (r, z)
                        local uw = u[20];uw.lagoonSteal = nil; local function gw()
                          local Ew = Pw(); return z() and ((if Ew then Ew == "fish" else not Ew) or X() ~= nil);
                        end; if r == "rod" then
                          uw = s.Ferryman(); if uw then
                            if C(uw:GetPivot().Position, gw, 8) then
                              if not (Dw(0.6, gw)) then
                                return;
                              end;
                            else
                              return;
                            end;
                          else
                            return;
                          end;n("RE/AlienLagoon/MetFerryman");Dw(2, gw); local X = u[11];X(iw() and "Got the Alien Rod" or "The Ferryman gave no rod yet", iw() and "ok" or "warn"); return true;
                        end; if r == "enter" then
                          local X = gw; local function z()
                            return X() and (Fw() or t() > 0);
                          end;uw = workspace.World.Build:FindFirstChild("AlienBiomeZone"); local Ew = uw and (uw:FindFirstChild("LagoonFerry")); local Vw, Jw = Ew and (Ew:FindFirstChild("Landing")), s.Boat and s.Boat(); if Vw then
                            if not (Jw) then
                              return;
                            end;
                          else
                            return;
                          end; local s, s, Mw, Xw, ww = u[28], Vw.Position + u[28](0, 3, 0), Jw:GetPivot().Position, {[Enum.HumanoidStateType.Ragdoll] = 1, [Enum.HumanoidStateType.FallingDown] = 1, [Enum.HumanoidStateType.Physics] = 1}, u[28]; local bw = s:Lerp(ww(Mw.X, s.Y, Mw.Z), 0.6); local function Uw()
                            local rw = u[15]; local cw = rw();rw = nil; if cw then
                              local zw = u[28];rw = zw(cw.Position.X- bw.X, 0, cw.Position.Z- bw.Z).Magnitude;
                            else
                              rw = cw;
                            end; if rw then
                              if rw > 3 then
                                if rw < 100 then
                                  local zw = u[33];cw.AssemblyLinearVelocity = zw; local zw, Yw = u[26], u[27];zw(Yw(bw) * cw.CFrame.Rotation);
                                end;
                              end;
                            end; return rw;
                          end; local function rw(cw)
                            local zw = os.clock() + cw; while os.clock() < zw do
                              if not (z()) then
                                return false;
                              end;Uw();cw = u[23];cw();
                            end; return true;
                          end;Ew, Mw = false; for cw = 1, 20, 1 do
                            Jw = Uw(); if Jw then
                              if Jw >= 100 then
                                if not (C(bw, z, 2)) then
                                  return;
                                end;
                              end;
                            elseif not (C(bw, z, 2)) then
                              return;
                            end;s = os.clock() + 4; while os.clock() < s do
                              Vw = u[8];ww = Vw(); if ww then
                                if not (ww.PlatformStand) then
                                  if not (Xw[ww:GetState()]) then
                                    break;
                                  end;
                                end;
                              end; if not (z()) then
                                return;
                              end;Uw();cw = u[23];cw();
                            end; local s, s = u[1], tonumber(u[1]:GetAttribute("RagdollEndTime")); while s and i() < s + 0.3 do
                              if not (z()) then
                                return;
                              end;Uw(); local z = u[23];z();
                            end;s = u[9]; local z, z, Vw = s("RF/AlienLagoon/Request"); if z == "Enter" then
                              H.ownTrip, H.trip = {k = "Enter", at = os.clock()}, {k = "Enter", at = os.clock()};Ew = true; break;
                            end;Mw = Vw or z; if z ~= "TooFar" then
                              if z ~= "Busy" then
                                if not (tostring(Vw):lower():find("recover")) then
                                  H.enterNo = os.clock() + 5;s = u[11];s("Lagoon: " .. tostring(Mw), "warn"); return true;
                                end;
                              end;
                            end; if not (rw(1)) then
                              return;
                            end;
                          end; if not Ew then
                            H.enterNo = os.clock() + 2;ww = u[11];ww("Lagoon: " .. tostring(Mw or "no answer") .. ", trying again", "warn"); return true;
                          end; while H.tripBusy() do
                            if not (X()) then
                              return;
                            end;Mw = u[23];Mw();
                          end; if not (Fw()) then
                            H.enterNo = os.clock() + 3;
                          end; return true;
                        end; if r == "load" then
                          H.ld = (H.ld or 0) + 1;uw = u[11];uw("Waiting for the Alien Lagoon map to load"); local X = os.clock() + 6; while os.clock() < X and (Fw()) and not Iw() do
                            if not (Dw(0.25, gw)) then
                              return;
                            end;
                          end; if not (Iw()) then
                            if H.ld >= 10 then
                              H.ld, H.retry = 0, os.clock() + 60;X = u[11];X("No fishing spot in the Lagoon, retry in 60 s", "warn");
                            end;
                          end; return true;
                        end;H.ld = 0; if not (C(r.at, gw, 4)) then
                          return;
                        end; for X = 1, 25, 1 do
                          uw = gw(); local z, s = not uw; if uw then
                            X = Fw();s = if X then not X else
                              t() <= 0;
                            else
                              s = z;
                            end; if s then
                              break;
                            elseif Iw() ~= r then
                              break;
                            end; if not (vw(gw)) then
                              break;
                            end;X, s = os.clock(), Tw(r, gw); if s then
                              H.cyc = math.max(os.clock()- X, (H.cyc or 0) * 0.9);
                            end; if not s then
                              z = H.fail; if z then
                                if z >= 3 then
                                  H.retry = os.clock() + 60;X = u[11];X("Fishing stopped: 3 casts failed, retry in 60 s", "warn"); break;
                                end;
                              end;
                            end;
                          end; if H.deck then
                            H.deck.CanCollide = H.dc0;
                          end; return true;
                        end; local function X()
                          if not (k) then
                            return {};
                          end; local r = u[67]; local z, s = r(), {};pcall(function ()
                            for r, uw in next, k.SocketedOf(z) or {}, nil do
                              s[type(r) == "number" and uw or r] = true;
                            end;
                          end); return Cw(function (r)
                            return r:GetAttribute("ItemType") == k.ItemType and not s[r:GetAttribute(k.Attributes.Relic)];
                          end);
                        end;Gw.on = function ()
                          local r = u[25]; return r.alRelic and nw() and k ~= nil;
                        end; local function r()
                          local z = k.Gate(); local s = z and (z:FindFirstChild("DoorAnchor")); return s and s:IsA("BasePart") and s.Position or nil;
                        end;Gw.ready = function ()
                          local z, s = os.clock() > (H.relicNo or 0); if z then
                            local uw = u[21];s = not uw();
                          else
                            s = z;
                          end; return s and #X() > 0 and t() > 15 and r() ~= nil;
                        end;Gw.want = function ()
                          return Gw.ready() and r() or nil;
                        end;Gw.run = function (r, z)
                          if not (C(r, z, 6)) then
                            return;
                          end;r = u[8]; local C, s, uw, Gw = r(), ipairs, table.pack(X()), false; for X, gw in s(vm_unpack(uw)) do
                            if z() then
                              if not (C) then
                                return;
                              end;
                            else
                              return;
                            end;pcall(C.EquipTool, C, gw);r = os.clock() + 1.5; while true do
                              local C, s = gw.Parent, u[1];X = C ~= u[1].Character; if not (X and os.clock() < r) then
                                break;
                              end; if not (z()) then
                                return;
                              end;C = u[23];C();
                            end; if not (Dw(0.3, z)) then
                              return;
                            end; local C, r, s; for uw = 1, 2, 1 do
                              X = u[9]; local uw, uw, Tw, Cw = X("RF/AlienGate/Socket");C = uw == true; if C then
                                r, s = Tw, Cw; break;
                              elseif not (Dw(1.5, z)) then
                                r, s = Tw, Cw; break;
                              end;r, s = Tw, Cw;
                            end;Gw = Gw or C;gw = u[11];gw(C and ("Relic placed (%s/%d)"):format(tostring(s or "?"), #k.Sockets) or "Relic was not accepted: " .. tostring(r or "no reason"), C and "ok" or "warn"); if not (Dw(2.2, z)) then
                              return;
                            end;
                          end; if not (Gw) then
                            H.relicNo = os.clock() + 120;
                          end; return true;
                        end; local C = Hw({name = "AlienInfo", gap = 1});C.on = function ()
                          local X = u[25]; local r, z = X.fish; if r then
                            z = r;
                          else
                            X = u[25];z = X.alRod;
                          end;X = nil; if z then
                            X = z;
                          else
                            r = u[25];X = r.alClaim;
                          end;z = nil; if X then
                            z = X;
                          else
                            r = u[25];z = r.alTrade;
                          end;r = nil; if z then
                            r = z;
                          else
                            X = u[25];r = X.alRelic;
                          end;z = nil; if r then
                            z = r;
                          else
                            X = u[25];z = X.rot;
                          end;X = nil; if z then
                            X = z;
                          else
                            r = u[25];X = r.alEclipse;
                          end; return X == true;
                        end;C.fn = function ()
                          local C, X, r = Pw(), {fish = "Fishing", tundra = "Tundra Frost Hearts", tread = "Treadmill"}, u[25];mw(C and X[C] .. (H.left and " " .. F(H.left) or "") .. (H.nx and H.nx ~= X[C] and " | next " .. H.nx or "") .. (H.skip and " | skipped " .. H.skip or "") or (r.rot and not C and (H.skip and "Nothing to rotate: " .. H.skip .. " cannot run" or "Pick tasks to rotate") or "Off"));X = u[67]; local z = X(); if not (z and (nw())) then
                            return Sw(nw() and "Loading" or "Alien biome is closed");
                          end;X, r = z.FishingMastery or {}, z.AlienLagoon or {};C = tostring(r.VoidPearls) .. "/" .. tostring(r.MutationConsumables); if C ~= H.hs then
                            H.hs = C; if H.onLog then
                              H.onLog(ow());
                            end;
                          end;C = u[25]; if C.alClaim and O and O.IsOpen(workspace:GetServerTimeNow()) then
                            local s, uw = ipairs, O.Milestones; for Gw, Dw in s(uw) do
                              if (X.Caught or 0) >= Dw.Fish then
                                if not ((X.ClaimedMilestoneIds or {})[Dw.Id]) then
                                  Gw = u[9]; if Gw("RF/Fishing/AskClaimMastery", Dw.Id) then
                                    local s = u[11];s("Mastery reward " .. Dw.Id, "ok");
                                  end; break;
                                end;
                              end;
                            end;
                          end;C = u[25]; if C.alTrade then
                            if (r.VoidPearls or 0) >= Bw("TradePearlCost", 1750) then
                              if os.clock() > (H.tradeAt or 0) then
                                local s = u[9]; local uw, uw, Gw = s("RF/AlienLagoon/Trade");H.tradeAt = os.clock() + (uw and 2 or 60);s = u[11];s(uw and "Traded pearls for Dark Matter" or "Pearl trade: " .. tostring(Gw), uw and "ok" or "warn");
                              end;
                            end;
                          end; local s = 0;pcall(function ()
                            s = k.PlacedCount(z);
                          end);C = Ww(); local Ww, uw = if C then not C else ("Need 250B Speed (%s)"):format(P(z.SpeedPower or 0)); if Ww then
                            uw = Ww;
                          else
                            r = iw();uw = if r then not r else
                              "No Alien Rod yet";
                            end;r = nil; if uw then
                              r = uw;
                            else
                              C = u[25];r = C.fish and pw() == "Alien Lagoon" and not Fw() and (X.Caught or 0) < Bw("FishRequired", 20) and ("Catch %d fish to open the Lagoon"):format(Bw("FishRequired", 20));
                            end;uw = nil; for z, z in ipairs(O and O.Milestones or {}) do
                              if (X.Caught or 0) < z.Fish then
                                uw = z.Fish; break;
                              end;
                            end;Ww = s .. "/" .. (k and #k.Sockets or 7);H.caught = X.Caught or 0;H.placed = s;C = nil; local H = u[25]; if H.alEclipse then
                              if ew then
                                local z, s = pcall(ew.ScheduledWindow, i()); if z then
                                  if type(s) == "table" then
                                    if i() >= (tonumber(s.EndsAt) or 0) then
                                      z, s = pcall(ew.ScheduledWindow, (tonumber(s.StartsAt) or i()) + 1800);
                                    else
                                    end;
                                  else
                                  end;
                                else
                                end;C = if z then if type(s) == "table" then
                                  i() < (tonumber(s.StartsAt) or 0) and "Eclipse in " .. F(s.StartsAt- i()) or "Eclipse " .. F(math.max((tonumber(s.EndsAt) or 0)- i(), 0)) .. " left"
                                else
                                  C
                                else
                                  C;
                                else
                                end; else
                                end;H = nil; if r then
                                  H = r;
                                else
                                  local r, z = X.Caught or 0, C and "  |  " .. C or uw and "  |  Next reward " .. uw;H = ("Fish %d  |  Relics %s%s"):format(r, Ww, z or "");
                                end;Sw(H);
                              end;
                            end);

      D("44_tundra#1", function ()
        local function H()
          local C = workspace:FindFirstChild("FrozenCrossing"); return C and (C:FindFirstChild("Map"));
        end; local function C()
          local X = H(); local r = X and (X:FindFirstChild("State")); return r and (r:GetAttribute("Phase"));
        end; local function X()
          local r = H(); return r and (r:FindFirstChild("Markers", true));
        end; local r = Hw({name = "Crossing", mover = true, gap = 0.25, pri = - 1, urgent = true, ev = function ()
          return true;
        end }); local z = hw["Frozen Crossing"]; local s = d("fc", z:Text("Frozen Crossing Status", "Off"));R(z, "Auto Frozen Crossing", "fc", false, function (k)
          if not (k) then
            yw(r);
          end;
        end, "Flies the course checkpoint to checkpoint, reward Sleet Colossus"); local function k()
          local d = u[1]; local O, Ww = d:GetAttribute("FCInEvent") == true; if O then
            d = nil;d, Ww = u[1], (tonumber(u[1]:GetAttribute("FCFinished")) or 0) == 0;
          else
            Ww = O;
          end; return Ww;
        end;r.on = function ()
          local d = u[25]; if not (d.fc) then
            s("Off"); return false;
          end; if not (H()) then
            s("Waiting for Frozen Crossing"); return false;
          end; if not (k()) then
            local H, H, k = u[1], (tonumber(u[1]:GetAttribute("FCFinished")) or 0) > 0; if H then
              d = nil;d, k = u[1], "Finished #" .. tostring(u[1]:GetAttribute("FCPlace") or "?");
            else
              k = H;
            end;s(k or "Frozen Crossing is on, waiting to be let in"); return false;
          end; return C() == "Run";
        end;r.want = function ()
          return X() ~= nil;
        end; local function H(C, X, k)
          local d = u[15]; local O = d(); if not (O) then
            return false;
          end; local Ww, uw, Gw = O.Position, os.clock(), u[8];O = Gw(); if O then
            O.PlatformStand = true;
          end; while k() do
            d, Gw, O = math.min((os.clock()- uw) / X, 1), u[26], u[27];Gw(O(Ww:Lerp(C, d), C + u[28](0, 0, - 1))); if d >= 1 then
              break;
            end; local C = u[23];C();
          end; return k();
        end; local function C(X, k, d, O)
          local Ww = os.clock(); while O() and os.clock()- Ww < k and not d() do
            local k, O = u[26], u[27];k(O(X));O = u[23];O();
          end; return d();
        end;r.run = function (X, k)
          local d, O = X:FindFirstChild("Checkpoints"), X:FindFirstChild("Finish"); if d then
            if not (O) then
              return;
            end;
          else
            return;
          end; local Ww, uw, uw = #d:GetChildren(), u[1], (tonumber(u[1]:GetAttribute("FCCheckpoint")) or 0) + 1; for Gw = uw, Ww, 1 do
            X = d:FindFirstChild(tostring(Gw)); if X then
              if not (X:IsA("BasePart")) then
                return;
              end;
            else
              return;
            end;s(("Checkpoint %d / %d"):format(Gw, Ww)); if not (H(X.Position, 3, k)) then
              return;
            end; if not (C(X.Position, 2.5, function ()
              local X, X = u[1], tonumber(u[1]:GetAttribute("FCCheckpoint")) or 0; return X >= Gw;
            end, k)) then
              s("Checkpoint " .. Gw .. " not counted, retrying"); return;
            end;
          end;s("Going to the finish"); if not (H(O.Position, 3, k)) then
            return;
          end;C(O.Position, 4, function ()
            local H, H = u[1], tonumber(u[1]:GetAttribute("FCFinished")) or 0; return H > 0;
          end, k);d = u[8];O = d(); if O then
            O.PlatformStand = false;
          end;s("Finished #" .. tostring(u[1]:GetAttribute("FCPlace") or "?")); return true;
        end; local function H(C, X)
          local s = os.clock() + C; while os.clock() < s do
            if not (X()) then
              return false;
            end;C = u[23];C();
          end; return true;
        end; local C = (function (X)
          local s = h; for k in X:gmatch("[^.]+") do
            s = s and (s:FindFirstChild(k));
          end; local X, k = pcall(require, s); return X and k or nil;
        end)("Data.AbandonedLaboratory"); local X = Hw({name = "Lab", mover = true, gap = 1, pri = 2});z = hw.Tundra; local function s()
        end; local function k()
          local d = u[67]; local O = d(); return type(O) == "table" and type(O.AbandonedLaboratory) == "table" and O.AbandonedLaboratory or {};
        end; local function d()
          local O = u[54]; return O("Build", "AbandonedLaboratory");
        end; local function O()
          local Ww = u[1]; return Ww:GetAttribute("InAbandonedLab") == true;
        end; local function Ww(...)
          local uw, Gw = {...}, (d()); for Dw, Dw in ipairs(uw) do
            Gw = Gw and (Gw:FindFirstChild(Dw));
          end; return Gw and (Gw:FindFirstChildWhichIsA("ProximityPrompt", true));
        end; local function uw(Gw)
          local Dw = Gw and Gw.Parent; return Dw and (Dw:IsA("Attachment") and Dw.WorldPosition or Dw:IsA("BasePart") and Dw.Position);
        end;X.on = function ()
          local Gw = u[25]; if not (Gw.lab) then
            s("Off"); return false;
          end; if C then
            if pcall(C.Live) then
              if not (C.Live()) then
                s("The lab is not open yet"); return false;
              end;
            else
              s("The lab is not open yet"); return false;
            end;
          else
            s("The lab is not open yet"); return false;
          end; if k().Corebreaker then
            s("Done, Cryo Drill unlocked"); return false;
          end; return t() > 0 or O();
        end;X.want = function ()
          return d() ~= nil;
        end; local function C(d, Gw)
          local Dw = u[9]; local Sw, Sw = Dw("RF/AbandonedLaboratory/Ask", d, Gw); return Sw == true;
        end; local function d(Gw, Dw, Sw, mw)
          local gw = uw(Gw); if not (gw) then
            return false;
          end; local Gw, Tw, nw = u[26], u[27], u[28];Gw(Tw(gw + nw(0, 1, 3))); if not (H(0.4, mw)) then
            return false;
          end; for Gw = 1, 3, 1 do
            if C(Dw, Sw) then
              return true;
            end; if not (H(0.8, mw)) then
              return false;
            end;
          end; return false;
        end; local C = u[20];C.labGate = function (C)
          return C == X or not O();
        end;X.run = function (C, Gw)
          if not (O()) then
            local Dw = Ww("TeleportFrom");C = uw(Dw); if not C then
              s("Lab entrance not found"); return;
            end;s("Going to the lab entrance"); local uw = u[15]; local Sw = uw(); if Sw then
              uw = u[16]; if uw(Sw.Position) then
                local mw = u[17]; if not (mw(Gw, "Abandoned Lab")) then
                  return;
                end;
              end;
            end;uw = u[15];Sw = uw(); if Sw then
              if (Sw.Position- C).Magnitude > 300 then
                uw = u[28];Aw(C + uw(0, 3, 0), Gw);
              end;
            end; local uw, Sw, mw = u[26], u[27], u[28];uw(Sw(C + mw(0, 3, 0)));uw = os.clock() + 8; while Gw() and not O() and os.clock() < uw do
              if fireproximityprompt then
                pcall(function ()
                  Dw.HoldDuration = 0;fireproximityprompt(Dw);
                end);
              end;H(0.6, Gw);
            end; if not (O()) then
              s("Could not enter the lab, trying again"); return;
            end;H(1.5, Gw);
          end; if not (k().CoreTaken) then
            s("Inspecting the robot"); if not (d(Ww("Quest", "Robot"), "Robot", nil, Gw)) then
              s("Robot step failed"); return;
            end;
          end; if not (k().CodeCracked) then
            s("Entering the computer code"); local C = workspace:GetAttribute("AbandonedLabCode"); if type(C) ~= "string" then
              s("Code step failed"); return;
            elseif not (d(Ww("Quest", "Computer"), "Code", C, Gw)) then
              s("Code step failed"); return;
            end;
          end; if not (k().RecordingWatched) then
            s("Watching the recording");pcall(function ()
              require(h.Controllers.Game.AbandonedLaboratoryController.Tape).Play(require(h.Client.GUI).AbandonedLaboratoryUI(), function ()
              end);
            end); if H(9, Gw) then
              if not (d(Ww("Quest", "Computer"), "Recording", nil, Gw)) then
                s("Recording step failed"); return;
              end;
            else
              s("Recording step failed"); return;
            end;
          end; if not (k().ShelfOpened) then
            s("Searching the bookshelf"); if not (d(Ww("Quest", "Bookshelf"), "Shelf", nil, Gw)) then
              s("Bookshelf step failed"); return;
            end;H(2.5, Gw);
          end;s("Taking the Cryo Drill"); if not (d(Ww("Quest", "Compartment", "Pedestal"), "Drill", nil, Gw)) then
            s("Drill step failed"); return;
          end;pcall(function ()
            local H = require(h.Client.GUI).AbandonedLaboratoryUI():FindFirstChild("TapeRecording"); if H then
              H.Visible = false;
            end;
          end);s("Done, Cryo Drill unlocked"); return true;
        end; local H, C = pcall(require, h.Shared.Util.TundraBoss); local s; if H then
          s = C;
        else
          C = nil;s = C;
        end; local C = Hw({name = "Tundra", mover = true, gap = 0.5, pri = 2.5}); local k = Hw({name = "TundraForge", mover = true, gap = 1, pri = 2.6}); local d, O, Ww, uw = Hw({name = "TundraThaw", mover = true, gap = 0.5, pri = 2.5}), {"Special Frostbound (+1 Frost Heart)", "Big Frostbound (+2-3 Arctic)", "Small Frostbound (+1-2 Arctic)"}, {Frost = {"Arctic Mutation", "Whiteout Ryu", "Frost Base Skin", "Ice Blade"}, BlackIce = {"Frostbite Mutation", "Blackglass Wyvern", "Shadow Base Skin", "Obsidian Axe"}, Aurora = {"Aurora Mutation", "Borealis Hydra", "Tide Base Skin", "Dragon Axe"}}, {Frost = "Arctic", BlackIce = "Frostbite", Aurora = "Aurora"}; local function Gw(Dw)
          local Sw, mw = pcall(require, h.Shared.Util.TundraKit); for gw, Tw in next, Sw and Ww or {}, nil do
            local Sw = table.find(Tw, Dw); if Sw then
              local Dw, Tw = pcall(mw.ForgeItems, gw); return Dw and Tw[({"Mutation", "Egg", "BaseSkin", "Weapon"})[Sw]], gw;
            end;
          end;
        end; local function Dw(Sw)
          local mw = Gw(Sw); return mw and mw.Icon;
        end; local function Sw(mw)
          local gw, Tw = Gw(mw); return gw and ("%d %s Fragments"):format(tonumber(gw.Price) or 0, uw[Tw]);
        end; local uw = {Arctic = "rbxassetid://131777461113935", Frostbite = "rbxassetid://132101056152404", Aurora = "rbxassetid://82177152167933"}; local function Gw(mw)
          local gw = require(h.Shared.Flags.TundraBossFlags).SnowflakeExchangeCosts:Get()[({Arctic = "Frost", Frostbite = "BlackIce", Aurora = "Aurora"})[mw]]; return gw and (("%d Snowflakes = 1 Fragment"):format(gw));
        end; local function mw(gw, Tw, nw, Bw, ...)
          local iw, Cw = N(Bw, Dw, Sw); return Cw(a(gw, Tw, nw, iw, {Bw[1]}, nil, true, ...));
        end; local Dw, Sw, gw = {"Arctic", "Frostbite", "Aurora"}, {{"Frost Hearts", "rbxassetid://113164218087736", "#9EE7FF"}, {"Snowflakes", "rbxassetid://138991301048894", "#FFFFFF"}, {"Arctic", "rbxassetid://131777461113935", "#7FD8FF"}, {"Frostbite", "rbxassetid://132101056152404", "#6C8CFF"}, {"Aurora", "rbxassetid://82177152167933", "#C59BFF"}, {"Dragons", "rbxassetid://93513326664004", "#FFE066"}}, {};vm_append(gw, 0, Sw[2], Sw[3], Sw[4], Sw[5]); local Tw, nw = "Off", {texts = {}, shown = {}};z:Surface({Name = "Tundra Counters", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 4.4, MaxLines = 4.4, AutoHeight = true, BackgroundTransparency = 0.35, TextColor = Color3.fromRGB(255, 255, 255), TextStrokeTransparency = 0.6}, Build = function (Bw)
          nw.st = Bw:Text({X = 0.7, Y = 0.2, Width = 1, Height = 1.5, Scale = 1.35, Wrap = false, Text = Tw, Color = "#FFFFFF", TextStrokeTransparency = 0.6}); local iw, Cw = {}, 24; for Fw, Ew in ipairs(gw) do
            iw[Fw] = Bw:Image({X = 0.7, Y = 1.95, Width = 2, Height = 2, Image = Ew[2], BackgroundTransparency = 1});nw.texts[Ew[1]] = Bw:Text({X = 2.9, Y = 2.15, Width = 2.5, Height = 1.6, Scale = 1.35, Wrap = false, Text = "0", Color = Ew[3], TextStrokeTransparency = 0.6});
          end;Bw:SetContentLines(4.4); function nw.lay()
            local Fw, Ew = {}, 0; for Vw, Jw in ipairs(gw) do
              Fw[Vw] = 2.3 + #(nw.shown[Jw[1]] or "0") * 0.75;Ew += Fw[Vw];
            end; local Vw, Jw = math.max(0.3, (Cw- 1.4- Ew) / (#gw- 1)), 0.7; for Ew, ow in ipairs(gw) do
              iw[Ew].Set({X = Jw}); local gw, iw = nw.texts, ow[1]; local ow, Pw = gw[iw].Set, {X = Jw + 2.25};Pw.Width = Fw[Ew]- 2.25 + 0.4;ow(Pw);Jw += Fw[Ew] + Vw;
            end;
          end; local gw;Bw:OnResize(function (Bw, Bw, iw)
            if Bw ~= gw then
              gw = Bw;Cw = Bw / math.max(iw, 1);nw.lay();
            end;
          end);
        end }); local function gw(Bw)
          Tw = Bw;l("tb", function ()
            if nw.st then
              nw.st.Set({Text = Bw});
            end;
          end);
        end;H = u[20];H.tbF = R(z, "Auto Farm Frostbound", "tbFarm", false, function (Tw)
          if not (Tw) then
            yw(C);
          end;
        end);H = u[20];H.tbT = R(z, "Auto Tundra Boss", "tb", false, function (Tw)
          if not (Tw) then
            yw(C);
          end;
        end);R(z, "Auto Join Tundra Boss", "tbJoin", false, function (Tw)
          if not (Tw) then
            yw(C);
          end;
        end, "Joins the fight when someone in your server summons the Tundra Boss");Sw = u[20]; local Tw = Sw.wpick(z, "tbW", "TundraWeaponsOff");R(z, "Combine Spears", "tbMix", false);_(z, "Tween Speed", "tbSpd", 100, 700, 400, nil, 10);R(z, "Teleport", "tbTp", false);a(z, "Frostbound To Hit", "tbMobs", O, O, nil, true).Icons = {[O[1]] = "rbxassetid://113164218087736", [O[2]] = "rbxassetid://131777461113935", [O[3]] = "rbxassetid://131777461113935"};H = R(z, "Auto Forge", "tbForge", false);mw(z, "Arctic Forge", "tbFgA", Ww.Frost, nil, H);mw(z, "Frostbite Forge", "tbFgF", Ww.BlackIce, nil, H);mw(z, "Aurora Forge", "tbFgU", Ww.Aurora, nil, H);mw, Sw, H = R(z, "Auto Snowflake Exchange", "tbSnow", false), N(Dw, function (Bw)
          return uw[Bw];
        end, Gw);H(a(z, "Snowflakes To", "tbSnowM", Sw, {"Arctic"}, nil, true, nil, mw));R(z, "Auto Claim Dragon Pass", "tbPass", false);R(z, "Auto Abandoned Lab", "lab", false, function (uw)
          if not (uw) then
            yw(X);
          end;
        end);R(z, "Auto Unlock Frozen Frontier", "tbThaw", false, function (uw)
          if not (uw) then
            yw(d);
          end;
        end);z:Button("Combine With Fishing & Treadmill", "Open", function ()
          local z = u[20]; if z.rotOpt then
            local z = u[20];K:Goto(z.rotOpt);
          end;
        end); local function z()
          local uw = u[67]; local Sw = uw(); return type(Sw) == "table" and type(Sw.TundraBoss) == "table" and Sw.TundraBoss or {};
        end; local uw = Hw({name = "TundraInfo", gap = 1, info = true });uw.on = function ()
          return jw("Event");
        end;uw.fn = function ()
          local uw = z(); local Sw, Bw, iw = type(uw.Fragments) == "table" and uw.Fragments or {}, type(uw.Defeats) == "table" and uw.Defeats or {}, {};iw["Frost Hearts"] = tostring(uw.FrostHearts or 0);iw.Snowflakes = P(uw.Snowflakes or 0);iw.Arctic = P(Sw.Frost or 0);iw.Frostbite = P(Sw.BlackIce or 0);iw.Aurora = P(Sw.Aurora or 0);iw.Dragons = tostring((Bw.Frost or 0) + (Bw.BlackIce or 0) + (Bw.Aurora or 0));l("tbCnt", function ()
            local uw; for Sw, Bw in next, nw.texts, nil do
              if nw.shown[Sw] ~= iw[Sw] then
                nw.shown[Sw] = iw[Sw];Bw.Set({Text = iw[Sw]});uw = true;
              else
              end;
            end; if uw then
              if nw.lay then
                nw.lay();
              end;
            end;
          end);
        end; local uw = G("CollectionService"); local function Sw(nw)
          local Bw = 0; for iw = 0, 2, 1 do
            Bw = if bit32.btest(nw.Podiums or 0, bit32.lshift(1, iw)) then Bw + 1 else Bw;
          end; return Bw;
        end; local function nw()
          local Bw = u[15]; local iw, Cw = Bw(), u[1]; return Cw:GetAttribute("TundraInFrontier") == true or iw ~= nil and s ~= nil and s.InFrontier(iw.Position);
        end; local Bw, iw, Cw, Fw = {}, 0, 0, u[39];mw = Fw:FindFirstChild("RE/TundraBoss/Fx"); if mw then
          L(mw.OnClientEvent, function (Fw, Ew)
            if Fw == "Shielded" then
              iw = os.clock() + 4; return;
            end; if Fw == "Hurt" then
              if type(Ew) == "table" then
                local Vw = u[1]; if Ew.By == Vw.UserId then
                  if Ew.Spear == false then
                    Cw = os.clock(); return;
                  end;
                end;
              end;
            end; if type(Ew) ~= "table" then
              return;
            elseif Ew.Id == nil then
              return;
            end; if Fw == "Spear" then
              if typeof(Ew.At) == "Vector3" then
                local Vw, Jw = Ew.Id, {at = Ew.At};Jw.exp, Bw[Vw] = tonumber(Ew.ExpiresAt) or i() + 25, Jw;
              elseif Fw == "Picked" then
                Bw[Ew.Id] = nil;
              end;
            elseif Fw == "Picked" then
              Bw[Ew.Id] = nil;
            end;
          end);
        end; local Fw, Ew = pcall(require, h.Shared.Util.TundraDragonAttacks); local Vw, Jw, ow = {}, {}, 4; local function Pw(Mw)
          return tonumber(Mw) or 0;
        end; local function Mw(Xw)
          local pw, ww = typeof(Xw) == "Vector3"; if pw then
            local ew = u[28];ww = ew(Xw.X, 0, Xw.Z);
          else
            ww = pw;
          end;pw = nil; if ww then
            pw = ww;
          else
            local ew = typeof(Xw) == "CFrame"; if ew then
              local vw = u[28];pw = vw(Xw.Position.X, 0, Xw.Position.Z);
            else
              pw = ew;
            end;
          end;ww = nil; if pw then
            ww = pw;
          else
            local pw = typeof(Xw) == "Vector2"; if pw then
              local ew = u[28];ww = ew(Xw.X, 0, Xw.Y);
            else
              ww = pw;
            end;
          end; return ww or nil;
        end; local function Xw(pw)
          local ww = typeof(pw) == "CFrame" and pw.LookVector or typeof(pw) == "Vector3" and pw or nil; if not (ww) then
            return nil;
          end;pw = u[28];ww = pw(ww.X, 0, ww.Z); return ww.Magnitude > 0.001 and ww.Unit or nil;
        end; local function pw(ww, ew, vw)
          local bw = u[28]; local Uw = bw(vw.X- ww.X, 0, vw.Z- ww.Z);ww, vw = Uw:Dot(ew), u[28];bw = table.pack(vw(0, 1, 0));vw = table.pack(ew:Cross(vm_unpack(bw))); return ww, Uw:Dot(vm_unpack(vw));
        end; if mw then
          L(mw.OnClientEvent, function (mw, ww)
            if type(ww) ~= "table" then
              return;
            end; if (mw == "Icicle" or mw == "AttackStep") and typeof(ww.At) == "Vector3" then
              Jw[#Jw + 1] = {at = Mw(ww.At), r = Pw(ww.Radius) > 0 and Pw(ww.Radius) or 14, t = Pw(ww.ImpactAt) > 0 and Pw(ww.ImpactAt) + 0.2 or i() + 2};
            elseif mw == "Attack" and ww.Seq ~= nil then
              Vw[ww.Seq] = {n = ww.Name, q = type(ww.Params) == "table" and ww.Params or {}, b = Pw(ww.StartsAt), e = Pw(ww.EndsAt) > 0 and Pw(ww.EndsAt) or Pw(ww.StartsAt) + 10};
            elseif mw == "AttackEnd" then
              if ww.Seq ~= nil then
                local mw = Vw[ww.Seq]; if mw then
                  mw.e = math.min(mw.e, i() + 0.3);
                end;
              end;
            end;
          end);
        end; local mw = {GlacierGates = function (ww, ew, vw)
          local bw, Uw, Iw = Mw(ww.Origin), Xw(ww.Forward), Pw(ww.Depth) > 0 and Pw(ww.Depth) or 18; if bw then
            if not (Uw) then
              return false;
            end;
          else
            return false;
          end; for rw, cw in ipairs(type(ww.Waves) == "table" and ww.Waves or {}) do
            rw = Pw(cw.EruptAt); if vw > rw- 0.6 and vw < rw + (Pw(ww.Stand) > 0 and Pw(ww.Stand) or 1.1) + 0.45 then
              local ww, vw = pw(bw, Uw, ew); for ew, ew in ipairs(type(cw.Rows) == "table" and cw.Rows or {}) do
                local bw, Uw, rw = Pw(ew[1] or ew.Along), Pw(ew[2] or ew.From), Pw(ew[3] or ew.To); if math.abs(ww- bw) <= Iw / 2 + ow then
                  if vw >= math.min(Uw, rw)- ow then
                    if vw <= math.max(Uw, rw) + ow then
                      return true;
                    end;
                  end;
                end;
              end;
            end;
          end; return false;
        end, Whiteout = function (ww, ew, vw)
          local bw, Uw = type(ww.Rocks) == "table" and ww.Rocks or {}, Pw(ww.RockRadius) > 0 and Pw(ww.RockRadius) or 15; if vw > Pw(ww.DropAt)- 0.2 and vw < Pw(ww.LandAt) + 0.3 then
            for Iw, rw in ipairs(bw) do
              Iw = Mw(rw); if Iw then
                if (ew- Iw).Magnitude <= Uw + ow then
                  return true;
                end;
              end;
            end;
          end; if vw >= Pw(ww.RedAt)- 0.3 and vw <= Pw(ww.ClearAt) + 0.2 then
            Uw = Mw(ww.Mouth); for vw, Iw in ipairs(bw) do
              vw = Mw(Iw); if Uw then
                if vw then
                  if Fw then
                    if Ew.InShadow(Uw, vw, (Pw(ww.RockHalf) > 0 and Pw(ww.RockHalf) or 13)- ow, Pw(ww.RockDepth) > 0 and Pw(ww.RockDepth) or 11, ew) then
                      return false;
                    end;
                  end;
                end;
              end;
            end; return true;
          end; return false;
        end, AvalancheDive = function (ww, ew, vw)
          local bw, Uw = Mw(ww.Center), Pw(ww.LandAt); if not (bw) then
            return false;
          end; local Iw = (ew- bw).Magnitude; if vw > Uw- 0.8 then
            if vw < Uw + 0.3 then
              if Iw <= Pw(ww.Radius) + ow then
                return true;
              end;
            end;
          end; return vw >= Uw and vw <= Pw(ww.SpinAt) + Pw(ww.SpinSeconds) + 0.2 and Iw <= (Pw(ww.CrackTo) > 0 and Pw(ww.CrackTo) or 135) + ow;
        end, SilentHead = function (ww, ew, vw)
          local bw, Uw = Mw(ww.Origin), Xw(ww.Forward); if bw then
            if not (Uw) then
              return false;
            end;
          else
            return false;
          end; local Iw, rw, cw = math.clamp(math.floor(Pw(ww.Lanes) > 0 and Pw(ww.Lanes) or 5), 1, 9), Pw(ww.Width) > 0 and Pw(ww.Width) or 36, Pw(ww.Length) > 0 and Pw(ww.Length) or 300; for zw, Yw in ipairs(type(ww.Volleys) == "table" and ww.Volleys or {}) do
            zw = Pw(Yw.FireAt); if vw > zw- 0.5 then
              if vw < zw + (Pw(ww.Fire) > 0 and Pw(ww.Fire) or 0.9) + 0.2 then
                local ww, vw = pw(bw, Uw, ew); if ww >= - ow then
                  if ww <= cw + ow then
                    if math.abs(vw) <= Iw * rw / 2 + ow then
                      if math.abs(vw- (Pw(Yw.Silent)- (Iw + 1) / 2) * rw) >= rw / 2- ow then
                        return true;
                      end;
                    end;
                  end;
                end;
              end;
            end;
          end; return false;
        end, AuroraCrossfire = function (ww, ew, vw)
          local bw, Uw, Iw = Mw(ww.Origin), Xw(ww.Forward), Pw(ww.FireAt); if bw then
            if Uw then
              if vw < Iw- 0.3 then
                return false;
              elseif vw > Iw + (Pw(ww.Sweep) > 0 and Pw(ww.Sweep) or 2.8) + 0.2 then
                return false;
              end;
            else
              return false;
            end;
          else
            return false;
          end;Iw = pw(bw, Uw, ew); return Iw > - ((Pw(ww.Width) > 0 and Pw(ww.Width) or 18) / 2 + ow) and Iw < (Pw(ww.Length) > 0 and Pw(ww.Length) or 320) + ow;
        end, NorthernLights = function (ww, ew, vw)
          local bw, Uw, Iw = Mw(ww.Origin), Xw(ww.Forward), type(ww.Ribbons) == "table" and ww.Ribbons or {}; local Xw = Pw(Iw.ActiveAt); if bw then
            if Uw then
              if vw < Xw- 0.3 then
                return false;
              elseif vw > Xw + (Pw(ww.Active) > 0 and Pw(ww.Active) or 4.2) + 0.2 then
                return false;
              end;
            else
              return false;
            end;
          else
            return false;
          end;vw, Xw = pw(bw, Uw, ew);ew = Pw(Iw.Spacing) * (math.max(Pw(Iw.Ribbons), 1)- 1) / 2 + Pw(Iw.Amp) + (Pw(ww.Width) > 0 and Pw(ww.Width) or 16) / 2 + ow; return vw >= - ow and vw <= (Pw(ww.Length) > 0 and Pw(ww.Length) or 300) + ow and math.abs(Xw) <= ew;
        end, FrostPulse = function (Xw, pw, ww)
          local ew = Mw(Xw.Center); if not (ew) then
            return false;
          end; local vw, bw, Uw, Iw = (pw- ew).Magnitude, Pw(Xw.Start) > 0 and Pw(Xw.Start) or 18, Pw(Xw.Width) > 0 and Pw(Xw.Width) or 5, Pw(Xw.Reach) > 0 and Pw(Xw.Reach) or 260; for pw, rw in ipairs(type(Xw.Rings) == "table" and Xw.Rings or {}) do
            ew = ww- Pw(rw.StartAt); if ew > - 0.5 then
              pw = bw + math.max(ew, 0) * (Pw(rw.Speed) > 0 and Pw(rw.Speed) or 45); if pw <= Iw then
                if math.abs(vw- pw) <= Uw / 2 + ow + 4 then
                  return true;
                end;
              end;
            end;
          end; return false;
        end, ShardRain = function (Xw, pw, ww)
          local ew = Pw(Xw.Radius) > 0 and Pw(Xw.Radius) or 10; for vw, bw in ipairs(type(Xw.Waves) == "table" and Xw.Waves or {}) do
            vw = Pw(bw.ImpactAt); if ww > vw- 1.4 and ww < vw + 0.2 then
              for Xw, ww in ipairs(type(bw.Cells) == "table" and bw.Cells or {}) do
                Xw = Mw(ww); if Xw then
                  if (pw- Xw).Magnitude <= ew + ow then
                    return true;
                  end;
                end;
              end;
            end;
          end; return false;
        end, IcePrison = function (Xw, pw, ww)
          if ww < Pw(Xw.SlamAt)- 0.3 then
            return false;
          elseif ww > Pw(Xw.DetonateAt) + 0.3 then
            return false;
          end; for ww, ew in ipairs(type(Xw.Prisons) == "table" and Xw.Prisons or {}) do
            ww = Mw(ew.Center); if ww then
              if (pw- ww).Magnitude <= Pw(ew.Radius) + ow then
                return true;
              end;
            end;
          end; return false;
        end, BlackIceBreath = function (Xw, pw, ww)
          local ew, vw = Mw(Xw.Center), Pw(Xw.SpinAt); if ew then
            if Fw then
              if ww < vw- 0.3 then
                return false;
              elseif ww > vw + Pw(Xw.Seconds) * math.max(Pw(Xw.Turns), 1) + 0.2 then
                return false;
              end;
            else
              return false;
            end;
          else
            return false;
          end; local Fw = pw- ew;ew, pw = Fw.Magnitude, math.atan2(Fw.Z, Fw.X); if ew < (Pw(Xw.MouthGap) > 0 and Pw(Xw.MouthGap) or 30)- ow then
            return false;
          end;Fw = {0, 0.5}; for Mw, Mw in ipairs(Fw) do
            local Fw, bw = pcall(Ew.BreathAngle, Pw(Xw.Base), Pw(Xw.Direction) ~= 0 and Pw(Xw.Direction) or 1, vw, Pw(Xw.Seconds), math.max(Pw(Xw.Turns), 1), ww + Mw); if Fw then
              if type(bw) == "number" then
                if math.cos(pw- bw) > 0 then
                  if ew * math.abs(math.sin(pw- bw)) <= (Pw(Xw.Width) > 0 and Pw(Xw.Width) or 9) / 2 + ow then
                    return true;
                  end;
                end;
              end;
            end;
          end; return false;
        end }; local function Fw(Ew)
          local Pw = i(); for Mw = #Jw, 1, - 1 do
            local Xw = Jw[Mw]; if Pw > Xw.t then
              table.remove(Jw, Mw);
            elseif (Ew- Xw.at).Magnitude <= Xw.r + ow then
              return true;
            end;
          end; for Jw, ow in next, Vw, nil do
            if Pw > ow.e + 1 then
              Vw[Jw] = nil;
            elseif Pw >= ow.b- 0.5 then
              if mw[ow.n] then
                local Vw, Jw = pcall(mw[ow.n], ow.q, Ew, Pw); if Vw then
                  if Jw then
                    return true;
                  end;
                end;
              end;
            end;
          end; return false;
        end; local function mw(...)
          n("RE/TundraBoss/Act", ...);
        end; local Ew = {}; local Vw = - 9; local function Jw()
          if os.clock()- Vw > 2 then
            Vw = os.clock(); local ow = u[9]; local Pw, Pw = ow("RF/TundraBoss/AskState");Ew = type(Pw) == "table" and Pw or {};
          end; local ow = Ew; return ow;
        end;H, Dw = setmetatable, {__mode = "k"}; local Ew = H({}, Dw); local function H(ow)
          local Pw = tonumber(ow:GetAttribute("Health")) or 0;Ew[ow] = math.max(Ew[ow] or 0, Pw); if Ew[ow] > 4 then
            return 3;
          end;Pw = s and s.MobHitbox and s.MobHitbox.Big; return Pw and (ow.Size- Pw).Magnitude < 1 and 2 or 1;
        end;Dw, Gw = setmetatable, {__mode = "k"}; local Ew = Dw({}, Gw); local function Gw(Dw)
          local ow = u[15]; local Pw, Mw, Xw, pw = ow(), Dw == "TundraFrostboundSwing", {}, 4; if Mw then
            ow = u[25]; for ww, ew in ipairs(ow.tbMobs or O) do
              ww = ({Special = 3, Big = 2, Small = 1})[tostring(ew):match("^%a+")]; if ww then
                Xw[ww] = true;pw = math.min(pw, ww);
              else
              end;
            end;
          else
          end; local O, ww; for ew, vw in ipairs(uw:GetTagged("BatAutoSwing")) do
            if vw.Name == Dw then
              if vw:IsA("BasePart") then
                if vw.Parent then
                  if (tonumber(vw:GetAttribute("Health")) or 1) > 0 then
                    if (Ew[vw] or 0) < os.clock() then
                      ow, ew = Pw and (vw.Position- Pw.Position).Magnitude or 0, Mw and H(vw) or 0;ow = if Mw then ow- (Xw[ew] and 3000000 or ew < pw and 1000000 or 0)- ew * 100000 else
                        ow; if O then
                          if ow < O then
                            O, ww = ow, vw;
                          else
                          end;
                        else
                          O, ww = ow, vw;
                        end;
                      else
                      end;
                    else
                    end;
                  else
                  end;
                else
                end;
              else
              end;
            end; return ww;
          end; local function H()
            local O = workspace:FindFirstChild("TundraBossClient"); local uw = O and (O:FindFirstChild("GemMeteor"));O = uw and (uw:FindFirstChild("Swing", true)); return O and O:IsA("BasePart") and O:HasTag("BatAutoSwing") and O or nil;
          end; local function O(uw)
            local Dw, ow, Pw = ipairs, {}, u[1];vm_append(ow, 0, Pw.Character, I()); for Pw, Pw in Dw(ow) do
              for Dw, Dw in ipairs(Pw and Pw:GetChildren() or {}) do
                if Dw:IsA("Tool") then
                  if Dw:GetAttribute("TundraItem") == uw then
                    return Dw;
                  end;
                end;
              end;
            end;
          end; local function uw(Dw)
            local ow, Pw = O(Dw), u[8];Dw = Pw(); if ow then
              if Dw then
                Pw = u[1]; if ow.Parent ~= Pw.Character then
                  pcall(Dw.UnequipTools, Dw);pcall(Dw.EquipTool, Dw, ow);
                end;
              end;
            end; return ow;
          end; local function Dw(ow, Pw)
            local Mw = os.clock() + ow; while os.clock() < Mw do
              if not (Pw()) then
                return false;
              end;ow = u[23];ow();
            end; return true;
          end; local function ow(Pw, Mw)
            local Xw = u[15]; local pw = Xw(); if pw then
              Xw = u[16]; if Xw(pw.Position) then
                local ww = u[17]; if not (ww(Mw, "Tundra Boss")) then
                  return false;
                end;
              end;
            end;Xw = u[15];pw = Xw(); if pw then
              if (pw.Position- Pw).Magnitude > 300 then
                Aw(Pw, Mw);
              end;
            end; local Xw, pw = u[26], u[27];Xw(pw(Pw)); return Mw();
          end; local Pw; local function Mw(Xw, pw)
            local ww = u[15]; local ew = ww(); if ew then
              if Xw then
                if (Xw- pw).Magnitude < 20 then
                  Pw = nil; return false;
                elseif (ew.Position- Xw).Magnitude > 2 then
                  Pw = nil; return false;
                end;
              else
                Pw = nil; return false;
              end;
            else
              Pw = nil; return false;
            end;Pw = Pw or os.clock(); if os.clock()- Pw < 8 then
              return false;
            end;Pw = nil;gw("Stuck in place, respawning");Xw = u[8];pw = Xw(); if pw then
              pw.Health = 0;
            end; return true;
          end; local function Pw(Xw, pw, ww)
            local ew = u[15]; local vw = ew(); local bw, Uw = vw and vw.Position, u[25]; if Uw.tbTp then
              if not (ww) then
                local Iw, rw, cw = u[26], u[27], u[28];Iw(rw(Xw, Xw + cw(0, 0, - 1)));cw = u[23];cw();cw = u[23];cw();Iw = Mw(bw, Xw); return if Iw then not Iw else
                  pw();
                end;
              end;Uw, ww = u[25], os.clock() + (vw and (vw.Position- Xw).Magnitude or 0) / math.min(u[25].tbSpd or 400, 700) + 3; while pw() and vw and (vw.Position- Xw).Magnitude > 3 and os.clock() < ww do
                local ww, Uw, Iw, rw, rw, rw = Xw- vw.Position, u[26], u[27], u[25], u[23], u[28];Uw(Iw(vw.Position + ww.Unit * math.min(ww.Magnitude, math.min(u[25].tbSpd or 400, 700) * math.min(u[23](), 0.1)), Xw + u[28](0, 0, - 1)));ww = u[15];vw = (ww());
              end;ew = Mw(bw, Xw); return if ew then not ew else pw();
            end; local function Mw(Xw, pw, ww, ew)
              local vw = os.clock(); while pw() and Xw.Parent and (tonumber(Xw:GetAttribute("Health")) or 1) > 0 and os.clock()- vw < (ew or 20) and not (ww and ww()) do
                local pw, pw, ww, ew = u[28], Xw.Position + u[28](0, Xw.Size.Y / 2 + 3, 0), u[26], u[27];ww(ew(pw, pw + Xw.CFrame.LookVector));Tw(true);pw = u[23];pw();
              end;
            end; local function Xw()
              local pw = workspace:GetAttribute("TundraFightPhase"); return pw ~= nil and pw ~= "Defeated" and pw ~= "Escaped";
            end; local function pw()
              local ww = u[25]; local ew, vw = ww.tb; if ew then
                vw = ew;
              else
                ww = u[25];vw = ww.tbJoin;
              end; return vw;
            end; local function ww()
              local ew = u[25]; local vw, bw = ew.tbJoin; if vw then
                ew = u[25]; local Uw, Iw = ew.tb; if Uw then
                  Iw = Uw;
                else
                  local ew = u[25];Iw = ew.tbFarm;
                end;bw = not Iw;
              else
                bw = vw;
              end; return bw;
            end;task.delay(6, function ()
              local ew = u[1]; local vw = "ChilliLibrary/SAE_tbFarm3_" .. ew.UserId .. ".txt"; if isfile then
                if isfile(vw) then
                  return;
                end;
              end;ew = u[25]; if ew.tb then
                local ew = u[25]; if not (ew.tbFarm) then
                  local ew = u[20]; if ew.tbF then
                    pcall(function ()
                      local ew = u[20];ew.tbF:Set(true);
                    end);
                  end;
                end;
              end;pcall(writefile, vw, "1");
            end); local function ew(vw)
              if not (k.busy) then
                gw(vw);
              end;
            end;C.on = function ()
              local vw = u[25]; if not (vw.tb) then
                local bw = u[25]; if not (bw.tbJoin) then
                  local bw = u[25]; if not (bw.tbFarm) then
                    local bw = u[25]; if not (bw.tbThaw) then
                      ew("Off");
                    end; return false;
                  end;
                end;
              end; if ww() then
                if not (z().Thawed) then
                  ew("Auto Join Tundra Boss needs the Frontier thawed (Auto Tundra Boss does it)"); return false;
                end; if not (Xw()) then
                  ew("Waiting for someone to summon the Tundra Boss"); return false;
                end; return true;
              end; if s then
                if not (tostring(workspace:GetAttribute("LiveEventFlag_TundraBiomeOpen")) == "true") then
                  ew("Tundra is not open"); return false;
                end;
              else
                ew("Tundra is not open"); return false;
              end; if nw() then
                return true;
              end;vw = z(); if not (vw.Thawed) then
                if (vw.GemsHeld or 0) <= 0 then
                  if not (H()) then
                    ew(("Waiting for a Fire Gem meteor | %d/3 podiums"):format(Sw(vw))); return false;
                  end;
                end;
              end; if vw.Thawed then
                if workspace:GetAttribute("TundraFrontierOpen") ~= true then
                  ew("The Frozen Frontier is closed"); return false;
                end;
              end; return t() > 0;
            end; local function ew()
              local vw = u[20]; local bw, Uw = vw.rotTurn; if bw then
                vw = u[20];Uw = vw.rotTurn();
              else
                Uw = bw;
              end; return Uw;
            end; local function vw()
              if Xw() then
                if pw() then
                  local bw = u[20]; return bw.rank.TundraFight or 2.5;
                end;
              end; local bw = u[20]; local Uw = bw.rank.Tundra or 15; if ew() == "tundra" then
                bw = nil;bw, Uw = u[20], math.min(Uw, (u[20].rank.Treadmill or 9)- 0.5);
              else
              end; return Uw;
            end; local bw = u[20];bw.tundraAvail = function ()
              local bw = u[25]; local Uw, Iw = bw.tb; if Uw then
                Iw = Uw;
              else
                bw = u[25];Iw = bw.tbFarm;
              end; return Iw and s ~= nil and tostring(workspace:GetAttribute("LiveEventFlag_TundraBiomeOpen")) == "true" and z().Thawed == true and workspace:GetAttribute("TundraFrontierOpen") == true;
            end; local bw, Uw = 0;C.ready = function ()
              if os.clock() < bw then
                if not (Xw()) then
                  return false;
                end;
              end; local Iw = ew(); if Iw then
                if Iw ~= "tundra" then
                  if not (Xw()) then
                    local Iw = u[25]; if table.find(Iw.rotSet or {}, "Tundra Frost Hearts") then
                      return false;
                    end;
                  end;
                end;
              end; return C.want() ~= nil and vw();
            end;C.want = function ()
              local Iw = z(); if ww() then
                return "frontier";
              end; if nw() then
                return "frontier";
              elseif Iw.Thawed then
                return "frontier";
              end; local rw = Iw.GemsHeld; if rw then
                if rw > 0 then
                  return "place";
                end;
              end; if H() then
                return "meteor";
              end;
            end; local function Iw(rw)
              for cw = 1, 3, 1 do
                local zw = z(); if zw.Thawed then
                  break;
                else
                  local Yw = zw.GemsHeld; if Yw then
                    if Yw <= 0 then
                      break;
                    end;
                  else
                    break;
                  end;
                end; if not (bit32.btest(zw.Podiums or 0, bit32.lshift(1, cw- 1))) then
                  gw("Placing a Fire Gem on podium " .. cw); local Yw, Yw = u[28], s.Podiums[cw] + u[28](0, 3, 6); if ow(Yw, rw) then
                    if not (Dw(0.4, rw)) then
                      return;
                    end;
                  else
                    return;
                  end;uw("FireGem"); local Yw, tw = zw.GemsHeld or 0, os.clock() + 6; while rw() and (z().GemsHeld or 0) >= Yw and os.clock() < tw do
                    local zw, Yw = u[26], u[27];zw(Yw(s.Podiums[cw] + u[28](0, 3, 6), s.Podiums[cw]));mw("Place", cw); if not (Dw(1, rw)) then
                      return;
                    end;
                  end;
                end;
              end;gw(z().Thawed and "Thawed, the Frozen Frontier is open for you" or ("Podiums %d/3"):format(Sw(z())));
            end; local function rw(cw)
              local function zw()
                local Yw = u[1]; return Yw:GetAttribute("TundraInFrontier") == true;
              end; local Yw = os.clock() + 15; while cw() and (zw()) and os.clock() < Yw do
                local tw = u[15]; local sw = tw();tw = sw ~= nil and s.InIceCave(sw.Position);sw = tw and s.CaveExitCenter or s.ReturnCenter;gw(tw and "Leaving the Ice Cave" or "Leaving the Frozen Frontier");mw("Travel", tw and "CaveOut" or "Out");tw = os.clock() + 0.3; while cw() and (zw()) and os.clock() < tw do
                  local tw, kw = u[26], u[27];tw(kw(sw));kw = u[23];kw();
                end;
              end;Yw = os.clock() + 4; while cw() and (nw()) and os.clock() < Yw do
                zw = u[23];zw();
              end; if not (nw()) then
                Dw(0.5, cw);
              end; return not nw();
            end; local cw = u[20];cw.tundraGate = function (cw, zw)
              if cw == C then
                return true;
              elseif cw == k then
                return true;
              elseif not (nw()) then
                return true;
              end; return rw(zw);
            end; local function rw()
              return s.Perch.Y + 35;
            end; local function cw()
              local zw = workspace:GetAttribute("TundraFightPhase"); return zw ~= nil and zw ~= "Defeated" and zw ~= "Escaped";
            end; local zw, Yw = 0, false; local tw, sw, kw = - 1, 0; local Kw, lw = 0, false; local function dw()
              local Zw = u[1]; local Ow, Rw = Zw.Character, O("FrostSpear");Zw = nil; if Rw then
                Zw = Rw;
              else
                local aw = u[1]; local Nw = aw.Character; if Nw then
                  aw = u[1];Zw = aw.Character:FindFirstChild("Frost Spear");
                else
                  Zw = Nw;
                end;
              end;Rw = Zw or I() and I():FindFirstChild("Frost Spear"); if Ow then
                if Rw then
                  if Rw.Parent ~= Ow then
                    Rw.Parent = Ow;
                  end;
                end;
              end;
            end; local function Zw(Ow)
              dw();mw("Throw", Ow);
            end; local Ow, Rw = pcall(function ()
              return require(h.Shared.Flags.TundraBossFlags);
            end); local function aw()
              local Nw, _w = pcall(function ()
                return Rw.SpearThrowCooldownSeconds:Get();
              end); return Ow and Nw and tonumber(_w) or 0.45;
            end; local Ow, Rw = pcall(require, h.Shared.Util.TundraKit); local Nw, _w = {"Mutation", "Egg", "BaseSkin", "Weapon"}, {Frost = "tbFgA", BlackIce = "tbFgF", Aurora = "tbFgU"}; local function qn(Hn, yn)
              for Wn, Wn in ipairs(Hn or {}) do
                if Wn == yn then
                  return true;
                elseif tostring(Wn):gsub(" %(%d+%)$", "") == yn then
                  return true;
                end;
              end;
            end; local function Hn(yn)
              local Wn, un, An = {}, ipairs, Ww[yn]; for Ww, Gn in un(An) do
                local un = u[25]; if qn(un[_w[yn]], Gn) then
                  Wn[#Wn + 1] = Nw[Ww];
                end;
              end; return Wn;
            end; local Ww, Nw, _w = 0, 0, 0; local function qn(yn, Wn)
              local un = u[67]; local An = un(); if An then
                if not (Wn) then
                  return false;
                end;
              else
                return false;
              end; if yn == "Weapon" then
                un = type(An.Items) == "table" and An.Items[Wn.Reward]; return type(un) == "table" and (tonumber(un.Amount) or 0) > 0;
              end; if yn == "BaseSkin" then
                return type(An.OwnedBaseSkins) == "table" and An.OwnedBaseSkins[Wn.Reward] == true;
              end; return false;
            end; local function yn()
              local Wn = u[25]; if Wn.tbForge then
                if Ow then
                  if os.clock() < Ww then
                    return;
                  end;
                else
                  return;
                end;
              else
                return;
              end; local Ow, un = z().Fragments or {}, {"Aurora", "BlackIce", "Frost"}; for An, Gn in ipairs(un) do
                Wn, An = pcall(Rw.ForgeItems, Gn); for Rw, un in ipairs(Wn and Hn(Gn) or {}) do
                  Rw = An[un]; if Rw then
                    if (tonumber(Ow[Gn]) or 0) >= (tonumber(Rw.Price) or 1 / 0) then
                      if not (qn(un, Rw)) then
                        return un, Gn, Rw;
                      end;
                    end;
                  end;
                end;
              end;
            end; local Ow, Rw = {Arctic = "Frost", Frostbite = "BlackIce", Aurora = "Aurora"}, {Frost = "Arctic", BlackIce = "Frostbite", Aurora = "Aurora"}; local function qn()
              local Hn, Wn = pcall(function ()
                return require(h.Shared.Flags.TundraBossFlags).SnowflakeExchangeCosts:Get();
              end); local un, An, Gn, fn, hn, hn, xn = {}, tonumber(z().Snowflakes) or 0, {}, ipairs, u[25], type(u[25].tbSnowM) == "table"; if hn then
                local Dn = u[25];xn = Dn.tbSnowM;
              else
                xn = hn;
              end; for hn, hn in fn(xn or {}) do
                if Ow[hn] then
                  un[#un + 1] = Ow[hn];
                end;
              end;fn = false; for Ow, hn in ipairs(un) do
                Ow = Hn and type(Wn) == "table" and tonumber(Wn[hn]); if Ow then
                  if Ow > 0 then
                    if math.floor(An / #un / Ow) > 0 then
                      Gn[hn] = math.floor(An / #un / Ow);fn = true;
                    else
                    end;
                  else
                  end;
                else
                end;
              end; return fn and Gn or nil;
            end; local function Ow()
              local Hn = u[25]; local Wn, un = Hn.tbSnow and os.clock() >= Nw; if Wn then
                local Hn, An = tonumber(z().Snowflakes) or 0, u[25]; local Gn, fn = An.tb; if Gn then
                  fn = Gn;
                else
                  An = u[25];fn = An.tbFarm;
                end;un = Hn >= (fn and 300 or 1);
              else
                un = Wn;
              end; return un and qn() ~= nil;
            end; local function Hn(Wn)
              if nw() then
                return true;
              end;gw("Going through the Frozen Frontier arch"); local un, un = u[28], s.ArchPrompt + u[28](0, 2, 0); if not (ow(un, Wn)) then
                return;
              end; local An, Gn = os.clock() + 20, 0; while Wn() and not nw() and os.clock() < An do
                local An = u[15]; local fn = An();An = nil; if fn then
                  local hn = u[28];An = hn(fn.Position.X- un.X, 0, fn.Position.Z- un.Z).Magnitude;
                else
                  An = fn;
                end; if An and An > 300 then
                  if not (ow(un, Wn)) then
                    return;
                  end;
                elseif An then
                  if An > 3 then
                    local An = u[33];fn.AssemblyLinearVelocity = An; local An, hn = u[26], u[27];An(hn(un));
                  end;
                end; if os.clock() >= Gn then
                  Gn = os.clock() + 0.1;mw("Travel", "In");
                else
                end;fn = u[23];fn();
              end; if not (nw()) then
                gw("The arch did not take us, trying again"); return false;
              end; return Dw(0.5, Wn) ~= false and nw();
            end; local function Wn()
              if yn() then
                return "forge";
              end; if Ow() then
                return "snow";
              end;
            end; local function Ow(un, An, Gn, ...)
              local fn, hn, xn, Dn = table.pack(...), 0, 0; local jn, Sn = os.clock() + 30, 0; while true do
                local Qn = un() and Sn < Gn and not Dn; if not (Qn and os.clock() < jn) then
                  break;
                end; while true do
                  Qn = Sn < Gn and Sn- hn < 150 and not Dn; if not Qn then
                    break;
                  end;Sn += 1;task.spawn(function ()
                    local mn = u[9]; local Ln, Ln = mn(An, table.unpack(fn, 1, fn.n)); if type(Ln) == "table" and Ln.Ok then
                      xn += 1;
                    else
                      Dn = type(Ln) == "table" and Ln.Reason or "no answer";
                    end;hn += 1;
                  end);
                end;Qn = u[23];Qn();
              end;un = os.clock() + 5; while true do
                jn = hn < Sn; if not (jn and os.clock() < un) then
                  break;
                end;Gn = u[23];Gn();
              end;un, Gn = xn, Dn; return un, Gn;
            end; local function un(An, Gn)
              if An == "forge" then
                local An, fn, hn = yn(); local yn = (An == "Weapon" or An == "BaseSkin") and 1 or math.clamp(math.floor((tonumber((z().Fragments or {})[fn]) or 0) / (tonumber(hn.Price) or 1 / 0)), 1, 40);gw(("Forging %d %s"):format(yn, tostring(hn.Name))); local xn, xn = u[28], s.ForgeSpot + u[28](0, 3, 0); if Pw(xn, Gn) then
                  if not (Dw(0.2, Gn)) then
                    return false;
                  end;
                else
                  return false;
                end;xn, hn = Ow(Gn, "RF/TundraBoss/Forge", yn, An, fn); if xn == 0 then
                  Ww = os.clock() + 60;gw("Forge: " .. tostring(hn));Dw(1, Gn);
                end;
              else
                local Ww, Ww = u[28], s.MammothSpot.Position + u[28](0, 3, 0); if Pw(Ww, Gn) then
                  if not (Dw(0.2, Gn)) then
                    return false;
                  end;
                else
                  return false;
                end;Ww = qn() or {}; while next(Ww) and (Gn()) do
                  for qn, yn in next, Ww, nil do
                    C.beat, k.beat = os.clock(), os.clock(); local An = math.min(yn, 1000);gw(("Trading snowflakes for %d %s Fragments"):format(An, Rw[qn])); local Rw, fn = Ow(Gn, "RF/TundraBoss/Exchange", An, qn); if Rw == 0 then
                      Nw = os.clock() + 120;gw("Snowflake exchange: " .. tostring(fn)); return true;
                    end; if fn then
                      return true;
                    end;Ww[qn] = yn > An and yn- An or nil;
                  end;
                end;
              end; return true;
            end;k.on = function ()
              local Ww = u[25]; local Ow, Rw = Ww.tbForge; if Ow then
                Rw = Ow;
              else
                Ww = u[25];Rw = Ww.tbSnow;
              end; return Rw;
            end;k.ready = function ()
              local Ww, Ow = s ~= nil and (nw() or z().Thawed == true and workspace:GetAttribute("TundraFrontierOpen") == true and tostring(workspace:GetAttribute("LiveEventFlag_TundraBiomeOpen")) == "true") and Wn() ~= nil; if Ww then
                local Rw = u[20];Ow = Rw.rank.TundraForge or 16;
              else
                Ow = Ww;
              end; return Ow;
            end;k.want = function ()
              return Wn() and true or nil;
            end;k.run = function (Ww, Ww)
              if not (Hn(Ww)) then
                return;
              end; for Ow = 1, 20, 1 do
                Ow = Ww() and Wn(); if Ow then
                  if not (un(Ow, Ww)) then
                    break;
                  end;
                else
                  break;
                end;
              end; return true;
            end; local function Ww()
              local Ow = os.clock() >= _w and not z().CaveOpen and O("Drill") ~= nil; return Ow;
            end; local O, Ow = pcall(require, h.Data.Battlepasses); local Rw = Hw({name = "DragonPass", gap = 20, info = true });Rw.on = function ()
              local Nw = u[25]; return Nw.tbPass and O;
            end;Rw.fn = function ()
              local O = u[67]; local Rw = O(); local Nw, qn, yn = Rw and type(Rw.Battlepasses) == "table" and Rw.Battlepasses.TundraDragons, pcall(Ow.Get, "TundraDragons"); if type(Nw) ~= "table" then
                return;
              elseif qn then
              else
                return;
              end;Rw, O, qn = u[1], pcall(Ow.PlayerOwnsPaid, yn, u[1]); local O, Rw = pcall(Ow.Claimable, yn, Nw, qn == true);qn, Nw = ipairs, O and Rw or {}; for O, O in qn(Nw) do
                Rw = u[9];Rw("RF/Battlepass/AskClaim", yn.Id, O.Level, O.Track);
              end;
            end;C.maxRun = function ()
              return cw() and 600 or 180;
            end;d.maxRun = 120;k.maxRun = 120;X.maxRun = 180;r.maxRun = 180;C.run = function (X, r)
              if X == "meteor" then
                local k = H(); if not (k) then
                  return;
                end;gw("Smashing the Fire Gem meteor"); local O, O = u[28], k.Position + u[28](0, 6, 7); if not (ow(O, r)) then
                  return;
                end;Mw(k, r, nil, 30);Dw(0.5, r); return Iw(r) or true;
              end; if X == "place" then
                Iw(r); return true;
              end; if not (Hn(r)) then
                return;
              end;Uw = nil; while r() and (nw()) do
                C.beat = os.clock();C.rank = vw();C.erank = C.rank;X = u[20]; if X.better(C) then
                  gw("A higher task is waiting"); break;
                end; local X = ew(); if X then
                  if X ~= "tundra" then
                    if not (Xw()) then
                      local k = u[25]; if table.find(k.rotSet or {}, "Tundra Frost Hearts") then
                        gw("Priority Rotation: next task"); break;
                      end;
                    end;
                  end;
                end; if ww() then
                  if not (Xw()) then
                    gw("Tundra Boss fight over"); break;
                  end;
                end; local k, O = z(), Jw(); if cw() then
                  Vw = math.min(Vw, os.clock()- 1.5);
                end;X = u[15]; local nw = X(); if cw() and pw() and nw and not s.InArena(nw.Position) then
                  gw("Back to the Tundra Boss");Pw(s.GroundEntry() + u[28](0, 3, 0), r);Dw(0.5, r);
                elseif cw() and pw() then
                  X = Gw("TundraDragonSwing");gw("Fighting the Tundra Boss | " .. tostring(workspace:GetAttribute("TundraFightVariant") or "")); local Jw, ow = type(O.Fight) == "table" and O.Fight or {}; if tostring(Jw.Phase or "") == "Icefall" then
                    for Xw, Xw in ipairs(type(Jw.WeakPoints) == "table" and Jw.WeakPoints or {}) do
                      if type(Xw) == "table" and not Xw.Broken then
                        ow = {Shard = Xw.Id}; break;
                      end;
                    end;
                  else
                  end; local Xw = false; local ww; for ew, vw in ipairs(type(Jw.Towers) == "table" and Jw.Towers or {}) do
                    if type(vw) == "table" then
                      if vw.Alive then
                        ew = true; if ow then
                        else
                          if (tonumber(vw.RisingAt) or 0) + 2.6 <= i() then
                            local Iw, Ow = vw.Id, typeof(vw.Top) == "Vector3" and vw.Top or typeof(vw.At) == "Vector3" and vw.At;ow, ww = Iw, Ow or nil;
                          else
                          end;
                        end;Xw = ew;
                      else
                      end;
                    else
                    end;
                  end; local ew, ew = u[1], tonumber(u[1]:GetAttribute("TundraSpears")) or 0; if ew > 0 then
                    dw();
                  end; local vw = workspace:FindFirstChild("TundraBossClient"); local Iw, dw; local Ow = false; local function Rw(Nw)
                    local qn, Hn = nw and (Nw- nw.Position).Magnitude, u[28]; if Fw(Hn(Nw.X, 0, Nw.Z)) then
                      Ow = true;
                    elseif qn then
                      if dw then
                        if qn < dw then
                          Iw, dw = Nw, qn;
                        end;
                      else
                        Iw, dw = Nw, qn;
                      end;
                    end;
                  end; local Fw = next; for dw, Nw in Fw, Bw, nil do
                    if i() > Nw.exp then
                      Bw[dw] = nil;
                    else
                      Rw(Nw.at + u[28](0, 4.5, 0));
                    end;
                  end; if not (next(Bw)) then
                    for Bw, Bw in ipairs(vw and vw:GetChildren() or {}) do
                      if Bw.Name == "Spear" then
                        if Bw:IsA("Model") then
                          if Bw:GetScale() < 1.1 then
                            if not (Bw:FindFirstChildWhichIsA("Trail", true)) then
                              Rw(Bw:GetPivot().Position);
                            end;
                          end;
                        end;
                      end;
                    end;
                  end; if ew >= 6 then
                    Yw = ew > 0;
                  elseif not Iw then
                    Yw = ew > 0;
                  elseif ew == 0 then
                    Yw = false;
                  end; if ew ~= tw then
                    Rw = nil;Rw, tw = os.clock(), ew;sw = Rw;
                  end;Rw = Yw and ew > 0 and os.clock()- sw; if Rw then
                    if Rw > 4 then
                      Fw, vw = nil;ow, ww = Fw, vw;
                    else
                    end;
                  else
                  end;vw = X ~= nil and (X.Position.Y- s.Perch.Y >= 40 or (tonumber(X:GetAttribute("Health")) or 1) <= 0);Fw = X ~= nil and not vw and (tonumber(Jw.Shield) or 0) <= 0 and not Xw and os.clock() > iw and os.clock() > Kw; if Fw then
                    kw = kw or os.clock(); if os.clock()- kw > 3 then
                      if Cw < kw then
                        Kw, kw, Fw = os.clock() + 8, nil, false;
                      else
                      end;
                    else
                    end;
                  else
                    kw = nil;
                  end;Rw, vw = nil; if Fw then
                    Jw = u[25]; if Jw.tbMix then
                      if ew > 0 then
                        if os.clock() > zw then
                          zw = os.clock() + aw();Zw(ow or "Dragon");
                        end;
                      end;
                    end; local Bw = u[25]; if Bw.tbMix then
                      if ew >= 6 then
                        lw = false;
                      elseif not Iw then
                        lw = false;
                      elseif ew == 0 then
                        lw = true;
                      end;
                    else
                      lw = false;
                    end; if lw then
                      Bw = u[28];Rw, kw = Iw- Bw(0, 1.5, 0), nil;vw = true;
                    else
                      local Bw;Bw, Rw = u[28], X.Position + u[28](0, X.Size.Y / 2 + 3, 0);
                    end;
                  else
                    if Yw then
                      if os.clock() > zw then
                        zw = os.clock() + aw();Zw(ow or "Dragon");
                      end; local Bw, iw, Cw = nw and nw.Position or X and X.Position, ww or X and X.Position, ww and 120 or 200; if Bw then
                        if iw then
                          local ow = u[28]; if ow(Bw.X- iw.X, 0, Bw.Z- iw.Z).Magnitude > Cw then
                            local ow = u[28]; local Xw = ow(Bw.X- iw.X, 0, Bw.Z- iw.Z); local ww, zw = Xw.Magnitude > 0.1 and Xw.Unit; if ww then
                              zw = ww;
                            else
                              ow = u[28];zw = (ow(1, 0, 0));
                            end;Bw = iw + zw * (Cw- 20);
                          else
                          end;
                        else
                        end;
                      else
                      end; if Bw then
                        iw = u[28];Rw = iw(Bw.X, rw(), Bw.Z);
                      else
                      end;
                    else
                      if Iw then
                        local Bw = u[28];Rw, vw = Iw- Bw(0, 1.5, 0), true;
                      else
                        if Ow and nw then
                          local Bw = u[28];Rw = Bw(nw.Position.X, rw(), nw.Position.Z);
                        else
                          if X then
                            local Bw;Bw, Rw = u[28], X.Position + u[28](0, X.Size.Y / 2 + 3, 0);
                          else
                          end;
                        end;
                      end;
                    end;
                  end; if X then
                    Tw();
                  end; if Rw then
                    if nw then
                      Jw = nil; if X then
                        Fw = u[28];Jw = Fw(X.Position.X, Rw.Y, X.Position.Z);
                      else
                        Jw = X;
                      end;ew = nil; if Jw then
                        ew = Jw;
                      else
                        local X = u[28];ew = Rw + X(0, 0, - 1);
                      end; if (ew- Rw).Magnitude < 0.1 then
                        local X = u[28];ew = Rw + X(0, 0, - 1);
                      else
                      end; local X = (Rw- nw.Position).Magnitude; local Tw = vw and X <= 400 or (if vw then not vw else
                        X <= 60); if Tw then
                          local X, Tw = u[26], u[27];X(Tw(Rw, ew));
                        else
                          Pw(Rw, r);
                        end;
                      end;
                    end;Rw = u[23];Rw();
                  else
                    local X = u[25]; if X.tb and type(O.Altar) == "table" and O.Altar.Phase == "Open" and (k.FrostHearts or 0) > 0 and (k.FrostHearts or 0) >= 6- (tonumber(O.Altar.Count) or 0) then
                      gw("Summoning the Tundra Boss (6 Frost Hearts)"); local X = type(O.Altar.Sockets) == "table" and O.Altar.Sockets or {}; for O = 1, 6, 1 do
                        if not (X[O]) then
                          if not (X[tostring(O)]) then
                            local X = z().FrostHearts; if X then
                              if X > 0 then
                                local X, X, Tw = u[28], s.AltarSockets[O] + u[28](0, 3, 0), u[15]; local nw = Tw(); if nw then
                                  if (nw.Position- X).Magnitude < 150 then
                                    local nw, Bw, iw = u[26], u[27], u[28];nw(Bw(X, X + iw(0, 0, - 1)));Tw = u[23];Tw();
                                  elseif not (Pw(X, r, true)) then
                                    return;
                                  end;
                                elseif not (Pw(X, r, true)) then
                                  return;
                                end;uw("FrostHeart");Dw(0.3, r);mw("Socket", O);Dw(0.6, r);
                              end;
                            end;
                          end;
                        end;
                      end;Vw = - 9;Dw(2, r);
                    elseif Wn() then
                      un(Wn(), r);
                    elseif Ww() then
                      gw("Drilling open the Ice Cave"); local X, O = s.CaveDoor.Position + s.CaveDoor.LookVector * 20, u[28]; if not (Pw(O(X.X, s.CaveDoor.Position.Y, X.Z), r)) then
                        return;
                      end;uw("Drill");Dw(0.5, r);mw("Drill");O = os.clock() + 6; while r() and not z().CaveOpen and os.clock() < O do
                        X = u[23];X();
                      end; if not (z().CaveOpen) then
                        _w = os.clock() + 120;gw("The Ice Cave did not open");
                      end;
                    else
                      local X = Gw("TundraFrostboundSwing");gw(("Farming the Frontier | %d hearts, %d Frost"):format(k.FrostHearts or 0, type(k.Fragments) == "table" and k.Fragments.Frost or 0)); if X then
                        Uw = nil;
                      else
                        Uw = Uw or os.clock(); if os.clock()- Uw > 8 then
                          local k;k, Uw = os.clock() + 30, nil;bw = k;gw("No Frostbound to hit, next task"); break;
                        end;
                      end; if X then
                        local k = u[15]; local O = k(); if O then
                          if (X.Position- O.Position).Magnitude > 20 then
                            Pw(X.Position + u[28](0, X.Size.Y / 2 + 3, 0), r);
                          end;
                        end;O = tonumber(X:GetAttribute("Health"));Mw(X, r, function ()
                          return cw() and pw();
                        end, 6); if r() then
                          if O then
                            if X.Parent then
                              if not (cw() and pw()) then
                                if (tonumber(X:GetAttribute("Health")) or 0) >= O then
                                  Ew[X] = os.clock() + 60;
                                end;
                              end;
                            end;
                          end;
                        end;
                      end;X = u[23];X();
                    end;
                  end;
                end; return true;
              end;d.on = function ()
                local X = u[25]; if X.tbThaw then
                  local r = u[25]; if r.tb then
                    return false;
                  else
                    local r = u[25]; if r.tbFarm then
                      return false;
                    end;
                  end;
                else
                  return false;
                end; if s then
                  if not (tostring(workspace:GetAttribute("LiveEventFlag_TundraBiomeOpen")) == "true") then
                    gw("Tundra is not open"); return false;
                  end;
                else
                  gw("Tundra is not open"); return false;
                end;X = z(); if X.Thawed then
                  gw("Thawed, the Frozen Frontier is open for you"); return false;
                end; if (X.GemsHeld or 0) <= 0 then
                  if not (H()) then
                    gw(("Waiting for a Fire Gem meteor | %d/3 podiums"):format(Sw(X))); return false;
                  end;
                end; return t() > 0;
              end;d.want = function ()
                local X = z(); if X.Thawed then
                  return;
                end; local r = X.GemsHeld; if r then
                  if r > 0 then
                    return "place";
                  end;
                end; if H() then
                  return "meteor";
                end;
              end;d.run = function (H, X)
                return C.run(H, X);
              end;
            end);

      D("45_bounty#1", function ()
        local function H(C)
          local X = h; for r in C:gmatch("[^.]+") do
            X = X and (X:FindFirstChild(r));
          end; local C, r = pcall(require, X); return C and r or nil;
        end; local C = G("CollectionService"); local X = H("Shared.BountyHunt.Attacks"); local r = H("Shared.Flags.BountyBunkerFlags"); local function H(z)
          return h:GetAttribute(z);
        end; local function z(...)
          n("RE/BountyHunt/Act", ...);
        end; local function t(...)
          n("RE/BountyBunker/Act", ...);
        end; local function n()
          local s = u[67]; local k = s() or {}; return type(k.BountyContract) == "table" and k.BountyContract or {}, type(k.BountyLedger) == "table" and k.BountyLedger or {}, tonumber(k.SpeedPower) or 0;
        end; local function s()
          local k = u[1]; return k:GetAttribute("InBountyBunker") == true;
        end; local function k()
          return H("BountyStormDiscoveryOpen") == true and (tonumber(H("BountyStormDiscoveryEndsAt")) or 0)- i() > 12;
        end; local function d()
          return type(H("BountyBreachBiome")) == "string" and typeof(H("BountyBreachSpot")) == "Vector3";
        end; local function O()
          local Ww, Ww, Ww = n(); return Ww >= 2500000 or workspace:GetAttribute("BountyRevealOpen") == true;
        end; local Ww = Hw({name = "Bounty", mover = true, gap = 1, pri = 2, preempt = true }); local uw, Gw, Dw, Sw = Hw({name = "BountyBench", gap = 1}), {{"Classified Sword", "BountyWeapon", "Circuit", 600, true, 131305054296246}, {"Classified Base Skin", "BunkerBaseSkin", "Circuit", 1200, true, 95902893846360}, {"Bunker Egg", "BountyEgg", "Core", 200, nil, 121672886602391}, {"Wanted Mutation", "WantedMutation", "Circuit", 200, nil, 116856531356078}, {"Acid Raptor", "DivinePet", nil, nil, true, 133740658652377}}, {}, {}; for mw, gw in ipairs(Gw) do
          Dw[gw[1]], Sw[mw] = gw, gw[1];
        end; local mw = {Core = "rbxassetid://100730336012489", Circuit = "rbxassetid://131525394810708"}; local gw, Tw = N(Sw, function (N)
          return "rbxassetid://" .. Dw[N][6];
        end, function (N)
          local nw = Dw[N]; if not (nw[4]) then
            return "Free at 100 bounty kills";
          end; return nw[4] .. (nw[3] == "Core" and " Energy Cores" or " Microchips") .. (nw[5] and ", one time" or "");
        end, function (N)
          local nw = Dw[N]; return nw[3] and mw[nw[3]] or "rbxassetid://83196107300284";
        end); local N = {{"Cores", "rbxassetid://100730336012489", "#FFB84D"}, {"Microchips", "rbxassetid://131525394810708", "#7FE3FF"}, {"Kills", "rbxassetid://83196107300284", "#FF8A8A"}, {"Storm", "rbxassetid://138991301048894", "#FFFFFF"}}; local Dw, mw, nw, Bw = hw["Bounty Hunt"], hw["Bounty Hunt"], "Off", {texts = {}, shown = {}};Dw:Surface({Name = "Bounty Counters", ShowTitle = false, Layout = "free", Style = {TextScale = 1, LineHeight = 1.1, MinLines = 4.4, MaxLines = 4.4, AutoHeight = true, BackgroundTransparency = 0.35, TextColor = Color3.fromRGB(255, 255, 255), TextStrokeTransparency = 0.6}, Build = function (iw)
          Bw.st = iw:Text({X = 0.7, Y = 0.2, Width = 1, Height = 1.5, Scale = 1.35, Wrap = false, Text = nw, Color = "#FFFFFF", TextStrokeTransparency = 0.6}); local Cw, Fw = {}, 24; for Ew, Vw in ipairs(N) do
            Cw[Ew] = iw:Image({X = 0.7, Y = 1.95, Width = 2, Height = 2, Image = Vw[2], BackgroundTransparency = 1});Bw.texts[Vw[1]] = iw:Text({X = 2.9, Y = 2.15, Width = 2.5, Height = 1.6, Scale = 1.35, Wrap = false, Text = "0", Color = Vw[3], TextStrokeTransparency = 0.6});
          end;iw:SetContentLines(4.4); function Bw.lay()
            local Ew, Vw = {}, 0; for Jw, ow in ipairs(N) do
              Ew[Jw] = 2.3 + #(Bw.shown[ow[1]] or "0") * 0.75;Vw += Ew[Jw];
            end; local Jw, ow = math.max(0.3, (Fw- 1.4- Vw) / (#N- 1)), 0.7; for Vw, Pw in ipairs(N) do
              Cw[Vw].Set({X = ow}); local N, Cw = Bw.texts, Pw[1]; local Pw, Mw = N[Cw].Set, {X = ow + 2.25};Mw.Width = Ew[Vw]- 2.25 + 0.4;Pw(Mw);ow += Ew[Vw] + Jw;
            end;
          end; local N;iw:OnResize(function (iw, iw, Cw)
            if iw ~= N then
              N = iw;Fw = iw / math.max(Cw, 1);Bw.lay();
            end;
          end);
        end }); local function N(iw)
          nw = iw;l("bn", function ()
            if Bw.st then
              Bw.st.Set({Text = iw});
            end;
          end);
        end;R(Dw, "Auto Bounty Hunt", "bn", false, function (nw)
          if not (nw) then
            yw(Ww);
          end;
        end);R(Dw, "Auto Containment Breach", "bnBreach", false, function (nw)
          if not (nw) then
            yw(Ww);
          end;
        end);R(Dw, "Auto Bunker Mysteries", "bnMyst", true);Sw = u[20]; local nw = Sw.wpick(Dw, "bnW", "BountyWeaponsOff");_(Dw, "Tween Speed", "bnSpd", 100, 700, 400, nil, 10);R(Dw, "Teleport", "bnTp", false);R(mw, "Auto Workbench", "bnBench", false);Tw(a(mw, "Workbench Items", "bnItems", gw, {"Classified Sword", "Bunker Egg", "Acid Raptor"}, nil, true)); local Dw, Sw = {}, {};task.spawn(function ()
          local gw = u[39]; local Tw, iw = gw:WaitForChild("RE/BountyBunker/Fight", 60), u[39];gw = iw:WaitForChild("RE/BountyHunt/Fx", 60); if Tw then
            L(Tw.OnClientEvent, function (Tw, iw)
              if Tw == "Tele" then
                if type(iw) == "table" then
                  if type(iw.Strike) == "table" then
                    local Tw, Cw = #Dw + 1, {s = iw.Strike};Cw.at, Dw[Tw] = tonumber(iw.At) or i() + 1, Cw;
                  end;
                end;
              end;
            end);
          end; if gw then
            L(gw.OnClientEvent, function (gw)
              Sw[tostring(gw)] = os.clock();
            end);
          end;
        end); local function gw()
          local Tw = u[20]; return Tw.better(Ww);
        end; local function Tw(iw)
          local Cw = i(); for Fw = #Dw, 1, - 1 do
            local Ew = Dw[Fw]; if Cw > Ew.at + 0.6 then
              table.remove(Dw, Fw);
            elseif Ew.at- Cw < 1.6 then
              if X then
                local Dw, Cw = pcall(X.Hits, Ew.s, iw, 4); local Fw, Vw = false, false; if Ew.s.Kind == "Charge" then
                  if typeof(Ew.s.Center) == "Vector3" then
                    Fw, Vw = pcall(X.Trampled, Ew.s, Ew.s.Center, iw, 4);
                  else
                  end;
                else
                end; if Dw then
                  if Cw then
                    return true;
                  elseif Fw then
                    if Vw then
                      return true;
                    end;
                  end;
                elseif Fw then
                  if Vw then
                    return true;
                  end;
                end;
              end;
            end;
          end; return false;
        end; local function X(Dw, iw)
          local Cw = os.clock() + Dw; while os.clock() < Cw do
            if not (iw()) then
              return false;
            end;Dw = u[23];Dw();
          end; return true;
        end; local function Dw()
          local iw = u[25]; return math.min(iw.bnSpd or 400, 700);
        end; local function iw(Cw, Fw)
          local Ew = u[15]; local Vw, Jw = Ew(), u[25]; if Jw.bnTp then
            if Vw then
              local Ew, ow = u[26], u[27];Ew(ow(Cw));Ew = u[23];Ew();ow = u[23];ow(); return Fw();
            end;
          end;Jw = os.clock() + (Vw and (Vw.Position- Cw).Magnitude or 0) / Dw() + 2; while Fw() and Vw and (Vw.Position- Cw).Magnitude > 3 and os.clock() < Jw do
            local Ew, Jw, ow = Cw- Vw.Position, u[26], u[27];Jw(ow(Vw.Position + Ew.Unit * math.min(Ew.Magnitude, Dw() * math.min(u[23](), 0.1))));ow = u[15];Vw = (ow());
          end; return Fw();
        end; local Cw; local Fw, Ew = - 99, u[1];L(Ew:GetAttributeChangedSignal("InBountyBunker"), function ()
          if not (s()) then
            Fw = os.clock();
          end;
        end); local function Vw(Jw)
          if Cw then
            local ow = u[44]; if ow() > 76 then
              return;
            elseif os.clock()- Fw > 10 then
              return;
            end;
          else
            return;
          end; local Fw = os.clock() + 1.5; while true do
            local ow = Jw(); local Pw; if ow then
              local Mw = u[44];Pw = Mw() <= 76;
            else
              Pw = ow;
            end; if not (Pw and os.clock() < Fw) then
              break;
            end;ow = u[23];ow();
          end;Jw = u[8];Fw = Jw(); if Fw then
            Jw = u[44]; if Jw() <= 76 then
              Fw.WalkSpeed = Cw;
            end;
          end;
        end; local function Fw(Jw)
          local ow = u[15]; local Pw = ow(); if Pw then
            ow = u[28]; if ow(Pw.Position.X- Jw.X, 0, Pw.Position.Z- Jw.Z).Magnitude > 3 then
              local ow = u[33];Pw.AssemblyLinearVelocity = ow; local ow, Pw = u[26], u[27];ow(Pw(Jw));
            end;
          end;
        end; local function Jw(ow, Pw)
          local Mw = u[1]; local Xw = Mw.Character; local function pw()
            local ww = Pw(); local Pw; if ww then
              local ew = u[1];Pw = ew.Character == Xw;
            else
              Pw = ww;
            end; return Pw;
          end; if not (u[13](pw)) then
            return false;
          end;Vw(pw);Mw = u[15]; local Pw = Mw(); if Pw then
            Mw = u[16]; if Mw(Pw.Position) then
              local Xw = u[16]; if not (Xw(ow)) then
                local Xw = u[17]; if not (Xw(pw, "Bounty")) then
                  return false;
                end;
              end;
            end;
          end; for Xw = 1, 3, 1 do
            Mw = u[15];Pw = Mw(); if pw() then
              if Pw then
                if not ((Pw.Position- ow).Magnitude > 300) then
                  break;
                end;
              else
                break;
              end;
            else
              break;
            end;Xw = u[28]; if Aw(ow + Xw(0, 3, 0), pw) then
              local Aw = os.clock() + 2.5; while true do
                local Pw = u[28];Fw(ow + Pw(0, 3, 0));Pw = u[23];Pw();Pw = pw(); local Mw, Xw = if Pw then os.clock() > Aw else not Pw; if Mw then
                  Xw = Mw;
                else
                  Pw = u[29]; local Mw = Pw();Xw = if Mw then not Mw else
                    os.clock() > Aw- 2;
                  end; if Xw then
                    break;
                  end;
                end; break;
              end;fw(ow, pw, 300, 4);
            end; return pw() and fw(ow, pw, 6, 40);
          end; local Aw; local function fw(ow, Pw)
            local Mw, Xw, pw = ipairs, {}, u[1];vm_append(Xw, 0, pw.Character, I()); for I, I in Mw(Xw) do
              for Mw, Mw in ipairs(I and I:GetChildren() or {}) do
                if Mw:IsA("Tool") then
                  if Mw:GetAttribute(ow) == Pw then
                    return Mw;
                  end;
                end;
              end;
            end;
          end; local function I(ow)
            local Pw = u[8]; local Mw = Pw(); if ow then
              if Mw then
                Pw = u[1]; if ow.Parent ~= Pw.Character then
                  pcall(Mw.UnequipTools, Mw);pcall(Mw.EquipTool, Mw, ow);
                end;
              end;
            end; return ow;
          end; local function ow(Pw)
            local Mw = u[15]; local Xw = Mw(); local pw, ww; for ew, ew in ipairs(C:GetTagged("BatAutoSwing")) do
              if ew.Name == Pw and ew:IsA("BasePart") and ew.Parent and (tonumber(ew:GetAttribute("Health")) or 1) > 0 and (if Aw then (Aw[ew] or 0) < os.clock() else not Aw) then
                Mw = Xw and (ew.Position- Xw.Position).Magnitude or 0; if pw then
                  if Mw < pw then
                    pw, ww = Mw, ew;
                  else
                  end;
                else
                  pw, ww = Mw, ew;
                end;
              else
              end;
            end; return ww;
          end; local function C(Pw)
            local Mw = u[15]; local Xw = Mw(); if not (Xw) then
              return;
            end; local pw, ww, ew = Pw.Position, Pw.Size.X / 2 + 3, u[28]; local vw, bw, Uw = ew(Xw.Position.X- pw.X, 0, Xw.Position.Z- pw.Z), pw.Y- Pw.Size.Y / 2 + 3, u[28];Pw, Mw, ew = Uw(pw.X, bw, pw.Z), vw.Magnitude > 0.1 and vw.Unit; if Mw then
              ew = Mw;
            else
              Uw = u[28];ew = (Uw(1, 0, 0));
            end;Mw = Pw + ew * ww; if not (Tw(Mw)) then
              return Mw;
            end;Pw, ew, vw, Uw = ipairs, {ww, ww + 10, ww + 22, ww + 36}; for Iw, rw in Pw(ew) do
              for Pw = 0, 15, 1 do
                ww = u[28];Iw = ww(pw.X + math.cos(Pw * 3.141592653589793 / 8) * rw, bw, pw.Z + math.sin(Pw * 3.141592653589793 / 8) * rw); if Tw(Iw) then
                else
                  Pw = (Iw- Xw.Position).Magnitude; if vw then
                    if Pw < vw then
                      vw, Uw = Pw, Iw;
                    else
                    end;
                  else
                    vw, Uw = Pw, Iw;
                  end;
                end;
              end; if Uw then
                return Uw;
              end;
            end; return Mw;
          end; local function Pw(Mw, Xw)
            local pw = os.clock(); while Xw() and Mw.Parent and (tonumber(Mw:GetAttribute("Health")) or 1) > 0 and os.clock()- pw < 240 and not gw() do
              Ww.beat = os.clock(); local pw = C(Mw); if pw then
                local C = u[15]; local ww = C(); if ww and (ww.Position- pw).Magnitude > 30 then
                  iw(pw, Xw);
                else
                  local C, Xw, ww = u[26], u[27], u[28];C(Xw(pw, ww(Mw.Position.X, pw.Y, Mw.Position.Z)));
                end;
              end;nw();pw = u[23];pw();
            end;
          end;Ew, mw = setmetatable, {__mode = "k"};Aw = Ew({}, mw); local function C(mw, Ew)
            local Mw = u[15]; local Xw, pw = Mw(), os.clock();Mw = 6 + (Xw and (Xw.Position- mw.Position).Magnitude or 0) / Dw();Aw[mw] = os.clock() + 60;Xw = nil; while Ew() and mw.Parent and (tonumber(mw:GetAttribute("Health")) or 1) > 0 and os.clock()- pw < Mw and not gw() do
              local Aw, Dw = mw.Position, u[15]; local Mw = Dw();Dw = nil; if Mw then
                local pw = u[28];Dw = pw(Mw.Position.X- Aw.X, 0, Mw.Position.Z- Aw.Z);
              else
                Dw = Mw;
              end; local pw = u[28]; local ww, ew, vw = pw(Aw.X, Aw.Y- mw.Size.Y / 2 + 3, Aw.Z), Dw and Dw.Magnitude > 0.1 and Dw.Unit; if ew then
                vw = ew;
              else
                Dw = u[28];vw = (Dw(1, 0, 0));
              end;pw = ww + vw * (math.max(mw.Size.X, mw.Size.Z) / 2 + 1.5); if Mw and (Mw.Position- pw).Magnitude > 30 then
                iw(pw, Ew);
              else
                if Tw(pw) then
                else
                  vw, ww, Dw = u[26], u[27], u[28];vw(ww(pw, Dw(Aw.X, pw.Y, Aw.Z)));Xw = Xw or os.clock();
                end;
              end; if Xw then
                if os.clock()- Xw > 2 then
                  nw();
                else
                  nw(mw);
                end;
              else
                nw(mw);
              end;ww = u[23];ww();
            end;
          end; local Aw, Dw, mw = {["Pick Up|Battery"] = "BatteryPick", ["Insert Battery|Generator"] = "BatterySocket", ["Insert Battery|Battery Receiver"] = "BatterySocket", ["Loot|Bonus Chest"] = "BatteryLoot", ["Crack|Safe"] = "Safe", ["Enter Code|Containment Door"] = "Code", ["Loot|Alien Cache"] = "Treasure", ["Unlock|Vault Door"] = "Vault", ["Keycard Needed|Vault Door"] = "Vault", ["Grab|Weapon"] = "VaultGrab"}, setmetatable, {__mode = "k"}; local Tw = Dw({}, mw); local function Dw(mw)
            if mw:IsA("BasePart") then
              return mw.Position;
            elseif mw:IsA("Attachment") then
              return mw.WorldPosition;
            elseif mw:IsA("Model") then
              return mw:GetPivot().Position;
            end;
          end; local function mw()
            local nw, Ew = workspace:FindFirstChild("BountyBunkerClient"), fw("ItemId", "AdminKeycard"); for Mw, Xw in ipairs(nw and nw:GetDescendants() or {}) do
              Mw = Xw:IsA("ProximityPrompt") and Xw.Enabled and Aw[Xw.ActionText .. "|" .. Xw.ObjectText]; local Aw = Mw and Xw.Parent and Dw(Xw.Parent); if Aw then
                local nw = Tw[Xw]; if nw then
                  if nw < 2 then
                    if Mw == "Vault" then
                      if Ew then
                        return Xw, Mw, Aw;
                      end;
                    else
                      return Xw, Mw, Aw;
                    end;
                  end;
                elseif Mw == "Vault" then
                  if Ew then
                    return Xw, Mw, Aw;
                  end;
                else
                  return Xw, Mw, Aw;
                end;
              end;
            end;
          end; local function Aw(nw, Ew, Mw, Xw)
            Tw[nw] = (Tw[nw] or 0) + 1;nw = u[28]; if not (iw(Mw + nw(0, 3, 0), Xw)) then
              return;
            end; if Ew == "Safe" then
              t("SafeOpen");X(0.8, Xw);t("SafeDone");
            elseif Ew == "Code" then
              nw, Mw = pcall(function ()
                return r.OssuaryCode:Get();
              end);t("Code", nw and type(Mw) == "table" and Mw or {1, 2, 3});
            elseif Ew == "Vault" then
              I(fw("ItemId", "AdminKeycard"));X(0.3, Xw);t("Vault");
            else
              t(Ew);
            end;X(0.8, Xw);
          end; local r = 0; local function t(Tw)
            local nw = u[15]; local Ew = nw(); local Mw, Xw; for pw, pw in ipairs(Ew and workspace:GetDescendants() or {}) do
              nw = (pw:IsA("ProximityPrompt") and pw.ActionText == "Climb Out" or pw.Name == "BountyExit") and pw.Parent and Dw(pw:IsA("ProximityPrompt") and pw.Parent or pw); if nw and (nw- Ew.Position).Magnitude < 3000 and (if Mw then (nw- Ew.Position).Magnitude < Mw else not Mw) then
                Mw, Xw = (nw- Ew.Position).Magnitude, nw;
              else
              end;
            end;N("Climbing out of the bunker"); if Xw then
              nw = u[28]; if not (iw(Xw + nw(0, 3, 0), Tw)) then
                return false;
              end;
            end;z("Exit");nw = os.clock() + 6; while Tw() and (s()) and os.clock() < nw do
              Ew = u[23];Ew();
            end; if s() then
              r = os.clock() + 30; return false;
            end;Vw(Tw); return true;
          end; local Dw = u[20];Dw.bountyGate = function (Dw, Tw)
            if Dw == Ww then
              return true;
            end; if s() then
              return t(Tw);
            end;Vw(Tw); return true;
          end; local Dw, Tw = {}, u[61];L(Tw.Stepped, function ()
            local Tw, nw = u[4] == Ww and s(); if Tw then
              local Ew = u[1];nw = Ew.Character;
            else
              nw = Tw;
            end; if nw then
              for Tw, Tw in ipairs(nw:GetDescendants()) do
                if Tw:IsA("BasePart") then
                  if Tw.CanCollide then
                    Dw[Tw] = true;Tw.CanCollide = false;
                  end;
                end;
              end;
            elseif next(Dw) then
              for Tw in next, Dw, nil do
                if Tw.Parent then
                  Tw.CanCollide = true;
                end;
              end;table.clear(Dw);
            end;
          end); local function Dw(Tw)
            local nw = os.clock(); while Tw() and (s()) do
              Ww.beat = os.clock(); if gw() then
                N("A higher task is waiting, leaving the bunker");t(Tw); return;
              end; local Ew, Vw = n(), ow("BountyTargetSwing"); local Mw, Xw, pw, ww = if Vw then not Vw else ow("BountySmashSwing"); if Vw then
              else
                if Mw then
                else
                  local ew = u[25]; if ew.bnMyst then
                    Xw, pw, ww = mw();
                  else
                  end;
                end;
              end; if Vw then
                N("Fighting the bunker boss");Pw(Vw, Tw);
              elseif Mw then
                N("Smashing crates");C(Mw, Tw);
              elseif Xw then
                N("Mystery: " .. pw);Aw(Xw, pw, ww, Tw);
              elseif Ew.Stage ~= "Defeated" and os.clock()- nw < 20 then
                local C = workspace:FindFirstChild("BountyBunkerClient");C = C and C:FindFirstChild("Bounty" .. tostring(Ew.TargetId)); if C then
                  N("Waking the bunker boss");iw(C:GetPivot().Position + u[28](0, 4, 0), Tw);
                end;X(0.5, Tw);
              elseif os.clock() >= r then
                t(Tw);
              else
                N("Bunker done, no way out found yet");X(1, Tw);
              end;Ew = u[23];Ew();
            end;
          end; local function C(r)
            N("Containment Breach: going to the boss"); local t, t = u[28], H("BountyBreachSpot") + u[28](0, 5, 0); if not (Jw(t, r)) then
              return;
            end;t = os.clock(); while r() and (d()) and os.clock()- t < 300 and not gw() do
              Ww.beat = os.clock(); local t = ow("BountyTargetSwing"); if t then
                N("Fighting the breach boss");Pw(t, r);
              else
                N("Waiting for the breach boss");X(0.5, r);
              end;
            end;
          end; local function r(t)
            local Aw = type(t.Spot) == "table" and t.Spot; if not (Aw) then
              return;
            end; local t, mw, Tw, nw = Aw.x or Aw.X or Aw[1], Aw.y or Aw.Y or Aw[2], Aw.z or Aw.Z or Aw[3]; if t then
              Aw = u[28];nw = (Aw(t, mw, Tw));
            else
              nw = t;
            end; return nw;
          end; local function t()
            local Aw = workspace:FindFirstChild("BountyGunner"); local mw, Tw = Aw and Aw:GetPivot().Position; if mw then
              Tw = mw;
            else
              Aw = u[28];Tw = (Aw(537.3, 67.6, - 324));
            end; return Tw;
          end; local function Aw(mw, Tw, nw)
            local iw = os.clock() + Tw; while nw() and os.clock() < iw do
              if mw(n()) then
                return true;
              end;Tw = u[23];Tw();
            end; return false;
          end; local mw = {}; local function Tw(nw)
            while nw() do
              Ww.beat = os.clock(); local iw = n();Ww.hold = s() or nil; if gw() then
                if not (s()) then
                  N("A higher task is waiting"); return true;
                end;
              end; if s() then
                Dw(nw); if gw() then
                  return true;
                end;
              else
                local Dw = u[25]; if Dw.bnBreach and d() then
                  C(nw); return true;
                else
                  local C = u[25]; local Dw = C.bn and k();C = if Dw then iw.Reveal and iw.Stage == "Defeated" else
                    not Dw; if C then
                      return true;
                    elseif iw.Stage == "Tracking" then
                      Dw = r(iw); if not Dw then
                        return;
                      end;N("Digging the bunker hatch"); if not (fw("BountyItem", "Shovel")) then
                        z("ClaimKit");X(1, nw);
                      end; local C = u[28]; if not (Jw(Dw + C(0, 3, 0), nw)) then
                        return;
                      end;C = os.clock() + 10; while nw() and n().Stage == "Tracking" and os.clock() < C do
                        local C = I(fw("BountyItem", "Shovel")); if C then
                          pcall(C.Activate, C);
                        end;z("Dig");C = u[28];Fw(Dw + C(0, 3, 0));X(0.6, nw);
                      end;
                    elseif iw.Stage == "Dug" then
                      local C = r(iw); if C then
                        local I = u[28];Jw(C + I(0, 3, 0), nw);
                      end;N("Unlocking the hatch");Sw.UnlockGo = nil;z("UnlockStart");C = os.clock() + 2.5; while nw() and not Sw.UnlockGo and os.clock() < C do
                        local C = u[23];C();
                      end; for C = 1, 3, 1 do
                        X(0.45, nw);z("UnlockHit");
                      end; if not (Aw(function (C)
                        return C.Stage ~= "Dug";
                      end, 3, nw)) then
                        z("UnlockCancel");X(0.5, nw);
                      end;
                    elseif iw.Stage == "Unlocked" or iw.Stage == "Inside" then
                      local C = r(iw); if C then
                        local I = u[28];Jw(C + I(0, 3, 0), nw);
                      end;N("Entering the bunker"); local I = u[44]; if I() > 76 then
                        local r = u[44];Cw = r();
                      end;z("Enter");I = os.clock() + 8; local function r()
                        local fw = u[15]; local Dw = fw(); return C and Dw and (Dw.Position- C).Magnitude < 100;
                      end; while nw() and not s() and os.clock() < I do
                        if r() then
                          local fw = u[28];Fw(C + fw(0, 3, 0));
                        end; local C = u[23];C();
                      end;I = os.clock() + 4; while nw() and (s()) and (r()) and os.clock() < I do
                        local C = u[23];C();
                      end;X(s() and 1.5 or 1, nw);
                    else
                      N(iw.Stage == "Defeated" and "Turning in the bounty" or "Talking to Gunner"); local C, C = u[28], t() + u[28](0, 3, 4); if not (Jw(C, nw)) then
                        return;
                      end; local X = iw.Stage; local I = iw.Issued;C = tostring(H("BountyStormId"));z(iw.Stage == "Defeated" and "TurnIn" or "GunnerMet"); if Aw(function (r)
                        return r.Stage ~= X or r.Issued ~= I;
                      end, 4, nw) then
                        mw[C] = 0;
                      else
                        mw[C] = (mw[C] or 0) + 1; if mw[C] >= 3 then
                          N("No contract from Gunner this storm"); return true;
                        end;
                      end;
                    end;
                  end;
                end;iw = u[23];iw();
              end;
            end;Ww.run = function (C, X)
              C = Tw(X);Ww.hold = nil; return C;
            end;Ww.maxRun = 120;Ww.on = function ()
              local C = u[25]; if not (C.bn) then
                local X = u[25]; if not (X.bnBreach) then
                  N("Off"); return false;
                end;
              end; if s() then
                return true;
              end; if not (O()) then
                N("Needs 2.5M speed to see the Bounty Storm"); return false;
              end;C = u[25]; if C.bnBreach then
                if d() then
                  return true;
                end;
              end;C = u[25]; if not (C.bn) then
                N("Waiting for a Containment Breach"); return false;
              end; if not (k()) then
                N("Waiting for a Bounty Storm (" .. tostring(H("BountyStormState") or "Idle") .. ")"); return false;
              end;C = n(); if C.Reveal then
                if C.Stage == "Defeated" then
                  N("Bounty done for this storm"); return false;
                end;
              end; return (mw[tostring(H("BountyStormId"))] or 0) < 3;
            end;Ww.want = function ()
              return true;
            end; local C = 0;uw.on = function ()
              local X = u[25]; return X.bnBench and not s();
            end;uw.fn = function ()
              local X, X = n(); local I, r, z = type(X.Materials) == "table" and X.Materials or {}, type(X.Purchases) == "table" and X.Purchases or {}, ipairs; for t, s in z(Gw) do
                local z, z = u[25], table.find(u[25].bnItems or {}, s[1]) and not (s[5] and (tonumber(r[s[2]]) or 0) > 0) and not (s[2] == "BountyEgg" and os.clock() < C); if z then
                  local z, k = s[3] and (tonumber(I[s[3]]) or 0) >= s[4]; if z then
                    k = z;
                  else
                    t = s[3];k = (if t then not t else
                      (tonumber(X.Total) or 0) >= 100) and not r.DivinePetClaimed;
                    end; if k then
                      local X, r, t = s[5] and 1 or s[3] and math.min(math.floor((tonumber(I[s[3]]) or 0) / s[4]), 40) or 1, 0, 0; for I = 1, X, 1 do
                        task.spawn(function ()
                          local I = u[9]; local k, k = I("RF/BountyBunker/Workbench", s[2]); if type(k) == "table" and k.Ok then
                            t += 1;
                          elseif type(k) == "table" then
                            if k.Reason == "EggsFull" then
                              C = os.clock() + 60;
                            end;
                          end;r += 1;
                        end);
                      end;z = os.clock() + 10; while true do
                        local C = r < X; if not (C and os.clock() < z) then
                          break;
                        end;C = u[23];C();
                      end; if t > 0 then
                        X = u[11];X(("Workbench: %d %s"):format(t, s[1]));
                      end; return;
                    end;
                  end;
                end;
              end; local C = Hw({name = "BountyInfo", gap = 1, info = true });C.on = function ()
                return jw("Event");
              end;C.fn = function ()
                local C, C = n(); local n, X = type(C.Materials) == "table" and C.Materials or {}, tonumber(H((H("BountyStormState") or "Idle") == "Idle" and "BountyStormNextAt" or "BountyStormEndsAt")) or 0; local H, I = math.floor(X- i()), {};I.Cores = P(n.Core or 0);I.Microchips = P(n.Circuit or 0);I.Kills = tostring(C.Total or 0);I.Storm = H > 0 and ("%d:%02d"):format(H // 60, H % 60) or "--";l("bnCnt", function ()
                  local H; for n, C in next, Bw.texts, nil do
                    if Bw.shown[n] ~= I[n] then
                      Bw.shown[n] = I[n];C.Set({Text = I[n]});H = true;
                    else
                    end;
                  end; if H then
                    if Bw.lay then
                      Bw.lay();
                    end;
                  end;
                end);
              end;
            end);

      D("47_farmhud#1", function ()
        local H = Enum; local n, n = W.N, Color3.fromRGB; local C = UDim2.new; local X = UDim2.fromScale; local I = UDim2.fromOffset; local r = Vector2.new; local z = UDim.new; local t = G("UserInputService"); local s = G("Stats"); local k = os.clock; local d, O, N = math.floor, tostring, tonumber; local Ww = Color3.new(1, 1, 1); local uw = Color3.new(0, 0, 0); local Aw = y[2]("logo"); local Gw = gethui and gethui() or G("CoreGui"); local fw = H.AutomaticSize.X; local Dw = H.AutomaticSize.XY; local jw = H.TextXAlignment.Left; local Sw = H.TextXAlignment.Center; local mw = H.TextXAlignment.Right; local gw = H.TextTruncate.None; local Tw = H.ApplyStrokeMode.Border; local nw = H.ScaleType.Fit; local Bw = H.SortOrder.LayoutOrder; local iw = H.FillDirection.Horizontal; local Cw = n(120, 255, 90); local Fw = n(255, 214, 84); local Ew = n(255, 96, 96); local Vw = n(232, 232, 246); local Jw, ow, Pw = n(18, 18, 26), "rbxassetid://78137530993637", "rbxassetid://72512465543867"; local Mw = "   <font color=\"#" .. Cw:ToHex() .. "\">"; local Xw = Font.new("rbxassetid://12187365977", H.FontWeight.Bold); local function pw(ww, ew, vw, bw)
          return T("UIGradient", {Parent = ww, Color = ColorSequence.new(ew, vw), Rotation = bw or 90});
        end; local function ww(ew)
          return type(ew) == "table";
        end; local function ew(vw)
          return ww(vw) and vw or {};
        end; local vw, bw = {"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"}, {}; for Uw, Iw in ipairs(vw) do
          bw[Iw:lower()] = 10 ^ ((Uw- 1) * 3);
        end; local function Uw(Iw)
          Iw = math.abs(N(Iw) or 0); local rw = 1; while Iw >= 1000 and rw < #vw do
            Iw, rw = Iw / 1000, rw + 1;
          end; return rw == 1 and O(d(Iw + 0.5)) or (Iw >= 100 and "%.0f%s" or Iw >= 10 and "%.1f%s" or "%.2f%s"):format(Iw, vw[rw]);
        end; local function vw(Iw)
          return "$" .. Uw(Iw) .. "/s";
        end; local function Iw(rw)
          if type(rw) ~= "string" then
            return;
          end; local cw, zw = rw:gsub("<[^>]->", ""):gsub("[^%w%./]", ""):match("^([%d%.]+)(%a*)");cw = N(cw);rw = cw and bw[zw:lower()]; return rw and cw * rw;
        end; local function bw(rw)
          rw = math.max(0, d(rw)); return ("%02d:%02d:%02d"):format(rw // 3600, rw % 3600 // 60, rw % 60);
        end; local function rw()
          local cw = u[1]; local zw = cw:FindFirstChild("PlayerGui"); return zw and (zw:FindFirstChild("HUD"));
        end; local cw, zw = {}, {}; local function Yw(tw)
          local sw = cw[tw]; if sw then
            if sw.Parent then
              if sw.Text ~= "" then
                return sw.Text;
              end;
            end;
          end;cw[tw] = nil; if k() < (zw[tw] or 0) then
            return;
          end;zw[tw] = k() + 2;sw = rw(); for kw, Kw in ipairs(sw and {"GameHUD", "TradmilHud"} or {}) do
            kw = sw:FindFirstChild(Kw);Kw = kw and (kw:FindFirstChild(tw, true));kw = Kw and (Kw:FindFirstChild("Value")); if kw then
              if kw:IsA("TextLabel") then
                if kw.Text ~= "" then
                  cw[tw] = kw;zw[tw] = nil; return kw.Text;
                end;
              end;
            end;
          end;
        end; local function cw(zw)
          local tw = u[1]; local sw = tw:FindFirstChild("leaderstats");tw = sw and (sw:FindFirstChild(zw)); return tw and (N(tw.Value) or Iw(tw.Value));
        end; local function zw(tw)
          local sw = tw and tw.Rarity; if not (ww(sw)) then
            return "", 0;
          end; return O(sw.DisplayName or sw._id or ""), N(sw.Rank or sw.RarityNumber) or 0, sw;
        end; local function tw(sw, kw, Kw)
          local lw, dw = w(sw, kw, (p({Mutations = Kw}))), M(sw); return lw > 0 and lw or dw and N(dw.EarningRate) or 0;
        end; local p, sw, kw = K:State("Farm HUD Stolen Eggs", {}), {}, 0; local Kw = - 1; local lw = k(); local dw, Zw, Ow, Rw, aw, Nw = cw("Speed"), 0; local function _w(qn)
          if not (ww(qn)) then
            return;
          end;table.clear(sw); local Hn;Hn, Nw = N(qn.Count) or 0, true;kw = Hn; if ww(qn.History) then
            for Hn, Hn in ipairs(qn.History) do
              if ww(Hn) then
                if #sw < 20 then
                  table.insert(sw, Hn);
                end;
              end;
            end;
          end; if ww(qn.Best) then
            local Hn, yn, Wn = qn.Best, qn.Best;Wn, aw = N(yn.Rank) or - 1, Hn;Kw = Wn;
          end;
        end;_w(p:Get());table.insert(p.ls, function (qn)
          if ww(qn) then
            if qn.History ~= sw then
              _w(qn);
            end;
          end;
        end); local _w = u[34]; local qn, Hn = _w.Egg, u[39];_w = Hn:FindFirstChild("RE/EggWorld/FieldEggRedeemVerdict"); if qn then
          if qn.CarryChanged then
            pcall(L, qn.CarryChanged, function (qn)
              if ww(qn) then
                if qn.IsCarrying ~= true then
                  return;
                elseif type(qn.Uid) ~= "string" then
                  return;
                end;
              else
                return;
              end; local Hn = qn.Uid;task.spawn(function ()
                local yn = u[18]; local Wn = yn();yn = Wn[Hn]; if ww(yn) then
                else
                  yn = nil; for un, un in next, Wn, nil do
                    if ww(un) then
                      if un.Uid == Hn then
                        yn = un; break;
                      end;
                    end;
                  end;
                end;Rw = {Cat = O(qn.AssetCategory or yn and yn.AssetCategory or ""), Scale = N(yn and yn.AssetScale or qn.AssetScale), Mut = yn and ww(yn.Mutations) and yn.Mutations or ew(qn.Mutations)};
              end);
            end);
          end;
        end; if _w then
          L(_w.OnClientEvent, function (_w)
            Zw += 1;kw += 1; if ww(_w) then
              local qn, Hn, yn, Wn = O(_w.AssetCategory or ""), O(_w.DisplayName or _w.AssetCategory or "Egg"), zw(M(_w.AssetCategory));yn = yn ~= "" and yn or O(_w.Rarity or ""); if Wn >= Kw then
                local _w;_w, Kw = {Name = Hn, Rarity = yn, Category = qn, Rank = Wn}, Wn;aw = _w;
              end; local Kw, _w, un = Rw;Rw = nil; if Kw then
                if Kw.Cat == qn then
                  if Kw.Scale then
                    local Rw, An = Kw.Scale, tw(qn, Kw.Scale, Kw.Mut);_w, un = Rw, An;
                  else
                  end;
                else
                end;
              else
              end;Kw, Wn = table.insert, {Name = Hn, Category = qn, Rarity = yn, Scale = _w, Value = un};Wn.At = os.time();Kw(sw, 1, Wn); while #sw > 20 do
                table.remove(sw);
              end;
            end;Nw = true;p:Set({Count = kw, Best = aw, History = sw});
          end);
        end; local function p(Kw)
          return Kw / math.max((k()- lw) / 3600, 0.016666666666666666);
        end; local function Kw(Rw)
          return Rw > 0 and "+" .. Uw(p(Rw)) .. "/h" or "";
        end; local function Rw(_w, qn)
          local Hn = qn.Placement; if not (ww(Hn)) then
            return;
          end; if Hn.ReadyAt ~= nil then
            return "Ready";
          end; local yn, Wn;task.spawn(function ()
            yn, Wn = pcall(function ()
              local un = u[34]; local An, Gn = un.Rec, u[34];un = Gn.Egg; local fn, hn = un and un.ReadOwnedEgg; if fn then
                Gn = nil;Gn, hn = u[1], un.ReadOwnedEgg(u[1].UserId, _w);
              else
                hn = fn;
              end; local _w, un, Gn, fn = ww(hn) and hn.Placement and hn or qn, ww(hn) and N(hn.GrowthSpeedMultiplier) or 1, i(), u[1]; return An.WallSecondsRemaining(_w, Gn, un, An.CurrentNightCredit(_w, Gn, un, fn));
            end);
          end); if not yn or type(Wn) ~= "number" then
            return;
          end;Hn = Wn <= 0 and "Ready" or F(Wn); return Hn;
        end; local function F(_w)
          local qn, Hn = pcall(function ()
            local yn = u[34]; return yn.Rec.EggIcon(_w);
          end); if qn then
            if type(Hn) == "string" then
              if Hn ~= "" then
                return Hn;
              end;
            end;
          end;qn = M(_w.AssetCategory); return qn and ww(qn.Egg) and qn.Egg.Icon or qn and qn.Icon or "";
        end; local _w, qn, Hn, yn, Wn = false, {At = 0, ["Top Pets"] = {}, ["Top Eggs"] = {}}, {}, {}, 0; local function un(An, Gn, fn, hn, xn, Dn)
          local jn = fn.Mutations; local Sn, Qn = ww(jn) and #jn or 0, An[Gn]; if Qn then
            if Qn.Rec == fn then
              if Qn.Cat == hn then
                if Qn.Scale == xn then
                  if Qn.Mut == jn then
                    if Qn.N == Sn then
                      return Qn;
                    end;
                  end;
                end;
              end;
            end;
          end; local mn = M(hn); local Ln, Ln = zw(mn);Qn = {Uid = Gn, Rec = fn, En = mn, Rank = Ln, Cat = hn, Scale = xn, Mut = jn, N = Sn, Size = N(xn) or Dn, Rate = tw(hn, xn, jn)};An[Gn] = Qn; return Qn;
        end; local function tw(An, Gn)
          return An.Rate > Gn.Rate or An.Rate == Gn.Rate and An.Uid < Gn.Uid;
        end; local function An(Gn, fn)
          return Gn.Rank > fn.Rank or Gn.Rank == fn.Rank and (Gn.Size > fn.Size or Gn.Size == fn.Size and Gn.Uid < fn.Uid);
        end; local function Gn(fn, hn, xn)
          local Dn = #fn; if Dn >= 6 then
            if not (xn(hn, fn[Dn])) then
              return;
            end;
          end; local jn = Dn + 1; while jn > 1 and xn(hn, fn[jn- 1]) do
            jn -= 1;
          end;table.insert(fn, jn, hn); if #fn > 6 then
            fn[#fn] = nil;
          end;
        end; local function fn()
          if k()- qn.At < 3 then
            return qn;
          end;qn.At = k(); local hn = u[67]; local xn = hn(); if not xn then
            return qn;
          end; if k() >= Wn then
            Wn = k() + 300;table.clear(Hn);table.clear(yn);
          end; local Wn, Dn, jn, Sn, Qn = {}, {}, next, ew(xn.EquippedAssets);hn = 0; for mn in jn, Sn, Qn do
            hn += 1;
          end;Sn, jn, Qn = next, ew(xn.Inventory); local mn = 0; for Ln, gn in Sn, jn, Qn do
            if ww(gn) then
              mn += 1;Gn(Wn, un(Hn, Ln, gn, gn.Category, gn.Scale, 1), tw);
            else
            end;
          end;Qn, jn, Sn = next, ew(xn.EggInventory); local ew, tw = 0, 0; for Hn, Ln in Qn, jn, Sn do
            if ww(Ln) then
              ew += 1;tw = if Ln.Placement then tw + 1 else
                tw;Gn(Dn, un(yn, Hn, Ln, Ln.AssetCategory, Ln.AssetScale, 0), An);
              else
              end;
            end;qn.Pets = mn;qn.Placed = hn;qn.Eggs = ew;qn.Grow = tw;qn["Top Pets"] = Wn;qn["Top Eggs"] = Dn;qn.Tread = nil;pcall(function ()
              local ew = u[34]; local tw, Hn = ew.Tread, N(xn.TreadmillUpgradeLevel) or 0;ew = tw.GetByUpgradeLevel(Hn); if not (ww(ew)) then
                return;
              end; local yn, Wn = pcall(tw.GetByUpgradeLevel, Hn + 1); local function tw(Hn)
                return (O(Hn.DisplayName or Hn._id or "Treadmill"):gsub("%s*Treadmill$", ""));
              end;qn.Tread = {Name = tw(ew), Mult = N(ew.SpeedMultiplier) or 1, Icon = ew.Icon and O(ew.Icon), Note = yn and ww(Wn) and "next " .. tw(Wn) .. " $" .. Uw(N(Wn.Price) or 0) or "max treadmill"};
            end); return qn;
          end; local ew, tw, qn = 0; local function Hn()
            if not (tw and tw.Parent and qn and qn.Parent) then
              tw, qn = nil, nil; if k() >= ew then
                ew = k() + 2; local ew = rw();tw = ew and ew:FindFirstChild("ReadyNotification", true);qn = tw and tw:FindFirstChildWhichIsA("TextLabel", true);
              end;
            end; local ew = tw and tw.Visible and qn and N(qn.Text) or 0; return ew;
          end; local function ew()
            local rw = u[20]; local tw, qn, yn, Wn = rw.doing or "Idle", u[4] and u[4].name, u[4]; if yn then
              rw = u[20];Wn = rw.status;
            else
              Wn = yn;
            end;yn = nil; if Wn then
              rw = u[20];yn = rw.status ~= "";
            else
              yn = Wn;
            end;Wn = nil; if yn then
              rw = u[20];Wn = rw.status;
            else
              Wn = yn;
            end; local un, An, Gn = Wn or tw, qn == "Steal"; if An then
              Gn = An;
            else
              rw = u[21];Gn = (rw());
            end; if Gn then
              rw = u[21]; return un, rw() and "Stealing  |  carrying" or "Stealing", U.egg;
            end; if qn == "Place" then
              return un, "Placing Eggs", Pw;
            end; if qn == "Mutate" then
              return un, "Auto Mutate", "rbxassetid://103838374075457";
            end; if qn == "Combat" then
              return "Fighting a player", "Combat", "rbxassetid://135238935953633";
            end; if qn == "Fish" then
              return un, "Alien Fishing", "rbxassetid://96888243646490";
            end; if qn == "Relic" then
              return un, "Socketing Relics", "rbxassetid://80751573593122";
            end;Wn = u[20]; if Wn.invisBusy then
              return "Turning invisible", "Invisibility", U.night;
            end;rw, yn = qn == "Treadmill"; if rw then
              yn = rw;
            else
              Wn = nil;Wn, yn = u[20], k()- (u[20].treadAt or 0) < 3;
            end; if yn then
              rw = cw("Speed");An = rw and dw and rw- dw or 0; return "Running on the treadmill", An > 0 and "Treadmill  |  +" .. Uw(p(An)) .. " speed/h" or "Treadmill", ow;
            end; if qn then
              return un, tw, U.egg;
            end; return "Nothing running", "Idle", U.egg;
          end; local function p(rw, tw, qn, yn, Wn, un, An, Gn, hn, xn)
            return {Id = rw, Icon = tw, A = n(qn, yn, Wn), B = n(un, An, Gn), Read = hn, Wide = xn};
          end; local function rw(tw, qn, yn, Wn, un, An, Gn, hn, ...)
            return {Id = tw, Col = qn, A = n(yn, Wn, un), B = n(An, Gn, hn), Items = {...}};
          end; local tw = {}; local qn, yn, Wn, un, An = rw("Economy", "Left", 60, 255, 0, 136, 255, 0, p("Money", U.money, 150, 255, 110, 26, 220, 0, function ()
            local Gn = Yw("Money"); local hn = Iw(Gn); if hn then
              Ow = Ow or hn;
            end; local Iw, xn = Gn or "-", hn and Ow and hn- Ow or 0; return Iw, Kw(xn);
          end), p("Income", "rbxassetid://70598530577515", 255, 240, 140, 255, 196, 0, function ()
            local Iw = cw("Money/s"); return Iw and vw(Iw) or "-", Iw and "$" .. Uw(Iw * 3600) .. "/h" or "";
          end), p("Speed", ow, 120, 255, 240, 0, 220, 255, function ()
            local Iw = cw("Speed"); if Iw then
              dw = dw or Iw;
            end; local cw, Ow = Iw and Uw(Iw) or "-", Iw and dw and Iw- dw or 0; return cw, Kw(Ow);
          end), (p("Treadmill", ow, 255, 255, 255, 170, 230, 255, function ()
            local ow = fn().Tread; if not (ow) then
              return "-", "";
            end; local Iw = ow.Mult; return ow.Name .. "  x" .. (Iw < 100000 and O(d(Iw + 0.5)) or Uw(Iw)), ow.Note, ow.Icon;
          end))), rw("Stealing", "Left", 255, 0, 4, 255, 83, 86, p("Eggs Stolen", U.egg, 255, 150, 150, 255, 40, 60, function ()
            local ow, Iw = Uw(kw), Zw > 0 and "+" .. Zw .. " this session" or ""; return ow, Iw;
          end), (p("Best Steal", Pw, 225, 195, 255, 160, 100, 240, function ()
            if not (aw) then
              return "None yet", "";
            end; local ow, Pw, Uw = M(aw.Category), O(aw.Name), O(aw.Rarity or ""); return Pw, Uw, ow and ow.Icon;
          end))), rw("World", "Right", 70, 110, 255, 140, 190, 255, p("Night Timer", U.night, 255, 255, 255, 200, 212, 255, function ()
            return Yw("NightTimer") or "-", "eggs reset";
          end), (p("Session Time", U.night, 255, 255, 255, 215, 215, 230, function ()
            return bw(k()- lw), #f:GetPlayers() .. " players";
          end))), rw("Status", "Center", 255, 204, 0, 255, 150, 30, (p("Activity", U.egg, 255, 240, 170, 255, 170, 60, ew, true))), rw("Events", "Right", 255, 212, 82, 255, 150, 40, p("Shooting Star", "rbxassetid://118070800707365", 255, 250, 200, 255, 220, 90, function ()
            local ow = u[20]; local Pw = ow.SS; local ew, Uw = (Pw.caught or 0) > 0 and Pw.caught .. " caught" or "", Pw.pay; if not (Uw) then
              return "None", ew;
            end;ow = i();Pw = N(Uw.LandAt) or ow; if ow < Pw then
              return "Falling", bw(Pw- ow) .. " to land";
            end;Uw = u[4] and u[4].name == "Star" and "catching" or ew; return "Landed", Uw;
          end), (p("Alien Fishing", "rbxassetid://96888243646490", 225, 205, 255, 150, 100, 255, function ()
            local ow = u[20]; local Pw = ow.Alien or {}; if not (Pw.caught) then
              ow = u[25]; return ow.fish and "Waiting" or "Off", "";
            end;ow = u[25]; local ew = ow.rot and Pw.cur and (({fish = "Fishing", tundra = "Tundra", tread = "Treadmill"})[Pw.cur] or "") .. (Pw.left and " " .. bw(Pw.left) or ""); return O(Pw.caught) .. " fish", ew or ("Relics %d/7"):format(Pw.placed or 0);
          end)));vm_append(tw, 0, qn, yn, Wn, un, An, (rw("Collection", "Right", 255, 116, 16, 255, 185, 87, p("Pets", U.pet, 255, 225, 170, 255, 150, 60, function ()
            local ow = fn(); return O(ow.Pets or 0), (ow.Placed or 0) .. " placed";
          end), (p("Eggs", U.egg, 255, 200, 200, 255, 90, 100, function ()
            local p = fn(); local ow, Pw = O(p.Eggs or 0), Hn(); return ow, ("%d ready  %d growing"):format(Pw, p.Grow or 0);
          end))))); local p = {};vm_append(p, 0, rw("Top Pets", "Center", 255, 116, 16, 255, 185, 87), (rw("Top Eggs", "Center", 255, 0, 4, 255, 83, 86)));p[2].Egg = true; local function ow(Pw)
            return K:State("Farm HUD " .. Pw .. " Position", {});
          end; local Pw = {}; for ew, ew in ipairs(tw) do
            ow(ew.Id); for bw, bw in ipairs(ew.Items) do
              Pw[#Pw + 1] = bw.Id;
            end;
          end; for ew, ew in ipairs(p) do
            ow(ew.Id);Pw[#Pw + 1] = ew.Id;
          end;Pw[#Pw + 1] = "Steal History";ow("Steal History"); local ew, bw, Uw = Y(Pw), false, true; local Iw = t.TouchEnabled and not t.KeyboardEnabled and not t.MouseEnabled and 70 or 90; local cw, Yw, kw, Kw, lw, dw, Zw, Ow, aw, qn = Iw / 100, 4, {}, {}, {}, {}, {}, {}; local function Hn(yn, Wn)
            kw[#kw + 1] = yn:Connect(Wn);
          end; local function yn(Wn, un)
            if Wn.On ~= un then
              Wn.On = un;Wn.F.Visible = un;
            end;
          end; local function Wn(un, An, Gn)
            Gn.Parent = An;Gn.BackgroundTransparency = 1; return T(un, Gn);
          end; local function un(An, Gn, hn, xn)
            xn.Parent = An;xn.BackgroundColor3 = Gn;xn.BackgroundTransparency = hn;xn.BorderSizePixel = 0; return T("Frame", xn);
          end; local function An(Gn, hn)
            T("UICorner", {Parent = Gn, CornerRadius = z(0, hn)});
          end; local function Gn(hn, xn, Dn, jn, Sn)
            return T("UIStroke", {Parent = hn, Color = xn, Thickness = Dn, ApplyStrokeMode = jn, Transparency = Sn});
          end; local function hn(xn, Dn, jn)
            Wn("ImageLabel", xn, {Image = "rbxassetid://90325592797235", ImageTransparency = Dn, ScaleType = H.ScaleType.Tile, TileSize = I(jn, jn), Size = X(1, 1)});
          end; local function xn(Dn, jn)
            T("UIListLayout", {Parent = Dn, SortOrder = Bw, Padding = z(0, jn)});
          end; local function Dn(jn, Sn, Qn)
            local mn = Sn and Sn.RarityGradient; if typeof(mn) == "Instance" then
              if mn:IsA("UIGradient") then
                local Ln = mn:Clone();Ln.Name, Ln.Rotation, Ln.Offset = S:GenerateGUID(false), Qn or Ln.Rotation, Vector2.zero;Ln.Parent = jn; return Ln;
              end;
            end;mn = Sn and typeof(Sn.Color) == "Color3" and Sn.Color or n(200, 200, 210); return pw(jn, mn:Lerp(Ww, 0.35), mn, Qn);
          end; local function jn(Sn, Qn)
            for mn, mn in ipairs(Sn.G) do
              mn:Destroy();
            end;Sn.G = {Dn(Sn.Stroke, Qn, 45), Dn(Sn.Rarity, Qn)}; if Sn.Glow then
              Sn.G[3] = Dn(Sn.Glow, Qn);
            end;
          end; local function Dn(Sn, Qn, mn, Ln)
            local gn = Wn("TextLabel", Sn, {TextColor3 = Ww, TextSize = Qn, TextXAlignment = jw, TextTruncate = H.TextTruncate.AtEnd, Text = "", FontFace = Xw}); for jw, Xw in next, mn, nil do
              gn[jw] = Xw;
            end;T("UIStroke", {Parent = gn, Color = uw, Thickness = Ln and 1.8 or 2.4, LineJoinMode = H.LineJoinMode.Round}); return gn;
          end; local function jw()
            local Xw = workspace.CurrentCamera; local Sn = Xw and Xw.ViewportSize or r(1280, 720); return Sn.Y < 1 and r(1280, 720) or Sn;
          end; local function Xw()
            local Sn = jw(); local Qn, mn = math.clamp(math.min(Sn.Y / 900, Sn.X / 1500), 0.6, 1.7), cw; return Qn * mn;
          end; local function Sn(Qn, mn)
            local Ln = aw.AbsoluteSize; if Ln.X <= 0 then
              return;
            elseif Ln.Y <= 0 then
              return;
            end; local gn, Tn, nn = Qn.AbsolutePosition- aw.AbsolutePosition, Qn.AbsoluteSize, mn and d(14 * Xw()) or 0; local mn, Bn = gn.X < 0 and - gn.X or gn.X + Tn.X > Ln.X and Ln.X- Tn.X- gn.X or 0, gn.Y- nn < 0 and nn- gn.Y or gn.Y + Tn.Y > Ln.Y and Ln.Y- Tn.Y- gn.Y or 0; if mn ~= 0 or Bn ~= 0 then
              Qn.Position = Qn.Position + I(d(mn), d(Bn));
            end;
          end; local function Qn(mn, Ln)
            local gn, Tn, nn, Bn; local function Cn(Fn, En)
              local Vn = gn and (Tn and Fn == Tn or (if Tn then not Tn else Fn.UserInputType == En)); return Vn;
            end;Hn(Wn("TextButton", mn, {Active = true, AutoButtonColor = false, Position = I(- 12, - 36), Size = C(1, 24, 1, 45), Text = "", ZIndex = 30}).InputBegan, function (Fn)
              if gn then
                return;
              elseif Fn.UserInputState ~= H.UserInputState.Begin then
                return;
              else
                local En = u[20]; if not (En.press(Fn)) then
                  return;
                end;
              end; local En, Vn, Jn = Fn.UserInputType == H.UserInputType.Touch and Fn or nil, r(Fn.Position.X, Fn.Position.Y), mn.Position;gn, Tn, nn, Bn = true, En, Vn, Jn;
            end);Hn(t.InputChanged, function (Fn)
              if Cn(Fn, H.UserInputType.MouseMovement) then
                local En = r(Fn.Position.X, Fn.Position.Y)- nn;mn.Position = C(Bn.X.Scale, Bn.X.Offset + En.X, Bn.Y.Scale, Bn.Y.Offset + En.Y);Sn(mn, true);
              end;
            end);Hn(t.InputEnded, function (t)
              if Cn(t, H.UserInputType.MouseButton1) then
                local t = mn.Position;gn, Tn = false, nil;ow(Ln):Set({XScale = t.X.Scale, XOffset = t.X.Offset, YScale = t.Y.Scale, YOffset = t.Y.Offset, Unit = Xw(), Top = 16});
              end;
            end);
          end; local function t(mn, Ln)
            local gn, Tn = mn.Id, mn.Col; local nn = un(aw, n(24, 24, 34), 0.22, {Active = true, AnchorPoint = r(Tn == "Left" and 1 or Tn == "Right" and 0 or 0.5, 0), AutomaticSize = Dw, Size = I(0, 0)});An(nn, 14);Gn(nn, n(82, 82, 107), 1.6, Tw, 0.3);T("UIPadding", {Parent = nn, PaddingTop = z(0, 24), PaddingBottom = z(0, 9), PaddingLeft = z(0, 12), PaddingRight = z(0, 12)});Kw[#Kw + 1] = T("UIScale", {Parent = nn}); local Bn = un(nn, Ww, nil, {AutomaticSize = fw, Position = C(0, - 2, 0, - 36), Size = I(0, 24)});An(Bn, 8);Gn(Bn, uw, 2, Tw, 0.15);pw(Bn, mn.A, mn.B, - 90);hn(Bn, 0.55, 28);T("UIPadding", {Parent = Bn, PaddingLeft = z(0, 10), PaddingRight = z(0, 10)});Dn(Bn, 15, {AutomaticSize = fw, Text = gn:upper(), Size = I(0, 24), TextTruncate = gw});Bn = {Id = gn, F = nn, Col = Tn, Order = Ln, Body = Wn("Frame", nn, {AutomaticSize = Dw, Size = I(0, 0)})};lw[#lw + 1] = Bn;Qn(nn, gn); return Bn;
          end; local Dw = {};Dw.Value = {n(170, 255, 140), n(40, 230, 90)};Dw.Size = {n(255, 244, 200), n(235, 190, 95)};Dw.Time = {n(255, 200, 170), n(255, 120, 80)}; local function Qn(mn, Ln, gn, Tn)
            local nn = un(mn, nil, 1, {AutomaticSize = fw, LayoutOrder = gn, Size = I(0, Tn + 5), Visible = false });gn = Dn(nn, Tn, {AutomaticSize = fw, Size = X(0, 1), TextXAlignment = Sw, TextTruncate = gw});pw(gn, Dw[Ln][1], Dw[Ln][2]); return {F = nn, Text = gn};
          end; local function Dw(mn, Ln)
            Ln = Ln and O(Ln) or ""; if mn.Last ~= Ln then
              mn.Last, mn.Text.Text, mn.F.Visible = Ln, Ln, Ln ~= "";
            end;
          end; local function mn(Ln, gn, Tn, nn)
            local Bn = Wn("Frame", Ln, {Position = C(0, nn and 4 or 52, 0, gn), Size = C(1, nn and - 8 or - 146, 0, Tn)});T("UIListLayout", {Parent = Bn, FillDirection = iw, HorizontalAlignment = nn and H.HorizontalAlignment.Center or H.HorizontalAlignment.Left, VerticalAlignment = H.VerticalAlignment.Center, SortOrder = Bw, Padding = z(0, 5)}); return Bn;
          end; local function Ln(gn, Tn, nn, Bn, Cn)
            local Fn = mn(gn, Tn, nn, Cn);gn = Dn(Fn, 17, {AutomaticSize = fw, LayoutOrder = 1, Size = I(0, 21)});T("UISizeConstraint", {Parent = gn, MaxSize = r(Bn, 21)}); return gn, Qn(Fn, "Size", 2, 16);
          end; local function gn(Tn, nn)
            local Bn = un(Tn, Jw, 0.02, {LayoutOrder = nn, Size = I(180, 200), Visible = false });An(Bn, 14);Tn, nn = Gn(Bn, Ww, 3, Tw), un(Bn, Ww, 0.7, {Size = C(1, 0, 0, 136)});An(nn, 14);hn(nn, 0.82, 30); local Cn, Fn = Wn("ImageLabel", Bn, {AnchorPoint = r(0.5, 0), Position = C(0.5, 0, 0, 6), ScaleType = nw, Size = I(126, 126)}), un(Bn, Jw, nil, {Position = I(7, 7), Size = I(32, 24)});An(Fn, 7);Gn(Fn, uw, 1.6); local uw, Jw, En, Vn = Dn(Fn, 15, {Size = X(1, 1), TextXAlignment = Sw}), Dn(Bn, 13, {AnchorPoint = r(1, 0), Position = C(1, - 7, 0, 10), Size = C(1, - 46, 0, 16), TextXAlignment = mw, TextColor3 = n(255, 230, 120)}), Ln(Bn, 135, 20, 108, true); local Fn, Jn = Dn(Bn, 15, {Position = C(0, 6, 0, 155), Size = C(1, - 12, 0, 16), TextXAlignment = Sw}), mn(Bn, 172, 23, true); return {F = Bn, Stroke = Tn, Glow = nn, Image = Cn, Rank = uw, Mu = Jw, Name = En, Rarity = Fn, SC = Vn, VC = Qn(Jn, "Value", 1, 18), HC = Qn(Jn, "Time", 2, 16), G = {}};
          end; local function uw(Jw, Tn)
            local nn = un(Jw, n(14, 14, 20), 0.25, {LayoutOrder = Tn, Size = I(330, 52), Visible = false });An(nn, 10); local Tn, Bn, Cn, Fn = Gn(nn, Ww, 2, Tw), Wn("ImageLabel", nn, {Position = I(4, 3), ScaleType = nw, Size = I(46, 46)}), Ln(nn, 3, 22, 122);Jw = mn(nn, 27, 22); local mn, Ln, En = Dn(Jw, 14, {AutomaticSize = fw, LayoutOrder = 1, Size = I(0, 18), TextTruncate = gw}), Qn(Jw, "Value", 2, 16), Dn(nn, 15, {AnchorPoint = r(1, 0.5), Position = C(1, - 10, 0.5, 0), Size = I(84, 20), TextXAlignment = mw, TextColor3 = n(255, 194, 77)}); return {F = nn, Stroke = Tn, Image = Bn, Name = Cn, Rarity = mn, SC = Fn, VC = Ln, When = {F = En, Text = En}, G = {}};
          end; local function fw(mw, gw, Jw, Qn)
            local mn = O(Jw.Uid) .. "|" .. Qn;yn(mw, true); if mw.Key ~= mn then
              local Ln, Tn = Jw.En, Jw.Rec.Mutations; local nn, Bn, Bn = zw(Ln);mw.Key = mn;jn(mw, Bn); local mn, Bn = mw.Image, gw.Egg and not (_w and Ln and Ln.Icon) and F(Jw.Rec) or Ln and Ln.Icon;mn.Image = O(Bn or "");mw.Rank.Text, mw.Mu.Text, mw.Name.Text, mw.Rarity.Text = "#" .. Qn, ww(Tn) and table.concat(Tn, " ") or "", O(Ln and Ln.DisplayName or Jw.Cat), nn:upper();
            end;Dw(mw.VC, vw(Jw.Rate));Dw(mw.SC, ("x%.2f"):format(Jw.Size));Dw(mw.HC, gw.Egg and Rw(Jw.Uid, Jw.Rec));
          end; local function F(mw)
            local gw = math.max(0, os.time()- (N(mw) or os.time())); return gw < 60 and gw .. "s ago" or gw < 3600 and gw // 60 .. "m ago" or gw < 86400 and gw // 3600 .. "h ago" or gw // 86400 .. "d ago";
          end; local function mw()
            for gw, Jw in ipairs(Zw) do
              gw = ew; local Rw = gw[Jw.Show.Id] == true;yn(Jw.Panel, Rw); if Rw then
                local Rw, Qn, mn = fn()[Jw.Show.Id], ipairs, Jw.Cards; for fn, Ln in Qn(mn) do
                  gw = Rw[fn]; if gw then
                    if fn <= Yw then
                      fw(Ln, Jw.Show, gw, fn);
                    else
                      yn(Ln, false);
                    end;
                  else
                    yn(Ln, false);
                  end;
                end;
              end;
            end; local fw = qn; if not (fw) then
              return;
            end;yn(fw, ew["Steal History"] == true); local gw = false; for Jw, Rw in ipairs(Ow) do
              local fn = sw[Jw]; if fn then
                if Jw <= Yw + 1 then
                  yn(Rw, true); local Jw = O(fn.At) .. "|" .. O(fn.Category) .. "|" .. O(_w); if Rw.Key ~= Jw then
                    local sw = M(fn.Category); local Qn, Qn, Qn = zw(sw);Rw.Key = Jw;jn(Rw, Qn); local Jw, zw = Rw.Image, _w and sw and sw.Icon and O(sw.Icon) or sw and ww(sw.Egg) and O(sw.Egg.Icon or "");Jw.Image = zw or sw and O(sw.Icon or "") or "";Rw.Name.Text, Rw.Rarity.Text = O(fn.Name or fn.Category), O(fn.Rarity or ""):upper();Dw(Rw.VC, N(fn.Value) and vw(fn.Value) or "");Dw(Rw.SC, N(fn.Scale) and ("x%.2f"):format(N(fn.Scale)) or "");
                  end;Dw(Rw.When, F(fn.At));gw = true;
                else
                  yn(Rw, false);
                end;
              else
                yn(Rw, false);
              end;
            end;yn(fw.E, not gw);
          end; local function F()
            for fw, Dw in next, dw, nil do
              yn(Dw, ew[fw] == true);
            end; for fw, fw in ipairs(lw) do
              if fw.Group then
                local Dw, gw, Jw = ipairs, fw.Group.Items, false; for vw, zw in Dw(gw) do
                  vw = ew;Jw = if vw[zw.Id] then true else Jw;
                end;yn(fw, Jw);
              end;
            end;mw();
          end; local function fw()
            local Dw = un(aw, n(20, 18, 24), 0.12, {Active = true, AnchorPoint = r(0.5, 0), Size = I(470, 62)}); local r, gw = n(255, 196, 60), n(255, 60, 40);An(Dw, 16);pw(Gn(Dw, Ww, 2.4, Tw), r, gw, 0);hn(Dw, 0.9, 40);Kw[#Kw + 1] = T("UIScale", {Parent = Dw}); local Tw = un(Dw, n(30, 24, 30), nil, {Position = I(9, 8), Size = I(46, 46)});An(Tw, 12);pw(Gn(Tw, Ww, 2), r, gw, 45);An(Wn("ImageLabel", Tw, {Image = Aw, ScaleType = H.ScaleType.Crop, Size = X(1, 1)}), 12);pw(Dn(Dw, 24, {Text = "SPHINX", Position = I(64, 8), Size = I(200, 26)}), n(255, 226, 120), n(255, 80, 40));Dn(Dw, 12, {Text = "FARM STATS  |  STEAL AN EGG", TextColor3 = Vw, Position = I(65, 36), Size = I(200, 16)}, true);T("UICorner", {Parent = un(Dw, Ww, 0.82, {Position = I(282, 12), Size = I(2, 38)}), CornerRadius = z(1, 0)}); local function n(X, r, Ww)
              local Aw = Dn(Dw, 26, {Position = I(X, 6), Size = I(r, 30), TextXAlignment = Sw, TextColor3 = Cw});Dn(Dw, 12, {Text = Ww, TextColor3 = Vw, Position = I(X, 38), Size = I(r, 14), TextXAlignment = Sw}, true); return Aw;
            end;lw[1] = {F = Dw, Order = 0}; return n(296, 78, "FPS"), (n(380, 80, "PING MS"));
          end; local function n(X, r, Ww)
            local Aw = ow(X):Get(); if ww(Aw) then
              if type(Aw.XOffset) == "number" then
                if type(Aw.YOffset) == "number" then
                  X = N(Aw.Unit); local Dw = X and X > 0 and r / X or 1; return C(N(Aw.XScale) or 0, d(Aw.XOffset * Dw + 0.5), 0, d(16 + ((N(Aw.YScale) or 0) * Ww + Aw.YOffset- (N(Aw.Top) or 16)) * Dw + 0.5));
                end;
              end;
            end;
          end; local function X()
            local r, N = Xw(), 0; for Ww, Ww in ipairs(lw) do
              N = if Ww.Col == "Center" then if Ww.F.Visible then
                math.max(N, Ww.F.AbsoluteSize.X)
              else
                N
              else
                N;
              end; local Ww, Aw = d(N / 2 + 26 * r), lw[1].F;Aw.Position = C(0.5, 0, 0, 16); local N = 16 + Aw.AbsoluteSize.Y + d(46 * r); local Dw, Sw = {Left = N, Right = N, Center = N}, jw().Y; for jw = 2, #lw, 1 do
                N = lw[jw];jw, Aw = N.Col, N.F; local gw = Dw[jw];Aw.Position = n(N.Id, r, Sw) or C(0.5, jw == "Left" and - Ww or jw == "Right" and Ww or 0, 0, gw); if Aw.Visible then
                  Dw[jw] = gw + Aw.AbsoluteSize.Y + d(42 * r);
                end;
              end;
              end; local n = 0; local function r()
                if not (aw) then
                  return;
                end;n += 1; local N = n; local Ww = Xw(); for Aw, Aw in ipairs(Kw) do
                  Aw.Scale = Ww;
                end;task.defer(function ()
                  local Ww = u[23];Ww();Ww = u[23];Ww(); if N ~= n then
                    return;
                  elseif not (aw) then
                    return;
                  end;X();Ww = u[23];Ww(); if N ~= n then
                    return;
                  elseif not (aw) then
                    return;
                  end; for n, n in ipairs(lw) do
                    Sn(n.F, n.Id);
                  end;
                end);
              end; local function n()
                for X, X in ipairs(kw) do
                  X:Disconnect();
                end; if aw then
                  aw:Destroy();
                end;aw, qn = nil, nil; local X = {kw, Kw, lw, dw, Zw, Ow}; for N, N in ipairs(X) do
                  table.clear(N);
                end;
              end; local function X()
                n();aw = T("ScreenGui", {Archivable = false, DisplayOrder = - 101, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = H.ZIndexBehavior.Sibling}); local H, N = fw(); for Ww, Aw in ipairs(tw) do
                  local fw = t(Aw, Ww);fw.Group = Aw;xn(fw.Body, 4); for Ww, Dw in ipairs(Aw.Items) do
                    local Aw, jw = Wn("Frame", fw.Body, {LayoutOrder = Ww, Size = I(Dw.Wide and 380 or 250, 46)}), Dw.Id:upper(); local Ww, fw, Sw = Wn("ImageLabel", Aw, {Image = Dw.Icon, Position = I(0, 2), ScaleType = nw, Size = I(42, 42)}), Dn(Aw, 13, {RichText = true, Text = jw, TextColor3 = Vw, Position = I(50, 3), Size = C(1, - 50, 0, 14)}, true), Dn(Aw, Dw.Wide and 18 or 24, {Position = I(50, 18), Size = C(1, - 50, 0, 26)});pw(Sw, Dw.A, Dw.B);dw[Dw.Id] = {F = Aw, Icon = Ww, Value = Sw, Cap = fw, Title = jw, Item = Dw};
                  end;
                end; for C, Ww in ipairs(p) do
                  local p, Aw = t(Ww, 100 + C), {};T("UIListLayout", {Parent = p.Body, FillDirection = iw, SortOrder = Bw, Padding = z(0, 10)}); for C = 1, 6, 1 do
                    Aw[C] = gn(p.Body, C);
                  end;Zw[#Zw + 1] = {Panel = p, Show = Ww, Cards = Aw};
                end;qn = t(rw("Steal History", "Left", 255, 60, 90, 255, 140, 160), 2.5);xn(qn.Body, 6); for C = 1, 7, 1 do
                  Ow[C] = uw(qn.Body, C);
                end; local C, p = qn, {};p.F, C.E = Dn(C.Body, 16, {LayoutOrder = 99, Text = "No steals yet", TextColor3 = Vw, Size = I(330, 30)}), p;table.sort(lw, function (I, z)
                  return I.Order < z.Order;
                end);F();aw.Parent = Gw;r();p = workspace.CurrentCamera; if p then
                  Hn(p:GetPropertyChangedSignal("ViewportSize"), r);
                end; local p, I, z, t, Ww, uw = 0, 0, 0, 0;C = u[61];Hn(C.RenderStepped, function (C)
                  C = math.clamp(C, 0.001, 1); local Aw, Gw = p <= 0 and 1 / C; if Aw then
                    Gw = Aw;
                  else
                    local fw = p;Gw = fw + (1 / C- p) * (1- math.exp(- C * 8));
                  end;p = Gw;Gw = k(); if Gw < I then
                    return;
                  end;I = Gw + 0.25;Gw = d(p + 0.5); if Gw ~= Ww then
                    Ww = Gw;H.Text, H.TextColor3 = O(Gw), Gw >= 100 and Cw or Gw >= 50 and Fw or Ew;
                  end;Aw, Gw = pcall(function ()
                    return s.Network.ServerStatsItem["Data Ping"]:GetValue();
                  end);Gw = d((Aw and Gw or 0) + 0.5); if Gw ~= uw then
                    uw = Gw;N.Text, N.TextColor3 = O(Gw), Gw <= 90 and Cw or Gw <= 180 and Fw or Ew;
                  end;
                end);Hn(Q, function ()
                  local H = k(); if H < z then
                    return;
                  end;z = H + 0.5; for C, p in next, dw, nil do
                    if ew[C] then
                      local C, I, z, s = pcall(p.Item.Read); if C then
                        I, z, s = O(I or "-"), O(z or ""), s or p.Item.Icon; if I ~= p.LV then
                          p.LV = I;p.Value.Text = I;
                        end; if z ~= p.LQ then
                          p.LQ = z;p.Cap.Text = p.Title .. (z ~= "" and Mw .. z .. "</font>" or "");
                        end; if s ~= p.LI then
                          p.LI = s;p.Icon.Image = s;
                        end;
                      end;
                    end;
                  end; if H >= t or Nw then
                    t, Nw = H + 1, false;pcall(mw);
                  end;
                end);
              end; local function H()
                local C = u[20];C.hideUI(Uw and bw);
              end; local C = u[20];C.hudUI = function (C)
                local p = R(C, "Farm HUD", "farmHud", false, function (I)
                  bw = I; local z, t = pcall, u[20]; local s, k, d = t.fpsShow, not I; if I then
                    d = k;
                  else
                    t = u[25];d = t.fpsHud ~= false;
                  end;z(s, d); if I then
                    X();
                  else
                    n();
                  end;H();
                end, "Drag any panel to place it where you like");C:Toggle("Hide Game UI", true, function (X)
                  Uw = X;H();
                end, nil, p):When(p);C:Dropdown("HUD Items", Pw, Pw, function (X)
                  ew = Y(X) or Y(Pw);F();r();
                end, true, nil, p):When(p);C:Slider("Showcase Cards", 1, 6, 4, function (F)
                  Yw = F;pcall(mw);
                end, nil, 1, nil, p):When(p);C:Slider("HUD Size", 50, 120, Iw, function (F)
                  cw = F / 100;r();
                end, "%", 1, nil, p):When(p);C:Dropdown("Egg Card Image", {"Egg Image", "Pet Image"}, "Egg Image", function (C)
                  _w = C == "Pet Image"; for C, C in ipairs(Zw) do
                    for F, F in ipairs(C.Cards) do
                      F.Key = nil;
                    end;
                  end;pcall(mw);
                end, false, "Picture used for Top Eggs and Steal History", p):When(p);
              end;table.insert(u[20].cleanup, function ()
                bw = false;n();H();
              end);
              end);
      D("49_lang#1", function () local H = u[20];H.tr = function (s) return s; end;H.langRoot = function () end;H.lang = function () end;H.langSync = function () end;H.langUI = function () K:TopPick("English", {"English", "Bahasa Indonesia"}, "English", function () end); end; end);

      D("50_system#1", function ()
        local H, n, C = hw.Server, queue_on_teleport or queueonteleport or syn and syn.queue_on_teleport or fluxus and fluxus.queue_on_teleport, "local ok, on = pcall(function() return game:GetService(\"TeleportService\"):GetTeleportSetting(\"__SphinxAutoLoadScriptEnabled\") end)\10if ok and on == true then\10  if not game:IsLoaded() then game.Loaded:Wait() end\10  local u = getgenv and getgenv().SphinxSAELoader\10if u then loadstring(game:HttpGet(u))() end\10end"; local function F(X)
          pcall(function ()
            j:SetTeleportSetting("__SphinxAutoLoadScriptEnabled", X == true);
          end); if X and n then
            if rawget(_G, "__SphinxAutoLoadQueued") ~= true then
              if pcall(n, C) then
                _G.__SphinxAutoLoadQueued = true;
              end;
            end;
          end;
        end;R(H, "Auto Load Script", "autoExec", true, function (C)
          F(C); if C then
            if not (n) then
              if K.ready then
                v("Auto Load", "This executor cannot queue a script for the next server");
              end;
            end;
          end;
        end); local n = u[20];n.beforeTeleport = function ()
          local n = u[25];F(n.autoExec);
        end; local n = u[1];L(n.OnTeleport, function (C)
          if C == Enum.TeleportState.Started then
            local C = u[20];C.beforeTeleport();
          end;
        end);a(H, "Server Hop Mode", "hopMode", {"Most Players", "Random", "Least Players"}, "Least Players");H:Button("Server Hop", "Hop", function ()
          task.spawn(u[20].hop);
        end); local C = H:Input("Job ID", "Paste a server Job ID...");C.Skip = true;H:Button("Join Job ID", "Join", function ()
          local F = tostring(C.Value):match("%x+%-%x+%-%x+%-%x+%-%x+"); if F then
            pcall(j.TeleportToPlaceInstance, j, A.PlaceId, F, u[1]);
          else
            v("Join Job ID", "Paste a valid Job ID first");
          end;
        end);H:Button("Copy Current Job ID", "Copy", function ()
          pcall(setclipboard, A.JobId);v("Job ID Copied", A.JobId);
        end);H:Button("Rejoin Server", "Rejoin", function ()
          pcall(j.TeleportToPlaceInstance, j, A.PlaceId, A.JobId, u[1]);
        end); local C, F = false, 0; local function X()
          local p, I = pcall(j.GetTeleportSetting, j, "__SphinxFinderAt"); return p and tonumber(I) and os.time()- I < 120;
        end;n = u[1];L(n.OnTeleport, function ()
          F = os.clock();
        end);R(H, "Auto Rejoin When Disconnect", "rejoin", true, function (H)
          xw("kick", H and G("GuiService").ErrorMessageChanged, function (H)
            local n = tostring(H):lower(); if C then
              return;
            else
              local H = u[20]; if H.hopping then
                return;
              elseif n == "" then
                return;
              elseif n:find("teleport") then
                return;
              elseif n:find("full") then
                return;
              elseif n:find("ban") then
                return;
              elseif n:find("same account") then
                return;
              elseif n:find("duplicate") then
                return;
              elseif os.clock()- F < 60 then
                return;
              elseif os.clock()- (m.SphinxFinderJoinAt or - 10000) < 90 then
                return;
              elseif X() then
                return;
              end;
            end; local H, F = pcall(function ()
              return G("GuiService"):GetErrorCode().Value;
            end); if H then
              if F >= 769 then
                if F <= 779 then
                  return;
                end;
              end;
            end;C = true;task.spawn(function ()
              local H = n:find("shut") or n:find("no longer") or n:find("closed"); for n = 1, 1000, 1 do
                if X() then
                  C = false; return;
                end; if H or n > 2 then
                  pcall(j.Teleport, j, A.PlaceId, u[1]);
                else
                  pcall(j.TeleportToPlaceInstance, j, A.PlaceId, A.JobId, u[1]);
                end;task.wait(H and 5 or 4);
              end;
            end);
          end);
        end);
      end);

      D("50_system#2", function ()
        local H, n = hw["Discord Webhook"], ""; local C = H:Input("Webhook URL", "https://discord.com/api/webhooks/...", function (F)
          W.wr("ChilliLibrary/SAE_Webhook.txt", F);
        end); local F = W.rd("ChilliLibrary/SAE_Webhook.txt"); if F then
          if F ~= "" then
            C:Set(F, true);
          end;
        end;R(H, "Ping @everyone", "whPing", false);F = u[20]; local W = F.nostat; local function F()
          return (tostring(C.Value):match("^%s*(.-)%s*$"));
        end; local C, X, p, I, r = 0, {}, u[25], u[25], u[25];p.whSteal = true;I.whFuse = true;r.whFull = true;H:Dropdown("Notify On", {"Egg Stolen", "Egg Fused", "Inventory Full"}, {"Egg Stolen", "Egg Fused", "Inventory Full"}, function (r)
          local z, t, s = u[25], u[25], u[25];z.whSteal, t.whFuse, s.whFull = table.find(r, "Egg Stolen") ~= nil, table.find(r, "Egg Fused") ~= nil, table.find(r, "Inventory Full") ~= nil;
        end, true, "Pick which events post to the webhook");I = u[20]; local function r(z)
          local t = u[20];X.rar = t.minRar(z);
        end;H:Dropdown("Webhook Min Rarity", I.RANY, "Any", r, false, "Only post eggs of this rarity and above");H:Slider("Webhook Min Value", 0, 0, 0, function (I)
          X.minV = I > 0 and I or nil;
        end, "log", nil, "Only post eggs worth at least this. Drag or type 250k, 50m, 1.5b");p = u[20]; local function I(r)
          local z = u[20];X.sp = z.names(r);
        end;H:Dropdown("Webhook Eggs", p.eggList, {}, I, true, "Only post these eggs (empty = all)"); local r = {};R(H, "Post Fished Eggs", "whFish", false);H:Slider("Fished Egg Min Value", 0, 0, 0, function (H)
          r.minV = H > 0 and H or nil;
        end, "log", nil, "Only post fished eggs worth at least this. Drag or type 250k, 50m, 1.5b"); local H, z, t, s, k, d = request or http_request or syn and syn.request or http and http.request, {}, false, {}, {}; local O = {}; for N = 0, 255, 1 do
          p = N; for Ww = 1, 8, 1 do
            p = bit32.band(p, 1) == 1 and bit32.bxor(3988292384, bit32.rshift(p, 1)) or bit32.rshift(p, 1);
          end;O[N] = p;
        end; local function p(N, Ww, uw)
          local Aw = 4294967295; for Gw = Ww, uw, 1 do
            Aw = bit32.bxor(O[bit32.band(bit32.bxor(Aw, buffer.readu8(N, Gw)), 255)], bit32.rshift(Aw, 8));
          end; return bit32.bxor(Aw, 4294967295);
        end; local function O(N, Ww, uw)
          local Aw = Ww * 4 + 1; local Gw = Aw * uw; local fw = 2 + math.ceil(Gw / 65535) * 5 + Gw + 4; local Dw, jw = buffer.create(45 + fw + 12), 0; local function Sw(mw)
            buffer.writeu8(Dw, jw, mw);jw += 1;
          end; local function mw(gw)
            for Tw = 24, 0, - 8 do
              Sw(bit32.band(bit32.rshift(gw, Tw), 255));
            end;
          end; local gw = {137, 80, 78, 71, 13, 10, 26, 10}; for Tw, Tw in ipairs(gw) do
            Sw(Tw);
          end;mw(13);gw = jw;mw(1229472850);mw(Ww);mw(uw); local Tw = {8, 6, 0, 0, 0}; for nw, nw in ipairs(Tw) do
            Sw(nw);
          end;mw(p(Dw, gw, jw- 1));Tw = buffer.create(Gw); for nw = 0, uw- 1, 1 do
            buffer.copy(Tw, nw * Aw + 1, N, nw * Ww * 4, Ww * 4);
          end;mw(fw);gw = jw;mw(1229209940);Sw(120);Sw(1);uw = 0; while uw < Gw do
            Ww = math.min(65535, Gw- uw);Sw(uw + Ww >= Gw and 1 or 0);Sw(bit32.band(Ww, 255));Sw(bit32.rshift(Ww, 8));N = bit32.band(bit32.bnot(Ww), 65535);Sw(bit32.band(N, 255));Sw(bit32.rshift(N, 8));buffer.copy(Dw, jw, Tw, uw, Ww);jw += Ww;uw = uw + Ww;
          end;Ww, fw = 1, 0; for N = 0, Gw- 1, 1 do
            Ww = (Ww + buffer.readu8(Tw, N)) % 65521;fw = (fw + Ww) % 65521;
          end;mw(fw * 65536 + Ww);mw(p(Dw, gw, jw- 1));mw(0);gw = jw;mw(1229278788);mw(p(Dw, gw, jw- 1)); return buffer.tostring(Dw);
        end; local function p(N)
          if s[N] == nil then
            local Ww, uw = pcall(function ()
              local Aw = G("AssetService"):CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. N)); local Gw = Aw.Size; local fw, Dw, jw = math.floor(Gw.X), math.floor(Gw.Y), Aw:ReadPixelsBuffer(Vector2.zero, Gw);pcall(Aw.Destroy, Aw);Aw = math.min(1, 200 / math.max(fw, Dw)); local Sw, mw = math.max(1, math.floor(fw * Aw)), math.max(1, math.floor(Dw * Aw));Gw = buffer.create(Sw * mw * 4); for gw = 0, mw- 1, 1 do
                local Tw = math.min(Dw- 1, math.floor(gw / Aw)); for Dw = 0, Sw- 1, 1 do
                  buffer.copy(Gw, (gw * Sw + Dw) * 4, jw, (Tw * fw + math.min(fw- 1, math.floor(Dw / Aw))) * 4, 4);
                end;
              end; return O(Gw, Sw, mw);
            end);s[N] = Ww and type(uw) == "string" and uw or false;
          end; return s[N] or nil;
        end; local function s(O, N)
          local Ww, uw = pcall(A.HttpGet, A, O); local Aw, Gw = pcall(S.JSONDecode, S, Ww and uw or "");O = Aw and type(Gw) == "table" and type(Gw.data) == "table" and Gw.data[1];uw = type(O) == "table" and O.state == "Completed" and O.imageUrl; return type(uw) == "string" and (if N then uw:find("/Image/", 1, true) else not N) and uw or nil;
        end; local function O(N)
          if k[N] == nil then
            k[N] = s("https://thumbnails.roblox.com/v1/assets?assetIds=" .. N .. "&returnPolicy=PlaceHolder&size=420x420&format=Png&isCircular=false", true) or false;
          end; return k[N] or nil;
        end; local function k()
          if d == nil then
            local N = u[1];d = s("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. N.UserId .. "&size=150x150&format=Png&isCircular=false") or false;
          end; local s = d or nil; return s;
        end; local function s()
          if t then
            return;
          end;t = true; while #z > 0 do
            local d, N = table.remove(z, 1), {Url = F(), Method = "POST"}; if d.png then
              local Ww = "Sphinx" .. S:GenerateGUID(false):gsub("-", "");N.Headers = {["Content-Type"] = "multipart/form-data; boundary=" .. Ww};N.Body = table.concat({"--", Ww, "\13\10Content-Disposition: form-data; name=\"payload_json\"\13\10Content-Type: application/json\13\10\13\10", S:JSONEncode(d.p), "\13\10--", Ww, "\13\10Content-Disposition: form-data; name=\"files[0]\"; filename=\"egg.png\"\13\10Content-Type: image/png\13\10\13\10", d.png, "\13\10--", Ww, "--\13\10"});
            else
              N.Headers = {["Content-Type"] = "application/json"};N.Body = S:JSONEncode(d.p);
            end; local Ww, uw = pcall(H, N);N = Ww and type(uw) == "table" and tonumber(uw.StatusCode); if N == 429 and (d.n or 0) < 3 then
              d.n = (d.n or 0) + 1;table.insert(z, 1, d);task.wait(3);
            elseif N ~= 200 then
              if N ~= 204 then
                if d.png then
                  d.png, d.p.attachments = nil, nil;d.p.embeds[1].thumbnail = d.alt and {url = d.alt} or nil;table.insert(z, 1, d);
                else
                  C += 1;
                end;
              else
                C += 1;
              end;
            else
              C += 1;
            end;task.wait(1.2);Z("wst", W, {Posted = tostring(C), Waiting = tostring(#z)});
          end;t = false;
        end; local W = "  " .. utf8.char(183) .. "  "; local function C(t)
          local d = t >= 1000 and ("%.0f"):format(t) or ("%.2f"):format(t); local t, Z = d:match("^(%d+)(.*)$"); return t:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") .. Z .. " kg";
        end; local function t(d)
          local Z = u[34]; local N, Ww = Z.Areas; if N then
            Z = u[34];Ww = Z.Areas.Directory;
          else
            Ww = N;
          end;N = type(Ww) == "table" and d and Ww[d]; return type(N) == "table" and tostring(N.DisplayName or d) or d and tostring(d) or "Field";
        end; local function d()
          return H and F():match("^https://[%w%.]*discord[%w]*%.com/api/webhooks/%d+/[%w%-_]+/?%??[%w=&_%-]*$");
        end; local function H(F, Z)
          local N, Ww = {}, u[1];N.name = Ww.DisplayName;N.icon_url = k();F.author = N;N, Ww = DateTime.now():ToIsoDate(), {};Ww.text, Ww.icon_url, F.timestamp = "Sphinx" .. W .. "Steal An Egg", n, N;F.footer = Ww; local k, N, Ww = {username = "Sphinx", avatar_url = n, embeds = {F}}, Z and (p(Z)), Z and (O(Z)); if N then
            F.thumbnail = {url = "attachment://egg.png"};k.attachments = {{id = 0, filename = "egg.png"}};
          elseif Ww then
            F.thumbnail = {url = Ww};
          end;Z = u[25]; if Z.whPing then
            k.content, k.allowed_mentions = "@everyone", {parse = {"everyone"}};
          end;k.content = (k.content and k.content .. "\10" or "") .. game.JobId; if #z >= 20 then
            table.remove(z, 1);
          end;z[#z + 1] = {p = k, png = N, alt = Ww};task.spawn(s);
        end; local n = u[20];n.post = function (n, F, p, z)
          if not (d()) then
            return false;
          end;task.spawn(function ()
            local s = M(F.cat); local k, Z = s and s.Rarity and s.Rarity.Color, {}; for O, O in ipairs(F.m) do
              Z[#Z + 1] = J[O] or O;
            end; local J, O, O = ("x%.2f"):format(F.s), u[22], tonumber(u[22]("Rec", "WeightKgForScale", F.cat, F.s));J = if O then J .. W .. C(O) else J; local C, N, Ww, uw, Aw, Gw = s and (z and s.Egg and s.Egg.Icon or s.Icon), {title = n, color = typeof(k) == "Color3" and math.floor(k.R * 255 + 0.5) * 65536 + math.floor(k.G * 255 + 0.5) * 256 + math.floor(k.B * 255 + 0.5) or 9134335}, table.concat, {}, F.n, E[F.r];k, s = ("**%s**%s%s"):format(Aw, W, Gw or "?"), table.pack(P(F.v));Gw, O, Aw = ("<:sae_value:1551645680718581871> **Value:** $%s/s"):format(vm_unpack(s)), ("<:sae_size:1551645444285800558> **Size:** %s"):format(J), #Z > 0 and table.concat(Z, ", ");s, Z = ("<:sae_mutation:1551677914146275478> **Mutation:** %s"):format(Aw or "None"), table.pack(t(p));vm_append(uw, 0, k, Gw, O, s, ("<:sae_area:1551675973328441416> **Area:** %s"):format(vm_unpack(Z)));N.description = Ww(uw, "\10");H(N, tonumber(tostring(C or ""):match("%d+")));
          end);
        end; local W;task.spawn(function ()
          local n = u[34]; local C = n.Egg; if C then
            if C.CarryChanged then
              L(C.CarryChanged, function (n)
                if type(n) ~= "table" then
                  return;
                elseif n.IsCarrying then
                  if type(n.Uid) ~= "string" then
                    return;
                  elseif W then
                    if W.r.Uid == n.Uid then
                      return;
                    end;
                  end;
                else
                  return;
                end; local C, F = next, u[18]; local E, J = F(); for F, F in C, E, J do
                  if type(F) == "table" then
                    if F.Uid == n.Uid then
                      W = {r = F, area = n.AreaId}; return;
                    end;
                  end;
                end;
              end);
            end;
          end;
        end);I = u[20]; local n, C = I.onSteal, u[20];C.onSteal = function (C)
          if n then
            n(C);
          end; local n = u[25]; if n.whSteal then
            if type(C) ~= "table" then
              return;
            end;
          else
            return;
          end; local F, E = W, C.AssetCategory;W = nil;C = F and (if E then tostring(F.r.AssetCategory) == tostring(E) else not E) and F.r;n = C and e(C) or E and e({}, E); if n then
            E = u[70]; if E(X, n) then
              local W = u[20]; local E, J = W.post, F and F.area or C and C.AreaId;E("Egg Stolen!", n, J);
            end;
          end;
        end; local W = u[20];W.fishPost = function (W)
          local n = u[25]; if n.whFish then
            if type(W) ~= "table" then
              return;
            end;
          else
            return;
          end;n = e(W); if n then
            W = u[70]; if W(r, n) then
              local W = u[20];W.post("Egg Fished!", n, "Alien Biome");
            end;
          end;
        end; local W = false; local n = Hw({name = "WebhookFull", gap = 2});n.on = function ()
          local C = u[25]; return C.whFull;
        end;n.fn = function ()
          local n = u[67]; local C, F = n(), 0; for E in next, C and type(C.EggInventory) == "table" and C.EggInventory or {}, nil do
            F += 1;
          end;n = u[20];C = F >= (n.bagMax or 115); if C then
            if not (W) then
              if d() then
                local n, E = {title = "Egg Bag Full!", color = 16732245}, u[20];n.description = ("**Eggs:** %d / %d\10Place, hatch or sell to make room."):format(F, E.bagMax or 115);H(n);
              end;
            end;
          end;W = C;
        end; local H = {}; for W in pairs(c()) do
          H[W] = true;
        end; local W = Hw({name = "Webhook", gap = 2});W.on = function ()
          local n = u[25]; return n.whFuse;
        end;W.fn = function ()
          local W = u[67]; local n = W(); local C, F = n and type(n.FusionEggReward) == "table" and n.FusionEggReward; if C then
            F = C;
          else
            n = u[20];F = n.fuseRw;
          end;n = u[20];n.fuseRw = nil;C = F and F.Uid; if C then
            if H[C] then
              return;
            end;
          else
            return;
          end;H[C] = true;W = c()[C] or F.Egg; if type(W) == "table" then
            F, n = e(W), u[70]; if n(X, F) then
              C = u[20];C.post("Egg Fused!", F, "Fuse machine", true);
            end;
          end;
        end;
      end);

      D("50_system#3", function ()
        local H = hw.Performance;_(H, "FPS Cap", "fpsCap", 10, 1000, 240, " FPS", 1, function (W)
          pcall(setfpscap, u[25].no3d and math.min(W, 40) or W);
        end); local W, n, C = {}, setmetatable, {__mode = "k"}; local F, E, J = n({}, C), setmetatable, {__mode = "k"}; local C, P, X = E({}, J), setmetatable, {__mode = "k"}; local E, J, p, e, I, r, c, z, t = P({}, X), {}, {ParticleEmitter = "Enabled", Trail = "Enabled", Beam = "Enabled", Fire = "Enabled", Smoke = "Enabled", Sparkles = "Enabled", PointLight = "Enabled", SpotLight = "Enabled", SurfaceLight = "Enabled", Explosion = "Visible"}, {Part = 1, MeshPart = 1, UnionOperation = 1, WedgePart = 1, CornerWedgePart = 1, TrussPart = 1}, {"LeaderboardsController", "KrakenController", "Mushrooms", "Scenery", "WorkspaceRainbowPartsController", "SubBiomesController", "PlotSignManagerController", "AssetHoverDataDisplay", "AssetBillboardController", "WallTimer", "StaffTagController"}, {"PlacedEggRenderer", "OfflineMoneyInPlotUIController", "EggHolders"}, {"Heartbeat", "RenderStepped", "Stepped", "PreRender", "PreSimulation", "PostSimulation", "PreAnimation"}, "Strong", 0; local P, s = Enum.Material.SmoothPlastic; local function k(d, Z, O)
          local N, _ = pcall(function ()
            return d[Z];
          end); if N then
            if _ ~= O then
              W[#W + 1] = {d, Z, _};pcall(function ()
                d[Z] = O;
              end);
            end;
          end;
        end; local function d(Z, O, N)
          local _ = F[Z]; if _ then
          else
            _ = {};F[Z] = _;
          end; if _[O] == nil then
            _[O] = N;
          end;
        end; local function Z(O, N, _)
          local Ww = O[N]; if Ww ~= _ then
            d(O, N, Ww);O[N] = _;
          end;
        end; local function O(N)
          for _, Ww in ipairs(f:GetPlayers()) do
            _ = Ww.Character; if _ then
              if N == _ then
                return true;
              elseif N:IsDescendantOf(_) then
                return true;
              end;
            end;
          end;
        end; local N = Enum.Material.ForceField; local function _(Ww)
          local uw = Ww.ClassName; if e[uw] then
            Z(Ww, "CastShadow", false); if t >= 2 then
              local Aw = Ww.Material; if Aw ~= P then
                if Aw ~= N then
                  d(Ww, "Material", Aw);Ww.Material = P;
                end;
              end; if Ww.Reflectance > 0 then
                Z(Ww, "Reflectance", 0);
              end;
            end; if t >= 3 then
              if uw == "MeshPart" then
                Z(Ww, "TextureID", "");
              end;
            end;
          elseif p[uw] then
            Z(Ww, p[uw], false);
          elseif uw == "Animator" then
            C[Ww] = true;
          else
            local P = t >= 2 and (uw == "Decal" or uw == "Texture"); if P then
              Z(Ww, "Transparency", 1);
            elseif t >= 2 and uw == "Highlight" then
              Z(Ww, "Enabled", false);
            elseif t >= 3 and uw == "SpecialMesh" then
              Z(Ww, "TextureId", "");
            elseif t >= 3 then
              if uw == "SurfaceAppearance" then
                Z(Ww, "Parent", nil);
              end;
            end;
          end;
        end; local P, d = {}, 1; local function Z()
          if s then
            return;
          end; local N = u[61];s = N.Heartbeat:Connect(function ()
            local N = os.clock(); while true do
              local Ww = d; local uw = Ww <= #P; if not (uw and os.clock()- N < 0.001) then
                break;
              end;uw = P[d];d += 1; if type(uw) == "function" then
                uw();
              elseif uw.Parent and not (uw:IsA("Model") and f:GetPlayerFromCharacter(uw)) then
                local Ww, Aw = ipairs, table.pack(uw:GetChildren()); for Gw, fw in Ww(vm_unpack(Aw)) do
                  Gw = P;Gw[#Gw + 1] = fw;
                end; if t > 0 then
                  if uw ~= workspace then
                    pcall(_, uw);
                  end;
                end;
              end;
            end;N = d; if N > #P then
              P, d = {}, 1;s:Disconnect();s = nil;
            end;
          end);
        end; local function s(N)
          local Ww, uw = t > 0; if Ww then
            local Aw = e[N.ClassName] or p[N.ClassName] or N.ClassName == "Animator" or t >= 2 and (N.ClassName == "Decal" or N.ClassName == "Texture" or N.ClassName == "Highlight");uw = Aw or t >= 3 and (N.ClassName == "SpecialMesh" or N.ClassName == "SurfaceAppearance");
          else
            uw = Ww;
          end; if uw then
            if not (O(N)) then
              pcall(_, N);
            end;
          end;
        end; local function p(e)
          for O, N in next, J, nil do
            if not (e and e[N]) then
              pcall(O.Enable, O);J[O] = nil;
            end;
          end; if e then
            if not (getconnections) then
              return;
            end;
          else
            return;
          end; local O = ipairs; for N, _ in O(c) do
            local c, c, O = u[61], pcall(getconnections, u[61][_]); for Ww, uw in ipairs(c and O or {}) do
              N = uw.Function;Ww = N and select(2, pcall(debug.info, N, "s"));_ = type(Ww) == "string" and Ww:match("([%w_]+)$"); if _ then
                if e[_] then
                  if not (J[uw]) then
                    if pcall(uw.Disable, uw) then
                      J[uw] = _;
                    end;
                  end;
                end;
              end;
            end;
          end;
        end; local function J(e, c)
          local O, N = workspace.CurrentCamera, u[1]; local _, Ww = N.Character, O and O.CFrame.Position; for uw in next, C, nil do
            O = uw.Parent and uw:FindFirstAncestorOfClass("Model"); if O then
              N = e and Ww and not (_ and O:IsDescendantOf(_)) and (O:GetPivot().Position- Ww).Magnitude > c; for c, c in ipairs(uw:GetPlayingAnimationTracks()) do
                if N and not E[c] then
                  E[c] = c.Speed;c:AdjustSpeed(0);
                elseif N then
                elseif E[c] then
                  c:AdjustSpeed(E[c]);E[c] = nil;
                end;
              end;
            else
              C[uw] = nil;
            end;
          end; if not (e) then
            for e, c in next, E, nil do
              pcall(e.AdjustSpeed, e, c);
            end;table.clear(E);
          end;
        end; local E = Hw({name = "Optimizer", gap = 2, info = true });E.on = function ()
          local e = t; return e >= 2;
        end;E.fn = function ()
          local e = {}; for c, c in ipairs(I) do
            e[c] = true;
          end; if t >= 3 then
            for I, I in ipairs(r) do
              e[I] = true;
            end;
          end;e.HalloweenDimensionController = true;p(e);J(true, t >= 3 and 60 or 120);
        end; local function e()
          t = 0;xw("opt", nil);p(nil);J(false); for J = #W, 1, - 1 do
            local p = W[J];pcall(function ()
              p[1][p[2]] = p[3];
            end);
          end;table.clear(W);table.clear(P);d = 1; for W, J in next, F, nil do
            local p = P;p[#p + 1] = function ()
              for p, I in next, J, nil do
                pcall(function ()
                  W[p] = I;
                end);
              end;
            end;
          end;table.clear(F);table.clear(C);Z();
        end; local function W()
          e(); local C = u[25]; if not (C.opt) then
            return;
          end;C = z == "Max" and 3 or z == "Strong" and 2;t = C or 1; local F, J, p = settings().Rendering, G("Lighting"), workspace.Terrain;k(F, "QualityLevel", Enum.QualityLevel.Level01);k(F, "MeshPartDetailLevel", Enum.MeshPartDetailLevel.Level01);pcall(function ()
            k(UserSettings():GetService("UserGameSettings"), "SavedQualityLevel", Enum.SavedQualitySetting.QualityLevel1);
          end);F, C = next, {GlobalShadows = false, ShadowSoftness = 0, FogEnd = 9000000000, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, Brightness = math.min(J.Brightness, 2)}; for I, r in F, C, nil do
            k(J, I, r);
          end; if t >= 3 then
            k(J, "Technology", Enum.Technology.Compatibility);
          end;C = {Decoration = false, WaterWaveSize = 0, WaterWaveSpeed = 0, WaterReflectance = 0, WaterTransparency = 1}; for F, I in next, C, nil do
            k(p, F, I);
          end; for C, C in ipairs(J:GetChildren()) do
            if C:IsA("PostEffect") then
              k(C, "Enabled", false);
            elseif C:IsA("Atmosphere") then
              k(C, "Density", 0);k(C, "Haze", 0);k(C, "Glare", 0);
            elseif C:IsA("Clouds") then
              k(C, "Enabled", false);
            end;
          end;xw("opt", workspace.DescendantAdded, s);p = P;p[#p + 1] = workspace;Z();E.at = 0;
        end;table.insert(u[20].cleanup, e); local C = u[20];C.optLeft = function ()
          local C = #P- d; return C + 1;
        end;X = R(H, "Optimizer", "opt", false, W);H:Dropdown("Optimizer Mode", {"Balanced", "Strong", "Max"}, "Strong", function (C)
          z = C;C = u[25]; if C.opt then
            W();
          end;
        end, false, nil, X):When(X); local function W(C)
          local F = u[20]; if F.fpsShow then
            local F = u[20];F.fpsShow(C);
          end;
        end;H:Slider("FPS and Ping Size", 60, 160, 100, function (C)
          local F = u[20]; if F.fpsSize then
            local F = u[20];F.fpsSize(C);
          end;
        end, "%", 1, nil, (R(H, "Show FPS And Ping", "fpsHud", true, W))); local C, F, E = T("Folder", {}), setmetatable, {__mode = "k"}; local J, P, X = F({}, E), {ClientRenderedAssets = true, PlacedEggRenders = true }, u[20];X.hidden = C; local function F(E)
          local X = u[1]; return tonumber(E:GetAttribute("OwnerUserId") or E.Name:match("^(%d+)_")) == X.UserId;
        end; local function E(X)
          local p = F(X);X = nil; if p then
            local F = u[25];X = F.hideMine;
          else
            X = p;
          end; local F; if X then
            F = X;
          else
            local X = not p; if p then
              F = X;
            else
              local X = u[25];F = X.hideOthers;
            end;
          end; return F;
        end; local function F(X)
          if X.Parent ~= C then
            if E(X) then
              J[X] = X.Parent;X.Parent = C;
            end;
          end;
        end; local function X()
          for p, e in next, J, nil do
            if not (E(p)) then
              J[p] = nil; if e.Parent then
                if p.Parent == C then
                  p.Parent = e;
                end;
              end;
            end;
          end; local C = u[25]; local E, J = C.hideMine; if E then
            J = E;
          else
            C = u[25];J = C.hideOthers;
          end; for C in next, P, nil do
            E = workspace:FindFirstChild(C); for p, p in ipairs(E and E:GetChildren() or {}) do
              F(p);
            end;xw("hide" .. C, E and J and E.ChildAdded, function (C)
              task.defer(F, C);
            end);
          end;xw("hideW", J and workspace.ChildAdded, function (C)
            if P[C.Name] then
              task.defer(X);
            end;
          end);
        end;table.insert(u[20].cleanup, function ()
          local C, F = u[25], u[25];C.hideMine = false;F.hideOthers = false;X();
        end); local C = T("ScreenGui", {Name = "", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = - 1000, Enabled = false, Parent = gethui and gethui() or G("CoreGui")}); local F = T("Frame", {Parent = C, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0});table.insert(u[20].cleanup, function ()
          C:Destroy();
        end); local E = Hw({name = "Render", gap = 180, at = 1 / 0}); local J;n = R(H, "Disable 3D Render", "no3d", false, function (P)
          local X, X = u[61], u[61];pcall(u[61].Set3dRenderingEnabled, u[61], not P); local X, p, e = pcall, setfpscap; if P then
            local I;I, e = u[25], math.min(u[25].fpsCap, 40);
          else
            e = P;
          end; local I; if e then
            I = e;
          else
            local e = u[25];I = e.fpsCap;
          end;X(p, I);pcall(function ()
            local X = settings().Rendering; if P then
              J = J or X.QualityLevel;X.QualityLevel = Enum.QualityLevel.Level01;
            elseif J then
              local p = u[25]; if not (p.opt) then
                X.QualityLevel = J;J = nil;
              end;
            end;
          end);C.Enabled = P;E.at = P and os.clock() + 180 or 1 / 0;
        end);F.BackgroundColor3 = Color3.new(1, 1, 1);a(H, "Background Color", "no3dColor", {"White", "Black"}, "White", function (J)
          F.BackgroundColor3 = J == "White" and Color3.new(1, 1, 1) or Color3.new(0, 0, 0);
        end, false, nil, n):When(n);E.on = function ()
          local F = u[25]; return F.no3d;
        end;E.fn = function ()
          local F, F = u[61], u[61];pcall(u[61].Set3dRenderingEnabled, u[61], true);task.wait(2); local F = u[25]; if F.no3d then
            local F, F = u[61], u[61];pcall(u[61].Set3dRenderingEnabled, u[61], false);
          end;
        end; local F, E, J = G("StarterGui"), setmetatable, {__mode = "k"}; local P, X, p = E({}, J), setmetatable, {__mode = "k"}; local e, I, r = X({}, p), {}, {}; local function X(p)
          e[p] = (e[p] or 0) + 1;p.Enabled = false;
        end; local function p(c)
          if c:IsA("LayerCollector") then
            if c == C then
              return;
            elseif P[c] ~= nil then
              return;
            end;
          else
            return;
          end;P[c] = c.Enabled;I[#I + 1] = c:GetPropertyChangedSignal("Enabled"):Connect(function ()
            local C = u[25]; if not (C.hideUI) then
              return;
            end; if c.Enabled then
              P[c] = true;X(c);
            else
              C = e[c]; if C then
                if C > 0 then
                  e[c] = e[c]- 1;
                else
                  P[c] = false;
                end;
              else
                P[c] = false;
              end;
            end;
          end); if c.Enabled then
            X(c);
          end;
        end; local C = u[20];C.hideUI = function (C)
          local X = u[25]; if X.hideUI == C then
            return;
          end;X = u[25];X.hideUI = C;X = u[1]; local c = X:FindFirstChildOfClass("PlayerGui");xw("hideUI", C and c and c.ChildAdded, p); if C then
            for C, C in ipairs(c and c:GetChildren() or {}) do
              p(C);
            end; local C, p = ipairs, table.pack(Enum.CoreGuiType:GetEnumItems()); for c, z in C(vm_unpack(p)) do
              if z ~= Enum.CoreGuiType.All then
                if F:GetCoreGuiEnabled(z) then
                  c = r;c[#c + 1] = z;pcall(F.SetCoreGuiEnabled, F, z, false);
                end;
              end;
            end;
          else
            for C, C in ipairs(I) do
              C:Disconnect();
            end; for C, p in next, P, nil do
              if C.Parent then
                if p then
                  C.Enabled = true;
                end;
              end;
            end;X = r; for C, C in ipairs(X) do
              pcall(F.SetCoreGuiEnabled, F, C, true);
            end;table.clear(P);table.clear(e);table.clear(I);r = {};
          end;
        end;J = u[25];J.hideUI = false;W = u[20]; if W.hudUI then
          n = u[20];n.hudUI(H);
        end; local H = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.ExtraBold); local W = Color3.fromRGB(58, 255, 55); local C = Color3.fromRGB(255, 214, 84); local F = Color3.fromRGB(255, 96, 96); local J = Color3.fromRGB(150, 150, 158); local P = K:State("FPS and Ping Position", {}); local X, p, e, I, r; local c, z, t, s, k = 1, 0, 0; local function d()
          if e then
            local Z = workspace.CurrentCamera; local O = Z and Z.ViewportSize or Vector2.new(1280, 720);O = if O.X < 1 then Vector2.new(1280, 720) else
              O;Z = e;Z.Scale = math.clamp(O.X * 0.085 / 132, 0.7, 1.4) * c;
            end;
          end; local function Z(O, a, N, _)
            local Ww = {Parent = p, BackgroundTransparency = 1, Position = UDim2.fromOffset(O, 9), Size = UDim2.fromOffset(a, 16), Text = _ or "", TextColor3 = N, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, FontFace = H}; return T("TextLabel", Ww);
          end; local function H()
            if X then
              X:Destroy();
            end;X, p, e, I, r, s, k, z = nil, nil, nil, nil, nil, nil, nil, 0;
          end; local function O()
            H();X = T("ScreenGui", {DisplayOrder = 58, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}); local a = P.Value;p = T("Frame", {Parent = X, Active = true, BackgroundColor3 = Color3.fromRGB(24, 24, 28), BackgroundTransparency = 0.28, BorderSizePixel = 0, Size = UDim2.fromOffset(132, 34), Position = type(a) == "table" and type(a.XOffset) == "number" and type(a.YOffset) == "number" and UDim2.new(tonumber(a.XScale) or 0, a.XOffset, tonumber(a.YScale) or 0, a.YOffset) or UDim2.fromOffset(16, 16)});T("UICorner", {Parent = p, CornerRadius = UDim.new(0, 12)});T("UIStroke", {Parent = p, Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.9});e = T("UIScale", {Parent = p});d();I = Z(12, 34, W);Z(48, 22, J, "FPS");T("Frame", {Parent = p, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, BorderSizePixel = 0, Position = UDim2.new(0, 74, 0.5, 0), Size = UDim2.fromOffset(1, 14)});r = Z(82, 30, W);Z(113, 14, J, "ms");a = X;a.Parent = gethui and gethui() or G("CoreGui"); local J, X, e, Z;p.InputBegan:Connect(function (a)
              if not (J) then
                if a.UserInputState == Enum.UserInputState.Begin then
                  local N = u[20]; if N.press(a) then
                    local N, _, Ww = a.UserInputType == Enum.UserInputType.Touch and a or nil, Vector2.new(a.Position.X, a.Position.Y), p.Position;J, X, e, Z = true, N, _, Ww;
                  end;
                end;
              end;
            end);xw("fpsDrag", G("UserInputService").InputChanged, function (a)
              local N = J and p and (X and a == X or (if X then not X else a.UserInputType == Enum.UserInputType.MouseMovement)); if N then
                local N, _ = Vector2.new(a.Position.X, a.Position.Y)- e, p;_.Position = UDim2.new(Z.X.Scale, Z.X.Offset + N.X, Z.Y.Scale, Z.Y.Offset + N.Y);
              end;
            end);xw("fpsEnd", G("UserInputService").InputEnded, function (e)
              local Z = J and (X and e == X or (if X then not X else e.UserInputType == Enum.UserInputType.MouseButton1)); if Z then
                J = false; if p then
                  e = p.Position;P:Set({XScale = e.X.Scale, XOffset = e.X.Offset, YScale = e.Y.Scale, YOffset = e.Y.Offset});
                end;
              end;
            end);
          end; if workspace.CurrentCamera then
            L(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), d);
          end;table.insert(u[20].cleanup, H); local J = u[20];J.fpsSize = function (J)
            c = math.clamp((tonumber(J) or 100) / 100, 0.6, 1.6);d();
          end; local J = u[20];J.fpsShow = function (J)
            if J then
              O();
            else
              H();
            end;
          end;n = u[61];xw("fpsC", n.RenderStepped, function (H)
            if not (I) then
              return;
            end;H = math.clamp(H, 0.001, 1); local n, J = z <= 0 and 1 / H; if n then
              J = n;
            else
              local P = z;J = P + (1 / H- z) * (1- math.exp(- H * 8));
            end;z = J; if os.clock() < t then
              return;
            end;t = os.clock() + 0.2;n = math.floor(z + 0.5); if tostring(n) ~= s then
              s = tostring(n); local H, P, X, p = I, I, s, n >= 100 and W or n >= 50 and C or F;H.Text = X;P.TextColor3 = p;
            end;J, n = pcall(function ()
              return G("Stats").Network.ServerStatsItem["Data Ping"]:GetValue();
            end); local H = math.floor((J and n or 0) + 0.5); if tostring(H) ~= k then
              k = tostring(H); local n, J, P, X = r, r, k, H <= 90 and W or H <= 180 and C or F;n.Text = P;J.TextColor3 = X;
            end;
          end);E = u[20];E.fpsShow(u[25].fpsHud ~= false);
        end);

      D("50_system#4", function ()
        local H = {["Target Areas"] = 1, ["Target Specific Eggs"] = 1, ["Place Rarities"] = 1, ["Place Specific Eggs"] = 1, ["Hatch Specific Eggs"] = 1, ["Blacklist Sell Pets"] = 1, ["Blacklist Sell Eggs"] = 1, ["Specific Species to Fuse"] = 1, ["Favorite Mutations"] = 1, ["Always Favorite Species"] = 1, ["Catch Butterflies"] = 1, ["Mutate Target Eggs"] = 1, ["ESP Show Info"] = 1, ["ESP Player Info"] = 1, ["Webhook Eggs"] = 1, ["HUD Items"] = 1}; for W, W in ipairs(K.Opts) do
          if W.Multi then
            if H[W.Name] then
              W.Empty = "All";W:Set(W.Value, true);
            end;
          end;
        end;
      end);
      K.QuickDefaults = {pins = {"Player > Movement > Speed Boost", "Player > Movement > Boost Speed"}, keys = {["Player > Movement > Speed Boost"] = "Q"}, groups = {}, hud = true };

      D("quickbar", function ()
        K:Quick();
      end);
      D("finderhud", function () end);

      D("lang", function ()
        local H = u[20];H.langUI();
      end);

      D("configtab", function ()
        K:ConfigTab();
      end);

      D("float", function ()
        K:Float();
      end);
      D("50_system#5", function () end);
      D("52_finder#1", function () end);
      D("53_promo#1", function () end);
      D("53_promo#2", function () end);
      D("56_shrine#1", function () end);
      D("57_fake#1", function () end);
      D("58_promo#1", function () end);

      D("90_run#1", function ()
        local q = {Mutate = true, Bloom = true, Combat = true, Machine = true, Banjo = true, Crossing = true, Tundra = true, TundraForge = true, TundraThaw = true, Lab = true, Bounty = true }; for H, H in ipairs(qw) do
          if q[H.name] then
            H.vis = true;
          end;
        end; local function q(H)
          local y = u[20]; return y.rank[H.name] or H.pri or 9;
        end; local function H(y)
          local W, A = pcall(y.on); return W and A;
        end; local function y()
          table.sort(qw, function (W, A)
            local G, f = W.mover and q(W) or 99, A.mover and q(A) or 99; if G ~= f then
              return G < f;
            end; return W.i < A.i;
          end);
        end; local W, A = u[20], u[20];W.order = function ()
          local W = u[20]; if W.unblock then
            local W = u[20];W.unblock();
          end;y();
        end;A.rank2 = q;y(); local function y(W)
          local A = u[20]; local G, f = A.lock; if G then
            A = u[20];f = A.lock();
          else
            f = G;
          end; return f ~= nil and W.name ~= f;
        end; local function W()
          local A = u[20]; if A.invisBusy then
            local G, f = u[20], u[20];G.busyAt = f.busyAt or os.clock();f, G = u[20], os.clock()- u[20].busyAt; if G > 20 then
              local G, f = u[20], u[20];G.invisBusy = false;f.busyAt = nil;
            end;
          else
            local G = u[20];G.busyAt = nil;
          end;A = u[20]; local G, f = A.invisBusy; if G then
            f = G;
          else
            A = nil;A, f = u[20], os.clock() < (u[20].invisSettle or 0);
          end; return f;
        end; local A = u[20];A.needVis = function (A, G)
          local f = A.vis; return (if type(f) == "function" then f(G) else f) == true;
        end; local function A(G)
          return G.rank or q(G);
        end; local q = u[20];q.better = function (q)
          local G = u[20]; for f, f in ipairs(G.queue or {}) do
            if f ~= q then
              if not (f.aux) then
                return A(f) < math.max(q.erank or 0, A(q));
              end;
            end;
          end; return false;
        end; local function q(G, f, h)
          local D = u[20]; if D.lagoonGate then
            local j = u[20]; if not (j.lagoonGate(G, h)) then
              return false;
            end;
          end;D = u[20]; if D.tundraGate then
            local j = u[20]; if not (j.tundraGate(G, h)) then
              return false;
            end;
          end;D = u[20]; if D.labGate then
            local j = u[20]; if not (j.labGate(G, h)) then
              return false;
            end;
          end;D = u[20]; if D.bountyGate then
            local j = u[20]; if not (j.bountyGate(G, h)) then
              return false;
            end;
          end;D = u[20]; local j = D.needVis(G, f); if j then
            D = u[20]; if D.invisible() then
              G.flipped = true;f = u[20]; if not (f.body(false)) then
                return false;
              end;
            end;
          end; if not (j) then
            f = u[20]; if f.invisWant() then
              D = u[20]; if not (D.invisible()) then
                if G.name ~= "Steal" then
                  local G = u[20];G.body(true);
                end;
              end;
            end;
          end; return h();
        end; local function G(f, h)
          local D = u[4]; if D then
            yw(D); local j = os.clock(); while true do
              local S = D.busy and u[56]; if not (S and os.clock()- j < 10) then
                break;
              end;task.wait();
            end; if D.busy then
              D.busy = false; if u[4] == D then
                u[4] = nil;
              end;
            end;
          end; local D = {};u[4], f.busy, f.t0, f.plan, f.idle, f.erank = f, true, os.clock(), h, nil, A(f);f.capped = nil;f.rid = D;f.beat = nil; local j = f.tok; local function S()
            local T = u[56] and f.tok == j and H(f) and B() and not y(f) and not W(); return T;
          end;task.spawn(function ()
            local j, T = pcall(function ()
              if not (q(f, h, S)) then
                return "prep";
              end; return f.run(h, S);
            end);f.acted = j and T == true; if not (j) then
              local q = u[11];q(f.name .. ": " .. tostring(T):sub(1, 60), "err");
            end; if T == "prep" then
              f.at = math.max(f.at, os.clock() + 2);
            end; if f.flipped then
              if not (f.acted) then
                if os.clock()- f.t0 < 8 then
                  f.at = math.max(f.at, os.clock() + 2);
                end;
              end;
            end; if f.rid ~= D then
              return;
            end;f.flipped = nil;j = u[8]; local q, h = j(), u[15];T = h(); if q then
              if q.PlatformStand then
                j = u[20]; if j.lock then
                  h = u[20]; if not (h.lock()) then
                    q.PlatformStand = false;
                  end;
                else
                  q.PlatformStand = false;
                end;
              end;
            end; if T then
              if not (T.Anchored) then
                j = u[33];T.AssemblyLinearVelocity = j;
              end;
            end;h, T = u[20], u[20];f.busy, f.idle, f.plan, h.mvEnd = false, nil, nil, os.clock();T.lastMV = f; if u[4] == f then
              u[4] = nil;
            end;
          end);
        end; local function q(f)
          if f.ready then
            local h, D = pcall(f.ready); return h and D;
          end; return f.lastWant ~= false;
        end; local function f(h, D)
          local j, S = A(h), A(D); if j ~= S then
            return j < S;
          end; return h.i < D.i;
        end; local function h()
          local D, j = {}, u[20];j.schedTok = D; while true do
            local S, T = u[56]; if S then
              j = u[20];T = j.schedTok == D;
            else
              T = S;
            end; if not T then
              break;
            end;S, T = xpcall(function ()
              local D, j, n, i = os.clock(), {}, {}, ipairs; for C, F in i(qw) do
                if F.mover then
                  if F ~= u[4] then
                    if D >= (F.benchTo or 0) then
                      if F.on then
                        if H(F) then
                          C = q(F);F.inq = C and true or nil; if C then
                            F.rank = type(C) == "number" and C or nil;j[#j + 1], n[#n + 1] = F, F;
                          elseif not (F.ready) then
                            if D >= F.at then
                              F.rank = nil;n[#n + 1] = F;
                            end;
                          end;
                        end;
                      end;
                    end;
                  end;
                end;
              end;table.sort(j, f);table.sort(n, f); local q, f = u[20], u[20];q.queue = j;f.queueAt = D;q = u[4]; if q then
                if q.maxRun then
                  i, j = true, q.maxRun; if type(j) == "function" then
                    i, j = pcall(j);
                  else
                  end;f = i and tonumber(j) and D- (q.beat or q.t0 or D)- j; if f then
                    if f > 0 then
                      if not (q.capped) then
                        q.capped, q.benchTo = true, D + 60; local C = u[11];C("Task time limit reached, next task", "warn");yw(q);
                      end;
                    end;
                  end; if f then
                    if f > 10 then
                      if q.busy then
                        if u[4] == q then
                          q.busy = false;q.idle = nil;q.plan = nil;u[4] = nil;
                        end;
                      end;
                    end;
                  end;
                end;
              end;q = W(); if if q then
                not q
              else
                B() then
                  i = ipairs; for q, W in i(n) do
                    q, f = u[4], y(W); local y, B = not f; if f then
                      B = y;
                    else
                      local f, C = not q; if q then
                        local F, E = q.soft or q.idle; if F then
                          E = F;
                        else
                          local F, V = W.preempt; if F then
                            V = F;
                          else
                            local J, o = W.name == "Steal"; if J then
                              j = u[20];o = j.dawnNow;
                            else
                              o = J;
                            end; if o then
                              J = u[20];V = J.dawnNow();
                            else
                              V = o;
                            end;
                          end; if V then
                            local J, o = q.hold; if J then
                              F = u[21];o = (F());
                            else
                              o = J;
                            end;E = not o;
                          else
                            E = V;
                          end;
                        end;C = E and A(W) < q.erank;
                      else
                        C = f;
                      end;B = C or W.urgent and not q.hold;
                    end; if B then
                      if not (W.aux) then
                        y = u[20]; if y.stealDawn then
                          local y = u[20]; if y.stealDawn(A(W)) then
                            break;
                          end;
                        end;
                      end; if D < W.at then
                        if W.inq then
                          break;
                        end; continue;
                      elseif W.busy then
                        if W.inq then
                          break;
                        end; continue;
                      end;W.at = D + W.gap; local y, A = pcall(W.want); if y then
                        if A == "wait" then
                          break;
                        end;
                      end;W.lastWant = y and A ~= nil and A ~= false; if W.lastWant then
                        if u[4] == q then
                          G(W, A); break;
                        end;
                      end;
                    end;
                  end;
                end;i = ipairs; for q, y in i(qw) do
                  n, j = u[56] and not y.mover; if n then
                    q = y.busy;j = if q then D- (y.bAt or D) > 30 else
                      not q;
                    else
                      j = n;
                    end; if j then
                      if D >= y.at then
                        if y.on then
                          if H(y) then
                            y.at = D + y.gap;y.bAt = D;y.busy = true;task.spawn(function ()
                              pcall(y.fn);y.busy = false;
                            end);
                          end;
                        end;
                      end;
                    end;
                  end;
                end, debug.traceback); if not S then
                  local q = u[20];q.schedErr = T;q = u[11];q("Scheduler: " .. tostring(T):sub(1, 60), "err");
                end;task.wait(0.25);
                end;
                end; local function q()
                  local H, y = xpcall(h, debug.traceback); if not (H) then
                    local H = u[20];H.schedErr = "outer: " .. tostring(y);
                  end;
                end;task.spawn(q);L(Q, function ()
                  if u[56] then
                    local H, H = u[20], os.clock()- (u[20].queueAt or os.clock()); if H > 15 then
                      local H, H = u[20], os.clock()- (u[20].schedAt or 0); if H > 15 then
                        local H = u[20];H.schedAt = os.clock();H = u[11];H("Scheduler restarted", "warn");task.spawn(q);
                      end;
                    end;
                  end;
                end); local q = Hw({name = "Guard", gap = 0.5});q.on = function ()
                  local H, y = u[4] ~= nil and u[4].name ~= "Treadmill"; if H then
                    local W = u[20];y = (W.hold or 0) == 0;
                  else
                    y = H;
                  end;H = nil; if y then
                    local W = u[20];H = not W.lock();
                  else
                    H = y;
                  end; return H;
                end;q.fn = function ()
                  local H = u[15]; local y = H(); if y then
                    if y.Anchored then
                      q.n = (q.n or 0) + 1; if q.n >= 2 then
                        q.n = 0;u[13](function ()
                          return true;
                        end);
                      end;
                    else
                      q.n = 0;
                    end;
                  else
                    q.n = 0;
                  end;
                end; local q = Hw({name = "Info", gap = 1});q.on = function ()
                  return true;
                end;q.fn = function ()
                  local q = u[20]; if q.tick then
                    local q = u[20];l("tick", q.tick);
                  end;
                end;
                end);
                m.SphinxHubSaeCleanup = function ()
                  local q = u[1];
                  local H, y = q.Character;
                  if H then
                    q = u[1];
                    y = q.Character:GetAttribute("InvisApplied");
                  else
                    y = H;
                  end;
                  u[56] = false;
                  q = u[20];
                  for W, W in ipairs(q.cleanup or {}) do
                    pcall(W);
                  end;
                  for q, q in ipairs(g) do
                    pcall(q.Disconnect, q);
                  end;
                  H = u[25];
                  H.god = false;
                  pcall(Qw);
                  H = u[8];
                  if H() then
                    pcall(Lw, u[8]());
                  end;
                  pcall(K.Destroy, K);
                  if m.StopSphinxLink then
                    pcall(m.StopSphinxLink);
                  end;
                  m.SphinxHubSaeCleanup = nil;
                  task.spawn(function ()
                    for q = 1, 2, 1 do
                      task.wait(0.5);q = u[9];q("RF/Treadmill/AskDoff");
                    end; if y then
                      local q = u[20];q.respawn(true);
                    end;
                  end);
                end;
                K:Finish();
                if #x > 0 then
                  pcall(writefile, "ChilliLibrary/SAE_LoadErrors.txt", os.date("!%Y-%m-%d %H:%M:%S") .. " Sphinx SAE\10" .. table.concat(x, "\10"));
                end;
                pcall(writefile, "ChilliLibrary/SAE_LoadPart.txt", "done");
                pcall(getgenv().SphinxHubLoadStep, 10);
