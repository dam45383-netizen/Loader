local SPHINX = {Version = "1.0.2"}
-- v1.0.2: tampilan window mengikuti video referensi (header + chip game/ping/executor + tombol window, sidebar datar, tombol ‹ + kolom Search, kartu 12px, toggle 42x22, dropdown popup, toast kanan atas). API komponen tidak berubah; SPHINX.DropStyle = "drawer" mengembalikan dropdown panel geser lama.
local Players, TweenService, UIS, RunService = game:GetService("Players"), game:GetService("TweenService"), game:GetService("UserInputService"), game:GetService("RunService")
local Http, TextService, GuiService, Lighting = game:GetService("HttpService"), game:GetService("TextService"), game:GetService("GuiService"), game:GetService("Lighting")

local VERSION, CFG = SPHINX.Version, "SPHINX_HUB"
local CFGS = CFG .. "/configs"
pcall(function()
    if makefolder then for _, p in ipairs({CFG, CFGS}) do if not isfolder(p) then makefolder(p) end end end
end)


local function fetchImage(url, fname)
    if not (isfile and getcustomasset and writefile) then return "" end
    local p = CFG .. "/" .. fname
    local function asset() local ok, a = pcall(getcustomasset, p) return (ok and type(a) == "string" and a ~= "") and a or nil end
    local ok, has = pcall(isfile, p)
    if ok and has and asset() then return asset() end
    local ok2, data = pcall(function() return game:HttpGet(url) end)
    if ok2 and type(data) == "string" and #data > 64 and not data:find("^404") then
        pcall(writefile, p, data)
        task.wait(0.05)
        return asset() or ""
    end
    return ""
end
local LOGO, LOGOCHAR, LOGONAME = "", "S", "SPHINX"
-- CHAT: isi URL Firebase Realtime Database di sini (atau lewat CreateWindow({ChatUrl = "..."})). Contoh: "https://nama-project-default-rtdb.firebaseio.com"
local CHAT_URL = "https://chatting-soru-hub-default-rtdb.asia-southeast1.firebasedatabase.app/"

-- BANNER: banner SPHINX (logo kucing + wordmark + tagline "BornToLead") di pojok kiri atas sidebar, logo-nya WARNANYA IKUT TEMA.
-- Dibuat dari 2 lapis PNG (base64 di PALING BAWAH file): BANNER_B64 = lapisan tint (logo kucing + orbit) yang diwarnai aksen tema, BANNER_B64S = wordmark + tagline putih (tetap).
-- Dipakai otomatis kalau C.Logo / C.LogoUrl kosong. Opsi: CreateWindow({Banner = false}) matikan, CreateWindow({Banner = "rbxassetid://ID"}) pakai gambar sendiri (warna tidak ikut tema),
-- CreateWindow({CodeBanner = true}) paksa banner buatan kode. Kalau executor tidak punya writefile/getcustomasset, otomatis jatuh ke banner buatan kode.
local BANNER, BANNER2, BANNER_B64, BANNER_B64S = "", "", "", ""
local SXBANNER = false -- true = banner SPHINX buatan kode (cadangan kalau gambar base64 tidak bisa dimuat)
local BN_HSHIFT, BN_SBOOST = 0, 1 -- gambar SPHINX sudah putih+alpha -> warna tint = aksen tema apa adanya (hanya dibuat terang penuh)
local function bannerTint(c)
    local h, s = c:ToHSV()
    return Color3.fromHSV((h + BN_HSHIFT) % 1, math.min(1, s * BN_SBOOST), 1)
end
local B64 = {}
for i = 1, 64 do B64[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = i - 1 end
local function b64dec(s)
    s = s:gsub("[^%w%+/=]", "")
    local out, n = {}, 0
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        local v = (B64[a] or 0) * 262144 + (B64[b] or 0) * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
        local x, y, z = math.floor(v / 65536), math.floor(v / 256) % 256, v % 256
        n = n + 1
        out[n] = (c == 61) and string.char(x) or ((d == 61) and string.char(x, y) or string.char(x, y, z))
    end
    return table.concat(out)
end
local function loadB64(data, tag)
    local p = CFG .. "/sphinx_banner_" .. tag .. "_" .. #data .. ".png"
    local function asset() local ok, a = pcall(getcustomasset, p) return (ok and type(a) == "string" and a ~= "") and a or nil end
    local ok, has = pcall(isfile, p)
    if not (ok and has) then
        local ok2, bytes = pcall(b64dec, data)
        if not (ok2 and type(bytes) == "string" and #bytes > 64) then return "" end
        pcall(writefile, p, bytes)
        task.wait(0.05)
    end
    return asset() or ""
end
local function loadBanner() -- -> lapisan tint, lapisan highlight ("" kalau gagal)
    if BANNER_B64 == "" or BANNER_B64S == "" or not (isfile and getcustomasset and writefile) then return "", "" end
    local a, b = loadB64(BANNER_B64, "tint"), loadB64(BANNER_B64S, "shine")
    if a == "" or b == "" then return "", "" end
    return a, b
end

-- PILL (launcher di atas layar): gambar 3 lapis seperti banner. PILL.B = body gelap + telinga kucing (warna ikut tema), PILL.T = lapisan tint aksen (logo kucing + orbit + garis gelombang; ikut tema),
-- PILL.S = tulisan SPHINX putih (tetap). Base64 ada di PALING BAWAH file. Bar "II" + angka FPS digambar LIVE di atas gambar.
-- Opsi: CreateWindow({Pill = false}) = pill polos lama (tanpa gambar), CreateWindow({CodePill = true}) = pill buatan kode. Kalau executor tidak punya writefile/getcustomasset, otomatis jatuh ke pill buatan kode.
local PILL = {B = "", T = "", S = ""}
local PILL_H, PILL_ASPECT, PILL_OFF = 52, 640 / 216, Color3.fromRGB(62, 60, 70) -- tinggi pill (px, termasuk telinga), rasio gambar pill, warna bar yang mati
local PILL_IMG_FX, PILL_IMG_FY = 1, 1 -- ukuran gambar relatif pill (gambar Sphinx sudah seukuran pill)
local function loadPill() -- -> body, tint, highlight ("" kalau gagal)
    if PILL.B == "" or PILL.T == "" or PILL.S == "" or not (isfile and getcustomasset and writefile) then return "", "", "" end
    local a, b, c = loadB64(PILL.B, "pillbody"), loadB64(PILL.T, "pilltint"), loadB64(PILL.S, "pillshine")
    if a == "" or b == "" or c == "" then return "", "", "" end
    return a, b, c
end

-- OVERLAY (FPS Overlay): bingkai bar + panel dalam 4 PNG putih+alpha (base64 di PALING BAWAH file): OV.BB / OV.BT = bar (body / tint aksen), OV.PB / OV.PT = panel (body / tint aksen).
-- Tint diwarnai aksen tema lewat ImageColor3, body diberi gradien. Isi (angka, grafik, bar) digambar LIVE oleh kode.
local OV = {BB = "", BT = "", PB = "", PT = ""}
local function loadOverlay() -- -> bar body, bar tint, panel body, panel tint ("" kalau gagal / executor tanpa file API)
    if OV.BB == "" or OV.BT == "" or OV.PB == "" or OV.PT == "" or not (isfile and getcustomasset and writefile) then return "", "", "", "" end
    local a, b, c, d = loadB64(OV.BB, "ovbarbody"), loadB64(OV.BT, "ovbartint"), loadB64(OV.PB, "ovpanbody"), loadB64(OV.PT, "ovpantint")
    if a == "" or b == "" or c == "" or d == "" then return "", "", "", "" end
    return a, b, c, d
end

----------------------------------------------------------------------
-- THEME: palet gelap gaya baru (latar hampir hitam, kartu & kotak abu sangat tipis, garis 1px). Aksen default Sphinx (putih), bisa diganti lewat UI Settings (45 preset)
----------------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)
local T = {
    bg = Color3.fromRGB(13, 13, 15), side = Color3.fromRGB(15, 15, 18), el = Color3.fromRGB(18, 18, 22), field = Color3.fromRGB(22, 22, 27),
    hover = Color3.fromRGB(32, 32, 39), chip = Color3.fromRGB(26, 26, 32), outline = Color3.fromRGB(34, 34, 40), text = Color3.fromRGB(255, 255, 255),
    mid = Color3.fromRGB(176, 176, 186), dim = Color3.fromRGB(138, 138, 150), faint = Color3.fromRGB(106, 106, 118), off = Color3.fromRGB(22, 22, 28),
    ok = Color3.fromRGB(46, 204, 113), warn = Color3.fromRGB(241, 196, 15), bad = Color3.fromRGB(235, 80, 70),
    accent = Color3.fromRGB(255, 255, 255), accent2 = Color3.fromRGB(214, 219, 235),
    -- gaya baru: sidebar, kartu profil, track slider/toggle
    nav = Color3.fromRGB(122, 124, 138), navIc = Color3.fromRGB(112, 120, 146), iconOn = Color3.fromRGB(190, 196, 224), navOn = Color3.fromRGB(28, 28, 34),
    profile = Color3.fromRGB(20, 20, 24), track = Color3.fromRGB(20, 22, 30), trackLn = Color3.fromRGB(36, 40, 56), swLn = Color3.fromRGB(52, 52, 62), knobOff = Color3.fromRGB(190, 190, 200),
}
local function derive()
    T.accentL = T.accent:Lerp(WHITE, 0.42) -- judul halaman, angka slider
    T.accentH = T.accent:Lerp(WHITE, 0.24) -- ujung terang gradien slider
    T.chipOn = T.field:Lerp(T.accent, 0.14) -- chip sub-tab aktif
end
derive()
local function lumOf(c) return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 end
local function onAcc() return (lumOf(T.accent) > 0.6) and Color3.fromRGB(14, 14, 18) or Color3.new(1, 1, 1) end -- warna isi (knob / centang) di atas aksen
local QUINT, BACK = Enum.EasingStyle.Quint, Enum.EasingStyle.Back
local XL, XC, XR = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local YC = Enum.TextYAlignment.Center
local NOTRUNC = Enum.TextTruncate.None

local THEMES, ORDER = {}, {}
local function hx(s)
    s = s:gsub("#", "")
    return Color3.fromRGB(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end
function SPHINX.AddTheme(name, a, b)
    if not THEMES[name] then ORDER[#ORDER + 1] = name end
    THEMES[name] = {hx(a), hx(b)}
end
for _, s in ipairs({
    "Sphinx FFFFFF D6DBEB", "Amethyst 813DC3 5E2F9E", "Violet 9160FF 5E6AFF", "Ocean 28A0FF 3870FF", "Crimson FF4664 DC2650", "Emerald 2DD496 10AA78",
    "Sunset FF963C F0465A", "Rose FF6996 E63C78", "Sakura FF96BE DC6ED2", "Mint 50E6BE 28BEAA", "Aqua 1ED2E6 2896EB",
    "Ice 82C8FF 648CFF", "Midnight 5A6EFF 3C46C8", "Gold FABE28 EB8C1E", "Lava FF5F32 E12D2D", "Toxic A0F028 5AC83C",
    "Cyber FF28C8 8C3CFF", "Orchid D26EFF A050E6", "Forest 50BE64 288C5A", "Coffee D29664 AA6E46", "Peach FFA078 F56E64",
    "Steel 7896BE 506EA0", "Mono BEC2D6 787EA0", "Ruby E0314B B3203F", "Coral FF6F61 F2496B", "Amber FFB000 E08700",
    "Lime B6F03C 7CCB2B", "Jade 2FBF8F 1F8F6B", "Teal 14B8A6 0E8F83", "Cobalt 3D6BFF 2447D6", "Indigo 6366F1 4338CA",
    "Grape 9B4DE0 6A2FB8", "Lavender B49CFF 8E78E6", "Bubblegum FF7EC8 E255A8", "HotPink FF2E93 D6106F",
    "Synthwave FF2E97 7B2FF7", "Vaporwave FF71CE B967FF", "Tokyo F72585 7209B7", "Dracula BD93F9 6272A4",
    "Nord 88C0D0 5E81AC", "Mocha CBA6F7 89B4FA", "Matrix 00FF66 00B347", "Aurora 4DE8B0 5C7CFA",
    "Nebula 7B5CFF 4A2FBF", "Cyan 00D8FF 0094E0", "Ember FF7A18 E0401C",
}) do SPHINX.AddTheme(s:match("(%S+)%s+(%x+)%s+(%x+)")) end

-- elemen berwarna aksen didaftarkan di sini; ganti tema = tulis ulang semuanya
local skins, themeFns = {}, {}
local NOANIM = false
local function skin(o, prop, key)
    skins[#skins + 1] = {o, prop, key}
    o[prop] = T[key]
    return o
end
local themeTok = 0
local function applyTheme(name, instant)
    local p = THEMES[name]
    if not p then return false end
    local function paint()
        derive()
        for i = #skins, 1, -1 do
            local e = skins[i]
            if e[1].Parent == nil then table.remove(skins, i) else e[1][e[2]] = T[e[3]] end
        end
        for _, fn in ipairs(themeFns) do pcall(fn) end
    end
    local a0, b0 = T.accent, T.accent2
    themeTok = themeTok + 1
    local my = themeTok
    if instant or NOANIM or (a0 == p[1] and b0 == p[2]) then
        T.accent, T.accent2 = p[1], p[2]
        paint()
        return true
    end
    task.spawn(function() -- warna berpindah mulus (ease-out) dari tema lama ke tema baru, bukan langsung berkedip
        local t0 = os.clock()
        while themeTok == my do
            local k = math.min((os.clock() - t0) / 0.4, 1)
            local e = 1 - (1 - k) ^ 3
            T.accent, T.accent2 = a0:Lerp(p[1], e), b0:Lerp(p[2], e)
            paint()
            if k >= 1 then break end
            RunService.Heartbeat:Wait()
        end
    end)
    return true
end

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
-- W: 1 = Regular (isi), 2 = Medium (label), 3 = SemiBold (judul), 4 = Bold. Font = Montserrat
local MONT = "rbxasset://fonts/families/Montserrat.json"
local function mkFont(w, italic)
    local ok, f = pcall(function() return Font.new(MONT, w, italic and Enum.FontStyle.Italic or Enum.FontStyle.Normal) end)
    if ok and f then return f end
    return Font.fromEnum(Enum.Font.GothamMedium)
end
local FONT = {mkFont(Enum.FontWeight.Regular), mkFont(Enum.FontWeight.Medium), mkFont(Enum.FontWeight.SemiBold), mkFont(Enum.FontWeight.Bold)}
local FONT_I = mkFont(Enum.FontWeight.Bold, true)

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return new("UICorner", {CornerRadius = (r == "full") and UDim.new(1, 0) or UDim.new(0, r or 6)}, o) end
local function stroke(o, col, th, tr)
    return new("UIStroke", {Color = col or T.outline, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
-- bayangan lembut: dibuat SEBELUM elemen yang dibayangi (sibling di belakangnya)
local function shadow(parent, z)
    return new("ImageLabel", {Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 34, 1, 34),
        BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.5,
        ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), ZIndex = z or 0}, parent)
end
local function text(parent, p)
    local d = {BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = FONT[2], TextSize = 11, TextColor3 = T.text, TextXAlignment = XL, TextTruncate = Enum.TextTruncate.AtEnd}
    for k, v in pairs(p) do
        if k == "W" then d.FontFace = FONT[v] else d[k] = v end
    end
    return new("TextLabel", d, parent)
end
local ANIM_SPEED, DEFAULT_STYLE = 1, QUINT -- kecepatan (1 = normal) & gaya easing bawaan; diatur di Settings > Appearance > Motion
local ANIM_STYLES = {Smooth = Enum.EasingStyle.Quint, Snappy = Enum.EasingStyle.Exponential, Soft = Enum.EasingStyle.Sine}
local function aT(t) return t / ANIM_SPEED end -- durasi setelah dipengaruhi kecepatan (untuk task.delay / task.wait yang mengikuti tween)
local function play(o, p, t, style, dir)
    if NOANIM then for k, v in pairs(p) do o[k] = v end return end
    if style == nil or style == QUINT then style = DEFAULT_STYLE end -- QUINT = "gaya bawaan"
    TweenService:Create(o, TweenInfo.new((t or 0.2) / ANIM_SPEED, style, dir or Enum.EasingDirection.Out), p):Play()
end
local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[SPHINX] " .. tostring(err)) end
end
local function copy(s) if setclipboard then setclipboard(s) elseif toclipboard then toclipboard(s) end end
local function toKey(n)
    local ok, v = pcall(function() return Enum.KeyCode[n] end)
    return ok and v or nil
end
local function textW(s, size)
    local ok, v = pcall(function() return TextService:GetTextSize(tostring(s), size, Enum.Font.Montserrat, Vector2.new(1000, 100)).X end)
    return ok and v or (#tostring(s) * size * 0.62)
end

-- IKON. Semua ikon bawaan DIGAMBAR dari Frame (tabel ICONS di bawah, tanpa asset id). Isi SPHINX.Icons["nama"] = "rbxassetid://ID" hanya kalau mau menimpa dengan gambar sendiri.
-- Bisa juga langsung kasih "rbxassetid://ID" / angka ID di Icon = ... pada Tab / SubTab / Accordion / Group.
SPHINX.Icons = {}
local ICONS = { -- ikon vektor 24x24 buatan sendiri: l/L garis (L = tebal), p garis sambung, c lingkaran, d bulatan isi, r kotak membulat
    home = {{"p",3,11,12,3,21,11},{"p",5,9.5,5,20,19,20,19,9.5},{"p",10,20,10,14,14,14,14,20}},
    user = {{"c",12,8,4},{"p",4,21.1,5.8,18.2,8.6,16.2,12,15.5,15.4,16.2,18.2,18.2,20,21.1}},
    users = {{"c",9,8,3.5},{"p",2.5,20,3.5,16.5,6.5,14.5,11.5,14.5,14.5,16.5,15.5,20},{"c",17.5,9,2.6},{"p",17.5,14.5,20.5,15.5,21.5,19}},
    zap = {{"p",13,2.5,4.5,13.5,12,13.5,11,21.5,19.5,10.5,12,10.5,13,2.5}},
    pickaxe = {{"l",4,20,15,9},{"p",3.3,9.7,4.8,6.7,7.2,4.4,10.3,3.2,13.7,3.2,16.8,4.4,19.2,6.7,20.7,9.7}},
    sliders = {{"l",3,6,21,6},{"l",3,12,21,12},{"l",3,18,21,18},{"d",8,6,2.4},{"d",16,12,2.4},{"d",10,18,2.4}},
    save = {{"r",3,3,18,18,3},{"p",7,3,7,9,16,9,16,3},{"p",7,21,7,14,17,14,17,21}},
    info = {{"c",12,12,9.5},{"l",12,11,12,17},{"d",12,7.6,1.2}},
    activity = {{"p",2,12,6,12,9,4,15,20,18,12,22,12}},
    wrench = {{"p",20.9,6.3,21.1,8,20.6,9.6,19.5,11,18,11.8,16.3,12.1,14.7,11.7,13.2,10.8,12.3,9.3,11.9,7.7,12.2,6,13,4.5,14.4,3.4,16,2.9,17.7,3.1},{"l",13.3,10.8,5,19},{"d",4.8,19.2,1.5}},
    settings = {{"c",12,12,3},{"c",12,12,7.2},{"l",12,2.5,12,4.8},{"l",12,19.2,12,21.5},{"l",2.5,12,4.8,12},{"l",19.2,12,21.5,12},{"l",5.3,5.3,6.9,6.9},{"l",17.1,17.1,18.7,18.7},{"l",5.3,18.7,6.9,17.1},{"l",17.1,6.9,18.7,5.3}},
    palette = {{"c",12,12,9.5},{"d",8,10.2,1.4},{"d",12,7.4,1.4},{"d",16,10.2,1.4},{"d",8.8,15,1.4}},
    gauge = {{"p",3.5,19.1,3.1,14.8,4.6,10.8,7.8,8,12,7,16.2,8,19.4,10.8,20.9,14.8,20.5,19.1},{"l",12,16,16.5,10.8},{"d",12,16,1.7}},
    eraser = {{"p",5,14.5,12.5,7,19.5,14,12,21.5,5,14.5},{"l",8.8,18.2,15.8,11.2},{"l",14.5,21.5,21,21.5}},
    target = {{"c",12,12,9.5},{"c",12,12,5.5},{"d",12,12,1.7}},
    crosshair = {{"c",12,12,6.8},{"l",12,2.5,12,7},{"l",12,17,12,21.5},{"l",2.5,12,7,12},{"l",17,12,21.5,12},{"d",12,12,1.3}},
    star = {{"p",12,2.8,14.9,8.9,21.5,9.8,16.7,14.4,17.9,21,12,17.8,6.1,21,7.3,14.4,2.5,9.8,9.1,8.9,12,2.8}},
    starfill = {{"p",12,2.8,14.9,8.9,21.5,9.8,16.7,14.4,17.9,21,12,17.8,6.1,21,7.3,14.4,2.5,9.8,9.1,8.9,12,2.8},{"d",12,12.6,4.6},{"L",12,12.6,12,6.2},{"L",12,12.6,17,10},{"L",12,12.6,15.5,17},{"L",12,12.6,8.5,17},{"L",12,12.6,7,10}},
    sprout = {{"l",12,21.5,12,11.5},{"p",12,14,7.5,14.2,4.2,11,3.8,6.8,8,7.2,11.2,10,12,14},{"p",12,11,12.6,7,16,4.2,20,4.2,20.2,8,17,10.8,12,11}},
    send = {{"p",21.5,2.5,2.5,10.5,10.5,13.5,13.5,21.5,21.5,2.5},{"l",21.5,2.5,10.5,13.5}},
    list = {{"l",8,6,21,6},{"l",8,12,21,12},{"l",8,18,21,18},{"d",3.8,6,1.2},{"d",3.8,12,1.2},{"d",3.8,18,1.2}},
    layers = {{"p",12,2.5,2.5,7.5,12,12.5,21.5,7.5,12,2.5},{"p",2.5,12,12,17,21.5,12},{"p",2.5,16.5,12,21.5,21.5,16.5}},
    folder = {{"p",2.5,6,2.5,19.5,21.5,19.5,21.5,8.5,11,8.5,9,5.5,2.5,5.5,2.5,6}},
    eye = {{"p",2,12,5,8,8.5,5.8,12,5,15.5,5.8,19,8,22,12,19,16,15.5,18.2,12,19,8.5,18.2,5,16,2,12},{"c",12,12,3.2}},
    hammer = {{"l",4.5,19.5,14.5,9.5},{"L",10,5.5,18.5,14}},
    box = {{"p",12,2.5,21,7,21,17,12,21.5,3,17,3,7,12,2.5},{"p",3,7,12,11.5,21,7},{"l",12,11.5,12,21.5}},
    wheat = {{"l",12,22,12,3.5},{"l",12,8,8,5},{"l",12,8,16,5},{"l",12,12.5,8,9.5},{"l",12,12.5,16,9.5},{"l",12,17,8,14},{"l",12,17,16,14},{"d",12,3.4,1.4}},
    sort = {{"l",8,4,8,20},{"p",4.5,7.5,8,4,11.5,7.5},{"l",16,4,16,20},{"p",12.5,16.5,16,20,19.5,16.5}},
    smile = {{"c",12,12,9.5},{"p",8,14.5,10,16.5,14,16.5,16,14.5},{"d",9,9.5,1.2},{"d",15,9.5,1.2}},
    dot = {{"d",12,12,3.4}},
    paw = {{"d",5.6,11.2,2.2},{"d",9.5,6.5,2.4},{"d",14.5,6.5,2.4},{"d",18.4,11.2,2.2},{"d",12,16.2,4.2},{"d",8.6,18.2,2.9},{"d",15.4,18.2,2.9}},
    cat = {{"p",4.5,4,9.2,7.6,14.8,7.6,19.5,4,20.5,12,18.2,18.2,12,20.8,5.8,18.2,3.5,12,4.5,4},{"d",8.8,12.6,1.15},{"d",15.2,12.6,1.15},{"d",12,15.4,0.9},{"l",1.5,14.2,5.2,14.8},{"l",1.5,17,5.2,16.2},{"l",22.5,14.2,18.8,14.8},{"l",22.5,17,18.8,16.2}},
    close = {{"l",5,5,19,19},{"l",19,5,5,19}},
    check = {{"p",4,12.5,9.5,18,20,6.5}},
    play = {{"p",7,4,19,12,7,20,7,4}},
    chevron = {{"p",5,9,12,16,19,9}},
    sword = {{"l",19.5,4.5,8.5,15.5},{"l",6.5,11.5,12.5,17.5},{"l",9,15,4.5,19.5},{"d",4,20,1.5}},
    shield = {{"p",12,2.5,20,5.5,20,12,17,17.5,12,21.5,7,17.5,4,12,4,5.5,12,2.5}},
    heart = {{"p",12,20.5,4.5,12.5,3.5,8.5,5.5,5.5,9,5,12,8,15,5,18.5,5.5,20.5,8.5,19.5,12.5,12,20.5}},
    lock = {{"r",4.5,10.5,15,10.5,2.5},{"p",8,10.5,8,7,9.5,4.5,12,3.5,14.5,4.5,16,7,16,10.5},{"d",12,15.7,1.4}},
    key = {{"c",8,15,4.5},{"l",11.5,12,20.5,3},{"l",17,6.5,19.5,9},{"l",14.5,9,16.5,11}},
    flag = {{"l",5,22,5,3},{"p",5,4,19.5,4,16,8.5,19.5,13,5,13}},
    plus = {{"l",12,4.5,12,19.5},{"l",4.5,12,19.5,12}},
    minus = {{"l",4.5,12,19.5,12}},
    trash = {{"l",3.5,6.5,20.5,6.5},{"p",9,6.5,9,4,15,4,15,6.5},{"p",5.5,6.5,6.5,20.5,17.5,20.5,18.5,6.5},{"l",10,10.5,10,16.5},{"l",14,10.5,14,16.5}},
    refresh = {{"p",18.1,6.9,19.8,10.3,19.7,14.1,17.9,17.4,14.7,19.5,11,19.9,7.4,18.6,4.9,15.7,4,12,4.9,8.3,7.4,5.4},{"p",17.5,3.5,18.5,7.2,14.8,8.3}},
    globe = {{"c",12,12,9.5},{"l",2.5,12,21.5,12},{"p",12,2.5,14.2,3.8,15.9,7.3,16.5,12,15.9,16.8,14.2,20.2,12,21.5,9.8,20.2,8.1,16.8,7.5,12,8.1,7.2,9.7,3.8,12,2.5}},
    cpu = {{"r",6,6,12,12,2},{"r",9.5,9.5,5,5,0.8},{"l",9,2.5,9,6},{"l",15,2.5,15,6},{"l",9,18,9,21.5},{"l",15,18,15,21.5},{"l",2.5,9,6,9},{"l",2.5,15,6,15},{"l",18,9,21.5,9},{"l",18,15,21.5,15}},
    code = {{"p",8,7,3,12,8,17},{"p",16,7,21,12,16,17},{"l",14,5,10,19}},
    arrowup = {{"l",12,20,12,4},{"p",5.5,10.5,12,4,18.5,10.5}},
    arrowdown = {{"l",12,4,12,20},{"p",5.5,13.5,12,20,18.5,13.5}},
    arrowleft = {{"l",20,12,4,12},{"p",10.5,5.5,4,12,10.5,18.5}},
    arrowright = {{"l",4,12,20,12},{"p",13.5,5.5,20,12,13.5,18.5}},
    chevronup = {{"p",5,15,12,8,19,15}},
    chevronleft = {{"p",15,5,8,12,15,19}},
    chevronright = {{"p",9,5,16,12,9,19}},
    external = {{"p",10,5,5,5,4,6,4,19,5,20,18,20,19,19,19,14},{"p",14,4,20,4,20,10},{"l",20,4,10.5,13.5}},
    download = {{"l",12,3.5,12,15},{"p",6.5,10,12,15.5,17.5,10},{"p",4,16,4,20,20,20,20,16}},
    upload = {{"l",12,15.5,12,4},{"p",6.5,9.5,12,4,17.5,9.5},{"p",4,16,4,20,20,20,20,16}},
    menu = {{"l",4,6,20,6},{"l",4,12,20,12},{"l",4,18,20,18}},
    more = {{"d",5,12,1.7},{"d",12,12,1.7},{"d",19,12,1.7}},
    maximize = {{"p",4,9,4,4,9,4},{"p",15,4,20,4,20,9},{"p",20,15,20,20,15,20},{"p",9,20,4,20,4,15}},
    minimize = {{"p",4,9,9,9,9,4},{"p",15,4,15,9,20,9},{"p",20,15,15,15,15,20},{"p",9,20,9,15,4,15}},
    move = {{"l",12,3,12,21},{"l",3,12,21,12},{"p",9,6,12,3,15,6},{"p",9,18,12,21,15,18},{"p",6,9,3,12,6,15},{"p",18,9,21,12,18,15}},
    filter = {{"p",3,5,21,5,14,13,14,20,10,18,10,13,3,5}},
    pencil = {{"p",4,20,5,15,16,4,20,8,9,19,4,20},{"l",13.5,6.5,17.5,10.5}},
    copy = {{"r",9,9,12,12,2.5},{"p",15,6,15,4.5,13.5,3,4.5,3,3,4.5,3,13.5,4.5,15,6,15}},
    link = {{"r",2,9,12,6,3},{"r",10,9,12,6,3},{"l",9,12,15,12}},
    pin = {{"p",12,22,5.5,12,5.5,8.5,8,4.5,12,3,16,4.5,18.5,8.5,18.5,12,12,22},{"c",12,9.5,2.5}},
    bookmark = {{"p",6,3,18,3,18,21,12,16.5,6,21,6,3}},
    tag = {{"p",3,3,12,3,21,12,12,21,3,12,3,3},{"d",7.5,7.5,1.4}},
    power = {{"p",16,6.1,18.6,8.4,19.9,11.6,19.7,15.1,18.1,18.1,15.4,20.3,12,21,8.6,20.3,5.9,18.1,4.3,15.1,4.1,11.6,5.4,8.4,8,6.1},{"l",12,3,12,12}},
    logout = {{"p",10,4,5,4,4,5,4,19,5,20,10,20},{"l",9,12,20,12},{"p",16,8,20,12,16,16}},
    undo = {{"p",8,5,4,9,8,13},{"p",4,9,14,9,18,10.5,20,14,18,18,14,19.5,8,19.5}},
    alert = {{"p",12,3,22,20,2,20,12,3},{"l",12,9.5,12,14},{"d",12,17,1.1}},
    checkcircle = {{"c",12,12,9.5},{"p",7.5,12.5,10.5,15.5,16.5,9}},
    xcircle = {{"c",12,12,9.5},{"l",9,9,15,15},{"l",15,9,9,15}},
    help = {{"c",12,12,9.5},{"p",9.5,9.5,10,8,11.5,7,13,7,14.5,8,15,9.5,14.5,11,12,12.5,12,14},{"d",12,17,1.1}},
    ban = {{"c",12,12,9.5},{"l",5.5,5.5,18.5,18.5}},
    shieldcheck = {{"p",12,2.5,20,5.5,20,12,17,17.5,12,21.5,7,17.5,4,12,4,5.5,12,2.5},{"p",8.5,12,11,14.5,15.5,9.5}},
    gamepad = {{"r",2.5,7,19,11,5},{"l",7,10.5,7,14.5},{"l",5,12.5,9,12.5},{"d",15.5,11.5,1.1},{"d",17.5,13.5,1.1}},
    skull = {{"p",4,10,4.4,7.5,5.5,5.3,7.3,3.5,9.5,2.4,12,2,14.5,2.4,16.7,3.5,18.5,5.3,19.6,7.5,20,10},{"p",20,10,20,14.5,16.5,17,16.5,21,7.5,21,7.5,17,4,14.5,4,10},{"d",8.8,11.5,1.8},{"d",15.2,11.5,1.8}},
    flame = {{"p",12,2.5,15.5,7,18.5,10.5,19,14.5,17,18.5,12,21.5,7,18.5,5,14.5,6,10.5,9,8.5,9.5,5.5,12,2.5},{"p",12,21.5,9.5,18,10,14.5,12,12,14,14.5,14.5,18,12,21.5}},
    trophy = {{"p",7,3,17,3,17,10,15,14,9,14,7,10,7,3},{"p",7,5,3.5,5,3.5,8,7,10},{"p",17,5,20.5,5,20.5,8,17,10},{"l",12,14,12,18},{"p",8,21,8,18.5,16,18.5,16,21,8,21}},
    gift = {{"r",3.5,10.5,17,10.5,1.5},{"r",2.5,7,19,3.5,1.5},{"l",12,7,12,21},{"p",12,7,8.5,7,7,5.5,7,4,8.5,3,10.5,3.5,12,7},{"p",12,7,15.5,7,17,5.5,17,4,15.5,3,13.5,3.5,12,7}},
    dollar = {{"c",12,12,9.5},{"l",12,5,12,7},{"l",12,17,12,19},{"p",15,9.2,13.5,8.2,10.5,8.2,9,9.2,9,11,10.5,12,13.5,12,15,13,15,14.8,13.5,15.8,10.5,15.8,9,14.8}},
    dice = {{"r",3.5,3.5,17,17,3.5},{"d",8.5,8.5,1.3},{"d",15.5,8.5,1.3},{"d",12,12,1.3},{"d",8.5,15.5,1.3},{"d",15.5,15.5,1.3}},
    rocket = {{"p",12,2.5,16,7,16,14,14,17,10,17,8,14,8,7,12,2.5},{"c",12,10,1.8},{"p",8,12,4.5,15.5,4.5,19,8,16},{"p",16,12,19.5,15.5,19.5,19,16,16},{"l",12,19.5,12,22}},
    car = {{"p",3,16,3,12,5,7,8.5,5,15.5,5,19,7,21,12,21,16,3,16},{"l",3.5,12,20.5,12},{"c",7.5,17,2},{"c",16.5,17,2}},
    map = {{"p",3,6,9,3,15,6,21,3,21,18,15,21,9,18,3,21,3,6},{"l",9,3,9,18},{"l",15,6,15,21}},
    compass = {{"c",12,12,9.5},{"p",15.5,8.5,13.5,13.5,8.5,15.5,10.5,10.5,15.5,8.5}},
    anchor = {{"c",12,5,2.2},{"l",12,7.2,12,21},{"l",7.5,11,16.5,11},{"p",20,13,19.4,16.1,17.7,18.7,15.1,20.4,12,21,8.9,20.4,6.3,18.7,4.6,16.1,4,13}},
    bug = {{"p",17,14,16.6,16.5,15.5,18.6,13.9,20,12,20.5,10.1,20,8.5,18.6,7.4,16.5,7,14,7.4,11.5,8.5,9.4,10.1,8,12,7.5,13.9,8,15.5,9.4,16.6,11.5,17,14},{"c",12,6.5,2.4},{"l",7,10,3.5,8},{"l",7,14,3,14},{"l",7.5,18,4,20.5},{"l",17,10,20.5,8},{"l",17,14,21,14},{"l",16.5,18,20,20.5},{"l",12,8,12,20}},
    terminal = {{"r",2.5,4.5,19,15,3},{"p",6.5,9.5,9.5,12,6.5,14.5},{"l",12,15,17,15}},
    database = {{"p",20,6,19.2,7.3,17,8.3,13.8,8.9,10.2,8.9,7,8.3,4.8,7.3,4,6,4.8,4.7,7,3.7,10.2,3.1,13.8,3.1,17,3.7,19.2,4.7,20,6},{"l",4,6,4,18},{"l",20,6,20,18},{"p",20,18,19.6,18.9,18.5,19.8,16.7,20.4,14.5,20.9,12,21,9.5,20.9,7.3,20.4,5.5,19.8,4.4,18.9,4,18},{"p",20,12,19.6,12.9,18.5,13.8,16.7,14.4,14.5,14.9,12,15,9.5,14.9,7.3,14.4,5.5,13.8,4.4,12.9,4,12}},
    server = {{"r",3,4,18,6,2},{"r",3,14,18,6,2},{"d",7,7,1},{"d",7,17,1}},
    wifi = {{"p",8.1,14.6,9.9,13.4,12,13,14.1,13.4,15.9,14.6},{"p",4.9,11.4,7,9.8,9.4,8.8,12,8.5,14.6,8.8,17,9.8,19.1,11.4},{"p",1.7,8.2,3.9,6.4,6.5,5.1,9.2,4.3,12,4,14.8,4.3,17.5,5.1,20.1,6.4,22.3,8.2},{"d",12,19,1.4}},
    battery = {{"r",2.5,7,17,10,2.5},{"l",21.5,10.5,21.5,13.5},{"L",6.5,12,14,12}},
    cloud = {{"p",7,18.5,5,18.5,2.8,16.5,2.8,13.5,5,11.5,5.5,9.5,8,8,10.5,8.5,12.5,6.5,16,6.5,18.5,9,19,11.5,21,12.5,21.5,15.5,19.5,18.5,7,18.5}},
    sun = {{"c",12,12,4},{"l",18.8,12,21.5,12},{"l",16.8,16.8,18.7,18.7},{"l",12,18.8,12,21.5},{"l",7.2,16.8,5.3,18.7},{"l",5.2,12,2.5,12},{"l",7.2,7.2,5.3,5.3},{"l",12,5.2,12,2.5},{"l",16.8,7.2,18.7,5.3}},
    moon = {{"p",21,12,20.5,15,19,17.6,16.8,19.6,14,20.8,11,20.9,8.1,20.1,5.6,18.4,3.9,15.9,3.1,13,3.2,10,4.4,7.2,6.4,5,9,3.5,12,3},{"p",12,3,10.6,5.1,10.1,7.5,10.6,9.9,12,12,14.1,13.4,16.5,13.9,18.9,13.4,21,12}},
    sparkles = {{"p",12,3,14,10,21,12,14,14,12,21,10,14,3,12,10,10,12,3}},
    image = {{"r",3,3,18,18,3},{"d",8.5,8.5,1.6},{"p",3,17,8.5,12,13,16.5,16,13.5,21,18.5}},
    camera = {{"r",2.5,7,19,13,3},{"c",12,13.5,3.5},{"p",8,7,9.5,4,14.5,4,16,7}},
    video = {{"r",2.5,6,13,12,3},{"p",15.5,10.5,21.5,7,21.5,17,15.5,13.5}},
    music = {{"l",9,18,9,5.5},{"p",9,5.5,19,3.5,19,15.5},{"c",6.5,18,2.6},{"c",16.5,15.5,2.6}},
    volume = {{"p",3,9.5,7,9.5,12,5,12,19,7,14.5,3,14.5,3,9.5},{"p",15.9,8.1,17.1,9.9,17.5,12,17.1,14.1,15.9,15.9},{"p",18.7,5.3,20.8,8.4,21.5,12,20.8,15.6,18.7,18.7}},
    mute = {{"p",3,9.5,7,9.5,12,5,12,19,7,14.5,3,14.5,3,9.5},{"l",16,9.5,21,14.5},{"l",21,9.5,16,14.5}},
    mic = {{"r",9,3,6,11,3},{"p",5.5,11,5.5,12,8,16,12,17.5,16,16,18.5,12,18.5,11},{"l",12,17.5,12,21},{"l",8.5,21,15.5,21}},
    clock = {{"c",12,12,9.5},{"p",12,6.5,12,12,15.5,14}},
    calendar = {{"r",3.5,5,17,16,3},{"l",3.5,10,20.5,10},{"l",8,2.5,8,6.5},{"l",16,2.5,16,6.5}},
    hourglass = {{"p",6.5,3,17.5,3,17.5,7,12,12,17.5,17,17.5,21,6.5,21,6.5,17,12,12,6.5,7,6.5,3}},
    mail = {{"r",2.5,5,19,14,3},{"p",3.5,7,12,13.5,20.5,7}},
    message = {{"p",4,4.5,20,4.5,21,5.5,21,16.5,20,17.5,12,17.5,7,21.5,7,17.5,4,17.5,3,16.5,3,5.5,4,4.5}},
    lightbulb = {{"p",7.4,14.1,6.1,12.3,5.5,10.2,5.7,8.1,6.5,6,7.9,4.4,9.9,3.4,12,3,14.1,3.4,16.1,4.4,17.5,6,18.3,8.1,18.5,10.2,17.9,12.3,16.6,14.1},{"p",7.4,14.1,9,17,15,17,16.6,14.1},{"l",10,20,14,20}},
    leaf = {{"p",5,19,4,14,7,8,13,4.5,20,4,19.5,11,16,16,10.5,18,5,19},{"l",5,19,12,12}},
    drop = {{"p",12,2.5,18,10,19.5,14.5,17.5,19,12,21.5,6.5,19,4.5,14.5,6,10,12,2.5}},
    snow = {{"l",12,2.5,12,21.5},{"l",3.5,7.2,20.5,16.8},{"l",20.5,7.2,3.5,16.8}},
    hash = {{"l",9,4,7,20},{"l",17,4,15,20},{"l",4,9,20,9},{"l",3.5,15,19.5,15}},
    zoomin = {{"c",10.5,10.5,7},{"l",15.5,15.5,21,21},{"l",10.5,7.5,10.5,13.5},{"l",7.5,10.5,13.5,10.5}},
    zoomout = {{"c",10.5,10.5,7},{"l",15.5,15.5,21,21},{"l",7.5,10.5,13.5,10.5}},
    magnet = {{"l",5,3,5,12},{"l",19,3,19,12},{"p",19,12,18.7,14.2,17.7,16.1,16.1,17.7,14.2,18.7,12,19,9.8,18.7,7.9,17.7,6.3,16.1,5.3,14.2,5,12},{"l",2.5,6,7.5,6},{"l",16.5,6,21.5,6}},
    pointer = {{"p",5,3,5,19,9.5,15,13,21,15.5,19.5,12,14,18,14,5,3}},
    userplus = {{"c",10,8,4},{"p",2,21.1,3.8,18.2,6.6,16.2,10,15.5,13.4,16.2,16.2,18.2,18,21.1},{"l",19,8,19,14},{"l",16,11,22,11}},
    eyeoff = {{"p",2,12,5,8,8.5,5.8,12,5,15.5,5.8,19,8,22,12,19,16,15.5,18.2,12,19,8.5,18.2,5,16,2,12},{"c",12,12,3.2},{"l",3.5,3.5,20.5,20.5}},
    unlock = {{"r",4.5,10.5,15,10.5,2.5},{"p",8,10.5,8,7,9.5,4.5,12,3.5,14.5,4.5,16,7},{"d",12,15.7,1.4}},
    medal = {{"c",12,15,5.5},{"p",8,2.5,10.5,10},{"p",16,2.5,13.5,10},{"d",12,15,1.4}},
    fish = {{"p",18,12,17.4,13.9,15.8,15.5,13.4,16.6,10.5,17,7.6,16.6,5.2,15.5,3.6,13.9,3,12,3.6,10.1,5.2,8.5,7.6,7.4,10.5,7,13.4,7.4,15.8,8.5,17.4,10.1,18,12},{"p",18,12,22,8,22,16,18,12},{"d",7,10.5,1}},
    tree = {{"p",12,2.5,18,11,15,11,19.5,17,4.5,17,9,11,6,11,12,2.5},{"l",12,17,12,21.5}},
    mountain = {{"p",2.5,20,9,8,13,14,15.5,10.5,21.5,20,2.5,20}},
    signal = {{"l",5,19,5,16},{"l",10,19,10,12},{"l",15,19,15,8},{"l",20,19,20,4}},
    toggle = {{"r",2,7,20,10,5},{"d",16,12,2.6}},
    layout = {{"r",3,3,18,18,3},{"l",3,9,21,9},{"l",9,9,9,21}},
    columns = {{"r",3,3,18,18,3},{"l",12,3,12,21}},
    sidebar = {{"r",3,3,18,18,3},{"l",9,3,9,21}},
    apps = {{"r",3.5,3.5,7,7,2},{"r",13.5,3.5,7,7,2},{"r",3.5,13.5,7,7,2},{"r",13.5,13.5,7,7,2}},
    timer = {{"c",12,13.5,8},{"l",12,13.5,12,9.5},{"l",9.5,2.5,14.5,2.5},{"l",12,2.5,12,5.5}},
    ghost = {{"p",5,10,5.5,7.3,7.1,5.1,9.3,3.5,12,3,14.7,3.5,16.9,5.1,18.5,7.3,19,10},{"p",19,10,19,21,16.5,19,14.25,21,12,19,9.75,21,7.5,19,5,21,5,10},{"d",9.5,10,1.2},{"d",14.5,10,1.2}},
    barchart = {{"L",5,20,5,12},{"L",12,20,12,5},{"L",19,20,19,9}},
    trending = {{"p",3,17,9,11,13,15,21,7},{"p",15,7,21,7,21,13}},
}
local ICONALIAS = { -- nama lain -> nama ikon (huruf besar/kecil tidak masalah)
    gear = "settings", cog = "settings", x = "close", cross = "close", trash2 = "trash", chevrondown = "chevron", lightning = "zap", bolt = "zap", flash = "zap", swords = "sword", crosshairs = "crosshair", aim = "crosshair", location = "pin", mappin = "pin", sound = "volume", speaker = "volume", chat = "message", comment = "message", email = "mail", time = "clock", watch = "clock", picture = "image", photo = "image", movie = "video", edit = "pencil", pen = "pencil", warning = "alert", warn = "alert", error = "xcircle", success = "checkcircle", question = "help", world = "globe", web = "globe", internet = "wifi", cash = "dollar", money = "dollar", coin = "dollar", award = "medal", cup = "trophy", fire = "flame", exit = "logout", signout = "logout", hamburger = "menu", dots = "more", controller = "gamepad", gaming = "gamepad", vehicle = "car", delete = "trash", add = "plus", remove = "minus", download2 = "download", fullscreen = "maximize", expand = "maximize", collapse = "minimize", stats = "barchart", chart = "barchart", graph = "trending", night = "moon", day = "sun", magic = "sparkles", idea = "lightbulb", hourglass2 = "hourglass", password = "key", secure = "lock",
}
local GLYPH = {
    grid = "▦", home = "⌂", sprout = "✿", sliders = "☰", pickaxe = "⚒", hammer = "⚒", zap = "ϟ", wrench = "✎", save = "▣", eraser = "▱",
    box = "◧", layers = "≋", wheat = "✾", gauge = "◔", activity = "∿", target = "◎", star = "☆", starfill = "★", sort = "⇅", crosshair = "⌖",
    user = "☺", send = "➤", smile = "☺", info = "ⓘ", palette = "◐", dot = "•", close = "✕", check = "✓", settings = "⚙", folder = "▤", list = "≡", play = "▶", eye = "◉",
}
local function mkIcon(parent, name, size, color, props)
    local ic = {}
    name = tostring(name or "dot")
    do -- nama lain / huruf besar-kecil -> nama ikon baku (tidak menyentuh asset id)
        local ln = name:lower()
        if ICONALIAS[ln] then name = ICONALIAS[ln]
        elseif ICONS[ln] or ln == "search" or ln == "grid" or ln == "bell" or ln == "crown" or ln == "gem" or ln == "rank" then name = ln end
    end
    local src = SPHINX.Icons[name] or name
    local o
    if src:match("^rbxasset") or src:match("^%d%d%d+$") then
        o = new("ImageLabel", {BackgroundTransparency = 1, Image = src:match("^%d+$") and ("rbxassetid://" .. src) or src, ImageColor3 = color, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(size, size)}, parent)
        function ic.tint(c, t) play(o, {ImageColor3 = c}, t or 0.2) end
    elseif name == "search" then -- lensa dibuat dari Frame (lingkaran + gagang)
        o = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size)}, parent)
        local ring = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 0.66, size * 0.66)}, o)
        corner(ring, "full")
        local rs = stroke(ring, color, 1.5, 0)
        local h = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(size * 0.82, size * 0.82), Size = UDim2.fromOffset(size * 0.4, 1.5), Rotation = 45, BackgroundColor3 = color, BorderSizePixel = 0}, o)
        corner(h, "full")
        function ic.tint(c, t) play(rs, {Color = c}, t or 0.2) play(h, {BackgroundColor3 = c}, t or 0.2) end
    elseif name == "grid" then -- ikon dashboard: 4 kotak membulat dari Frame
        o = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size)}, parent)
        local parts, cs = {}, size * 0.42
        for i = 0, 3 do
            local f = new("Frame", {Position = UDim2.fromOffset((i % 2) * (size - cs), math.floor(i / 2) * (size - cs)), Size = UDim2.fromOffset(cs, cs), BackgroundColor3 = color, BorderSizePixel = 0}, o)
            corner(f, math.max(1, size * 0.14))
            parts[#parts + 1] = f
        end
        function ic.tint(c, t) for _, f in ipairs(parts) do play(f, {BackgroundColor3 = c}, t or 0.2) end end
    elseif name == "bell" then -- lonceng dibuat dari Frame (kubah + dasar + pemukul)
        o = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size)}, parent)
        local parts = {}
        local function part(x, y, w, h, r)
            local f = new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0}, o)
            corner(f, r)
            parts[#parts + 1] = f
        end
        part(size * 0.2, size * 0.08, size * 0.6, size * 0.6, "full")
        part(size * 0.2, size * 0.4, size * 0.6, size * 0.28, 1)
        part(size * 0.08, size * 0.64, size * 0.84, math.max(1.5, size * 0.12), "full")
        part(size * 0.38, size * 0.82, size * 0.24, size * 0.16, "full")
        function ic.tint(c, t) for _, f in ipairs(parts) do play(f, {BackgroundColor3 = c}, t or 0.2) end end
    elseif name == "crown" or name == "gem" or name == "rank" then -- ikon rank dari Frame (tidak bergantung font/emoji, jadi tidak jadi "[]")
        o = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size)}, parent)
        local parts = {}
        local function part(cx, cy, w, h, rot, r, col, tr) -- pusat (cx, cy) & ukuran (w, h) dalam fraksi `size`
            local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(size * cx, size * cy), Size = UDim2.fromOffset(math.max(1, size * w), math.max(1, size * h)),
                Rotation = rot or 0, BackgroundColor3 = col or color, BackgroundTransparency = tr or 0, BorderSizePixel = 0}, o)
            if r then corner(f, r) end
            if not col then parts[#parts + 1] = f end
        end
        if name == "crown" then
            part(0.5, 0.58, 0.84, 0.30, 0)           -- badan
            part(0.5, 0.82, 0.84, 0.12, 0, 1)        -- alas
            part(0.17, 0.40, 0.26, 0.26, 45)         -- 3 ujung runcing
            part(0.5, 0.33, 0.32, 0.32, 45)
            part(0.83, 0.40, 0.26, 0.26, 45)
        elseif name == "gem" then
            part(0.5, 0.5, 0.60, 0.60, 45, 1)        -- berlian
            part(0.5, 0.5, 0.26, 0.26, 45, 1, WHITE, 0.55) -- kilau di tengah
        else -- "rank": 3 chevron bertumpuk (lencana pangkat)
            for _, y0 in ipairs({0.12, 0.37, 0.62}) do
                part(0.5 - 0.22, y0 + 0.17, 0.56, 0.14, -38, 1)
                part(0.5 + 0.22, y0 + 0.17, 0.56, 0.14, 38, 1)
            end
        end
        function ic.tint(c, t) for _, f in ipairs(parts) do play(f, {BackgroundColor3 = c}, t or 0.2) end end
    elseif ICONS[name] then -- ikon vektor: garis / lingkaran / kotak digambar dari Frame (tanpa asset id), warna lewat ic.tint
        o = new("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size)}, parent)
        local parts, cur = {}, color
        local k, th = size / 24, math.max(1, size * 0.085)
        local function fill(cx, cy, w, h, rot, r)
            local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx * k, cy * k), Size = UDim2.fromOffset(math.max(1, w), math.max(1, h)),
                Rotation = rot or 0, BackgroundColor3 = cur, BorderSizePixel = 0}, o)
            if r then corner(f, r) end
            parts[#parts + 1] = {f}
        end
        local function ring(cx, cy, w, h, r)
            local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx * k, cy * k), Size = UDim2.fromOffset(math.max(1, w - th), math.max(1, h - th)),
                BackgroundTransparency = 1, BorderSizePixel = 0}, o)
            corner(f, r)
            parts[#parts + 1] = {f, stroke(f, cur, th, 0)}
        end
        local function seg(x1, y1, x2, y2, w)
            local dx, dy = (x2 - x1) * k, (y2 - y1) * k
            fill((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + w, w, math.deg(math.atan2(dy, dx)), "full")
        end
        local function build(nm)
            for _, p in ipairs(parts) do p[1]:Destroy() end
            parts = {}
            for _, sh in ipairs(ICONS[nm]) do
                local t = sh[1]
                if t == "l" then seg(sh[2], sh[3], sh[4], sh[5], th)
                elseif t == "L" then seg(sh[2], sh[3], sh[4], sh[5], th * 2.4)
                elseif t == "p" then for i = 2, #sh - 3, 2 do seg(sh[i], sh[i + 1], sh[i + 2], sh[i + 3], th) end
                elseif t == "c" then ring(sh[2], sh[3], sh[4] * 2 * k, sh[4] * 2 * k, "full")
                elseif t == "d" then fill(sh[2], sh[3], sh[4] * 2 * k, sh[4] * 2 * k, 0, "full")
                elseif t == "r" then ring(sh[2] + sh[4] / 2, sh[3] + sh[5] / 2, sh[4] * k, sh[5] * k, math.max(1, sh[6] * k))
                end
            end
        end
        build(name)
        function ic.tint(c, t)
            cur = c
            for _, p in ipairs(parts) do
                if p[2] then play(p[2], {Color = c}, t or 0.2) else play(p[1], {BackgroundColor3 = c}, t or 0.2) end
            end
        end
        function ic.set(nm) if ICONS[nm] then build(nm) end end -- ganti bentuk ikon (dipakai bintang favorit)
    else
        o = text(parent, {Text = GLYPH[name] or name, Size = UDim2.fromOffset(size, size), TextXAlignment = XC, TextYAlignment = YC, W = 3, TextSize = math.floor(size * 1.05), TextColor3 = color, TextTruncate = NOTRUNC})
        function ic.tint(c, t) play(o, {TextColor3 = c}, t or 0.2) end
    end
    for k, v in pairs(props or {}) do o[k] = v end
    ic.inst = o
    return ic
end

-- SPHINX: logo cadangan buatan kode (kepala bulat + bintang + cincin orbit, warna ikut tema) dan teks huruf renggang
local SX = {Name = "SPHINX", Tag = "BORN TO LEAD"}
local function hexOf(c) return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
local function spaced(s, hi, hex)
    local out, used = {}, false
    for i = 1, #s do
        local c = s:sub(i, i)
        if hex and not used and c == hi then
            used = true
            out[#out + 1] = '<font color="#' .. hex .. '">' .. c .. '</font>'
        else
            out[#out + 1] = c
        end
    end
    return table.concat(out, " ")
end
local function sxN(parent, S, props) -- cadangan logo SPHINX (kalau gambar banner tidak termuat)
    local box = new("Frame", {Name = "SxN", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(S, S)}, parent)
    for k, v in pairs(props or {}) do box[k] = v end
    local function part(x, y, w, h, rot, key)
        local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), Rotation = rot or 0, BorderSizePixel = 0}, box)
        return skin(f, "BackgroundColor3", key or "accent")
    end
    corner(part(0.5, 0.56, 0.66, 0.6), "full")               -- kepala
    corner(part(0.27, 0.2, 0.2, 0.3, -24), 2)                 -- telinga kiri
    corner(part(0.73, 0.2, 0.2, 0.3, 24), 2)                  -- telinga kanan
    local ring = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.5), Rotation = -42, BackgroundTransparency = 1, BorderSizePixel = 0}, box)
    corner(ring, "full")
    skin(stroke(ring, T.accent, math.max(1, math.floor(S * 0.07 + 0.5)), 0), "Color", "accent") -- orbit
    local ink = Color3.fromRGB(14, 14, 18)
    local st1 = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(0.07, 0.26), BackgroundColor3 = ink, BorderSizePixel = 0}, box)
    local st2 = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(0.26, 0.07), BackgroundColor3 = ink, BorderSizePixel = 0}, box)
    corner(st1, "full") corner(st2, "full") -- bintang
    return box
end

-- logo: gambar (kalau LOGO diisi) atau huruf besar italic bergradien aksen
local function logoImg(parent, props)
    props.BackgroundTransparency = 1
    if LOGO ~= "" then
        props.Image = LOGO
        return new("ImageLabel", props, parent)
    end
    props.Text, props.FontFace, props.TextScaled, props.TextColor3, props.TextTruncate = LOGOCHAR, FONT_I, true, WHITE, NOTRUNC
    props.ScaleType = nil
    local l = new("TextLabel", props, parent)
    local g = new("UIGradient", {Rotation = 90}, l)
    local function paint() g.Color = ColorSequence.new(T.accentL, T.accent) end
    paint()
    themeFns[#themeFns + 1] = paint
    return l
end

-- logo kucing SPHINX untuk pill / badge: dipotong dari lapisan tint gambar banner (warna ikut aksen tema, light = 0..1 makin putih).
-- Kalau gambar tidak termuat -> logo buatan kode (sxN). Kalau C.Logo / C.LogoUrl diisi -> pakai gambar itu.
local SXMARK_OFF, SXMARK_SIZE = Vector2.new(3, 3), Vector2.new(136, 167) -- kotak logo kucing di dalam gambar banner (lapisan tint)
local function sxMark(parent, H, props, light)
    if LOGO ~= "" then
        local p2 = {Size = UDim2.fromOffset(H, H), ScaleType = Enum.ScaleType.Fit}
        for k, v in pairs(props or {}) do p2[k] = v end
        return logoImg(parent, p2)
    end
    if BANNER ~= "" and BANNER2 ~= "" then
        local function col() return bannerTint(T.accent):Lerp(WHITE, light or 0) end
        local im = new("ImageLabel", {Name = "SxMark", BackgroundTransparency = 1, BorderSizePixel = 0, Image = BANNER, ImageRectOffset = SXMARK_OFF, ImageRectSize = SXMARK_SIZE,
            Size = UDim2.fromOffset(math.floor(H * SXMARK_SIZE.X / SXMARK_SIZE.Y + 0.5), H), ScaleType = Enum.ScaleType.Stretch, ImageColor3 = col()}, parent)
        for k, v in pairs(props or {}) do im[k] = v end
        themeFns[#themeFns + 1] = function() im.ImageColor3 = col() end
        return im
    end
    return sxN(parent, H, props)
end
-- nama merek (polos, tanpa huruf berwarna)
local function nameRich(hex)
    return SX.Name
end

-- drag generik: onBegin(pos) -> state, onMove(dx, dy, state, moved, pos), onEnd(moved, state)
local function track(handle, onBegin, onMove, onEnd)
    handle.InputBegan:Connect(function(input)
        local ut = input.UserInputType
        if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
        local start = input.Position
        local state = onBegin and onBegin(start) or nil
        local moved, ended, conn = false, false, nil
        conn = UIS.InputChanged:Connect(function(i)
            local it = i.UserInputType
            if it == Enum.UserInputType.MouseMovement or it == Enum.UserInputType.Touch then
                local dx, dy = i.Position.X - start.X, i.Position.Y - start.Y
                if not moved and (math.abs(dx) > 4 or math.abs(dy) > 4) then moved = true end
                if onMove then onMove(dx, dy, state, moved, i.Position) end
            end
        end)
        input.Changed:Connect(function()
            local st = input.UserInputState
            if (st == Enum.UserInputState.End or st == Enum.UserInputState.Cancel) and not ended then
                ended = true
                conn:Disconnect()
                if onEnd then onEnd(moved, state) end
            end
        end)
    end)
end

-- kotak input: fill field gelap tanpa outline, outline aksen muncul saat fokus
-- SHIMMER pill (seperti CSS: gradient transparan -> putih 12% -> transparan, bergeser kiri ke kanan terus-menerus)
local SHIMMER_ALPHA, SHIMMER_TIME = 0.12, 1.4 -- tebal kilau (0..1), detik per sapuan
local function shimmerGrad(o) -- UIGradient kilau di atas objek o; Offset digerakkan oleh Heartbeat (-1 = di luar kiri, 1 = di luar kanan)
    return new("UIGradient", {Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1 - SHIMMER_ALPHA), NumberSequenceKeypoint.new(1, 1)}), Offset = Vector2.new(-1, 0)}, o)
end
local function inputBox(parent, p)
    local wrap = new("Frame", {BackgroundColor3 = T.field, BorderSizePixel = 0, ClipsDescendants = true}, parent)
    corner(wrap, 8)
    local st = stroke(wrap, T.outline, 1, 0)
    for k, v in pairs(p.wrap or {}) do wrap[k] = v end
    local box = new("TextBox", {Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = p.text or "", PlaceholderText = p.placeholder or "", PlaceholderColor3 = T.faint, TextColor3 = T.text, FontFace = FONT[2], TextSize = 11,
        TextXAlignment = XL, ClearTextOnFocus = p.clear or false}, wrap)
    box.Focused:Connect(function() play(st, {Color = T.accent, Transparency = 0.45}, 0.2) end)
    box.FocusLost:Connect(function() play(st, {Color = T.outline, Transparency = 0}, 0.2) end)
    return wrap, box
end
----------------------------------------------------------------------
-- DRAWER: dropdown = panel geser di sisi kanan window (satu per host, dibuat saat pertama dipakai)
----------------------------------------------------------------------
local function makeDrawer(host, rad)
    local D, spec, rows, tok = {}, nil, {}, 0
    local ov = new("TextButton", {Name = "Drawer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, Visible = false, ClipsDescendants = true, ZIndex = 500, BorderSizePixel = 0}, host)
    corner(ov, rad)
    local DW = 200 -- lebar panel
    local dr = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, DW + 20, 0.5, 0), Size = UDim2.new(0, DW, 1, -20), BackgroundTransparency = 1, Active = true}, ov)
    shadow(dr)
    local body = new("Frame", {Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.el, BorderSizePixel = 0, Active = true}, dr)
    corner(body, 10)
    stroke(body, T.outline, 1, 0) -- garis 1px sama seperti kartu
    local dtitle = text(body, {Text = "", Position = UDim2.fromOffset(14, 13), Size = UDim2.new(1, -78, 0, 16), W = 3, TextSize = 11})
    local dcount = text(body, {Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 13), Size = UDim2.fromOffset(60, 16), TextXAlignment = XR, W = 2, TextSize = 10, TextColor3 = T.faint})
    local sbox, box = inputBox(body, {placeholder = "Search...", wrap = {Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 0, 30), BackgroundColor3 = T.field}})
    box.Position, box.Size = UDim2.fromOffset(32, 0), UDim2.new(1, -42, 1, 0)
    mkIcon(sbox, "search", 12, T.dim, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)})
    local list = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 76), Size = UDim2.new(1, -12, 1, -84), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 2, ScrollBarImageTransparency = 0.35, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, body)
    skin(list, "ScrollBarImageColor3", "accent")
    new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, list)
    new("UIPadding", {PaddingRight = UDim.new(0, 4)}, list) -- ruang untuk scrollbar
    local empty = text(list, {Text = "No results", Size = UDim2.new(1, 0, 0, 30), TextXAlignment = XC, W = 2, TextSize = 11, TextColor3 = T.faint, Visible = false, LayoutOrder = 999999})

    local function repaint()
        local n = 0
        for _, r in ipairs(rows) do
            r.paint()
            if spec and spec.isSel(r.name) then n = n + 1 end
        end
        if spec then dcount.Text = spec.multi and (n .. "/" .. #rows) or (#rows .. " options") end
    end
    function D.close()
        if not ov.Visible then return end
        spec = nil
        tok = tok + 1
        local my = tok
        play(ov, {BackgroundTransparency = 1}, 0.25)
        play(dr, {Position = UDim2.new(1, DW + 20, 0.5, 0)}, 0.25, QUINT, Enum.EasingDirection.In)
        task.delay(NOANIM and 0 or aT(0.27), function() if tok == my then ov.Visible = false end end)
    end
    function D.open(sp)
        spec = sp
        tok = tok + 1
        box.Text = ""
        dtitle.Text = string.upper(tostring(sp.title or ""))
        list.CanvasPosition = Vector2.new(0, 0)
        for _, r in ipairs(rows) do r.btn:Destroy() end
        rows = {}
        for i, n in ipairs(sp.options) do
            local name = tostring(n)
            local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.navOn, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i}, list)
            corner(b, 8)
            local tx, cbox, cst, mark, tick, markIc, bar = 12, nil, nil, nil, nil, nil, nil
            if sp.multi then
                -- checkbox bergaya toggle: kotak bulat, garis tipis, isi aksen saat dipilih
                cbox = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = T.off, BorderSizePixel = 0}, b)
                corner(cbox, 5)
                cst = stroke(cbox, T.swLn, 1, 0)
                markIc = mkIcon(cbox, "check", 11, WHITE, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false})
                mark = markIc.inst
                tx = 34
            else
                -- pilihan aktif: kotak gelap + garis putih di kiri (sama seperti tab aktif di sidebar) + centang di kanan
                bar = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, b)
                corner(bar, "full")
                tick = mkIcon(b, "check", 13, T.accent, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Visible = false})
            end
            local sc = sp.swatch and sp.swatch(name)
            if sc then
                local dot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, tx, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = sc, BorderSizePixel = 0}, b)
                corner(dot, "full")
                tx = tx + 20
            end
            local lb = text(b, {Text = name, Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + (tick and 30 or 8)), 1, 0), W = 2, TextSize = 11, TextColor3 = T.dim})
            local r = {btn = b, name = name}
            function r.paint()
                local on = sp.isSel(name)
                play(b, {BackgroundColor3 = T.navOn, BackgroundTransparency = on and 0 or 1}, 0.12)
                lb.TextColor3 = on and T.text or T.dim
                lb.FontFace = on and FONT[3] or FONT[2]
                if sp.multi then
                    play(cbox, {BackgroundColor3 = on and T.accent or T.off}, 0.12)
                    cst.Color = on and T.accent or T.swLn
                    mark.Visible = on and true or false
                    markIc.tint(onAcc(), 0)
                else
                    tick.tint(T.accent, 0)
                    tick.inst.Visible = on and true or false
                    play(bar, {Size = UDim2.fromOffset(3, on and 14 or 0)}, 0.15)
                end
            end
            b.MouseEnter:Connect(function()
                if not sp.isSel(name) then
                    lb.TextColor3 = T.text
                    play(b, {BackgroundColor3 = T.hover, BackgroundTransparency = 0.45}, 0.12)
                end
            end)
            b.MouseLeave:Connect(r.paint)
            b.MouseButton1Click:Connect(function()
                sp.pick(name)
                repaint()
                if not sp.multi then D.close() end
            end)
            rows[i] = r
            if not NOANIM and i <= 12 then -- 12 pilihan pertama muncul berurutan
                lb.TextTransparency = 1
                task.delay(aT(0.05 + i * 0.022), function() if rows[i] == r then play(lb, {TextTransparency = 0}, 0.24) end end)
            end
        end
        repaint()
        ov.Visible = true
        play(ov, {BackgroundTransparency = 0.5}, 0.25)
        dr.Position = UDim2.new(1, DW + 20, 0.5, 0)
        play(dr, {Position = UDim2.new(1, -14, 0.5, 0)}, 0.36)
    end
    box:GetPropertyChangedSignal("Text"):Connect(function()
        local q = box.Text:lower()
        local shown = 0
        for _, r in ipairs(rows) do
            local v = (q == "") or (r.name:lower():find(q, 1, true) ~= nil)
            r.btn.Visible = v
            if v then shown = shown + 1 end
        end
        empty.Visible = (shown == 0) and (#rows > 0) -- "No results" saat pencarian kosong
    end)
    ov.MouseButton1Click:Connect(D.close)
    return D
end

-- v1.0.2 POPUP DROPDOWN (gaya video): daftar muncul tepat di bawah kolom pilihan (boleh keluar dari window), bukan panel geser.
-- API sama dengan makeDrawer: D.open(spec) / D.close(); spec.anchor = kolom pilihan yang jadi patokan posisi.
local function makePopup(host, rad)
    local D, spec, rows, tok = {}, nil, {}, 0
    local scr = host:FindFirstAncestorOfClass("ScreenGui")
    local rootF = scr and scr:FindFirstChild("Root")
    local uiSc = rootF and rootF:FindFirstChildOfClass("UIScale")
    local ov = new("TextButton", {Name = "DropPopup", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 500, BorderSizePixel = 0}, rootF or host)
    local body = new("Frame", {Name = "Body", Size = UDim2.fromOffset(160, 8), BackgroundColor3 = Color3.fromRGB(10, 10, 13), BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, ov)
    corner(body, 12)
    stroke(body, WHITE, 1, 0.86)
    local sbox, box = inputBox(body, {placeholder = "Search...", wrap = {Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 30), BackgroundColor3 = T.field}})
    box.Position, box.Size = UDim2.fromOffset(32, 0), UDim2.new(1, -42, 1, 0)
    mkIcon(sbox, "search", 12, T.dim, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)})
    local list = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 2, ScrollBarImageTransparency = 0.35, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, body)
    skin(list, "ScrollBarImageColor3", "accent")
    new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, list)
    new("UIPadding", {PaddingRight = UDim.new(0, 3)}, list)
    local empty = text(list, {Text = "No results", Size = UDim2.new(1, 0, 0, 30), TextXAlignment = XC, W = 2, TextSize = 11, TextColor3 = T.faint, Visible = false, LayoutOrder = 999999})
    local TXT = Color3.fromRGB(226, 228, 236)

    local function repaint()
        for _, r in ipairs(rows) do r.paint() end
    end
    function D.close()
        if not ov.Visible then return end
        spec = nil
        tok = tok + 1
        local my = tok
        play(body, {Size = UDim2.fromOffset(body.Size.X.Offset, 8), BackgroundTransparency = 1}, 0.16, QUINT, Enum.EasingDirection.In)
        task.delay(NOANIM and 0 or aT(0.18), function() if tok == my then ov.Visible = false end end)
    end
    function D.open(sp)
        spec = sp
        tok = tok + 1
        box.Text = ""
        list.CanvasPosition = Vector2.new(0, 0)
        for _, r in ipairs(rows) do r.btn:Destroy() end
        rows = {}
        local n = #sp.options
        local hasSearch = n > 7
        sbox.Visible = hasSearch
        list.Position = UDim2.fromOffset(6, hasSearch and 42 or 6)
        list.Size = UDim2.new(1, -12, 1, hasSearch and -48 or -12)
        empty.Text = "No options"
        empty.Visible = (n == 0)
        for i, nm in ipairs(sp.options) do
            local name = tostring(nm)
            local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.hover, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i}, list)
            corner(b, 10)
            local tx, cbox, cst, mark, markIc = 14, nil, nil, nil, nil
            if sp.multi then
                cbox = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = T.off, BorderSizePixel = 0}, b)
                corner(cbox, 5)
                cst = stroke(cbox, T.swLn, 1, 0)
                markIc = mkIcon(cbox, "check", 11, WHITE, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false})
                mark = markIc.inst
                tx = 34
            end
            local sc = sp.swatch and sp.swatch(name)
            if sc then
                local dot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, tx, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = sc, BorderSizePixel = 0}, b)
                corner(dot, "full")
                tx = tx + 20
            end
            local lb = text(b, {Text = name, Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + 8), 1, 0), W = 3, TextSize = 12, TextColor3 = TXT})
            local r = {btn = b, name = name}
            function r.paint()
                local on = sp.isSel(name)
                play(b, {BackgroundColor3 = T.hover, BackgroundTransparency = on and 0 or 1}, 0.12)
                lb.TextColor3 = on and T.accentL or TXT
                if sp.multi then
                    play(cbox, {BackgroundColor3 = on and T.accent or T.off}, 0.12)
                    cst.Color = on and T.accent or T.swLn
                    mark.Visible = on and true or false
                    markIc.tint(onAcc(), 0)
                end
            end
            b.MouseEnter:Connect(function()
                if not sp.isSel(name) then play(b, {BackgroundColor3 = T.hover, BackgroundTransparency = 0.55}, 0.12) end
            end)
            b.MouseLeave:Connect(r.paint)
            b.MouseButton1Click:Connect(function()
                sp.pick(name)
                repaint()
                if not sp.multi then D.close() end
            end)
            rows[i] = r
        end
        repaint()
        -- posisi: tepat di bawah kolom pilihan, rata kanan; kalau tidak muat di bawah, naik ke atas
        local s = uiSc and uiSc.Scale or 1
        local rp = rootF and rootF.AbsolutePosition or Vector2.new(0, 0)
        local vw = rootF and (rootF.AbsoluteSize.X / s) or 800
        local vh = rootF and (rootF.AbsoluteSize.Y / s) or 600
        local shown = math.min(math.max(n, 1), 6)
        local h = shown * 34 + (shown - 1) * 2 + 12 + (hasSearch and 36 or 0)
        local anc = sp.anchor
        local ax, ay, aw, ah = vw / 2 - 80, vh / 2, 160, 0
        if anc and anc.Parent then
            local ap, asz = anc.AbsolutePosition, anc.AbsoluteSize
            ax, ay, aw, ah = (ap.X - rp.X) / s, (ap.Y - rp.Y) / s, asz.X / s, asz.Y / s
        end
        local w = math.clamp(math.max(aw, 150), 150, 260)
        local x = math.clamp(ax + aw - w, 8, math.max(8, vw - w - 8))
        local up = (ay + ah + 6 + h > vh - 8) and (ay - h - 6 >= 8)
        body.AnchorPoint = Vector2.new(0, up and 1 or 0)
        body.Position = UDim2.fromOffset(x, up and (ay - 6) or (ay + ah + 6))
        body.Size = UDim2.fromOffset(w, 8)
        body.BackgroundTransparency = 1
        ov.Visible = true
        play(body, {Size = UDim2.fromOffset(w, h), BackgroundTransparency = 0.04}, 0.26, QUINT)
    end
    box:GetPropertyChangedSignal("Text"):Connect(function()
        local q = box.Text:lower()
        local shown = 0
        for _, r in ipairs(rows) do
            local v = (q == "") or (r.name:lower():find(q, 1, true) ~= nil)
            r.btn.Visible = v
            if v then shown = shown + 1 end
        end
        if #rows > 0 then empty.Text = "No results" empty.Visible = (shown == 0) end
    end)
    ov.MouseButton1Click:Connect(D.close)
    return D
end

local function newCtx(hostF, rad)
    local c = {}
    function c.drawer()
        if not c.d then c.d = (SPHINX.DropStyle == "drawer") and makeDrawer(hostF, rad) or makePopup(hostF, rad) end
        return c.d
    end
    return c
end

----------------------------------------------------------------------
-- WINDOW
----------------------------------------------------------------------
-- KEY SYSTEM gaya SPHINX (window kecil 560x308, 2 kolom: kiri form key, kanan gambar). Tanpa pilihan provider. Panggil SEBELUM CreateWindow.
-- Fungsi ini menunggu sampai key benar (return true) atau window ditutup (return false).
--   local ok = SPHINX:KeySystem({
--       GetKeyLink = "https://...",                  -- tombol "Get Key": link disalin ke clipboard
--       Discord    = "https://discord.gg/...",       -- tombol "Contact Support": link disalin
--       Note       = "About 1 minute",               -- opsional: teks kecil di kanan "QUICK TIPS"
--       Keys       = {"KEY-AAAA", "KEY-BBBB"},       -- cara 1: daftar lokal (siapa pun yang membaca script bisa melihatnya)
--       Url        = "https://host/check?key={key}", -- cara 2: GET ke servermu; balasan "true"/"valid" atau JSON {"valid":true,"message":"Premium"}
--       Validate   = function(key) return true, "Premium" end, -- cara 3: fungsi sendiri (boleh yield), prioritas tertinggi
--       Attempts = 3, Lockout = 30, SaveKey = true, Blur = true, Closable = true, Accent = Color3.fromRGB(236, 238, 245),
--       Games = 39, Game = "The Forge", GameTag = "Premium Only", GameIcon = "rbxassetid://ID", Executor = "Delta", -- kartu di kanan bawah (Game / Executor otomatis kalau dikosongkan)
--       -- Games juga boleh tabel: Games = {[1234567890] = "The Forge", [987654321] = "Another Game"} -> angka total = jumlah isi tabel, nama game = yang cocok dengan game.PlaceId
--       Tips = {"Press Get Key to copy the link", "Open the copied link in your browser", "Finish the steps, paste the key, Login"},
--       Logo = "rbxassetid://ID", Art = "rbxassetid://ID", -- opsional: timpa logo SPHINX / gambar samping bawaan (Art = false -> tanpa gambar)
--       OnSuccess = function(key, info) end, OnClose = function() end, OnGetKey = function() end, Async = false,
--   })
--   if not ok then return end
function SPHINX:KeySystem(cfg)
    cfg = type(cfg) == "table" and cfg or {}
    local W, H = 560, 308
    local LX, LW = 22, 244 -- kolom kiri: x awal & lebar
    local accent = typeof(cfg.Accent) == "Color3" and cfg.Accent or Color3.fromRGB(236, 238, 245)
    local accL, accD = accent:Lerp(WHITE, 0.25), accent:Lerp(Color3.new(0, 0, 0), 0.35)
    local ERR = accent:Lerp(WHITE, 0.45)
    local GREEN, DIM, FAINT, LINE = Color3.fromRGB(61, 220, 132), Color3.fromRGB(154, 154, 164), Color3.fromRGB(140, 140, 150), Color3.fromRGB(43, 43, 51)
    local PANEL, CARD, CARDLN = Color3.fromRGB(14, 14, 17), Color3.fromRGB(21, 21, 24), Color3.fromRGB(46, 46, 52) -- PANEL harus sama dengan warna tepi gambar anime
    local PURPLE, GOLD, ONACC = Color3.fromRGB(165, 143, 232), Color3.fromRGB(232, 192, 96), Color3.fromRGB(14, 14, 18)
    local maxTries = math.max(1, math.floor(tonumber(cfg.Attempts) or 3))
    local lockSec = math.max(5, tonumber(cfg.Lockout) or 30)
    local saveFile = tostring(cfg.SaveFile or "SPHINX_key.txt")
    local canSave = cfg.SaveKey ~= false and writefile ~= nil and readfile ~= nil and isfile ~= nil
    local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
    local function assetId(v)
        v = tostring(v)
        if v:match("^%d+$") then return "rbxassetid://" .. v end
        return v
    end
    local KA = SPHINX.KeyAssets or {}
    local function loadAsset(data, tag, ext) -- base64 -> file di folder SPHINX_HUB -> getcustomasset ("" kalau executor tidak punya file API)
        if type(data) ~= "string" or data == "" or not (isfile and getcustomasset and writefile) then return "" end
        local p = CFG .. "/sphinx_key_" .. tag .. "_" .. #data .. ext
        local function asset() local ok, a = pcall(getcustomasset, p) return (ok and type(a) == "string" and a ~= "") and a or nil end
        local ok, has = pcall(isfile, p)
        if not (ok and has) then
            local ok2, bytes = pcall(b64dec, data)
            if not (ok2 and type(bytes) == "string" and #bytes > 64) then return "" end
            pcall(writefile, p, bytes)
            task.wait(0.05)
        end
        return asset() or ""
    end
    local logoImg = (cfg.Logo ~= nil and cfg.Logo ~= false) and assetId(cfg.Logo) or loadAsset(KA.Logo, "logo", ".png")
    local artImg = (cfg.Art == false) and "" or ((cfg.Art ~= nil) and assetId(cfg.Art) or loadAsset(KA.Art, "art", ".jpg"))

    -- info kartu kanan bawah. Games = angka (39) ATAU tabel {[PlaceId] = "Nama Game"}: total game dihitung otomatis, nama game ikut game yang sedang dimainkan
    local gamesN, gameAuto = tostring(cfg.Games or 39), nil
    if type(cfg.Games) == "table" then
        local n = 0
        for k, v in pairs(cfg.Games) do
            n = n + 1
            if (k == game.PlaceId or k == game.GameId or k == tostring(game.PlaceId)) and type(v) == "string" then gameAuto = v end
        end
        gamesN = tostring(n)
    end
    local exName = tostring(cfg.Executor or "")
    if exName == "" then
        local okx, n = pcall(function() return identifyexecutor and identifyexecutor() end)
        exName = (okx and type(n) == "string" and n ~= "") and n or "Unknown"
    end
    local gameIcon = cfg.GameIcon and assetId(cfg.GameIcon) or ("rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150")

    -- GUI + overlay
    local pl = Players.LocalPlayer
    local pg = pl:WaitForChild("PlayerGui")
    local host = pg
    pcall(function() if gethui then host = gethui() end end)
    for _, h in ipairs({host, pg}) do
        local old = h:FindFirstChild("SPHINX_KEY")
        if old then old:Destroy() end
    end
    pcall(function() local ob = Lighting:FindFirstChild("SPHINX_KeyBlur") if ob then ob:Destroy() end end)
    local gui = new("ScreenGui", {Name = "SPHINX_KEY", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 120})
    gui.Parent = host
    local dim = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true}, gui)
    play(dim, {BackgroundTransparency = 0.38}, 0.35)
    local blur
    if cfg.Blur ~= false then
        pcall(function()
            blur = new("BlurEffect", {Name = "SPHINX_KeyBlur", Size = 0}, Lighting)
            play(blur, {Size = 14}, 0.4)
        end)
    end
    local function pulseLoop(o, prop, to, t) -- denyut halus tanpa henti
        if NOANIM then return end
        pcall(function() TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {[prop] = to}):Play() end)
    end

    -- panel (wrap = skala layar, holder = animasi buka/tutup)
    local wrap = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1}, gui)
    local fit = new("UIScale", {Scale = 1}, wrap)
    local function refit()
        local vp = gui.AbsoluteSize
        fit.Scale = math.clamp(math.min(vp.X / (W + 40), vp.Y / (H + 60)), 0.5, 1.3)
    end
    refit()
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
    local holder = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, wrap)
    local pop = new("UIScale", {Scale = 0.93}, holder)
    local halos = {}
    for i, pad in ipairs({22, 10}) do -- halo cahaya berlapis di belakang panel
        local g = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, pad, 1, pad), BackgroundColor3 = accent, BackgroundTransparency = (i == 1) and 0.95 or 0.9, BorderSizePixel = 0}, holder)
        corner(g, 18 + pad / 2)
        halos[i] = g
    end
    pulseLoop(halos[1], "BackgroundTransparency", 0.975, 2.2)
    local panel = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = PANEL, BorderSizePixel = 0}, holder)
    corner(panel, 18)
    local panelSt = stroke(panel, accent, 1, 0.75)
    local edge = new("Frame", {Position = UDim2.new(0, 24, 0, -1), Size = UDim2.new(1, -48, 0, 2), BackgroundColor3 = accL, BorderSizePixel = 0, ZIndex = 5}, panel)
    new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, edge)

    local function group() return new("CanvasGroup", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1}, panel) end
    local artG = group() -- gambar anime (tetap tampil di layar sukses)
    corner(artG, 18)
    local idle = group()
    local done = group()
    done.Visible = false

    -- gambar anime di kanan (tepinya sudah memudar ke warna PANEL)
    if artImg ~= "" then
        local aw = math.floor(H * 347 / 480 + 0.5)
        new("ImageLabel", {Name = "Art", BackgroundTransparency = 1, BorderSizePixel = 0, Image = artImg, Position = UDim2.fromOffset(W - aw - 25, 0), Size = UDim2.fromOffset(aw, H), ScaleType = Enum.ScaleType.Stretch}, artG)
    end

    -- logo SPHINX (gambar; kalau tidak termuat dibuat dari kode)
    if logoImg ~= "" then
        new("ImageLabel", {Name = "Logo", BackgroundTransparency = 1, BorderSizePixel = 0, Image = logoImg, Position = UDim2.fromOffset(20, 15), Size = UDim2.fromOffset(176, 47), ScaleType = Enum.ScaleType.Fit}, idle)
    else
        local nh = 40
        sxN(idle, nh, {Position = UDim2.fromOffset(LX, 18)})
        local wmRich = (cfg.Title == nil) and nameRich(hexOf(accent)) or tostring(cfg.Title)
        text(idle, {Text = wmRich, RichText = true, FontFace = FONT_I, TextSize = 24, Position = UDim2.fromOffset(72, 16), Size = UDim2.fromOffset(190, 26), TextColor3 = WHITE, TextTruncate = NOTRUNC})
        text(idle, {Text = spaced(tostring(cfg.Tagline or SX.Tag), "", ""), RichText = true, W = 2, TextSize = 8, Position = UDim2.fromOffset(73, 44), Size = UDim2.fromOffset(190, 12), TextColor3 = FAINT, TextTruncate = NOTRUNC})
    end

    -- tombol Exit (kanan atas)
    local closable = cfg.Closable ~= false
    local closeB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = CARD, Visible = closable, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 14), Size = UDim2.fromOffset(66, 24), BorderSizePixel = 0}, idle)
    corner(closeB, 7)
    local closeSt = stroke(closeB, accent, 1, 0.45)
    local closeIc = mkIcon(closeB, "logout", 12, DIM, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)})
    local closeTx = text(closeB, {Text = "Exit", W = 2, TextSize = 10, TextColor3 = Color3.fromRGB(228, 228, 234), Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -34, 1, 0), TextTruncate = NOTRUNC})
    closeB.MouseEnter:Connect(function() play(closeSt, {Transparency = 0}, 0.12) closeIc.tint(WHITE, 0.12) end)
    closeB.MouseLeave:Connect(function() play(closeSt, {Transparency = 0.45}, 0.12) closeIc.tint(DIM, 0.12) end)

    -- input key
    local inF = new("Frame", {Position = UDim2.fromOffset(LX, 76), Size = UDim2.fromOffset(LW, 38), BackgroundColor3 = Color3.fromRGB(19, 19, 22), BorderSizePixel = 0}, idle)
    corner(inF, 10)
    local inSt = stroke(inF, LINE, 1, 0)
    local box = new("TextBox", {Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -52, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Enter key", PlaceholderColor3 = FAINT,
        TextColor3 = WHITE, Font = Enum.Font.Code, TextSize = 13, TextXAlignment = XL, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd}, inF)
    local pasteB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = accent:Lerp(PANEL, 0.78), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(26, 26), BorderSizePixel = 0}, inF)
    corner(pasteB, 8)
    local pasteIc = mkIcon(pasteB, "copy", 13, accL, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
    pasteB.MouseEnter:Connect(function() play(pasteB, {BackgroundColor3 = accent:Lerp(PANEL, 0.6)}, 0.12) pasteIc.tint(WHITE, 0.12) end)
    pasteB.MouseLeave:Connect(function() play(pasteB, {BackgroundColor3 = accent:Lerp(PANEL, 0.78)}, 0.12) pasteIc.tint(accL, 0.12) end)

    -- tombol Login + Get Key
    local verB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, Position = UDim2.fromOffset(LX, 124), Size = UDim2.fromOffset(142, 38), BorderSizePixel = 0, ClipsDescendants = true}, idle)
    corner(verB, 10)
    new("UIGradient", {Rotation = 90, Color = ColorSequence.new(accent:Lerp(WHITE, 0.06), accent:Lerp(Color3.new(0, 0, 0), 0.14))}, verB)
    local verSt = stroke(verB, accL, 1.5, 0.6)
    pulseLoop(verSt, "Transparency", 0.9, 1.1)
    local verTxt = text(verB, {Text = "Login", W = 4, TextSize = 12, TextXAlignment = XC, TextColor3 = ONACC, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromScale(1, 1), TextTruncate = NOTRUNC, ZIndex = 3})
    local verIc = mkIcon(verB, "unlock", 14, ONACC, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -26, 0.5, 0), ZIndex = 3})
    local spin = mkIcon(verB, "refresh", 14, ONACC, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -30, 0.5, 0), ZIndex = 3})
    spin.inst.Visible = false
    local shine = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -60, 0.5, 0), Size = UDim2.fromOffset(34, 90), Rotation = 20, BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 2}, verB)
    new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, shine)

    local getB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = CARD, Position = UDim2.fromOffset(LX + 148, 124), Size = UDim2.fromOffset(LW - 148, 38), BorderSizePixel = 0}, idle)
    corner(getB, 10)
    local getSt = stroke(getB, accent, 1, 0.45)
    mkIcon(getB, "pencil", 13, DIM, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -27, 0.5, 0)})
    text(getB, {Text = "Get Key", W = 3, TextSize = 12, TextXAlignment = XC, TextColor3 = Color3.fromRGB(232, 232, 238), Position = UDim2.fromOffset(9, 0), Size = UDim2.fromScale(1, 1), TextTruncate = NOTRUNC})
    getB.MouseEnter:Connect(function() play(getSt, {Transparency = 0}, 0.12) end)
    getB.MouseLeave:Connect(function() play(getSt, {Transparency = 0.45}, 0.12) end)

    -- progress (saat memverifikasi) + status + titik percobaan
    local pbar = new("Frame", {Position = UDim2.fromOffset(LX, 167), Size = UDim2.fromOffset(LW, 3), BackgroundColor3 = Color3.fromRGB(27, 27, 33), BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, idle)
    corner(pbar, "full")
    local pfill = new("Frame", {Position = UDim2.fromScale(-0.4, 0), Size = UDim2.fromScale(0.4, 1), BackgroundColor3 = accL, BorderSizePixel = 0}, pbar)
    corner(pfill, "full")
    new("UIGradient", {Color = ColorSequence.new(accD, accL)}, pfill)
    local stIc = mkIcon(idle, "alert", 13, ERR, {Position = UDim2.fromOffset(LX, 174)})
    stIc.inst.Visible = false
    local dotsW = maxTries * 11
    local stTxt = text(idle, {Text = "", W = 3, TextSize = 10, Position = UDim2.fromOffset(LX + 18, 173), Size = UDim2.fromOffset(LW - 18 - dotsW - 6, 15), TextColor3 = ERR, TextTransparency = 1})
    local function setStatus(msg, kind)
        if not msg or msg == "" then
            play(stTxt, {TextTransparency = 1}, 0.15)
            stIc.inst.Visible = false
            return
        end
        local col = (kind == "ok") and GREEN or (kind == "info") and DIM or ERR
        stTxt.Text = msg
        stTxt.TextColor3 = col
        stIc.set((kind == "ok") and "check" or (kind == "info") and "info" or "alert")
        stIc.tint(col, 0)
        stIc.inst.Visible = true
        stTxt.TextTransparency = 1
        play(stTxt, {TextTransparency = 0}, 0.2)
    end
    local dots = {}
    for i = 1, maxTries do
        dots[i] = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(LX + LW - (maxTries - i) * 11, 177), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Color3.fromRGB(51, 51, 60), BorderSizePixel = 0}, idle)
        corner(dots[i], "full")
    end

    -- quick tips
    local tipsY = 192
    mkIcon(idle, "info", 13, PURPLE, {Position = UDim2.fromOffset(LX, tipsY - 1)})
    text(idle, {Text = "QUICK TIPS", W = 3, TextSize = 9, Position = UDim2.fromOffset(LX + 19, tipsY), Size = UDim2.fromOffset(90, 12), TextColor3 = DIM, TextTruncate = NOTRUNC})
    text(idle, {Text = tostring(cfg.Note or "About 1 minute"), W = 2, TextSize = 9, TextXAlignment = XR, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(LX + LW, tipsY), Size = UDim2.fromOffset(140, 12), TextColor3 = FAINT})
    local tips = type(cfg.Tips) == "table" and cfg.Tips or {"Press Get Key to copy the link", "Open the copied link in your browser", "Finish the steps, paste the key, Login"}
    for i = 1, math.min(3, #tips) do
        local y = tipsY + 17 + (i - 1) * 18
        local nb = new("Frame", {Position = UDim2.fromOffset(LX, y), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = Color3.fromRGB(36, 36, 41), BorderSizePixel = 0}, idle)
        corner(nb, 4)
        text(nb, {Text = tostring(i), W = 3, TextSize = 9, TextXAlignment = XC, TextColor3 = DIM, Size = UDim2.fromScale(1, 1), TextTruncate = NOTRUNC})
        text(idle, {Text = tostring(tips[i]), W = 2, TextSize = 10, Position = UDim2.fromOffset(LX + 22, y), Size = UDim2.fromOffset(LW - 22, 15), TextColor3 = Color3.fromRGB(205, 205, 212)})
    end

    -- Contact Support
    local supB = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, Position = UDim2.fromOffset(LX, 270), Size = UDim2.fromOffset(LW, 26), BorderSizePixel = 0}, idle)
    corner(supB, 8)
    local supGrad = new("UIGradient", {Rotation = 90, Color = ColorSequence.new(accent:Lerp(WHITE, 0.04), accent:Lerp(Color3.new(0, 0, 0), 0.1))}, supB)
    mkIcon(supB, "gamepad", 13, ONACC, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -48, 0.5, 0)})
    text(supB, {Text = "Contact Support", W = 4, TextSize = 11, TextXAlignment = XC, TextColor3 = ONACC, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromScale(1, 1), TextTruncate = NOTRUNC})
    supB.MouseEnter:Connect(function() supGrad.Color = ColorSequence.new(accL, accent) end)
    supB.MouseLeave:Connect(function() supGrad.Color = ColorSequence.new(accent:Lerp(WHITE, 0.04), accent:Lerp(Color3.new(0, 0, 0), 0.1)) end)

    -- kartu kanan bawah: Games / Game / Executor
    local function card(x, w)
        local c = new("Frame", {Position = UDim2.fromOffset(x, 258), Size = UDim2.fromOffset(w, 38), BackgroundColor3 = CARD, BackgroundTransparency = 0.04, BorderSizePixel = 0}, idle)
        corner(c, 9)
        stroke(c, CARDLN, 1, 0)
        return c
    end
    local c1 = card(278, 66)
    mkIcon(c1, "play", 14, accent, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0)})
    text(c1, {Text = "Games", W = 3, TextSize = 10, Position = UDim2.fromOffset(28, 6), Size = UDim2.new(1, -30, 0, 13), TextColor3 = WHITE, TextTruncate = NOTRUNC})
    text(c1, {Text = gamesN, W = 3, TextSize = 10, Position = UDim2.fromOffset(28, 20), Size = UDim2.new(1, -30, 0, 12), TextColor3 = PURPLE})
    local c2 = card(350, 108)
    local thumb = new("ImageLabel", {BackgroundColor3 = Color3.fromRGB(32, 32, 37), BorderSizePixel = 0, Image = gameIcon, Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(26, 26), ScaleType = Enum.ScaleType.Crop}, c2)
    corner(thumb, 6)
    local gameLbl = text(c2, {Text = tostring(cfg.Game or gameAuto or "Game"), W = 3, TextSize = 10, Position = UDim2.fromOffset(38, 6), Size = UDim2.new(1, -42, 0, 13), TextColor3 = WHITE})
    text(c2, {Text = tostring(cfg.GameTag or "Premium Only"), W = 2, TextSize = 9, Position = UDim2.fromOffset(38, 20), Size = UDim2.new(1, -42, 0, 12), TextColor3 = GOLD})
    if cfg.Game == nil and gameAuto == nil then
        task.spawn(function()
            local okg, n = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name end)
            if okg and type(n) == "string" and n ~= "" and gameLbl.Parent then gameLbl.Text = n end
        end)
    end
    local c3 = card(464, 76)
    mkIcon(c3, "cpu", 14, accent, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0)})
    text(c3, {Text = "Executor", W = 3, TextSize = 10, Position = UDim2.fromOffset(28, 6), Size = UDim2.new(1, -30, 0, 13), TextColor3 = WHITE, TextTruncate = NOTRUNC})
    text(c3, {Text = exName, W = 3, TextSize = 10, Position = UDim2.fromOffset(28, 20), Size = UDim2.new(1, -30, 0, 12), TextColor3 = PURPLE})

    -- layar sukses (di kolom kiri, gambar anime tetap terlihat)
    local cx = LX + LW / 2
    local ring = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, 92), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, BorderSizePixel = 0}, done)
    corner(ring, "full")
    local ringSt = stroke(ring, GREEN, 2, 0)
    local pulseR = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, ring)
    corner(pulseR, "full")
    local pulseSt = stroke(pulseR, GREEN, 1.5, 1)
    local okIc = mkIcon(ring, "check", 28, GREEN, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
    okIc.inst.Visible = false
    text(done, {Text = "Key accepted", W = 4, TextSize = 17, TextXAlignment = XC, Position = UDim2.fromOffset(LX, 134), Size = UDim2.fromOffset(LW, 22), TextColor3 = WHITE})
    local doneInfo = text(done, {Text = "Welcome", W = 2, TextSize = 11, TextXAlignment = XC, Position = UDim2.fromOffset(LX, 160), Size = UDim2.fromOffset(LW, 14), TextColor3 = DIM})
    local dbar = new("Frame", {Position = UDim2.fromOffset(LX, 224), Size = UDim2.fromOffset(LW, 4), BackgroundColor3 = Color3.fromRGB(27, 27, 33), BorderSizePixel = 0, ClipsDescendants = true}, done)
    corner(dbar, "full")
    local dfill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0}, dbar)
    corner(dfill, "full")
    text(done, {Text = "Loading hub...", W = 2, TextSize = 10, Position = UDim2.fromOffset(LX, 236), Size = UDim2.fromOffset(120, 14), TextColor3 = FAINT})
    text(done, {Text = tostring(cfg.Title or SX.Name), W = 4, TextSize = 10, TextXAlignment = XR, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(LX + LW, 236), Size = UDim2.fromOffset(120, 14), TextColor3 = accL})

    -- logika
    local state, tries, result = "idle", 0, nil
    local function paintDots()
        for i, d in ipairs(dots) do play(d, {BackgroundColor3 = (i <= tries) and accL or Color3.fromRGB(51, 51, 60)}, 0.2) end
    end
    local function finish(ok)
        if result ~= nil then return end
        result = ok and true or false
        state = "closed"
        play(idle, {GroupTransparency = 1}, 0.2)
        play(done, {GroupTransparency = 1}, 0.2)
        play(artG, {GroupTransparency = 1}, 0.25)
        play(pop, {Scale = 0.94}, 0.25)
        play(holder, {Position = UDim2.new(0.5, 0, 0.5, 10)}, 0.25)
        play(dim, {BackgroundTransparency = 1}, 0.3)
        if blur then play(blur, {Size = 0}, 0.3) end
        task.delay(NOANIM and 0 or 0.4, function()
            pcall(function() gui:Destroy() end)
            if blur then pcall(function() blur:Destroy() end) end
        end)
        if ok then safe(cfg.OnSuccess, cfg.__key, cfg.__info) else safe(cfg.OnClose) end
    end
    gui.Destroying:Connect(function()
        if result == nil then result = false end
    end)
    closeB.MouseButton1Click:Connect(function() if state ~= "done" then finish(false) end end)

    local function checkKey(key)
        local function bool(v) return v == true or v == 1 end
        if type(cfg.Validate) == "function" then
            local ok, a, b = pcall(cfg.Validate, key)
            if not ok then warn("[SPHINX] KeySystem Validate error: " .. tostring(a)) return false, "Could not verify the key. Try again." end
            return bool(a), type(b) == "string" and b or nil
        end
        if type(cfg.Url) == "string" then
            local enc = Http:UrlEncode(key)
            local url = cfg.Url
            if url:find("{key}", 1, true) then url = url:gsub("{key}", function() return enc end)
            else url = url .. (url:find("?", 1, true) and "&" or "?") .. "key=" .. enc end
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if not ok then return false, "Could not reach the key server." end
            body = trim(body)
            local low = body:lower()
            if low == "true" or low == "valid" or low == "ok" or low == "success" or low == "1" then return true end
            local okj, data = pcall(function() return Http:JSONDecode(body) end)
            if okj and type(data) == "table" then
                local v = data.valid
                if v == nil then v = data.success end
                if v == nil then v = data.ok end
                local msg = data.message or data.info or data.expires
                return bool(v), type(msg) == "string" and msg or nil
            end
            return false
        end
        if type(cfg.Keys) == "table" then
            local low = key:lower()
            for _, k in ipairs(cfg.Keys) do
                if trim(k):lower() == low then return true end
            end
            return false
        end
        warn("[SPHINX] KeySystem: isi Keys, Url atau Validate.")
        return false, "Key check is not configured."
    end

    local function setBusy(on)
        verTxt.Text = on and "Verifying" or "Login"
        verIc.inst.Visible = not on
        spin.inst.Visible = on
        pbar.Visible = on
        play(inSt, {Color = on and accL or LINE}, 0.15)
        if on then
            if not NOANIM then pcall(function() TweenService:Create(spin.inst, TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), {Rotation = 360}):Play() end) end
            task.spawn(function()
                while state == "busy" and gui.Parent do
                    pfill.Position = UDim2.fromScale(-0.4, 0)
                    play(pfill, {Position = UDim2.fromScale(1, 0)}, 0.8, Enum.EasingStyle.Sine)
                    task.wait(0.85)
                end
            end)
        else
            pcall(function() TweenService:Create(spin.inst, TweenInfo.new(0), {Rotation = 0}):Play() end)
        end
    end
    local function shake()
        task.spawn(function()
            for _, dx in ipairs({-9, 8, -6, 4, 0}) do
                play(inF, {Position = UDim2.fromOffset(LX + dx, 76)}, 0.05, Enum.EasingStyle.Linear)
                task.wait(0.05)
            end
        end)
    end
    local function success(key, info)
        state = "done"
        cfg.__key, cfg.__info = key, info
        if canSave then pcall(function() writefile(saveFile, key) end) end
        doneInfo.Text = info or "Welcome"
        done.Visible = true
        done.GroupTransparency = 1
        play(idle, {GroupTransparency = 1}, 0.2)
        play(done, {GroupTransparency = 0}, 0.3)
        play(panelSt, {Color = GREEN}, 0.4)
        for _, g in ipairs(halos) do play(g, {BackgroundColor3 = GREEN}, 0.4) end
        task.spawn(function()
            task.wait(0.15)
            ring.Size = UDim2.fromOffset(46, 46)
            play(ring, {Size = UDim2.fromOffset(60, 60)}, 0.4, BACK)
            okIc.inst.Visible = true
            okIc.inst.Size = UDim2.fromOffset(6, 6)
            play(okIc.inst, {Size = UDim2.fromOffset(28, 28)}, 0.4, BACK)
            pulseSt.Transparency = 0.3
            play(pulseR, {Size = UDim2.fromScale(1.9, 1.9)}, 0.7)
            play(pulseSt, {Transparency = 1}, 0.7)
            play(dfill, {Size = UDim2.fromScale(1, 1)}, 1.2, Enum.EasingStyle.Quad)
            task.wait(1.5)
            finish(true)
        end)
    end
    local function lockdown()
        state = "locked"
        task.spawn(function()
            for s = lockSec, 1, -1 do
                if state ~= "locked" or not gui.Parent then return end
                setStatus("Too many attempts. Try again in " .. s .. "s", "err")
                task.wait(1)
            end
            if state ~= "locked" then return end
            tries = 0
            paintDots()
            state = "idle"
            setStatus("")
        end)
    end
    local function fail(msg, auto)
        tries = tries + 1
        paintDots()
        play(inSt, {Color = accent}, 0.15)
        box.TextColor3 = ERR
        shake()
        if auto then pcall(function() delfile(saveFile) end) end
        if tries >= maxTries then
            lockdown()
        else
            state = "idle"
            local left = maxTries - tries
            setStatus(msg or (auto and "Saved key is no longer valid." or ("Invalid key. " .. left .. (left == 1 and " attempt" or " attempts") .. " left.")), "err")
        end
    end
    local function verify(key, auto)
        if state ~= "idle" then return end
        key = trim(key)
        if key == "" then
            setStatus("Please enter your key.", "err")
            shake()
            return
        end
        state = "busy"
        setStatus("")
        setBusy(true)
        task.spawn(function()
            local t0 = os.clock()
            local ok, info = checkKey(key)
            local rest = 0.7 - (os.clock() - t0) -- tampilkan "Verifying" minimal sebentar supaya animasinya kelihatan
            if rest > 0 then task.wait(rest) end
            if state ~= "busy" then return end
            state = "checked"
            setBusy(false)
            if ok then success(key, info) else fail(info, auto) end
        end)
    end

    verB.MouseButton1Click:Connect(function() verify(box.Text) end)
    box.FocusLost:Connect(function(enter)
        if state == "idle" then play(inSt, {Color = LINE}, 0.15) end
        if enter then verify(box.Text) end
    end)
    box.Focused:Connect(function() if state == "idle" then play(inSt, {Color = accL}, 0.15) end end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        if state == "idle" then
            play(inSt, {Color = box:IsFocused() and accL or LINE}, 0.15)
            box.TextColor3 = WHITE
        end
    end)
    pasteB.MouseButton1Click:Connect(function()
        local ok, v = pcall(function() return getclipboard and getclipboard() or nil end)
        if ok and type(v) == "string" and trim(v) ~= "" then
            box.Text = trim(v)
        else
            setStatus("Clipboard not available. Press Ctrl+V in the box.", "info")
        end
    end)
    getB.MouseButton1Click:Connect(function()
        safe(cfg.OnGetKey)
        if cfg.GetKeyLink then
            copy(tostring(cfg.GetKeyLink))
            setStatus("Link copied. Open it in your browser.", "ok")
        else
            setStatus("No key link has been set.", "info")
        end
    end)
    supB.MouseButton1Click:Connect(function()
        if cfg.Discord then
            copy(tostring(cfg.Discord))
            setStatus("Support link copied.", "ok")
        else
            setStatus("No support link has been set.", "info")
        end
    end)

    -- animasi buka + kilau tombol + key tersimpan
    play(artG, {GroupTransparency = 0}, 0.5)
    play(idle, {GroupTransparency = 0}, 0.35)
    play(pop, {Scale = 1}, 0.45, BACK)
    play(holder, {Position = UDim2.fromScale(0.5, 0.5)}, 0.45)
    task.spawn(function()
        while gui.Parent and result == nil do
            if state == "idle" then
                shine.Position = UDim2.new(0, -60, 0.5, 0)
                play(shine, {Position = UDim2.new(1, 60, 0.5, 0)}, 0.7, Enum.EasingStyle.Sine)
            end
            task.wait(3.2)
        end
    end)
    if canSave then
        local okf, saved = pcall(function() if isfile(saveFile) then return readfile(saveFile) end end)
        if okf and type(saved) == "string" and trim(saved) ~= "" then
            task.delay(0.55, function()
                if state == "idle" and gui.Parent then
                    box.Text = trim(saved)
                    verify(saved, true)
                end
            end)
        end
    end

    if cfg.Async == true then return end
    while result == nil do task.wait(0.1) end
    return result
end

function SPHINX:CreateWindow(C)
    C = C or {}
    skins, themeFns = {}, {}
    LOGONAME = string.upper(tostring(C.Title or C.Name or "SPHINX"))
    LOGOCHAR = LOGONAME:sub(1, 1)
    SX.Name = string.upper(tostring(C.Brand or "SPHINX"))
    SX.Tag = (C.Tagline == false) and "" or string.upper(tostring(C.Tagline or "Born To Lead"))
    LOGO = ""
    if type(C.Icons) == "table" then for k, v in pairs(C.Icons) do SPHINX.Icons[k] = tostring(v) end end
    if C.Logo then
        LOGO = tostring(C.Logo)
        if LOGO:match("^%d+$") then LOGO = "rbxassetid://" .. LOGO end
    elseif C.LogoUrl then
        local u = tostring(C.LogoUrl)
        LOGO = fetchImage(u, "logo_" .. #u .. "_" .. (u:sub(-14):gsub("%W", "")) .. ".png")
    end
    BANNER, BANNER2 = "", ""
    SXBANNER = false
    if LOGO == "" and C.Banner ~= false then
        if C.Banner then
            BANNER = tostring(C.Banner)
            if BANNER:match("^%d+$") then BANNER = "rbxassetid://" .. BANNER end
        else
            if not C.CodeBanner then BANNER, BANNER2 = loadBanner() end -- banner gambar base64 (default)
            if BANNER == "" then SXBANNER = true end                    -- gagal dimuat / executor tanpa file API -> banner buatan kode
        end
    end

    local pl = Players.LocalPlayer
    local pg = pl:WaitForChild("PlayerGui")
    local host = pg
    pcall(function() if gethui then host = gethui() end end)
    for _, h in ipairs({host, pg}) do
        local old = h:FindFirstChild("SPHINX_HUB")
        if old then old:Destroy() end
    end
    pcall(function()
        local ob = Lighting:FindFirstChild("SPHINX_Blur")
        if ob then ob:Destroy() end
    end)
    local gui = new("ScreenGui", {Name = "SPHINX_HUB", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 100})
    gui.Parent = host

    local conns = {}
    local function bind(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end
    local blurFx = nil
    gui.Destroying:Connect(function()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        if blurFx then pcall(function() blurFx:Destroy() end) end
    end)

    -- CONFIG: nilai komponen ber-Flag disimpan otomatis per game. Nama file = NAMA GAME: SPHINX_HUB/configs/<Nama Game>.lua (isi tetap JSON)
    local placeId, gameId = game.PlaceId, game.GameId
    local function cleanName(s) -- aman untuk nama file: buang emoji + karakter terlarang, rapikan spasi, maksimal 40 karakter
        s = tostring(s or "")
        s = s:gsub("[\240-\247][\128-\191]*", "")
        s = s:gsub('[%c\\/:*?"<>|]', "")
        s = s:gsub("%s+", " ")
        s = s:gsub("^[%s%.]+", "")
        local okc, cut = pcall(utf8.offset, s, 41)
        if okc and cut then s = s:sub(1, cut - 1) end
        return (s:gsub("[%s%.]+$", ""))
    end
    local function resolveGameName()
        local name, done = nil, false
        task.spawn(function()
            local ok, inf = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(placeId) end)
            if ok and type(inf) == "table" and type(inf.Name) == "string" then name = inf.Name end
            done = true
        end)
        local t0 = os.clock()
        while not done and os.clock() - t0 < 3 do task.wait() end
        if not name or cleanName(name) == "" then
            local gn = game.Name
            if type(gn) == "string" and gn ~= "" and gn ~= "Game" and gn ~= "Place1" then name = gn end
        end
        return cleanName(name)
    end
    local curName = resolveGameName()
    if curName == "" then curName = tostring(placeId) end -- nama game tidak bisa diambil -> pakai Place ID
    local Data, Reg = {Features = {}}, {}
    local function cpath(n, ext)
        local c = cleanName(n)
        if c == "" then c = "default" end
        return CFGS .. "/" .. c .. (ext or ".lua")
    end
    local function readCfg(n)
        if not (isfile and readfile) then return nil end
        for _, ext in ipairs({".lua", ".json"}) do -- .json = config lama (sebelum pakai nama game)
            local ok, d = pcall(function() if isfile(cpath(n, ext)) then return Http:JSONDecode(readfile(cpath(n, ext))) end end)
            if ok and type(d) == "table" and type(d.Features) == "table" then return d end
        end
        return nil
    end
    local function saveCfg(n) pcall(function() writefile(cpath(n or curName), Http:JSONEncode(Data)) end) end
    Data = readCfg(curName) or readCfg("default") or Data
    local F, saveQ = Data.Features, false
    local function persist()
        if saveQ then return end
        saveQ = true
        task.delay(0.5, function() saveQ = false saveCfg() end)
    end

    NOANIM = (C.NoAnim == true) or (F.UINoAnim == true)
    ANIM_SPEED = math.clamp((tonumber(F.AnimSpeed) or 100) / 100, 0.5, 2)
    DEFAULT_STYLE = ANIM_STYLES[F.AnimStyle] or QUINT
    if F.SphinxSkin ~= true then F.SphinxSkin, F.UITheme = true, "Sphinx" persist() end -- sekali saja: pindah ke tema Sphinx
    local curTheme = (type(F.UITheme) == "string" and THEMES[F.UITheme]) and F.UITheme or ORDER[1]
    applyTheme(curTheme, true)
    local toggleKey = C.ToggleKey or Enum.KeyCode.RightControl
    if type(F.MenuKey) == "string" then toggleKey = toKey(F.MenuKey) or toggleKey end
    local binding, activeStop = false, nil

    ------------------------------------------------------------------
    -- ROOT + SKALA (anti-DPI)
    ------------------------------------------------------------------
    local REF = C.ReferenceSize or Vector2.new(1280, 650)
    local root = new("Frame", {Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, gui)
    local rootScale = new("UIScale", {}, root)
    local DEFAULT, MINS, MAXS = Vector2.new(620, 356), Vector2.new(560, 310), Vector2.new(1000, 660) -- v1.0.2: proporsi window dari video
    local winSize = Vector2.new(math.clamp(tonumber(F.UIW) or DEFAULT.X, MINS.X, MAXS.X), math.clamp(tonumber(F.UIH) or DEFAULT.Y, MINS.Y, MAXS.Y))
    local winPos, curPos, virt = nil, Vector2.new(), Vector2.new(REF.X, REF.Y)
    local layoutWin, layoutLauncher

    local function viewport()
        local s = gui.AbsoluteSize
        if s.X < 10 or s.Y < 10 then
            local cam = workspace.CurrentCamera
            s = cam and cam.ViewportSize or REF
        end
        return s
    end
    local function fitOf(vp) return math.clamp(math.min(vp.X / REF.X, vp.Y / REF.Y), 0.4, 5) end
    local function autoScale() -- HP/tablet: window ~82% tinggi layar
        if not UIS.TouchEnabled then return 1 end
        local vp = viewport()
        return math.clamp(0.82 * vp.Y / (winSize.Y * fitOf(vp)), 0.6, 1.5)
    end
    local userScale = math.clamp(C.Scale or ((tonumber(F.UIScale) or (autoScale() * 100)) / 100), 0.6, 1.5)
    local function applyScale()
        local vp = viewport()
        local s = math.clamp(fitOf(vp) * userScale, 0.3, 6)
        rootScale.Scale = s
        virt = Vector2.new(vp.X / s, vp.Y / s)
        root.Size = UDim2.fromOffset(virt.X, virt.Y)
        if layoutWin then layoutWin() end
        if layoutLauncher then layoutLauncher() end
    end

    -- ripple klik halus (posisi dari kursor / sentuhan terakhir)
    local function ripple(f, size)
        if NOANIM then return end
        local loc = UIS:GetMouseLocation()
        local s = math.max(rootScale.Scale, 0.01)
        local ap, asz = f.AbsolutePosition, f.AbsoluteSize
        local x = math.clamp((loc.X - ap.X) / s, 0, asz.X / s)
        local y = math.clamp((loc.Y - ap.Y) / s, 0, asz.Y / s)
        local r = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0}, f)
        corner(r, "full")
        play(r, {Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1}, 0.45, Enum.EasingStyle.Quad)
        task.delay(aT(0.5), function() r:Destroy() end)
    end

    ------------------------------------------------------------------
    -- BLUR (BlurEffect di Lighting, hanya aktif saat window terbuka)
    ------------------------------------------------------------------
    local isOpen = false
    local blurOn = F.UIBlur == true
    local blurSize = math.clamp(tonumber(F.UIBlurSize) or 18, 0, 56)
    local function ensureBlur()
        if blurFx and blurFx.Parent then return blurFx end
        blurFx = Instance.new("BlurEffect")
        blurFx.Name = "SPHINX_Blur"
        blurFx.Size = 0
        blurFx.Enabled = false
        blurFx.Parent = Lighting
        return blurFx
    end
    local function blurUpdate()
        if blurOn and isOpen then
            local b = ensureBlur()
            b.Enabled = true
            play(b, {Size = blurSize}, 0.3)
        elseif blurFx and blurFx.Parent then
            local b = blurFx
            play(b, {Size = 0}, 0.25)
            task.delay(NOANIM and 0 or aT(0.28), function()
                if not (blurOn and isOpen) and b.Parent then b.Enabled = false end
            end)
        end
    end

    ------------------------------------------------------------------
    -- TOAST (kanan atas, maksimal 5, klik untuk menutup) + riwayat untuk lonceng
    ------------------------------------------------------------------
    local toastHolder = new("Frame", {Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.new(0, 360, 1, -20), BackgroundTransparency = 1, ZIndex = 200}, root)
    local toastLay = new("UIListLayout", {Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top}, toastHolder)
    local Toast = {side = 1} -- side: 1 = toast masuk dari kanan, -1 = dari kiri
    function Toast.setPos(name) -- "Bottom right" / "Bottom left" / "Top right" / "Top left"
        name = tostring(name or "")
        local left, top = name:find("left", 1, true) ~= nil, name:find("Top", 1, true) ~= nil
        Toast.side = left and -1 or 1
        toastHolder.AnchorPoint = Vector2.new(left and 0 or 1, top and 0 or 1)
        toastHolder.Position = UDim2.new(left and 0 or 1, left and 20 or -20, top and 0 or 1, top and 12 or -20)
        toastLay.VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
    end
    local toasts, toastN = {}, 0
    local notifs, unread, notifHook = {}, 0, nil
    -- notify(judul, isi, warna, durasi, ikon, aksi). aksi = {{Text = "Coba lagi", Callback = fn, Primary = true, Keep = false}, ...}
    -- Toast beraksi: tombol di bawah isi, durasi bawaan 7 dtk. Tumpukan masuk/keluar dengan tinggi yang menutup mulus.
    local function notify(title, msg, color, dur, img, acts)
        color = color or T.accent
        if type(acts) ~= "table" or #acts == 0 then acts = nil end
        dur = dur or (acts and 7 or 3)
        dur = dur * ((tonumber(F.NotifDurPct) or 100) / 100)
        toastN = toastN + 1
        notifs[#notifs + 1] = {t = tostring(title or ""), m = tostring(msg or ""), c = color, at = os.time()}
        if #notifs > 30 then table.remove(notifs, 1) end
        unread = unread + 1
        if notifHook then notifHook() end
        if F.NotifToasts == false then return end -- toast dimatikan: tetap masuk riwayat lonceng
        local GAP = 8 -- jarak antar toast ada DI DALAM wrap (di atas kartu), jadi tumpukan bisa menutup tanpa loncat
        local H = acts and 134 or 100
        local wrap = new("Frame", {Size = UDim2.new(1, 0, 0, NOANIM and (H + GAP) or 0), BackgroundTransparency = 1, LayoutOrder = toastN}, toastHolder)
        local m = new("Frame", {Position = UDim2.fromOffset(400 * Toast.side, GAP), Size = UDim2.new(1, 0, 1, -GAP), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.1, BorderSizePixel = 0, ClipsDescendants = true}, wrap)
        corner(m, 14)
        stroke(m, WHITE, 1, 0.78) -- tepi tipis netral (tanpa garis warna di samping)
        local ic = new("Frame", {Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = color, BackgroundTransparency = 0.8, BorderSizePixel = 0}, m)
        corner(ic, 8)
        local glyph = img or ((color == T.bad) and "close") or ((color == T.warn) and "info") or "check"
        mkIcon(ic, glyph, img and 14 or 12, color, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
        text(m, {Text = LOGONAME, Position = UDim2.fromOffset(52, 12), Size = UDim2.new(1, -90, 0, 28), W = 4, TextSize = 13, TextColor3 = T.text}) -- v1.0.2: nama app di samping ikon (video)
        text(m, {Text = tostring(title or ""), Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 16), W = 4, TextSize = 12, TextColor3 = T.text})
        text(m, {Text = tostring(msg or ""), Position = UDim2.fromOffset(14, 64), Size = UDim2.new(1, -28, 0, 24), TextSize = 11, W = 3, TextColor3 = T.mid, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})
        mkIcon(m, "close", 14, T.mid, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 18)})
        local gone, entry = false, {}
        local function leave()
            if gone then return end
            gone = true
            for i, e in ipairs(toasts) do if e == entry then table.remove(toasts, i) break end end
            play(m, {Position = UDim2.fromOffset(400 * Toast.side, GAP)}, 0.45, QUINT, Enum.EasingDirection.In)
            if NOANIM then wrap:Destroy() return end
            task.delay(aT(0.3), function() play(wrap, {Size = UDim2.new(1, 0, 0, 0)}, 0.28) end) -- tinggi menutup, toast lain bergeser mulus
            task.delay(aT(0.62), function() wrap:Destroy() end)
        end
        entry.leave = leave
        toasts[#toasts + 1] = entry
        if #toasts > 5 then task.spawn(toasts[1].leave) end
        new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5}, m).MouseButton1Click:Connect(leave)
        if acts then
            local lum = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
            local onCol = (lum > 0.62) and Color3.fromRGB(14, 14, 20) or WHITE
            local row = new("Frame", {Position = UDim2.fromOffset(14, 94), Size = UDim2.new(1, -28, 0, 22), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8}, m)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, row)
            for i, a in ipairs(acts) do
                if type(a) ~= "table" then a = {Text = tostring(a)} end
                local label = tostring(a.Text or a.Name or a.Title or "OK")
                local prim = (a.Primary == true) or (a.Primary == nil and i == 1)
                local b = new("TextButton", {LayoutOrder = i, Size = UDim2.fromOffset(math.floor(textW(label, 10)) + 22, 22), BackgroundColor3 = color, BackgroundTransparency = prim and 0 or 1,
                    AutoButtonColor = false, Text = label, FontFace = FONT[3], TextSize = 10, TextColor3 = prim and onCol or T.text, BorderSizePixel = 0, ZIndex = 8}, row)
                corner(b, 7)
                stroke(b, color, 1, prim and 1 or 0.55)
                b.MouseEnter:Connect(function() play(b, {BackgroundTransparency = prim and 0.15 or 0.82}, 0.12) end)
                b.MouseLeave:Connect(function() play(b, {BackgroundTransparency = prim and 0 or 1}, 0.12) end)
                b.MouseButton1Click:Connect(function()
                    safe(a.Callback or a.Func)
                    if a.Keep ~= true then leave() end
                end)
            end
        end
        play(wrap, {Size = UDim2.new(1, 0, 0, H + GAP)}, 0.3)
        play(m, {Position = UDim2.fromOffset(0, GAP)}, 0.42)
        task.delay(dur, leave)
    end

    ------------------------------------------------------------------
    -- SHELL + WINDOW
    ------------------------------------------------------------------
    local Window = {Tabs = {}, Flags = Reg, Gui = gui, PlaceId = placeId, GameId = gameId}
    local shell = new("Frame", {Name = "Shell", BackgroundTransparency = 1, Visible = false}, root)
    local wsh = shadow(shell)
    local win = new("Frame", {Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, shell)
    corner(win, 16)
    stroke(win, T.outline, 1, 0.78) -- tepi tipis netral (di video tidak ada bingkai berwarna)
    local winG = new("UIGradient", {Rotation = 135}, win)
    local function paintWin()
        winG.Color = ColorSequence.new(T.bg) -- latar polos gelap
    end
    paintWin()
    themeFns[#themeFns + 1] = paintWin
    -- ILUSTRASI LATAR: maskot SPHINX (base64, latar putih sudah dihapus) di pojok kanan bawah window. Tanpa pengaturan: selalu tampil, transparansi tetap.
    -- Dibuat PERTAMA supaya selalu di belakang sidebar & konten. Ganti ART_T (0 = penuh, 1 = hilang) kalau mau lebih jelas / lebih samar.
    do
        local ART_T = 0.9
        local img = new("ImageLabel", {Name = "Mascot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 86, 0.58, 0), Size = UDim2.fromScale(0.5, 0.94), BackgroundTransparency = 1, BorderSizePixel = 0, -- v1.0.2: watermark di tengah area konten (video)
            ImageTransparency = ART_T, ScaleType = Enum.ScaleType.Fit, Visible = false}, win)
        new("UIAspectRatioConstraint", {AspectRatio = tonumber(SPHINX.ArtRatio) or 0.725}, img)
        task.spawn(function() -- dimuat di belakang layar; executor tanpa file API = tanpa gambar (UI tetap jalan)
            local B = tostring(SPHINX.ArtB64 or "")
            if B == "" or not (isfile and getcustomasset and writefile) then return end
            local asset = loadB64(B, "art")
            if asset == "" or not img.Parent then return end
            img.Image, img.Visible = asset, true
        end)
    end
    -- garis diagonal pojok kanan atas dimatikan (di video window polos); isi {{150, 2, 0.15, 118, 30}, {84, 1, 0.45, 84, 56}} untuk menyalakan lagi
    for _, d in ipairs({}) do
        local ln = new("Frame", {Name = "Slash", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -d[4], 0, d[5]), Size = UDim2.fromOffset(d[1], d[2]), Rotation = -48, BackgroundTransparency = d[3], BorderSizePixel = 0}, win)
        skin(ln, "BackgroundColor3", "accent")
        new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, ln)
    end
    local winScale = new("UIScale", {Scale = 1}, win)
    local ctxWin = newCtx(win, 16)

    layoutWin = function(anim)
        local sz = Vector2.new(math.min(winSize.X, virt.X - 20), math.min(winSize.Y, virt.Y - 20))
        local x, y
        if winPos then x, y = winPos.X, winPos.Y else x, y = (virt.X - sz.X) / 2, (virt.Y - sz.Y) / 2 + 12 end
        x = math.clamp(x, 10, math.max(10, virt.X - sz.X - 10))
        y = math.clamp(y, 10, math.max(10, virt.Y - sz.Y - 10))
        if winPos then winPos = Vector2.new(x, y) end
        curPos = Vector2.new(x, y)
        shell.Size = UDim2.fromOffset(sz.X, sz.Y)
        if anim then play(shell, {Position = UDim2.fromOffset(x, y)}, anim == true and 0.5 or anim) else shell.Position = UDim2.fromOffset(x, y) end
    end

    ------------------------------------------------------------------
    -- SIDEBAR: logo, grup navigasi (ikon + nama + panah urut), item halaman, tombol UI Settings
    ------------------------------------------------------------------
    local SIDE_W, LOGO_H, FOOT_H = 172, 48, 64 -- v1.0.2: LOGO_H = tinggi header window (logo + chip + tombol window), seperti di video
    local sbg = new("Frame", {Name = "Sidebar", Size = UDim2.new(0, SIDE_W, 1, 0), BackgroundColor3 = T.side, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, win)
    corner(sbg, 16)
    new("Frame", {Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 12, 1, 0), BackgroundColor3 = T.side, BackgroundTransparency = 1, BorderSizePixel = 0}, sbg) -- luruskan sisi kanan
    new("Frame", {Name = "Separator", Position = UDim2.fromOffset(SIDE_W - 1, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = T.outline, BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = false}, win) -- v1.0.2: video tanpa garis pemisah sidebar

local dragLogo = new("Frame", {Name = "LogoArea", Size = UDim2.new(1, 0, 0, LOGO_H), BackgroundTransparency = 1, Active = true}, win) -- v1.0.2: baris header selebar window
    local BS = 28                                    -- ukuran badge (px)
    local BX, BY = 14, math.floor((LOGO_H - BS) / 2) -- posisi badge: kiri, tengah vertikal

    -- glow aksen berlapis di belakang badge (berdenyut pelan, diam kalau "Reduce animation" aktif)
    for i, pad in ipairs((BANNER ~= "" or SXBANNER) and {} or {5, 10, 15, 20}) do
        local base = 0.74 + i * 0.05
        local gl = new("Frame", {Name = "Glow" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BX + BS / 2, BY + BS / 2),
            Size = UDim2.fromOffset(BS + pad, BS + pad), BackgroundTransparency = base, BorderSizePixel = 0, ZIndex = 1}, dragLogo)
        corner(gl, 11 + pad / 2)
        skin(gl, "BackgroundColor3", "accent")
        if not NOANIM then
            TweenService:Create(gl, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = math.min(1, base + 0.08)}):Play()
        end
    end

    local bgG, chG, bnT -- gradien badge & huruf, lapisan banner yang di-tint; dicat ulang saat tema berganti
    if SXBANNER then
        -- banner SPHINX (cadangan buatan kode): kartu gelap | logo kucing | wordmark renggang
        local card = new("Frame", {Name = "SxBanner", Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(SIDE_W - 20, LOGO_H - 14), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2}, dragLogo)
        corner(card, 9)
        local cardG = new("UIGradient", {Rotation = 15}, card)
        for _, d in ipairs({}) do
            local s = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, d[4], 1, d[5]), Size = UDim2.fromOffset(d[1], d[2]), Rotation = -50, BackgroundTransparency = d[3], BorderSizePixel = 0, ZIndex = 2}, card)
            skin(s, "BackgroundColor3", "accent")
        end
        sxN(card, 34, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), ZIndex = 3})
        local wm = text(card, {Name = "Wordmark", Position = UDim2.fromOffset(50, 18), Size = UDim2.new(1, -56, 0, 18), W = 4, TextSize = 12, TextScaled = true, RichText = true, TextTruncate = NOTRUNC, ZIndex = 3})
        new("UITextSizeConstraint", {MinTextSize = 6, MaxTextSize = 13}, wm)
        local tg = text(card, {Name = "Tagline", Position = UDim2.fromOffset(48, 26), Size = UDim2.new(1, -54, 0, 9), W = 2, TextSize = 6, TextScaled = true, TextColor3 = T.dim, Text = "", TextTruncate = NOTRUNC, ZIndex = 3})
        new("UITextSizeConstraint", {MinTextSize = 4, MaxTextSize = 7}, tg)
        local function paintSx()
            cardG.Color = ColorSequence.new(T.bg:Lerp(T.accent, 0.22), T.side)
            wm.Text = spaced(SX.Name, "", "")
        end
        paintSx()
        themeFns[#themeFns + 1] = paintSx
    elseif BANNER ~= "" then
        -- banner SPHINX: ukuran & posisi (kiri 12, atas 6, 137x47). Lapisan bawah = logo kucing + orbit (di-tint warna tema), lapisan atas = wordmark SPHINX + tagline putih
        -- v1.0.2: header video = logo kecil + nama. Banner bawaan hanya dipakai bagian logo kucing (crop kiri 150x173); nama ditulis teks di sebelahnya.
        local bp = {Position = UDim2.fromOffset(14, math.floor((LOGO_H - 30) / 2)), Size = UDim2.fromOffset(26, 30), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit}
        if BANNER2 == "" then bp.Position, bp.Size = UDim2.fromOffset(12, 7), UDim2.fromOffset(120, LOGO_H - 14) end -- banner buatan sendiri (C.Banner): tampil utuh
        bp.Name, bp.Image, bp.ZIndex = "Banner", BANNER, 2
        if BANNER2 ~= "" then bp.ImageRectOffset, bp.ImageRectSize = Vector2.new(0, 0), Vector2.new(150, 173) end
        local bi = new("ImageLabel", bp, dragLogo)
        if BANNER2 ~= "" then bnT = bi end
    elseif LOGO ~= "" then
        -- kalau C.Logo / C.LogoUrl diisi, gambarnya dipakai sebagai ikon di kiri
        new("ImageLabel", {Name = "Logo", Position = UDim2.fromOffset(BX, BY), Size = UDim2.fromOffset(BS, BS), BackgroundTransparency = 1,
            Image = LOGO, ScaleType = Enum.ScaleType.Fit, ZIndex = 2}, dragLogo)
    else
        local badge = new("Frame", {Name = "Badge", Position = UDim2.fromOffset(BX, BY), Size = UDim2.fromOffset(BS, BS), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2}, dragLogo)
        corner(badge, 11)
        bgG = new("UIGradient", {Rotation = 90}, badge)
        skin(stroke(badge, T.accentL, 1, 0.3), "Color", "accentL") -- garis tepi lavender tipis
        local gloss = new("Frame", {Name = "Gloss", Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 0.55, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, badge)
        corner(gloss, 10)
        new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.76), NumberSequenceKeypoint.new(1, 1)})}, gloss)
        local ch = text(badge, {Name = "Letter", Text = LOGOCHAR, Size = UDim2.fromScale(1, 1), TextXAlignment = XC, TextYAlignment = YC,
            FontFace = FONT_I, TextSize = 26, TextTruncate = NOTRUNC, ZIndex = 4})
        chG = new("UIGradient", {Rotation = 90}, ch)
    end

    -- nama: putih -> lavender muda, otomatis mengecil kalau namanya panjang
    local NX = ((BANNER ~= "" and BANNER2 ~= "") and (BX + 26 + 9)) or (BX + BS + 10)
    local nm = text(dragLogo, {Name = "LogoName", Text = LOGONAME, Position = UDim2.fromOffset(NX, 0), Size = UDim2.new(0, 150, 1, 0),
        W = 4, TextSize = 15, TextScaled = true, TextTruncate = NOTRUNC, ZIndex = 2})
    new("UITextSizeConstraint", {MinTextSize = 7, MaxTextSize = 15}, nm)
    local ng = new("UIGradient", {}, nm)
    nm.Visible = (BANNER == "" or BANNER2 ~= "") and not SXBANNER -- nama tampil sebagai teks di samping logo (banner buatan sendiri sudah memuat namanya)

    -- garis pemisah tipis di bawah banner (nuansa ungu)
    local ll = new("Frame", {Name = "LogoLine", Position = UDim2.fromOffset(14, LOGO_H), Size = UDim2.new(1, -28, 0, 1), BackgroundTransparency = 0.2, BorderSizePixel = 0}, win)
    new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.35), NumberSequenceKeypoint.new(0.78, 0.55), NumberSequenceKeypoint.new(1, 1)})}, ll)

    local function paintBanner()
        if bnT then bnT.ImageColor3 = bannerTint(T.accent) end
        if bgG then bgG.Color = ColorSequence.new(T.accent:Lerp(WHITE, 0.12), T.accent2) end
        if chG then chG.Color = ColorSequence.new(WHITE, T.accentL) end
        ng.Color = ColorSequence.new(WHITE, T.accentL:Lerp(WHITE, 0.5))
        ll.BackgroundColor3 = T.accent:Lerp(T.bg, 0.5)
    end
    paintBanner()
    themeFns[#themeFns + 1] = paintBanner
    
    -- v1.0.2 HEADER (sesuai video): kanan = chip nama game | ping live | executor, lalu tombol minimize / maximize / close.
    -- Tombol disambungkan ke aksi buka/tutup window di bawah (dekat dragWin(dragLogo)). Semua di dalam do-block supaya jatah 200 variabel lokal tidak habis.
    do
        local H = {}
        Window._hdr = H
        local cl = new("Frame", {Name = "HeaderRight", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 0, 0, LOGO_H), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, BorderSizePixel = 0}, dragLogo)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, cl)
        local function chip(order, iconName, txt)
            local c = new("Frame", {Name = "Chip" .. order, LayoutOrder = order, Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = T.chip, BackgroundTransparency = 0.3, BorderSizePixel = 0}, cl)
            corner(c, "full")
            new("UIPadding", {PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11)}, c)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, c)
            if iconName then
                local slot = new("Frame", {LayoutOrder = 1, Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1}, c)
                mkIcon(slot, iconName, 12, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            end
            local l = text(c, {LayoutOrder = 2, Text = tostring(txt), Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, W = 2, TextSize = 11, TextColor3 = T.text, TextTruncate = NOTRUNC})
            return c, l
        end
        local gname = tostring(curName or "")
        pcall(function()
            if utf8.len(gname) and utf8.len(gname) > 16 then gname = gname:sub(1, utf8.offset(gname, 16) - 1) .. "…" end
        end)
        chip(1, nil, gname ~= "" and gname or "Game")
        local _, pingL = chip(2, "signal", "-- ms")
        local exName = "Executor"
        pcall(function() exName = tostring((identifyexecutor or getexecutorname)()) end)
        chip(3, "zap", exName)
        task.spawn(function() -- ping live (Data Ping), diperbarui tiap 2 detik selama window ada
            local STAT = game:GetService("Stats")
            while gui.Parent do
                local ok, v = pcall(function() return STAT.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                if ok and type(v) == "number" and pingL.Parent then pingL.Text = math.floor(v + 0.5) .. " ms" end
                task.wait(2)
            end
        end)
        new("Frame", {Name = "Gap", LayoutOrder = 4, Size = UDim2.fromOffset(6, 1), BackgroundTransparency = 1}, cl)
        local function wbtn(order, iconName, sz)
            local b = new("TextButton", {Name = "Win" .. iconName, LayoutOrder = order, Size = UDim2.fromOffset(28, 28), BackgroundColor3 = T.hover, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, cl)
            corner(b, 9)
            local ic = mkIcon(b, iconName, sz, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            b.MouseEnter:Connect(function() play(b, {BackgroundTransparency = 0.5}, 0.12) ic.tint(T.text, 0.12) end)
            b.MouseLeave:Connect(function() play(b, {BackgroundTransparency = 1}, 0.12) ic.tint(T.mid, 0.12) end)
            return b
        end
        H.min, H.max, H.close = wbtn(5, "minus", 14), wbtn(6, "maximize", 15), wbtn(7, "close", 15)
    end

    local NAV_Y = LOGO_H + 6
    local nav = new("ScrollingFrame", {Name = "Nav", Active = true, Position = UDim2.fromOffset(0, NAV_Y), Size = UDim2.new(1, -1, 1, -(NAV_Y + FOOT_H)), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y}, sbg)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4)}, nav) -- jarak antar grup
    new("UIPadding", {PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4)}, nav)

    -- kartu profil (kiri bawah): avatar + nama + @username. Klik = buka / tutup UI Settings
    local setBtn = new("TextButton", {Name = "UISettings", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 11, 1, -12), Size = UDim2.new(1, -18, 0, 42), BackgroundColor3 = T.profile,
        Text = "", AutoButtonColor = false, BorderSizePixel = 0}, sbg)
    corner(setBtn, 11)
    stroke(setBtn, T.outline, 1, 0.55)
    do
        local avatar = new("ImageLabel", {Name = "Avatar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = T.chip, BorderSizePixel = 0,
            ScaleType = Enum.ScaleType.Crop}, setBtn)
        corner(avatar, "full")
        Window._prof = {avatar = avatar}
        task.spawn(function()
            local ok, img = pcall(function() return Players:GetUserThumbnailAsync(pl.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
            if ok and type(img) == "string" and img ~= "" then avatar.Image = img end
        end)
    end
    local setIc = mkIcon(setBtn, "settings", 11, T.dim, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Visible = false}) -- v1.0.2: video tanpa ikon gear (klik kartu = buka Settings tetap jalan)
    local setLb = text(setBtn, {Text = tostring((pl.DisplayName ~= "" and pl.DisplayName) or pl.Name), Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -56, 1, 0), W = 3, TextSize = 11, TextColor3 = T.text, TextTruncate = Enum.TextTruncate.AtEnd})
    Window._prof.name, Window._prof.user = setLb, text(setBtn, {Text = "@" .. pl.Name, Position = UDim2.fromOffset(46, 20), Size = UDim2.new(1, -56, 0, 14), W = 1, TextSize = 9, TextColor3 = T.dim, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false})

    ------------------------------------------------------------------
    -- MAIN: judul halaman + subjudul, tombol bintang / lonceng / pencarian, chip sub-tab, konten
    ------------------------------------------------------------------
    local main = new("Frame", {Name = "Main", Position = UDim2.fromOffset(SIDE_W, 0), Size = UDim2.new(1, -SIDE_W, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, win)
    local dragMain = new("Frame", {Name = "DragZone", Size = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, Active = true}, main) -- v1.0.2: area drag = header (dragLogo)
    local titleL = text(main, {Name = "Title", Text = "", Position = UDim2.fromOffset(14, 11), Size = UDim2.new(1, -270, 0, 18), W = 3, TextSize = 14, Visible = false})
    skin(titleL, "TextColor3", "accentL")
    local subL = text(main, {Name = "Subtitle", Text = "", Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -270, 0, 12), TextSize = 10, W = 1, TextColor3 = T.faint, Visible = false})
    local hl = new("Frame", {Name = "HeaderLine", Position = UDim2.fromOffset(14, 47), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false}, main) -- garis header dimatikan (video tidak punya)
    new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1)})}, hl)

    local SEARCH_W = 170
    local function hdrBtn(name, xOff)
        local b = new("TextButton", {Name = name, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xOff, 0, 13), Size = UDim2.fromOffset(25, 23), BackgroundColor3 = T.chip, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, main)
        corner(b, 6)
        stroke(b, T.outline, 1, 0.45)
        b.MouseEnter:Connect(function() play(b, {BackgroundColor3 = T.hover}, 0.15) end)
        b.MouseLeave:Connect(function() play(b, {BackgroundColor3 = T.chip}, 0.15) end)
        return b
    end
    local starB = hdrBtn("Favorite", -(14 + SEARCH_W + 6 + 25 + 6))
    local starIc = mkIcon(starB, "star", 13, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
    local bellB = hdrBtn("Notifications", -(14 + SEARCH_W + 6))
    local bellIc = mkIcon(bellB, "bell", 12, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
    local badge = new("Frame", {Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -1, 0, 2), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = T.bad, BorderSizePixel = 0, ZIndex = 5, Visible = false}, bellB)
    corner(badge, "full")
    local badgeL = text(badge, {Size = UDim2.fromScale(1, 1), TextXAlignment = XC, W = 3, TextSize = 8, TextTruncate = NOTRUNC, ZIndex = 6, Text = "0"})
    starB.Visible, bellB.Visible = false, false -- header video hanya berisi kotak pencarian; ganti ke true kalau mau bintang / lonceng muncul lagi

    local sBox = new("Frame", {Name = "Search", Position = UDim2.fromOffset(42, LOGO_H + 10), Size = UDim2.new(1, -52, 0, 36), BackgroundColor3 = T.field, BorderSizePixel = 0}, main)
    corner(sBox, 12)
    local sStroke = stroke(sBox, T.outline, 1, 0.45)
    mkIcon(sBox, "search", 13, T.mid, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0)})
    local sInput = new("TextBox", {Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(36, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", PlaceholderText = "Search...",
        PlaceholderColor3 = T.faint, TextColor3 = T.text, FontFace = FONT[2], TextSize = 12, TextXAlignment = XL, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd}, sBox)
    sInput.Focused:Connect(function() play(sStroke, {Color = T.accent, Transparency = 0.3}, 0.2) end)
    sInput.FocusLost:Connect(function() play(sStroke, {Color = T.outline, Transparency = 0.45}, 0.2) end)

    -- v1.0.2: tombol "‹" di kiri kotak pencarian (video) = sembunyikan / tampilkan sidebar
    do
        local cb = new("TextButton", {Name = "CollapseSide", Position = UDim2.fromOffset(8, LOGO_H + 10), Size = UDim2.fromOffset(28, 36), BackgroundColor3 = T.field, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, main)
        corner(cb, 12)
        stroke(cb, T.outline, 1, 0.45)
        local ci = mkIcon(cb, "chevronleft", 14, T.text, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
        local sideOn = true
        cb.MouseEnter:Connect(function() play(cb, {BackgroundColor3 = T.hover}, 0.15) end)
        cb.MouseLeave:Connect(function() play(cb, {BackgroundColor3 = T.field}, 0.15) end)
        cb.MouseButton1Click:Connect(function()
            sideOn = not sideOn
            play(sbg, {Position = UDim2.fromOffset(sideOn and 0 or -SIDE_W, 0)}, 0.32)
            play(main, {Position = UDim2.fromOffset(sideOn and SIDE_W or 0, 0), Size = UDim2.new(1, sideOn and -SIDE_W or 0, 1, 0)}, 0.32)
            play(ci.inst, {Rotation = sideOn and 0 or 180}, 0.25)
        end)
    end

    -- resize handle: tiga garis diagonal samar
    local rh = new("TextButton", {Name = "ResizeHandle", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -3, 1, -3), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 100}, win)
    local rLines = {}
    for _, cfg in ipairs({{6, -2, -2}, {10, -2, -6}, {14, -2, -10}}) do
        local ln = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, cfg[2], 1, cfg[3]), Size = UDim2.fromOffset(cfg[1], 1), Rotation = -45, BackgroundColor3 = T.faint, BorderSizePixel = 0, ZIndex = 101}, rh)
        corner(ln, "full")
        rLines[#rLines + 1] = ln
    end
    rh.MouseEnter:Connect(function() for _, l in ipairs(rLines) do play(l, {BackgroundColor3 = T.accent}, 0.2) end end)
    rh.MouseLeave:Connect(function() for _, l in ipairs(rLines) do play(l, {BackgroundColor3 = T.faint}, 0.2) end end)

    ------------------------------------------------------------------
    -- PILL DI ATAS (launcher): logo + nama + FPS live. Tap = buka/tutup window, tarik = pindah posisi.
    ------------------------------------------------------------------
    local launchPos = nil -- (x tengah, y atas) dalam koordinat virtual
    local launcher
    local setPillScale = function() end -- diisi oleh pill SPHINX: ubah ukuran pill atas (persen)
    do
        local pB, pT, pS = "", "", ""
        local SXPILL = false
        if C.Pill ~= false and not C.OldPill then
            if C.CodePill ~= true then pB, pT, pS = loadPill() end -- default: pill gambar base64 SPHINX (CreateWindow({CodePill = true}) = pill buatan kode)
            SXPILL = (pB == "")                                   -- kalau gambar gagal dimuat (executor tanpa file API) -> pill buatan kode
        end
        if SXPILL then
            -- PILL SPHINX (desain dari video): kapsul abu gelap (atas abu terang -> bawah hampir hitam) | sheen putih tipis di tepi atas |
            -- badge bulat berisi logo N | nama bergradien putih -> aksen | bar equalizer warna aksen (tinggi ikut FPS, kadang jadi titik) | angka FPS live
            local PW, PH = 232, 46 -- ukuran DASAR pill; ukuran tampil = dasar x PS (diatur di Settings > Appearance > Pill size, atau CreateWindow({PillScale = 120}))
            local PS = math.clamp((tonumber(F.UIPillScale) or tonumber(C.PillScale) or 100) / 100, 0.5, 2)
            launcher = new("Frame", {Name = "Launcher", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(math.floor(PW * PS + 0.5), math.floor(PH * PS + 0.5)), BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0, Active = true, ZIndex = 90}, root)
            corner(launcher, "full")
            local bodyG = new("UIGradient", {Rotation = 90}, launcher)
            -- tepi tipis: paling terang di atas, memudar ke tengah, garis samar lagi di bawah
            local edge = stroke(launcher, WHITE, 1, 0)
            new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(0.75, 0.96), NumberSequenceKeypoint.new(1, 0.86)})}, edge)
            -- sheen: gradien putih tipis di bagian atas kapsul (memudar sebelum tengah)
            local sheen = new("Frame", {Name = "Sheen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 90}, launcher)
            corner(sheen, "full")
            new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.22, 0.95), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1)})}, sheen)
            -- shimmer: kilau putih menyapu kapsul
            local shim = new("Frame", {Name = "Shimmer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 95}, launcher)
            corner(shim, "full")
            local shimG = shimmerGrad(shim)
            bind(RunService.Heartbeat, function()
                if NOANIM or not launcher.Visible then shimG.Offset = Vector2.new(-1, 0) return end
                shimG.Offset = Vector2.new(((os.clock() % SHIMMER_TIME) / SHIMMER_TIME) * 2 - 1, 0)
            end)

            -- isi pill digambar di wadah berukuran dasar lalu diskalakan (UIScale di wadah, BUKAN di launcher, supaya Position & drag launcher tidak ikut terskala)
            local pbody = new("Frame", {Name = "Body", Size = UDim2.fromOffset(PW, PH), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 91}, launcher)
            local pscale = new("UIScale", {Scale = PS}, pbody)
            setPillScale = function(v)
                PS = math.clamp(tonumber(v) or 1, 0.5, 2)
                pscale.Scale = PS
                launcher.Size = UDim2.fromOffset(math.floor(PW * PS + 0.5), math.floor(PH * PS + 0.5))
            end
            local BD = 30 -- badge bulat, jarak sama ke kiri / atas / bawah (8px)
            local badge = new("Frame", {Name = "Badge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(BD, BD), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 91}, pbody)
            corner(badge, "full")
            local badgeG = new("UIGradient", {Rotation = 55}, badge)
            local badgeSt = stroke(badge, T.accent, 1, 0.65)
            sxMark(badge, 16, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 92}, 0.5)

            local wm = text(pbody, {Name = "Wordmark", Text = SX.Name, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 50, 0.5, 0), Size = UDim2.fromOffset(104, 18), W = 4, TextSize = 14, TextColor3 = WHITE, TextTruncate = NOTRUNC, ZIndex = 92})
            local wmG = new("UIGradient", {Rotation = 90}, wm)

            local BW, BGAP, BX0, BMIN = 4, 3, 167, 4
            local BMAX = math.floor(PH * 0.42 + 0.5)
            local sig, barG = {}, {}
            for i = 1, 4 do
                sig[i] = new("Frame", {Name = "Bar" .. i, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, BX0 + (i - 1) * (BW + BGAP), 0.5, 0), Size = UDim2.fromOffset(BW, BMIN + 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 92}, pbody)
                corner(sig[i], "full")
                barG[i] = new("UIGradient", {Rotation = 90}, sig[i])
            end
            local fpsL = text(pbody, {Name = "FPS", Text = "--", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 199, 0.5, 0), Size = UDim2.fromOffset(30, 18), W = 4, TextSize = 14, TextXAlignment = XL, TextYAlignment = YC, TextColor3 = WHITE, TextTruncate = NOTRUNC, ZIndex = 92})

            local function pulse(fps) -- bar naik-turun acak, makin tinggi FPS makin tinggi bar
                local q = math.clamp(fps / 60, 0.2, 1)
                for _, b in ipairs(sig) do
                    local h = BMIN + (BMAX - BMIN) * q * (math.random() ^ 0.7)
                    if math.random() < 0.18 then h = BMIN end -- kadang mengecil jadi titik
                    play(b, {Size = UDim2.fromOffset(BW, math.floor(h + 0.5))}, 0.22)
                end
            end
            local function paintSxPill()
                bodyG.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, T.el:Lerp(T.accent, 0.05):Lerp(WHITE, 0.03)),
                    ColorSequenceKeypoint.new(0.55, T.el:Lerp(T.accent, 0.04)),
                    ColorSequenceKeypoint.new(1, T.bg:Lerp(T.accent2, 0.18))}) -- bawah: semburat warna aksen tema
                badgeG.Color = ColorSequence.new(T.accent2:Lerp(T.bg, 0.2), T.accent2:Lerp(T.bg, 0.62))
                badgeSt.Color = T.accent
                wm.Text = SX.Name
                wmG.Color = ColorSequence.new(WHITE, T.accentL:Lerp(WHITE, 0.35))
                fpsL.TextColor3 = T.accentL:Lerp(WHITE, 0.6)
                for _, g in ipairs(barG) do g.Color = ColorSequence.new(T.accentH, T.accent) end
            end
            paintSxPill()
            themeFns[#themeFns + 1] = paintSxPill
            launcher.MouseEnter:Connect(function() play(edge, {Thickness = 1.6}, 0.2) end)
            launcher.MouseLeave:Connect(function() play(edge, {Thickness = 1}, 0.2) end)
            local frames, acc, eqT, curFps = 0, 0, 0, 0
            bind(RunService.Heartbeat, function(dt)
                frames = frames + 1
                acc = acc + dt
                eqT = eqT + dt
                if acc >= 0.5 then
                    curFps = math.floor(frames / acc + 0.5)
                    frames, acc = 0, 0
                    fpsL.Text = tostring(curFps)
                end
                if eqT >= 0.25 then
                    eqT = 0
                    if launcher.Visible then pulse(curFps) end
                end
            end)
        elseif pB ~= "" then
            -- PILL SPHINX (gambar base64, 3 lapis): body gelap + telinga kucing (ikut tema) + tint aksen (logo kucing, orbit, garis gelombang) + tulisan SPHINX putih.
            -- Gambar = seukuran pill. Bar "II" & angka FPS digambar LIVE di atasnya (posisi = fraksi ukuran pill, diukur dari gambar referensi).
            local PS = math.clamp((tonumber(F.UIPillScale) or tonumber(C.PillScale) or 100) / 100, 0.5, 2) -- skala pill (Settings > Appearance > Pill size)
            local PH = math.floor(PILL_H * PS + 0.5)
            local PW = math.floor(PH * PILL_ASPECT + 0.5)
            launcher = new("Frame", {Name = "Launcher", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(PW, PH),
                BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 90}, root)
            local function lay(name, img, z)
                return new("ImageLabel", {Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(PILL_IMG_FX, PILL_IMG_FY),
                    BackgroundTransparency = 1, BorderSizePixel = 0, Image = img, ScaleType = Enum.ScaleType.Stretch, ZIndex = z}, launcher)
            end
            local lBody, lTint = lay("PillBody", pB, 90), lay("PillTint", pT, 91)
            lay("PillShine", pS, 92)
            local shimG = shimmerGrad(new("ImageLabel", {Name = "PillShimmer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(PILL_IMG_FX, PILL_IMG_FY),
                BackgroundTransparency = 1, BorderSizePixel = 0, Image = pB, ImageColor3 = WHITE, ScaleType = Enum.ScaleType.Stretch, ZIndex = 94}, launcher))
            bind(RunService.Heartbeat, function()
                if NOANIM or not launcher.Visible then shimG.Offset = Vector2.new(-1, 0) return end
                shimG.Offset = Vector2.new(((os.clock() % SHIMMER_TIME) / SHIMMER_TIME) * 2 - 1, 0)
            end)

            -- bar "II": 2 bar putih (turun jadi 1 bar kalau FPS rendah). {x, y, lebar, tinggi} dalam fraksi pill
            local sig = {}
            for i, g in ipairs({{0.6949, 0.4384, 0.0185, 0.1962}, {0.7259, 0.4384, 0.0185, 0.1962}}) do
                sig[i] = new("Frame", {Name = "Sig" .. i, Position = UDim2.fromScale(g[1], g[2]), Size = UDim2.fromScale(g[3], g[4]),
                    BackgroundColor3 = PILL_OFF, BorderSizePixel = 0, ZIndex = 93}, launcher)
                corner(sig[i], "full")
            end
            local fpsL = text(launcher, {Name = "FPS", Text = "--", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8428, 0.5397),
                Size = UDim2.fromScale(0.2, 0.3), W = 2, TextSize = math.max(7, math.floor(PH * 0.225 + 0.5)), TextXAlignment = XC, TextYAlignment = YC, TextTruncate = NOTRUNC, ZIndex = 93})
            setPillScale = function(v) -- ubah ukuran pill tanpa membuat ulang
                PS = math.clamp(tonumber(v) or 1, 0.5, 2) -- v = rasio (1 = 100%), sama seperti pill buatan kode
                PH = math.floor(PILL_H * PS + 0.5)
                PW = math.floor(PH * PILL_ASPECT + 0.5)
                launcher.Size = UDim2.fromOffset(PW, PH)
                fpsL.TextSize = math.max(7, math.floor(PH * 0.225 + 0.5))
            end

            local curFps, hov = 0, false
            local LITE = Color3.fromRGB(246, 246, 250)
            local function tcol() return bannerTint(T.accent) end -- warna lapisan tint = aksen tema
            local function bodyCol() return Color3.fromRGB(20, 20, 22):Lerp(T.accent, 0.02) end
            local function paintSig()
                local lit = (curFps >= 45) and 2 or 1
                local col = (curFps >= 25) and LITE or ((curFps >= 15) and T.warn or T.bad)
                for i, b in ipairs(sig) do b.BackgroundColor3 = (i <= lit) and col or PILL_OFF end
                fpsL.TextColor3 = (curFps >= 15) and LITE or T.bad
            end
            local function paintPill()
                lBody.ImageColor3 = hov and bodyCol():Lerp(WHITE, 0.07) or bodyCol()
                lTint.ImageColor3 = tcol()
                paintSig()
            end
            paintPill()
            themeFns[#themeFns + 1] = paintPill
            launcher.MouseEnter:Connect(function() hov = true play(lBody, {ImageColor3 = bodyCol():Lerp(WHITE, 0.07)}, 0.2) end)
            launcher.MouseLeave:Connect(function() hov = false play(lBody, {ImageColor3 = bodyCol()}, 0.2) end)

            local frames, acc = 0, 0
            bind(RunService.Heartbeat, function(dt)
                frames = frames + 1
                acc = acc + dt
                if acc < 0.5 then return end
                curFps = math.floor(frames / acc + 0.5)
                frames, acc = 0, 0
                fpsL.Text = tostring(curFps)
                paintSig()
            end)
        else
            launcher = new("Frame", {Name = "Launcher", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, 35), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = true, ZIndex = 90}, root)
        corner(launcher, "full")
        -- latar gradien gelap dengan semburat warna tema
        local bgG = new("UIGradient", {Rotation = 90}, launcher)
        -- border gradien yang berputar pelan (cahaya jalan)
        local edge = stroke(launcher, WHITE, 1.2, 0)
        local edgeG = new("UIGradient", {Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 0.05)})}, edge)
        local function paintLauncher()
            bgG.Color = ColorSequence.new(T.bg:Lerp(T.accent, 0.22), T.side:Lerp(T.accent, 0.06))
            edgeG.Color = ColorSequence.new(T.accentL, T.accent2)
        end
        paintLauncher()
        themeFns[#themeFns + 1] = paintLauncher
        bind(RunService.Heartbeat, function()
            if NOANIM or not launcher.Visible then return end
            edgeG.Rotation = (os.clock() * 70) % 360
        end)
        launcher.MouseEnter:Connect(function() play(edge, {Thickness = 1.8}, 0.2) end)
        launcher.MouseLeave:Connect(function() play(edge, {Thickness = 1.2}, 0.2) end)

        new("UIPadding", {PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 22)}, launcher)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7)}, launcher)
        logoImg(launcher, {Name = "Mark", Size = UDim2.fromOffset(14, 14), LayoutOrder = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 91})
        local pillName = text(launcher, {Name = "Name", Text = LOGONAME, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), W = 4, TextSize = 9, TextTruncate = NOTRUNC, LayoutOrder = 2, ZIndex = 91})
        skin(pillName, "TextColor3", "accentL")
        new("Frame", {Name = "Divider", Size = UDim2.fromOffset(1, 10), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, LayoutOrder = 3, ZIndex = 91}, launcher)

        -- bar sinyal: jumlah bar menyala + warna mengikuti FPS (hijau / kuning / merah)
        local bars = new("Frame", {Name = "Bars", Size = UDim2.fromOffset(14, 12), BackgroundTransparency = 1, LayoutOrder = 4, ZIndex = 91}, launcher)
        local sig = {}
        for i, h in ipairs({4, 6, 9, 12}) do
            sig[i] = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (i - 1) * 4, 1, 0), Size = UDim2.fromOffset(2, h), BackgroundColor3 = T.off, BorderSizePixel = 0, ZIndex = 92}, bars)
            corner(sig[i], "full")
        end
        local fpsL = text(launcher, {Name = "FPS", Text = "--", Size = UDim2.fromOffset(24, 14), W = 4, TextSize = 9, TextTruncate = NOTRUNC, LayoutOrder = 5, ZIndex = 91})
        do
            local frames, acc = 0, 0
            bind(RunService.Heartbeat, function(dt)
                frames = frames + 1
                acc = acc + dt
                if acc < 0.5 then return end
                local fps = math.floor(frames / acc + 0.5)
                frames, acc = 0, 0
                fpsL.Text = tostring(fps)
                local lit, col = 1, T.bad
                if fps >= 50 then lit, col = 4, T.ok elseif fps >= 35 then lit, col = 3, T.ok elseif fps >= 20 then lit, col = 2, T.warn end
                fpsL.TextColor3 = col
                for i, b in ipairs(sig) do b.BackgroundColor3 = (i <= lit) and col or T.off end
            end)
        end
        end
    end
    layoutLauncher = function()
        if not launchPos then launchPos = Vector2.new(virt.X / 2, 8) end
        local hw = math.max(40, math.floor(launcher.Size.X.Offset / 2)) -- setengah lebar pill (pill lama auto-size -> 40)
        launchPos = Vector2.new(math.clamp(launchPos.X, hw, math.max(hw, virt.X - hw)), math.clamp(launchPos.Y, 2, math.max(2, virt.Y - 30)))
        launcher.Position = UDim2.fromOffset(launchPos.X, launchPos.Y)
    end

    ------------------------------------------------------------------
    -- BUKA / TUTUP: window "keluar" dari pill di atas dan kembali masuk ke pill saat ditutup
    ------------------------------------------------------------------
    local function pillCenter()
        local hh = math.floor(launcher.Size.Y.Offset / 2)
        if launchPos then return Vector2.new(launchPos.X, launchPos.Y + hh) end
        return Vector2.new(virt.X / 2, 8 + hh)
    end
    -- tirai warna latar di atas seluruh window: memudar saat buka / menyala saat tutup, supaya isi window muncul & hilang mulus (bukan "pop")
    local winVeil = new("Frame", {Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 400, Visible = false}, win)
    corner(winVeil, 16)
    local vTok = 0
    local pillSq = new("UIScale", {Scale = 1}, launcher) -- pill ikut "ditekan" saat window buka/tutup + sedikit terangkat saat disorot
    if not (UIS.TouchEnabled and not UIS.MouseEnabled) then
        launcher.MouseEnter:Connect(function() play(pillSq, {Scale = 1.04}, 0.22) end)
        launcher.MouseLeave:Connect(function() play(pillSq, {Scale = 1}, 0.3) end)
    end
    local function pillBump()
        if NOANIM then return end
        pillSq.Scale = 0.9
        play(pillSq, {Scale = 1}, 0.45, BACK)
    end
    local function openA()
        if isOpen then return end
        isOpen = true
        layoutWin()
        shell.Visible = true
        vTok = vTok + 1
        local my = vTok
        if NOANIM then winVeil.Visible = false return blurUpdate() end
        local pc, sz = pillCenter(), shell.Size
        shell.Position = UDim2.fromOffset(pc.X - sz.X.Offset / 2, pc.Y - sz.Y.Offset / 2)
        winScale.Scale, wsh.ImageTransparency = 0.12, 1
        winVeil.BackgroundColor3 = T.bg
        winVeil.BackgroundTransparency, winVeil.Visible = 0, true
        play(shell, {Position = UDim2.fromOffset(curPos.X, curPos.Y)}, 0.5, QUINT)
        play(winScale, {Scale = 1}, 0.55, QUINT)
        play(wsh, {ImageTransparency = 0.5}, 0.5)
        task.delay(aT(0.05), function() if vTok == my then play(winVeil, {BackgroundTransparency = 1}, 0.45, Enum.EasingStyle.Sine) end end)
        task.delay(aT(0.55), function() if vTok == my then winVeil.Visible = false end end)
        blurUpdate()
    end
    local function closeA()
        if not isOpen then return end
        isOpen = false
        if ctxWin.d then ctxWin.d.close() end
        blurUpdate()
        vTok = vTok + 1
        local my = vTok
        if NOANIM then shell.Visible = false winVeil.Visible = false return end
        local pc, sz = pillCenter(), shell.Size
        winVeil.BackgroundColor3 = T.bg
        winVeil.Visible = true
        play(winVeil, {BackgroundTransparency = 0}, 0.22, Enum.EasingStyle.Sine)
        play(shell, {Position = UDim2.fromOffset(pc.X - sz.X.Offset / 2, pc.Y - sz.Y.Offset / 2)}, 0.38, QUINT, Enum.EasingDirection.In)
        play(winScale, {Scale = 0.12}, 0.38, QUINT, Enum.EasingDirection.In)
        play(wsh, {ImageTransparency = 1}, 0.3)
        task.delay(aT(0.4), function() if not isOpen and vTok == my then shell.Visible = false winVeil.Visible = false end end)
    end
    local function toggleWin() pillBump() if isOpen then closeA() else openA() end end

    track(launcher,
        function() return launchPos end,
        function(dx, dy, st, moved)
            if moved and st then
                launchPos = Vector2.new(st.X + dx / rootScale.Scale, st.Y + dy / rootScale.Scale)
                layoutLauncher()
            end
        end,
        function(moved) if not moved then toggleWin() end end)
    local function dragWin(h)
        track(h,
            function() winPos = curPos return curPos end,
            function(dx, dy, st, moved)
                if moved and st then
                    winPos = Vector2.new(st.X + dx / rootScale.Scale, st.Y + dy / rootScale.Scale)
                    layoutWin(0.15)
                end
            end)
    end
    dragWin(dragMain)
    dragWin(dragLogo)

    do -- v1.0.2: tombol window di header (video). Minimize & close = sembunyikan window ke pill (script tetap jalan); maximize = besar / kembali.
        local H = Window._hdr
        H.close.MouseButton1Click:Connect(function() closeA() end)
        H.min.MouseButton1Click:Connect(function() closeA() end)
        local full, backSize, backPos = false, nil, nil
        H.max.MouseButton1Click:Connect(function()
            if not full then
                backSize, backPos = winSize, winPos
                local nw = math.clamp(virt.X - 60, MINS.X, MAXS.X)
                local nh = math.clamp(virt.Y - 60, MINS.Y, MAXS.Y)
                winSize = Vector2.new(nw, nh)
                winPos = Vector2.new(math.max(10, (virt.X - nw) / 2), math.max(10, (virt.Y - nh) / 2))
                full = true
            else
                winSize, winPos = backSize or winSize, backPos
                full = false
            end
            layoutWin(0.28)
        end)
    end

    local sizeUI = {} -- slider ukuran di Settings (diisi nanti) supaya ikut berubah saat window di-resize
    local function syncSizeUI()
        if sizeUI.w then sizeUI.w:Set(math.floor(winSize.X + 0.5)) end
        if sizeUI.h then sizeUI.h:Set(math.floor(winSize.Y + 0.5)) end
    end
    track(rh,
        function() winPos = curPos return winSize end,
        function(dx, dy, st)
            if not st then return end
            local s = rootScale.Scale
            local mxW = math.max(MINS.X, math.min(MAXS.X, virt.X - 10 - curPos.X))
            local mxH = math.max(MINS.Y, math.min(MAXS.Y, virt.Y - 10 - curPos.Y))
            winSize = Vector2.new(math.clamp(st.X + dx / s, MINS.X, mxW), math.clamp(st.Y + dy / s, MINS.Y, mxH))
            layoutWin()
        end,
        function(moved)
            if moved then
                F.UIW, F.UIH = math.floor(winSize.X), math.floor(winSize.Y)
                syncSizeUI()
                persist()
            end
        end)

    ------------------------------------------------------------------
    -- NAVIGASI: grup (header + item halaman) -> halaman -> sub-tab (chip) -> kolom kartu
    ------------------------------------------------------------------
    local GH, IH, IGAP, HGAP = 0, 36, 4, 0 -- v1.0.2 (video: daftar tab datar tanpa judul grup, item 36px) | tinggi header grup, tinggi item, jarak antar item, jarak header -> item
    local TOP0, TOP1 = LOGO_H + 50, LOGO_H + 82 -- v1.0.2: di bawah header + kotak pencarian | awal konten tanpa / dengan baris chip
    local groups, glist, pages = {}, {}, {}
    local cur, lastPage, searching = nil, nil, false
    local SETTINGS = "\0settings"
    local favs = type(F.UIFavs) == "table" and F.UIFavs or {}
    F.UIFavs = favs

    local function itemsH(g)
        local n = 0
        for _, p in ipairs(g.pages) do if p.item.Visible then n = n + 1 end end
        return (n > 0) and (n * IH + (n - 1) * IGAP) or 0
    end
    local function relayoutGroup(g, anim)
        local ih = itemsH(g)
        local open = g.open or searching
        g.items.Size = UDim2.new(1, 0, 0, ih)
        local h = (g.vis == false) and 0 or (GH + ((open and ih > 0) and (ih + HGAP + 2) or 0))
        g.holder.Visible = g.vis ~= false
        if anim then play(g.holder, {Size = UDim2.new(1, 0, 0, h)}, 0.25) else g.holder.Size = UDim2.new(1, 0, 0, h) end
    end

    local function createGroup(name, icon)
        if groups[name] then return groups[name] end
        local g = {name = name, pages = {}, open = true}
        groups[name] = g
        glist[#glist + 1] = g
        g.holder = new("Frame", {Name = name .. "Group", Size = UDim2.new(1, 0, 0, GH), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = #glist}, nav)
        g.head = new("TextButton", {Name = "Header", Size = UDim2.new(1, 0, 0, GH), BackgroundColor3 = T.chip, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", Visible = false}, g.holder)
        g.icon = mkIcon(g.head, icon or "dot", 12, T.nav, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Visible = false}) -- gaya baru: header grup hanya teks kapital + chevron
        g.title = text(g.head, {Text = string.upper(name), Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -34, 1, -2), W = 3, TextSize = 9, TextColor3 = T.nav})
        local sortIc = mkIcon(g.head, "chevron", 11, T.nav, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 1), Rotation = 180})
        g.items = new("Frame", {Name = "Items", Position = UDim2.fromOffset(0, GH + HGAP), Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, g.holder)
        new("UIListLayout", {Padding = UDim.new(0, IGAP), SortOrder = Enum.SortOrder.LayoutOrder}, g.items)
        new("UIPadding", {PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2)}, g.items)
        g.head.MouseEnter:Connect(function() play(g.title, {TextColor3 = T.text}, 0.15) sortIc.tint(T.text, 0.15) end)
        g.head.MouseLeave:Connect(function() play(g.title, {TextColor3 = T.nav}, 0.15) sortIc.tint(T.nav, 0.15) end)
        g.head.MouseButton1Click:Connect(function()
            g.open = not g.open
            play(sortIc.inst, {Rotation = g.open and 180 or 0}, 0.2) -- terbuka = chevron naik
            relayoutGroup(g, true)
        end)
        relayoutGroup(g)
        return g
    end

    -- area scroll 2 kolom (kartu masuk bergantian kiri / kanan, atau pilih lewat Column = 1 / 2)
    local function newScroll(parent, columns)
        local scroll = new("ScrollingFrame", {Name = "Scroll", Active = true, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false}, parent)
        skin(scroll, "ScrollBarImageColor3", "accent")
        new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 9)}, scroll)
        local holder = new("Frame", {Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, scroll)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top}, holder)
        local single = true -- v1.0.2: video = satu kolom penuh (Column = 2 otomatis jatuh ke kolom 1)
        local function col(i)
            local c = new("Frame", {Name = "Col" .. i, Size = single and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i}, holder)
            new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, c)
            return c
        end
        local cL = col(1)
        return scroll, cL, (not single) and col(2) or nil
    end

    local buildComponents, go -- didefinisikan di bawah
    local function paintChip(s, on)
        play(s.chip, {BackgroundColor3 = on and T.chipOn or T.chip}, 0.2)
        if s.chipSt then play(s.chipSt, {Transparency = on and 0.4 or 1}, 0.2) end
        play(s.chipLb, {TextColor3 = on and T.text or T.mid}, 0.2)
        if s.chipIc then s.chipIc.tint(on and T.text or T.mid) end
    end
    local function pillCols() -- pil aktif: kotak gelap tipis (gaya baru) + garis putih di kiri
        return T.navOn, T.navOn
    end
    local function paintItem(p, on, instant)
        p.on = on
        local function set(o, props, t)
            if instant then for k, v in pairs(props) do o[k] = v end else play(o, props, t or 0.22) end
        end
        if on and p.slideDelay and not instant then -- pil muncul setelah pil bayangan (trail) tiba di tab ini
            local d = p.slideDelay
            p.slideDelay = nil
            task.delay(d, function() if p.on then play(p.pill, {BackgroundTransparency = 0}, 0.12) end end)
        else
            set(p.pill, {BackgroundTransparency = on and 0 or 1})
        end
        set(p.pillSt, {Transparency = on and 0.62 or 1}) -- v1.0.2: kotak aktif punya bingkai tipis (video)
        if p.dot then set(p.dot, {BackgroundTransparency = 1}) end
        set(p.item, {BackgroundTransparency = 1})
        set(p.label, {TextColor3 = on and T.accentL or Color3.fromRGB(226, 228, 236)})
        p.label.FontFace = FONT[3]
        p.icon.tint(on and T.accentL or Color3.fromRGB(226, 228, 236), instant and 0 or 0.22)
        if p.badge then set(p.badge, {BackgroundTransparency = 1}) end
        set(p.bar, {Size = UDim2.fromOffset(3, 0)}) -- v1.0.2: tanpa garis indikator di kiri (video)
        set(p.barGlow, {Size = UDim2.fromOffset(7, 0), BackgroundTransparency = 1})
        if p.iconGlow then set(p.iconGlow, {Transparency = 1}) end
        if on and not instant and not NOANIM then -- kilau gradien saat tab dipilih
            p.pillG.Offset = Vector2.new(-0.3, 0)
            play(p.pillG, {Offset = Vector2.new(0, 0)}, 0.4)
        end
    end
    local function paintSettingsBtn(on)
        play(setBtn, {BackgroundColor3 = on and T.navOn or T.profile}, 0.2)
        play(setLb, {TextColor3 = T.text}, 0.2)
        setIc.tint(on and T.text or T.dim)
    end
    local function updateStar()
        local p = pages[cur]
        local on = p ~= nil and not p.hidden and favs[p.key] == true
        if starIc.inst:IsA("TextLabel") then starIc.inst.Text = on and "★" or "☆" elseif starIc.set then starIc.set(on and "starfill" or "star") end
        starIc.tint(on and T.accentL or T.mid)
    end

    local function createPage(gname, name, icon, subtitle, columns, hidden)
        local key = hidden and SETTINGS or (gname .. "/" .. name)
        local p = {key = key, name = name, subtitle = subtitle, subs = {}, hidden = hidden, top = TOP0, on = false}
        pages[key] = p
        if not hidden then
            local g = createGroup(gname, nil)
            p.group = g
            p.item = new("TextButton", {Name = name .. "Button", LayoutOrder = #g.pages + 1, Size = UDim2.new(1, 0, 0, IH), BackgroundColor3 = T.chip, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = ""}, g.items)
            corner(p.item, 10)
            -- pil aktif (gradien horizontal), hanya tampil saat tab dipilih
            p.pill = new("Frame", {Name = "Pill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.pill, 10)
            p.pillG = new("UIGradient", {Rotation = 0}, p.pill)
            p.pillSt = skin(stroke(p.pill, T.accent, 1.2, 1), "Color", "accent")
            p.badge = new("Frame", {Name = "IconBadge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.chip, BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.badge, 6)
            new("UIGradient", {Rotation = 45, Color = ColorSequence.new(WHITE, Color3.fromRGB(170, 170, 182))}, p.badge)
            p.icon = mkIcon(p.badge, icon or "dot", 14, T.navIc, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            if p.icon.inst:IsA("TextLabel") then -- ikon teks: outline lembut supaya terlihat bercahaya saat aktif
                p.iconGlow = skin(new("UIStroke", {Thickness = 1.5, Transparency = 1}, p.icon.inst), "Color", "accentL")
            end
            p.label = text(p.item, {Text = name, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -58, 1, 0), W = 3, TextSize = 12, TextColor3 = Color3.fromRGB(226, 228, 236)})
            -- garis glow di tepi kiri pil
            p.barGlow = new("Frame", {Name = "IndicatorGlow", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(7, 0), BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.barGlow, "full")
            p.bar = new("Frame", {Name = "Indicator", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 0), BorderSizePixel = 0}, p.item)
            corner(p.bar, "full")
            p.star = text(p.item, {Text = "★", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.5, 0), Size = UDim2.fromOffset(12, 12), TextXAlignment = XC, TextSize = 9, TextTruncate = NOTRUNC, Visible = favs[key] == true})
            skin(p.star, "TextColor3", "accentL")
            p.dot = new("Frame", {Name = "Dot", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.dot, "full")
            skin(p.dot, "BackgroundColor3", "accent")
            local function paintPill()
                local l, r = pillCols()
                p.pillG.Color = ColorSequence.new(l, r)
                local bc = Color3.new(1, 1, 1)
                p.bar.BackgroundColor3, p.barGlow.BackgroundColor3 = bc, bc
            end
            paintPill()
            themeFns[#themeFns + 1] = function() -- jalan SETELAH callback tema bawaan, jadi warna di sini yang menang
                p.item.BackgroundColor3 = T.navOn
                paintPill()
                paintItem(p, p.on, true)
            end
            g.pages[#g.pages + 1] = p
            relayoutGroup(g)
            p.item.MouseEnter:Connect(function()
                if not p.on then
                    play(p.item, {BackgroundTransparency = 0.55}, 0.15)
                    play(p.label, {TextColor3 = WHITE}, 0.15)
                    p.icon.tint(WHITE, 0.15)
                end
            end)
            p.item.MouseLeave:Connect(function()
                if not p.on then
                    play(p.item, {BackgroundTransparency = 1}, 0.15)
                    play(p.label, {TextColor3 = Color3.fromRGB(226, 228, 236)}, 0.15)
                    p.icon.tint(Color3.fromRGB(226, 228, 236), 0.15)
                end
            end)
            p.item.MouseButton1Click:Connect(function()
                if ctxWin.d then ctxWin.d.close() end
                if cur ~= key then ripple(p.item, 120) end
                go(key)
            end)
        end
        p.frame = new("Frame", {Name = name, Position = UDim2.fromOffset(0, TOP0), Size = UDim2.new(1, 0, 1, -TOP0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, main)
        p.chips = new("ScrollingFrame", {Name = name .. "Chips", Active = true, Position = UDim2.fromOffset(8, TOP0 + 5), Size = UDim2.new(1, -17, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Visible = false}, main)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, p.chips)
        new("UIPadding", {PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 1)}, p.chips)
        p.dScroll, p.dL, p.dR = newScroll(p.frame, columns)
        p.K = buildComponents(p.dScroll, p.dL, ctxWin, {p.dL, p.dR})
        p.K.Page = p

        function p.setSub(i, instant)
            local s = p.subs[i]
            if not s or p.curSub == i then return end
            local old = p.subs[p.curSub]
            if old then old.scroll.Visible = false paintChip(old, false) end
            p.curSub = i
            paintChip(s, true)
            s.scroll.Visible = true
            if not instant and not NOANIM then
                s.scroll.Position = UDim2.fromOffset(10, 0)
                play(s.scroll, {Position = UDim2.fromOffset(0, 0)}, 0.3)
            end
        end
        function p.addSub(c)
            if type(c) ~= "table" then c = {Title = tostring(c)} end
            local s = {name = tostring(c.Title or c.Name or ("Tab " .. (#p.subs + 1)))}
            local i = #p.subs + 1
            p.subs[i] = s
            if i == 1 then -- sub-tab pertama: tampilkan baris chip, konten bawaan halaman disembunyikan
                p.top = TOP1
                p.frame.Position, p.frame.Size = UDim2.fromOffset(0, TOP1), UDim2.new(1, 0, 1, -TOP1)
                p.dScroll.Visible = false
                p.chips.Visible = (cur == key)
            end
            s.chip = new("TextButton", {Name = s.name, LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), BackgroundColor3 = T.chip, BorderSizePixel = 0, AutoButtonColor = false, Text = ""}, p.chips)
            corner(s.chip, 10)
            s.chipSt = skin(stroke(s.chip, T.accent, 1, 1), "Color", "accent")
            new("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 11)}, s.chip)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5)}, s.chip)
            if c.Icon then s.chipIc = mkIcon(s.chip, c.Icon, 11, T.mid, {LayoutOrder = 1}) end
            s.chipLb = text(s.chip, {Text = s.name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), W = 2, TextSize = 10, TextColor3 = T.mid, TextTruncate = NOTRUNC, LayoutOrder = 2})
            s.chip.MouseEnter:Connect(function() if p.curSub ~= i then play(s.chipLb, {TextColor3 = T.text}, 0.15) play(s.chip, {BackgroundColor3 = T.hover}, 0.15) end end)
            s.chip.MouseLeave:Connect(function() if p.curSub ~= i then play(s.chipLb, {TextColor3 = T.mid}, 0.15) play(s.chip, {BackgroundColor3 = T.chip}, 0.15) end end)
            s.chip.MouseButton1Click:Connect(function() p.setSub(i) end)
            local cL, cR
            s.scroll, cL, cR = newScroll(p.frame, c.Columns or columns)
            s.K = buildComponents(s.scroll, cL, ctxWin, {cL, cR})
            if i == 1 then p.setSub(1, true) end
            return s.K
        end
        p.K.SubTab = function(_, c) return p.addSub(c) end
        return p
    end

    local pageVeil = new("Frame", {Name = "PageVeil", Position = UDim2.fromOffset(0, TOP0), Size = UDim2.new(1, 0, 1, -TOP0), BackgroundColor3 = T.bg, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30, Visible = false}, main)
    local pvTok = 0
    local function showPage(p)
        p.frame.Visible = true
        p.chips.Visible = #p.subs > 0
        if #p.subs == 0 then p.dScroll.Visible = true end
        if not NOANIM then
            p.frame.Position = UDim2.fromOffset(16, p.top)
            play(p.frame, {Position = UDim2.fromOffset(0, p.top)}, 0.4)
            pvTok = pvTok + 1
            local my = pvTok
            pageVeil.BackgroundColor3 = T.bg
            pageVeil.BackgroundTransparency, pageVeil.Visible = 0.05, true -- isi halaman "muncul" dari latar
            play(pageVeil, {BackgroundTransparency = 1}, 0.32, Enum.EasingStyle.Sine)
            task.delay(aT(0.34), function() if pvTok == my then pageVeil.Visible = false end end)
        end
    end
    -- PIL MELAR: pil bayangan berjalan dari tab lama ke tab baru (memanjang dulu, lalu menyusut & memantul di tujuan).
    -- Dibuat DI BELAKANG Nav, jadi ikon & tulisan tetap di atas. Pil asli tab baru baru muncul setelah bayangan tiba.
    local ghostLay = new("Frame", {Name = "PillTrail", Position = nav.Position, Size = nav.Size, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 0}, sbg)
    local ghost = new("Frame", {Name = "Trail", Visible = false, BackgroundColor3 = WHITE, BorderSizePixel = 0}, ghostLay)
    corner(ghost, "full")
    local ghostG = new("UIGradient", {Rotation = 0}, ghost)
    local ghostTok = 0
    local function paintGhost() local l, r = pillCols() ghostG.Color = ColorSequence.new(l, r) end
    paintGhost()
    themeFns[#themeFns + 1] = paintGhost
    local function itemRect(p) -- posisi & ukuran item relatif ke ghostLay, dalam satuan lokal (dibagi skala UI)
        local sc = math.max(ghostLay.AbsoluteSize.X / math.max(1, SIDE_W - 1), 0.01)
        local a, z = p.item.AbsolutePosition - ghostLay.AbsolutePosition, p.item.AbsoluteSize
        return a.X / sc, a.Y / sc, z.X / sc, z.Y / sc
    end
    local function slideTo(old, nw)
        if NOANIM or not old or not nw or old == nw or old.hidden or nw.hidden or not shell.Visible then return end
        if not (old.item.Visible and nw.item.Visible) then return end
        if not ((old.group.open or searching) and (nw.group.open or searching)) then return end
        if ghostLay.AbsoluteSize.X < 2 then return end
        local ox, oy, ow, oh = itemRect(old)
        local nx, ny, nW, nH = itemRect(nw)
        if oh < 2 or nH < 2 then return end
        ghostTok = ghostTok + 1
        local my = ghostTok
        ghost.Position, ghost.Size = UDim2.fromOffset(ox, oy), UDim2.fromOffset(ow, oh)
        ghost.BackgroundTransparency = 0
        ghost.Visible = true
        local top, bot = math.min(oy, ny), math.max(oy + oh, ny + nH)
        play(ghost, {Position = UDim2.fromOffset(math.min(ox, nx), top), Size = UDim2.fromOffset(math.max(ow, nW), bot - top)}, 0.17, Enum.EasingStyle.Quad)
        nw.slideDelay = aT(0.3)
        task.spawn(function()
            task.wait(aT(0.15))
            if ghostTok ~= my then return end
            play(ghost, {Position = UDim2.fromOffset(nx, ny), Size = UDim2.fromOffset(nW, nH)}, 0.26, BACK)
            task.wait(aT(0.22))
            if ghostTok ~= my then return end
            play(ghost, {BackgroundTransparency = 1}, 0.16)
            task.wait(aT(0.18))
            if ghostTok == my then ghost.Visible = false end
        end)
    end
    go = function(key)
        if key == cur or not pages[key] then return end
        local old = pages[cur]
        slideTo(old, pages[key])
        if old then
            old.frame.Visible = false
            old.chips.Visible = false
            if old.hidden then paintSettingsBtn(false) else paintItem(old, false) end
        end
        cur = key
        local p = pages[key]
        if p.hidden then paintSettingsBtn(true) else paintItem(p, true) lastPage = key end
        titleL.Text = p.title or p.name
        subL.Text = p.subtitle or ""
        if not NOANIM then
            titleL.TextTransparency, subL.TextTransparency = 1, 1
            play(titleL, {TextTransparency = 0}, 0.3)
            play(subL, {TextTransparency = 0}, 0.38)
        end
        showPage(p)
        updateStar()
    end

    themeFns[#themeFns + 1] = function()
        for _, p in pairs(pages) do
            if not p.hidden then
                p.item.BackgroundColor3 = T.navOn
                p.label.TextColor3 = p.on and T.accentL or Color3.fromRGB(226, 228, 236)
                p.icon.tint(p.on and T.accentL or Color3.fromRGB(226, 228, 236), 0)
            end
            for i, s in ipairs(p.subs) do
                s.chip.BackgroundColor3 = (p.curSub == i) and T.chipOn or T.chip
            end
        end
        if cur == SETTINGS then paintSettingsBtn(true) end
        updateStar()
    end

    setBtn.MouseEnter:Connect(function() if cur ~= SETTINGS then play(setBtn, {BackgroundColor3 = T.hover}, 0.15) end end)
    setBtn.MouseLeave:Connect(function() if cur ~= SETTINGS then play(setBtn, {BackgroundColor3 = T.profile}, 0.15) end end)
    setBtn.MouseButton1Click:Connect(function()
        if ctxWin.d then ctxWin.d.close() end
        if cur == SETTINGS then
            if lastPage then go(lastPage) end
        else
            go(SETTINGS)
        end
    end)

    -- pencarian tab / grup di sidebar
    sInput:GetPropertyChangedSignal("Text"):Connect(function()
        local q = sInput.Text:lower()
        searching = q ~= ""
        for _, g in ipairs(glist) do
            local gm = (q == "") or (g.name:lower():find(q, 1, true) ~= nil)
            local any = false
            for _, p in ipairs(g.pages) do
                local vis = gm or (p.name:lower():find(q, 1, true) ~= nil)
                p.item.Visible = vis
                if vis then any = true end
            end
            g.vis = any or gm
            relayoutGroup(g, true)
        end
    end)

    -- bintang = tandai halaman favorit (bintang kecil muncul di sidebar, tersimpan di config)
    starB.MouseButton1Click:Connect(function()
        local p = pages[cur]
        if not p or p.hidden then return end
        favs[p.key] = (not favs[p.key]) and true or nil
        p.star.Visible = favs[p.key] == true
        updateStar()
        persist()
    end)

    -- lonceng = riwayat notifikasi (badge merah = jumlah yang belum dibaca)
    local bellShade = new("TextButton", {Name = "NotifShade", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 59}, win)
    local bellPop = new("Frame", {Name = "NotifPanel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 42), Size = UDim2.fromOffset(236, 176), BackgroundColor3 = T.el, BorderSizePixel = 0, Visible = false, ZIndex = 60}, win)
    corner(bellPop, 9)
    stroke(bellPop, T.outline, 1, 0.05)
    text(bellPop, {Text = "Notifications", Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -80, 0, 16), W = 3, TextSize = 11})
    local clearN = new("TextButton", {Text = "Clear", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Size = UDim2.fromOffset(44, 16), BackgroundTransparency = 1, FontFace = FONT[2], TextSize = 10, TextColor3 = T.mid, AutoButtonColor = false}, bellPop)
    local nList = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 32), Size = UDim2.new(1, -12, 1, -38), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, bellPop)
    skin(nList, "ScrollBarImageColor3", "accent")
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, nList)
    local nEmpty = text(bellPop, {Text = "No notifications", Position = UDim2.fromOffset(0, 70), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = XC, TextSize = 10, W = 1, TextColor3 = T.faint})
    local function ago(t)
        local d = math.max(0, os.time() - t)
        if d < 60 then return "now" elseif d < 3600 then return math.floor(d / 60) .. "m" end
        return math.floor(d / 3600) .. "h"
    end
    local function rebuildNotifs()
        for _, c in ipairs(nList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
        nEmpty.Visible = #notifs == 0
        for i = #notifs, 1, -1 do
            local n = notifs[i]
            local r = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = T.field, BorderSizePixel = 0, LayoutOrder = #notifs - i}, nList)
            corner(r, 6)
            local d = new("Frame", {Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = n.c, BorderSizePixel = 0}, r)
            corner(d, "full")
            text(r, {Text = n.t, Position = UDim2.fromOffset(22, 4), Size = UDim2.new(1, -66, 0, 15), W = 3, TextSize = 10})
            text(r, {Text = n.m, Position = UDim2.fromOffset(22, 19), Size = UDim2.new(1, -30, 0, 14), W = 1, TextSize = 9, TextColor3 = T.faint})
            text(r, {Text = ago(n.at), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5), Size = UDim2.fromOffset(34, 12), TextXAlignment = XR, W = 1, TextSize = 9, TextColor3 = T.faint})
        end
    end
    local function updateBadge()
        badge.Visible = unread > 0
        badgeL.Text = (unread > 9) and "9+" or tostring(unread)
    end
    local function setBell(on)
        bellPop.Visible, bellShade.Visible = on, on
        if on then
            unread = 0
            updateBadge()
            rebuildNotifs()
        end
    end
    notifHook = function() updateBadge() if bellPop.Visible then rebuildNotifs() end end
    bellB.MouseButton1Click:Connect(function() setBell(not bellPop.Visible) end)
    bellShade.MouseButton1Click:Connect(function() setBell(false) end)
    clearN.MouseButton1Click:Connect(function() notifs = {} rebuildNotifs() end)

    ------------------------------------------------------------------
    -- KOMPONEN (baris datar di dalam kartu: judul abu-abu, deskripsi lebih gelap, kontrol di kanan)
    ------------------------------------------------------------------
    buildComponents = function(scroll, container, ctx, cols)
        container = container or scroll
        local K = {}
        local order = 0
        local function nextOrder() order = order + 1 return order end
        local glass = ctx and ctx.glass -- mode kaca (dipakai Panel): kartu dibuat lebih bening
        local colN = 0
        local function pickCol(want)
            if not cols then return nil end
            if want == 1 then return cols[1] end
            if want == 2 and cols[2] then return cols[2] end
            colN = colN + 1
            return (cols[2] and colN % 2 == 0) and cols[2] or cols[1]
        end
        local BODY = Color3.fromRGB(205, 205, 210)

        local function row(h)
            return new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, K._cur or container)
        end
        -- baris berkotak gaya baru (latar field + garis 1px + isi berpadding); h = tinggi isi, pad = padding atas/bawah
        local function boxRow(h, pad)
            pad = math.max(pad or 8, math.floor((52 - h) / 2)) -- v1.0.2: tinggi kartu minimal 52 (video)
            local f = new("Frame", {Size = UDim2.new(1, 0, 0, h + pad * 2), BackgroundColor3 = T.field, BorderSizePixel = 0, LayoutOrder = nextOrder()}, K._cur or container)
            corner(f, 12)
            stroke(f, T.outline, 1, 0.55)
            new("UIPadding", {PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad)}, f)
            f:SetAttribute("Boxed", true)
            f:SetAttribute("PadY", pad)
            return f
        end
        local function overlay(f)
            local h = new("TextButton", {Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, f)
            if f:GetAttribute("Boxed") then -- tombol sentuh menutupi seluruh kotak (termasuk padding)
                local py = f:GetAttribute("PadY") or 0
                h.Position, h.Size = UDim2.fromOffset(-14, -py), UDim2.new(1, 28, 1, py * 2)
            end
            return h
        end
        -- judul + deskripsi di sisi kiri baris (rpad = ruang kosong di kanan)
        local function rowText(f, title, desc, rpad)
            local t = text(f, {Text = tostring(title), Position = UDim2.fromOffset(0, desc and 0 or 0), Size = desc and UDim2.new(1, -rpad, 0, 16) or UDim2.new(1, -rpad, 1, 0), W = 3, TextSize = 13, TextColor3 = T.text})
            local d = desc and text(f, {Text = tostring(desc), Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, -rpad, 0, 13), TextSize = 10, W = 1, TextColor3 = T.faint})
            return t, d
        end
        -- baris berkotak: kotak menyala saat kursor di atasnya; baris biasa: judul menyala putih (dilewati di layar sentuh)
        local function hoverRow(hit, tl)
            if UIS.TouchEnabled and not UIS.MouseEnabled then return end
            local box = hit.Parent
            local boxed = box and box:GetAttribute("Boxed")
            hit.MouseEnter:Connect(function() if boxed then play(box, {BackgroundColor3 = T.hover}, 0.15) else play(tl, {TextColor3 = T.text}, 0.15) end end)
            hit.MouseLeave:Connect(function() if boxed then play(box, {BackgroundColor3 = T.field}, 0.15) else play(tl, {TextColor3 = T.mid}, 0.15) end end)
        end

        ----------------------------------------------------------------
        -- SECTION / DIVIDER / LABEL / PARAGRAPH / INFO
        ----------------------------------------------------------------
        function K:Section(t)
            if type(t) == "table" then t = t.Title or t.Name or t.Text end
            local f = row(34)
            text(f, {Text = tostring(t or ""), Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 1, -8), W = 3, TextSize = 13, TextColor3 = T.accentL, TextTruncate = NOTRUNC})
        end

        function K:Divider()
            local f = row(7)
            new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 0.3, BorderSizePixel = 0}, f)
        end

        function K:Label(t)
            if type(t) == "table" then t = t.Text or t.Title or t.Name end
            local f = new("Frame", {Size = UDim2.new(1, 0, 0, 15), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder()}, K._cur or container)
            local l = text(f, {Text = tostring(t or ""), Size = UDim2.new(1, 0, 0, 15), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextTruncate = NOTRUNC, TextSize = 11, W = 2, TextColor3 = BODY})
            return {Set = function(_, s) l.Text = tostring(s) end, SetText = function(_, s) l.Text = tostring(s) end, Get = function() return l.Text end}
        end

        function K:Paragraph(o)
            o = o or {}
            local f = new("Frame", {Name = "ParagraphFrame", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextOrder()}, K._cur or container)
            local tl = text(f, {Text = tostring(o.Title or o.Name or "Paragraph"), Size = UDim2.new(1, 0, 0, 15), W = 3, TextSize = 11})
            local dl = text(f, {Text = tostring(o.Desc or o.Content or ""), Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true, TextSize = 10, W = 1, TextColor3 = T.mid, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = NOTRUNC, RichText = true})
            new("UIPadding", {PaddingBottom = UDim.new(0, 2)}, f)
            local obj = {Title = tl.Text, Desc = dl.Text}
            function obj:Set(title, desc) if title then tl.Text = tostring(title) obj.Title = tl.Text end if desc then dl.Text = tostring(desc) obj.Desc = dl.Text end end
            function obj:SetTitle(s) tl.Text = tostring(s) obj.Title = tl.Text end
            function obj:SetDesc(s) dl.Text = tostring(s) obj.Desc = dl.Text end
            function obj:GetTitle() return obj.Title end
            function obj:GetDesc() return obj.Desc end
            return obj
        end

        -- baris informasi: judul kiri, nilai kanan. Copy = true -> klik untuk menyalin nilai
        function K:Info(o)
            if type(o) ~= "table" then o = {Title = tostring(o)} end
            local clickable = (o.Copy or o.Callback) and true or false
            local f = row(18)
            local tl = text(f, {Text = tostring(o.Title or o.Name or "Info"), Size = UDim2.new(0.45, 0, 1, 0), W = 2, TextColor3 = T.mid})
            local v = text(f, {Text = tostring(o.Value or "-"), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.55, 0, 1, 0), TextXAlignment = XR, TextSize = 10, W = 1, TextColor3 = T.faint})
            if clickable then
                local hit = overlay(f)
                hoverRow(hit, tl)
                hit.MouseButton1Click:Connect(function()
                    if o.Copy then copy(v.Text) notify("Copied", v.Text, T.accent, 1.4) end
                    safe(o.Callback, v.Text)
                end)
            end
            return {Set = function(_, t, col) v.Text, v.TextColor3 = tostring(t), col or T.faint end, Get = function() return v.Text end}
        end

        ----------------------------------------------------------------
        -- BUTTON: "filled" (judul + deskripsi, latar abu) atau "outline" (teks tengah, garis tipis)
        ----------------------------------------------------------------
        local function makeButton(f, o, style)
            local title, desc = o.Title or o.Name or "Button", o.Desc or o.SubText
            local outlined = (style == "outline")
            local base = T.field
            local b = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = base, BorderSizePixel = 0, ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, f)
            corner(b, style == "card" and 12 or 8)
            local st = stroke(b, T.outline, 1, style == "card" and 0.55 or 0)
            local bsc = new("UIScale", {Scale = 1}, b) -- efek tekan: tombol mengecil sedikit lalu memantul balik
            local tl, dl
            if style == "card" then -- v1.0.2: kartu tombol gaya video (judul kiri, ikon mouse kanan)
                if desc then
                    tl = text(b, {Text = tostring(title), Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -60, 0, 16), W = 3, TextSize = 13, TextColor3 = T.text})
                    dl = text(b, {Text = tostring(desc), Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -60, 0, 14), TextSize = 10, W = 1, TextColor3 = T.faint})
                else
                    tl = text(b, {Text = tostring(title), Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -60, 1, 0), W = 3, TextSize = 13, TextColor3 = T.text})
                end
                local ms = new("Frame", {Name = "MouseIcon", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(15, 21), BackgroundColor3 = T.mid, BorderSizePixel = 0}, b)
                corner(ms, "full")
                new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = base, BorderSizePixel = 0}, ms)
                new("Frame", {Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = base, BorderSizePixel = 0}, ms)
            elseif desc then
                tl = text(b, {Text = tostring(title), Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 14), W = 3, TextSize = 11, TextColor3 = T.text})
                dl = text(b, {Text = tostring(desc), Position = UDim2.fromOffset(12, 20), Size = UDim2.new(1, -24, 0, 12), TextSize = 9, W = 1, TextColor3 = T.faint})
            else
                tl = text(b, {Text = tostring(title), Size = UDim2.fromScale(1, 1), TextXAlignment = XC, W = 3, TextSize = 11, TextColor3 = T.text})
            end
            local hit = overlay(b)
            local hov = false
            local function rest()
                play(b, {BackgroundColor3 = hov and T.hover or base}, 0.2)
                play(st, {Color = hov and T.accent or T.outline, Transparency = hov and 0.55 or 0}, 0.2)
            end
            hit.MouseEnter:Connect(function() hov = true rest() end)
            hit.MouseLeave:Connect(function() hov = false rest() play(bsc, {Scale = 1}, 0.25, BACK) end)
            hit.MouseButton1Down:Connect(function() play(bsc, {Scale = 0.97}, 0.08) end)
            hit.MouseButton1Up:Connect(function() play(bsc, {Scale = 1}, 0.4, BACK) end)
            hit.MouseButton1Click:Connect(function()
                ripple(b, 160)
                play(b, {BackgroundColor3 = T.field:Lerp(T.accent, 0.2)}, 0.08)
                task.delay(0.1, rest)
                safe(o.Callback)
            end)
            return {
                SetTitle = function(_, s) tl.Text = tostring(s) end,
                SetDesc = function(_, s) if dl then dl.Text = tostring(s) end end,
                Fire = function() safe(o.Callback) end,
            }
        end
        function K:Button(o)
            o = o or {}
            local desc = o.Desc or o.SubText
            return makeButton(row(desc and 58 or 52), o, o.Style or "card")
        end
        -- beberapa tombol sebaris (rata lebar): K:Buttons({{Title = "Add", Callback = f}, {Title = "Clear", Callback = g}})
        function K:Buttons(list)
            list = list or {}
            local n, gap = math.max(#list, 1), 6
            local f = row(30)
            local objs = {}
            for i, o in ipairs(list) do
                local slot = new("Frame", {Position = UDim2.new((i - 1) / n, (i - 1) * gap / n, 0, 0), Size = UDim2.new(1 / n, -gap * (n - 1) / n, 1, 0), BackgroundTransparency = 1}, f)
                objs[i] = makeButton(slot, o, o.Style or "outline")
            end
            return objs
        end

        ----------------------------------------------------------------
        -- TOGGLE
        ----------------------------------------------------------------
        function K:Toggle(o)
            o = o or {}
            local title = o.Title or o.Name or o.Flag or "Toggle"
            local flag = o.Flag or title
            local desc = o.Desc or o.SubText
            local v = F[flag]
            if type(v) ~= "boolean" then v = (o.Default == true) or (o.Value == true) end
            local f = boxRow(desc and 30 or 20, 8)
            local tl, dlab = rowText(f, title, desc, 60)
            local sw = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(42, 22), BackgroundColor3 = v and T.accent or T.off, BorderSizePixel = 0}, f)
            corner(sw, "full")
            local swSt = stroke(sw, v and T.accent or T.swLn, 1, 0)
            local function kpos(x) return UDim2.new(0, x and 23 or 3, 0.5, 0) end
            local function kcol(x) return x and onAcc() or T.knobOff end
            local knob = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = kpos(v), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = kcol(v), BorderSizePixel = 0}, sw)
            corner(knob, "full")
            local hit = overlay(f)
            hoverRow(hit, tl)
            local obj = {Value = v}
            local function upd(nv, silent)
                v, obj.Value = nv, nv
                play(sw, {BackgroundColor3 = v and T.accent or T.off}, 0.25)
                play(swSt, {Color = v and T.accent or T.swLn}, 0.25)
                play(knob, {Position = kpos(v)}, 0.34, BACK) -- knob meluncur dengan sedikit pantulan
                play(knob, {BackgroundColor3 = kcol(v)}, 0.2)
                F[flag] = v
                if not silent then persist() safe(o.Callback, v) end
            end
            hit.MouseButton1Click:Connect(function() upd(not v) end)
            themeFns[#themeFns + 1] = function() sw.BackgroundColor3 = v and T.accent or T.off swSt.Color = v and T.accent or T.swLn knob.BackgroundColor3 = kcol(v) end
            function obj:Set(nv, fire) upd(nv and true or false, not fire) end
            function obj:Get() return v end
            function obj:SetDesc(s) if dlab then dlab.Text = tostring(s) end end
            F[flag], Reg[flag] = v, obj
            if o.Callback then task.spawn(safe, o.Callback, v) end
            return obj
        end

        ----------------------------------------------------------------
        -- SLIDER: judul kiri + nilai berwarna aksen di kanan, track tipis dengan isi gradien ungu dan knob putih
        ----------------------------------------------------------------
        function K:Slider(o)
            o = o or {}
            local flag = o.Flag
            local mn, mx, step = o.Min or 0, o.Max or 100, o.Step or 1
            if mx < mn then mn, mx = mx, mn end
            if step <= 0 then step = 1 end
            local val = o.Default or o.Value or mn
            if flag and type(F[flag]) == "number" then val = F[flag] end
            local desc = o.Desc or o.SubText
            local f = boxRow(desc and 56 or 42, 7)
            local tl = text(f, {Text = tostring(o.Title or o.Name or flag or "Slider"), Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 14), W = 3, TextSize = 11, TextColor3 = T.text})
            if desc then text(f, {Text = tostring(desc), Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 12), TextSize = 9, W = 1, TextColor3 = T.faint}) end
            local ty = desc and 32 or 18
            local sbar = new("Frame", {Position = UDim2.fromOffset(0, ty), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.track, BorderSizePixel = 0}, f)
            corner(sbar, 7)
            stroke(sbar, T.trackLn, 1, 0)
            new("UIPadding", {PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2)}, sbar)
            local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, sbar)
            corner(fill, 5)
            local vl = text(sbar, {Size = UDim2.new(1, -8, 1, 0), TextXAlignment = XR, W = 3, TextSize = 11, TextColor3 = WHITE, TextTruncate = NOTRUNC, ZIndex = 3}) -- nilai di dalam bar
            local fg = new("UIGradient", {}, fill)
            local function paintFill() fg.Color = ColorSequence.new(T.accent2, T.accent) end
            paintFill()
            themeFns[#themeFns + 1] = paintFill
            local knob = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Visible = false}, sbar) -- knob disembunyikan (gaya baru: isi bar = nilai)
            corner(knob, "full")
            local kst = skin(stroke(knob, T.accent, 2, 0.55), "Color", "accent")
            -- bubble nilai di atas knob + halo, hanya tampil saat digeser
            local bub = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 4}, knob)
            skin(bub, "BackgroundColor3", "accent")
            corner(bub, 6)
            new("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, bub)
            local btx = text(bub, {Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = XC, W = 4, TextSize = 10, TextColor3 = WHITE, TextTransparency = 1, TextTruncate = NOTRUNC})
            local halo = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false}, knob)
            corner(halo, "full")
            local hst = skin(stroke(halo, T.accent, 1.5, 1), "Color", "accent")
            local bTok = 0
            local function bubble(show)
                bTok = bTok + 1
                local my = bTok
                if show then
                    bub.Visible = true
                    play(bub, {BackgroundTransparency = 0, Position = UDim2.new(0.5, 0, 0, -1)}, 0.16, BACK)
                    play(btx, {TextTransparency = 0}, 0.12)
                    play(kst, {Transparency = 0.15, Thickness = 3}, 0.12)
                    halo.Size, hst.Transparency, halo.Visible = UDim2.fromOffset(14, 14), 0.25, true
                    play(halo, {Size = UDim2.fromOffset(34, 34)}, 0.45)
                    play(hst, {Transparency = 1}, 0.45)
                else
                    play(bub, {BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0, 3)}, 0.14)
                    play(btx, {TextTransparency = 1}, 0.12)
                    play(kst, {Transparency = 0.55, Thickness = 2}, 0.15)
                    task.delay(NOANIM and 0 or 0.18, function() if bTok == my then bub.Visible = false halo.Visible = false end end)
                end
            end
            local hit = new("TextButton", {Position = UDim2.fromOffset(-12, ty - 3), Size = UDim2.new(1, 24, 0, 30), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4}, f)
            local function quant(x)
                x = math.clamp(mn + math.floor((x - mn) / step + 0.5) * step, mn, mx)
                return math.floor(x * 1000 + 0.5) / 1000
            end
            local curA = 0
            local function paintVal() -- teks nilai putih; gelap kalau isi bar (terang) menutupi teksnya
                local bw = sbar.AbsoluteSize.X / math.max(rootScale.Scale, 0.01)
                local tw = textW(vl.Text, 11) + 16
                local covered = bw > 0 and (curA * (bw - 4) + 2 > bw - tw)
                vl.TextColor3 = (covered and lumOf(T.accent) > 0.6) and T.bg or WHITE
            end
            themeFns[#themeFns + 1] = paintVal
            sbar:GetPropertyChangedSignal("AbsoluteSize"):Connect(paintVal)
            local function render(x)
                local a = (mx == mn) and 0 or (x - mn) / (mx - mn)
                curA = a
                play(fill, {Size = UDim2.fromScale(a, 1)}, 0.1, Enum.EasingStyle.Quad)
                play(knob, {Position = UDim2.fromScale(a, 0.5)}, 0.05)
                vl.Text = tostring(x) .. (o.Suffix or "")
                btx.Text = vl.Text
                paintVal()
            end
            val = quant(val)
            render(val)
            local obj = {Value = val}
            local function set(x, silent)
                x = quant(x)
                if x == val then return end
                val, obj.Value = x, x
                render(x)
                if flag then F[flag] = x end
                if not silent then safe(o.Callback, x) end
            end
            local function fromX(px)
                local aw = sbar.AbsoluteSize.X
                if aw > 0 then set(mn + (mx - mn) * math.clamp((px - sbar.AbsolutePosition.X) / aw, 0, 1)) end
            end
            track(hit,
                function(pos)
                    scroll.ScrollingEnabled = false
                    play(knob, {Size = UDim2.fromOffset(16, 16)}, 0.12)
                    play(tl, {TextColor3 = T.text}, 0.12)
                    bubble(true)
                    fromX(pos.X)
                    return true
                end,
                function(dx, dy, st, moved, pos) fromX(pos.X) end,
                function()
                    scroll.ScrollingEnabled = true
                    play(knob, {Size = UDim2.fromOffset(12, 12)}, 0.12)
                    play(tl, {TextColor3 = T.text}, 0.12)
                    bubble(false)
                    if flag then F[flag] = val persist() end
                    safe(o.OnRelease, val)
                end)
            function obj:Set(x, fire) set(x, not fire) if flag then F[flag] = val end end
            function obj:Get() return val end
            if flag then F[flag], Reg[flag] = val, obj end
            if o.Callback then task.spawn(safe, o.Callback, val) end
            return obj
        end

        ----------------------------------------------------------------
        -- TEXTBOX: label abu di atas, kotak input gelap di bawah
        ----------------------------------------------------------------
        function K:Textbox(o)
            o = o or {}
            local title = o.Title or o.Name or o.Flag or "Textbox"
            local flag = o.Flag or title
            local desc = o.Desc or o.SubText
            local val = (o.Default ~= nil) and tostring(o.Default) or ""
            if type(F[flag]) == "string" then val = F[flag] end
            local f = row(desc and 70 or 56)
            text(f, {Text = tostring(title), Size = UDim2.new(1, 0, 0, 14), W = 3, TextSize = 11, TextColor3 = T.text})
            local fy = 20
            if desc then
                text(f, {Text = tostring(desc), Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 12), TextSize = 9, W = 1, TextColor3 = T.faint})
                fy = 34
            end
            local _, box = inputBox(f, {text = val, placeholder = o.Placeholder or "Type here...", clear = o.ClearOnFocus,
                wrap = {Position = UDim2.fromOffset(0, fy), Size = UDim2.new(1, 0, 0, 30)}})
            local function out(x) if o.Numeric then return tonumber(x) end return x end
            local function norm(x)
                if not o.Numeric then return x end
                local n = tonumber(x) or tonumber(val) or o.Min or 0
                if o.Min then n = math.max(n, o.Min) end
                if o.Max then n = math.min(n, o.Max) end
                return tostring(n)
            end
            if o.Numeric then
                box:GetPropertyChangedSignal("Text"):Connect(function()
                    local t = box.Text:gsub("[^%d%.%-]", "")
                    if t ~= box.Text then box.Text = t end
                end)
            end
            local before, lastLive = val, nil
            box.Focused:Connect(function() before = box.Text end)
            if o.Live and o.Callback then
                box:GetPropertyChangedSignal("Text"):Connect(function()
                    local v = out(box.Text)
                    if v ~= nil and box.Text ~= lastLive then lastLive = box.Text safe(o.Callback, v) end
                end)
            end
            box.FocusLost:Connect(function(enter)
                local nv = norm(box.Text)
                box.Text, val, F[flag] = nv, nv, nv
                persist()
                if o.Callback and not o.Live and (enter or nv ~= before) then
                    local v = out(nv)
                    if v ~= nil then safe(o.Callback, v) end
                end
            end)
            F[flag] = val
            local obj = {Value = val}
            function obj:Set(v, fire)
                val = tostring(v)
                box.Text, obj.Value, F[flag] = val, val, val
                if fire then local r = out(val) if r ~= nil then safe(o.Callback, r) end end
            end
            function obj:Get() return out(box.Text) end
            Reg[flag] = obj
            if o.Callback and val ~= "" then
                local v = out(val)
                if v ~= nil then task.spawn(safe, o.Callback, v) end
            end
            return obj
        end
        K.TextBox, K.Input = K.Textbox, K.Textbox

        ----------------------------------------------------------------
        -- DROPDOWN: judul tebal di atas, kotak nilai di bawah. Klik membuka drawer di sisi kanan window (Single / Multi)
        ----------------------------------------------------------------
        function K:Dropdown(o)
            o = o or {}
            local title = o.Title or o.Name or o.Flag or "Dropdown"
            local flag = o.Flag or title
            local desc = o.Desc or o.SubText
            local multi = o.Multi and true or false
            local opts = o.Options or o.Items or o.Values or {}
            local chosen, single = {}, nil
            local function setFrom(v)
                chosen, single = {}, nil
                if multi then
                    if type(v) == "table" then for _, n in ipairs(v) do chosen[tostring(n)] = true end
                    elseif v ~= nil then chosen[tostring(v)] = true end
                else
                    if type(v) == "table" then v = v[1] end
                    if v ~= nil then single = tostring(v) end
                end
            end
            if F[flag] ~= nil then setFrom(F[flag]) else setFrom(o.Default or o.Value) end
            local function getVal()
                if not multi then return single end
                local r = {}
                for _, n in ipairs(opts) do if chosen[tostring(n)] then r[#r + 1] = tostring(n) end end
                return r
            end
            local function isSel(n) if multi then return chosen[n] == true end return single == n end

            local card = boxRow(desc and 30 or 20, 8) -- v1.0.2: gaya video (judul kiri, kolom pilihan kanan)
            local FW = 152
            rowText(card, title, desc, FW + 16)
            local fld = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(FW, 34), BackgroundColor3 = T.bg, BackgroundTransparency = 0.45, BorderSizePixel = 0}, card)
            corner(fld, 12)
            local fst = stroke(fld, T.swLn, 1, 0.2)
            local vl = text(fld, {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -38, 1, 0), TextSize = 12, W = 3, TextColor3 = T.text})
            local dIcU = mkIcon(fld, "chevronup", 10, T.text, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0.5, -5)})
            local dIcD = mkIcon(fld, "chevron", 10, T.text, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0.5, 5)})
            local dIc = {tint = function(c, t) dIcU.tint(c, t) dIcD.tint(c, t) end}
            local hit = overlay(fld)
            if not (UIS.TouchEnabled and not UIS.MouseEnabled) then
                hit.MouseEnter:Connect(function() play(fld, {BackgroundColor3 = T.hover, BackgroundTransparency = 0.2}, 0.15) play(fst, {Color = T.accent, Transparency = 0.6}, 0.15) dIc.tint(T.accentL) end)
                hit.MouseLeave:Connect(function() play(fld, {BackgroundColor3 = T.bg, BackgroundTransparency = 0.45}, 0.15) play(fst, {Color = T.swLn, Transparency = 0.2}, 0.15) dIc.tint(T.text) end)
            end
            local function refresh()
                if multi then
                    local v = getVal()
                    vl.Text = (#v == 0) and "Select Option" or ((#v == 1) and v[1] or (#v .. " Selected"))
                else
                    vl.Text = single or "Select Option"
                end
                vl.TextColor3 = (vl.Text == "Select Option") and T.dim or T.text -- placeholder abu, pilihan putih
            end
            local function commit()
                local v = getVal()
                F[flag] = v
                persist()
                safe(o.Callback, v)
            end
            hit.MouseButton1Click:Connect(function()
                ctx.drawer().open({
                    title = title, options = opts, multi = multi, swatch = o.Swatch, isSel = isSel, anchor = fld,
                    pick = function(n)
                        if multi then chosen[n] = (not chosen[n]) and true or nil else single = n end
                        refresh()
                        commit()
                    end,
                })
            end)
            refresh()
            F[flag] = getVal()
            local api = {Value = getVal()}
            function api:Set(v, fire)
                setFrom(v)
                refresh()
                F[flag], api.Value = getVal(), getVal()
                if fire then safe(o.Callback, getVal()) end
            end
            function api:Get() return getVal() end
            function api:Refresh(n) opts = n or {} refresh() end
            Reg[flag] = api
            if o.Callback and (multi or single ~= nil) then task.spawn(safe, o.Callback, getVal()) end
            return api
        end
        function K:MultiDropdown(o) o = o or {} o.Multi = true return K.Dropdown(self, o) end

        ----------------------------------------------------------------
        -- KEYBIND
        ----------------------------------------------------------------
        function K:Keybind(o)
            o = o or {}
            local title = o.Title or o.Name or o.Flag or "Keybind"
            local flag = o.Flag or title
            local desc = o.Desc or o.SubText
            local key = o.Default
            if type(key) == "string" then key = toKey(key) end
            if type(F[flag]) == "string" then key = (F[flag] ~= "None") and toKey(F[flag]) or nil end
            local f = boxRow(desc and 30 or 22, 8)
            local tl = rowText(f, title, desc, 90)
            local cap = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = T.chip,
                BorderSizePixel = 0, FontFace = FONT[2], TextSize = 10, TextColor3 = T.mid, Text = "", AutoButtonColor = false}, f)
            corner(cap, 6)
            new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, cap)
            local capSt = stroke(cap, T.outline, 1, 0.2)
            local listening, lastCancel = false, 0
            local function show()
                cap.Text = listening and "..." or (key and key.Name or "None")
                play(cap, {TextColor3 = listening and T.accentL or T.mid}, 0.2)
                play(capSt, {Color = listening and T.accent or T.outline, Transparency = 0.2}, 0.2)
            end
            local function stop()
                listening = false
                lastCancel = os.clock()
                if activeStop == stop then activeStop = nil end
                show()
                task.delay(0.1, function() binding = false end)
            end
            show()
            cap.MouseButton2Click:Connect(function()
                key = nil
                F[flag] = "None"
                persist()
                if listening then stop() else show() end
                safe(o.OnChange, nil)
            end)
            cap.MouseButton1Click:Connect(function()
                if listening or os.clock() - lastCancel < 0.35 then return end
                ripple(cap, 100)
                if activeStop then activeStop() end
                activeStop = stop
                listening, binding = true, true
                show()
            end)
            bind(UIS.InputBegan, function(i, gp)
                if listening then
                    local ut = i.UserInputType
                    if ut == Enum.UserInputType.Keyboard then
                        if i.KeyCode == Enum.KeyCode.Escape then
                            stop()
                        else
                            key = (i.KeyCode ~= Enum.KeyCode.Backspace) and i.KeyCode or nil
                            F[flag] = key and key.Name or "None"
                            persist()
                            stop()
                            safe(o.OnChange, key)
                        end
                    elseif ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
                        stop()
                    end
                    return
                end
                if not gp and key and i.KeyCode == key and o.Callback then safe(o.Callback, key) end
            end)
            F[flag] = key and key.Name or "None"
            local obj = {Value = key}
            function obj:Set(k)
                if type(k) == "string" then k = toKey(k) end
                key, obj.Value = k, k
                show()
                F[flag] = key and key.Name or "None"
            end
            function obj:Get() return key end
            Reg[flag] = obj
            return obj
        end
        K.Bind = K.Keybind

        ----------------------------------------------------------------
        -- COLOR PICKER (baris mengembang: kotak SV + hue horizontal + input hex)
        ----------------------------------------------------------------
        function K:ColorPicker(o)
            o = o or {}
            local title = o.Title or o.Name or o.Flag or "Color"
            local flag = o.Flag or title
            local col = (typeof(o.Default) == "Color3") and o.Default or T.accent
            local sv = F[flag]
            if type(sv) == "table" and #sv == 3 then col = Color3.fromRGB(sv[1], sv[2], sv[3]) end
            local hh, ss, vv = col:ToHSV()
            local OPEN_H, open = 214, false
            local f = row(24)
            f.ClipsDescendants = true
            local tl = text(f, {Text = tostring(title), Size = UDim2.new(1, -40, 0, 24), W = 3, TextSize = 11, TextColor3 = T.text})
            local sw = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 5), Size = UDim2.fromOffset(28, 14), BackgroundColor3 = col, BorderSizePixel = 0}, f)
            corner(sw, 4)
            stroke(sw, WHITE, 1, 0.8)
            local head = new("TextButton", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, f)
            hoverRow(head, tl)

            local pop = new("Frame", {Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 182), BackgroundTransparency = 1}, f)
            local svBox = new("Frame", {Size = UDim2.new(1, 0, 0, 120), BackgroundColor3 = Color3.fromHSV(hh, 1, 1), BorderSizePixel = 0}, pop)
            corner(svBox, 4)
            local wf = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, svBox)
            corner(wf, 4)
            new("UIGradient", {Transparency = NumberSequence.new(0, 1)}, wf)
            local bf = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0}, svBox)
            corner(bf, 4)
            new("UIGradient", {Transparency = NumberSequence.new(1, 0), Rotation = 90}, bf)
            local pt = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, svBox)
            corner(pt, "full")
            stroke(pt, Color3.new(0, 0, 0), 1, 0)
            local svHit = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4}, svBox)

            local hue = new("Frame", {Position = UDim2.fromOffset(0, 128), Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = WHITE, BorderSizePixel = 0}, pop)
            corner(hue, 4)
            local ks = {}
            for i = 0, 6 do ks[#ks + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
            new("UIGradient", {Color = ColorSequence.new(ks)}, hue)
            local hp = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 6, 1, 6), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, hue)
            corner(hp, 2)
            stroke(hp, Color3.new(0, 0, 0), 1, 0)
            local hHit = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4}, hue)
            local _, hexBox = inputBox(pop, {placeholder = "#RRGGBB", wrap = {Position = UDim2.fromOffset(0, 154), Size = UDim2.new(1, 0, 0, 24)}})

            local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
            local function rgbOf() return {math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5)} end
            local function apply(silent, exact)
                col = exact or Color3.fromHSV(hh, ss, vv)
                sw.BackgroundColor3 = col
                svBox.BackgroundColor3 = Color3.fromHSV(hh, 1, 1)
                if not hexBox:IsFocused() then hexBox.Text = hex(col) end
                pt.Position = UDim2.fromScale(ss, 1 - vv)
                hp.Position = UDim2.new(hh, 0, 0.5, 0)
                if not silent then safe(o.Callback, col) end
            end
            local function save() F[flag] = rgbOf() persist() end
            local function yOf(pos) return pos.Y + GuiService:GetGuiInset().Y end
            track(svHit,
                function() scroll.ScrollingEnabled = false return true end,
                function(dx, dy, st, moved, pos)
                    local ap, asz = svBox.AbsolutePosition, svBox.AbsoluteSize
                    if asz.X <= 0 or asz.Y <= 0 then return end
                    ss = math.clamp((pos.X - ap.X) / asz.X, 0, 1)
                    vv = 1 - math.clamp((yOf(pos) - ap.Y) / asz.Y, 0, 1)
                    apply()
                end,
                function() scroll.ScrollingEnabled = true save() end)
            track(hHit,
                function() scroll.ScrollingEnabled = false return true end,
                function(dx, dy, st, moved, pos)
                    local ap, asz = hue.AbsolutePosition, hue.AbsoluteSize
                    if asz.X <= 0 then return end
                    hh = math.clamp((pos.X - ap.X) / asz.X, 0, 1)
                    apply()
                end,
                function() scroll.ScrollingEnabled = true save() end)
            hexBox.FocusLost:Connect(function()
                local x = tostring(hexBox.Text):gsub("[%s#]", "")
                if #x == 3 then x = x:gsub(".", "%0%0") end
                if #x == 6 and not x:find("%X") then
                    local c = hx(x)
                    hh, ss, vv = c:ToHSV()
                    apply(false, c)
                    save()
                else
                    hexBox.Text = hex(col)
                end
            end)
            head.MouseButton1Click:Connect(function()
                open = not open
                play(f, {Size = UDim2.new(1, 0, 0, open and OPEN_H or 24)}, 0.3)
            end)
            apply(true)
            F[flag] = rgbOf()
            local obj = {Value = col}
            function obj:Set(c, fire)
                if type(c) == "table" and #c == 3 then c = Color3.fromRGB(c[1], c[2], c[3]) end
                if typeof(c) ~= "Color3" then return end
                hh, ss, vv = c:ToHSV()
                apply(not fire, c)
                obj.Value, F[flag] = c, rgbOf()
            end
            function obj:Get() return col end
            Reg[flag] = obj
            if o.Callback then task.spawn(safe, o.Callback, col) end
            return obj
        end
        K.Color = K.ColorPicker

        ----------------------------------------------------------------
        -- ACCORDION = KARTU: header (ikon + judul + panah), klik = buka / tutup, tinggi mengikuti isi.
        -- Di halaman, kartu masuk bergantian ke kolom kiri / kanan (Column = 1 / 2 untuk memilih). Terbuka secara bawaan.
        ----------------------------------------------------------------
        function K:Accordion(o)
            o = o or {}
            local HEAD = 38
            local open, animating, tok = false, false, 0
            local nested = (cols == nil)
            local parent = K._cur or pickCol(o.Column) or container
            local box = new("Frame", {Name = "Card", Size = UDim2.new(1, 0, 0, HEAD), BackgroundColor3 = nested and T.field or T.el, BackgroundTransparency = glass and 0.45 or 0,
                BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nextOrder()}, parent)
            corner(box, nested and 8 or 10)
            stroke(box, T.outline, 1, 0)
            local hd2 = new("TextButton", {Name = "CardHeader", Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 2}, box)
            local tx = 14
            if o.Icon then
                local cic = mkIcon(hd2, o.Icon, 13, T.accentL, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)})
                themeFns[#themeFns + 1] = function() cic.tint(T.accentL, 0) end
                tx = 32
            end
            text(hd2, {Text = string.upper(tostring(o.Title or o.Name or "Card")), Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + 30), 1, 0), W = 3, TextSize = 11})
            local chev = mkIcon(hd2, "chevron", 13, T.dim, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Rotation = 0, ZIndex = 3})

            local hdl = new("Frame", {Name = "HeaderLine", Position = UDim2.fromOffset(10, HEAD - 1), Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2}, box)
            local wrap = new("Frame", {Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, box)
            local cont = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, wrap)
            new("UIPadding", {PaddingTop = UDim.new(0, 0), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, cont)
            local lay = new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, cont)

            local sub = buildComponents(scroll, cont, ctx, nil)
            sub._content = cont

            local function contentH()
                local ah = lay.AbsoluteContentSize.Y
                if ah <= 0 then return 0 end
                local fac = hd2.AbsoluteSize.Y / HEAD
                if fac < 0.01 then fac = math.max(rootScale.Scale, 0.01) end
                return math.floor(ah / fac + 0.5) + 12
            end
            local function setH(h)
                wrap.Size = UDim2.new(1, 0, 0, h)
                box.Size = UDim2.new(1, 0, 0, HEAD + h)
            end
            local function setOpen(v, instant)
                if v == open then return end
                open = v
                tok = tok + 1
                local my = tok
                play(chev.inst, {Rotation = v and 180 or 0}, 0.25) -- terbuka = chevron naik, tertutup = turun
                if v then wrap.Visible = true end
                if instant or NOANIM then
                    wrap.Visible = v
                    setH(v and contentH() or 0)
                    return
                end
                animating = true
                task.spawn(function()
                    if v then RunService.Heartbeat:Wait() end
                    if tok ~= my then return end
                    local h = v and contentH() or 0
                    play(wrap, {Size = UDim2.new(1, 0, 0, h)}, 0.3)
                    play(box, {Size = UDim2.new(1, 0, 0, HEAD + h)}, 0.3)
                    task.wait(aT(0.33))
                    if tok ~= my then return end
                    animating = false
                    if open then setH(contentH()) else wrap.Visible = false end
                end)
            end
            -- isi berubah saat terbuka (komponen baru, dropdown, kartu di dalam kartu): tinggi ikut
            lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                if open and not animating then
                    local h = contentH()
                    if math.abs(wrap.Size.Y.Offset - h) > 1 then setH(h) end
                end
            end)
            hd2.MouseEnter:Connect(function() chev.tint(T.text, 0.15) end)
            hd2.MouseLeave:Connect(function() chev.tint(T.dim, 0.15) end)
            hd2.MouseButton1Click:Connect(function() setOpen(not open) end)

            function sub:Expand() setOpen(true) end
            function sub:Collapse() setOpen(false) end
            function sub:SetOpen(v) setOpen(v and true or false) end
            function sub:IsOpen() return open end
            if o.Open ~= false then setOpen(true, true) end
            return sub
        end
        K.Group, K.Card = K.Accordion, K.Accordion

        function K:Panel(o) return Window:Panel(o) end

        -- alias gaya lama: CreateSection = kartu; komponen sesudahnya masuk ke dalamnya
        function K:CreateSection(o)
            if type(o) ~= "table" then o = {Name = tostring(o)} end
            K._cur = nil
            local A = K:Accordion({Title = o.Name or o.Title, Icon = o.Icon, Open = o.Open, Column = o.Column})
            K._cur = A._content
            return A
        end
        for a, b in pairs({CreateButton = "Button", CreateToggle = "Toggle", CreateSlider = "Slider", CreateInput = "Textbox",
            CreateDropdown = "Dropdown", CreateMultiDropdown = "MultiDropdown", CreateColorPicker = "ColorPicker",
            CreateKeybind = "Keybind", CreateParagraph = "Paragraph", CreateLabel = "Label"}) do
            K[a] = function(self, o) return K[b](self, o) end
        end
        return K
    end

    ------------------------------------------------------------------
    -- WINDOW API
    ------------------------------------------------------------------
    function Window.Notify(a, b, c, d, e)
        if a == Window then a, b, c, d, e = b, c, d, e, nil end
        if type(a) == "table" then
            local img = a.Image or a.Icon
            return notify(a.Title or a.Name, a.Content or a.Desc or a.Message, a.Color, a.Duration, img, a.Actions or a.Buttons)
        end
        return notify(a, b, c, d, e)
    end
    function Window:IsGame(id) return placeId == id or gameId == id end
    function Window:Toggle() toggleWin() end
    function Window:Open() openA() end
    function Window:Close() closeA() end
    function Window:OpenSettings() if isOpen == false then openA() end go(SETTINGS) end
    function Window:SetScale(pct) userScale = math.clamp((tonumber(pct) or 100) / 100, 0.6, 1.5) F.UIScale = math.floor(userScale * 100 + 0.5) applyScale() persist() end
    function Window:SetPillScale(pct) F.UIPillScale = math.clamp(math.floor((tonumber(pct) or 100) + 0.5), 50, 200) setPillScale(F.UIPillScale / 100) persist() end
    function Window:SaveConfig(name) saveCfg(name or curName) return true end
    function Window:LoadConfig(name)
        local d = readCfg(name or curName)
        if not d then return false, "config not found" end
        for flag, val in pairs(d.Features) do
            local r = Reg[flag]
            if r then pcall(function() r:Set(val, true) end) end
        end
        return true
    end
    function Window:Destroy() gui:Destroy() end

    -- Window:Group({Title, Icon}) -> grup di sidebar (header + panah). G:Tab({Title, Icon, Subtitle}) -> halaman di bawah grup.
    -- Hasil Tab = pembuat komponen; K:SubTab({Title, Icon}) menambah chip di atas konten dan mengembalikan pembuat komponennya.
    local buildDashboard
    do
        local LP = Players.LocalPlayer
        local SF = CFG .. "/dashboard.json"
        local stats = {exec = 0, secs = 0}
        pcall(function()
            if isfile and isfile(SF) then
                local d = Http:JSONDecode(readfile(SF))
                if type(d) == "table" then stats.exec, stats.secs = tonumber(d.exec) or 0, tonumber(d.secs) or 0 end
            end
        end)
        stats.exec = stats.exec + 1
        local function saveStats() pcall(function() if writefile then writefile(SF, Http:JSONEncode(stats)) end end) end
        saveStats()

        local LV = {"Kitten", "Stray", "Alley Cat", "Tomcat", "Panther", "Lion", "Sphinx"} -- tangga rank bertema kucing; level 7+ tetap "Sphinx"
        local function lvStart(n) return 50 * n * (n - 1) end -- Lv2 mulai 100 XP, Lv3 300 XP, Lv4 600 XP ...
        local function lvInfo()
            local xp = stats.exec * 10 + math.floor(stats.secs / 60)
            local n = 1
            while lvStart(n + 1) <= xp do n = n + 1 end
            return xp, n
        end
        local function fmtT(s)
            s = math.floor(tonumber(s) or 0)
            if s >= 3600 then return math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m" end
            if s >= 60 then return math.floor(s / 60) .. "m " .. (s % 60) .. "s" end
            return s .. "s"
        end

        buildDashboard = function(p)
            local root, N = p.dL, 40
            local ord = -100 -- negatif: isi Dashboard selalu di atas komponen lain yang ditambahkan user
            local function nextO() ord = ord + 1 return ord end
            local function rowF(h) return new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = nextO()}, root) end
            local function card(parent, size, pos, ears) -- kartu semi-transparan (maskot latar tembus tipis); ears = true: telinga kucing di tepi atas
                pos = pos or UDim2.new()
                local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0}, parent)
                corner(f, 12)
                stroke(f, T.outline, 1, 0.9)
                new("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.el:Lerp(WHITE, 0.035), T.el:Lerp(T.bg, 0.3))}, f)
                if ears then
                    for _, side in ipairs({-1, 1}) do -- 2 segitiga kecil di atas kartu: belah ketupat dipotong wadah setinggi 7px
                        local ex = (side < 0) and UDim2.new(pos.X.Scale, pos.X.Offset + 16, pos.Y.Scale, pos.Y.Offset - 7)
                            or UDim2.new(pos.X.Scale + size.X.Scale, pos.X.Offset + size.X.Offset - 16, pos.Y.Scale, pos.Y.Offset - 7)
                        local hold = new("Frame", {AnchorPoint = Vector2.new((side < 0) and 0 or 1, 0), Position = ex, Size = UDim2.fromOffset(16, 7), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, parent)
                        local ear = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(11, 11), Rotation = 45,
                            BackgroundColor3 = T.el:Lerp(WHITE, 0.035), BackgroundTransparency = 0.12, BorderSizePixel = 0}, hold)
                        corner(ear, 2)
                        stroke(ear, T.outline, 1, 0.9)
                    end
                end
                return f
            end
            local function lb(parent, txt, x, y, w, h, o) -- label kecil; w boleh UDim2
                o = o or {}
                o.Text, o.Position = txt, UDim2.fromOffset(x, y)
                o.Size = (typeof(w) == "UDim2") and w or UDim2.fromOffset(w, h)
                return text(parent, o)
            end
            local function chip(parent, glyph, x, y) -- kotak ikon ungu tipis
                local b = new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 0.82, BorderSizePixel = 0}, parent)
                skin(b, "BackgroundColor3", "accent")
                corner(b, "full")
                local ic = mkIcon(b, glyph, 11, T.accentL, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
                themeFns[#themeFns + 1] = function() ic.tint(T.accentL, 0) end
                return b
            end
            local function pill(parent, txt, col, x, y, themed) -- badge kecil, mengembalikan x berikutnya
                local w = textW(txt, 9) + 24
                local f = new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 18), BackgroundColor3 = col, BackgroundTransparency = 0.78, BorderSizePixel = 0}, parent)
                corner(f, "full")
                local l = text(f, {Text = txt, Size = UDim2.fromScale(1, 1), TextXAlignment = XC, TextColor3 = col, W = 4, TextSize = 9, TextTruncate = NOTRUNC})
                if themed then skin(f, "BackgroundColor3", "accent") skin(l, "TextColor3", "accentL") end
                return x + w + 6
            end

            ---------------- BARIS 1: profil + rank (tema kucing) ----------------
            local r1 = rowF(124)
            local pc = card(r1, UDim2.new(0.54, -5, 1, 0), nil, true)
            local function wmCol(k) return T.el:Lerp(T.accent, k) end -- warna watermark: nyaris menyatu dengan kartu
            local wmPaw = mkIcon(pc, "paw", 96, wmCol(0.08), {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -4), Rotation = -16})
            local av = new("ImageLabel", {Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = T.field, BorderSizePixel = 0,
                Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(LP.UserId)}, pc)
            corner(av, "full")
            skin(stroke(av, T.accent, 2, 0.2), "Color", "accent")
            lb(pc, "WELCOME BACK", 78, 15, 140, 10, {W = 2, TextSize = 8, TextColor3 = T.faint})
            lb(pc, LP.DisplayName, 78, 27, 110, 18, {W = 3, TextSize = 14})
            do -- badge di samping nama: mahkota (role) + jejak kaki kucing (digambar dari Frame; emoji tidak tampil di font ini)
                local bxr = 78 + math.min(textW(LP.DisplayName, 14), 108) + 8
                mkIcon(pc, "crown", 14, T.warn, {Position = UDim2.fromOffset(bxr, 29)})
                local pw = mkIcon(pc, "paw", 13, T.accentL, {Position = UDim2.fromOffset(bxr + 19, 29)})
                themeFns[#themeFns + 1] = function() pw.tint(T.accentL, 0) end
            end
            lb(pc, "@" .. LP.Name, 78, 47, 150, 12, {W = 1, TextSize = 9, TextColor3 = T.faint})
            new("Frame", {Position = UDim2.fromOffset(14, 82), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 0.5, BorderSizePixel = 0}, pc)
            local bx = pill(pc, tostring(C.Role or "OWNER"):upper(), T.warn, 14, 92)
            bx = pill(pc, tostring(C.Version or "V1.0"), T.accent, bx, 92, true)
            pill(pc, tostring(C.Plan or "Lifetime"), Color3.fromRGB(110, 118, 255), bx, 92)

            -- kartu rank: lambang kepala kucing di tengah dial 32 garis (garis menyala = progres XP), badge level di bawah dial,
            -- nama rank + XP di kanan, tangga 7 jejak kaki (satu per rank)
            local lc = card(r1, UDim2.new(0.46, -5, 1, 0), UDim2.new(0.54, 5, 0, 0), true)
            local wmCat = mkIcon(lc, "cat", 70, wmCol(0.07), {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Rotation = 12})
            local DIAL_N, DCX, DCY, DR = 32, 52, 58, 36
            local ticks = {}
            for i = 1, DIAL_N do
                local ang = (i - 0.5) / DIAL_N * math.pi * 2
                local tk = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DCX + math.sin(ang) * DR, DCY - math.cos(ang) * DR), Size = UDim2.fromOffset(2.5, 7),
                    Rotation = math.deg(ang), BackgroundColor3 = T.outline, BorderSizePixel = 0}, lc)
                corner(tk, "full")
                ticks[i] = tk
            end
            local tile = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DCX, DCY), Size = UDim2.fromOffset(42, 42), BackgroundTransparency = 0.8, BorderSizePixel = 0}, lc)
            skin(tile, "BackgroundColor3", "accent")
            corner(tile, "full")
            skin(stroke(tile, T.accent, 1, 0.55), "Color", "accent")
            local catIc = mkIcon(tile, "cat", 24, T.accentL, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            themeFns[#themeFns + 1] = function() catIc.tint(T.accentL, 0) end
            local lvBadge = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(DCX, DCY + DR + 1), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = T.bg, BorderSizePixel = 0}, lc)
            corner(lvBadge, "full")
            skin(stroke(lvBadge, T.accent, 1.2, 0.2), "Color", "accent")
            local lvNum = text(lvBadge, {Text = "1", Size = UDim2.fromScale(1, 1), TextXAlignment = XC, W = 4, TextSize = 10, TextTruncate = NOTRUNC})
            lb(lc, "RANK", 104, 16, 90, 10, {W = 2, TextSize = 8, TextColor3 = T.faint})
            local rkName = lb(lc, "", 104, 27, UDim2.new(1, -112, 0, 20), nil, {W = 4, TextSize = 15, TextTruncate = NOTRUNC})
            local rkLv = lb(lc, "", 104, 48, UDim2.new(1, -112, 0, 12), nil, {W = 1, TextSize = 9, TextColor3 = T.faint})
            local lvR = lb(lc, "", 104, 63, UDim2.new(1, -112, 0, 12), nil, {W = 3, TextSize = 9, TextColor3 = T.mid, TextTruncate = NOTRUNC})
            local lvL = lb(lc, "", 104, 76, UDim2.new(1, -112, 0, 12), nil, {W = 1, TextSize = 9, TextColor3 = T.faint, TextTruncate = NOTRUNC})
            local lad = new("Frame", {Position = UDim2.fromOffset(110, 98), Size = UDim2.new(1, -128, 0, 12), BackgroundTransparency = 1, BorderSizePixel = 0}, lc)
            local paws = {}
            for i = 1, #LV do
                paws[i] = mkIcon(lad, "paw", 11, T.faint, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale((i - 1) / (#LV - 1), 0.5)})
            end
            local function updLevel()
                local xp, lv = lvInfo()
                local lo, hi = lvStart(lv), lvStart(lv + 1)
                local ri = math.min(lv, #LV)
                rkName.Text = LV[ri]
                rkLv.Text = "Level " .. lv
                lvNum.Text = tostring(lv)
                lvR.Text = xp .. " / " .. hi .. " XP"
                lvL.Text = (lv < #LV) and ("Next: " .. LV[lv + 1]) or ("Next: Level " .. (lv + 1))
                local lit = math.clamp(math.floor(math.clamp((xp - lo) / (hi - lo), 0, 1) * DIAL_N + 0.5), 1, DIAL_N)
                local off = T.outline:Lerp(T.faint, 0.15)
                for i = 1, DIAL_N do ticks[i].BackgroundColor3 = (i <= lit) and T.accentL or off end -- garis menyala = progres menuju level berikutnya
                local dimC = T.outline:Lerp(T.faint, 0.45)
                for i = 1, #LV do paws[i].tint(i == ri and WHITE or (i < ri and T.accentL or dimC), 0) end -- rank sekarang putih, yang sudah dilewati aksen
            end

            ---------------- BARIS 2: executions + time spent ----------------
            local r2 = rowF(70)
            local ec = card(r2, UDim2.new(0.34, -5, 1, 0))
            chip(ec, "paw", 12, 10)
            lb(ec, "Executions", 40, 10, UDim2.new(1, -44, 0, 22), nil, {W = 2, TextSize = 11})
            local exN = lb(ec, "0", 14, 36, UDim2.new(1, -20, 0, 28), nil, {W = 4, TextSize = 22, TextTruncate = NOTRUNC})
            local tc = card(r2, UDim2.new(0.66, -5, 1, 0), UDim2.new(0.34, 5, 0, 0))
            chip(tc, "gauge", 12, 10)
            lb(tc, "Time spent", 40, 10, 90, 22, {W = 2, TextSize = 11})
            lb(tc, "Total usage", 14, 40, 90, 12, {W = 1, TextSize = 9, TextColor3 = T.faint})
            local cnt = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.55, 0, 0, 46), BackgroundColor3 = T.bg:Lerp(T.field, 0.5), BorderSizePixel = 0}, tc)
            corner(cnt, 10)
            local cells = {}
            for i, nmv in ipairs({"DAY", "HOUR", "MIN", "SEC"}) do
                local cf = new("Frame", {Position = UDim2.fromScale((i - 1) / 4, 0), Size = UDim2.fromScale(0.25, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, cnt)
                local num = text(cf, {Text = "00", Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 20), TextXAlignment = XC, W = 4, TextSize = 15, TextTruncate = NOTRUNC})
                local tag = text(cf, {Text = nmv, Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, 0, 0, 10), TextXAlignment = XC, W = 2, TextSize = 7, TextColor3 = T.faint, TextTruncate = NOTRUNC})
                if i > 1 then new("Frame", {Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 1, 1, -16), BackgroundColor3 = T.outline, BorderSizePixel = 0}, cf) end
                if i == 4 then
                    skin(num, "TextColor3", "accentL")
                    skin(tag, "TextColor3", "accentL")
                    skin(new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 40), Size = UDim2.fromOffset(14, 2), BorderSizePixel = 0}, cf), "BackgroundColor3", "accent")
                end
                cells[i] = num
            end
            local function updTime()
                local s = stats.secs
                local v = {math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60), math.floor(s % 60)}
                for i = 1, 4 do cells[i].Text = ("%02d"):format(v[i]) end
            end

            ---------------- BARIS 3: performance ----------------
            local r3 = rowF(134)
            local pf = card(r3, UDim2.new(1, 0, 1, 0), nil, true)
            chip(pf, "activity", 12, 10)
            lb(pf, "Performance", 40, 10, 120, 22, {W = 2, TextSize = 11})
            lb(pf, "Current FPS", 14, 40, 100, 11, {W = 1, TextSize = 9, TextColor3 = T.faint})
            local fpsL = lb(pf, "-- fps", 14, 52, UDim2.new(0.38, -14, 0, 28), nil, {W = 4, TextSize = 21, TextTruncate = NOTRUNC})
            local function stat(y, tag)
                local f = new("Frame", {Position = UDim2.fromOffset(12, y), Size = UDim2.new(0.36, -12, 0, 21), BackgroundColor3 = T.field, BorderSizePixel = 0}, pf)
                corner(f, "full")
                local v = text(f, {Text = "--", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(0.6, -26, 1, 0), W = 3, TextSize = 9, TextTruncate = NOTRUNC})
                new("Frame", {Position = UDim2.new(0.6, 0, 0, 4), Size = UDim2.new(0, 1, 1, -8), BackgroundColor3 = T.outline, BorderSizePixel = 0}, f)
                local t = text(f, {Text = tag, Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1), TextXAlignment = XC, W = 3, TextSize = 8, TextTruncate = NOTRUNC})
                return f, v, t
            end
            local pingF, pingV, pingT = stat(86, "LIVE")
            local memF, memV, memT = stat(110, "MEM")
            skin(memT, "TextColor3", "accentL")
            local bars = {}
            for i = 1, 3 do -- ikon sinyal (3 batang)
                bars[i] = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(8 + (i - 1) * 4, 15), Size = UDim2.fromOffset(2, 3 + i * 2), BackgroundColor3 = T.ok, BorderSizePixel = 0}, pingF)
            end
            local mic = mkIcon(memF, "save", 11, T.accentL, {Position = UDim2.fromOffset(7, 5)})
            themeFns[#themeFns + 1] = function() mic.tint(T.accentL, 0) end

            local plot = new("Frame", {Position = UDim2.new(0.4, 0, 0, 14), Size = UDim2.new(0.6, -12, 0, 100), BackgroundColor3 = T.bg:Lerp(T.field, 0.5), BackgroundTransparency = 0, BorderSizePixel = 0, ClipsDescendants = true}, pf)
            corner(plot, 8) -- area grafik gelap (inset) seperti di video
            local ax = new("Frame", {Position = UDim2.new(0.4, 0, 0, 118), Size = UDim2.new(0.6, -12, 0, 11), BackgroundTransparency = 1, BorderSizePixel = 0}, pf)
            for i, s in ipairs({"20s", "15s", "10s", "5s", "Now"}) do
                local l = text(ax, {Text = s, AnchorPoint = Vector2.new((i == 1) and 0 or ((i == 5) and 1 or 0.5), 0), Position = UDim2.fromScale((i - 1) / 4, 0), Size = UDim2.fromOffset(30, 11),
                    TextXAlignment = (i == 1) and XL or ((i == 5) and XR or XC), W = (i == 5) and 3 or 1, TextSize = 8, TextColor3 = T.faint, TextTruncate = NOTRUNC})
                if i == 5 then skin(l, "TextColor3", "accentL") end
            end
            local fpsS, pingS, fills, segs, psegs = {}, {}, {}, {}, {}
            for i = 1, N do fpsS[i], pingS[i] = 60, 40 end
            local fadeSeq = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)})
            for i = 1, N do -- isi area di bawah garis FPS (gradien memudar ke bawah)
                local f = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), BorderSizePixel = 0}, plot)
                skin(f, "BackgroundColor3", "accent")
                new("UIGradient", {Rotation = 90, Transparency = fadeSeq}, f)
                fills[i] = f
            end
            for i = 1, N do psegs[i] = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.dim, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false}, plot) end
            for i = 1, N do segs[i] = skin(new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false}, plot), "BackgroundColor3", "accentL") end
            local function seg(f, x1, y1, x2, y2) -- garis dari dua titik (frame dirotasi)
                local dx, dy = x2 - x1, y2 - y1
                f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 2)
                f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
                f.Rotation = math.deg(math.atan2(dy, dx))
                f.Visible = true
            end
            local function norm(a, span) -- skala otomatis, 0 = atas, 1 = bawah
                local lo, hi = math.huge, -math.huge
                for _, v in ipairs(a) do lo, hi = math.min(lo, v), math.max(hi, v) end
                local sp, mid = math.max(hi - lo, span), (hi + lo) / 2
                return function(v) return 0.5 - (v - mid) / sp * 0.78 end
            end
            local function redraw()
                local s = math.max(rootScale.Scale, 0.01)
                local aw, ah = plot.AbsoluteSize.X / s, plot.AbsoluteSize.Y / s
                if aw < 20 then return end
                local step = aw / (N - 1)
                local fy, py = norm(fpsS, 30), norm(pingS, 40)
                local ox, oy, opy
                for i = 1, N do
                    local x, y, yp = (i - 1) * step, fy(fpsS[i]) * ah, py(pingS[i]) * ah
                    fills[i].Position = UDim2.fromOffset(x, y)
                    fills[i].Size = UDim2.fromOffset(step + 1, math.max(ah - y, 1))
                    if i > 1 then seg(segs[i], ox, oy, x, y) seg(psegs[i], ox, opy, x, yp) end
                    ox, oy, opy = x, y, yp
                end
            end
            -- hover grafik: garis vertikal + titik + tooltip "64 fps · 91 ms"
            local cursorL = new("Frame", {Size = UDim2.new(0, 1, 1, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false}, plot)
            skin(cursorL, "BackgroundColor3", "accentL")
            local dot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false}, plot)
            corner(dot, "full")
            local tip = text(plot, {Text = "", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), BackgroundTransparency = 0.1, BackgroundColor3 = T.bg, W = 2, TextSize = 9, TextTruncate = NOTRUNC, Visible = false, ZIndex = 3})
            corner(tip, 5)
            new("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, tip)
            plot.InputChanged:Connect(function(i)
                if i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
                local s = math.max(rootScale.Scale, 0.01)
                local aw, ah = plot.AbsoluteSize.X / s, plot.AbsoluteSize.Y / s
                if aw < 20 then return end
                local step = aw / (N - 1)
                local idx = math.clamp(math.floor((i.Position.X - plot.AbsolutePosition.X) / s / step + 0.5) + 1, 1, N)
                local x, y = (idx - 1) * step, norm(fpsS, 30)(fpsS[idx]) * ah
                cursorL.Position, cursorL.Visible = UDim2.fromOffset(x, 0), true
                dot.Position, dot.Visible = UDim2.fromOffset(x, y), true
                tip.Text = ("%d fps · %d ms"):format(fpsS[idx], pingS[idx])
                tip.Position = UDim2.fromOffset(math.clamp(x - 40, 2, math.max(aw - 96, 2)), 2)
                tip.Visible = true
            end)
            plot.MouseLeave:Connect(function() cursorL.Visible, dot.Visible, tip.Visible = false, false, false end)

            local Stats = game:GetService("Stats")
            local function getPing()
                local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                if ok and tonumber(v) then return v end
                ok, v = pcall(function() return LP:GetNetworkPing() * 1000 end)
                return (ok and tonumber(v)) or 0
            end
            local acc, frames, primed = 0, 0, false
            bind(RunService.Heartbeat, function(dt)
                acc, frames = acc + dt, frames + 1
                if acc < 0.5 then return end
                local fps, ping = math.floor(frames / acc + 0.5), math.floor(getPing() + 0.5)
                acc, frames = 0, 0
                if not primed then
                    primed = true
                    for i = 1, N do fpsS[i], pingS[i] = fps, ping end
                else
                    table.remove(fpsS, 1)
                    table.remove(pingS, 1)
                    fpsS[N], pingS[N] = fps, ping
                end
                fpsL.Text = fps .. " fps"
                pingV.Text = ping .. " ms"
                local q = (ping < 120) and T.ok or ((ping < 250) and T.warn or T.bad)
                pingT.TextColor3 = q
                for _, b in ipairs(bars) do b.BackgroundColor3 = q end
                local ok, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
                memV.Text = (ok and math.floor(mem + 0.5) or 0) .. " MB"
                if p.frame.Visible then pcall(redraw) end
            end)

            ---------------- BARIS 4: now playing + info ----------------
            local r4 = rowF(100)
            local np = card(r4, UDim2.new(0.5, -5, 1, 0), nil, true)
            local gi = new("ImageLabel", {Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = T.field, BorderSizePixel = 0,
                Image = ("rbxthumb://type=GameIcon&id=%d&w=150&h=150"):format(game.GameId)}, np)
            corner(gi, 8)
            lb(np, "NOW PLAYING", 60, 11, 100, 10, {W = 2, TextSize = 8, TextColor3 = T.faint})
            local gname = lb(np, game.Name, 60, 23, UDim2.new(1, -108, 0, 16), nil, {W = 3, TextSize = 12})
            local live = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(60 + textW(game.Name, 12) + 6, 31), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = T.ok, BorderSizePixel = 0}, np)
            corner(live, "full")
            local ob = new("TextButton", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = T.field, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, np)
            corner(ob, "full")
            local oi = mkIcon(ob, "play", 8, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = -45})
            ob.MouseEnter:Connect(function() play(ob, {BackgroundColor3 = T.hover}, 0.15) oi.tint(T.text, 0.15) end)
            ob.MouseLeave:Connect(function() play(ob, {BackgroundColor3 = T.field}, 0.15) oi.tint(T.mid, 0.15) end)
            ob.MouseButton1Click:Connect(function()
                copy("https://www.roblox.com/games/" .. game.PlaceId)
                Window.Notify("Copied", "Game link copied", T.accent, 2)
            end)
            new("Frame", {Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 0.4, BorderSizePixel = 0}, np)
            chip(np, "user", 12, 70)
            lb(np, "Players online", 40, 70, 100, 22, {W = 1, TextSize = 10, TextColor3 = T.faint})
            local plN = lb(np, "0", 0, 70, UDim2.new(1, -14, 0, 22), nil, {W = 3, TextSize = 11, TextXAlignment = XR})
            local infoV = {}
            for i, d in ipairs({{">_", "Executor"}, {"target", "Region"}, {"gauge", "Time"}}) do
                local c = card(r4, UDim2.new(0.5, -5, 0, 30), UDim2.new(0.5, 5, 0, (i - 1) * 35))
                chip(c, d[1], 8, 4)
                lb(c, d[2], 36, 0, 80, 30, {W = 1, TextSize = 10, TextColor3 = T.faint})
                infoV[i] = lb(c, "--", 0, 0, UDim2.new(1, -12, 1, 0), nil, {W = 3, TextSize = 11, TextXAlignment = XR})
            end
            local exName = "Unknown"
            pcall(function() exName = tostring((identifyexecutor or getexecutorname)()) end)
            infoV[1].Text = exName
            task.spawn(function()
                local ok, rg = pcall(function() return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(LP) end)
                infoV[2].Text = ok and tostring(rg) or "--"
            end)
            task.spawn(function()
                local ok, inf = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
                if ok and type(inf) == "table" and inf.Name then
                    gname.Text = inf.Name
                    live.Position = UDim2.fromOffset(60 + math.min(textW(inf.Name, 12), gname.AbsoluteSize.X / math.max(rootScale.Scale, 0.01)) + 6, 31)
                end
            end)

            ---------------- BARIS 4b: Join Small Server (cari server game ini yang paling sepi + ping rendah) ----------------
            do
                local PAGES, MIN_FPS = 6, 55 -- PAGES = maks halaman server (x100) | MIN_FPS = fps server minimal, tanpa data fps dianggap lolos | ping dari API sengaja tidak dipakai (itu ping pemain lain, bukan ping kamu ke server itu)
                local TeleportService = game:GetService("TeleportService")
                local httpReq = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
                local tried, busy = {}, false -- tried = server yang sudah pernah dicoba, supaya klik berikutnya pindah ke kandidat lain

                local function httpGet(url)
                    local ok, body = pcall(function() return game:HttpGet(url) end)
                    if ok and type(body) == "string" and body ~= "" then return body end
                    if httpReq then
                        local ok2, res = pcall(httpReq, {Url = url, Method = "GET"})
                        if ok2 and type(res) == "table" and res.Body and (res.StatusCode or 200) == 200 then return res.Body end
                    end
                end

                local sr = rowF(46)
                local c = card(sr, UDim2.fromScale(1, 1))
                c.ClipsDescendants = true
                local cst = c:FindFirstChildOfClass("UIStroke")
                chip(c, "search", 12, 12)
                lb(c, "Join Small Server", 44, 7, UDim2.new(1, -90, 0, 16), nil, {W = 3, TextSize = 12})
                local status = lb(c, "Emptiest server with good FPS", 44, 24, UDim2.new(1, -90, 0, 12), nil, {W = 1, TextSize = 9, TextColor3 = T.faint})
                local goB = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = T.field, BorderSizePixel = 0}, c)
                corner(goB, "full")
                mkIcon(goB, "play", 8, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
                local function setStatus(s, col) status.Text, status.TextColor3 = s, col or T.faint end

                -- ambil server Public game ini (urut paling sedikit pemain), pilih yang paling sepi dengan fps bagus; seri diacak supaya tiap klik dapat server berbeda
                local function findServer()
                    local base = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId)
                    local best, bestScore, cursor
                    for page = 1, PAGES do
                        setStatus(("Searching servers... (%d/%d)"):format(page, PAGES), T.mid)
                        local body = httpGet(base .. (cursor and ("&cursor=" .. cursor) or ""))
                        if not body then break end
                        local ok, res = pcall(function() return Http:JSONDecode(body) end)
                        if not (ok and type(res) == "table" and type(res.data) == "table") then break end
                        for _, s in ipairs(res.data) do
                            local pl, mx = tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 0
                            if s.id ~= game.JobId and pl < mx and (tonumber(s.fps) or 60) >= MIN_FPS and not tried[s.id] then
                                local score = pl + math.random()
                                if not bestScore or score < bestScore then best, bestScore = s, score end
                            end
                        end
                        cursor = res.nextPageCursor
                        if best or type(cursor) ~= "string" then break end -- sudah ada yang lolos / halaman habis
                        task.wait(0.4) -- jeda kecil supaya tidak kena rate limit
                    end
                    return best
                end

                local function joinSmall()
                    if busy then return end
                    if game.PrivateServerId ~= "" then
                        setStatus("Private server, can't search", T.bad)
                        Window.Notify("Join Small Server", "This is a private server", T.bad, 3)
                        return
                    end
                    busy = true
                    task.spawn(function()
                        local best = findServer()
                        if not best then
                            busy = false
                            setStatus(("No server ≥%dfps found, tap to retry"):format(MIN_FPS), T.bad)
                            Window.Notify("Join Small Server", ("No server with ≥%d fps found"):format(MIN_FPS), T.bad, 3)
                            return
                        end
                        tried[best.id] = true
                        local fps = tonumber(best.fps)
                        local info = ("%d/%d players%s"):format(best.playing, best.maxPlayers, fps and (" · " .. math.floor(fps + 0.5) .. " fps") or "")
                        setStatus("Joining " .. info, T.ok)
                        Window.Notify("Join Small Server", info, T.ok, 3)
                        local ok, err = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, LP) end)
                        if ok then
                            task.delay(10, function() busy = false end)
                        else
                            busy = false
                            setStatus("Teleport failed, tap to retry", T.bad)
                            Window.Notify("Join Small Server", tostring(err), T.bad, 4)
                        end
                    end)
                end
                bind(TeleportService.TeleportInitFailed, function(plr, _, msg)
                    if plr ~= LP or not busy then return end
                    busy = false
                    setStatus("Teleport failed: " .. tostring(msg), T.bad)
                end)

                local hit = new("TextButton", {Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, c)
                local hov = false
                local function rest()
                    play(c, {BackgroundColor3 = hov and T.hover or T.el}, 0.2)
                    if cst then play(cst, {Color = hov and T.accent or T.outline, Transparency = hov and 0.45 or 0.4}, 0.2) end
                end
                hit.MouseEnter:Connect(function() hov = true rest() end)
                hit.MouseLeave:Connect(function() hov = false rest() end)
                hit.MouseButton1Click:Connect(function()
                    ripple(c, 220)
                    joinSmall()
                end)
            end

            -- Papan peringkat & changelog sudah dihapus. Fungsi lama dibiarkan kosong supaya script yang masih memanggilnya tidak error.
            function Window:SetLeaderboard() end
            function Window:SetChangelogs() end

            ---------------- isi awal + pembaruan berkala ----------------
            themeFns[#themeFns + 1] = function() wmPaw.tint(wmCol(0.08), 0) wmCat.tint(wmCol(0.07), 0) updLevel() end
            exN.Text = tostring(stats.exec)
            plN.Text = tostring(#Players:GetPlayers())
            infoV[3].Text = os.date("%H:%M:%S")
            updLevel()
            updTime()
            task.spawn(function()
                local n = 0
                while gui.Parent do
                    task.wait(1)
                    n = n + 1
                    stats.secs = stats.secs + 1
                    updTime()
                    infoV[3].Text = os.date("%H:%M:%S")
                    if n % 5 == 0 then plN.Text = tostring(#Players:GetPlayers()) end
                    if n % 10 == 0 then
                        updLevel()
                    end
                    if n % 15 == 0 then saveStats() end
                end
                saveStats()
            end)
        end
        Window._buildChat = function(p) -- isi tab "Chatting" (tab sendiri di bawah Dashboard)
            local root = p.dL
            local function lb(parent, txt, x, y, w, h, o) -- label kecil; w boleh UDim2
                o = o or {}
                o.Text, o.Position = txt, UDim2.fromOffset(x, y)
                o.Size = (typeof(w) == "UDim2") and w or UDim2.fromOffset(w, h)
                return text(parent, o)
            end
            local function card(parent, size, pos, ears) -- kartu semi-transparan (maskot latar tembus tipis); ears = true: telinga kucing di tepi atas
                pos = pos or UDim2.new()
                local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0}, parent)
                corner(f, 12)
                stroke(f, T.outline, 1, 0.9)
                new("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.el:Lerp(WHITE, 0.035), T.el:Lerp(T.bg, 0.3))}, f)
                if ears then
                    for _, side in ipairs({-1, 1}) do -- 2 segitiga kecil di atas kartu: belah ketupat dipotong wadah setinggi 7px
                        local ex = (side < 0) and UDim2.new(pos.X.Scale, pos.X.Offset + 16, pos.Y.Scale, pos.Y.Offset - 7)
                            or UDim2.new(pos.X.Scale + size.X.Scale, pos.X.Offset + size.X.Offset - 16, pos.Y.Scale, pos.Y.Offset - 7)
                        local hold = new("Frame", {AnchorPoint = Vector2.new((side < 0) and 0 or 1, 0), Position = ex, Size = UDim2.fromOffset(16, 7), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, parent)
                        local ear = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(11, 11), Rotation = 45,
                            BackgroundColor3 = T.el:Lerp(WHITE, 0.035), BackgroundTransparency = 0.12, BorderSizePixel = 0}, hold)
                        corner(ear, 2)
                        stroke(ear, T.outline, 1, 0.9)
                    end
                end
                return f
            end
            local function chip(parent, glyph, x, y) -- kotak ikon tipis
                local b = new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 0.82, BorderSizePixel = 0}, parent)
                skin(b, "BackgroundColor3", "accent")
                corner(b, "full")
                local ic = mkIcon(b, glyph, 11, T.accentL, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
                themeFns[#themeFns + 1] = function() ic.tint(T.accentL, 0) end
                return b
            end

            ---------------- CHAT (Firebase Realtime Database, tanpa batas karakter) ----------------
            -- Setup 1x: console.firebase.google.com > buat project > Build > Realtime Database > Create > Rules jadi
            --   { "rules": { ".read": true, ".write": true } }  lalu Publish. Copy URL database ke CHAT_URL / C.ChatUrl. Selesai.
            do
                local NAME = LP.DisplayName -- hanya display name. Mau username? ganti jadi LP.Name
                local base = (tostring(C.ChatUrl or CHAT_URL or ""):gsub("/+$", ""))
                local httpReq = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
                local cv = root
                local msgCol = Color3.fromRGB(214, 214, 224)

                -- kepala: judul + status online
                local head = card(cv, UDim2.new(1, 0, 0, 46))
                head.LayoutOrder = 1
                chip(head, "message", 12, 12)
                lb(head, "Global chat", 42, 8, 160, 16, {W = 3, TextSize = 12})
                lb(head, "Talk with other users", 42, 25, 200, 12, {W = 1, TextSize = 9, TextColor3 = T.faint})
                local opill = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(88, 22), BackgroundColor3 = T.field, BorderSizePixel = 0}, head)
                corner(opill, "full")
                local onlDot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = T.ok, BorderSizePixel = 0}, opill)
                corner(onlDot, "full")
                local onl = text(opill, {Text = "0 online", Position = UDim2.fromOffset(21, 0), Size = UDim2.new(1, -25, 1, 0), W = 3, TextSize = 9, TextColor3 = T.mid, TextTruncate = NOTRUNC})

                local area = new("Frame", {Size = UDim2.new(1, 0, 0, 300), BackgroundColor3 = T.field, BackgroundTransparency = 0.45, BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = 3}, cv)
                corner(area, 12)
                stroke(area, T.outline, 1, 0.9)
                local function fit() -- tinggi area pesan mengikuti tinggi halaman
                    local h = p.frame.AbsoluteSize.Y
                    if h > 0 then area.Size = UDim2.new(1, 0, 0, math.clamp(h - 185, 180, 560)) end
                end
                fit()
                p.frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
                local scr = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, area)
                skin(scr, "ScrollBarImageColor3", "accent")
                new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder}, scr)
                new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4)}, scr)
                local note = text(area, {Text = "", Position = UDim2.new(0, 12, 0.5, 14), Size = UDim2.new(1, -24, 0, 44), TextXAlignment = XC, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, W = 1, TextSize = 10,
                    TextColor3 = T.faint, TextTruncate = NOTRUNC})
                local pawE = mkIcon(area, "paw", 30, T.outline:Lerp(T.faint, 0.35), {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, 8)})
                themeFns[#themeFns + 1] = function() pawE.tint(T.outline:Lerp(T.faint, 0.35), 0) end

                -- input
                local tray = new("Frame", {Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, LayoutOrder = 4}, cv)
                new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, tray)
                local ibar = new("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = T.field, BorderSizePixel = 0, LayoutOrder = 5}, cv)
                corner(ibar, 8)
                local emo = new("TextButton", {Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0}, ibar)
                mkIcon(emo, "smile", 16, T.mid, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
                local box = new("TextBox", {Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -86, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", PlaceholderText = "Message the community...",
                    PlaceholderColor3 = T.faint, TextColor3 = T.text, FontFace = FONT[1], TextSize = 11, TextXAlignment = XL, ClearTextOnFocus = false, ClipsDescendants = true}, ibar)
                local sendB = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(30, 26), AutoButtonColor = false, Text = "", BorderSizePixel = 0}, ibar)
                skin(sendB, "BackgroundColor3", "accent")
                corner(sendB, 8)
                mkIcon(sendB, "send", 13, Color3.fromRGB(14, 14, 18), {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
                for i, e in ipairs({"😀", "😂", "😍", "😎", "😭", "😡", "👍", "🔥", "❤️", "🙏"}) do
                    local b = new("TextButton", {Size = UDim2.fromOffset(26, 26), BackgroundColor3 = T.field, AutoButtonColor = false, Text = e, FontFace = FONT[2], TextSize = 14, BorderSizePixel = 0, LayoutOrder = i}, tray)
                    corner(b, 7)
                    b.MouseButton1Click:Connect(function() box.Text = box.Text .. e end)
                end
                emo.MouseButton1Click:Connect(function() tray.Visible = not tray.Visible end)

                -- http ke Firebase (REST): hasilnya true, data  / nil kalau gagal
                local function fb(method, path, body)
                    if base == "" or not httpReq then return nil end
                    local ok, res = pcall(httpReq, {Url = base .. "/" .. path, Method = method, Headers = {["Content-Type"] = "application/json"}, Body = body ~= nil and Http:JSONEncode(body) or nil})
                    if not ok or type(res) ~= "table" then return nil end
                    local sc = tonumber(res.StatusCode) or 0
                    if sc < 200 or sc >= 300 then return nil end
                    local ok2, d = pcall(function() return Http:JSONDecode(res.Body) end)
                    return true, ok2 and d or nil
                end

                -- render pesan
                local msgs, seen, lastKey, busy, seq, onlineN = {}, {}, nil, false, 0, 0
                local function clock(ms) return os.date("%H:%M", math.floor((tonumber(ms) or 0) / 1000)) end
                local function chunks(s, n) -- potong teks super panjang jadi beberapa label (aman buat batas render Roblox), tidak ada pesan yang dipotong/dibuang
                    local out, i = {}, 1
                    while i <= #s do
                        local j = i + n
                        if j <= #s then while j > i and (s:byte(j) or 0) >= 0x80 and (s:byte(j) or 0) < 0xC0 do j = j - 1 end end
                        out[#out + 1] = s:sub(i, j - 1)
                        i = j
                    end
                    if #out == 0 then out[1] = "" end
                    return out
                end
                local function addRow(m, prev)
                    local me = m.u == LP.UserId
                    local cont = prev ~= nil and prev.u == m.u and (m.t - prev.t) < 300000
                    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.accent, BackgroundTransparency = me and 0.9 or 1, BorderSizePixel = 0, LayoutOrder = m.i}, scr)
                    if not cont then
                        local a = new("ImageLabel", {Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = T.outline, BorderSizePixel = 0,
                            Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=60&h=60"):format(m.u)}, row)
                        corner(a, "full")
                    end
                    local body = new("Frame", {Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -58, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, row)
                    new("UIPadding", {PaddingTop = UDim.new(0, cont and 1 or 6), PaddingBottom = UDim.new(0, cont and 3 or 6)}, body)
                    new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, body)
                    if not cont then
                        local top = new("Frame", {Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = 0}, body)
                        text(top, {Text = m.n, Size = UDim2.new(1, -44, 1, 0), W = 3, TextSize = 11, TextColor3 = me and T.accentL or T.text})
                        text(top, {Text = clock(m.t), Size = UDim2.fromScale(1, 1), TextXAlignment = XR, W = 1, TextSize = 9, TextColor3 = T.faint, TextTruncate = NOTRUNC})
                    end
                    for i, part in ipairs(chunks(m.m, 4000)) do
                        text(body, {Text = part, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
                            W = 1, TextSize = 11, TextColor3 = msgCol, TextTruncate = NOTRUNC, LayoutOrder = i})
                    end
                end
                local function toBottom()
                    task.wait() task.wait()
                    scr.CanvasPosition = Vector2.new(0, math.max(0, scr.AbsoluteCanvasSize.Y - scr.AbsoluteWindowSize.Y))
                end
                local function rebuild()
                    local y = scr.CanvasPosition
                    for _, c in ipairs(scr:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
                    local old = msgs
                    msgs = {}
                    for _, m in ipairs(old) do addRow(m, msgs[#msgs]) msgs[#msgs + 1] = m end
                    task.defer(function() scr.CanvasPosition = y end)
                end
                local function refreshNote()
                    if base == "" then note.Text = "Chat belum aktif.\nIsi CHAT_URL / C.ChatUrl dengan URL Firebase Realtime Database kamu."
                    elseif not httpReq then note.Text = "Executor kamu tidak support request()."
                    elseif #msgs == 0 then note.Text = "Belum ada pesan. Jadi yang pertama!"
                    end
                    note.Visible = #msgs == 0
                    pawE.inst.Visible = note.Visible
                end
                local function push(list) -- list sudah urut dari lama ke baru
                    local near = scr.CanvasPosition.Y + scr.AbsoluteWindowSize.Y >= scr.AbsoluteCanvasSize.Y - 30
                    for _, m in ipairs(list) do
                        seq = seq + 1
                        m.i = seq
                        addRow(m, msgs[#msgs])
                        msgs[#msgs + 1] = m
                    end
                    if #msgs > 300 then msgs = table.move(msgs, #msgs - 149, #msgs, 1, {}) rebuild() end
                    refreshNote()
                    if near then task.spawn(toBottom) end
                end
                local function setStatus(ok)
                    onlDot.BackgroundColor3 = ok and T.ok or T.bad
                    onl.Text = ok and (onlineN .. " online") or "offline"
                end

                -- ambil pesan baru (cuma yang setelah key terakhir, jadi hemat kuota)
                local function poll()
                    if busy or base == "" or not httpReq then return end
                    busy = true
                    local path = lastKey and ('chat.json?orderBy=%22%24key%22&startAt=%22' .. Http:UrlEncode(lastKey) .. '%22') or 'chat.json?orderBy=%22%24key%22&limitToLast=50'
                    local ok, data = fb("GET", path)
                    busy = false
                    setStatus(ok)
                    if not ok then return end
                    local list = {}
                    if type(data) == "table" then
                        for k, v in pairs(data) do
                            if not seen[k] and type(v) == "table" and v.m ~= nil then
                                list[#list + 1] = {k = k, u = tonumber(v.u) or 0, n = tostring(v.n or "?"), m = tostring(v.m), t = tonumber(v.t) or 0}
                            end
                            seen[k] = true
                            if not lastKey or k > lastKey then lastKey = k end
                        end
                    end
                    table.sort(list, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.k < b.k end)
                    if #list > 0 then push(list) else refreshNote() end
                end

                -- online counter: tiap pemain nulis "denyut" tiap 20 dtk, yang denyutnya < 50 dtk lalu dihitung online
                local function beat() fb("PUT", "presence/" .. LP.UserId .. ".json", {t = os.time()}) end
                local function countOn()
                    local ok, d = fb("GET", "presence.json")
                    if not (ok and type(d) == "table") then return end
                    local n, now = 0, os.time()
                    for _, v in pairs(d) do if type(v) == "table" and now - (tonumber(v.t) or 0) < 50 then n = n + 1 end end
                    onlineN = math.max(n, 1)
                    setStatus(true)
                end

                local function send()
                    local msg = box.Text
                    if not msg:find("%S") or base == "" or not httpReq then return end
                    box.Text = ""
                    task.spawn(function()
                        local ok = fb("POST", "chat.json", {u = LP.UserId, n = NAME, m = msg, t = {[".sv"] = "timestamp"}})
                        if ok then poll() else
                            setStatus(false)
                            if box.Text == "" then box.Text = msg end
                        end
                    end)
                end
                sendB.MouseButton1Click:Connect(send)
                box.FocusLost:Connect(function(enter) if enter then send() task.defer(function() box:CaptureFocus() end) end end)

                p.frame:GetPropertyChangedSignal("Visible"):Connect(function() -- tab Chatting dibuka: segarkan online + pesan, lompat ke bawah
                    if p.frame.Visible then task.spawn(function() task.spawn(countOn) poll() toBottom() end) end
                end)
                themeFns[#themeFns + 1] = rebuild
                refreshNote()
                if base ~= "" and httpReq then
                    task.spawn(function()
                        local n = 0
                        while gui.Parent do
                            if n % 20 == 0 then task.spawn(beat) end
                            if p.frame.Visible then
                                if n % 2 == 0 then task.spawn(poll) end
                                if n % 10 == 0 then task.spawn(countOn) end
                            end
                            n = n + 1
                            task.wait(1)
                        end
                        fb("DELETE", "presence/" .. LP.UserId .. ".json")
                    end)
                end
            end
        end
    end

    local dashGroup -- nama grup Dashboard otomatis (diisi setelah cek support game)
    local function addTab(gname, c)
        c = (type(c) == "table") and c or {Title = tostring(c)}
        local title = tostring(c.Title or c.Name or "Tab")
        local dash = title:lower() == "dashboard"
        if dash and Window.Dashboard then return Window.Dashboard end -- sudah ada otomatis, jangan dobel
        local p = createPage(gname, title, c.Icon, dash and "Your stats, rank and performance" or (c.Subtitle or c.Desc), dash and 1 or c.Columns)
        Window.Tabs[p.key] = p
        if dash then buildDashboard(p) end
        if c.Chat then Window._buildChat(p) end
        if cur == nil or dash then go(p.key) end
        return p.K
    end
    function Window:Group(c)
        if type(c) ~= "table" then c = {Title = tostring(c)} end
        local gname = tostring(c.Title or c.Name or "Menu")
        if dashGroup and gname:lower() == "dashboard" then gname = dashGroup end -- kode lama: Group "Dashboard" ikut masuk grup otomatis
        createGroup(gname, c.Icon)
        local G = {}
        function G:Tab(tc) return addTab(gname, tc) end
        G.CreateTab = function(self, tc) tc = tc or {} return addTab(gname, {Title = tc.Name or tc.Title, Icon = tc.Icon, Subtitle = tc.Subtitle, Columns = tc.Columns}) end
        return G
    end
    -- gaya lama (tanpa grup): halaman masuk ke grup "Menu" (atau c.Group)
    function Window:Tab(c)
        c = (type(c) == "table") and c or {Title = tostring(c)}
        if Window.Dashboard and tostring(c.Title or c.Name or ""):lower() == "dashboard" then return Window.Dashboard end
        local gname = tostring(c.Group or "Menu")
        if not groups[gname] then createGroup(gname, c.GroupIcon or ((gname == "Menu") and "grid" or nil)) end
        return addTab(gname, c)
    end
    function Window:CreateTab(c) c = c or {} return Window:Tab({Title = c.Name or c.Title, Icon = c.Icon, Group = c.Group, Subtitle = c.Subtitle}) end

    -- kontrol window: tombol kosong di video, jadi tutup lewat pill / tombol menu
    bind(UIS.InputBegan, function(i, gp)
        if binding or gp then return end
        if i.KeyCode == toggleKey then toggleWin() end
    end)
    bind(gui:GetPropertyChangedSignal("AbsoluteSize"), applyScale)
    applyScale()

    -- support game
    local supported, kickOnFail = C.SupportedGames, C.KickIfNotSupported
    if kickOnFail == nil then kickOnFail = true end
    local isSupported = true
    if supported and #supported > 0 then
        isSupported = false
        for _, id in ipairs(supported) do if id == placeId or id == gameId then isSupported = true break end end
    end
    Window.IsSupported = isSupported
    if not isSupported then
        launcher.Visible = false
        notify("Game not supported", "Place ID " .. tostring(placeId), T.bad, 5)
        task.delay(5, function()
            if kickOnFail then pcall(function() pl:Kick("NOT SUPPORTED - " .. LOGONAME .. "\n" .. placeId) end) end
        end)
        local function dummy()
            local d = {}
            return setmetatable(d, {__index = function() return function() return d end end})
        end
        function Window:Tab() return dummy() end
        function Window:Group() return dummy() end
        function Window:Panel() return dummy() end
        Window.CreateTab = Window.Tab
        return Window
    end

    -- DASHBOARD OTOMATIS: grup "Loaded" > tab "Dashboard", dibuat langsung di sini (pertama di sidebar, jadi halaman awal).
    -- Tidak perlu Window:Group / :Tab dari script kamu. Isi tambahan: Window.Dashboard:Accordion({...}), dst.
    -- SELALU AKTIF: tidak ada opsi untuk mematikan (AutoDashboard / Dashboard = false diabaikan), tidak perlu di-set true.
    dashGroup = tostring(C.DashboardGroup or "Loaded")
    do
        local dg = Window:Group({Title = dashGroup, Icon = "grid"})
        Window.Dashboard = dg:Tab({Title = "Dashboard", Icon = "grid"})
        Window.Chat = dg:Tab({Title = "Chatting", Icon = "message", Subtitle = "Talk with other users", Columns = 1, Chat = true}) -- tab sendiri, tepat di bawah Dashboard
    end

    ------------------------------------------------------------------
    -- PANEL SAMPING glassmorphism (ala iOS "Slide Over"): kaca bergradien yang melayang 10px dari tepi layar.
    -- Lapisan dari belakang: kaca bergradien > aurora aksen > butiran frost > kilap atas > isi > tepi kaca bercahaya.
    -- Handle = pil kaca tipis. Tap = buka / tutup, tarik handle atau header = geser (kibas cepat = langsung buka / tutup).
    -- Opsi: Title, Subtitle, Width (300), Glass (0.34 = tingkat bening kaca, 0.05 - 0.75), OpenDrag ("Left" / "Right"),
    --       GripY (0.5), Open, Callback(isOpen). Baris komponen di dalam panel ikut jadi kaca (ctx.glass).
    ------------------------------------------------------------------
    function Window:Panel(o)
        o = o or {}
        local COMPACT = 0.76 -- Width (default 300) diperkecil jadi ~228px. Naikkan kalau mau lebih lebar
        local function calcW(w) return math.clamp(math.floor((tonumber(w) or 300) * COMPACT + 0.5), 190, 400) end
        local W = calcW(o.Width)
        local GL = math.clamp(tonumber(o.Glass) or 0.34, 0.05, 0.75)
        local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
        local HZ, HH = UIS.TouchEnabled and 26 or 18, UIS.TouchEnabled and 120 or 92 -- zona sentuh handle (lebar, tinggi)
        local M, HEADP, RAD = 10, 48, 20 -- jarak panel ke tepi layar, tinggi header, radius sudut
        local PADT, PADB, FOOT = 10, 12, 8 -- padding isi atas / bawah, jarak viewport ke tepi bawah (supaya baris tidak keluar dari sudut membulat)
        local dockL = tostring(o.OpenDrag or "Left"):lower() == "right"
        local AX = dockL and 0 or 1
        local isP, destroyed, prog = false, false, 0
        local hovering, pressing = false, false
        local title0 = tostring(o.Title or "Panel")
        local minH = 130
        local function kp(t, v) return NumberSequenceKeypoint.new(t, math.clamp(v, 0, 1)) end
        local function ck(t, c) return ColorSequenceKeypoint.new(t, c) end
        local function ns(...) return NumberSequence.new({...}) end

        -- holder: nempel di tengah layar (vertikal), tinggi diatur fit() mengikuti isi
        local holder = new("Frame", {Name = "SPHINX_Panel", AnchorPoint = Vector2.new(AX, 0.5), Size = UDim2.fromOffset(W + HZ, 200), BackgroundTransparency = 1, ZIndex = 60}, root)
        local function pos(p)
            local x = (1 - p) * W - p * M
            return UDim2.new(AX, dockL and -x or x, 0.5, 0)
        end
        holder.Position = pos(0)

        ------------------------------------------------------------------
        -- HANDLE: pil kaca tipis + dua lapis cahaya aksen. Ukuran & kecerahan berubah menurut keadaan
        ------------------------------------------------------------------
        local gy = math.clamp(tonumber(o.GripY) or 0.5, 0.12, 0.88)
        local grip = new("TextButton", {Name = "Handle", AnchorPoint = Vector2.new(1 - AX, gy), Position = UDim2.new(1 - AX, 0, gy, 0), Size = UDim2.fromOffset(HZ, HH),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, Active = true, ZIndex = 5}, holder)
        local function halo(extra, tr)
            local h = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5 + extra, 46 + extra),
                BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = 6}, grip)
            skin(h, "BackgroundColor3", "accent")
            corner(h, "full")
            return h
        end
        local halo1, halo2 = halo(14, 0.93), halo(7, 0.85)
        local pill = new("Frame", {Name = "Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 46),
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 7}, grip)
        corner(pill, "full")
        local pillG = new("UIGradient", {Rotation = 90}, pill)
        stroke(pill, WHITE, 1, 0.6)

        local PS = { -- keadaan handle: lebar, tinggi, transparansi pil, transparansi dua lapis cahaya
            closed = {w = 5, h = 46, pt = 0.05, t1 = 0.93, t2 = 0.85},
            open = {w = 5, h = 30, pt = 0.4, t1 = 1, t2 = 1},
            hover = {w = 6, h = 56, pt = 0, t1 = 0.86, t2 = 0.72},
            press = {w = 7, h = 62, pt = 0, t1 = 0.8, t2 = 0.64},
        }
        local function pillFx()
            local s = (pressing and PS.press) or (hovering and PS.hover) or (isP and PS.open) or PS.closed
            play(pill, {Size = UDim2.fromOffset(s.w, s.h), BackgroundTransparency = s.pt}, 0.25)
            play(halo1, {Size = UDim2.fromOffset(s.w + 14, s.h + 14), BackgroundTransparency = s.t1}, 0.25)
            play(halo2, {Size = UDim2.fromOffset(s.w + 7, s.h + 7), BackgroundTransparency = s.t2}, 0.25)
        end
        if not touchOnly then
            grip.MouseEnter:Connect(function() hovering = true pillFx() end)
            grip.MouseLeave:Connect(function() hovering = false pillFx() end)
        end

        ------------------------------------------------------------------
        -- BODY: kaca bergradien (warna + tingkat bening ikut diagonal) + aurora aksen + frost + kilap + tepi kaca bercahaya
        -- Catatan: sudut membulat TIDAK otomatis memotong anak-anaknya, jadi setiap lapisan penuh diberi corner sendiri.
        ------------------------------------------------------------------
        local bh = new("Frame", {Name = "BodyHolder", AnchorPoint = Vector2.new(AX, 0), Position = UDim2.new(AX, 0, 0, 0), Size = UDim2.new(0, W, 1, 0), BackgroundTransparency = 1}, holder)
        local aura = new("ImageLabel", {Name = "Aura", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 80, 1, 80), BackgroundTransparency = 1,
            Image = "rbxassetid://6015897843", ImageTransparency = 1, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), ZIndex = 0}, bh)
        skin(aura, "ImageColor3", "accent") -- cahaya ambient di sekeliling panel saat terbuka
        local psh = shadow(bh)
        psh.Size = UDim2.new(1, 44, 1, 44)
        psh.ImageTransparency = 1
        local body = new("Frame", {Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, ClipsDescendants = true}, bh)
        corner(body, RAD)
        local bgG = new("UIGradient", {Rotation = 55, Transparency = ns(kp(0, GL + 0.1), kp(0.5, GL + 0.02), kp(1, GL - 0.06))}, body)
        local rimG = new("UIGradient", {Rotation = 45, Transparency = ns(kp(0, 0.05), kp(0.3, 0.55), kp(0.65, 0.8), kp(1, 0.45))}, stroke(body, WHITE, 1.5, 0))

        local function layer(name, z)
            local f = new("Frame", {Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z}, body)
            corner(f, RAD)
            return f
        end
        -- aurora: dua sapuan gradien aksen dari sudut berlawanan (pelan bergeser saat panel terbuka)
        local wash1G = new("UIGradient", {Rotation = 40, Transparency = ns(kp(0, 0.6), kp(0.4, 0.88), kp(0.8, 1), kp(1, 1))}, layer("AuroraA", 0))
        local wash2G = new("UIGradient", {Rotation = 220, Transparency = ns(kp(0, 0.72), kp(0.35, 0.93), kp(0.7, 1), kp(1, 1))}, layer("AuroraB", 0))
        local function orb(px, py, w, h, tr, key)
            local f = new("ImageLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(px, py), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
                Image = "rbxassetid://6015897843", ImageTransparency = tr, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 450, 450), ZIndex = 0}, body)
            skin(f, "ImageColor3", key)
        end
        orb(0.2, 0.06, 190, 120, 0.7, "accent")
        orb(0.85, 0.96, 200, 130, 0.74, "accent2")
        -- butiran frost (pola yang sama dengan window)
        local frost = new("ImageLabel", {Name = "Frost", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://2151741365", ImageTransparency = 0.93,
            TileSize = UDim2.fromOffset(20, 20), ScaleType = Enum.ScaleType.Tile, ZIndex = 1}, body)
        corner(frost, RAD)
        -- kilap cahaya dari atas
        local gloss = new("Frame", {Name = "Gloss", Size = UDim2.new(1, 0, 0.55, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 1}, body)
        corner(gloss, RAD)
        new("UIGradient", {Rotation = 90, Transparency = ns(kp(0, 0.8), kp(0.5, 0.94), kp(1, 1))}, gloss)
        -- kilau tipis di tepi atas
        local spec = new("Frame", {Position = UDim2.fromOffset(RAD, 0), Size = UDim2.new(1, -RAD * 2, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 4}, body)
        new("UIGradient", {Transparency = ns(kp(0, 1), kp(0.25, 0), kp(0.75, 0), kp(1, 1))}, spec)
        -- tepi dalam bercahaya (kaca punya dua tepi: luar terang, dalam samar)
        local inner = new("Frame", {Name = "InnerEdge", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7}, body)
        corner(inner, RAD - 2)
        local innerG = new("UIGradient", {Rotation = 45, Transparency = ns(kp(0, 0.7), kp(0.5, 0.93), kp(1, 0.8))}, stroke(inner, WHITE, 1, 0))

        ------------------------------------------------------------------
        -- HEADER: badge logo + judul bergradien + subjudul + tombol tutup kaca, garis aksen yang memudar di bawah
        ------------------------------------------------------------------
        local hdr = new("Frame", {Name = "Header", Size = UDim2.new(1, 0, 0, HEADP), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 2}, body)
        local sep = new("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 2}, hdr)
        new("UIGradient", {Transparency = ns(kp(0, 1), kp(0.2, 0), kp(0.8, 0), kp(1, 1))}, sep)
        local hline = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 3}, hdr)
        skin(hline, "BackgroundColor3", "accent")
        new("UIGradient", {Transparency = ns(kp(0, 1), kp(0.18, 0.15), kp(0.55, 0.6), kp(1, 1))}, hline)
        -- kilau yang menyapu satu kali di garis aksen setiap kali panel dibuka
        local shim = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4}, hdr)
        local sg = new("UIGradient", {Offset = Vector2.new(-1, 0), Transparency = ns(kp(0, 1), kp(0.42, 1), kp(0.5, 0.2), kp(0.58, 1), kp(1, 1))}, shim)
        local sweep = TweenService:Create(sg, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Offset = Vector2.new(1, 0)})
        local function shine()
            sg.Offset = Vector2.new(-1, 0)
            if NOANIM then sweep:Cancel() else sweep:Play() end
        end
        -- aurora hidup: gradien pelan bergeser bolak-balik selama panel terbuka (mati kalau animasi dimatikan)
        local drift1 = TweenService:Create(wash1G, TweenInfo.new(5.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Offset = Vector2.new(0.25, 0.2)})
        local drift2 = TweenService:Create(wash2G, TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Offset = Vector2.new(-0.25, -0.2)})
        local function ambient(on)
            if on and not NOANIM then
                drift1:Play()
                drift2:Play()
            else
                drift1:Cancel()
                drift2:Cancel()
                wash1G.Offset, wash2G.Offset = Vector2.new(0, 0), Vector2.new(0, 0)
            end
        end

        -- badge logo: halo aksen + kotak kaca dengan outline gradien
        local bw = new("Frame", {Name = "LogoHolder", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, -1), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, ZIndex = 2}, hdr)
        for _, hh in ipairs({{14, 0.94, 14}, {7, 0.86, 11}}) do
            local hl = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, hh[1], 1, hh[1]), BackgroundTransparency = hh[2], BorderSizePixel = 0, ZIndex = 1}, bw)
            skin(hl, "BackgroundColor3", "accent")
            corner(hl, hh[3])
        end
        local badge = new("Frame", {Name = "Badge", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2}, bw)
        corner(badge, 8)
        local bsg = new("UIGradient", {Rotation = 45}, stroke(badge, WHITE, 1.5, 0))
        logoImg(badge, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), ScaleType = Enum.ScaleType.Fit, ZIndex = 3})

        local hasSub = o.Subtitle ~= nil and tostring(o.Subtitle) ~= ""
        local TXW, TXR = 46, 44
        local tl = text(hdr, {Text = title0, Position = UDim2.fromOffset(TXW, hasSub and 8 or 0), Size = UDim2.new(1, -(TXW + TXR), 0, hasSub and 19 or HEADP - 2), W = 3, TextSize = 14, ZIndex = 2})
        local tG = new("UIGradient", {}, tl) -- judul memudar dari putih ke aksen
        local sl = text(hdr, {Text = tostring(o.Subtitle or ""), Position = UDim2.fromOffset(TXW, 26), Size = UDim2.new(1, -(TXW + TXR), 0, 14), TextSize = 11, W = 1, TextColor3 = T.dim, Visible = hasSub, ZIndex = 2})

        -- tombol tutup: lingkaran kaca kecil, panah menunjuk ke tepi layar
        local cb = new("TextButton", {Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, -1), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = WHITE,
            Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 4}, hdr)
        corner(cb, "full")
        new("UIGradient", {Rotation = 45, Transparency = ns(kp(0, 0.8), kp(1, 0.94))}, cb)
        local cst = stroke(cb, WHITE, 1, 0.72)
        local cic = mkIcon(cb, "chevron", 12, T.dim, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = dockL and 90 or -90, ZIndex = 5})
        cb.MouseEnter:Connect(function()
            play(cb, {BackgroundColor3 = T.accent}, 0.2)
            play(cst, {Color = T.accent, Transparency = 0.2}, 0.2)
            cic.tint(T.text, 0.2)
        end)
        cb.MouseLeave:Connect(function()
            play(cb, {BackgroundColor3 = WHITE}, 0.2)
            play(cst, {Color = WHITE, Transparency = 0.72}, 0.2)
            cic.tint(T.dim, 0.2)
        end)

        ------------------------------------------------------------------
        -- ISI: daftar komponen yang bisa di-scroll. Viewport berhenti FOOT px di atas tepi bawah supaya baris
        -- yang ter-scroll tidak menembus sudut membulat. Pudar tipis di bawah = penanda masih ada isi.
        ------------------------------------------------------------------
        local pscroll = new("ScrollingFrame", {Name = "Content", Active = true, Position = UDim2.fromOffset(0, HEADP), Size = UDim2.new(1, 0, 1, -(HEADP + FOOT)), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 2, ScrollBarImageTransparency = 0.25, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2}, body)
        skin(pscroll, "ScrollBarImageColor3", "accent")
        local plist = new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, pscroll)
        new("UIPadding", {PaddingTop = UDim.new(0, PADT), PaddingBottom = UDim.new(0, PADB), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, pscroll)
        local pfade = new("Frame", {Name = "Fade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -FOOT), Size = UDim2.new(1, 0, 0, PADB), BackgroundColor3 = T.bg, BorderSizePixel = 0, ZIndex = 5}, body)
        new("UIGradient", {Rotation = 90, Transparency = ns(kp(0, 1), kp(1, 0.55))}, pfade)

        -- tinggi panel = header + isi (maks 70% tinggi layar). Ikut berubah saat accordion buka/tutup & saat layar di-resize
        local function fit(anim)
            if destroyed then return end
            local s = math.max(rootScale.Scale, 0.01)
            local maxH = math.max(minH, gui.AbsoluteSize.Y / s * 0.7)
            local want = HEADP + PADT + PADB + FOOT + plist.AbsoluteContentSize.Y / s
            local sz = UDim2.fromOffset(W + HZ, math.floor(math.clamp(want, minH, maxH)))
            if anim then play(holder, {Size = sz}, 0.2) else holder.Size = sz end
        end
        bind(plist:GetPropertyChangedSignal("AbsoluteContentSize"), function() fit() end)
        bind(rootScale:GetPropertyChangedSignal("Scale"), function() fit() end)
        fit()

        -- drawer dropdown butuh ruang: begitu dipakai pertama kali, tinggi minimum panel dinaikkan
        local pctx = newCtx(body, RAD)
        pctx.glass = true -- baris komponen di panel ini dibuat lebih bening (dibaca buildComponents)
        local rawDrawer = pctx.drawer
        pctx.drawer = function()
            local fresh = pctx.d == nil
            local d = rawDrawer()
            if fresh then
                minH = math.max(minH, 260)
                fit(true)
            end
            return d
        end
        local K = buildComponents(pscroll, nil, pctx)

        ------------------------------------------------------------------
        -- BUKA / TUTUP + GESER
        ------------------------------------------------------------------
        local function goTo(open)
            if destroyed then return end
            local was = isP
            isP = open and true or false
            prog = isP and 1 or 0
            if not isP and pctx.d then pctx.d.close() end
            play(holder, {Position = pos(prog)}, isP and 0.55 or 0.4, isP and BACK or QUINT) -- buka: pegas sedikit, tutup: mulus
            play(psh, {ImageTransparency = isP and 0.45 or 1}, 0.4)
            play(aura, {ImageTransparency = isP and 0.82 or 1}, 0.5)
            pillFx()
            ambient(isP)
            if isP then shine() end
            if was ~= isP and o.Callback then task.spawn(safe, o.Callback, isP) end
        end
        cb.MouseButton1Click:Connect(function() goTo(false) end)

        -- tarik: panel ikut jari; saat dilepas, kibasan cepat menentukan arah, kalau pelan lihat posisinya (lewat setengah = buka)
        local vel, lastX, lastT = 0, nil, 0
        local function dragBegin()
            pressing, vel, lastX = true, 0, nil
            pillFx()
            return prog
        end
        local function dragMove(dx, dy, p0, moved, ip)
            if not moved then return end
            local now = os.clock()
            if lastX and now > lastT then
                vel = vel * 0.6 + ((ip.X - lastX) / (now - lastT)) * 0.4
            end
            lastX, lastT = ip.X, now
            local d = dx / math.max(rootScale.Scale, 0.01)
            if dockL then d = -d end
            prog = math.clamp(p0 - d / (W + M), 0, 1)
            holder.Position = pos(prog)
            psh.ImageTransparency = 1 - 0.55 * prog
            aura.ImageTransparency = 1 - 0.18 * prog
        end
        local function release(moved, tapToggles)
            pressing = false
            if not moved then
                pillFx()
                if tapToggles then goTo(not isP) end
                return
            end
            local openV = (os.clock() - lastT < 0.1) and (dockL and vel or -vel) or 0
            if math.abs(openV) > 350 then goTo(openV > 0) else goTo(prog > 0.5) end
        end
        track(grip, dragBegin, dragMove, function(moved) release(moved, true) end)
        track(hdr, dragBegin, dragMove, function(moved) release(moved, false) end)

        -- ikut ganti tema
        local function paint()
            local a, b = T.accent, T.accent2
            bgG.Color = ColorSequence.new({ck(0, T.side:Lerp(a, 0.4)), ck(0.5, T.side:Lerp(b, 0.14)), ck(1, T.bg:Lerp(b, 0.12))})
            wash1G.Color = ColorSequence.new(a, b)
            wash2G.Color = ColorSequence.new(b, a)
            rimG.Color = ColorSequence.new({ck(0, WHITE), ck(0.35, WHITE:Lerp(a, 0.55)), ck(0.7, b), ck(1, WHITE:Lerp(b, 0.4))})
            innerG.Color = ColorSequence.new(WHITE:Lerp(a, 0.4), b)
            pillG.Color = ColorSequence.new(a, b)
            bsg.Color = ColorSequence.new(a, b)
            tG.Color = ColorSequence.new({ck(0, WHITE), ck(0.35, WHITE:Lerp(a, 0.5)), ck(1, WHITE:Lerp(a, 0.7))})
        end
        paint()
        themeFns[#themeFns + 1] = paint

        function K:Show() goTo(true) end
        function K:Hide() goTo(false) end
        function K:Switch() goTo(not isP) end
        function K:IsOpen() return isP end
        function K:SetTitle(t) tl.Text = tostring(t) end
        function K:SetSubtitle(t)
            local s = (t == nil) and "" or tostring(t)
            sl.Text, sl.Visible = s, s ~= ""
            tl.Position = UDim2.fromOffset(TXW, s ~= "" and 8 or 0)
            tl.Size = UDim2.new(1, -(TXW + TXR), 0, s ~= "" and 19 or HEADP - 2)
        end
        function K:SetVisible(v) holder.Visible = v and true or false end
        function K:SetWidth(w)
            W = calcW(w)
            bh.Size = UDim2.new(0, W, 1, 0)
            fit()
            holder.Position = pos(prog)
        end
        function K:Destroy()
            if destroyed then return end
            destroyed = true
            ambient(false)
            holder:Destroy()
        end
        if o.Open then
            isP, prog = true, 1
            holder.Position = pos(1)
            psh.ImageTransparency = 0.45
            aura.ImageTransparency = 0.82
            pillFx()
            ambient(true)
        end
        return K
    end


    ------------------------------------------------------------------
    -- FPS OVERLAY (pill stats): bar FPS | PING | MEMORY + panel (FPS, 1% Low | PING, Packet Loss | MEMORY, GPU Usage).
    -- Bingkai = 4 lapis PNG base64 (OV.BB/BT bar, OV.PB/PT panel; paling bawah file): body gelap + tint aksen (ikut tema). Isi (teks, sparkline, bar) digambar LIVE.
    -- Opsi: CreateWindow({CodeOverlay = true}) = bingkai buatan kode (tanpa gambar). Otomatis begitu juga kalau executor tidak punya writefile/getcustomasset.
    -- Catatan data: FPS/1% Low dihitung dari frame time | Ping = Data Ping | Memory = GetTotalMemoryUsageMb | GPU = RenderGPUFrameTime / frame time (perkiraan)
    --               Packet Loss = PERKIRAAN dari lonjakan ping (Roblox tidak punya API packet loss asli).
    ------------------------------------------------------------------
    local Overlay = {}
    function Overlay.init() -- dibungkus fungsi supaya jatah 200 variabel lokal CreateWindow tidak habis
        local OW, OH = 444, 48        -- ukuran bar (px, sebelum UIScale)
        local PWD, PHD, PXO = 320, 84, 72 -- ukuran + geser-x panel di bawah bar
        local STAT = game:GetService("Stats")
        local LPL = Players.LocalPlayer
        local oBB, oBT, oPB, oPT = "", "", "", ""
        if not C.CodeOverlay then oBB, oBT, oPB, oPT = loadOverlay() end
        local IMG = (oBB ~= "")

        local holder = new("Frame", {Name = "FPSOverlay", AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(OW, OH), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 80}, root)
        local ovScale = new("UIScale", {Scale = 0.9}, holder)
        local bar = new("Frame", {Name = "Bar", Size = UDim2.fromOffset(OW, OH), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 5}, holder)
        local panel = new("Frame", {Name = "Panel", Position = UDim2.fromOffset(PXO, OH - 2), Size = UDim2.fromOffset(PWD, PHD), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, ZIndex = 4, Visible = false}, holder)

        ---------------- bingkai ----------------
        local function lay(parent, name, img, fx, fy, z)
            return new("ImageLabel", {Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(fx, fy),
                BackgroundTransparency = 1, BorderSizePixel = 0, Image = img, ScaleType = Enum.ScaleType.Stretch, ZIndex = z}, parent)
        end
        local bBody, bTint, pBody, pTint
        if IMG then
            -- gambar sedikit lebih besar dari frame supaya halo merahnya keluar dari bingkai (rasio dari ukuran PNG: bar 1228x247 / frame 1100x119, panel 889x305 / frame 793x209)
            bBody, bTint = lay(bar, "BarBody", oBB, 1228 / 1100, 247 / 119, 1), lay(bar, "BarTint", oBT, 1228 / 1100, 247 / 119, 2)
            pBody, pTint = lay(panel, "PanelBody", oPB, 889 / 793, 305 / 209, 1), lay(panel, "PanelTint", oPT, 889 / 793, 305 / 209, 2)
        else
            bBody = new("Frame", {Name = "BarBody", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 1}, bar)
            corner(bBody, "full")
            bTint = stroke(bBody, T.accent, 1.5, 0.1)
            pBody = new("Frame", {Name = "PanelBody", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.side, BorderSizePixel = 0, ZIndex = 1}, panel)
            corner(pBody, 16)
            pTint = stroke(pBody, T.accent, 1.2, 0.55)
        end
        local bodyG = new("UIGradient", {}, bBody)
        local function paintFrames()
            local tc = bannerTint(T.accent)
            bodyG.Color = ColorSequence.new(T.side:Lerp(T.accent2, 0.34), T.side:Lerp(T.accent2, 0.05))
            if IMG then
                bBody.ImageTransparency, pBody.ImageTransparency = 0.03, 0.06
                pBody.ImageColor3 = T.side:Lerp(T.accent2, 0.07)
                bTint.ImageColor3, pTint.ImageColor3 = tc, tc
            else
                pBody.BackgroundColor3 = T.side:Lerp(T.accent2, 0.07)
                bTint.Color, pTint.Color = T.accent, T.accent
            end
        end

        ---------------- bahan gambar kecil ----------------
        local UNITC = "#B4B4BC"
        local function val(v, unit, size) -- angka + satuan kecil berwarna abu
            if not unit then return v end
            return v .. '<font size="' .. size .. '" color="' .. UNITC .. '"> ' .. unit .. "</font>"
        end
        local function lbl(parent, txt, x, y, w, h, size, weight, col, z)
            return text(parent, {Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), W = weight, TextSize = size, TextColor3 = col or T.mid,
                TextTruncate = NOTRUNC, RichText = true, TextYAlignment = YC, ZIndex = z or 4})
        end
        local function vline(parent, x, y, h, z)
            return new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(1, h), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = z or 3}, parent)
        end
        local function hline(parent, x, y, w, z)
            return new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = z or 3}, parent)
        end
        local function sigBars(parent, x, yb, bw, gap, hs, z) -- bar sinyal (naik ke kanan), yb = garis dasar
            local bars = {}
            for i, hh in ipairs(hs) do
                bars[i] = new("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(x + (i - 1) * (bw + gap), yb), Size = UDim2.fromOffset(bw, hh), BackgroundColor3 = PILL_OFF, BorderSizePixel = 0, ZIndex = z}, parent)
                corner(bars[i], 1)
            end
            return bars
        end
        local function meter(parent, x, y, w, z) -- bar progres membulat, isi gradien aksen
            local tr = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 4), BackgroundColor3 = Color3.fromRGB(36, 31, 37), BorderSizePixel = 0, ZIndex = z}, parent)
            corner(tr, "full")
            local fl = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 1}, tr)
            corner(fl, "full")
            local g = new("UIGradient", {}, fl)
            local function paint() g.Color = ColorSequence.new(T.accent2:Lerp(T.accent, 0.45), T.accent) end
            paint()
            themeFns[#themeFns + 1] = paint
            return function(frac) fl.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) end
        end
        local function chipIcon(parent, cx, cy, S, z) -- ikon chip (memory): badan + kotak dalam + kaki
            local box = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(S, S), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z}, parent)
            local pad = S * 0.2
            local inner = S - 2 * pad
            local body = new("Frame", {Position = UDim2.fromOffset(pad, pad), Size = UDim2.fromOffset(inner, inner), BorderSizePixel = 0, ZIndex = z}, box)
            skin(body, "BackgroundColor3", "accent")
            corner(body, 2)
            local core = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.46, 0.46), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = z}, body)
            corner(core, 1)
            for i = 1, 3 do
                local c = pad + (i - 0.5) / 3 * inner
                for side = 1, 4 do
                    local horiz = (side <= 2)
                    local pw, ph = horiz and 1.5 or pad, horiz and pad or 1.5
                    local px = horiz and (c - 0.75) or ((side == 3) and 0 or (S - pad))
                    local py = horiz and ((side == 1) and 0 or (S - pad)) or (c - 0.75)
                    local pin = new("Frame", {Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(pw, ph), BorderSizePixel = 0, ZIndex = z}, box)
                    skin(pin, "BackgroundColor3", "accent")
                end
            end
        end
        local function spark(parent, x, y, w, h, n, fill, z) -- garis grafik + isi gradien memudar ke bawah
            local f = new("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z}, parent)
            local step = w / (n - 1)
            local cols, segs = {}, {}
            if fill then
                local fade = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(1, 1)})
                for i = 1, n do
                    local c = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(step + 0.6, 0), BorderSizePixel = 0, ZIndex = z}, f)
                    skin(c, "BackgroundColor3", "accent")
                    new("UIGradient", {Rotation = 90, Transparency = fade}, c)
                    cols[i] = c
                end
            end
            for i = 1, n - 1 do
                segs[i] = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = z + 1}, f)
                skin(segs[i], "BackgroundColor3", "accent")
            end
            local obj = {}
            function obj.draw(vals, lo, hi)
                local span, py = hi - lo, {}
                for i = 1, n do
                    local a = (span <= 1e-6) and 0.5 or (1 - (vals[i] - lo) / span)
                    py[i] = 1 + math.clamp(a, 0, 1) * (h - 2)
                end
                for i = 1, n - 1 do
                    local x1, x2 = (i - 1) * step, i * step
                    local dx, dy = x2 - x1, py[i + 1] - py[i]
                    local s = segs[i]
                    s.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 0.8, 1.5)
                    s.Position = UDim2.fromOffset((x1 + x2) / 2, (py[i] + py[i + 1]) / 2)
                    s.Rotation = math.deg(math.atan2(dy, dx))
                end
                if fill then
                    for i = 1, n do
                        cols[i].Position = UDim2.fromOffset((i - 1) * step, py[i])
                        cols[i].Size = UDim2.fromOffset(step + 0.6, h - py[i])
                    end
                end
            end
            return obj
        end
        local function range(vals, minSpan) -- batas atas/bawah grafik (ada ruang kosong di atas dan bawah)
            local lo, hi = math.huge, -math.huge
            for _, v in ipairs(vals) do lo, hi = math.min(lo, v), math.max(hi, v) end
            local span = math.max(hi - lo, minSpan) * 1.3
            local mid = (hi + lo) / 2
            return mid - span / 2, mid + span / 2
        end

        ---------------- isi BAR ----------------
        local NN = 16
        local fpsCol = Color3.fromRGB(236, 239, 247)
        sxN(bar, 23, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(54, OH / 2), ZIndex = 3})
        vline(bar, 95, 11, 26)
        lbl(bar, "FPS", 107, 6, 60, 12, 9, 2, T.mid)
        local bFps = lbl(bar, "--", 107, 18, 80, 22, 16, 4, fpsCol)
        local bFpsSpark = spark(bar, 142, 15, 40, 22, NN, true, 3)
        vline(bar, 194, 11, 26)
        lbl(bar, "PING", 207, 6, 60, 12, 9, 2, T.mid)
        local bPing = lbl(bar, "--", 207, 18, 80, 22, 16, 4, fpsCol)
        local bSig = sigBars(bar, 267, 35, 3.6, 2, {5, 8.5, 11.5, 15}, 3)
        vline(bar, 300, 11, 26)
        lbl(bar, "MEMORY", 312, 6, 70, 12, 9, 2, T.mid)
        local bMem = lbl(bar, "--", 312, 18, 80, 22, 16, 4, fpsCol)
        chipIcon(bar, 376, OH / 2, 17, 3)
        local chevB = new("TextButton", {Name = "Expand", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(423, OH / 2), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6}, bar)
        local chev = mkIcon(chevB, "chevron", 15, WHITE, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 180, ZIndex = 7})

        ---------------- isi PANEL ----------------
        local CX = {16.5, 121.5, 222.5}
        vline(panel, 109, 12, 60)
        vline(panel, 210, 12, 60)
        for _, c in ipairs({{16, 84}, {121, 80}, {222, 82}}) do hline(panel, c[1], 44, c[2]) end
        lbl(panel, "FPS", CX[1], 13.5, 60, 12, 8, 2, T.mid)
        local pFps = lbl(panel, "--", CX[1], 24, 40, 17, 14, 4, fpsCol)
        local pFpsSpark = spark(panel, 49, 22.5, 49, 14, NN, true, 3)
        lbl(panel, "1% Low", CX[1], 47.5, 60, 12, 8, 2, T.mid)
        local pLow = lbl(panel, "--", CX[1], 58, 40, 17, 14, 4, fpsCol)
        local pLowSpark = spark(panel, 49, 58.5, 49, 13, NN, true, 3)
        lbl(panel, "PING", CX[2], 13.5, 60, 12, 8, 2, T.mid)
        local pPing = lbl(panel, "--", CX[2], 24, 60, 17, 14, 4, fpsCol)
        local pSig = sigBars(panel, 183.5, 37, 2.8, 1.5, {4, 7, 10, 13}, 3)
        lbl(panel, "Packet Loss", CX[2], 47.5, 70, 12, 8, 2, T.mid)
        local pLoss = lbl(panel, "--", CX[2], 58, 40, 17, 14, 4, fpsCol)
        local pLossSpark = spark(panel, 157, 62, 42, 12, NN, false, 3)
        lbl(panel, "MEMORY", CX[3], 13.5, 60, 12, 8, 2, T.mid)
        local pMem = lbl(panel, "--", CX[3], 24, 40, 17, 14, 4, fpsCol)
        local pMemBar = meter(panel, 268, 34.5, 38, 3)
        lbl(panel, "GPU Usage", CX[3], 47.5, 70, 12, 8, 2, T.mid)
        local pGpu = lbl(panel, "--", CX[3], 58, 40, 17, 14, 4, fpsCol)
        local pGpuBar = meter(panel, 268, 68, 38, 3)

        ---------------- cat tema ----------------
        local function paintBars(bars, lit, bad)
            local col = bad == 2 and T.bad or (bad == 1 and T.warn or bannerTint(T.accent))
            for i, b in ipairs(bars) do b.BackgroundColor3 = (i <= lit) and col or PILL_OFF end
        end
        local lastPing = 0
        local function paintAll()
            paintFrames()
            local lit = lastPing <= 0 and 1 or (lastPing < 60 and 4 or (lastPing < 110 and 3 or (lastPing < 180 and 2 or 1)))
            local bad = lastPing >= 300 and 2 or (lastPing >= 180 and 1 or 0)
            paintBars(bSig, lit, bad)
            paintBars(pSig, lit, bad)
        end
        paintAll()
        themeFns[#themeFns + 1] = paintAll

        ---------------- data live ----------------
        local fpsH, lowH, pingH, lossH = {}, {}, {}, {}
        for i = 1, NN do fpsH[i], lowH[i], pingH[i], lossH[i] = 60, 60, 40, 0 end
        local ft, ftN, pingWin = {}, 0, {}
        local frames, acc, tickS = 0, 0, 0.5
        local expanded = false
        local function getPing()
            local ok, v = pcall(function() return STAT.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            if ok and type(v) == "number" then return v end
            ok, v = pcall(function() return LPL:GetNetworkPing() * 1000 end)
            return (ok and type(v) == "number") and v or 0
        end
        local function push(h, v) table.remove(h, 1) h[NN] = v end
        local function memParts(mb)
            if mb >= 1024 then return string.format("%.1f", mb / 1024), "GB" end
            return tostring(math.floor(mb + 0.5)), "MB"
        end

        local function update(fps)
            local ping = math.floor(getPing() + 0.5)
            lastPing = ping
            -- 1% low = rata-rata fps dari 1% frame terburuk (jendela ~600 frame terakhir)
            local arr, n = {}, 0
            for i = 1, math.min(#ft, 600) do
                local v = ft[i]
                if v and v > 0 then n = n + 1 arr[n] = v end
            end
            local low = fps
            if n >= 10 then
                table.sort(arr, function(a, b) return a > b end)
                local k = math.max(1, math.ceil(n * 0.01))
                local s = 0
                for i = 1, k do s = s + arr[i] end
                low = math.min(fps, math.floor(k / s + 0.5))
            end
            -- packet loss (PERKIRAAN): sampel ping yang tidak valid / melonjak jauh di atas median, dari 40 sampel terakhir
            pingWin[#pingWin + 1] = ping
            if #pingWin > 40 then table.remove(pingWin, 1) end
            local sorted = {}
            for i, p in ipairs(pingWin) do sorted[i] = p end
            table.sort(sorted)
            local med = sorted[math.ceil(#sorted / 2)] or 0
            local lost = 0
            for _, p in ipairs(pingWin) do
                if p <= 0 or p > math.max(350, med * 4) then lost = lost + 1 end
            end
            local loss = lost / math.max(#pingWin, 1) * 100
            local okm, mem = pcall(function() return STAT:GetTotalMemoryUsageMb() end)
            mem = (okm and type(mem) == "number") and mem or 0
            local okg, gms = pcall(function() return STAT.RenderGPUFrameTime end)
            local gpu = nil
            if okg and type(gms) == "number" and gms > 0 then
                if gms < 0.2 then gms = gms * 1000 end -- jaga-jaga kalau satuannya detik
                gpu = math.clamp(gms / (1000 / math.max(fps, 1)) * 100, 0, 100)
            end

            push(fpsH, fps) push(lowH, low) push(pingH, ping) push(lossH, loss)
            local fcol = fps >= 20 and fpsCol or T.bad
            bFps.TextColor3 = fcol
            bFps.Text = tostring(fps)
            bPing.Text = val(tostring(ping), "ms", 10)
            local mv, mu = memParts(mem)
            bMem.Text = val(mv, mu, 10)
            local lit = ping <= 0 and 1 or (ping < 60 and 4 or (ping < 110 and 3 or (ping < 180 and 2 or 1)))
            local bad = ping >= 300 and 2 or (ping >= 180 and 1 or 0)
            paintBars(bSig, lit, bad)
            local lo, hi = range(fpsH, 24)
            bFpsSpark.draw(fpsH, lo, hi)

            if expanded then
                pFps.TextColor3 = fcol
                pFps.Text = tostring(fps)
                pLow.Text = tostring(low)
                pPing.Text = val(tostring(ping), "ms", 9)
                pLoss.Text = val(loss < 10 and (loss == 0 and "0" or string.format("%.1f", loss)) or tostring(math.floor(loss + 0.5)), "%", 9)
                pMem.Text = val(mv, mu, 9)
                pGpu.Text = gpu and val(tostring(math.floor(gpu + 0.5)), "%", 9) or "N/A"
                paintBars(pSig, lit, bad)
                pMemBar(mem / 6144)
                pGpuBar(gpu and gpu / 100 or 0)
                pFpsSpark.draw(fpsH, lo, hi)
                local l2, h2 = range(lowH, 24)
                pLowSpark.draw(lowH, l2, h2)
                local l3, h3 = range(lossH, 6)
                pLossSpark.draw(lossH, l3, h3)
            end
        end

        bind(RunService.Heartbeat, function(dt)
            if not holder.Visible then return end
            frames, acc = frames + 1, acc + dt
            ftN = ftN % 600 + 1
            ft[ftN] = dt
            if acc < tickS then return end
            local fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            update(fps)
        end)

        ---------------- posisi, tarik, buka/tutup panel ----------------
        local ovX, ovY = tonumber(F.OvX), tonumber(F.OvY)
        local locked = false
        local function ovLayout()
            if not ovX or not ovY then ovX, ovY = 64, 8 end
            local sw, sh = OW * ovScale.Scale, OH * ovScale.Scale
            ovX = math.clamp(ovX, 0, math.max(0, virt.X - sw))
            ovY = math.clamp(ovY, 0, math.max(0, virt.Y - sh))
            holder.Position = UDim2.fromOffset(ovX, ovY)
        end
        local function drag(h)
            track(h,
                function() return Vector2.new(ovX or 64, ovY or 8) end,
                function(dx, dy, st, moved)
                    if moved and st and not locked then
                        ovX, ovY = st.X + dx / rootScale.Scale, st.Y + dy / rootScale.Scale
                        ovLayout()
                    end
                end,
                function(moved)
                    if moved and not locked then
                        F.OvX, F.OvY = math.floor(ovX), math.floor(ovY)
                        persist()
                    end
                end)
        end
        drag(bar)
        drag(panel)

        local ptok = 0
        local function setExpanded(v, instant)
            expanded = v and true or false
            ptok = ptok + 1
            local my = ptok
            play(chev.inst, {Rotation = expanded and 180 or 0}, 0.2)
            local rest, hidden = UDim2.fromOffset(PXO, OH - 2), UDim2.fromOffset(PXO, OH - 14)
            if expanded then
                panel.Visible = true
                if not (instant or NOANIM) then
                    panel.Position = hidden
                    play(panel, {Position = rest}, 0.25)
                end
                frames, acc = 0, 0
            elseif instant or NOANIM then
                panel.Visible = false
            else
                play(panel, {Position = hidden}, 0.18, QUINT, Enum.EasingDirection.In)
                task.delay(aT(0.2), function() if ptok == my then panel.Visible = false end end)
            end
        end
        chevB.MouseButton1Click:Connect(function()
            setExpanded(not expanded)
            F.OvExpanded = expanded
            if Reg.OvExpanded then Reg.OvExpanded:Set(expanded) end
            persist()
        end)

        ---------------- API ----------------
        function Overlay.Show(v)
            v = v and true or false
            holder.Visible = v
            if v then frames, acc = 0, 0 ovLayout() end
        end
        function Overlay.IsVisible() return holder.Visible end
        function Overlay.Toggle()
            local v = not holder.Visible
            Overlay.Show(v)
            F.FpsOverlay = v
            if Reg.FpsOverlay then Reg.FpsOverlay:Set(v) end
            persist()
        end
        function Overlay.Expand(v, instant) setExpanded(v, instant) end
        function Overlay.SetScale(pct)
            ovScale.Scale = math.clamp((tonumber(pct) or 90) / 100, 0.5, 1.6)
            ovLayout()
        end
        function Overlay.SetRate(name) tickS = (name == "Fast") and 0.25 or ((name == "Slow") and 1 or 0.5) end
        function Overlay.Lock(v) locked = v and true or false end
        function Overlay.ResetPos()
            ovX, ovY = nil, nil
            F.OvX, F.OvY = nil, nil
            ovLayout()
            persist()
        end
        Overlay.Layout = ovLayout
        ovLayout()
    end
    Overlay.init()
    Overlay.init = nil
    do -- posisi overlay ikut dihitung ulang saat ukuran layar / skala berubah
        local prev = layoutLauncher
        layoutLauncher = function() prev() Overlay.Layout() end
    end
    function Window:FPSOverlay(v)
        if v == nil then v = not Overlay.IsVisible() end
        Overlay.Show(v)
        F.FpsOverlay = v and true or false
        if Reg.FpsOverlay then Reg.FpsOverlay:Set(v and true or false) end
        persist()
    end
    Window.Overlay = Overlay

    ------------------------------------------------------------------
    -- SETTINGS (halaman tersembunyi, dibuka lewat tombol "Settings" di kiri bawah) - 6 sub-tab:
    -- General | Appearance | Performance | Notifications | Account | About
    ------------------------------------------------------------------
    function Window._buildSettings() -- dibungkus fungsi supaya jatah 200 variabel lokal CreateWindow tidak habis
        local sp = createPage(nil, "Settings", nil, "Customize your SPHINX experience.", nil, true)
        sp.title = "Settings"
        local S = sp.K
        local booting = true -- callback komponen jalan sekali saat dibuat; preset (mis. Optimization mode) jangan menimpa nilai tersimpan
        local Stream = {infos = {}} -- Streamer mode: kartu profil + baris Account disamarkan
        function Stream.apply()
            local LPS = Players.LocalPlayer
            local on = F.StreamerMode == true
            local pf = Window._prof
            if pf then
                pf.name.Text = on and "Hidden" or tostring((LPS.DisplayName ~= "" and LPS.DisplayName) or LPS.Name)
                pf.user.Text = on and "@******" or ("@" .. LPS.Name)
                pf.avatar.ImageTransparency = on and 1 or 0
            end
            local vals = {LPS.Name, LPS.DisplayName, tostring(LPS.UserId)}
            for i, inf in pairs(Stream.infos) do pcall(function() inf:Set(on and "Hidden" or vals[i]) end) end
        end
        local LPS = Players.LocalPlayer
        local scaleS

        local function resetWindow()
            winSize, winPos = DEFAULT, nil
            userScale = autoScale()
            sizeUI.w:Set(DEFAULT.X)
            sizeUI.h:Set(DEFAULT.Y)
            if scaleS then scaleS:Set(math.floor(userScale * 100 + 0.5)) end
            F.UIW, F.UIH = nil, nil
            applyScale()
            layoutWin(true)
            persist()
        end
        local function resetAll()
            resetWindow()
            local defs = {
                {"UITheme", "Sphinx"}, {"AnimSpeed", 100}, {"AnimStyle", "Smooth"}, {"UIPill", true}, {"UIPillScale", 100}, {"UIBlur", false}, {"UIBlurSize", 18}, {"UINoAnim", false},
                {"StartMode", "Open menu"}, {"NotifToasts", true}, {"NotifPos", "Top right"}, {"NotifDurPct", 100}, {"NotifLoad", true},
                {"FpsOverlay", false}, {"OvExpanded", true}, {"OvScale", 90}, {"OvRate", "Normal"}, {"OvLock", false},
                {"FpsCap", "Default"}, {"Render3D", false},
            }
            for _, d in ipairs(defs) do
                local r = Reg[d[1]]
                if r then pcall(function() r:Set(d[2], true) end) end
            end
            if Reg.OptMode then pcall(function() Reg.OptMode:Set("Balanced", false) end) end
            Overlay.ResetPos()
            persist()
        end
        local function twoTap(btnRef, idleDesc, action) -- tombol berbahaya: tap sekali = minta konfirmasi, tap lagi (dalam 3 detik) = jalan
            local armed = false
            return function()
                if not armed then
                    armed = true
                    btnRef.b:SetDesc("Tap again to confirm")
                    task.delay(3, function() if armed then armed = false btnRef.b:SetDesc(idleDesc) end end)
                    return
                end
                armed = false
                btnRef.b:SetDesc(idleDesc)
                action()
            end
        end

        ---------------- GENERAL ----------------
        local gen = S:SubTab({Title = "General", Icon = "settings"})
        local g1 = gen:Accordion({Title = "General Settings", Icon = "settings", Column = 1})
        g1:Keybind({Title = "Menu key", Desc = "Show or hide the interface", Flag = "MenuKey", Default = toggleKey,
            OnChange = function(k) if k then toggleKey = k end end})
        g1:Dropdown({Title = "Startup behavior", Desc = "What the menu does when the script loads", Flag = "StartMode",
            Options = {"Open menu", "Stay minimized"}, Default = "Open menu"})
        g1:Info({Title = "Place ID", Value = tostring(placeId), Copy = true})
        g1:Info({Title = "Active config", Value = curName .. ".lua"})

        local g2 = gen:Accordion({Title = "Configs", Icon = "save", Column = 2})
        local cname = g2:Textbox({Title = "Config name", Desc = "Saved in " .. CFGS, Flag = "UICfgName", Default = curName})
        g2:Buttons({
            {Title = "Save", Callback = function()
                local n = tostring(cname:Get() or "")
                if n == "" then n = "default" end
                Window:SaveConfig(n)
                notify("Config", "Saved " .. n, T.ok, 2)
            end},
            {Title = "Load", Callback = function()
                local n = tostring(cname:Get() or "")
                if n == "" then n = "default" end
                local ok, err = Window:LoadConfig(n)
                notify("Config", ok and ("Loaded " .. n) or tostring(err), ok and T.ok or T.bad, 2)
            end},
        })

        local g3 = gen:Accordion({Title = "Maintenance", Icon = "folder", Column = 1})
        g3:Button({Title = "Clear image cache", Desc = "Remove downloaded logo and banner files", Callback = function()
            if not (listfiles and delfile) then
                notify("Cache", "This executor cannot delete files", T.warn, 2.5)
                return
            end
            local n = 0
            pcall(function()
                for _, p in ipairs(listfiles(CFG)) do
                    local name = tostring(p):match("([^/\\]+)$") or tostring(p)
                    if name:match("^sphinx_banner_") or name:match("^logo_") then
                        if pcall(delfile, p) then n = n + 1 end
                    end
                end
            end)
            notify("Cache cleared", n .. " file(s) removed, rebuilt on next run", T.ok, 2.5)
        end})
        local rstRef = {}
        rstRef.b = g3:Button({Title = "Reset UI settings", Desc = "Restore every setting in this window", Callback = twoTap(rstRef, "Restore every setting in this window", function()
            resetAll()
            notify("Settings", "Everything is back to default", T.accent, 2.5)
        end)})

        ---------------- APPEARANCE ----------------
        local g4 = gen:Accordion({Title = "Utilities", Icon = "zap", Column = 2})
        local afkConn
        g4:Toggle({Title = "Anti-AFK", Desc = "Stops the idle kick (20 minutes)", Flag = "AntiAfk", Default = false,
            Callback = function(v)
                if afkConn then afkConn:Disconnect() afkConn = nil end
                if not v then return end
                afkConn = LPS.Idled:Connect(function()
                    pcall(function()
                        local VU = game:GetService("VirtualUser")
                        VU:CaptureController()
                        VU:ClickButton2(Vector2.new())
                    end)
                end)
            end})
        local rejoinConn, rejoinTok = nil, 0
        g4:Toggle({Title = "Auto rejoin", Desc = "Rejoin automatically after a disconnect or kick", Flag = "AutoRejoin", Default = false,
            Callback = function(v)
                rejoinTok = rejoinTok + 1
                local my = rejoinTok
                if rejoinConn then rejoinConn:Disconnect() rejoinConn = nil end
                if not v then return end
                pcall(function()
                    local ov = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 8):WaitForChild("promptOverlay", 8)
                    if rejoinTok ~= my then return end
                    rejoinConn = ov.ChildAdded:Connect(function(c)
                        if c.Name ~= "ErrorPrompt" then return end
                        task.wait(2)
                        local TS = game:GetService("TeleportService")
                        if #Players:GetPlayers() <= 1 then
                            pcall(function() TS:Teleport(game.PlaceId, LPS) end)
                        else
                            pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LPS) end)
                        end
                    end)
                end)
            end})
        g4:Button({Title = "Server hop", Desc = "Join a different public server of this game", Callback = function()
            notify("Server hop", "Searching for a server...", T.accent, 2)
            task.spawn(function()
                local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
                local body
                local okg, r = pcall(function() return game:HttpGet(url) end)
                if okg and type(r) == "string" then body = r
                else
                    local req = (syn and syn.request) or http_request or request
                    if req then
                        local ok2, rs = pcall(req, {Url = url, Method = "GET"})
                        if ok2 and type(rs) == "table" then body = rs.Body end
                    end
                end
                local ok, res = pcall(function() return Http:JSONDecode(body) end)
                local picks = {}
                if ok and type(res) == "table" and type(res.data) == "table" then
                    for _, sv in ipairs(res.data) do
                        if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers - 1 then picks[#picks + 1] = sv.id end
                    end
                end
                if #picks > 0 then
                    pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, picks[math.random(#picks)], LPS) end)
                else
                    notify("Server hop", "No other server found", T.bad, 3)
                end
            end)
        end})
        g4:Toggle({Title = "Streamer mode", Desc = "Hide your name, ID and avatar in this UI", Flag = "StreamerMode", Default = false,
            Callback = function() Stream.apply() end})
        g4:Button({Title = "Copy config", Desc = "Copy this game's config (JSON) to the clipboard", Callback = function()
            copy(Http:JSONEncode(Data))
            notify("Config", "Copied to clipboard", T.accent, 2)
        end})

        local ap = S:SubTab({Title = "Appearance", Icon = "palette"})
        local a1 = ap:Accordion({Title = "Theme", Icon = "palette", Column = 1})
        a1:Dropdown({Title = "Accent color", Desc = "Pick an accent color preset", Flag = "UITheme", Options = ORDER, Default = curTheme,
            Swatch = function(n) return THEMES[n] and THEMES[n][1] or nil end,
            Callback = function(v)
                if type(v) == "string" and THEMES[v] then
                    curTheme = v
                    applyTheme(v)
                end
            end})
        a1:Toggle({Title = "Top pill", Desc = "Show the name + FPS pill at the top", Flag = "UIPill", Default = true,
            Callback = function(v) launcher.Visible = v and true or false end})
        a1:Slider({Title = "Pill size", Desc = "Size of the top pill (name + FPS)", Flag = "UIPillScale", Min = 60, Max = 160, Step = 5, Suffix = "%", Default = 100,
            Callback = function(v) setPillScale((tonumber(v) or 100) / 100) end})

        local a2 = ap:Accordion({Title = "Window size", Icon = "sliders", Column = 2})
        sizeUI.w = a2:Slider({Title = "Width", Flag = "UIW", Min = MINS.X, Max = MAXS.X, Step = 5, Suffix = " px", Default = math.floor(winSize.X + 0.5),
            Callback = function(v)
                winSize = Vector2.new(v, winSize.Y)
                layoutWin()
            end})
        sizeUI.h = a2:Slider({Title = "Height", Flag = "UIH", Min = MINS.Y, Max = MAXS.Y, Step = 5, Suffix = " px", Default = math.floor(winSize.Y + 0.5),
            Callback = function(v)
                winSize = Vector2.new(winSize.X, v)
                layoutWin()
            end})
        scaleS = a2:Slider({Title = "UI scale", Flag = "UIScale", Min = 60, Max = 150, Step = 5, Suffix = "%", Default = math.floor(userScale * 100 + 0.5),
            OnRelease = function(v) userScale = v / 100 applyScale() end})
        a2:Button({Title = "Reset window", Desc = "Back to the default size and scale", Callback = function()
            resetWindow()
            notify("Window reset", "Size and scale restored", T.accent, 2)
        end})

        local a3 = ap:Accordion({Title = "Blur", Icon = "eye", Column = 1})
        a3:Toggle({Title = "Background blur", Desc = "Only active while the menu is open", Flag = "UIBlur", Default = false,
            Callback = function(v)
                blurOn = v and true or false
                blurUpdate()
            end})
        a3:Slider({Title = "Blur intensity", Flag = "UIBlurSize", Min = 2, Max = 56, Step = 1, Default = blurSize,
            Callback = function(v)
                blurSize = v
                if blurOn and isOpen and blurFx and blurFx.Parent then blurFx.Size = v end
            end})

        local a4 = ap:Accordion({Title = "Motion", Icon = "activity", Column = 2})
        a4:Toggle({Title = "Reduce animation", Desc = "Instant changes, lightest on weak devices", Flag = "UINoAnim", Default = NOANIM,
            Callback = function(v) NOANIM = v and true or false end})
        a4:Slider({Title = "Animation speed", Desc = "Faster or slower transitions", Flag = "AnimSpeed", Min = 50, Max = 200, Step = 10, Suffix = "%", Default = 100,
            Callback = function(v) ANIM_SPEED = math.clamp((tonumber(v) or 100) / 100, 0.5, 2) end})
        a4:Dropdown({Title = "Animation style", Desc = "Easing used by every transition", Flag = "AnimStyle", Options = {"Smooth", "Snappy", "Soft"}, Default = "Smooth",
            Callback = function(v) DEFAULT_STYLE = ANIM_STYLES[v] or QUINT end})

        ---------------- PERFORMANCE ----------------
        local pf = S:SubTab({Title = "Performance", Icon = "zap"})
        local p1 = pf:Accordion({Title = "FPS Overlay", Icon = "gauge", Column = 1})
        p1:Toggle({Title = "FPS Overlay", Desc = "Show the stats pill while gaming", Flag = "FpsOverlay", Default = false,
            Callback = function(v) Overlay.Show(v) end})
        p1:Toggle({Title = "Expanded details", Desc = "1% low, packet loss and GPU usage", Flag = "OvExpanded", Default = true,
            Callback = function(v) Overlay.Expand(v, booting) end})
        p1:Slider({Title = "Overlay size", Desc = "Scale of the stats pill", Flag = "OvScale", Min = 60, Max = 140, Step = 5, Suffix = "%", Default = 90,
            Callback = function(v) Overlay.SetScale(v) end})
        p1:Dropdown({Title = "Update rate", Desc = "How often the numbers refresh", Flag = "OvRate", Options = {"Fast", "Normal", "Slow"}, Default = "Normal",
            Callback = function(v) Overlay.SetRate(v) end})
        p1:Toggle({Title = "Lock position", Desc = "Stop the pill from being dragged", Flag = "OvLock", Default = false,
            Callback = function(v) Overlay.Lock(v) end})
        p1:Keybind({Title = "Overlay key", Desc = "Show or hide the pill", Flag = "OvKey", Callback = function() Overlay.Toggle() end})
        p1:Button({Title = "Reset position", Desc = "Move the pill back to the top-left", Callback = function()
            Overlay.ResetPos()
            notify("FPS Overlay", "Position reset", T.accent, 1.8)
        end})

        local p2 = pf:Accordion({Title = "Optimization", Icon = "zap", Column = 2})
        p2:Dropdown({Title = "Optimization mode", Desc = "Performance = no animation, no blur, slow overlay", Flag = "OptMode",
            Options = {"Performance", "Balanced", "Quality"}, Default = "Balanced",
            Callback = function(v)
                if booting then return end
                local fast = (v == "Performance")
                if Reg.UINoAnim then Reg.UINoAnim:Set(fast, true) end
                if fast and Reg.UIBlur then Reg.UIBlur:Set(false, true) end
                if Reg.OvRate then Reg.OvRate:Set(fast and "Slow" or ((v == "Quality") and "Fast" or "Normal"), true) end
                notify("Optimization", v .. " mode applied", T.accent, 2)
            end})
        local capChanged = false
        p2:Dropdown({Title = "FPS cap", Desc = "Needs executor support (setfpscap)", Flag = "FpsCap",
            Options = {"Default", "30", "60", "120", "144", "240", "Unlimited"}, Default = "Default",
            Callback = function(v)
                if not setfpscap then return end
                if v == "Default" then
                    if capChanged then pcall(setfpscap, 60) capChanged = false end
                    return
                end
                capChanged = true
                pcall(setfpscap, (v == "Unlimited") and 0 or tonumber(v))
            end})
        local r3dOff = false
        p2:Toggle({Title = "Disable 3D rendering", Desc = "Black screen, saves GPU while AFK", Flag = "Render3D", Default = false,
            Callback = function(v)
                if v then
                    pcall(function() RunService:Set3dRenderingEnabled(false) end)
                    r3dOff = true
                elseif r3dOff then
                    pcall(function() RunService:Set3dRenderingEnabled(true) end)
                    r3dOff = false
                end
            end})
        gui.Destroying:Connect(function()
            if r3dOff then pcall(function() RunService:Set3dRenderingEnabled(true) end) end
        end)

        ---------------- FPS BOOST: dunia abu-abu polos (tanpa tekstur / efek), karakter tetap berwarna ----------------
        -- v4 (anti lag / anti fps loncat):
        --  * GOVERNOR: jumlah objek per frame menyesuaikan waktu frame ASLI (Heartbeat dt), bukan waktu Lua. Biaya sisi engine (render / fisika setelah
        --    Material / Color diganti) ikut terhitung. Frame mulai berat -> jatah langsung dipotong, ada jeda; frame ringan -> jatah naik cepat.
        --    Berlaku untuk proses ON, scan, dan proses OFF (restore).
        --  * Tidak ada tabel per objek: nilai asli part dipadatkan jadi 1 angka (bayangan, reflectance, material, warna 8-bit). Tanpa tabel "seen".
        --    Objek yang sudah beres terdeteksi dari nilai propertinya (nol tulis), jadi part yang keluar-masuk workspace tidak diproses ulang.
        --  * Filter kelas di muka (cache per ClassName): Script / Attachment / Value dll langsung dilewati, tidak masuk antrean.
        --  * Scan awal DFS bertahap (tanpa satu panggilan GetDescendants raksasa). Perubahan dunia (bayangan / kualitas / terrain) diberi jeda, tidak sekaligus.
        --  * RenderFidelity tidak lagi diubah (memaksa mesh dibangun ulang = penyebab hitch besar).
        local function newWeak() return setmetatable({}, {__mode = "k"}) end
        local Boost = {on = false, level = "Ultra", keep = true, tok = 0, restoring = false, rank = 3,
            op = newWeak(), og = newWeak(), ot = newWeak(), removed = {}, -- op: nilai asli part (angka) | og: Enabled / Transparency asli | ot: tekstur asli (string)
            q = {}, qh = 1, qt = 0, count = 0, conns = {}, scan = nil, chars = newWeak(),
            gov = {n = 30, max = 450, base = 1 / 60, cool = 0, used = 0}, status = function() end}
        local GRAY = Color3.fromRGB(163, 165, 172)
        local SMOOTH = Enum.Material.SmoothPlastic
        local TCAP = 0.006 -- batas waktu Lua per frame (pengaman tambahan di luar governor)
        local EXPAND, LEAF = 2, 99 -- scan: 2 tingkat pertama diperluas lewat GetChildren, tingkat berikutnya GetDescendants per objek
        local FX_CLASS = {ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true,
            BloomEffect = true, BlurEffect = true, ColorCorrectionEffect = true, DepthOfFieldEffect = true, SunRaysEffect = true}
        local LIGHT_CLASS = {PointLight = true, SpotLight = true, SurfaceLight = true}
        local function rankOf(l) return (l == "Ultra") and 3 or ((l == "Medium") and 2 or 1) end
        local function kfmt(n) return (n >= 1000) and (string.format("%.1fk", n / 1000)) or tostring(n) end
        local function getp(i, p) return i[p] end
        local function putp(i, p, v) i[p] = v end
        local function putMat(i, v) i.Material = Enum.Material:FromValue(v) end

        -- kategori per kelas (di-cache): 0 abaikan | 1 part | 7 MeshPart | 2 efek (Enabled) | 3 lampu | 4 Decal/Texture | 5 SpecialMesh | 6 SurfaceAppearance
        local CAT = {}
        local function catOf(inst)
            local cn = inst.ClassName
            local c = CAT[cn]
            if c == nil then
                if cn == "Terrain" then c = 0
                elseif FX_CLASS[cn] then c = 2
                elseif inst:IsA("MeshPart") then c = 7
                elseif inst:IsA("BasePart") then c = 1
                elseif LIGHT_CLASS[cn] then c = 3
                elseif cn == "Decal" or cn == "Texture" then c = 4
                elseif cn == "SpecialMesh" then c = 5
                elseif cn == "SurfaceAppearance" then c = 6
                else c = 0 end
                CAT[cn] = c
            end
            return c
        end
        local function isChar(inst) -- bagian dari karakter pemain? (lookup cache, bukan GetPlayerFromCharacter)
            local set, p = Boost.chars, inst.Parent
            while p and p ~= workspace do
                if set[p] then return true end
                p = p.Parent
            end
            return false
        end

        -- nilai asli part dipadatkan jadi 1 angka: bayangan (1 bit) | reflectance (8 bit) | material (12 bit) | warna RGB (24 bit)
        local function packO(shadow, refl, mat, col)
            local rq = math.clamp(math.floor((refl or 0) * 255 + 0.5), 0, 255)
            local mv = mat and math.clamp(mat.Value, 0, 4095) or 0
            local r, g, b = 0, 0, 0
            if col then r, g, b = math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5) end
            return (shadow and 1 or 0) + 2 * rq + 512 * mv + 2097152 * (r + 256 * g + 65536 * b)
        end
        local function unpackO(v)
            local s = v % 2
            v = (v - s) / 2
            local rq = v % 256
            v = (v - rq) / 256
            local mv = v % 4096
            v = (v - mv) / 4096
            local r = v % 256
            v = (v - r) / 256
            local g = v % 256
            local b = (v - g) / 256
            return s == 1, rq / 255, mv, r, g, b
        end

        -- GOVERNOR: jatah objek per frame mengikuti waktu frame asli
        local function govTick(dt)
            local G = Boost.gov
            if G.used <= 8 then G.base = G.base + (math.min(dt, G.base * 3) - G.base) * 0.05 end -- baseline dari frame ringan saja
            local target = G.base * 1.35 + 0.003
            if dt > math.max(0.1, G.base * 5) then
                G.n, G.cool = 8, 3 -- freeze besar: jatah minimum + jeda 3 frame
            elseif dt > target * 1.6 then
                G.n = math.max(8, math.floor(G.n * 0.5))
            elseif dt > target then
                G.n = math.max(8, math.floor(G.n * 0.8))
            else
                G.n = math.min(G.max, G.n + math.max(6, math.floor(G.n * 0.15)))
            end
            G.used = 0
        end

        -- APPLY: 1 objek. true = ada yang diubah. Properti yang sudah sesuai tidak ditulis ulang.
        local function boostApply(inst, cat, rank)
            if cat == 1 or cat == 7 then
                if Boost.keep and isChar(inst) then return false end
                local shadow = inst.CastShadow
                local refl, tex, mat, col
                local need = shadow
                if rank >= 2 then
                    refl = inst.Reflectance
                    if refl ~= 0 then need = true end
                    if cat == 7 then
                        tex = inst.TextureID
                        if tex ~= "" then need = true end
                    end
                end
                if rank >= 3 then
                    mat, col = inst.Material, inst.Color
                    if mat ~= SMOOTH or col ~= GRAY then need = true end
                end
                if not need then return false end
                if Boost.op[inst] == nil then
                    Boost.op[inst] = packO(shadow, refl, mat, col)
                    if tex and tex ~= "" then Boost.ot[inst] = tex end
                end
                if shadow then inst.CastShadow = false end
                if refl and refl ~= 0 then inst.Reflectance = 0 end
                if tex and tex ~= "" then pcall(putp, inst, "TextureID", "") end
                if mat and mat ~= SMOOTH then inst.Material = SMOOTH end
                if col and col ~= GRAY then inst.Color = GRAY end
                return true
            elseif cat == 2 or cat == 3 then
                if not inst.Enabled then return false end
                if Boost.og[inst] == nil then Boost.og[inst] = 1 end
                inst.Enabled = false
                return true
            elseif cat == 4 then
                if Boost.keep and isChar(inst) then return false end
                local t = inst.Transparency
                if t >= 1 then return false end
                if Boost.og[inst] == nil then Boost.og[inst] = t end
                inst.Transparency = 1
                return true
            elseif cat == 5 then
                if Boost.keep and isChar(inst) then return false end
                local t = inst.TextureId
                if t == "" then return false end
                if Boost.ot[inst] == nil then Boost.ot[inst] = t end
                inst.TextureId = ""
                return true
            elseif cat == 6 then
                if Boost.keep and isChar(inst) then return false end
                local par = inst.Parent
                if not par then return false end
                Boost.removed[#Boost.removed + 1] = {inst, par}
                inst.Parent = nil
                return true
            end
            return false
        end
        local function work(d, rank, cat) -- mengembalikan "bobot" kerja untuk governor (objek yang tidak berubah murah)
            cat = cat or catOf(d)
            if cat == 0 or (rank < 2 and cat >= 3 and cat <= 6) then return 0 end
            if not d.Parent then return 0 end
            local ok, ch = pcall(boostApply, d, cat, rank)
            if ok and ch then
                Boost.count = Boost.count + 1
                return (cat == 6) and 4 or 1
            end
            return 0.2
        end

        -- RESTORE: 1 objek, dari tabel asli yang diberikan
        local function restoreInst(inst, op, og, ot, rank)
            local cat = catOf(inst)
            if cat == 1 or cat == 7 then
                local v = op[inst]
                if not v then return 0 end
                op[inst] = nil
                local sh, rf, mv, r, g, b = unpackO(v)
                pcall(putp, inst, "CastShadow", sh)
                if rank >= 2 then pcall(putp, inst, "Reflectance", rf) end
                if rank >= 3 then
                    pcall(putMat, inst, mv)
                    pcall(putp, inst, "Color", Color3.fromRGB(r, g, b))
                end
                local tx = ot[inst]
                if tx then
                    ot[inst] = nil
                    pcall(putp, inst, "TextureID", tx)
                    return 2
                end
                return 1
            elseif cat == 2 or cat == 3 then
                if og[inst] then og[inst] = nil pcall(putp, inst, "Enabled", true) return 1 end
            elseif cat == 4 then
                local v = og[inst]
                if v then og[inst] = nil pcall(putp, inst, "Transparency", v) return 1 end
            elseif cat == 5 then
                local tx = ot[inst]
                if tx then ot[inst] = nil pcall(putp, inst, "TextureId", tx) return 2 end
            end
            return 0
        end
        local function unboostChar(ch) -- karakter yang sempat ikut abu-abu (Character belum ter-set saat objeknya masuk) -> kembalikan
            local ok, list = pcall(ch.GetDescendants, ch)
            if ok then
                for i = 1, #list do
                    local c = list[i]
                    local cat = catOf(c)
                    if cat == 1 or cat == 7 or cat == 4 or cat == 5 then restoreInst(c, Boost.op, Boost.og, Boost.ot, Boost.rank) end -- partikel / lampu tetap mati
                end
            end
            local rem = Boost.removed
            for i = #rem, 1, -1 do
                local e = rem[i]
                if e[2] and (e[2] == ch or e[2]:IsDescendantOf(ch)) then
                    pcall(function() e[1].Parent = e[2] end)
                    table.remove(rem, i)
                end
            end
        end
        local function hookPlayer(plr)
            if plr.Character then Boost.chars[plr.Character] = true end
            Boost.conns[#Boost.conns + 1] = plr.CharacterAdded:Connect(function(ch)
                Boost.chars[ch] = true
                if Boost.on and Boost.keep then task.defer(unboostChar, ch) end
            end)
        end

        -- PERUBAHAN DUNIA: diberi jeda antar langkah supaya hitch-nya tidak menumpuk di satu frame
        local function worldOn(my, rank)
            if not Boost.fx then
                Boost.fx = {shadows = Lighting.GlobalShadows}
                pcall(function() Boost.fx.quality = settings().Rendering.QualityLevel end)
            end
            local fx = Boost.fx
            Lighting.GlobalShadows = false
            task.wait(0.5)
            if Boost.tok ~= my then return end
            pcall(function() settings().Rendering.QualityLevel = (rank >= 2) and Enum.QualityLevel.Level01 or Enum.QualityLevel.Level03 end)
            if rank < 2 then return end
            task.wait(0.5)
            if Boost.tok ~= my then return end
            local t = workspace.Terrain
            pcall(function()
                fx.water = fx.water or {t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency}
                t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency = 0, 0, 0, 0.9
            end)
            task.wait(0.3)
            if Boost.tok ~= my then return end
            pcall(function() if fx.deco == nil then fx.deco = gethiddenproperty(t, "Decoration") end sethiddenproperty(t, "Decoration", false) end)
        end
        local function worldOff()
            local fx = Boost.fx
            if not fx then return end
            Lighting.GlobalShadows = fx.shadows
            task.wait(0.4)
            if fx.quality then pcall(function() settings().Rendering.QualityLevel = fx.quality end) end
            task.wait(0.4)
            if fx.water then pcall(function() local t = workspace.Terrain t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency = fx.water[1], fx.water[2], fx.water[3], fx.water[4] end) end
            if fx.deco ~= nil then pcall(function() sethiddenproperty(workspace.Terrain, "Decoration", fx.deco) end) end
            Boost.fx = nil
        end
        local function pruneRemoved() -- SurfaceAppearance yang induknya sudah hilang (streaming) dibuang dari daftar restore
            local rem = Boost.removed
            if #rem < 2000 then return end
            local keep = {}
            for i = 1, #rem do
                local e = rem[i]
                if e[2] and e[2].Parent then keep[#keep + 1] = e end
            end
            Boost.removed = keep
        end
        local function guardWorld() -- game kadang menyalakan lagi bayangan / efek layar (mis. setelah teleport atau ganti map)
            if Lighting.GlobalShadows then Lighting.GlobalShadows = false end
            for _, e in ipairs(Lighting:GetChildren()) do
                if FX_CLASS[e.ClassName] and e.Enabled then
                    if Boost.og[e] == nil then Boost.og[e] = 1 end
                    e.Enabled = false
                end
            end
        end

        -- SCAN AWAL: DFS dengan tumpukan frame { list, i, lv }, dikerjakan bertahap mengikuti jatah governor
        local function posOf(c)
            if c:IsA("BasePart") then return c.Position end
            if c:IsA("Model") then return c:GetPivot().Position end
        end
        local function sortNear(list, lv) -- yang terdekat dari kamera dikerjakan lebih dulu (daftar kecil saja, supaya tidak hitch)
            local n = #list
            if n < 2 or n > 800 or lv > 3 then return end
            local cam = workspace.CurrentCamera
            if not cam then return end
            local o = cam.CFrame.Position
            local dist = {}
            for i = 1, n do
                local ok, pos = pcall(posOf, list[i])
                dist[list[i]] = (ok and pos) and (pos - o).Magnitude or 1e9
            end
            table.sort(list, function(a, b) return dist[a] < dist[b] end)
        end
        local function startScan(manual)
            Boost.count = 0
            local wsKids = workspace:GetChildren()
            sortNear(wsKids, 1)
            Boost.scan = {manual = manual, ui = 0, stack = {
                {list = Lighting:GetChildren(), i = 1, lv = EXPAND + 1},
                {list = wsKids, i = 1, lv = 1},
            }}
        end
        local function finishScan(s)
            Boost.scan = nil
            Boost.status()
            local msg
            if s.manual then
                msg = (Boost.count > 0) and ("+" .. kfmt(Boost.count) .. " objects") or "Nothing new"
            else
                msg = Boost.level .. " \194\183 " .. kfmt(Boost.count) .. " objects" -- "Ultra · 12.4k objects"
            end
            notify("FPS Boost", msg, T.accent, 2.5, "zap")
        end
        local function scanStep(s, rank, t0, used, cap) -- return used, selesai?
            local st, it = s.stack, 0
            while used < cap do
                local f = st[#st]
                if not f then return used, true end
                local c = f.list[f.i]
                if c == nil then
                    st[#st] = nil -- frame habis
                else
                    f.i = f.i + 1
                    used = used + work(c, rank)
                    local lv = f.lv
                    if lv ~= LEAF then
                        if lv <= EXPAND then
                            local ok, ch = pcall(c.GetChildren, c)
                            if ok and #ch > 0 then sortNear(ch, lv + 1) st[#st + 1] = {list = ch, i = 1, lv = lv + 1} end
                        else
                            local ok, ds = pcall(c.GetDescendants, c)
                            if ok and #ds > 0 then st[#st + 1] = {list = ds, i = 1, lv = LEAF} end
                        end
                    end
                end
                it = it + 1
                if it % 64 == 0 and os.clock() - t0 > TCAP then break end
            end
            return used, false
        end

        -- OBJEK BARU (streaming / teleport / spawn): langsung di-apply kalau jatah frame masih ada, sisanya antre
        local function push(d)
            local rank = Boost.rank
            local cat = catOf(d)
            if cat == 0 or (rank < 2 and cat >= 3 and cat <= 6) then return end
            local G = Boost.gov
            if Boost.qh > Boost.qt and G.cool == 0 and G.used < G.n then
                G.used = G.used + work(d, rank, cat)
            else
                local n = Boost.qt + 1
                Boost.qt = n
                Boost.q[n] = d
            end
        end
        local function drain() -- tiap Heartbeat: antrean live dulu (prioritas), sisa jatah untuk scan awal
            local G = Boost.gov
            if G.cool > 0 then G.cool = G.cool - 1 return end
            local s = Boost.scan
            if Boost.qh > Boost.qt and not s then return end
            local t0, rank, cap, it = os.clock(), Boost.rank, G.n, 0
            while Boost.qh <= Boost.qt and G.used < cap do
                local h = Boost.qh
                local d = Boost.q[h]
                Boost.q[h] = nil
                Boost.qh = h + 1
                if d then G.used = G.used + work(d, rank) end
                it = it + 1
                if it % 32 == 0 and os.clock() - t0 > TCAP then break end
            end
            if Boost.qh > Boost.qt then Boost.qh, Boost.qt = 1, 0 end
            if s and Boost.scan == s and G.used < cap and os.clock() - t0 < TCAP then
                local used, done = scanStep(s, rank, t0, G.used, cap)
                G.used = used
                if done then
                    finishScan(s)
                elseif t0 - s.ui > 0.6 then -- status di deskripsi toggle (tanpa toast)
                    s.ui = t0
                    Boost.status("Optimizing... " .. kfmt(Boost.count))
                end
            end
        end

        function Boost.enable()
            if Boost.on then return end
            Boost.on = true
            Boost.tok = Boost.tok + 1
            local my = Boost.tok
            Boost.rank = rankOf(Boost.level)
            Boost.q, Boost.qh, Boost.qt, Boost.scan = {}, 1, 0, nil
            local G = Boost.gov
            G.n, G.cool, G.used = 30, 0, 0
            task.spawn(function()
                while Boost.restoring do task.wait() end
                if Boost.tok ~= my then return end
                for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end -- cache karakter dulu, baru scan
                local cs = Boost.conns
                cs[#cs + 1] = Players.PlayerAdded:Connect(hookPlayer)
                cs[#cs + 1] = workspace.DescendantAdded:Connect(push)
                cs[#cs + 1] = Lighting.DescendantAdded:Connect(push)
                cs[#cs + 1] = RunService.Heartbeat:Connect(function(dt) govTick(dt) drain() end)
                task.spawn(function() worldOn(my, Boost.rank) end)
                task.spawn(function() -- penjaga: bayangan / efek layar yang dinyalakan ulang game
                    local tick = 0
                    while Boost.on and Boost.tok == my do
                        task.wait(1.5)
                        if Boost.tok ~= my then break end
                        pcall(guardWorld)
                        tick = tick + 1
                        if tick % 20 == 0 then pcall(pruneRemoved) end
                    end
                end)
                startScan(false)
                Boost.status("Optimizing...")
            end)
        end
        function Boost.rescan() -- scan ulang tanpa restore: yang sudah beres cuma dibaca, tidak ditulis
            if not Boost.on or Boost.restoring then return end
            startScan(true)
        end

        local function pace(list, fn) -- jalankan fn(item) bertahap mengikuti governor (dipakai proses OFF)
            local G, i, n = Boost.gov, 1, #list
            while i <= n do
                govTick(RunService.Heartbeat:Wait())
                if G.cool > 0 then
                    G.cool = G.cool - 1
                else
                    local t0, used, it = os.clock(), 0, 0
                    while i <= n and used < G.n do
                        local e = list[i]
                        list[i] = false
                        i = i + 1
                        if e then used = used + fn(e) end
                        it = it + 1
                        if it % 32 == 0 and os.clock() - t0 > TCAP then break end
                    end
                    G.used = used
                end
            end
        end
        function Boost.disable()
            if not Boost.on then return end
            Boost.on = false
            Boost.tok = Boost.tok + 1
            for _, c in ipairs(Boost.conns) do pcall(function() c:Disconnect() end) end
            Boost.conns = {}
            Boost.q, Boost.qh, Boost.qt, Boost.scan = {}, 1, 0, nil
            Boost.restoring = true
            Boost.status("Restoring...")
            local op, og, ot, removed, rank = Boost.op, Boost.og, Boost.ot, Boost.removed, Boost.rank
            Boost.op, Boost.og, Boost.ot, Boost.removed = newWeak(), newWeak(), newWeak(), {}
            local G = Boost.gov
            G.n, G.cool, G.used = 30, 0, 0
            task.spawn(function()
                local function each(tbl)
                    local keys = {}
                    for k in pairs(tbl) do keys[#keys + 1] = k end
                    pace(keys, function(inst)
                        if inst.Parent then return restoreInst(inst, op, og, ot, rank) end
                        return 0
                    end)
                end
                each(op) -- part (bayangan / reflectance / material / warna / tekstur mesh)
                each(og) -- efek, lampu, decal
                each(ot) -- sisa (SpecialMesh)
                pace(removed, function(e) -- SurfaceAppearance dipasang kembali
                    pcall(function() if e[2] and e[2].Parent then e[1].Parent = e[2] end end)
                    return 4
                end)
                worldOff()
                Boost.restoring = false
                Boost.status()
                notify("FPS Boost", "Off", T.accent, 1.8, "zap")
            end)
        end
        function Boost.reapply()
            if not Boost.on then return end
            Boost.disable()
            task.spawn(function()
                while Boost.restoring do task.wait() end
                Boost.enable()
            end)
        end
        local bst = pf:Accordion({Title = "FPS Boost", Icon = "zap", Column = 2})
        local boostFlag = false
        local BOOST_IDLE = "Flat gray world, no effects. Characters stay colored"
        local boostTg = bst:Toggle({Title = "FPS Boost", Desc = BOOST_IDLE, Flag = "FpsBoost", Default = false,
            Callback = function(v)
                boostFlag = v and true or false
                if booting then
                    if v then -- saat load config (mis. setelah teleport): tunggu game selesai load + pilihan level & karakter terbaca dulu
                        task.spawn(function()
                            if not game:IsLoaded() then game.Loaded:Wait() end
                            task.wait(1.5)
                            if boostFlag then Boost.enable() end
                        end)
                    end
                    return
                end
                if v then Boost.enable() else Boost.disable() end
            end})
        Boost.status = function(msg) pcall(function() boostTg:SetDesc(msg or BOOST_IDLE) end) end -- progres tampil di deskripsi toggle
        bst:Dropdown({Title = "Boost level", Desc = "Light = effects off, Medium = no textures, Ultra = gray potato", Flag = "BoostLevel", Options = {"Light", "Medium", "Ultra"}, Default = "Ultra",
            Callback = function(v) Boost.level = v if not booting then Boost.reapply() end end})
        bst:Toggle({Title = "Keep characters colored", Desc = "Players stay normal while the world turns gray", Flag = "BoostChars", Default = true,
            Callback = function(v) Boost.keep = v and true or false if not booting then Boost.reapply() end end})
        bst:Button({Title = "Re-scan world", Desc = "Optimize objects that loaded after boosting", Callback = function()
            if Boost.on then Boost.rescan() else notify("FPS Boost", "Turn it on first", T.warn, 2, "zap") end
        end})
        gui.Destroying:Connect(function() if Boost.on then Boost.disable() end end)

        ---------------- GRAPHICS & AUDIO ----------------
        local gx = pf:Accordion({Title = "Graphics & Audio", Icon = "gauge", Column = 1})
        local qOrig
        local qOpts = {"Default"}
        for i = 1, 10 do qOpts[#qOpts + 1] = tostring(i) end
        gx:Dropdown({Title = "Graphics quality", Desc = "Roblox graphics level (1 = lowest)", Flag = "GfxQuality", Options = qOpts, Default = "Default",
            Callback = function(v)
                pcall(function()
                    local r = settings().Rendering
                    if v == "Default" then
                        if qOrig then r.QualityLevel = qOrig qOrig = nil end
                    else
                        qOrig = qOrig or r.QualityLevel
                        r.QualityLevel = Enum.QualityLevel[string.format("Level%02d", tonumber(v))]
                    end
                end)
            end})
        local focusConns = {}
        gx:Toggle({Title = "Unfocused FPS limit", Desc = "Drops to 15 FPS while Roblox is in the background", Flag = "UnfocusFps", Default = false,
            Callback = function(v)
                for _, c in ipairs(focusConns) do c:Disconnect() end
                focusConns = {}
                if not v or not setfpscap then return end
                focusConns[1] = UIS.WindowFocusReleased:Connect(function() pcall(setfpscap, 15) end)
                focusConns[2] = UIS.WindowFocused:Connect(function()
                    local c = F.FpsCap
                    pcall(setfpscap, (c == "Unlimited") and 0 or (tonumber(c) or 60))
                end)
            end})
        local volOrig
        gx:Toggle({Title = "Mute game audio", Desc = "Sets the Roblox master volume to 0", Flag = "MuteGame", Default = false,
            Callback = function(v)
                pcall(function()
                    local ugs = UserSettings():GetService("UserGameSettings")
                    if v then
                        volOrig = volOrig or ugs.MasterVolume
                        ugs.MasterVolume = 0
                    elseif volOrig then
                        ugs.MasterVolume = volOrig
                        volOrig = nil
                    end
                end)
            end})
        local fbConn, fbOrig
        gx:Toggle({Title = "Fullbright", Desc = "Bright, shadowless lighting at all times", Flag = "Fullbright", Default = false,
            Callback = function(v)
                if fbConn then fbConn:Disconnect() fbConn = nil end
                if v then
                    fbOrig = fbOrig or {Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient}
                    fbConn = RunService.Heartbeat:Connect(function()
                        Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows = 2, 14, 9e9, false
                        Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178), Color3.fromRGB(178, 178, 178)
                    end)
                elseif fbOrig then
                    Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = table.unpack(fbOrig)
                    fbOrig = nil
                end
            end})
        local fovConn, fovOrig, fovVal = nil, nil, 70
        local function fovApply(on)
            if fovConn then fovConn:Disconnect() fovConn = nil end
            local cam = workspace.CurrentCamera
            if on and cam then
                fovOrig = fovOrig or cam.FieldOfView
                fovConn = RunService.RenderStepped:Connect(function()
                    local c = workspace.CurrentCamera
                    if c then c.FieldOfView = fovVal end
                end)
            elseif fovOrig and cam then
                cam.FieldOfView = fovOrig
                fovOrig = nil
            end
        end
        gx:Toggle({Title = "Custom field of view", Desc = "Keep the camera FOV at the value below", Flag = "FovOn", Default = false,
            Callback = function(v) fovApply(v) end})
        gx:Slider({Title = "Field of view", Flag = "FovVal", Min = 40, Max = 120, Step = 1, Default = 70, Suffix = "°",
            Callback = function(v) fovVal = tonumber(v) or 70 end})
        gui.Destroying:Connect(function()
            if fbConn then fbConn:Disconnect() end
            if fbOrig then pcall(function() Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = table.unpack(fbOrig) end) end
            fovApply(false)
            if volOrig then pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = volOrig end) end
        end)

        ---------------- NOTIFICATIONS ----------------
        local nf = S:SubTab({Title = "Notifications", Icon = "bell"})
        local n1 = nf:Accordion({Title = "Toasts", Icon = "bell", Column = 1})
        n1:Toggle({Title = "Show toasts", Desc = "Pop-ups at the corner of the screen", Flag = "NotifToasts", Default = true})
        n1:Dropdown({Title = "Toast position", Desc = "Where the pop-ups appear", Flag = "NotifPos",
            Options = {"Bottom right", "Bottom left", "Top right", "Top left"}, Default = "Top right",
            Callback = function(v) Toast.setPos(v) end})
        n1:Slider({Title = "Toast duration", Desc = "How long each toast stays", Flag = "NotifDurPct", Min = 50, Max = 200, Step = 10, Suffix = "%", Default = 100})
        n1:Toggle({Title = "Notify on load", Desc = "Toast when the script finishes loading", Flag = "NotifLoad", Default = true})

        local n2 = nf:Accordion({Title = "History", Icon = "list", Column = 2})
        n2:Button({Title = "Send test toast", Desc = "Preview the position and duration", Callback = function()
            notify("Test", "This is how a toast looks", T.accent, 3)
        end})
        n2:Button({Title = "Clear history", Desc = "Empty the list behind the bell", Callback = function()
            notifs = {}
            unread = 0
            updateBadge()
            rebuildNotifs()
        end})

        ---------------- ACCOUNT ----------------
        local ac = S:SubTab({Title = "Account", Icon = "user"})
        local c1 = ac:Accordion({Title = "Profile", Icon = "user", Column = 1})
        Stream.infos[1] = c1:Info({Title = "Username", Value = LPS.Name, Copy = true})
        Stream.infos[2] = c1:Info({Title = "Display name", Value = LPS.DisplayName, Copy = true})
        Stream.infos[3] = c1:Info({Title = "User ID", Value = tostring(LPS.UserId), Copy = true})
        c1:Info({Title = "Account age", Value = tostring(LPS.AccountAge) .. " days"})
        c1:Info({Title = "Membership", Value = (LPS.MembershipType == Enum.MembershipType.Premium) and "Premium" or "Standard"})
        c1:Info({Title = "Role", Value = tostring(C.Role or "OWNER")})
        c1:Info({Title = "Plan", Value = tostring(C.Plan or "Lifetime")})

        local c2 = ac:Accordion({Title = "Session", Icon = "activity", Column = 2})
        c2:Info({Title = "Place ID", Value = tostring(game.PlaceId), Copy = true})
        c2:Info({Title = "Server ID", Value = (#game.JobId > 0) and (game.JobId:sub(1, 8) .. "...") or "Studio",
            Callback = function()
                if #game.JobId > 0 then
                    copy(game.JobId)
                    notify("Copied", "Server ID copied", T.accent, 1.4)
                end
            end})
        local plInfo = c2:Info({Title = "Players", Value = #Players:GetPlayers() .. " / " .. Players.MaxPlayers})
        c2:Buttons({
            {Title = "Rejoin server", Callback = function()
                local TS = game:GetService("TeleportService")
                notify("Rejoin", "Teleporting...", T.accent, 2)
                pcall(function()
                    if #game.JobId > 0 then TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LPS) else TS:Teleport(game.PlaceId, LPS) end
                end)
            end},
            {Title = "Refresh", Callback = function()
                plInfo:Set(#Players:GetPlayers() .. " / " .. Players.MaxPlayers)
            end},
        })

        ---------------- ABOUT ----------------
        local ab = S:SubTab({Title = "About", Icon = "info"})
        local exeName = "Unknown"
        pcall(function()
            if identifyexecutor then
                local n, v = identifyexecutor()
                exeName = tostring(n) .. (v and (" " .. tostring(v)) or "")
            end
        end)
        local b1 = ab:Accordion({Title = SX.Name, Icon = "info", Column = 1})
        b1:Info({Title = "Version", Value = "v" .. VERSION})
        b1:Info({Title = "Executor", Value = exeName})
        b1:Info({Title = "Config folder", Value = CFG})
        b1:Paragraph({Title = "About", Desc = "A dark interface with a live FPS pill, 45 accent themes, per-game configs and a full settings page."})

        local b2 = ab:Accordion({Title = "What's new in v" .. VERSION, Icon = "star", Column = 2})
        b2:Paragraph({Title = "FPS Boost", Desc = "Performance > FPS Boost turns the world into flat gray graphics (Light, Medium or Ultra). Characters stay colored."})
        b2:Paragraph({Title = "12 new settings", Desc = "Anti-AFK, auto rejoin, server hop, streamer mode, copy config, animation speed and style, graphics quality, unfocused FPS limit, mute, fullbright and FOV."})
        b2:Paragraph({Title = "Smoother motion", Desc = "Opening and closing, page changes, toggles, buttons and dropdowns were re-animated."})

        local b3 = ab:Accordion({Title = "Actions", Icon = "send", Column = 1})
        b3:Button({Title = "Copy debug info", Desc = "Version, executor, place and user", Callback = function()
            copy(SX.Name .. " v" .. VERSION .. " | " .. exeName .. " | place " .. tostring(game.PlaceId) .. " | " .. LPS.Name)
            notify("Copied", "Debug info copied", T.accent, 1.6)
        end})
        local unRef = {}
        unRef.b = b3:Button({Title = "Unload UI", Desc = "Close and remove " .. SX.Name, Callback = twoTap(unRef, "Close and remove " .. SX.Name, function()
            gui:Destroy()
        end)})

        booting = false
        Stream.apply()
    end
    Window._buildSettings()
    Window._buildSettings = nil
    if F.UIPill == false then launcher.Visible = false end

    ------------------------------------------------------------------
    -- DEMO: tiruan isi video (C.Demo = true). Dashboard / GrowBlox (Farm + 6 sub-tab) / Settings
    ------------------------------------------------------------------
    if C.Demo then
        local dash = Window.Dashboard or Window:Group({Title = "Dashboard", Icon = "grid"}):Tab({Title = "Dashboard", Icon = "grid"}) -- sudah otomatis di grup "Loaded"
        local c1 = dash:Accordion({Title = "Components", Icon = "layers", Column = 1})
        c1:Button({Title = "Button", Desc = "Click me", Callback = function() notify("Button", "Clicked", T.accent, 1.5) end})
        c1:Toggle({Title = "Toggle", Desc = "Switch with a description", Flag = "Demo_Toggle", Default = true})
        c1:Slider({Title = "Slider", Desc = "Drag the knob", Flag = "Demo_Slider", Min = 0, Max = 100, Default = 40, Suffix = "%"})
        c1:Textbox({Title = "Textbox", Flag = "Demo_Text", Placeholder = "Type here..."})
        local c2 = dash:Accordion({Title = "Inputs", Icon = "sliders", Column = 2})
        c2:Dropdown({Title = "Dropdown", Flag = "Demo_DD", Options = {"Alpha", "Beta", "Gamma"}, Default = "Alpha"})
        c2:Keybind({Title = "Keybind", Flag = "Demo_Key", Default = Enum.KeyCode.F})
        c2:ColorPicker({Title = "Color picker", Flag = "Demo_Col", Default = T.accent})
        c2:Info({Title = "Version", Value = "v" .. VERSION})
        local c3 = dash:Accordion({Title = "About", Icon = "info", Column = 1})
        c3:Paragraph({Title = "Sphinx style", Desc = "Dark cards, Sphinx accent, pill launcher at the top. Tap the pill to open or close."})

        local GB = Window:Group({Title = "GrowBlox", Icon = "sprout"})
        local farm = GB:Tab({Title = "Farm", Icon = "pickaxe", Subtitle = "Clear, mine, farm, loot"})
        local cw = farm:SubTab({Title = "Clear World", Icon = "eraser"})
        local a = cw:Accordion({Title = "Clear World", Icon = "eraser", Column = 1})
        a:Toggle({Title = "Auto Clear World", Desc = "Break every tile, row by row", Flag = "CW_Auto", Default = false})
        a:Dropdown({Title = "Targets", Flag = "CW_Targets", Options = {"Everything", "Blocks", "Background", "Hazards"}, Default = "Everything"})
        a:Toggle({Title = "Clear background", Desc = "Also break the cave layer", Flag = "CW_Bg", Default = true})
        a:Toggle({Title = "Break lava / spikes", Desc = "Hit them from a safe distance", Flag = "CW_Lava", Default = true})
        a:Toggle({Title = "Break trees", Desc = "Planted trees are skipped by default", Flag = "CW_Trees", Default = false})
        local pr = cw:Accordion({Title = "Progress", Icon = "activity", Column = 1})
        pr:Section("Clear")
        pr:Label("Idle")
        local pc = cw:Accordion({Title = "Pace", Icon = "gauge", Column = 2})
        pc:Dropdown({Title = "Hit method", Flag = "CW_Method", Options = {"Hold", "Tap", "Burst"}, Default = "Hold"})
        pc:Slider({Title = "Hit interval", Desc = "Act call only, game cooldown 0.22s", Flag = "CW_Interval", Min = 0.05, Max = 1, Step = 0.01, Default = 0.25, Suffix = "s"})
        pc:Button({Title = "Test one hit", Desc = "Checks the server keeps the break", Callback = function() notify("Test", "One hit sent", T.accent, 1.5) end})
        pc:Toggle({Title = "Pick up drops", Desc = "Take drops while clearing", Flag = "CW_Drops", Default = true})
        pc:Slider({Title = "Pickup radius", Desc = "Tiles around you", Flag = "CW_Radius", Min = 1, Max = 8, Step = 0.1, Default = 2.2})

        local mine = farm:SubTab({Title = "Mine", Icon = "pickaxe"})
        local am = mine:Accordion({Title = "Auto Mine", Icon = "pickaxe", Column = 1})
        am:Toggle({Title = "Auto Mine", Desc = "Break matching blocks nearby", Flag = "M_Auto"})
        am:Textbox({Title = "Filter", Flag = "M_Filter", Placeholder = "name or id, comma separated"})
        am:Slider({Title = "Radius", Desc = "Tiles from where you stand", Flag = "M_Radius", Min = 1, Max = 12, Default = 3})
        am:Toggle({Title = "Single block", Desc = "Stop after one block", Flag = "M_Single"})
        am:Toggle({Title = "Whole world", Desc = "Ignore radius, farm until gone", Flag = "M_World"})
        local dd = mine:Accordion({Title = "Auto Dig Down", Icon = "pickaxe", Column = 2})
        dd:Toggle({Title = "Auto Dig Down", Desc = "Break the block below, fall, repeat", Flag = "M_Dig"})
        dd:Toggle({Title = "Stop before hazards", Desc = "Act call only, game cooldown 0.22s", Flag = "M_Haz", Default = true})
        local fs = mine:Accordion({Title = "Farm Selected", Icon = "target", Column = 1})
        fs:Textbox({Title = "Block", Flag = "FS_Block", Default = "Rock"})
        fs:Buttons({{Title = "Add"}, {Title = "Clear"}})
        fs:Section("Targets")
        fs:Label("Lava #4, Rock #10")
        fs:Toggle({Title = "Auto Farm Selected", Desc = "Digs top-down to every target", Flag = "FS_Auto"})
        fs:Toggle({Title = "Collect drops", Desc = "Pick up seeds / gems / blocks after a break", Flag = "FS_Drops", Default = true})
        fs:Slider({Title = "Collect range", Desc = "Tiles to walk for a drop", Flag = "FS_Range", Min = 1, Max = 12, Default = 6})
        fs:Section("Status")
        fs:Label("Off")
        fs:Label("Targets broken 0 | Dug 0 | Left ?")

        for _, nm in ipairs({{"Farm", "sprout"}, {"Loot", "box"}, {"Dirt Farm", "layers"}, {"Harvest", "wheat"}}) do
            local st = farm:SubTab({Title = nm[1], Icon = nm[2]})
            local card = st:Accordion({Title = nm[1], Icon = nm[2], Column = 1})
            card:Toggle({Title = "Auto " .. nm[1], Desc = "Turn the " .. nm[1]:lower() .. " routine on", Flag = "T_" .. nm[1]})
            card:Slider({Title = "Delay", Desc = "Seconds between actions", Flag = "T_" .. nm[1] .. "_D", Min = 0, Max = 2, Step = 0.05, Default = 0.2, Suffix = "s"})
        end
        GB:Tab({Title = "Move", Icon = "zap", Subtitle = "Movement helpers"}):Accordion({Title = "Movement", Icon = "zap"}):Toggle({Title = "Fast walk", Desc = "Move quicker than normal", Flag = "Mv_Fast"})
        GB:Tab({Title = "Utility", Icon = "wrench", Subtitle = "Small tools"}):Accordion({Title = "Utility", Icon = "wrench"}):Toggle({Title = "Anti AFK", Desc = "Prevent the idle kick", Flag = "Ut_AFK", Default = true})

        local SG = Window:Group({Title = "Settings", Icon = "sliders"})
        local cfg = SG:Tab({Title = "Config", Icon = "save", Subtitle = "Save and load your settings"})
        local cc = cfg:Accordion({Title = "Configs", Icon = "save", Column = 1})
        local cname = cc:Textbox({Title = "Config name", Flag = "Cfg_Name", Default = "default"})
        cc:Buttons({
            {Title = "Save", Callback = function() Window:SaveConfig(cname:Get()) notify("Config", "Saved " .. tostring(cname:Get()), T.ok, 2) end},
            {Title = "Load", Callback = function()
                local ok, err = Window:LoadConfig(cname:Get())
                notify("Config", ok and ("Loaded " .. tostring(cname:Get())) or tostring(err), ok and T.ok or T.bad, 2)
            end},
        })
    end

    if F.StartMode ~= "Stay minimized" then openA() end
    if F.NotifLoad ~= false then notify(LOGONAME, "Loaded successfully, press " .. toggleKey.Name .. " to toggle UI", T.ok, 4) end
    return Window
end

-- DATA GAMBAR SPHINX (PNG transparan, base64). Jangan diedit.
-- BANNER_B64 = lapisan tint banner 548x173 (logo kucing + orbit) -> diwarnai aksen tema | BANNER_B64S = lapisan statis (wordmark SPHINX + tagline BornToLead, putih)
-- PILL.B / PILL.T / PILL.S = pill 640x216: body gelap + telinga kucing (ikut tema) / tint aksen (logo kucing, orbit, garis gelombang) / tulisan SPHINX putih
BANNER_B64 = [[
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
GGOMMWZe+G936qRN4iW0BQAAAABJRU5ErkJggg==
]]
BANNER_B64S = [[
iVBORw0KGgoAAAANSUhEUgAAAiQAAACtCAYAAACA02RJAAA7jUlEQVR42u2dd5hsVZX2f6u6L1wy
EgRFBR0RURhEwFFUEAMGQMYcRkxDUBEEGREQdBRRGQyAiIAg6ifmBAoqCgqKgoKiiIyDEiQJwgW5
xHu76v3+OGvbm6JDnVN1Tld1r/d5zlP3VlfV2WeHtd+19goQCAQCgUAgEAgEAoFAIBAIBAKBQCAQ
CAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAI
BAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgE
AoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQC
gUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoHAQodFFwQWOiRZ15qwadaHslcBmJmiBwOBQCAI
SSBQhXzkl8ys3efvjWVEpRMkJRAIBIKQBALTkYYWYGY2McXfx4CVgdWAdYF1/P+tLrLRBu4C/ubX
vWZ27zS/R5PkRFLL25vaOqh1rwHIimRRUhP90UUSe+kPBkFOa5iv5QV6yfZnc7XsntEuM5Zd83O2
MbFs/XSGYCzGutrby1qYcS55fxhTW2Gtlzk713PV505fcqH7GYKQBOY7ERnLSYi/9wS/ngo8Bngc
sB6wIrBKD+tiwonJXcD/AVcDvwT+CFyakxRftJprwTpEYzJOWJICJdZwzJOFMy5BSALz1iKS2Ldr
I88AXgzsCDweWDTDT3R4oL9IvlZm016vBX4OnAmcZ2Y3Zm1g0MREUsvMOpJeD2zvbUvP1sq1zex5
2rNoqq0p/q1pPmtTaHcTwH3AEuAa4EonbX/NhZiTk4FpwVlfbAK8J2vfbHIutekfwH5mNjEXG2HW
/m2Ad3o/zmbpSdp0C7jczD7Y62bi6+RwYCOfH2PZeHem6acJfz3azH6X2tzDM70QeK3/bpqX49nv
5r+xzO/zGTP71Wz3qHksNgUOAFbIxqLjl3W1W9kauAF4r/+Gdc37RcBRwNrZ7+RzVV1j0T0GLeBG
M9s/+b81OVcljZlZW9IrgOd7m8aZ2UKrLoVuzOXQAWZ2ZxDPwLwkIrkJWtLDJb1T0m/1YExIWu6v
bUmd7JoN6XPtrt/p/u7tkr4g6en5Yu5you1bOPjraRpuLJX0R0knStpF0uqD7pOsL7ar2MY7fbNg
kGNUof2vrdj+3/XS9vR3SYskXV/xXi/P2zyLRQxJ/13hHtdKWkdSq+nxyMZi54r9c9Usv7vfANbU
u3sZg0ETNZezj5F0V5/t/1B3+8djGwvMEzKStKi2pEcA+wFvAtbqsgwk7ayfRWwzWBhz7WlNYDdg
N0nfAj5sZhfnWsYAu2Cpax4TQ7auk9a3KrCpX3sC10j6MvBZM/vzgPtkeabJ97KRJa19yZD0WWp/
u8d5mj63pMLY3ElxXNmhN7+V9LllJe91b8n52QYeBRxvZq90YjMxB2OxrORYpP65bbq/u6w6WtL2
wK5+jzLyKFkSPiDpTDP7QxNWpCwgQMCpFMfb95dse9vH/yIzO8Qtx52pTLOBwKiSkTE3jS6SdADw
WzezruXCJBGEcR54jFEHWn6fMR54PPJS4JeSPiVpHTd5DpI4pOcbtiuZnpNZPgn3jYCDgUslHSvp
Yd4ng9CGW320dVhIXBPt72fO1D0mK/pceYWk//BjtLERGosp+ygdS/gc3we4neI4qEz/LPLPrwCc
kJxLG7AiJYXhYGA7H58VS87PRCz3nuySyaOaICSBUScj476RPRH4KfBRiiiZpCGPz+E8zy0xSTN4
G/BrSS9OvgoDEiQTQz5U1kXWEjlZxQXzpZLeYmYd929o9XmvUUbV9jc5z8vOtypkIpH6YyU9PFkX
RmQMp22nWzJaZnY98J+Z1UEl+2YCeDpwoBOF2gibK30TkrYE3lfCYjSVJe8DZnbpVBbRICSBUScj
E5JeAlwAbNtFRIZpYxrLBPlGwOmS3t+lMS0kJHKSHCUfCnxa0hclrewWr5BPQ7z8GiBZyWl0LeAk
XyvzYk4kC6mZfQc4kUknz7IypQ0cJumJLgsH3j+5zxHwWbfMWMkx7fh6/wXwEbfqdOaSUQcCdZCR
PYFvAWtkVohh3tzHmfQzea+k0/y9fknJqHqoWxcx+Q/gp5Ie4aRkrOJvBoaLkFTda5IlYCdJ+/qa
ny++j22f3wdQpA8YZ+roptnm+UrAiTUe3eRHNU/y8WhVmCtLgTe4hWjKnERBSAKjTEbe4NpF2uDH
RuQRkh/LcopQyC/6e/34T4x6yFwiJhPANsDZkh6e/EqCkNQyB9THvCnrQNnP2kyWgP+RtGVdloAa
5vNsVpJUfuJuiqOb5QzZ0U12VLMVcCjVjmqSo+87zezPLr87g2StgcBckZG0QJ4LnJIJxlGby0bh
nLYceCXwaRcmC31NJlKyKXCGpMU+7mH1WLhIxwMrAidLWoFmnDjrf7DJo5ufAx+iv6Ob/5a0xaAc
gLOjmjHgBCbzG5Xp90RgvmVmJydlciZNLRAYFTLSKl60HnBaxtT7nccpGqbNZGhid3K0Ttff2wOy
SiRSsoekt7uAGlvgQ51IyVYUvgOdkmM86htVu+JzNGkhqfpMVdHyOfFkivD5+UTe05r/EHCJz/92
hfm+QkbYBkHi01HNgcDWFawjKbpxCbCvt6cz2yAHAiOkUFgH+DCFE+REH3M4kZC0aMaYDEvrDg9O
ESL531MdhxQt0o9gTwLo426SDlIySUp2k/SyBdYnnT7mdBPfYY7uk44n3inpufNlTvjRjcxsGfBm
JnO8VDm62Ro4rN+jG89r0h1V06owj1vA283sBic4ndkWfSAwEtYRF0CbUyQbq+ozouy76ftLgcuB
64BfATcDf6dIGrWMwlS8KoXj7JrAJsBmFA5eD80WaptqeU4ss5Z8WtK2DW4UnT42wF6eqZ+8Lyl/
yTGSzgX+ESmmR3cJD2hOpTlxom+Wd82HOeEO3ONm9ntJ7wKOqWCRSEc375b0zelCa3uQtUZxJLaI
4lh8RR6Y4r4nq4/zi2+Y2ZdnO6oJQhIYuTXrr/tm2nPZ+dvOiMjfgO8BpwOXmNlNFUjSWq6RvAx4
lROWXDOoov39G/B6M/tcr4u4q3+qbPp1W0rbzF4DaLq2TQAbAAeb2YGuEc8mYEedsEz0uUaaWIdN
OrV2z4k2RVHMj5nZHnOYxXXQY5j8SY712j8vKElKcsXmM5L+LRGMkoQtKX8fAbasIGuT/LsW2Ks7
G2sQksCoW0fMF8i6vvlXEXBpYd8JfBw4zsxu69IKcm0+9x/pThWfTKxLgLMpIkKOoEh6tp9rFFVM
pkn7O0zS14B7a9T+ktD4CfB9JpOVVfmd7mdY5FakVFV5pa4xKLuRCXiLpE+Y2U1zUWwtMDAiM0hS
sruk083sezWUYpgLK0mqk2XAW4DfUFhkVaL/8qObA83sI2UIW1Y4b1tgf6pH1YwDe5rZkjJjE4Qk
MApIi2wH4CEVFkn6/E+Avc3sirT40gLyTb+KaTNV8f0rcJATiZMoHDLLaha59vfKZCWpSftLhORc
MzuqRjK5EbAzsBfFMVcVB9UJYDWKHCUf9e935rGFpFG+P4KEJK+pcoIf494xH4hqyr1jZtdK2ofC
eb+sHEnKxX9L+q6ZXd5L32RRNStTRNWk3ykzdqmtx5rZ2SWtvOHUGhgpbEf5yIBERr4PPM/MrpA0
nqwufqmi8FD6DU8BP25mv/F2foXy3vL5JrH7NBaIQa/lxd4f6XVQ15j38TVmdhzwFApn5FaFPkmb
z6tdaM72/YVqPanidNipMDer3KtVw7N2KI7zUhbXYYiuyi2rlSJdslDgLwFfpnrUzYrAqSXCpJMl
48PA5pR3ZE2WkUuBXo9Xg5AERg5JaG5BuZTFSRv/G/CmbKFPDPoYxMnJhGs395jZayiOc8ouymS1
eaqkzRtIod5xDWbC+2VQVzvVpPE+v9fMDqE40qraJ1sAm/ZQ6yYsJAsDyXL6ckm7zbNIrJQQ8K3A
VZQ/Uk3Efxvg3bOFSWf5nXah8NOboHwFYgH3AbuZ2f1Mk401CElgZOFadkfSSsDDujSAXgiJUfiL
3CxpURnzYUVikles/Q+KyJ1WSWGSrDq7NLBOWzX3RycrIrjIzI4Bjq1ASpLX/vNrbLcxHDJxFOTy
sOR6SWvr45LWL0TG6NdAShYfM/sHRShwh/LW4URKDvWEaVNmPc7yO60NHO/3KNuHSWYdaGZ/mCkb
axCSwHzA6hRFtsoIw7TpndlLUp5BbsIU5s9bgfcweeRQVtg/u8tCNJuGUgXjDfWJgJRB8lDgJiYd
VsvgSTVurguRkKihNqrGvhJFhe/jKyTRG7Z+7VZuxs3sPOAjFUh8njDtFA/jneroJvmXfAp4BOX9
vJKycKaZfTJZW+YrEw8sbOQFpFYtKRAMuA240jfEJn0LkjbyFeBP3p5lTGZ6nelKydY2k7SaW4jm
Q5rspPUtdeEH5X1ktsySNtmQa++BSdS59tJG/RJJb56nBfgOp8iVVNafJPXNVsD+3Uc3WV2w11Ok
Lih7VJOs0LcAe/qarEzGgpAERgVjJbX5tCiWUaRmn4vNt2Vmy4HveNtXYDLT60zXIn9djyJ8r861
2rQMSOTqOz5GZXMsrMdkGPFsny07V0pHWg2Zdt2k70zZPq5bGUjHE8dK2ngICvDZAOUIZnYfRaSa
+uib90l6YnasnIj9oymOUaskm0zWlD3M7MbM2lIJEfYbGBVMOLFYoaRAWNktK0vmQrvx1+OB64FV
KMJXU/tsCuG1nAfW1blmDjabWjdbd0q92p/t0ZQzES+myM1wN9MfhfVTMXkY+jmccqsTgFWAk7z4
JvMki2s6urlA0oeBQygXCpzLws9KekYXQTyZIqlj2aiadFTzeTM7YxC5YIKQBIZ+A8ssHfeXJCQd
Cr+Tx0u60N9rNyhIknbzV+C4Pn9rXoSypggZM7tH0g1OSMpsGKsCawM3xNIYScJQJ1LUzbMoSt0f
VSX0dEiRjm7eB+xIYTktQ+RT3zyFwvH0CCds+1L4qvWTjfUdyTG234eMI5vAqOAOinPKMhpk2sTf
kBxN54RReY6SilevgryqcjGXROfeijJrvitSTfnAtPpYE50Gn6lskbkO8AFJm04XWTJqY5cV4JsA
3khhIVSFvklRNxtLehRFzpGysjHd14C9PBLIBqE0BSEJjIpGfW+mFavEAuwAe0h6lZktk7So6bPl
lKOk4tXrsy4kR8440hg98lMVy0q2MR3jLaYoVGnzZW1kWVwvp4hUqxJ1Y943nwNOpTjGKTsPEoE5
xsx+6MdJA7FCBSEJjJLQ/GNJrSAXRp+T9GozW56SjaVsotG9c4ZFFTXzdo/zJUjC6CKN8eeBC5is
0l3GErA98K75lDAt8yc5GvgR5aNu0tHKthRHNWVzjiQycjlFqYyBHokFIQmMkoD+BeUytebfXQx8
WdKXJG3tCbtSNlHL0p23RpSkjEybnRAuAtat0Pa7gdvnuVzrxym37H2q9lXdR33pWW4H3pFZPnp9
xhRZcriv9/mUxTVFqu1JcZRdJc9RKhtgJcdEFP4mb/TIHw3SaTgISWCUtKVzgHson1ArF2avAS6S
9H1Jr5P08OxIpe1ERU5Oxrprs8xDi0qjz5Mdlz0S2LhCG5YCf6+4AfekXfvGNZbNgUau7N4hlyfx
EDO7hCJvTZn06XlSsM97pmfNk3w+HYrw2mucrJXNBJ32/qrZWN9nZhdXzcYahCQw6gtQfnZ6I/DN
ihpasqyk0LYXAP8P+F9JP5d0uKRdJT3SU5ynwnsPqM2StIEFQlbqQJI52/tm0e6RkCTysYTCr6AW
zdPM7svGvd3wtczP4u+uSLiqELSm5mzVjeteX1fvBH5NOb+JFFnyBN9E58yxvQaZmI5uvgCcSXl/
kipK4biPwZF1RS9F2G9gVJCE7ZHAqzMrSVmBmr6XBORqwNP9gqI41NWSrqGoQ3MZRbbXa/26y8z+
MZ0TV5YhssOAzZk1bEaNW0iydr61wobWAi71I5+ZyppXVbRWkrQDRXh5a5p250eGmmLDtR76tpX9
fSx7b5EL+WdUHJuqJH2YCckyX0PLJL3JN8QVSqz9tHH+l6Tvei6PsUE5Yc4wv5tY9+noZi/gDxTl
NepInZ+nXtgrHX/VIduCkARGRSP4p4e5pC8A/0mRRKyKY2S+ESRykpy7FgOb+vUgbQ24S9KfKWqx
XEtRavt64PfAbd2bpBOUznzJI9KXVJNW8EinvSiqkFbRWH9eUpD2smklAb4ucO4QWpMWvCIiabGv
/YOBo+k9b4ZlxORUSVsC982ThGlJJt4g6V3AZ7xfBj1vknXk3Wb221mUgSAkgYW0p6kFvJvC5P9Y
Js81K6/rru+r68rXykp+rTvF79wJXCXpD8DPgIuB36WF65pMy8lJHYKwKuGZaGDQjKLY4DJJTwE+
SjmHupRifgI4v4fnVR/Wn7napDQAMtIaoectsz6hKMw4TpFg8MUUESK9rv1kJdkYONLM3t5AwrRG
+jU7ujlZ0guAlw1AJk5FRn5sZh/zMait34KBB0ZKIyhe7DaKQlBLGfzZaSIOqXbOeEbcE0lJad3T
JQpz6ZOA1wEnOiG5VNKRkp7s/icpqme8Bn+TyvVPUq6G5AfT59XKQqrHk2nXa2bsDPyYIttqmeOC
RD4upfD5sRotTjZHV6vr6mfznlfLPp8HftSyO+WjS5Kc2FvS8+dp1M3eFJbbKk6u08kUo/DbenOq
mF6nZSkISWDUSEk6v/wN8FKKc82m0kNbZlHJyUoSjKlKb3LU3Aw4ELhY0nmSdpO0Skp4NiQCMQmY
ieS02+fVyUKqJ3y8Hi7pE8B3KXx2yoYbpr4/1ds6W79F4rT5g1aukPjavxrYh8nQ3jJzSBS1btZk
/kXd3OxkzQa0BpI/yj5mdh19Fs7rBXFkExhVUjJuZj+W9CLgyxTHKBNzOKdzTTe3pnS8Tdv5daik
Y31zvcdJySC0jqrkZgVJqwCLJC2fYjMYm0JbzUNTrUsArkxR4GxNYEvgmcDz/P+qoAgloXgb8BV/
b7ZNaKESknaFz080NN+qrsuJadb+FyW9xJWSXo8oEoF5FPAJM3uTH0FMjPrAZ/1ylqTPAHvQ39FN
+u7nzOxLdfqNBCEJzAdSMuGL5BxJTwe+RnFkkkjAXFsfuglK2iweR3EO/nZJh5jZtylUtVbDjq9p
7b8NeO00WpVNQ0haXYQkJwHJz8amEXBVtLRx4FgzW9KUYFxAaCo6a5DJ3jruS7Y38FTgYfQeXZJ8
kd4o6Uwz+0bNUTeNElLvlwMoMrE+gWpRN+k7VwH7uxWpkf6JI5vAqJOSMTO70q0Px2RkpMNwVfkc
y9o1ATwe+JakE/wYp9PnEU7VjWVV4BHABv6aXxsA62fXen6tS1Fxd22KasprZf9fmclMkG2/ejlm
mU4wjgF/BY5uUjAGhpcwZb5kf6OItiubxTWF/n9a0sMzgjPq8lAUxypLKayJaR1WWXfm1pE7KBzS
G7E6BiEJjPoibLt1YamZ7UeRw+HHTB43KNsUhwGpWm3asPcCfixp/T4rk1a1riSL0nSXKl6tjIRZ
H89kwFvN7E4XtuEfMoOGXGHsm7KQdGpY9+Nm9gPgk5TP4toB1gFO8jk1aF+Sxn1TXA5OSHqkW4/K
1qnpJmx7SXpYZnkJQhII9CCcOh7hMWZmF5rZ84CdKXJKWLYppjPzYdjU0oa9nMLsfK6k9VLhvya7
jwdHeORX1aiRfrHcidsJfi4+X8zqgQESMLcqvpui8GYZUpKObnaStOeoR92ktAL+egqFRbNqkrRE
2DagOCqtSmyCkAQWLClRsjB4WOiZZvYc4FkUFUP/zmR0TDLxTmTWk7kiKYu8HZsCP5D0kEzALFSk
hHcXAO9wglZGw16oVpQqxfWqzrPWMKx5f70XeGOFtZyi846StHGfFspuNJ0IseW+VftROJFP0J8f
XSJsL5f02nQ8HoQkEChpLcmK45mZnWdmb6QIwX01cBpwgwvi8cx6Yjwwt0iTRGXcN+EnASenML6a
N6NhJyO/A15iZsvyzadH9OP02hmCS320nRIkYxQIic2y3tPRza+Bj1CtAN/qFP4kuZVhUISkdsUi
WQ89C+1HGFxitNSXn5L0LwMmbEFIAguKmLTzqr1mdouZfdXMXkfhULo98D7gLOBGJqM5xqcgKp0u
otLPpjGbpeSlkt48zxI39UqoJrwfLgZeYGZ/n4Poo9YQXIOMSBn5pdzDZ9Ja+SBwOdUK8D0HeKdb
GUZm3SXy5OHLn6Go8zMoIpQsyWsCn/M+rrWIaIT9BuY9MckWbsvfu4siBfn5/rdVgcdQhMk9zq0p
6zpxeQiw4jTkPTnMdof49rMZdoAjJH0HuL1EzY1R3YxSHyYi+HmKRExL+yAjVQVmm8J61slI6FRl
BHpNTa9ZPpv/PTk7C1iDwgegDmfLQfVVUxjrYY1LEmZ2n6Q3AL/0/ixbgO8IST8zs19JWoH+Irqa
Wo8tV14OB7Zi8LmYEmF7BnCImR1eZ9r9ICSBhUJM0saXk5OUCvkuiuJ4v+/SPlZ37WBTijDYTZy0
bAD8C0XW0fEuIdTpQ8tNiZvW9035/SUW/6gRkm4icitwsJmd7H3fj2XEKrTFKPyMtgLuyQhKP8d2
mqZdU5GbVO13guJo8fMMRz6dUbCQ5Ec3l0h6v1tLyhbgW9EtAVtTZIAedutIOqrZHjiIwdawmYqw
HSbpbDO7qC4n8yAkgQVNTjKC8qAsqx5qeidFHoxuYbA+8GhgC4ocKNsCG2YCoapwSGbSt0g6xszu
mA+VSR35UVdyML4L+BxF0bPr/YxaDR/TJEIyASyZo8rMbUltj7K6P1Zp5T4cA44EdgKeRrkCfMm5
/Ggz23OYHcuzo5rFwAlMphKoo83pNxcBn5H0ZDzt/qDlUviQBIKgTNZgmUj1V7JQ4rxQ3Hjy6zCz
v5nZL83sBDN7LbA5sCPwReA+yjnXda/JjltJnlVindaVh6TqlRcgTJaGPDfJTRT5I7Yys32cjIwl
p+QBaHSVlbRs3K3Ji0mHSvX53Co59lWsPk05XbfLrGMnsxMUCdPuKXnvREr2kPQS/72qSnvdpDZZ
KD5EcbQ8UfN+nvpmc+D9fu+BW2OCkAQCsxOVdk5Wsk0kr2i71Mx+ZGa7AU+mqK+TzrHLCuP0nR27
NJRaHpN6HDPzAoTJQfha4KsUqeo3M7N9zez/soioYcgzomxja/TK792nJjuf0Cm5Zjt+dHMFRX6S
Mv4Olq3ZkzwE/54htI6MeRjuDsD+VLPGdiqQptSXB0l6eh2hwHFkEwhUICrd2luX0+wVwGsl/RQ4
Ptsoet0wkg/KM7Lsi4M2j6ZjitvdWjGoCqFJ2P0N+F+K0uVXUCSu+ouZ3Z0LVt+EB01ELGZp/fti
Q2OiCuszlZQ4TtKOwC6UK8A3QZHF9Rjg08M0B5MFzf3bTszuZSX7tNUlB3p9piTnTpG0DXD3IGVT
EJLAaEi/rvPcqRbAVGe+TfledDnNtii830+StBJwdEktJj3HIylyJNxRQ5OTQ+lnzey/mvJTyTSq
To0WkYVq+c1zX/QamVWVWHQaGpOJ6lNNRlH19jInGL3m90nRTrv5+qtSi6muOZisI8cAG1ewjqTP
f57CUf85JX8jOd5vAnzMfW0GVjE5jmwCI2OV6DJvz/oZDwe0OWhrh8LBbpGZHUORwr5KqNzqFGHI
dWr9aWMZqOnVfTD+6XeTZdBtpxwxMasDNa/BlpndDOxO+UJzab3typBY3LKjmldRZKYtmzMlEbJr
gbf4dTflraNJlu0haddBHt0EIQmMhHWkLLFIjolztfH5fTve7k+UJBWp7k7LNbs6CUmrpud/kJNw
kJDep29T05ThT8JmfczBFAp8BkUkVxVNvjMUE8LLJ0haj8IZvIrVJj3Lf5rZfWb2Zwo/m1YFZSmR
mOMlPZQBVUyOI5vAUBMR38ROAbaUtJwHR69oms11HLhf0i5mdsschc6mNPYXUhy7rEn5ZFehNFTo
93nS/ir5VJoiJJ2a2zao+Z/Sne8PPBt4FOWKzg3L+ku+ZJ+kSNpY5ahmHDjOzM7xYxaZ2ack7Qy8
gGpHNw8HTjGzXdxK0tfaC0ISGGakSb8SRZ2XKniapDOYDFubC9xOkQG0H0ISjpqBhYi+5r0rBC3P
57M78ENGLImgW3kmPAvtKyqQkZRg7y/AwU7Q2kymgd+DonbUmiXJWpKpO0vay8xO7DdhWmhfgVEQ
Rr/0BbSMyRwXU115Hoz02Zf1GUo5EJlC9VTLVuIelTTIeThvRv1oqKkMtU0S3XaDz9RNStLRzY8o
HMznUjkpS0ZaFFaeDYGPlyQM+XoQsKdnpbaU0sAtL9cD+zCZA6kMkj/JJyRt1m8BviAkgVHYWC7x
ib+IBybX6r7yPBiLXJi9XNJjGNAZZ0WsQWHaLCNg0+furHmTDb+OIFTzjWRNSYj8SOEw4P+YzGw6
9EpZdmy9FuUtrMma8lEzO9eJWXsKsvYlikro4yXJY2rLSsCpfhRUuQBfEJLAKAix31NU5C3jKZ8+
uxLwcV/UrYajbtL9nsBk2GEv9095Apb5cwdxiA090N+uLn+9G3gTk2UMhnauJPIg6W0U4bllo2oS
Gfkd8N4Z6mIlZW0flzdlLSXJ4rQ18D4nPJW4RRCSwFALkZQFFTingqaVFuCukg5OpcUbJCVJu9mj
4kZ5J4XvyUzfTc9S1QS94LN7LmBCZSMw/p0BLsZkDfgFcATVQvEbGcMsIeKmwFGU9xvJ77+vmd2X
E7Oufum4rLod2JfyIdK5rD1I0pbe16VDgYOQBEYFJ1ecs2mhfEjSf3kYqty0WKd2s8gFyvYUCZbK
nP0mYXC5md3VY4RQWAUC8xGDntdpo/wA8CvKH1HU3u5U7NNl1CnAyhWUh+TI+j9mdv5szqaJQJjZ
NymSplU5ujH/3me96B9llb8gJIGh13Z9Uv+MwpfEKgiQ5FV+lKSTJK3m1hI8cdfA1kFKCGZmyyU9
CvgC5SNlkjA7JyNVgZBrgf6tJHkBvt0pX4CvCSKVyMPBFBWLB3FU04vFo5OFSF9F+QKhKe3+k4Aj
qhTgi4UbGAUBkhKcHUH1SIJ/ZhcELpL06pT50AtytbKsoj05ZXVXA/b2dtwy8mzgPMrnPcitOt/u
spjUIQDno2Vl1OXaWENj2Y8PxdgIy5SOr/3L3FJSx9FNpaOwLBvrU4H3Uu2oxigqju9mZvdncrQX
WZuObt6UzY8qWVz3l7RD2SyuQUgCoyBAUijZd4Cf9iFA0vc2pajGe7GkfSU9Osss2s7TzjvZeNCV
FnBeDdgFyr9JOhU4G9ioAhlJviDnmtkf/Cy5E7MgEBgoOr6Oj6JIK1DX0U0ZMpIK5y0GTmUyT1jZ
qJoWcLCZXdYdVdOjrB03s/MpMsKWlbWWXadIWsOfrScZGIQkMEK8xERhTpzoQ7tPZsg2hWnxGOAP
ks6WtJ+k50l6mB/rKKu98oDLF9kakjaS9BJJH5D0a+BCijoTY1TLGZAW80dLCqOmtOqwkDQw1+fj
+h0yYZKObjoURzf3MtiK15Vkk7fnSODxVM/G+iMzOzpZWyq0I/nZHExRqbtsiHQ6In80cHSZqJvI
1BoYJSvJmJldKulw4P3Acop8I1U3rBT6tzLwPL9w4XS7pGuBW/0zE/6acqGs6xaQhwArTKOllN0Y
kwD6gZmd7daR2bSTJPgWVeza+Wh9qVJafVjbP6zk0io+09AQ5uzo5o+SDgCO93U+iH2xVLuzo5qd
KCJdyrYj3e9OYK9+IgndOoyZ3SPpTcAF2VoqoyBNAG+UdJaZfb2XLK5BSAKjhI6bEz8gaRtg5z4F
SC74EzlpUeQuWYnJZGa9EIm0YMcqWivS9+8E9p6LKsXzCBFxFCij6Iyb2aclvchlSpsGfWSyo5o1
gU9lcqisMjMOvMvMru43hXvWLxdJ+iDwvgr9kvKZnCjpAuCm2Y6g48gmMErCI6+g+wYKL/IqFTyn
0vbG/LdaGUFp+293X+2MhCj7bj/HJsmqspeZXUXhyFvWTBqb96RwrqLFDxuhasoKMczzpokxTDLl
LVRLDNYv0lo/FtiQ8ke9iYycZWYnlfUbmel33Vn/CIqj6LL+JEmWPgQ4MQUoDMsEDgQGQUpSEp8l
wAuBPw6IlHQLwVZGNLqvZAUZVGKpZOU5wsy+UlGghEXlwYRkVKE+5m0QkmoypWVmNwB7MRhfkp7a
nSwZkl5Oka+oalTNrcCeTqw6A+oXUVQsXw68nmoh0nkBvv39WGo8CElgXpESX8g3Ac/NLCXLR0zj
T74piyjKgh/ahyNaINN4owsCJWVKOqL4HnAC/Rfg6yVtQIvCOvNI4ER6Ly3RTb5bwDucUA00Ks9l
7biZXQkcQLUIxzw55RZOSlpBSALzTYDkpOT7TBbUGwUNObVxHDjKzPYpkcBokFaB8CObP6jqDNvP
veq2dDRp9UnRJftnSk6d5DZFDn6KycJ5VY5qvm1mXxrgUc1U/TJuZicAZ1G9AN9i4Ase1jxlrqcg
JIFRJyUtM7vVzF4EHALczwNDe4fVKjJGYdHZ18wOTNpSLwmMZvjdJjaWUcCoZ7adj349Q3+kmIUC
30cRur+MmgrwZUc1uwG7UD4bayIvtwFvH+RRzTT9kvxs9gKWUL7eTbI4/SuTBfjGgpAE5hsp6aTM
qmb2YWBbiqRkrS5iMtdCvuMLMtV7+A2wvZl90oVTP2RkXm8UQUiCkDQsT8bN7FLgIGrI4pod1WxI
kXysU2HOtr1P32pmNzLgo5qp+sXvcT1FWHIVx9/UlwdKeupUWVyDkATmAylRVhn4N2b2fGBXivo3
iZgYkxEyTQn8FD2TznnHgZuA/YCnmdmF/Ybndd2ryjUfCYn6uIYBExXbXkWedyreq4rT9ajMz3Qc
/AlXbvIjir7a7VaGVnZUswaTviO9zs/kBH+q5/eo66imW86mo5vTgNN4YDBBmT4x4CQ/ulF+dBOE
JDCfiEnba8uYmZ1hZtsBLwa+R5HsbDwjJymktzOgzSgX1BOZBpMicv5CcaT0JDM7xsyW9Zj4rIz2
kaKDrIerxfyOzCnTF2PZ67C0PW9Xr2NZZTzHK84bVXymVgPP1LeCk22UuwO3+FioRLun21tbbhl4
B7ATk34g9Ngv8s9fTVEvpkWzR9OpjMe+wHXeFvXYdrJ+3Jwii+sDQpzDoS0w30hJxzWRMQqfjO8C
35W0MfBK4EXAVsCKUy22isQk38zyTe0O4Hzgq8DpZnZ3V9sGaWK9l8k8Kb146090vc4npH6wKTbP
zjTjbkyGNc41llP4QrW7ZLRN8W/LxrvsfFI2b9oZOem+h7J+7DkN+DTzbba5qa7Pt+dKjriV5DpJ
e7tFYGyWtneyflw+hXWk5UrT1sBHsnnXmUamMM1cvQ94i5n9Ix33NknW/DmWeL98jcks0VZyfe4u
6ftmdnqyFEfugsC8hm/+yhetpMcD2wDPAragSAG/9gA2kaXAZcClwDnARWZ2S3bfcaA9SF8RtwZJ
0trA+vRu6k6a1i1mdnP6nXky5isCj8201c40pNOyjaTjJOC6ue4HSSsBj2DyGMamsBZYFwEeA+70
pHpl7vUoYFUmE/y1mP74RxmhuMbMls42b7L5+VBggyk236nGIn/vZjO7Za7mZ9b+x1NEiXQTKk0x
t8aAu8zs6ml+a0Nfq/f3SCS7M0rfZWZXzeWazZ5lE4rSG+0eyFTC/RmxXWpmN6bfC0ISWCjEpIWb
S6f42xrAxk5M1gAe6cJzDaa2InYoUrxfB1xL4en+J+BGM7tzivsa/UXQBAKBuZMdQ0fWh6FNdbQh
CElgwZITgEEnIfNz53RO2hgJ8ftWWc+aj0Sp13LnDxKIDZq/h6H9Ve9Tdt6M+vys0k/TjUVybKUP
v7VRn6fTjW8QksCC136ytdBPPRjN1809EAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKB
QCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFA
IBBoAlFcLzD0yKvzzvZRoshdoNocGxugPGwvxPmX9WFnWKrRBoZOjqf5EfI5sLCEY1bJNxAIBAJD
jhDYgaFm1GbWkbQV8BxgAmh3fazj73WA24ArgBvNbEn+G9GbgWnmmJmZJL0EeDSFhW0quZi0f00x
B7vn4+fM7I702wuoD18M/AvwYzO7LNZeoGuePAF4GHCpmd22UNZHYP5M4HF//aDK4XpJx0vaIJGS
6M3AdKTXX6/U4PAvC2neJUukpMv8+Q/N129gYRP+7N+/8/nxMv//WPfnY8IERgF3u3XkZuAM11K7
YcDjgK2ADYC3Ai+StLOZ/SG0tcB0MtNfjwX+FVhE4a9k2bzqAM8EHgFcB5yXva/sd9J7d3T99kLB
P3yd3hvTKjAFJnxNhBwOjLSF5GBn1j/v4TvrSTpA0h3+nYslLQp/kkCfc/FUn09fid6YWguW9Evv
o3fn6zcQc8P/fWlYSALzbH5rnMmz/G60zexm4GOSrge+RGExeZGZnS5pzMza0Y2BKSbW2DTzaozC
Z2SFJDP9s61p5qBijjEWMyowBTFJ82Ja5TAISWCk5rWZTczkDJVChM3sq66pPQl4MXA6DTtx+yJs
ZRudmAxfFnMQ/paF3ikdYXW1E2oM25wq9G+K+6uJtuSYjkRIwszakto54VAxCefE9DzFvKLp/hrx
jbF7TVq2JtpD2sbWVOObfZa5aHtXSoZO3pdUOJoJQhIYBfQ8sT0qx3yh/grYEnho2d8ZhMbtAqI9
07M0bbXp3qxmaOfQ3H9ILFtz7qCaNp8e+qs1VV832dQhJSO9zDUrum7OyOasciMfXyf1c0VEEinv
zPC5cQrfEcvWUGs6S0kQksBIKDYVvzfe9GaSzkxdi14deB6FQ+SqwFrArcDfKEIjz/fP1b7hZqGZ
GwKPpHDOvM7vvyawA8Xx1mrA983sB3U4AkvaAlgT+BNwi9/f/P7PBtYFVqZwkLwMONPMrh+CEME5
9UHKnr8taW3vq6f7eLWA+4ArgR+Z2WVzTOSGipB0rcmHANsDzwDWB1b3NXkjcJaZ/aL4SvN95+ut
LWkxRZqDZ/p6WB243eXGGWZ2cUYK1qBwxl4GXGxmyxskTUh6ssu4jb0tdwNLgPOBc8xsaSJ5UxCS
QGCEWMikU+u73Bnq/FzATCd8krOUO9l1JH02/726BZ//+x2S/jxLeOj5kp6Xaz11ChF/PdnvfZz/
fw9Jf+1q11H+t0U1tONyv8cB/v8dJf16hj66VdKBqY+adk7O+u00b883mhivqeaVJ/v7Lw9rnw4d
Sd+VtHne/obal5xaD2pivVVYk2+RdNUsa/JcSVs31XeZzErh56+S9PtZ2vg1SZtk60eS7pK01mzy
cYDrYRvvq5lwpaQ3Z3P3T/7+q6ebH2EhCYwC0jwdyxbEdFqsmdlySc8Fnuzv/ahuzS0TyqsCnwde
6n+6BviOa6/3urbzr8AurgGdLekgMztS0riZTdTcly0KE+v1kl4HnOTv/xi4mCJk9Tx/rw4N8R6/
/w2SXgp809//IfAT11bHgccCrwA2BI6U9Ggze6uPf5Oaa5ozY3Oh3WWWrTWArwLP9z/9Bfg28H9u
HVkHeBqFv9TOwDMlvdXMvrxQnbmTZi5pReD/AS/3P10HnAX83tfkWsC2wAvdUvdTSa83s2/V3Xf5
MZykjwIH+J9u8zVxEbDUrQ+PB3b1dbGDpO2Bm3w93e7zoHbLiKTXAqcAi/1Pv3KZcYOvj/XdarIl
cIqkZwK7M3m0o2G0pAUCvVpIDnFmfUGP39tG0nX+nQsljdepXScNR9IKkn7k9/2HpP0krTbNd9aT
dFKmTRxQp+adEbnP+f2+K2mpa4xPbXBMf+v3P0XS/Z4s6ZnTfHZ1SR/P+miPJjXXfDwkfcXb8K2m
LCRd8yppo0sl7SNplWm+s7mkMzJryavr7rNhtJBkfWeSvp71x+F+bDPVdzaVdJZ/dpmkHRrou7Qu
D8/m+adSUscpPr+WpIP8Wf7iFpK2pJskrVyXhSRr5w5+P0m6JFl4p+n/HTKL6GGSLvB/v6rpdRwI
DJKQvMcn8h8lPUPSs3yyP0vSs31R7iRpT88XcU+2YB5X9waSLdaPZGTk2fnfnRSlayz724cyYblt
XQs1a+MXuo5DHjdFG+vsq9wc/Vv3X0nHMXkfjWffSWTgxuzz1tAc7CYk32yQkKQx+6jf+xZJ2+Xr
Y6p55ZvBVzMCs2l+LLBACEnqi70zgvHm2dakz8Mv+neukbRm5iRfVxt3zNbEkT3KjZ0kTUi6OiMk
K9WxNjJit3Z25PWrROz8b91zMc2JdSRd5MrHbf7d1wQhCYwyITm0ZOrujqRvSXpoAxpO2rA2lnSf
3/tt/t4K0wkHX+RJICWryk/r2jimsJBI0u6pnQ2O6R/93vdL2tLfWzTd+Ht/bJKRzH9vcrObgpB8
vQlCkt13c++rjpvKZ5tXY95nK2V9/Y0618EUhOSQuSQkiUBIWlXStd6mT5bou5UlXVF3GnyXAa3M
cvCDrB2tGZ5tBf/3/tlavi5732qSw+/3e90u6bEzrd38b5IelSWqlKT/mGvCGggMwkJyp6SfSDrP
HUJ/5kz9124NudK1yISrJO1X5waStfEIv+fvXKDMWm04++42kpb7pvO0OjaPjJB8NhNgKzftKJpZ
SH7cy3Nmm93PvX/+Z4EQkjQ3jvP7/qzXeZF990WuPd8naeO62j2EhCQ9/6u9PUskbZBbAGe4VvRN
/63+3f9NJGaQ6yRbj0/xeT0hadvcKX8WwjXmbU2Oon+tg5BkY7tSVu/pg7ORkSlIyQd7ISQRfhMY
CW7ir382sx3MbHsz287MnmlmTzGzbcxsK+CJwBMoHEbPoqje+glJH/P8JHXM97b/7rO9nV93J7hZ
w1SzJG+/Bi6hcMBNTot1kYTkoHeJmd3j7ZgL57LzsnDAmZAI02/9s6vN8VysPT+FP2/bBfa2Pq++
VGJepFDqH1A4va4IPLdBmW9DIi928n9/zcxuMLMJvzozXPf7ejiNwpl0E2Azf89q6KMd/d+XAr/0
9dieRW7I5cv9FI7N+boeNNJ82YrC0Xw58MU0R3tZL/7Zr1KEJufj8yCEySQwSuh0s/98MzWzZRRR
Gt8DvifpPcDhwDslnWtmZw7Saz6LgFgF2CgTLDMuui6MUSQOugj4NydUdW586dn/ngmcJpNAJZmz
1PtuVsHtn1syR5uddY1Hu4l2ZJE1aV5d0eu88u+miIgLKaIzNis5L0eZkKSxepy35TZJm1EUTmx3
zXdN0XYxmQtnFe+/39S0Vjb214vTuPVKLlwWXl5zn6ff3chfrwOu7nHtgmdklvQX4BaKApVBSALz
Ag+yOkxjnhzzDx8haRuKUMgDJJ1Vk0AeYzIE7pqKgj8RhMd42zs1C5i5DgOdqNjuuUaT1qQxYCXf
BP9W8v6pv27v2lDmdahlpiQsBtb2tw/xqyrWqpE0pYifK0vOc/lzXpMpFnWObbJMXmNm91dIVHg/
PYQlByEJjIScmW4Tm2ZRTGTRIl+iiN1/MrCumd1SU9bPJEiW9/n9uk3qy4ZkTMsSknaXIJ+rOdiZ
o3u3G+7vUUdeG+kaCsvpGJO1YbqJgXURQfM+WwzcXCOZa/f5203t4dbnPFIvykUQksAoEZIyQrnj
fiPXZAz/URRmw9aALQRtZ/9rAA+nSIves0bvVp41/b+35ppeDX25fEgsDqr4+YVUOG4ZcCdFLaaN
XIvuddxSP63vrzcNybjXu2sWVgMzs3sk3UphcfywmZ1UthSCKzTpSHXQxevS8c+t/v/HllwXycn2
Mdl41zm2d3nbHiFpkSefLCOjVqU4/pq1UwKBUSEkVTboPMPmijUJv7soznIFbF1S8Ld9UW/t37+s
q91zTQSGhZDYQpnsPq9aFD4M/+t9tXmZfkhFJimyZeIkeaH0YyuzjAjYYrr9bqboGXdyXV6z0/dV
/vpUH/NeCZO8XVvVvK6VzZ9EgNbu0SEdJp3SN2ayyKkFIQnMB0JSZr6msNtN/P93A3+tYfEm4vAz
X2ivdcc09RD2O+abzxOBbfz7369JwHSbXOeamLQrzoG5mnvjDW/oLd9wzvd7vqLXfsjCRp/hG0Gb
yXIAdViYuh1/59qKldpztv97J89iqu5IOzNTTjiy8N9VJW0p6V9ryt+S7nmO/3uzRJx6CPtt+bOs
SlEmoE4FJo3l5U7wFgM7e5+1Sszjl2dtHAtCEpj/rGUyIdI47t0NvMEX1Z+AG92i0alhwZ5GcWzz
JGA3N+8umkWoJMF5FIXz4u+ZDIetS6iPqoVkoSGN/xco6q081eurtGdL7pX17eEu/H9oZr+po3rz
TGsRP1bo5aqp786gOBLZENjP1+T4TMkKfQPtAJ+liKw5Ovvb4BjTZJXrX1OE+y4C3ptCemdKjAaM
eRvfQ1G5u7a93BWmcbcCf9HfPlTSmp62YHyGOZCOdjYC9i5j2goERoV0tGYwscqvCV/wh1KUGm8B
p7hAGhvwgu24peNK4GR/+2OSnmZmy6ZJqzzu5uAJT/T1Qv/egV4+vFWjmXhUTfa2kOZ517w62t8+
Os2rtFF0pxY3s7Z/93if+8uBwxruw+Rb0MnW5IxXDX03bmZ/d7IPcJikf5+h7/I1uX9mkfpQyitU
oxXscP//v0t6T8qVMk0b5Zv8a4CDgD82MLbp+O84CgffDSmK5q3g/TU2RVtb3s51gG+53L05drDA
KJOPlHHxoFQafJbPL5b0MEkvzAqMSdLpdRbYywp5rZIVQVsi6Y0zaDqPyGpmSNIHMg23zr78H7/f
ifn7DY5pSsm9Wy/3z9r9Af/ecU22O8vUmmrDnFbnOE0zr1byTLUpbfdeM6Tbf4Kkb2fz6m11tzfr
o19khdTM1+OYpEWeVXQFf03X4uyymvpuXNL3vV33edbn6QoTrinpyKzvPtlg3+VFJE+QtN40n18n
a+MlknbNMi8vyqwog25nyiy7S1Zc76eSnjzDd56VZWbe2zNqz7j2I8omMApoUfg+bOakZKVpNII1
KEyYucD5CvCmLCvqwC0PKUmQmd0taRfgyxTZYk8F9vZ043+liJpYxTXXXZh08vqomb23oTLxHe/L
uTrnT/cv68uiIWl3Y/fP5tW9kl4KfB3YDjgBeLvXqLnC27UaRdbPl1Kc83eAd5nZ8Q3Nq6SlT1CU
mt+V4hii4/tMawpNPjlG3uVWwr8Pao1mibvawCspMoW+EPgg8EZJ3wEupsiPsSrFUesrKCLxAE4y
s31KOppW3OvVMrN3eur3vYG9gBd7bZufudxYRJG64GUUkXxXUeRX2tD7vF3zXGz7PPqupNcBJ7oc
u1DS94Af+ji2vA93oUj0CPB+M/uUl/GYII5rAyNuITmsZHG92yR9T9JOucbUoDbdkvTurDLmdLg0
K8XddG2UL8yRheTaMhU/s3Yf5d87tWELSdIMT/f7f6cpC8kU82qxFzi7cZZ5dYGkHRu05KT2Xa7q
WKeOdZrVYmlJOiCrxzIdLvMNl7qq/E5jzUntfMMsbZxwC8r6/vnn+/t/z9aKNSBHtpZ0zix9eYmk
l/jnF2Xz9j+nW8ML6lw2MHKEJGVd3IgiCqXDg+Pt8/wUonBi+5OZ3ZYJSzVVryXX8CQlrXVb4GEU
56gditDeXwE/cc2jdmfDrC+3oEip/Wcz+22N+U6ma8dzKDJfXmBmN852/6zdT6CoVfQXd9BspN3Z
/behyAVytZldPAf9ls+rdX1OPd015LQOLvF+/UUiI01YRrI+2t6tfu1ZrCipvck34x5fC8sbWpPP
o6g9tW7Wlr8A5wLnuTW1UbmRZJX7jqwKPMtl3mPdwvQPH99z3a8oEY91/LO3mdm5TZH0NK+8GOh2
FBFCSam6HLgA+GmqIeavO3h7LzSz65peQ4HAXJKZVpNa7BQaz1iviztGKxDzqpH+Gx/2vuuxmnOj
Fbr7aUPZvgwLSWAkBDG9R8f807t/SNrdmmadzUk7U2ij37szB32S0nK3yzz7ELR7Tu9fZl415C8y
09iW/mpTbZ5FlgyF7JhlfB8w/7LnmZNxn2HMH9SXVdd+IBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAI
BAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgE
AoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQC
gUCgUfx/3thYs3xuX7YAAAAASUVORK5CYII=
]]
PILL.B = [[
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
0R8MSZK0Yv4/oxCu8/6m674AAAAASUVORK5CYII=
]]
PILL.T = [[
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
6CHlAAAAAElFTkSuQmCC
]]
PILL.S = [[
iVBORw0KGgoAAAANSUhEUgAAAoAAAADYCAYAAAB7j1KQAAAa4UlEQVR42u3de7TsZX3f8fd3Zp9z
5CaJF4ICUTCVNI1imypRUGtDVluNQmxqbNIoFxW0UUIjKlYtGhVDGmlUjKZU1MSobdXYxkvKWlSN
xixj0CjWlUowGKDeQG4HOGfPnm//+D0P8+xhZu+ZvWcDZ5/3a61Z+5zZM7/7nt9nnitIkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJkiRJ
kiRJkrTfCw+BtqvMjHWu84yI9EhJkgyA0r4d+nr1uo6IlRlDYq/8dzhvICzv7wO5VtCcZ5GLCKbN
do0bRsRwC4L2pGMw87oysz/h+OUs57A5772Nvn+j19iqD9Mp62qusZzw+Ttc5JeQ5jjm2HEY+ukg
yQCo7Rr8aG905bkHAgcDhwA7gCFwC3AbsDsibptwA73Xb5hlO9iKALOfXRdhKa8kGQC1DW/wQK8G
pcz8UeApwAnAY4CjSvjbxaiU6k5gN3AT8LfAFcBngD+PiBunBcrxwBkRw8w8ATgLWCuo1dKpKI/2
3wHcDFwLfAO4ErgqInZP2r9ZgnDZrocDL2N1qdgO4C8i4h2LCEbNuh4HPKc8vbPs0/2AD0XEH9XX
TQtnmXl/4HXAoc1x7Jdz88aIWJ62vc02PAP4V8Ce8qtd5XxenJn9RQbpzHw18A+B5XJ8dwDfBl4W
Ebc0+1W37ZnAacDe8tqV8r5bgHMi4vubOR/lGqmf5a8BjilfdPrNuXhtRHx12rmQJGlfC3/138dn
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
us4dP1KC4KHlJki5Mf6gBI7/B1zbvn/em3Fm7gQexOpx4vrALRFx8711s83MHWX/x9vn3RIRty54
XQcDD2BUjV5Lxr4/yzEogfuBrK4Khm6KvBvXuwbKl4JDgR/m7u3cboiIOxa4r7U3+sNYPXvHELim
maGm3a4HlNAXzRcFIuJb63QwmutvoVZXl2u/bdtah5m5PiKW/eSQJG2nMNirg0Bv4L39Zj5gaZYv
HveZ5WzV8iRtb35gaLveoGOG6/uumToWfOONRSx3EaF40tOL3q7meG94XdPCy5zvj3tif6cd20kl
eWtsF4so+bu3j4MkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIk
SZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIk
SZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIk
SZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIk
SZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIk
SZIkSZIkSZIkSZIkSZIkSZL2Z/8fYjDt9AF3nSwAAAAASUVORK5CYII=
]]
-- OV.BB / OV.BT = bar overlay 1228x247 (body putih+alpha / tint halo+bingkai) | OV.PB / OV.PT = panel overlay 889x305. Bingkai polos tanpa logo, jangan diedit.
OV.BB = [[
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
3e1serTynur71Xeq7zVd4O8k2ZwQzObbxmpLdVbTiwPO3vfzs6vTmk6indQU046rNpgMAAAAjtjepkcqd1aPNp0ce7D6cXVfUxS7d9/PD1V7TDafBLPFtbE6Yd/n+GrTvt8DAAAAjsye6vGmk2I/3fcRxRaQYAYAAAAAAyeOAAAAAGAgmAEAAADAQDADAAAAgIFgBgAA
AAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAA
AGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAA
AAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAwEMwAAAAAYCGYAAAAAMBDMAAAAAGAgmAEAAADAQDADAAAAgIFgBgAAAAADwQwAAAAABoIZAAAAAAz+D102HxGo/KT5AAAAAElFTkSuQmCC
]]
OV.BT = [[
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
]]
OV.PB = [[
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
dscAAAAASUVORK5CYII=
]]
OV.PT = [[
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
]]

-- KEY SYSTEM: gambar untuk SPHINX:KeySystem. Logo = logo N + tulisan SPHINX (PNG alpha), Art = gambar anime (JPEG, tepi memudar ke warna panel 14,14,17). Ditulis ke folder SPHINX_HUB lewat writefile/getcustomasset.
SPHINX.KeyAssets = {
    Logo = [[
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
UqRIPaX/Bxh+1ciN3KPhAAAAAElFTkSuQmCC
]],
    Art = [[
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
]],
}

-- ART: ilustrasi latar UI (maskot SPHINX, latar putih SUDAH DIHAPUS; PNG abu-abu + alpha 464x640) -> dipasang di pojok kanan bawah window, transparan 35%.
-- Ganti gambar: isi SPHINX.ArtB64 dengan base64 PNG baru (dan SPHINX.ArtRatio = lebar / tinggi).
SPHINX.ArtB64 = [[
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
]]
SPHINX.ArtRatio = 464 / 640

return SPHINX
