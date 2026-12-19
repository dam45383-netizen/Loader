--[[
    SPHINX UI v5.1
    Desain = dump "Chloeex" (ukuran, warna, font, radius diambil langsung dari dump): sidebar + group tab, header (title,
    pill "N on", search, inbox, min, close), accordion section, Quick Settings (panel kanan), popup dropdown, resize handle.
    Asset (icon + background) = download dari GitHub sekali lalu di-cache (writefile + getcustomasset). Tanpa animasi.
    API kompatibel dengan Sphinx lama (CreateWindow, Tab, Button, Toggle, Slider, Textbox,
    Dropdown, Keybind, ColorPicker, Accordion/Group, Paragraph, Section, Divider, Label).

    local Sphinx = loadstring(game:HttpGet("RAW_URL_FILE_INI"))()
    local Window = Sphinx:CreateWindow({
        Title = "Sphinx", Footer = nil,          -- Footer kosong = nama game otomatis
        Tier = "Free", ToggleKey = Enum.KeyCode.RightShift,
        Size = Vector2.new(640, 390), Demo = false, StartHidden = false,
        Icon = nil, Background = nil,            -- opsional: asset sendiri (getcustomasset / rbxassetid)
        IconUrl = nil, BackgroundUrl = nil,      -- opsional: link gambar lain (otomatis didownload + cache)
        SupportedGames = {123}, KickIfNotSupported = false,
    })
    local Tab = Window:Tab({Title = "Home", Icon = "home", Group = "MAIN"})
    local Acc = Tab:Accordion({Title = "Farm", Icon = "sword", Desc = "opsional", Open = true})
    Acc:Toggle({Title = "Auto Farm", Flag = "AutoFarm", Default = false, Callback = function(v) end})
    Acc:Slider({Title = "Speed", Flag = "Speed", Min = 1, Max = 100, Step = 1, Default = 50, Suffix = "%", Callback = function(v) end})
    Acc:Dropdown({Title = "Mode", Flag = "Mode", Options = {"A", "B"}, Default = "A", Multi = false, Callback = function(v) end})
    Acc:Textbox({Title = "Name", Flag = "Name", Placeholder = "...", Numeric = false, Callback = function(t) end})
    Acc:Keybind({Title = "Hotkey", Flag = "Hotkey", Default = Enum.KeyCode.X, Callback = function(k) end})
    Acc:ColorPicker({Title = "Color", Flag = "Color", Default = Color3.new(1, 1, 1), Callback = function(c) end})
    Acc:Button({Title = "Run", Primary = false, Callback = function() end})   -- tanpa Desc = tombol Chloeex 30px
    Acc:Button({Title = "Run", Desc = "dengan deskripsi", Callback = function() end})
    Acc:Paragraph({Title = "Info", Desc = "teks, <b>rich text</b> aktif"})
    Tab:Section("Judul") / Tab:Divider() / Tab:Label("teks") / Tab:Paragraph({Title, Desc})

    Window:Notify(title, msg, "info" | "ok" | "warn" | "bad", detik)   -- juga masuk ke tombol Inbox di header
    Tab:SetBadge(n)               -- badge merah di kanan tab (0 = sembunyi)
    Card (icon + judul + isi berwarna, tombol opsional):
      Acc:Card({Icon = "gem", Title = "Diamond Gacha", Desc = {{"Diamonds ", {"20,710", "white"}, "  |  Rolls left ", {"20", "white"}}},
                Button = {Text = "Roll", Callback = function() end}})  -- Desc: string RichText ATAU daftar baris; :Set(title, desc, icon)
    Acc:ButtonRow({Buttons = {{Title = "A", Callback = f}, {Title = "B", Callback = g}}})
    Status card melayang (draggable, di bawah chip):
      local H = Window:Card({Icon = "gem", Lines = {"Auto Gacha", {{"Diamonds ", {"20,710", "green"}}}}, Spin = false, Duration = nil})
      H:SetLines({...}) / H:SetLine(i, line) / H:SetIcon(ic, color) / H:Spin(true) / H:Destroy();  Window:ClearCards()
    Tab Settings + Config (grup TOOLS) otomatis ada; Window:SettingsTab() hanya mengembalikan tab itu.
    CreateWindow({ChipText = "..."}) -- teks baris bawah chip FPS/ping
    Window:Toggle() / Window:Destroy() / Window:SaveConfig(n) / Window:LoadConfig(n) / Window:ListConfigs()
    Window:Get("Flag") -> nilai flag

    Icon tab: nama ("home", "settings", "donate", "sword", "training", "pets", "shop", "shell",
    "events", "bot", "chat"), angka/rbxassetid, atau {sheetId, x, y} (sprite 48x48).
    Icon tab juga bisa nama dari pack: "house" / "lucide:house" (lucide), "craft:nama" (craft), "pack:sword" / "pack:vehicle/tank"
    (Loader/Icons.lua). Dimuat lazy + di-cache. Icon launcher (tombol buka/tutup) = icon window (ICON_URL, di-cache sekali);
    CreateWindow({LauncherIcon = "rbxassetid://..."}) untuk ganti. Background = BG_URL; ganti via Background / BackgroundUrl.
]]

local Sphinx = {}
Sphinx.Version = "5.1"

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Http = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Market = game:GetService("MarketplaceService")

----------------------------------------------------------------------
-- STORAGE + ASSET (pola loader: download dari GitHub -> writefile -> getcustomasset)
----------------------------------------------------------------------
local CFG = "SPHINX_HUB"
local CFGS = CFG .. "/configs"
pcall(function()
    if makefolder then
        if not isfolder(CFG) then makefolder(CFG) end
        if not isfolder(CFGS) then makefolder(CFGS) end
    end
end)

local function validImg(b)
    if type(b) ~= "string" or #b < 64 then return false end
    return b:sub(1, 4) == "\137PNG" or b:sub(1, 2) == "\255\216" or b:sub(1, 4) == "RIFF"
end

local function gh(u) return (u:gsub("^https://github%.com/([^/]+)/([^/]+)/blob/", "https://raw.githubusercontent.com/%1/%2/")) end

-- download sekali -> writefile -> getcustomasset (nama file ikut hash URL, jadi ganti URL = file baru otomatis)
local function getAsset(name, url)
    if not (writefile and isfile and getcustomasset) then return "" end
    url = gh(url or "")
    local h = 5381
    for i = 1, #url do h = (h * 33 + url:byte(i)) % 4294967296 end
    local path = CFG .. "/" .. name:gsub("%.png$", "") .. "_" .. h .. ".png"
    local okF, has = pcall(isfile, path)
    if okF and has then
        local okA, id = pcall(getcustomasset, path)
        if okA and id then return id end
    end
    if url ~= "" then
        local okG, body = pcall(function() return game:HttpGet(url) end)
        if okG and validImg(body) then
            pcall(writefile, path, body)
            local okA, id = pcall(getcustomasset, path)
            if okA and id then return id end
        end
    end
    return ""
end

local ICON_URL = gh("https://github.com/dam45383-netizen/Loader/blob/main/file_00000000bf0c8211963745088f39f37d.png")
local BG_URL = gh("https://github.com/dam45383-netizen/Loader/blob/main/image_e013a18b.png")

----------------------------------------------------------------------
-- THEME (palet dari dump Chloeex)
----------------------------------------------------------------------
local T = {
    bg = Color3.fromRGB(13, 13, 15),
    card = Color3.fromRGB(21, 21, 24),
    card2 = Color3.fromRGB(27, 27, 31),
    chip = Color3.fromRGB(24, 24, 27),
    tabOn = Color3.fromRGB(26, 26, 30),
    stroke = Color3.fromRGB(37, 37, 42),
    stroke2 = Color3.fromRGB(44, 44, 50),
    line = Color3.fromRGB(30, 30, 35),
    text = Color3.fromRGB(242, 242, 246),
    dim = Color3.fromRGB(150, 150, 158),
    dimmer = Color3.fromRGB(104, 104, 112),
    scroll = Color3.fromRGB(64, 64, 70),
    accent = Color3.fromRGB(142, 142, 147),
    ok = Color3.fromRGB(48, 209, 88),
    bad = Color3.fromRGB(255, 69, 58),
    warn = Color3.fromRGB(255, 204, 0),
}
local WHITE = Color3.new(1, 1, 1)

local function pickFont(name, fb)
    local ok, f = pcall(function() return Enum.Font[name] end)
    if ok and f then return f end
    return fb
end
local F_BOLD = pickFont("BuilderSansBold", Enum.Font.GothamBold)
local F_MED = pickFont("BuilderSansMedium", Enum.Font.GothamMedium)
local F_GLYPH = Enum.Font.GothamBold

-- sprite icon (id sheet, x, y) diambil dari dump; nama mengikuti tab tempat icon itu dipakai
local ICONS = {
    check = {"rbxassetid://16898612819", 710, 869},
    chevron = {"rbxassetid://16898612819", 869, 759},
    search = {"rbxassetid://16898613699", 918, 857},
    home = {"rbxassetid://16898613509", 820, 147},
    globe = {"rbxassetid://16898613509", 771, 563},
    inbox = {"rbxassetid://16898612819", 820, 257},
    settings = {"rbxassetid://16898613777", 771, 257},
    donate = {"rbxassetid://16898613044", 404, 918},
    sword = {"rbxassetid://16898613777", 967, 759},
    training = {"rbxassetid://16898613044", 967, 906},
    pets = {"rbxassetid://16898613699", 771, 257},
    shop = {"rbxassetid://16898613044", 869, 612},
    shell = {"rbxassetid://16898613353", 514, 771},
    events = {"rbxassetid://16898612819", 355, 918},
    bot = {"rbxassetid://16898613869", 918, 906},
    chat = {"rbxassetid://16898613613", 563, 820},
    terminal = 106783148545356, calendar = 114792700814035, timer = 85473888890506, wifi = 104669375183960, users = 115398113982385,
    toggle = 90411952142550, ["toggle-right"] = 90411952142550, ["message-circle"] = 127255077587058, discord = 127255077587058,
    sliders = 85538382643347, ["layout-dashboard"] = 139929981863901, clock = 121808839832144,
}

local ICOALIAS = {alias = { -- nama lama / nama pendek -> nama lucide
    home = "house", sliders = "sliders-horizontal", chevron = "chevron-down", close = "x", cross = "x", paw = "paw-print", sort = "arrow-up-down", starfill = "star",
    trash = "trash-2", trash2 = "trash-2", delete = "trash-2", refresh = "refresh-cw", checkcircle = "circle-check", success = "circle-check", xcircle = "circle-x", error = "circle-x",
    help = "circle-question-mark", question = "circle-question-mark", shieldcheck = "shield-check", alert = "triangle-alert", warning = "triangle-alert", warn = "triangle-alert",
    logout = "log-out", exit = "log-out", signout = "log-out", external = "external-link", more = "ellipsis", dots = "ellipsis", filter = "funnel",
    pin = "map-pin", location = "map-pin", mappin = "map-pin", undo = "undo-2", dollar = "circle-dollar-sign", cash = "circle-dollar-sign", money = "circle-dollar-sign", coin = "circle-dollar-sign",
    dice = "dice-5", drop = "droplet", snow = "snowflake", zoomin = "zoom-in", zoomout = "zoom-out", userplus = "user-plus", unlock = "lock-open", mute = "volume-x", volume = "volume-2", sound = "volume-2",
    message = "message-square", chat = "message-square", comment = "message-square", tree = "tree-pine", toggle = "toggle-right", layout = "layout-dashboard", columns = "columns-2", sidebar = "panel-left",
    apps = "layout-grid", grid = "layout-grid", barchart = "chart-column", stats = "chart-column", chart = "chart-column", trending = "trending-up", graph = "trending-up", rank = "chevrons-up",
    arrowup = "arrow-up", arrowdown = "arrow-down", arrowleft = "arrow-left", arrowright = "arrow-right", chevronup = "chevron-up", chevrondown = "chevron-down", chevronleft = "chevron-left", chevronright = "chevron-right",
    eyeoff = "eye-off", gear = "settings", cog = "settings", lightning = "zap", bolt = "zap", flash = "zap", crosshairs = "crosshair", aim = "crosshair", email = "mail", time = "clock",
    picture = "image", photo = "image", movie = "video", edit = "pencil", world = "globe", web = "globe", internet = "wifi", award = "medal", cup = "trophy", fire = "flame",
    hamburger = "menu", controller = "gamepad", gaming = "gamepad", vehicle = "car", add = "plus", remove = "minus", download2 = "download", fullscreen = "maximize", expand = "maximize", collapse = "minimize",
    night = "moon", day = "sun", magic = "sparkles", idea = "lightbulb", hourglass2 = "hourglass", password = "key", secure = "lock",
}}

-- ICON PACK (3 sumber, dimuat lazy saat pertama dipakai lalu di-cache di getgenv):
--   lucide  = Footagesus/Icons (lucide)      -> "lucide:house"  atau cukup "house"
--   craft   = Footagesus/Icons (craft)       -> "craft:name"
--   pack    = dam45383-netizen/Loader Icons.lua (fantasy/scifi/vehicle/game, 1030 icon) -> "pack:sword" / "pack:vehicle/tank"
-- Nama polos (tanpa prefix) dicari berurutan: ICONS bawaan -> lucide -> craft -> pack.
local resolveIcon
do
    local EnvG = (getgenv and getgenv()) or _G
    EnvG.__SPHINX_PACKS = EnvG.__SPHINX_PACKS or {}
    local P = EnvG.__SPHINX_PACKS
    local BASE = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/"
    local MINE = "https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/Icons.lua"

    local function fetchPack(url)
        for i = 1, 3 do
            local ok, res = pcall(function() return loadstring(game:HttpGet(url))() end)
            if ok and type(res) == "table" then return res end
            task.wait(0.4 * i)
        end
        warn("[SPHINX] gagal memuat ikon: " .. url)
        return false -- false = sudah dicoba & gagal (jangan diulang tiap panggilan)
    end
    local function getPack(key)
        if P[key] == nil then
            if key == "mine" then
                P.mine = fetchPack(MINE)
                if P.mine and type(P.mine.List) == "table" then
                    local set = {}
                    for _, full in ipairs(P.mine.List) do
                        set[full] = true
                        set[full:match("[^/]+$")] = true
                    end
                    P.mineSet = set
                end
            else
                P[key] = fetchPack(BASE .. key .. "/dist/Icons.lua")
            end
        end
        return P[key] or nil
    end

    local cache = {}
    local function lookup(name)
        local from, rest = name:match("^(%a+):(.+)$")
        if from then name = rest end
        local key = name:lower()
        if from == "icons" or from == "my" then from = "pack" end

        if from == nil or from == "lucide" then
            local l = getPack("lucide")
            local img = l and (l[key] or l[ICOALIAS.alias[key] or key])
            if type(img) == "string" and img ~= "" then return img end
        end
        if from == nil or from == "craft" then
            local c = getPack("craft")
            local set = c and c.Icons
            local e = set and (set[name] or set[key] or set[key .. "-stroke"])
            if e and c.Spritesheets and c.Spritesheets[tostring(e.Image)] then
                return c.Spritesheets[tostring(e.Image)], e.ImageRectPosition, e.ImageRectSize
            end
        end
        if from == nil or from == "pack" then
            local m = getPack("mine")
            if m and P.mineSet and (P.mineSet[name] or P.mineSet[key]) then
                local tmp = Instance.new("ImageLabel")
                local ok = pcall(m.apply, tmp, P.mineSet[name] and name or key)
                local img, off, size = tmp.Image, tmp.ImageRectOffset, tmp.ImageRectSize
                tmp:Destroy()
                if ok and img ~= "" then return img, off, size end
            end
        end
    end
    resolveIcon = function(name) -- -> image, rectOffset, rectSize (nil kalau tidak ketemu)
        if type(name) ~= "string" or name == "" then return nil end
        local c = cache[name]
        if c == nil then
            local img, off, size = lookup(name)
            c = img and {img, off, size} or false
            cache[name] = c
        end
        if c then return c[1], c[2], c[3] end
    end
end

local function setIcon(img, ic)
    local spec = ic
    if type(ic) == "string" and ICONS[ic] then spec = ICONS[ic] end
    if type(spec) == "table" then
        img.Image = spec[1]
        img.ImageRectOffset = Vector2.new(spec[2], spec[3])
        img.ImageRectSize = Vector2.new(48, 48)
    elseif type(spec) == "number" then
        img.Image = "rbxassetid://" .. tostring(spec)
    elseif type(spec) == "string" then
        if spec:find("rbx", 1, true) == 1 or spec:find("http", 1, true) == 1 then
            img.Image = spec
            return
        end
        local image, off, size = resolveIcon(spec)
        if image then
            img.Image = image
            img.ImageRectOffset = off or Vector2.new()
            img.ImageRectSize = size or Vector2.new()
        else
            img.Image = spec
        end
    end
end

local function isImageSpec(ic)
    if type(ic) == "table" or type(ic) == "number" then return true end
    if type(ic) == "string" then
        if ICONS[ic] then return true end
        if ic:find("rbx", 1, true) or ic:find("http", 1, true) then return true end
        -- nama ikon dari pack (lucide / craft / pack): hanya nama ASCII >= 2 huruf, supaya huruf/emoji biasa tetap jadi teks
        if #ic >= 2 and ic:match("^[%a][%w%-_:/]*$") and resolveIcon(ic) then return true end
    end
    return false
end

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    if props then for k, v in pairs(props) do o[k] = v end end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o)
end

local function stroke(o, color, th, tr)
    return new("UIStroke", {Color = color or T.stroke, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end

local function label(parent, props)
    local d = {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Font = F_MED, TextSize = 13, TextColor3 = T.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }
    for k, v in pairs(props) do d[k] = v end
    return new("TextLabel", d, parent)
end

-- chevron = sprite 16x16 dari dump (menghadap kanan), dipakai accordion / dropdown / quick panel
local function chevron(parent, props)
    local d = {BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(16, 16), ImageColor3 = T.dim, ScaleType = Enum.ScaleType.Stretch}
    for k, v in pairs(props) do d[k] = v end
    local img = new("ImageLabel", d, parent)
    setIcon(img, "chevron")
    return img
end

local function play(o, p) -- tanpa animasi: properti langsung diset
    for k, v in pairs(p) do pcall(function() o[k] = v end) end
    return {Play = function() end, Cancel = function() end}
end

local function textW(txt, size, font)
    local w = #tostring(txt) * size * 0.58
    pcall(function() w = TextService:GetTextSize(tostring(txt), size, font or F_BOLD, Vector2.new(1000, 100)).X end)
    return w
end

local function fire(cb, ...)
    if not cb then return end
    local ok, err = pcall(cb, ...)
    if not ok then warn("[Sphinx] " .. tostring(err)) end
end

local function toKey(n)
    local ok, v = pcall(function() return Enum.KeyCode[n] end)
    if ok then return v end
    return nil
end

local function guiHost()
    local ok, p = pcall(function() return gethui and gethui() end)
    if ok and p then return p end
    ok, p = pcall(function() return game:GetService("CoreGui") end)
    if ok and p then return p end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- drag generik: onBegin(pos) -> state, onMove(dx, dy, state, moved, pos), onEnd(moved, state)
local function track(handle, onBegin, onMove, onEnd)
    handle.InputBegan:Connect(function(input)
        local ut = input.UserInputType
        if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
        local start = input.Position
        local state = nil
        if onBegin then state = onBegin(start) end
        local moved, ended = false, false
        local conn
        conn = UIS.InputChanged:Connect(function(i)
            local it = i.UserInputType
            if it == Enum.UserInputType.MouseMovement or it == Enum.UserInputType.Touch then
                local dx, dy = i.Position.X - start.X, i.Position.Y - start.Y
                if not moved and (math.abs(dx) > 4 or math.abs(dy) > 4) then moved = true end
                if onMove then onMove(dx, dy, state, moved, i.Position) end
            end
        end)
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End and not ended then
                ended = true
                if conn then conn:Disconnect() end
                if onEnd then onEnd(moved, state) end
            end
        end)
    end)
end

local function hoverFx(btn, st, hoverBg, baseBg, baseTr)
    baseBg = baseBg or btn.BackgroundColor3
    baseTr = baseTr or btn.BackgroundTransparency
    btn.MouseEnter:Connect(function()
        play(btn, {BackgroundColor3 = hoverBg or T.card2, BackgroundTransparency = math.min(baseTr, 0.2)}, 0.15)
        if st then play(st, {Color = T.stroke2}, 0.15) end
    end)
    btn.MouseLeave:Connect(function()
        play(btn, {BackgroundColor3 = baseBg, BackgroundTransparency = baseTr}, 0.2)
        if st then play(st, {Color = T.stroke}, 0.2) end
    end)
end

----------------------------------------------------------------------
-- HELPER CARD (dipakai Tab:Card / Paragraph dan Window:Card)
----------------------------------------------------------------------
local TweenService = game:GetService("TweenService")
local COL = {
    white = Color3.fromRGB(255, 255, 255), gray = Color3.fromRGB(161, 161, 161), red = Color3.fromRGB(255, 69, 58),
    green = Color3.fromRGB(48, 209, 88), blue = Color3.fromRGB(77, 163, 255), yellow = Color3.fromRGB(255, 204, 0),
    orange = Color3.fromRGB(255, 159, 10), cyan = Color3.fromRGB(100, 210, 255), purple = Color3.fromRGB(191, 90, 242),
    pink = Color3.fromRGB(255, 105, 180),
}
local function toColor3(c)
    if typeof(c) == "Color3" then return c end
    if type(c) == "string" then
        local k = c:lower()
        if COL[k] then return COL[k] end
        if typeof(T[k]) == "Color3" then return T[k] end
        local h = c:match("^#?(%x%x%x%x%x%x)$")
        if h then return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)) end
        local s3 = c:match("^#(%x%x%x)$")
        if s3 then return Color3.fromRGB(tonumber(s3:sub(1, 1), 16) * 17, tonumber(s3:sub(2, 2), 16) * 17, tonumber(s3:sub(3, 3), 16) * 17) end
    elseif type(c) == "table" and #c >= 3 then
        return Color3.fromRGB(c[1], c[2], c[3])
    end
    return nil
end
local function toHex(c)
    return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
-- line: string (RichText mentah) ATAU list segmen {"teks"} / {"teks", warna} / {Text=, Color=}; opsi baris: Color=, Size=
local function renderLine(line)
    if type(line) ~= "table" then return tostring(line), nil, nil end
    local out = {}
    for _, seg in ipairs(line) do
        if type(seg) == "table" then
            local txt = esc(seg.Text or seg[1] or "")
            local col = toColor3(seg.Color or seg[2])
            if col then txt = '<font color="' .. toHex(col) .. '">' .. txt .. "</font>" end
            out[#out + 1] = txt
        else
            out[#out + 1] = esc(seg)
        end
    end
    return table.concat(out), line.Color, line.Size
end
-- Desc boleh string atau daftar baris -> satu string RichText
local function descText(d)
    if type(d) == "table" then
        local parts = {}
        for i, ln in ipairs(d) do parts[i] = (renderLine(ln)) end
        return table.concat(parts, "\n")
    end
    return d ~= nil and tostring(d) or ""
end
-- icon di tengah parent: gambar (nama / id / sprite) atau teks / emoji
local function putIcon(parent, ic, size, color, z)
    local obj
    if isImageSpec(ic) then
        local raw = type(ic) == "number" or (type(ic) == "string" and (ic:find("rbx", 1, true) == 1 or ic:find("http", 1, true) == 1))
        obj = new("ImageLabel", {Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ImageColor3 = raw and WHITE or (color or T.text), ScaleType = Enum.ScaleType.Fit, ZIndex = z or 1}, parent)
        setIcon(obj, ic)
    else
        obj = label(parent, {Name = "Icon", Text = tostring(ic), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size + 10, size + 10), TextXAlignment = Enum.TextXAlignment.Center, TextSize = math.floor(size * 0.85), TextColor3 = color or T.text, TextTruncate = Enum.TextTruncate.None, ZIndex = z or 1})
    end
    return obj
end

----------------------------------------------------------------------
-- WINDOW
----------------------------------------------------------------------
function Sphinx:CreateWindow(C)
    C = C or {}
    local lp = Players.LocalPlayer
    local host = guiHost()
    local prev = host:FindFirstChild("Sphinx")
    if prev then prev:Destroy() end

    local gui = new("ScreenGui", {Name = "Sphinx", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 100})
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    gui.Parent = host

    local conns = {}
    local function bind(sig, fn)
        local c = sig:Connect(fn)
        conns[#conns + 1] = c
        return c
    end
    gui.Destroying:Connect(function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    end)

    local ICON = C.Icon or getAsset("sphinx_icon.png", C.IconUrl or ICON_URL) -- icon kiri atas UI + launcher
    local BG = C.Background or getAsset("sphinx_bg.png", C.BackgroundUrl or BG_URL)
    BG = BG or ""

    ------------------------------------------------------------------
    -- CONFIG (flag -> nilai, tersimpan per game)
    ------------------------------------------------------------------
    local Data = {Features = {}}
    local Reg = {}
    local curName = tostring(game.PlaceId)
    local loading = false
    local winSize = C.Size or Vector2.new(640, 390)

    local function cpath(n) return CFGS .. "/" .. tostring(n) .. ".json" end
    local function readCfg(n)
        local ok, d = pcall(function()
            if isfile and isfile(cpath(n)) then return Http:JSONDecode(readfile(cpath(n))) end
            return nil
        end)
        if ok and type(d) == "table" and type(d.Features) == "table" then return d end
        return nil
    end
    local AUTO_FILE = CFG .. "/autoload.txt"
    local function saveCfg(n)
        n = (tostring(n or curName):gsub("[^%w%-_ ]", ""))
        if n == "" then n = curName end
        curName = n
        Data.Size = {W = math.floor(winSize.X), H = math.floor(winSize.Y)}
        pcall(function() writefile(cpath(n), Http:JSONEncode(Data)) end)
        return n
    end
    local autoName = nil
    pcall(function()
        if isfile and isfile(AUTO_FILE) then
            local n = readfile(AUTO_FILE)
            local d = readCfg(n)
            if d then Data, curName, autoName = d, n, n end
        end
    end)
    local function persist(flag, v)
        if not flag or loading then return end
        Data.Features[flag] = v
    end

    ------------------------------------------------------------------
    -- UKURAN WINDOW
    ------------------------------------------------------------------
    local MINW, MINH = 460, 300
    local TOP = 60 -- ruang atas untuk chip FPS/ping
    local winPos = nil
    local curPos = Vector2.new(0, 0)
    local function applySize()
        local d = Data.Size
        if type(d) == "table" and d.W and d.H then
            winSize = Vector2.new(math.max(MINW, d.W), math.max(MINH, d.H))
        end
    end
    applySize()

    local function viewport()
        local s = gui.AbsoluteSize
        if s.X < 10 or s.Y < 10 then
            local cam = workspace.CurrentCamera
            s = cam and cam.ViewportSize or Vector2.new(1280, 720)
        end
        return s
    end
    local function effSize()
        local vp = viewport()
        return Vector2.new(math.min(winSize.X, vp.X - 16), math.min(winSize.Y, vp.Y - TOP - 8))
    end

    ------------------------------------------------------------------
    -- TOAST
    ------------------------------------------------------------------
    local toastHolder = new("Frame", {Name = "Toasts", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.new(0, 280, 1, -28), BackgroundTransparency = 1, ZIndex = 200}, gui)
    new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom}, toastHolder)
    local toastN = 0
    local inboxHist = {}
    local markUnread = function() end
    local function notify(title, msg, kind, dur)
        kind = kind or "info"
        dur = dur or 3.5
        toastN = toastN + 1
        local col = (kind == "ok" and T.ok) or (kind == "bad" and T.bad) or (kind == "warn" and T.warn) or T.text
        inboxHist[#inboxHist + 1] = {title = tostring(title or ""), msg = tostring(msg or ""), col = col}
        if #inboxHist > 30 then table.remove(inboxHist, 1) end
        markUnread()
        local wrap = new("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = toastN, ZIndex = 201}, toastHolder)
        local f = new("Frame", {Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(320, 0), BackgroundColor3 = T.card, BorderSizePixel = 0, ZIndex = 202}, wrap)
        corner(f, 10) stroke(f, T.stroke2, 1, 0)
        local bar = new("Frame", {Size = UDim2.new(0, 3, 1, -20), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 203}, f)
        corner(bar, 2)
        label(f, {Text = tostring(title or ""), Position = UDim2.fromOffset(22, 9), Size = UDim2.new(1, -32, 0, 16), Font = F_BOLD, TextSize = 13, ZIndex = 203})
        label(f, {Text = tostring(msg or ""), Position = UDim2.fromOffset(22, 26), Size = UDim2.new(1, -32, 0, 24), TextSize = 12, TextColor3 = T.dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 203})
        local gone = false
        local function leave()
            if gone then return end
            gone = true
            if not f.Parent then return end
            play(f, {Position = UDim2.fromOffset(320, 0)}, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            task.wait(0.26)
            if not wrap.Parent then return end
            play(wrap, {Size = UDim2.new(1, 0, 0, 0)}, 0.18)
            task.wait(0.2)
            wrap:Destroy()
        end
        local hit = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 210}, f)
        hit.MouseButton1Click:Connect(leave)
        play(f, {Position = UDim2.fromOffset(0, 0)}, 0.4, Enum.EasingStyle.Back)
        task.delay(dur, leave)
    end

    -- API lama: SupportedGames = {placeId / gameId}, KickIfNotSupported = true
    if type(C.SupportedGames) == "table" and #C.SupportedGames > 0 then
        local okGame = false
        for _, id in ipairs(C.SupportedGames) do
            if id == game.PlaceId or id == game.GameId then okGame = true break end
        end
        if not okGame then
            task.defer(function()
                notify("Game not supported", "Place ID " .. tostring(game.PlaceId), "bad", 5)
                if C.KickIfNotSupported then
                    task.wait(5)
                    pcall(function() lp:Kick("NOT SUPPORTED - SPHINX\n" .. tostring(game.PlaceId)) end)
                end
            end)
        end
    end

    ------------------------------------------------------------------
    -- SHELL + MAIN
    ------------------------------------------------------------------
    local sz0 = effSize()
    local shell = new("Frame", {Name = "DropShadowHolder", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(sz0.X, sz0.Y), Visible = false}, gui)
    local winScale = new("UIScale", {Scale = 1}, shell)
    local main = new("ImageLabel", {Name = "Main", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BorderSizePixel = 0, Image = BG, ImageColor3 = Color3.fromRGB(217, 217, 217), ScaleType = Enum.ScaleType.Crop, ClipsDescendants = true}, shell)
    corner(main, 12) stroke(main, T.stroke2, 1, 0)
    local dimV = Data.Features["UI_Dim"]
    if type(dimV) ~= "number" then dimV = 35 end
    local scrim = new("Frame", {Name = "PageScrim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = dimV / 100, BorderSizePixel = 0}, main)
    corner(scrim, 12)

    -- SIDEBAR
    local side = new("Frame", {Name = "Sidebar", Size = UDim2.new(0, 138, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, main)
    local brand = new("Frame", {Name = "Brand", Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Active = true}, side)
    local logo = new("ImageLabel", {Name = "Logo", Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(12, 13), BackgroundColor3 = Color3.fromRGB(30, 30, 34), BorderSizePixel = 0, Image = ICON, ScaleType = Enum.ScaleType.Crop}, brand)
    corner(logo, 7)
    logo.BackgroundTransparency = (ICON ~= "") and 1 or 0
    local titleText = C.Title or "Sphinx"
    if ICON == "" then
        label(logo, {Text = string.upper(string.sub(titleText, 1, 1)), Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 14})
    end
    local titleL = label(brand, {Name = "Title", Text = titleText, Position = UDim2.fromOffset(46, 9), Size = UDim2.new(1, -54, 0, 18), Font = F_BOLD, TextSize = 15})
    local footL = label(brand, {Name = "Footer", Text = C.Footer or "", Position = UDim2.fromOffset(46, 27), Size = UDim2.new(1, -54, 0, 14), TextSize = 12, TextColor3 = T.dim})
    if not C.Footer then
        task.spawn(function()
            local ok, info = pcall(function() return Market:GetProductInfo(game.PlaceId) end)
            if ok and info and info.Name and footL.Parent then footL.Text = info.Name end
        end)
    end

    local tabScroll = new("ScrollingFrame", {Name = "ScrollTab", Size = UDim2.new(1, 0, 1, -106), Position = UDim2.fromOffset(0, 54), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, side)
    new("UIPadding", {PaddingTop = UDim.new(0, 0), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, tabScroll)
    new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, tabScroll)

    local ufoot = new("Frame", {Name = "UserFooter", Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 1, -52), BackgroundTransparency = 1}, side)
    new("Frame", {Name = "Hairline", Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0), BackgroundColor3 = T.line, BorderSizePixel = 0}, ufoot)
    local head = new("ImageLabel", {Name = "Headshot", Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(12, 13), BackgroundColor3 = Color3.fromRGB(30, 30, 34), BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(lp.UserId) .. "&w=100&h=100"}, ufoot)
    corner(head, 13)
    label(ufoot, {Name = "Username", Text = lp.DisplayName, Position = UDim2.fromOffset(46, 10), Size = UDim2.new(1, -54, 0, 15), TextSize = 12})
    local tierL = label(ufoot, {Name = "Tier", Text = "", Position = UDim2.fromOffset(46, 26), Size = UDim2.new(1, -54, 0, 14), Font = F_BOLD, TextSize = 11, RichText = true})
    local fps = 60
    local function refreshTier()
        tierL.Text = string.format('<font color="#96969E">%s</font><font color="#686870">  ·  %d FPS</font>', tostring(C.Tier or "Free"), fps)
    end
    refreshTier()

    new("Frame", {Name = "SidebarLine", Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(138, 0), BackgroundColor3 = T.line, BorderSizePixel = 0}, main)

    -- CONTENT
    local content = new("Frame", {Name = "Content", Size = UDim2.new(1, -139, 1, 0), Position = UDim2.fromOffset(139, 0), BackgroundTransparency = 1}, main)
    local top = new("Frame", {Name = "Top", Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Active = true}, content)
    local pageTitle = label(top, {Name = "PageTitle", Text = "", Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 142, 1, 0), Font = F_BOLD, TextSize = 16})
    new("Frame", {Name = "Hairline", Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 46), BackgroundColor3 = T.line, BorderSizePixel = 0}, content)

    local tools = new("Frame", {Name = "Tools", Size = UDim2.new(0, 0, 0, 28), Position = UDim2.new(1, -9, 0, 9), AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X}, top)
    new("UIListLayout", {Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, tools)

    local pill = new("TextButton", {Name = "ActivePill", Size = UDim2.fromOffset(50, 28), BackgroundColor3 = T.chip, Text = "", AutoButtonColor = false, LayoutOrder = 2}, tools)
    corner(pill, 8) stroke(pill, T.stroke, 1, 0)
    local pillL = label(pill, {Text = "● 0 on", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 12, TextColor3 = T.ok, TextTruncate = Enum.TextTruncate.None})

    local sbox = new("TextBox", {Name = "SearchBox", Size = UDim2.fromOffset(110, 28), BackgroundColor3 = T.card2, BorderSizePixel = 0, Text = "", PlaceholderText = "Search", PlaceholderColor3 = T.dimmer, TextColor3 = T.text, Font = F_MED, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, LayoutOrder = 3}, tools)
    corner(sbox, 8) stroke(sbox, T.stroke, 1, 0)
    new("UIPadding", {PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 8)}, sbox)
    local sIcon = new("ImageLabel", {Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, -20, 0, 7), BackgroundTransparency = 1, ImageColor3 = T.dimmer}, sbox)
    setIcon(sIcon, "search")

    local function toolBtn(order)
        local b = new("TextButton", {Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.chip, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = order}, tools)
        corner(b, 8)
        b.MouseEnter:Connect(function() play(b, {BackgroundTransparency = 0}, 0.15) end)
        b.MouseLeave:Connect(function() play(b, {BackgroundTransparency = 1}, 0.2) end)
        return b
    end
    local inboxB = toolBtn(4)
    inboxB.Name = "Inbox"
    local inboxIcon = new("ImageLabel", {Name = "ImageLabel", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ImageColor3 = T.dim}, inboxB)
    setIcon(inboxIcon, "inbox")
    local unreadDot = new("Frame", {Name = "Unread", Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(17, 4), BackgroundColor3 = T.bad, BorderSizePixel = 0, ZIndex = 3, Visible = false}, inboxB)
    corner(unreadDot, 4)
    local minB = toolBtn(5)
    minB.Name = "Min"
    new("Frame", {Size = UDim2.fromOffset(12, 2), Position = UDim2.fromOffset(8, 13), BackgroundColor3 = T.dim, BorderSizePixel = 0}, minB)
    local closeB = toolBtn(6)
    closeB.Name = "Close"
    local closeBars = {}
    for i = 1, 2 do
        closeBars[i] = new("Frame", {Size = UDim2.fromOffset(13, 2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.dim, BorderSizePixel = 0, Rotation = (i == 1) and 45 or -45}, closeB)
    end

    local layers = new("Frame", {Name = "Layers", Size = UDim2.new(1, 0, 1, -47), Position = UDim2.fromOffset(0, 47), BackgroundTransparency = 1}, content)

    -- POPUPS (dropdown)
    local popups = new("Frame", {Name = "Popups", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40}, main)
    local catcher = new("TextButton", {Name = "Catcher", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 40, Visible = false}, popups)
    local popupClose = nil
    local function closePopup()
        if popupClose then
            local f = popupClose
            popupClose = nil
            f()
        end
        catcher.Visible = false
    end
    catcher.MouseButton1Click:Connect(closePopup)

    -- INBOX: riwayat notifikasi (titik merah = ada yang belum dibaca)
    local inboxOpen = false
    markUnread = function() if not inboxOpen then unreadDot.Visible = true end end
    local function openInbox()
        closePopup()
        inboxOpen = true
        unreadDot.Visible = false
        catcher.Visible = true
        local pw = 250
        local n = math.min(#inboxHist, 6)
        local ph = (n == 0) and 48 or (n * 50 + 12)
        local ap = inboxB.AbsolutePosition - popups.AbsolutePosition
        local px = math.clamp(ap.X + inboxB.AbsoluteSize.X - pw, 8, math.max(8, popups.AbsoluteSize.X - pw - 8))
        local py = ap.Y + inboxB.AbsoluteSize.Y + 6
        local pf = new("Frame", {Size = UDim2.fromOffset(pw, 0), Position = UDim2.fromOffset(px, py), BackgroundColor3 = T.card, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 41}, popups)
        corner(pf, 10) stroke(pf, T.stroke2, 1, 0)
        if n == 0 then
            label(pf, {Text = "No notifications", Size = UDim2.new(1, 0, 0, 48), TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12, TextColor3 = T.dim, ZIndex = 42})
        else
            for i = 1, n do
                local e = inboxHist[#inboxHist - i + 1]
                local y = 6 + (i - 1) * 50
                local dot = new("Frame", {Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(12, y + 10), BackgroundColor3 = e.col, BorderSizePixel = 0, ZIndex = 42}, pf)
                corner(dot, 3)
                label(pf, {Text = e.title, Position = UDim2.fromOffset(26, y + 3), Size = UDim2.new(1, -36, 0, 16), Font = F_BOLD, TextSize = 13, ZIndex = 42})
                label(pf, {Text = e.msg, Position = UDim2.fromOffset(26, y + 20), Size = UDim2.new(1, -36, 0, 16), TextSize = 11, TextColor3 = T.dim, ZIndex = 42})
            end
        end
        play(pf, {Size = UDim2.fromOffset(pw, ph)}, 0.2)
        popupClose = function()
            inboxOpen = false
            play(pf, {Size = UDim2.fromOffset(pw, 0)}, 0.15)
            task.delay(0.17, function() pf:Destroy() end)
        end
    end
    inboxB.MouseButton1Click:Connect(openInbox)

    -- RESIZE GRIP
    local grip = new("Frame", {Name = "resize", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, Active = true, ZIndex = 60}, shell)
    for _, p in ipairs({{-16, -16}, {-22, -16}, {-16, -22}}) do
        local d = new("Frame", {Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, p[1], 1, p[2]), BackgroundColor3 = T.dimmer, BorderSizePixel = 0, ZIndex = 61}, grip)
        corner(d, 1)
    end

    ------------------------------------------------------------------
    -- LAYOUT + DRAG + RESIZE
    ------------------------------------------------------------------
    local function layoutWin()
        local vp = viewport()
        local sz = effSize()
        local x, y
        if winPos then x, y = winPos.X, winPos.Y else x, y = (vp.X - sz.X) / 2, (vp.Y - sz.Y) / 2 end
        x = math.clamp(x, 8, math.max(8, vp.X - sz.X - 8))
        y = math.clamp(y, TOP, math.max(TOP, vp.Y - sz.Y - 8))
        if winPos then winPos = Vector2.new(x, y) end
        curPos = Vector2.new(x, y)
        shell.Size = UDim2.fromOffset(sz.X, sz.Y)
        shell.Position = UDim2.fromOffset(x, y)
    end
    layoutWin()
    bind(gui:GetPropertyChangedSignal("AbsoluteSize"), layoutWin)

    local function makeDrag(handle)
        track(handle,
            function() winPos = curPos return curPos end,
            function(dx, dy, st, moved)
                if moved and st then
                    winPos = Vector2.new(st.X + dx, st.Y + dy)
                    layoutWin()
                end
            end)
    end
    makeDrag(top)
    makeDrag(brand)

    track(grip,
        function() winPos = curPos return effSize() end,
        function(dx, dy, st)
            if not st then return end
            local vp = viewport()
            local mxW = math.max(MINW, vp.X - 8 - curPos.X)
            local mxH = math.max(MINH, vp.Y - 8 - curPos.Y)
            winSize = Vector2.new(math.clamp(st.X + dx, MINW, mxW), math.clamp(st.Y + dy, MINH, mxH))
            layoutWin()
        end,
        nil)

    ------------------------------------------------------------------
    -- LAUNCHER (selalu tampil: buka / tutup)
    ------------------------------------------------------------------
    local LSIZE = 64
    local launcher = new("TextButton", {Name = "Launcher", Size = UDim2.fromOffset(LSIZE, LSIZE), Position = UDim2.fromOffset(14, 200), BackgroundColor3 = T.bg, Text = "", AutoButtonColor = false, Visible = true, ZIndex = 90}, gui)
    corner(launcher, 16) stroke(launcher, T.stroke2, 1, 0)
    local LAUNCH_ICON = C.LauncherIcon or ICON
    if LAUNCH_ICON == "" then LAUNCH_ICON = ICON end -- cadangan: icon window kalau executor tanpa file API
    local lImg = new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = LAUNCH_ICON, ScaleType = Enum.ScaleType.Crop, ZIndex = 91}, launcher)
    corner(lImg, 16)
    if LAUNCH_ICON == "" then
        label(launcher, {Text = string.upper(string.sub(titleText, 1, 1)), Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 18, ZIndex = 91})
    end
    local launchPos = nil

    ------------------------------------------------------------------
    -- QUICK SETTINGS (panel kanan: semua toggle, per section)
    ------------------------------------------------------------------
    local togglesAll = {}
    local accAll = {}
    local tabOrder = {}
    local qRefresh = function() end

    local qpanel = new("CanvasGroup", {Name = "SphinxQuickPanel", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.04, 0), BackgroundColor3 = T.bg, BorderSizePixel = 0, GroupTransparency = 1, Visible = false, ZIndex = 20}, shell)
    corner(qpanel, 12) stroke(qpanel, T.stroke2, 1, 0)
    label(qpanel, {Text = "Quick Settings", Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -56, 0, 22), Font = F_BOLD, TextSize = 15, ZIndex = 21})
    local qclose = new("TextButton", {Name = "QClose", Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -10, 0, 11), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = T.chip, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 22}, qpanel)
    corner(qclose, 8)
    new("Frame", {Size = UDim2.fromOffset(12, 2), Position = UDim2.fromOffset(8, 13), BackgroundColor3 = T.dim, BorderSizePixel = 0, ZIndex = 23}, qclose)
    qclose.MouseEnter:Connect(function() play(qclose, {BackgroundTransparency = 0}, 0.15) end)
    qclose.MouseLeave:Connect(function() play(qclose, {BackgroundTransparency = 1}, 0.2) end)

    local qsearch = new("TextBox", {Name = "QSearch", Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 48), BackgroundColor3 = T.card2, BorderSizePixel = 0, Text = "", PlaceholderText = "Search", PlaceholderColor3 = T.dimmer, TextColor3 = T.text, Font = F_MED, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true, ZIndex = 21}, qpanel)
    corner(qsearch, 8) stroke(qsearch, T.stroke, 1, 0)
    new("UIPadding", {PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 8)}, qsearch)
    local qsIcon = new("ImageLabel", {Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, -20, 0, 8), BackgroundTransparency = 1, ImageColor3 = T.dimmer, ZIndex = 22}, qsearch)
    setIcon(qsIcon, "search")

    local qscroll = new("ScrollingFrame", {Size = UDim2.new(1, -20, 1, -98), Position = UDim2.fromOffset(10, 88), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = T.scroll, ScrollBarImageTransparency = 0.4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 21}, qpanel)
    new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, qscroll)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8)}, qscroll)

    local qhandle = new("TextButton", {Name = "QHandle", Size = UDim2.fromOffset(18, 54), Position = UDim2.new(1, -4, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = T.bg, Text = "", AutoButtonColor = false, ZIndex = 21}, shell)
    corner(qhandle, 9) stroke(qhandle, T.stroke2, 1, 0)
    local qhGlyph = chevron(qhandle, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Rotation = 180, ImageColor3 = T.accent, ZIndex = 22})
    qhandle.MouseEnter:Connect(function() play(qhGlyph, {ImageColor3 = T.text}, 0.15) end)
    qhandle.MouseLeave:Connect(function() play(qhGlyph, {ImageColor3 = T.accent}, 0.2) end)

    local qOpen = false
    local qExpanded = {}
    local qFilter = ""
    local qRows, qSecs = {}, {}

    local function qPaint(r)
        local on = r.e.get()
        play(r.box, {BackgroundColor3 = on and T.text or T.card2}, 0.15)
        play(r.bst, {Transparency = on and 1 or 0}, 0.15)
        r.chk.Visible = on
    end

    local function qBuild()
        for _, c in ipairs(qscroll:GetChildren()) do
            if c:IsA("GuiObject") then c:Destroy() end
        end
        qRows, qSecs = {}, {}
        local groups, order = {}, {}
        for _, e in ipairs(togglesAll) do
            local gname = e.acc and e.acc.title or e.tab.name
            local gk = e.tab.name .. "/" .. gname
            local g = groups[gk]
            if not g then
                g = {name = gname, list = {}, key = gk}
                groups[gk] = g
                order[#order + 1] = g
            end
            g.list[#g.list + 1] = e
        end
        local n = 0
        for _, g in ipairs(order) do
            local rows = {}
            for _, e in ipairs(g.list) do
                if qFilter == "" or string.find(string.lower(e.title), qFilter, 1, true) or string.find(string.lower(g.name), qFilter, 1, true) then
                    rows[#rows + 1] = e
                end
            end
            if #rows > 0 then
                local expanded = (qFilter ~= "") or qExpanded[g.key] == true
                n = n + 1
                local sec = new("TextButton", {Name = "qsec", Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.card2, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = n, ZIndex = 22}, qscroll)
                corner(sec, 9)
                label(sec, {Text = g.name, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -94, 1, 0), Font = F_BOLD, TextSize = 14, TextColor3 = expanded and T.text or T.dim, ZIndex = 23})
                local cnt = label(sec, {Name = "cnt", Text = "", Position = UDim2.new(1, -34, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(52, 20), TextXAlignment = Enum.TextXAlignment.Right, Font = F_BOLD, TextSize = 12, TextColor3 = T.ok, ZIndex = 23})
                chevron(sec, {Name = "chev", Position = UDim2.new(1, -10, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), Rotation = expanded and 90 or 0, ZIndex = 23})
                qSecs[#qSecs + 1] = {g = g, cnt = cnt}
                sec.MouseEnter:Connect(function() play(sec, {BackgroundTransparency = 0.5}, 0.12) end)
                sec.MouseLeave:Connect(function() play(sec, {BackgroundTransparency = 1}, 0.15) end)
                sec.MouseButton1Click:Connect(function()
                    qExpanded[g.key] = not qExpanded[g.key]
                    qBuild()
                end)
                if expanded then
                    for _, e in ipairs(rows) do
                        n = n + 1
                        local row = new("TextButton", {Name = "qrow", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.card, Text = "", AutoButtonColor = false, LayoutOrder = n, ZIndex = 22}, qscroll)
                        corner(row, 10) stroke(row, T.stroke, 1, 0)
                        label(row, {Text = e.title, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -52, 1, 0), Font = F_BOLD, TextSize = 14, ZIndex = 23})
                        local box = new("Frame", {Name = "box", Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = T.card2, BorderSizePixel = 0, ZIndex = 23}, row)
                        corner(box, 7)
                        local bst = stroke(box, T.stroke2, 1, 0)
                        local chk = new("ImageLabel", {Name = "Check", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ImageColor3 = T.bg, Visible = false, ZIndex = 24}, box)
                        setIcon(chk, "check")
                        local r = {e = e, box = box, bst = bst, chk = chk}
                        qRows[#qRows + 1] = r
                        qPaint(r)
                        row.MouseEnter:Connect(function() play(row, {BackgroundColor3 = T.card2}, 0.12) end)
                        row.MouseLeave:Connect(function() play(row, {BackgroundColor3 = T.card}, 0.15) end)
                        row.MouseButton1Click:Connect(function() e.set(not e.get()) end)
                    end
                end
            end
        end
    end

    qRefresh = function()
        if not qOpen then return end
        for _, r in ipairs(qRows) do qPaint(r) end
        for _, s in ipairs(qSecs) do
            local c = 0
            for _, e in ipairs(s.g.list) do if e.get() then c = c + 1 end end
            s.cnt.Text = (c > 0) and (c .. " on") or ""
        end
    end

    local function openQuick()
        if qOpen then return end
        closePopup()
        qOpen = true
        qBuild()
        qRefresh()
        qpanel.Visible = true
        qpanel.Position = UDim2.fromScale(0.04, 0)
        qpanel.GroupTransparency = 1
        play(qpanel, {Position = UDim2.fromScale(0, 0), GroupTransparency = 0}, 0.3)
        play(qhandle, {BackgroundTransparency = 1}, 0.15)
        qhandle.Visible = false
    end
    local function closeQuick()
        if not qOpen then return end
        qOpen = false
        play(qpanel, {Position = UDim2.fromScale(0.04, 0), GroupTransparency = 1}, 0.22)
        qhandle.Visible = true
        task.delay(0.24, function() if not qOpen then qpanel.Visible = false end end)
    end
    qhandle.MouseButton1Click:Connect(openQuick)
    qclose.MouseButton1Click:Connect(closeQuick)
    pill.MouseButton1Click:Connect(function() if qOpen then closeQuick() else openQuick() end end)
    qsearch:GetPropertyChangedSignal("Text"):Connect(function()
        qFilter = string.lower(qsearch.Text)
        if qOpen then qBuild() qRefresh() end
    end)

    ------------------------------------------------------------------
    -- OPEN / CLOSE / MENU KEY
    ------------------------------------------------------------------
    local isOpen = false
    local binding = false
    local function openWin()
        if isOpen then return end
        isOpen = true
        layoutWin()
        shell.Visible = true
    end
    local function closeWin()
        if not isOpen then return end
        isOpen = false
        closePopup()
        closeQuick()
        shell.Visible = false
    end
    local function toggleWin() if isOpen then closeWin() else openWin() end end

    local toggleKey = C.ToggleKey or Enum.KeyCode.RightShift
    do
        local mk = Data.Features["UI_MenuKey"]
        if type(mk) == "string" then toggleKey = toKey(mk) or toggleKey end
    end
    bind(UIS.InputBegan, function(i, gp)
        if gp or binding then return end
        if i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode == toggleKey then toggleWin() end
    end)
    minB.MouseButton1Click:Connect(closeWin)

    local closeArmed = false
    closeB.MouseButton1Click:Connect(function()
        if closeArmed then
            gui:Destroy()
            return
        end
        closeArmed = true
        for _, b in ipairs(closeBars) do play(b, {BackgroundColor3 = T.bad}, 0.15) end
        play(closeB, {BackgroundTransparency = 0}, 0.15)
        task.delay(2, function()
            closeArmed = false
            if closeB.Parent then
                for _, b in ipairs(closeBars) do play(b, {BackgroundColor3 = T.dim}, 0.2) end
                play(closeB, {BackgroundTransparency = 1}, 0.2)
            end
        end)
    end)

    local function placeLauncher()
        local vp = viewport()
        if not launchPos then launchPos = Vector2.new(8, math.floor(vp.Y / 2 - LSIZE / 2)) end
        launchPos = Vector2.new(math.clamp(launchPos.X, 4, math.max(4, vp.X - LSIZE - 4)), math.clamp(launchPos.Y, 4, math.max(4, vp.Y - LSIZE - 4)))
        launcher.Position = UDim2.fromOffset(launchPos.X, launchPos.Y)
    end
    placeLauncher()
    track(launcher,
        function() return launchPos end,
        function(dx, dy, st, moved)
            if moved and st then
                launchPos = Vector2.new(st.X + dx, st.Y + dy)
                placeLauncher()
            end
        end,
        function(moved) if not moved then toggleWin() end end)
    bind(gui:GetPropertyChangedSignal("AbsoluteSize"), placeLauncher)

    ------------------------------------------------------------------
    -- COUNTS (pill, badge tab, badge section)
    ------------------------------------------------------------------
    local function refreshCounts()
        local total = 0
        local perTab = {}
        for _, e in ipairs(togglesAll) do
            if e.get() then
                total = total + 1
                perTab[e.tab] = (perTab[e.tab] or 0) + 1
            end
        end
        for _, t in ipairs(tabOrder) do
            local c = perTab[t] or 0
            t.count.Text = tostring(c)
            t.count.Visible = c > 0
        end
        for _, a in ipairs(accAll) do a.recount() end
        pillL.Text = "● " .. total .. " on"
        pill.Size = UDim2.fromOffset(math.max(50, textW(pillL.Text, 12, F_BOLD) + 20), 28)
        qRefresh()
    end

    ------------------------------------------------------------------
    -- CHIP ATAS (FPS + ping), selalu tampil, bisa digeser
    ------------------------------------------------------------------
    local refreshChip
    do
        local text = tostring(C.ChipText or "Sphinx Hub (dragcable)")
        local w = math.max(160, textW(text, 12, F_MED) + 68)
        local chip = new("TextButton", {Name = "TopChip", Size = UDim2.fromOffset(w, 46), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = T.bg, Text = "", AutoButtonColor = false, ZIndex = 95}, gui)
        corner(chip, 14) stroke(chip, T.stroke2, 1, 0)
        local dot = new("Frame", {Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(8, 7), BackgroundColor3 = T.card2, BorderSizePixel = 0, ZIndex = 96}, chip)
        corner(dot, 16)
        -- ikon denyut digambar dari garis (tanpa download)
        local pts = {{7, 16}, {11, 16}, {14, 10}, {19, 23}, {22, 16}, {25, 16}}
        for i = 1, #pts - 1 do
            local a, b = pts[i], pts[i + 1]
            local dx, dy = b[1] - a[1], b[2] - a[2]
            local line = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((a[1] + b[1]) / 2, (a[2] + b[2]) / 2), Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 2), Rotation = math.deg(math.atan2(dy, dx)), BackgroundColor3 = T.text, BorderSizePixel = 0, ZIndex = 97}, dot)
            corner(line, 1)
        end
        local stat = label(chip, {Text = "", Position = UDim2.fromOffset(50, 7), Size = UDim2.new(1, -58, 0, 16), Font = F_BOLD, TextSize = 13, RichText = true, ZIndex = 96})
        label(chip, {Text = text, Position = UDim2.fromOffset(50, 24), Size = UDim2.new(1, -58, 0, 15), Font = F_MED, TextSize = 12, TextColor3 = T.dim, ZIndex = 96})

        local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
        refreshChip = function(f)
            local ok, ms = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if not ok then ok, ms = pcall(function() return lp:GetNetworkPing() * 1000 end) end
            ms = ok and math.floor(ms + 0.5) or 0
            local fc = (f >= 50 and T.ok) or (f >= 30 and T.warn) or T.bad
            local pc = (ms <= 100 and T.ok) or (ms <= 200 and T.warn) or T.bad
            stat.Text = string.format('<font color="%s">%d</font> <font color="#96969E">FPS  ·  </font><font color="%s">%d</font> <font color="#96969E">ms</font>', hex(fc), f, hex(pc), ms)
        end
        refreshChip(60)

        local pos
        track(chip,
            function() pos = Vector2.new(chip.AbsolutePosition.X + w / 2, chip.Position.Y.Offset) return pos end,
            function(dx, dy, st, moved)
                if moved and st then
                    local vp = viewport()
                    chip.Position = UDim2.fromOffset(math.clamp(st.X + dx, w / 2, math.max(w / 2, vp.X - w / 2)), math.clamp(st.Y + dy, 0, math.max(0, vp.Y - 46)))
                end
            end)
    end

    local hbAcc, hbN = 0, 0
    bind(RunService.Heartbeat, function(dt)
        hbAcc = hbAcc + dt
        hbN = hbN + 1
        if hbAcc >= 0.5 then
            fps = math.floor(hbN / hbAcc + 0.5)
            hbAcc, hbN = 0, 0
            if isOpen then refreshTier() end
            refreshChip(fps)
        end
    end)

    ------------------------------------------------------------------
    -- KOMPONEN
    ------------------------------------------------------------------
    local function makeComponents(tab, container, acc)
        local K = {}
        local order = 0
        local function nxt() order = order + 1 return order end

        local function holder(h, auto)
            local hf = new("Frame", {Name = "Holder", Size = UDim2.new(1, 0, 0, h or 0), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nxt()}, container)
            if auto then hf.AutomaticSize = Enum.AutomaticSize.Y end
            return hf
        end
        local function reg(hf, key, deco, isAcc)
            tab.items[#tab.items + 1] = {holder = hf, key = string.lower(tostring(key or "")), acc = acc, deco = deco, isAcc = isAcc}
        end

        local function card(h, clickable, key)
            local hf = holder(h)
            local props = {Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.card, BackgroundTransparency = 0, BorderSizePixel = 0}
            if clickable then props.Text = "" props.AutoButtonColor = false end
            local f = new(clickable and "TextButton" or "Frame", props, hf)
            corner(f, 10)
            local st = stroke(f, T.stroke, 1, 0)
            if clickable then hoverFx(f, st, T.card2, T.card, 0) end
            reg(hf, key)
            return f, st, hf
        end

        local function rowTitle(f, o, defaultTitle, rightPad, h, hasDesc)
            label(f, {Text = tostring(o.Title or defaultTitle), Position = UDim2.fromOffset(14, hasDesc and 8 or 0), Size = UDim2.new(1, -rightPad, 0, hasDesc and 18 or h), Font = F_BOLD, TextSize = 14})
            if hasDesc then
                label(f, {Text = tostring(o.Desc), Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -rightPad, 0, 16), TextSize = 11, TextColor3 = T.dim})
            end
        end

        ----------------------------------------------------------------
        function K:Section(text)
            if type(text) == "table" then text = text.Title or text.Text end
            text = string.upper(tostring(text or ""))
            local hf = holder(24)
            reg(hf, "", true)
            local w = textW(text, 10, F_BOLD)
            label(hf, {Text = text, Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(w + 4, 16), Font = F_BOLD, TextSize = 10, TextColor3 = T.dimmer, TextTruncate = Enum.TextTruncate.None})
            new("Frame", {Position = UDim2.new(0, 10 + w + 12, 0, 12), Size = UDim2.new(1, -(10 + w + 22), 0, 1), BackgroundColor3 = T.line, BorderSizePixel = 0}, hf)
        end

        function K:Divider()
            local hf = holder(10)
            reg(hf, "", true)
            new("Frame", {Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 1), BackgroundColor3 = T.line, BorderSizePixel = 0}, hf)
        end

        function K:Label(text)
            if type(text) == "table" then text = text.Text or text.Title end
            local hf = holder(0, true)
            reg(hf, text, true)
            local f = new("Frame", {Name = "Body", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card, BackgroundTransparency = 0.4, BorderSizePixel = 0}, hf)
            corner(f, 10)
            new("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, f)
            local t = label(f, {Text = tostring(text or ""), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 12, TextColor3 = T.dim, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.None})
            return {Set = function(_, s) t.Text = tostring(s) end}
        end

        -- CARD / PARAGRAPH: icon (kotak kecil) di kiri + judul + isi (RichText / daftar baris berwarna), tombol aksi opsional di kanan
        local function info(o, isCard)
            o = o or {}
            local hasIcon = o.Icon ~= nil and o.Icon ~= "" and o.Icon ~= false
            local act = (isCard and type(o.Button) == "table") and o.Button or nil
            local d0 = descText(o.Desc)
            local hf = holder(0, true)
            reg(hf, tostring(o.Title or "") .. " " .. (d0:gsub("<[^>]+>", "")))
            local f = new("Frame", {Name = "Body", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card, BorderSizePixel = 0}, hf)
            corner(f, 10) stroke(f, T.stroke, 1, 0)
            new("UISizeConstraint", {MinSize = Vector2.new(0, hasIcon and 56 or 0)}, f)
            local tile, ic
            local tx = 14
            if hasIcon then
                tile = new("Frame", {Name = "IconTile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = T.card2, BorderSizePixel = 0}, f)
                corner(tile, 10) stroke(tile, T.stroke2, 1, 0)
                ic = putIcon(tile, o.Icon, 20, T.text)
                tx = 60
            end
            local rightPad = 14
            if act then
                local txt = tostring(act.Text or act.Title or "OK")
                local bw = math.max(64, math.floor(textW(txt, 12) + 26))
                local b = new("TextButton", {Name = "Action", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(bw, 28), BackgroundColor3 = T.card2, BorderSizePixel = 0, AutoButtonColor = false, Text = txt, TextColor3 = T.text, Font = F_BOLD, TextSize = 12}, f)
                corner(b, 8)
                local bst = stroke(b, T.stroke2, 1, 0)
                b.MouseEnter:Connect(function() bst.Color = T.dim end)
                b.MouseLeave:Connect(function() bst.Color = T.stroke2 end)
                b.MouseButton1Click:Connect(function() fire(act.Callback) end)
                rightPad = bw + 24
            end
            local col = new("Frame", {Name = "TextContainer", Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + rightPad), 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, f)
            new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, col)
            new("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10)}, col)
            local common = {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.None}
            local function mk(p) for k, v in pairs(common) do if p[k] == nil then p[k] = v end end return label(col, p) end
            local t1 = mk({Name = "Title", Text = tostring(o.Title or ""), Font = F_BOLD, TextSize = 14, LayoutOrder = 1})
            local t2 = mk({Name = "Content", Text = d0, TextSize = 12, TextColor3 = T.dim, LayoutOrder = 2, Visible = d0 ~= ""})
            local H = {}
            function H:Set(title, desc, icon)
                if title ~= nil then t1.Text = tostring(title) end
                if desc ~= nil then local s = descText(desc) t2.Text = s t2.Visible = s ~= "" end
                if icon ~= nil then H:SetIcon(icon) end
            end
            function H:SetTitle(v) t1.Text = tostring(v) end
            function H:SetDesc(d) local s = descText(d) t2.Text = s t2.Visible = s ~= "" end
            function H:SetIcon(i)
                if not tile then return end
                if ic then ic:Destroy() end
                ic = putIcon(tile, i, 20, T.text)
            end
            function H:SetVisible(v) hf.Visible = v ~= false end
            function H:Destroy() hf:Destroy() end
            return H
        end
        function K:Paragraph(o) return info(o, false) end
        function K:Card(o) return info(o, true) end

        function K:ButtonRow(o)
            local list = (o and o.Buttons) or {}
            local n = math.max(1, #list)
            local keys = {}
            for _, b in ipairs(list) do keys[#keys + 1] = tostring(b.Title) end
            local f = card(46, false, table.concat(keys, " "))
            new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, f)
            new("UIListLayout", {Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, f)
            for i, it in ipairs(list) do
                local main = it.Primary and true or false
                local b = new("TextButton", {Name = "Btn", Size = UDim2.new(1 / n, -math.ceil(8 * (n - 1) / n), 1, 0), BackgroundColor3 = main and T.text or T.card2, BorderSizePixel = 0, AutoButtonColor = false, Text = tostring(it.Title or "Button"), TextColor3 = main and T.bg or T.text, Font = F_BOLD, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = i}, f)
                corner(b, 8)
                local bs = stroke(b, T.stroke2, 1, 0)
                b.MouseEnter:Connect(function() bs.Color = T.dim end)
                b.MouseLeave:Connect(function() bs.Color = T.stroke2 b.BackgroundTransparency = 0 end)
                b.MouseButton1Down:Connect(function() b.BackgroundTransparency = 0.4 end)
                b.MouseButton1Up:Connect(function() b.BackgroundTransparency = 0 end)
                b.MouseButton1Click:Connect(function() fire(it.Callback) end)
            end
        end

        ----------------------------------------------------------------
        function K:Button(o)
            o = o or {}
            local hasDesc = o.Desc ~= nil
            if not hasDesc then
                -- tombol Chloeex: tinggi 30, radius 10, bg (30,30,34) transp 0.3, teks putih transp 0.3, BuilderSansBold 12
                -- Primary = true -> versi aksen (142,142,147) dengan teks solid (seperti "Redeem")
                local hf = holder(30)
                reg(hf, o.Title)
                local primary = o.Primary and true or false
                local b = new("TextButton", {Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundColor3 = primary and T.accent or Color3.fromRGB(30, 30, 34), BackgroundTransparency = 0.3, BorderSizePixel = 0, Text = tostring(o.Title or "Button"), TextColor3 = WHITE, TextTransparency = primary and 0 or 0.3, TextSize = 12, Font = F_BOLD, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false}, hf)
                corner(b, 10)
                b.MouseEnter:Connect(function() play(b, {BackgroundTransparency = 0.1, TextTransparency = 0}, 0.12) end)
                b.MouseLeave:Connect(function() play(b, {BackgroundTransparency = 0.3, TextTransparency = primary and 0 or 0.3}, 0.15) end)
                b.MouseButton1Down:Connect(function() play(b, {BackgroundTransparency = 0.45}, 0.06) end)
                b.MouseButton1Up:Connect(function() play(b, {BackgroundTransparency = 0.1}, 0.12) end)
                b.MouseButton1Click:Connect(function() fire(o.Callback) end)
                return {Fire = function() fire(o.Callback) end, SetTitle = function(_, t) b.Text = tostring(t) end}
            end
            -- dengan Desc: baris kartu (gaya qrow) + chevron sprite
            local h = 54
            local f = card(h, true, o.Title)
            rowTitle(f, o, "Button", 52, h, true)
            local arrow = chevron(f, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ImageColor3 = T.dimmer})
            f.MouseEnter:Connect(function() play(arrow, {Position = UDim2.new(1, -9, 0.5, 0), ImageColor3 = T.text}, 0.15) end)
            f.MouseLeave:Connect(function() play(arrow, {Position = UDim2.new(1, -12, 0.5, 0), ImageColor3 = T.dimmer}, 0.2) end)
            f.MouseButton1Click:Connect(function() fire(o.Callback) end)
            return {Fire = function() fire(o.Callback) end}
        end

        function K:Toggle(o)
            o = o or {}
            local flag = (not o.NoSave) and (o.Flag or o.Title) or nil
            local val = o.Default and true or false
            local sv = flag and Data.Features[flag]
            if type(sv) == "boolean" then val = sv end
            local hasDesc = o.Desc ~= nil
            local h = hasDesc and 54 or 44
            local f = card(h, true, o.Title)
            rowTitle(f, o, flag or "Toggle", 52, h, hasDesc)
            local box = new("Frame", {Name = "box", Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -14, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = val and T.text or T.card2, BorderSizePixel = 0}, f)
            corner(box, 7)
            local bst = stroke(box, T.stroke2, 1, val and 1 or 0)
            local chk = new("ImageLabel", {Name = "Check", Size = UDim2.fromOffset(val and 16 or 0, val and 16 or 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ImageColor3 = T.bg}, box)
            setIcon(chk, "check")

            local function paint(v)
                play(box, {BackgroundColor3 = v and T.text or T.card2}, 0.18)
                play(bst, {Transparency = v and 1 or 0}, 0.18)
                if v then
                    chk.Size = UDim2.fromOffset(6, 6)
                    play(chk, {Size = UDim2.fromOffset(16, 16)}, 0.25, Enum.EasingStyle.Back)
                else
                    play(chk, {Size = UDim2.fromOffset(0, 0)}, 0.12)
                end
            end
            local entry
            local function apply(v, silent)
                val = v and true or false
                paint(val)
                if not silent then
                    persist(flag, val)
                    fire(o.Callback, val)
                end
                refreshCounts()
            end
            entry = {title = tostring(o.Title or flag or "Toggle"), tab = tab, acc = acc, get = function() return val end, set = function(v) apply(v, false) end}
            if not o.NoSave then togglesAll[#togglesAll + 1] = entry end
            if flag then
                Reg[flag] = {Def = o.Default and true or false, Set = function(v, fireCb) apply(v == true, not fireCb) end, Get = function() return val end}
                Data.Features[flag] = val
            end
            f.MouseButton1Click:Connect(function() apply(not val, false) end)
            if o.Callback then task.defer(fire, o.Callback, val) end
            task.defer(refreshCounts)
            return {
                Set = function(_, v, fireCb) apply(v == true, not fireCb) end,
                Get = function() return val end,
            }
        end

        function K:Slider(o)
            o = o or {}
            local flag = o.Flag
            local mn, mx, step = o.Min or 0, o.Max or 100, o.Step or 1
            local val = o.Default or mn
            if flag and type(Data.Features[flag]) == "number" then val = Data.Features[flag] end
            val = math.clamp(val, mn, mx)
            local f = card(56, false, o.Title)
            label(f, {Text = tostring(o.Title or flag or "Slider"), Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -90, 0, 18), Font = F_BOLD, TextSize = 14})
            local chipV = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(44, 22), BackgroundColor3 = T.card2, BorderSizePixel = 0}, f)
            corner(chipV, 7) stroke(chipV, T.stroke, 1, 0)
            local vl = label(chipV, {Text = "", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 12, TextTruncate = Enum.TextTruncate.None})
            local hit = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 0, 20)}, f)
            local bar = new("Frame", {Position = UDim2.new(0, 6, 0.5, -3), Size = UDim2.new(1, -12, 0, 6), BackgroundColor3 = T.stroke2, BorderSizePixel = 0}, hit)
            corner(bar, 3)
            local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.text, BorderSizePixel = 0}, bar)
            corner(fill, 3)
            local knob = new("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, bar)
            corner(knob, 7)
            local kst = stroke(knob, T.bg, 0, 0.4)

            local function fmt(v)
                local s = (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v)
                return s .. (o.Suffix or "")
            end
            local function render(v, animate)
                local a = (mx == mn) and 0 or (v - mn) / (mx - mn)
                if animate then
                    play(fill, {Size = UDim2.fromScale(a, 1)}, 0.15)
                    play(knob, {Position = UDim2.fromScale(a, 0.5)}, 0.15)
                else
                    fill.Size = UDim2.fromScale(a, 1)
                    knob.Position = UDim2.fromScale(a, 0.5)
                end
                local txt = fmt(v)
                vl.Text = txt
                chipV.Size = UDim2.fromOffset(math.max(44, textW(txt, 12) + 20), 22)
            end
            local function set(v, silent, animate)
                v = math.clamp(math.floor(v / step + 0.5) * step, mn, mx)
                v = math.floor(v * 1000 + 0.5) / 1000
                local changed = (v ~= val)
                val = v
                render(v, animate)
                if not silent and changed then fire(o.Callback, v) end
            end
            local function fromX(px, animate)
                local aw = bar.AbsoluteSize.X
                if aw <= 0 then return end
                set(mn + (mx - mn) * math.clamp((px - bar.AbsolutePosition.X) / aw, 0, 1), false, animate)
            end
            track(hit,
                function(pos)
                    tab.scroll.ScrollingEnabled = false
                    play(knob, {Size = UDim2.fromOffset(18, 18)}, 0.12)
                    play(kst, {Thickness = 5}, 0.15)
                    fromX(pos.X, true)
                    return true
                end,
                function(_, _, _, _, pos) fromX(pos.X, false) end,
                function()
                    tab.scroll.ScrollingEnabled = true
                    play(knob, {Size = UDim2.fromOffset(14, 14)}, 0.2, Enum.EasingStyle.Back)
                    play(kst, {Thickness = 0}, 0.2)
                    persist(flag, val)
                    if o.OnRelease then fire(o.OnRelease, val) end
                end)

            set(val, true, false)
            if flag then
                Data.Features[flag] = val
                Reg[flag] = {Def = math.clamp(o.Default or mn, mn, mx), Set = function(v, fireCb) set(tonumber(v) or val, not fireCb, true) end, Get = function() return val end}
            end
            if o.Callback then task.defer(fire, o.Callback, val) end
            return {Set = function(_, v, fireCb) set(tonumber(v) or val, not fireCb, true) end, Get = function() return val end}
        end

        function K:Textbox(o)
            o = o or {}
            local flag = (not o.NoSave) and (o.Flag or o.Title) or nil
            local val = (o.Default ~= nil) and tostring(o.Default) or ""
            if flag and type(Data.Features[flag]) == "string" then val = Data.Features[flag] end
            local hasDesc = o.Desc ~= nil
            local h = hasDesc and 54 or 42
            local f = card(h, false, o.Title)
            rowTitle(f, {Title = o.Title or flag or "Textbox", Desc = o.Desc}, "Textbox", 190, h, hasDesc)
            local wrap = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.42, 0, 0, 28), BackgroundColor3 = T.card2, BorderSizePixel = 0, ClipsDescendants = true}, f)
            corner(wrap, 8)
            local ws = stroke(wrap, T.stroke, 1, 0)
            local box = new("TextBox", {Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Text = val, PlaceholderText = o.Placeholder or "Type here...", PlaceholderColor3 = T.dimmer, TextColor3 = T.text, Font = F_MED, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = o.ClearOnFocus or false, ClipsDescendants = true}, wrap)
            box.Focused:Connect(function() play(ws, {Color = T.accent}, 0.15) end)
            local function out(s) if o.Numeric then return tonumber(s) end return s end
            local function norm(s)
                if not o.Numeric then return s end
                local n = tonumber(s) or tonumber(val) or o.Min or 0
                if o.Min then n = math.max(n, o.Min) end
                if o.Max then n = math.min(n, o.Max) end
                return tostring(n)
            end
            if o.Numeric then
                box:GetPropertyChangedSignal("Text"):Connect(function()
                    local t = (box.Text:gsub("[^%d%.%-]", ""))
                    if t ~= box.Text then box.Text = t end
                end)
            end
            if o.Live and o.Callback then
                box:GetPropertyChangedSignal("Text"):Connect(function() fire(o.Callback, out(box.Text)) end)
            end
            local before = val
            box.Focused:Connect(function() before = box.Text end)
            box.FocusLost:Connect(function(enterPressed)
                play(ws, {Color = T.stroke}, 0.2)
                local nv = norm(box.Text)
                box.Text = nv
                val = nv
                persist(flag, nv)
                if o.Callback and (enterPressed or nv ~= before) and not o.Live then fire(o.Callback, out(nv)) end
            end)
            if flag then
                Data.Features[flag] = val
                Reg[flag] = {Def = (o.Default ~= nil) and tostring(o.Default) or "", Set = function(v, fireCb) val = tostring(v) box.Text = val if fireCb then fire(o.Callback, out(val)) end end, Get = function() return out(box.Text) end}
            end
            if o.Callback and val ~= "" then task.defer(fire, o.Callback, out(val)) end
            return {
                Set = function(_, v) val = tostring(v) box.Text = val end,
                Get = function() return out(box.Text) end,
            }
        end
        K.TextBox = K.Textbox
        K.Input = K.Textbox

        ----------------------------------------------------------------
        -- DROPDOWN: kotak pilihan di kanan kartu, daftar muncul sebagai panel di sisi kanan window (search + All/Clear)
        ----------------------------------------------------------------
        function K:Dropdown(o)
            o = o or {}
            local flag = (not o.NoSave) and (o.Flag or o.Title) or nil
            local multi = o.Multi and true or false
            local opts = o.Options or {}
            local hasDesc = o.Desc ~= nil
            local h = hasDesc and 54 or 42
            local chosen, single = {}, nil

            local function setFrom(v)
                chosen, single = {}, nil
                if multi then
                    if type(v) == "table" then
                        for _, n in ipairs(v) do chosen[tostring(n)] = true end
                    elseif v ~= nil then
                        chosen[tostring(v)] = true
                    end
                else
                    if type(v) == "table" then v = v[1] end
                    if v ~= nil then single = tostring(v) end
                end
            end
            local saved = flag and Data.Features[flag]
            if saved ~= nil then setFrom(saved) else setFrom(o.Default) end

            local function getVal()
                if multi then
                    local r = {}
                    for _, n in ipairs(opts) do if chosen[tostring(n)] then r[#r + 1] = tostring(n) end end
                    return r
                end
                return single
            end
            local function isSel(name) if multi then return chosen[name] == true end return single == name end

            local f = card(h, true, o.Title)
            rowTitle(f, {Title = o.Title or flag or "Dropdown", Desc = o.Desc}, "Dropdown", 190, h, hasDesc)
            local selF = new("Frame", {Name = "SelectedDisplay", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(170, 28), BackgroundColor3 = T.card2, BorderSizePixel = 0}, f)
            corner(selF, 8)
            local sst = stroke(selF, T.stroke, 1, 0)
            local valL = label(selF, {Text = "", Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0), Font = F_BOLD, TextSize = 12})
            local arrow = chevron(selF, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(10, 10), ImageColor3 = T.dimmer})

            local function paintVal()
                if multi then
                    local v = getVal()
                    valL.Text = (#v == 0) and "None" or ((#v <= 2) and table.concat(v, ", ") or (#v .. " selected"))
                else
                    valL.Text = single or "Select..."
                end
                valL.TextColor3 = (single or (multi and #getVal() > 0)) and T.text or T.dim
            end
            local function commit(silent)
                local v = getVal()
                persist(flag, v)
                if not silent then fire(o.Callback, v) end
            end

            local panel = nil
            local function closeList()
                if not panel then return end
                local p = panel
                panel = nil
                sst.Color = T.stroke
                arrow.ImageColor3 = T.dimmer
                p:Destroy()
            end
            local function openList()
                closePopup()
                local HEAD = 47 -- tinggi header window
                local p = new("TextButton", {Name = "DropdownPanel", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, HEAD + 8), Size = UDim2.new(0, 206, 1, -(HEAD + 16)), BackgroundColor3 = T.bg, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 41}, popups)
                panel = p
                corner(p, 10) stroke(p, T.stroke2, 1, 0)
                sst.Color = T.accent
                arrow.ImageColor3 = T.text

                local sb = new("TextBox", {Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 28), BackgroundColor3 = T.card2, BorderSizePixel = 0, Text = "", PlaceholderText = "Search...", PlaceholderColor3 = T.dimmer, TextColor3 = T.text, Font = F_MED, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true}, p)
                corner(sb, 8) stroke(sb, T.stroke, 1, 0)
                new("UIPadding", {PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 8)}, sb)
                local sIc = new("ImageLabel", {Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, -20, 0.5, -7), BackgroundTransparency = 1, ImageColor3 = T.dimmer}, sb)
                setIcon(sIc, "search")

                local countL = label(p, {Text = "", Position = UDim2.fromOffset(10, 44), Size = UDim2.new(1, -106, 0, 22), TextSize = 12, TextColor3 = T.dim})
                local function smallBtn(text, x, w)
                    local b = new("TextButton", {Text = text, AutoButtonColor = false, BackgroundColor3 = T.card2, BorderSizePixel = 0, TextColor3 = T.text, Font = F_BOLD, TextSize = 11, Size = UDim2.fromOffset(w, 22), Position = UDim2.new(1, x, 0, 44), AnchorPoint = Vector2.new(1, 0), Visible = multi}, p)
                    corner(b, 7) stroke(b, T.stroke2, 1, 0)
                    return b
                end
                local clearB = smallBtn("Clear", -8, 46)
                local allB = smallBtn("All", -60, 32)
                new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 74), BackgroundColor3 = T.line, BorderSizePixel = 0}, p)
                local list = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 80), Size = UDim2.new(1, -12, 1, -86), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = T.scroll, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, p)
                new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, list)

                local rows = {}
                local function paintRows()
                    local c = 0
                    for _, r in ipairs(rows) do
                        local on = isSel(r.name)
                        if on then c = c + 1 end
                        r.btn.BackgroundTransparency = on and 0.85 or 1
                        r.txt.TextColor3 = on and T.text or T.dim
                        r.ck.Visible = on
                    end
                    countL.Text = multi and (c .. " / " .. #rows .. " selected") or (#rows .. " options")
                end
                for i, n in ipairs(opts) do
                    local name = tostring(n)
                    local b = new("TextButton", {Text = "", AutoButtonColor = false, Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i}, list)
                    corner(b, 7)
                    local t = label(b, {Text = name, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), TextSize = 13, TextColor3 = T.dim})
                    local ck = new("ImageLabel", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), BackgroundTransparency = 1, ImageColor3 = T.text, Visible = false}, b)
                    setIcon(ck, "check")
                    rows[i] = {btn = b, txt = t, ck = ck, name = name}
                    b.MouseEnter:Connect(function() if not isSel(name) then b.BackgroundTransparency = 0.92 end end)
                    b.MouseLeave:Connect(function() if not isSel(name) then b.BackgroundTransparency = 1 end end)
                    b.MouseButton1Click:Connect(function()
                        if multi then
                            if chosen[name] then chosen[name] = nil else chosen[name] = true end
                        else
                            single = name
                        end
                        paintVal() paintRows() commit(false)
                        if not multi then closePopup() end
                    end)
                end
                paintRows()
                allB.MouseButton1Click:Connect(function()
                    for _, r in ipairs(rows) do chosen[r.name] = true end
                    paintVal() paintRows() commit(false)
                end)
                clearB.MouseButton1Click:Connect(function()
                    chosen = {}
                    paintVal() paintRows() commit(false)
                end)
                sb:GetPropertyChangedSignal("Text"):Connect(function()
                    local q = string.lower(sb.Text)
                    for _, r in ipairs(rows) do r.btn.Visible = (q == "") or (string.find(string.lower(r.name), q, 1, true) ~= nil) end
                end)
                catcher.Visible = true
                popupClose = closeList
            end
            f.MouseButton1Click:Connect(openList)

            paintVal()
            if flag then
                Data.Features[flag] = getVal()
                Reg[flag] = {Def = o.Default, Set = function(v, fireCb) setFrom(v) paintVal() if fireCb then fire(o.Callback, getVal()) end end, Get = getVal}
            end
            if o.Callback and (multi or single ~= nil) then task.defer(fire, o.Callback, getVal()) end
            local api = {}
            function api:Set(v, fireCb) setFrom(v) paintVal() commit(not fireCb) end
            function api:Get() return getVal() end
            function api:Refresh(newOpts) closePopup() opts = newOpts or {} paintVal() end
            return api
        end

        ----------------------------------------------------------------
        function K:Keybind(o)
            o = o or {}
            local flag = o.Flag or o.Title
            local key = o.Default
            if type(key) == "string" then key = toKey(key) end
            local sv = flag and Data.Features[flag]
            if type(sv) == "string" then key = (sv ~= "None") and toKey(sv) or nil end
            local hasDesc = o.Desc ~= nil
            local h = hasDesc and 54 or 42
            local f = card(h, true, o.Title)
            rowTitle(f, o, flag or "Keybind", 120, h, hasDesc)
            local pillF = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(64, 24), BackgroundColor3 = T.card2, BorderSizePixel = 0}, f)
            corner(pillF, 8)
            local ps = stroke(pillF, T.stroke2, 1, 0)
            local kl = label(pillF, {Text = "", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 12, TextTruncate = Enum.TextTruncate.None})
            local listening = false
            local function show()
                local txt = listening and "..." or (key and key.Name or "None")
                kl.Text = txt
                play(pillF, {Size = UDim2.fromOffset(math.max(56, textW(txt, 12) + 22), 24)}, 0.2, Enum.EasingStyle.Back)
                play(ps, {Color = listening and T.text or T.stroke2}, 0.15)
            end
            show()
            f.MouseButton1Click:Connect(function()
                if listening then return end
                listening = true
                binding = true
                show()
            end)
            bind(UIS.InputBegan, function(i, gp)
                if listening then
                    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    listening = false
                    local changed = true
                    if i.KeyCode == Enum.KeyCode.Escape then changed = false
                    elseif i.KeyCode == Enum.KeyCode.Backspace then key = nil
                    else key = i.KeyCode end
                    show()
                    if changed then
                        persist(flag, key and key.Name or "None")
                        if o.OnChange then fire(o.OnChange, key) end
                    end
                    task.delay(0.1, function() binding = false end)
                    return
                end
                if not gp and not binding and key and i.KeyCode == key and o.Callback then fire(o.Callback, key) end
            end)
            if flag then
                Data.Features[flag] = key and key.Name or "None"
                Reg[flag] = {Set = function(v) if type(v) == "string" then key = (v ~= "None") and toKey(v) or nil end show() end, Get = function() return key end}
            end
            return {
                Set = function(_, k) if type(k) == "string" then k = toKey(k) end key = k show() end,
                Get = function() return key end,
            }
        end
        K.Bind = K.Keybind

        ----------------------------------------------------------------
        function K:ColorPicker(o)
            o = o or {}
            local flag = o.Flag or o.Title
            local col = (typeof(o.Default) == "Color3") and o.Default or T.text
            local sv = flag and Data.Features[flag]
            if type(sv) == "table" and #sv == 3 then col = Color3.fromRGB(sv[1], sv[2], sv[3]) end
            local hh, ss, vv = col:ToHSV()
            local H0, EXP, PH = 42, 160, 104
            local open = false
            local f, st, hf = card(H0, false, o.Title)
            f.ClipsDescendants = true
            local headB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, H0)}, f)
            label(headB, {Text = tostring(o.Title or flag or "Color"), Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -140, 0, H0), Font = F_BOLD, TextSize = 14, ZIndex = 2})
            local hexL = label(headB, {Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 0), Size = UDim2.fromOffset(70, H0), TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.Code, TextSize = 12, TextColor3 = T.dim, ZIndex = 2})
            local sw = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(28, 20), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 2}, headB)
            corner(sw, 6) stroke(sw, T.stroke2, 1, 0)

            local svBox = new("Frame", {Position = UDim2.fromOffset(12, H0 + 4), Size = UDim2.new(1, -52, 0, PH), BackgroundColor3 = Color3.fromHSV(hh, 1, 1), BorderSizePixel = 0}, f)
            corner(svBox, 8)
            local wf = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, svBox)
            corner(wf, 8)
            new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, wf)
            local bf = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0}, svBox)
            corner(bf, 8)
            new("UIGradient", {Transparency = NumberSequence.new(1, 0), Rotation = 90}, bf)
            local pt = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3}, svBox)
            corner(pt, 6) stroke(pt, WHITE, 2, 0)
            local svHit = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4}, svBox)

            local hue = new("Frame", {Position = UDim2.new(1, -34, 0, H0 + 4), Size = UDim2.fromOffset(20, PH), BackgroundColor3 = WHITE, BorderSizePixel = 0}, f)
            corner(hue, 8)
            local ks = {}
            for i = 0, 6 do ks[#ks + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
            new("UIGradient", {Color = ColorSequence.new(ks), Rotation = 90}, hue)
            local hp = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, hh, 0), Size = UDim2.new(1, 6, 0, 6), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, hue)
            corner(hp, 3) stroke(hp, Color3.new(0, 0, 0), 1, 0.5)
            local hHit = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4}, hue)

            local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
            local function rgbTable(c) return {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)} end
            local function apply(anim, silent)
                col = Color3.fromHSV(hh, ss, vv)
                sw.BackgroundColor3 = col
                svBox.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
                hexL.Text = hex(col)
                local p1, p2 = UDim2.fromScale(ss, 1 - vv), UDim2.new(0.5, 0, hh, 0)
                if anim then
                    play(pt, {Position = p1}, 0.15)
                    play(hp, {Position = p2}, 0.15)
                else
                    pt.Position = p1
                    hp.Position = p2
                end
                if not silent then fire(o.Callback, col) end
            end
            local function yOf(pos) return pos.Y + GuiService:GetGuiInset().Y end
            local function svFrom(pos)
                local ap, asz = svBox.AbsolutePosition, svBox.AbsoluteSize
                if asz.X <= 0 or asz.Y <= 0 then return end
                ss = math.clamp((pos.X - ap.X) / asz.X, 0, 1)
                vv = 1 - math.clamp((yOf(pos) - ap.Y) / asz.Y, 0, 1)
                apply(false)
            end
            local function hueFrom(pos)
                local ap, asz = hue.AbsolutePosition, hue.AbsoluteSize
                if asz.Y <= 0 then return end
                hh = math.clamp((yOf(pos) - ap.Y) / asz.Y, 0, 1)
                apply(false)
            end
            track(svHit,
                function(pos) tab.scroll.ScrollingEnabled = false svFrom(pos) return true end,
                function(_, _, _, _, pos) svFrom(pos) end,
                function() tab.scroll.ScrollingEnabled = true persist(flag, rgbTable(col)) end)
            track(hHit,
                function(pos) tab.scroll.ScrollingEnabled = false hueFrom(pos) return true end,
                function(_, _, _, _, pos) hueFrom(pos) end,
                function() tab.scroll.ScrollingEnabled = true persist(flag, rgbTable(col)) end)

            headB.MouseButton1Click:Connect(function()
                open = not open
                play(hf, {Size = UDim2.new(1, 0, 0, open and EXP or H0)}, 0.3)
                play(st, {Color = open and T.accent or T.stroke}, 0.15)
            end)

            apply(false, true)
            local function setColor(c, fireCb)
                if type(c) == "table" and #c == 3 then c = Color3.fromRGB(c[1], c[2], c[3]) end
                if typeof(c) == "Color3" then
                    hh, ss, vv = c:ToHSV()
                    apply(true, not fireCb)
                end
            end
            if flag then
                Data.Features[flag] = rgbTable(col)
                Reg[flag] = {Set = function(v, fireCb) setColor(v, fireCb) end, Get = function() return col end}
            end
            if o.Callback then task.defer(fire, o.Callback, col) end
            return {Set = function(_, c, fireCb) setColor(c, fireCb) end, Get = function() return col end}
        end
        K.Color = K.ColorPicker

        ----------------------------------------------------------------
        -- ACCORDION (SectionHeader + SectionItems, badge "N on", chevron)
        ----------------------------------------------------------------
        function K:Accordion(o)
            o = o or {}
            local hasDesc = o.Desc ~= nil
            local HEAD = hasDesc and 48 or 38
            local titleStr = tostring(o.Title or "Section")
            local sec = new("Frame", {Name = "Section", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nxt()}, container)
            new("UIListLayout", {Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder}, sec)

            local headB = new("TextButton", {Name = "SectionHeader", Size = UDim2.new(1, 0, 0, HEAD), BackgroundColor3 = T.card2, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1}, sec)
            corner(headB, 9)
            -- ikon di kiri judul (opsional): nama ikon, rbxassetid, sprite {id, x, y}, atau emoji / huruf
            local hasIcon = o.Icon ~= nil and o.Icon ~= ""
            local textX = hasIcon and 38 or 10
            local accIcon, accLetter, tint = nil, nil, false
            if hasIcon then
                if isImageSpec(o.Icon) then
                    local raw = type(o.Icon) == "number" or (type(o.Icon) == "string" and (o.Icon:find("rbx", 1, true) == 1 or o.Icon:find("http", 1, true) == 1))
                    tint = not raw -- gambar sendiri tidak diwarnai ulang
                    accIcon = new("ImageLabel", {Name = "SectionIcon", Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), BackgroundTransparency = 1, ImageColor3 = tint and T.dim or WHITE}, headB)
                    setIcon(accIcon, o.Icon)
                else
                    local txt = tostring(o.Icon)
                    if txt:match("^[%a][%w%-_:/]+$") then txt = string.upper(string.sub(titleStr, 1, 1)) end -- nama ikon tidak ketemu
                    accLetter = label(headB, {Name = "SectionIcon", Text = txt, Position = UDim2.fromOffset(7, 0), Size = UDim2.fromOffset(24, HEAD), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 15, TextColor3 = T.dim, TextTruncate = Enum.TextTruncate.None})
                end
            end
            local titleL = label(headB, {Name = "SectionTitle", Text = titleStr, Position = UDim2.fromOffset(textX, hasDesc and 6 or 0), Size = UDim2.new(1, -104 - textX, 0, hasDesc and 20 or HEAD), Font = F_BOLD, TextSize = 14, TextColor3 = T.dim})
            if hasDesc then
                label(headB, {Text = tostring(o.Desc), Position = UDim2.fromOffset(textX, 26), Size = UDim2.new(1, -104 - textX, 0, 16), TextSize = 11, TextColor3 = T.dimmer})
            end
            local pillL2 = label(headB, {Name = "StatusPill", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, 0), Size = UDim2.new(0, 70, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Font = F_BOLD, TextSize = 12, TextColor3 = T.ok})
            local chev = chevron(headB, {Name = "Chevron", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0)})
            headB.MouseEnter:Connect(function() play(headB, {BackgroundTransparency = 0.5}, 0.12) end)
            headB.MouseLeave:Connect(function() play(headB, {BackgroundTransparency = 1}, 0.15) end)

            local wrap = new("Frame", {Name = "SectionItems", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, LayoutOrder = 2}, sec)
            local inner = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, wrap)
            new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8)}, inner)
            new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, inner)

            local accRec = {title = titleStr, key = string.lower(titleStr), parent = acc, holder = sec}
            local open, animating, tok, userOpen = false, false, 0, false

            function accRec.recount()
                local c = 0
                for _, e in ipairs(togglesAll) do
                    local x = e.acc
                    while x do
                        if x == accRec then
                            if e.get() then c = c + 1 end
                            break
                        end
                        x = x.parent
                    end
                end
                pillL2.Text = (c > 0) and (c .. " on") or ""
            end
            accAll[#accAll + 1] = accRec
            reg(sec, titleStr, false, accRec)

            local function contentH() return inner.AbsoluteSize.Y end
            local function setOpen(v, instant)
                if v == open then return end
                open = v
                tok = tok + 1
                local my = tok
                play(chev, {Rotation = v and 90 or 0}, 0.2)
                play(titleL, {TextColor3 = v and T.text or T.dim}, 0.15)
                if accIcon and tint then play(accIcon, {ImageColor3 = v and T.text or T.dim}, 0.15) end
                if accLetter then play(accLetter, {TextColor3 = v and T.text or T.dim}, 0.15) end
                if instant then
                    wrap.Visible = v
                    wrap.Size = UDim2.new(1, 0, 0, v and contentH() or 0)
                    return
                end
                animating = true
                if v then
                    wrap.Size = UDim2.new(1, 0, 0, 0)
                    wrap.Visible = true
                    task.spawn(function()
                        RunService.Heartbeat:Wait()
                        if tok ~= my then return end
                        play(wrap, {Size = UDim2.new(1, 0, 0, contentH())}, 0.3)
                        task.wait(0.32)
                        if tok == my then
                            animating = false
                            wrap.Size = UDim2.new(1, 0, 0, contentH())
                        end
                    end)
                else
                    play(wrap, {Size = UDim2.new(1, 0, 0, 0)}, 0.24)
                    task.delay(0.26, function()
                        if tok == my then
                            animating = false
                            wrap.Visible = false
                        end
                    end)
                end
            end
            accRec.setOpen = setOpen
            accRec.userOpen = function() return userOpen end
            inner:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if open and not animating then wrap.Size = UDim2.new(1, 0, 0, contentH()) end
            end)
            headB.MouseButton1Click:Connect(function()
                userOpen = not open
                setOpen(userOpen)
            end)

            local sub = makeComponents(tab, inner, accRec)
            function sub:Expand() userOpen = true setOpen(true) end
            function sub:Collapse() userOpen = false setOpen(false) end
            function sub:SetOpen(v) userOpen = v and true or false setOpen(userOpen) end
            function sub:IsOpen() return open end
            if o.Open then
                userOpen = true
                setOpen(true, true)
            end
            return sub
        end
        K.Group = K.Accordion

        return K
    end

    ------------------------------------------------------------------
    -- SEARCH (filter komponen di tab aktif)
    ------------------------------------------------------------------
    local curTab = nil
    local function applySearch(tab, q)
        if not tab then return end
        q = string.lower(q or "")
        local hit = {}
        for _, e in ipairs(tab.items) do
            if not e.isAcc then
                if q == "" then
                    e.holder.Visible = true
                else
                    local m = false
                    if not e.deco then
                        m = (string.find(e.key, q, 1, true) ~= nil)
                        if not m and e.acc and string.find(e.acc.key, q, 1, true) then m = true end
                    end
                    e.holder.Visible = m
                    if m then
                        local x = e.acc
                        while x do
                            hit[x] = true
                            x = x.parent
                        end
                    end
                end
            end
        end
        for _, e in ipairs(tab.items) do
            if e.isAcc then
                local a = e.isAcc
                if q == "" then
                    e.holder.Visible = true
                    a.setOpen(a.userOpen())
                else
                    local m = hit[a] or (string.find(a.key, q, 1, true) ~= nil)
                    e.holder.Visible = m
                    if hit[a] then a.setOpen(true) end
                end
            end
        end
    end
    sbox:GetPropertyChangedSignal("Text"):Connect(function() applySearch(curTab, sbox.Text) end)

    ------------------------------------------------------------------
    -- TAB SYSTEM
    ------------------------------------------------------------------
    local Window = {}
    local tabsByName = {}
    local listOrder = 0
    local lastGroup = nil
    local sysOrder = 100000 -- grup SYSTEM selalu di paling bawah sidebar
    local sysTab, sysHeader, buildingSys = nil, nil, false

    local function setActive(t, instant)
        if curTab == t then return end
        local old = curTab
        if old then applySearch(old, "") end
        curTab = t
        closePopup()
        sbox.Text = ""
        if old then
            play(old.btnFrame, {BackgroundTransparency = 1}, 0.15)
            play(old.btnStroke, {Transparency = 1}, 0.15)
            play(old.nameL, {TextColor3 = T.dim}, 0.15)
            play(old.iconL, {ImageColor3 = T.dim}, 0.15)
            if old.letter then play(old.letter, {TextColor3 = T.dim}, 0.15) end
            old.choose.Visible = false
            old.scroll.Visible = false
        end
        play(t.btnFrame, {BackgroundTransparency = 0}, 0.15)
        play(t.btnStroke, {Transparency = 0}, 0.15)
        play(t.nameL, {TextColor3 = T.text}, 0.15)
        play(t.iconL, {ImageColor3 = T.text}, 0.15)
        if t.letter then play(t.letter, {TextColor3 = T.text}, 0.15) end
        t.choose.Visible = true
        t.scroll.Visible = true
        pageTitle.Text = t.name
        if not instant then
            t.scroll.Position = UDim2.fromOffset(0, 10)
            play(t.scroll, {Position = UDim2.fromOffset(0, 0)}, 0.3)
        end
    end

    function Window:Tab(o)
        if type(o) == "string" then o = {Title = o} end
        o = o or {}
        local name = tostring(o.Title or o.Name or ("Tab " .. (#tabOrder + 1)))
        local group = o.Group
        local gu = group ~= nil and string.upper(tostring(group)) or nil
        local isSys = buildingSys or gu == "SYSTEM" or gu == "TOOLS"

        if group then
            if isSys then
                if buildingSys and not sysHeader then
                    sysOrder = sysOrder + 1
                    local gl = label(tabScroll, {Name = "TabGroup", Text = string.upper(tostring(group)), Size = UDim2.new(1, 0, 0, 22), Font = F_BOLD, TextSize = 10, TextColor3 = T.dimmer, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = sysOrder})
                    new("UIPadding", {PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 10)}, gl)
                    sysHeader = gl
                end
            elseif group ~= lastGroup then
                listOrder = listOrder + 1
                lastGroup = group
                local gl = label(tabScroll, {Name = "TabGroup", Text = string.upper(tostring(group)), Size = UDim2.new(1, 0, 0, 22), Font = F_BOLD, TextSize = 10, TextColor3 = T.dimmer, TextYAlignment = Enum.TextYAlignment.Bottom, LayoutOrder = listOrder})
                new("UIPadding", {PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 10)}, gl)
            end
        end

        local order
        if isSys then
            sysOrder = sysOrder + 1
            order = sysOrder
        else
            listOrder = listOrder + 1
            order = listOrder
        end
        local btnFrame = new("Frame", {Name = "Tab", Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.tabOn, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = order}, tabScroll)
        corner(btnFrame, 8)
        local btnStroke = stroke(btnFrame, T.stroke2, 1, 1)
        local choose = new("Frame", {Name = "ChooseFrame", Size = UDim2.fromOffset(3, 16), Position = UDim2.fromOffset(0, 9), BackgroundColor3 = T.accent, BorderSizePixel = 0, Visible = false}, btnFrame)
        corner(choose, 2)
        local iconL = new("ImageLabel", {Name = "TabIcon", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(12, 9), BackgroundTransparency = 1, ImageColor3 = T.dim}, btnFrame)
        local letter = nil
        if isImageSpec(o.Icon) then
            setIcon(iconL, o.Icon)
        else
            local txt = (type(o.Icon) == "string" and o.Icon ~= "") and o.Icon or string.upper(string.sub(name, 1, 1))
            letter = label(btnFrame, {Text = txt, Position = UDim2.fromOffset(8, 0), Size = UDim2.fromOffset(24, 34), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 14, TextColor3 = T.dim, TextTruncate = Enum.TextTruncate.None})
        end
        local nameL = label(btnFrame, {Name = "TabName", Text = name, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -64, 1, 0), Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = T.dim})
        local count = label(btnFrame, {Name = "TabCount", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.new(0, 22, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Font = F_BOLD, TextSize = 11, TextColor3 = T.dimmer, Visible = false})
        local badgeF = new("Frame", {Name = "TabBadge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 9), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = T.bad, BorderSizePixel = 0, ZIndex = 3, Visible = false}, btnFrame)
        corner(badgeF, 8)
        local badgeL = label(badgeF, {Text = "", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = F_BOLD, TextSize = 10, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.None, ZIndex = 3})
        local tbtn = new("TextButton", {Name = "TabButton", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, btnFrame)

        local scroll = new("ScrollingFrame", {Name = "ScrolLayers", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = T.scroll, ScrollBarImageTransparency = 0.3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false}, layers)
        new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 14)}, scroll)
        new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)

        local rec = {name = name, btnFrame = btnFrame, btnStroke = btnStroke, choose = choose, iconL = iconL, letter = letter, nameL = nameL, count = count, scroll = scroll, items = {}}
        tabOrder[#tabOrder + 1] = rec
        tabsByName[name] = rec

        tbtn.MouseEnter:Connect(function()
            if curTab ~= rec then play(btnFrame, {BackgroundTransparency = 0.6}, 0.12) end
        end)
        tbtn.MouseLeave:Connect(function()
            if curTab ~= rec then play(btnFrame, {BackgroundTransparency = 1}, 0.15) end
        end)
        tbtn.MouseButton1Click:Connect(function() rec.picked = true setActive(rec) end)

        local K = makeComponents(rec, scroll, nil)
        function K:Select() rec.picked = true setActive(rec) end
        if buildingSys and not sysTab then sysTab = rec end
        -- badge merah di kanan tab (angka notifikasi); SetBadge(0) / SetBadge() untuk menyembunyikan
        function K:SetBadge(n)
            local v = math.floor(tonumber(n) or 0)
            badgeF.Visible = v > 0
            badgeL.Text = (v > 99) and "99+" or tostring(v)
            badgeF.Size = UDim2.fromOffset((v > 9) and 24 or 16, 16)
        end
        K.Name = name
        -- tab pertama milik script menggantikan Settings yang terpilih otomatis
        if not buildingSys and (not curTab or (curTab == sysTab and not sysTab.picked)) then setActive(rec, true) end
        return K
    end

    ------------------------------------------------------------------
    -- WINDOW API
    ------------------------------------------------------------------
    ------------------------------------------------------------------
    -- STATUS CARD (melayang di atas layar, bisa digeser; selaras dengan chip FPS/ping)
    ------------------------------------------------------------------
    do
        local cardHolder, cardPos, cardN = nil, nil, 0
        local function ensureHolder()
            if cardHolder and cardHolder.Parent then return cardHolder end
            cardHolder = new("Frame", {Name = "Cards", AnchorPoint = Vector2.new(0.5, 0), Position = cardPos or UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 150}, gui)
            new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, cardHolder)
            return cardHolder
        end
        function Window:Card(o)
            if type(o) ~= "table" then o = {Lines = {tostring(o)}} end
            local holder = ensureHolder()
            if o.Position then cardPos = o.Position holder.Position = o.Position end
            cardN = cardN + 1
            local draggable = o.Draggable ~= false
            local card = new("Frame", {Name = "Card", AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), BackgroundColor3 = T.bg, BackgroundTransparency = o.Transparency or 0, BorderSizePixel = 0, LayoutOrder = cardN, ZIndex = 151, Active = draggable}, holder)
            corner(card, 14) stroke(card, T.stroke2, 1, 0)
            new("UIPadding", {PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 16)}, card)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, card)

            local ICON_SZ = o.IconSize or 18
            local iconColor = toColor3(o.IconColor) or T.text
            local spinning = o.Spin == true
            local tile, iconObj, spinTween
            local function stopSpin()
                if spinTween then spinTween:Cancel() spinTween = nil end
                if iconObj then iconObj.Rotation = 0 end
            end
            local function startSpin()
                stopSpin()
                if iconObj then
                    spinTween = TweenService:Create(iconObj, TweenInfo.new(o.SpinTime or 1, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Rotation = 360})
                    spinTween:Play()
                end
            end
            local function buildIcon(ic)
                if iconObj then stopSpin() iconObj:Destroy() iconObj = nil end
                if ic == nil or ic == false or ic == "" then
                    if tile then tile:Destroy() tile = nil end
                    return
                end
                if not tile then
                    tile = new("Frame", {Name = "IconTile", Size = UDim2.fromOffset(34, 34), BackgroundColor3 = T.card2, BorderSizePixel = 0, LayoutOrder = 1, ZIndex = 152}, card)
                    corner(tile, 17)
                end
                iconObj = putIcon(tile, ic, ICON_SZ, iconColor, 153)
                if spinning then startSpin() end
            end

            local col = new("Frame", {Name = "Text", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 152}, card)
            new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder}, col)
            local lines = {}
            local function setLine(i, line)
                local lb = lines[i]
                if not lb then
                    lb = label(col, {Name = "Line" .. i, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, RichText = true, TextTruncate = Enum.TextTruncate.None, Font = (i == 1) and F_BOLD or F_MED, LayoutOrder = i, ZIndex = 153})
                    lines[i] = lb
                end
                local txt, c, size = renderLine(line)
                lb.Text = txt
                lb.TextColor3 = toColor3(c) or ((i == 1) and T.text or T.dim)
                lb.TextSize = size or ((i == 1) and 13 or 12)
            end

            local H = {Frame = card}
            function H:SetLine(i, line) setLine(i, line) end
            function H:SetLines(list)
                list = list or {}
                for i, line in ipairs(list) do setLine(i, line) end
                for i = #lines, #list + 1, -1 do lines[i]:Destroy() lines[i] = nil end
            end
            function H:SetIcon(ic, color)
                if color then iconColor = toColor3(color) or iconColor end
                buildIcon(ic)
            end
            function H:SetIconColor(c)
                iconColor = toColor3(c) or iconColor
                if iconObj then
                    if iconObj:IsA("ImageLabel") then iconObj.ImageColor3 = iconColor else iconObj.TextColor3 = iconColor end
                end
            end
            function H:Spin(on)
                spinning = on ~= false
                if spinning then
                    if not iconObj then buildIcon("refresh-cw") else startSpin() end
                else
                    stopSpin()
                end
            end
            function H:SetVisible(v) card.Visible = v ~= false end
            function H:Destroy() stopSpin() if card.Parent then card:Destroy() end end

            if o.Icon ~= nil then buildIcon(o.Icon) elseif spinning then buildIcon("refresh-cw") end
            H:SetLines(o.Lines or (o.Text and {o.Text}) or {})
            if draggable then
                track(card,
                    function() return holder.Position end,
                    function(dx, dy, st, moved)
                        if moved and st then holder.Position = UDim2.new(st.X.Scale, st.X.Offset + dx, st.Y.Scale, st.Y.Offset + dy) end
                    end,
                    function() cardPos = holder.Position end)
            end
            if o.Duration then task.delay(o.Duration, function() H:Destroy() end) end
            return H
        end
        function Window:CardPosition(pos)
            cardPos = pos
            if cardHolder and cardHolder.Parent then cardHolder.Position = pos end
        end
        function Window:ClearCards()
            if cardHolder then
                for _, c in ipairs(cardHolder:GetChildren()) do
                    if c:IsA("Frame") then c:Destroy() end
                end
            end
        end
    end
    function Window:Notify(title, msg, kind, dur) notify(title, msg, kind, dur) end
    function Window:Toggle() toggleWin() end
    function Window:Open() openWin() end
    function Window:Close() closeWin() end
    function Window:SetTitle(t) titleL.Text = tostring(t) end
    function Window:SelectTab(name) local t = tabsByName[name] if t then t.picked = true setActive(t) end end
    function Window:Get(flag) local r = Reg[flag] if r then return r.Get() end return Data.Features[flag] end
    function Window:Destroy() gui:Destroy() end
    function Window:SaveConfig(n)
        local name = saveCfg(n)
        return name
    end
    function Window:ListConfigs()
        local out = {}
        pcall(function()
            if listfiles then
                for _, p in ipairs(listfiles(CFGS)) do
                    local n = tostring(p):match("([^/\\]+)%.json$")
                    if n then out[#out + 1] = n end
                end
            end
        end)
        table.sort(out)
        return out
    end
    function Window:LoadConfig(n)
        local d = readCfg(n)
        if not d then return false end
        loading = true
        Data = d
        curName = tostring(n)
        for flag, r in pairs(Reg) do
            local v = Data.Features[flag]
            if v ~= nil then pcall(r.Set, v, true) end
        end
        loading = false
        applySize()
        layoutWin()
        refreshCounts()
        return true
    end
    function Window:DeleteConfig(n)
        local ok = pcall(function() if delfile and isfile(cpath(n)) then delfile(cpath(n)) end end)
        return ok
    end

    -- tab bawaan (grup TOOLS): Settings (General) + Config (Configuration) -- tidak bisa dimatikan
    local settingsApi
    local function buildSettings()
        buildingSys = true
        local t = Window:Tab({Title = "Settings", Icon = "settings", Group = "TOOLS"})
        local cfgT = Window:Tab({Title = "Config", Icon = "sliders", Group = "TOOLS"})
        buildingSys = false

        local gen = t:Accordion({Title = "General", Icon = "settings", Open = true})
        gen:Keybind({Title = "Menu key", Flag = "UI_MenuKey", Default = toggleKey, OnChange = function(k) if k then toggleKey = k end end})
        gen:Slider({Title = "Background visibility", Flag = "UI_Dim", Min = 0, Max = 90, Step = 1, Default = 35, Suffix = "%", Callback = function(v) scrim.BackgroundTransparency = v / 100 end})
        gen:Button({Title = "Open Quick Settings", Desc = "Semua toggle dalam satu panel", Callback = function() openQuick() end})
        gen:Button({Title = "Unload UI", Desc = "Tutup dan hapus window", Callback = function() gui:Destroy() end})

        local conf = cfgT:Accordion({Title = "Configuration", Icon = "inbox", Open = true})
        local pick = conf:Dropdown({Title = "Select Config", Desc = "Config untuk di-load atau dihapus.", Options = Window:ListConfigs(), Default = autoName, NoSave = true})
        local nameBox = conf:Textbox({Title = "Config Name", Desc = "Nama untuk save.", Default = curName, Placeholder = "nama config", NoSave = true})
        conf:Toggle({Title = "Auto Load", Desc = "Load config terpilih saat execute.", NoSave = true, Default = autoName ~= nil, Callback = function(v)
            pcall(function()
                if v then
                    local n = pick:Get() or nameBox:Get()
                    if readCfg(n) then writefile(AUTO_FILE, n) else notify("Config", "Save dulu config-nya", "warn") end
                elseif autoName or isfile(AUTO_FILE) then
                    delfile(AUTO_FILE)
                    autoName = nil
                end
            end)
        end})
        local function refresh() pick:Refresh(Window:ListConfigs()) end
        conf:ButtonRow({Buttons = {
            {Title = "Save Config", Callback = function()
                local n = saveCfg(nameBox:Get())
                refresh()
                pick:Set(n)
                notify("Config", "Saved: " .. n, "ok")
            end},
            {Title = "Load Config", Callback = function()
                local n = pick:Get()
                if n and Window:LoadConfig(n) then notify("Config", "Loaded: " .. n, "ok") else notify("Config", "Pilih config dulu", "warn") end
            end},
        }})
        conf:ButtonRow({Buttons = {
            {Title = "Delete Config", Callback = function()
                local n = pick:Get()
                if n then
                    Window:DeleteConfig(n)
                    pick:Set(nil)
                    refresh()
                    notify("Config", "Deleted: " .. n, "bad")
                end
            end},
            {Title = "Refresh Configs", Callback = refresh},
        }})
        conf:Button({Title = "Reset Settings", Desc = "Kembalikan semua setting ke default.", Callback = function()
            for flag, r in pairs(Reg) do
                if flag and r.Def ~= nil then pcall(r.Set, r.Def, true) end
            end
            notify("Config", "Setting direset", "ok")
        end})
        conf:Section("Share Config")
        local codeBox = conf:Textbox({Title = "Config Code", Desc = "Paste kode lalu Import.", Default = "", Placeholder = "kode config", NoSave = true})
        conf:ButtonRow({Buttons = {
            {Title = "Export Config", Callback = function()
                local ok = pcall(function() setclipboard(Http:JSONEncode(Data)) end)
                notify("Config", ok and "Kode disalin" or "Executor tidak punya setclipboard", ok and "ok" or "bad")
            end},
            {Title = "Import Config", Callback = function()
                local ok, d = pcall(function() return Http:JSONDecode(codeBox:Get()) end)
                if ok and type(d) == "table" and type(d.Features) == "table" then
                    for flag, v in pairs(d.Features) do
                        Data.Features[flag] = v
                        if Reg[flag] then pcall(Reg[flag].Set, v, true) end
                    end
                    notify("Config", "Imported", "ok")
                else
                    notify("Config", "Kode tidak valid", "bad")
                end
            end},
        }})
        return t
    end
    settingsApi = buildSettings()
    -- API lama tetap jalan: tidak membuat tab dobel, hanya bisa ganti nama grup
    function Window:SettingsTab(group)
        if group and sysHeader then sysHeader.Text = string.upper(tostring(group)) end
        return settingsApi
    end

    ------------------------------------------------------------------
    -- DEMO (opsional): tampilkan semua komponen
    ------------------------------------------------------------------
    if C.Demo then
        local d = Window:Tab({Title = "Showcase", Icon = "home", Group = "MAIN"})
        local a = d:Accordion({Title = "Components", Desc = "Semua jenis komponen", Open = true})
        a:Toggle({Title = "Auto Farm", Flag = "demo_toggle", Default = true})
        a:Toggle({Title = "Auto Sell", Desc = "Dengan deskripsi", Flag = "demo_toggle2"})
        a:Slider({Title = "Speed", Flag = "demo_slider", Min = 1, Max = 100, Default = 40, Suffix = "%"})
        a:Dropdown({Title = "Mode", Flag = "demo_drop", Options = {"Fast", "Safe", "Balanced"}, Default = "Safe"})
        a:Textbox({Title = "Name", Flag = "demo_text", Placeholder = "type..."})
        a:Keybind({Title = "Hotkey", Flag = "demo_key", Default = Enum.KeyCode.X})
        a:ColorPicker({Title = "Color", Flag = "demo_color", Default = Color3.fromRGB(242, 242, 246)})
        local b = d:Accordion({Title = "Actions", Open = false})
        b:Button({Title = "Notify", Desc = "Tes toast", Callback = function() notify("Sphinx", "Halo dari Sphinx UI", "ok") end})
        b:Paragraph({Title = "Paragraph", Desc = "Teks panjang bisa dibungkus otomatis di dalam kartu ini."})
        b:Card({Icon = "gem", Title = "Diamond Gacha", Desc = {{"Diamonds ", {"20,710", "white"}, "  |  Rolls left ", {"20", "white"}}}, Button = {Text = "Roll", Callback = function() end}})
    end

    ------------------------------------------------------------------
    -- START
    ------------------------------------------------------------------
    task.defer(function()
        if not curTab then setActive(sysTab, true) end
        if not C.StartHidden then
            openWin()
        end
        refreshCounts()
    end)

    return Window
end

return Sphinx
