local SPHINX = {Version = "1.0.1"}
local Players, TweenService, UIS, RunService = game:GetService("Players"), game:GetService("TweenService"), game:GetService("UserInputService"), game:GetService("RunService")
local Http, TextService, GuiService, Lighting = game:GetService("HttpService"), game:GetService("TextService"), game:GetService("GuiService"), game:GetService("Lighting")

-- REFRESH: kalau script dijalankan ulang, sesi lama dibersihkan dulu (GUI, koneksi global, loop) supaya tidak numpuk / lag.
-- Script lain bisa ikut didaftarkan: SPHINX.OnUnload(function() ... end)  -> dipanggil saat UI di-refresh (jalan ulang)
do
    local Env = (getgenv and getgenv()) or _G
    if type(Env.__SPHINX_CLEANUP) == "function" then pcall(Env.__SPHINX_CLEANUP) end
    local fns = {}
    SPHINX.OnUnload = function(fn) if type(fn) == "function" then fns[#fns + 1] = fn end end
    Env.__SPHINX_CLEANUP = function()
        local list = fns
        fns = {}
        for i = #list, 1, -1 do pcall(list[i]) end
    end
end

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
-- GAMBAR: banner, overlay FPS, key system & maskot dimuat dari GitHub. Upload semua file dari folder UI_images ke repo ini (root branch main).
-- Base = alamat folder mentah (raw) repo; ganti kalau file ditaruh di subfolder. Ver = naikkan ("2", "3", ...) kalau kamu ganti isi gambar di GitHub, supaya cache lama di folder SPHINX_HUB diunduh ulang.
-- Nama file: banner_tint.png, banner_shine.png, overlay_bar_body.png, overlay_bar_tint.png, overlay_panel_body.png, overlay_panel_tint.png, key_logo.png, key_art.jpg, mascot.png
local IMGSRC = {Base = "https://raw.githubusercontent.com/dam45383-netizen/UI/main/", Ver = "1"}
local LOGO, LOGOCHAR, LOGONAME = "", "S", "SPHINX"
-- CHAT: isi URL Firebase Realtime Database di sini (atau lewat CreateWindow({ChatUrl = "..."})). Contoh: "https://nama-project-default-rtdb.firebaseio.com"
local CHAT_URL = "https://chatting-soru-hub-default-rtdb.asia-southeast1.firebasedatabase.app/"

-- BANNER: banner SPHINX (logo kucing + wordmark + tagline "BornToLead") di pojok kiri atas sidebar, logo-nya WARNANYA IKUT TEMA.
-- Dibuat dari 2 lapis PNG (dimuat dari GitHub, lihat IMGSRC di atas): BANNER_B64 = lapisan tint (logo kucing + orbit) yang diwarnai aksen tema, BANNER_B64S = wordmark + tagline putih (tetap).
-- Dipakai otomatis kalau C.Logo / C.LogoUrl kosong. Opsi: CreateWindow({Banner = false}) matikan, CreateWindow({Banner = "rbxassetid://ID"}) pakai gambar sendiri (warna tidak ikut tema),
-- CreateWindow({CodeBanner = true}) paksa banner buatan kode. Kalau executor tidak punya writefile/getcustomasset, otomatis jatuh ke banner buatan kode.
local BANNER, BANNER2, BANNER_B64, BANNER_B64S = "", "", "", ""
local SXBANNER = false -- true = banner SPHINX buatan kode (cadangan kalau gambar GitHub tidak bisa dimuat)
local BN_HSHIFT, BN_SBOOST = 0, 1 -- gambar SPHINX sudah putih+alpha -> warna tint = aksen tema apa adanya (hanya dibuat terang penuh)
local function bannerTint(c)
    local h, s = c:ToHSV()
    return Color3.fromHSV((h + BN_HSHIFT) % 1, math.min(1, s * BN_SBOOST), 1)
end
-- GAMBAR dimuat dari GitHub (bukan ditanam di skrip): url -> cache di folder SPHINX_HUB -> getcustomasset ("" kalau gagal / executor tanpa file API -> UI pakai versi buatan kode)
local function loadB64(url, tag)
    return fetchImage(url, "sphinx_" .. tag .. "_" .. IMGSRC.Ver .. ".png")
end
local function loadBanner() -- -> lapisan tint, lapisan highlight ("" kalau gagal)
    if BANNER_B64 == "" or BANNER_B64S == "" or not (isfile and getcustomasset and writefile) then return "", "" end
    local a, b = loadB64(BANNER_B64, "tint"), loadB64(BANNER_B64S, "shine")
    if a == "" or b == "" then return "", "" end
    return a, b
end

-- PILL (launcher di atas layar): gambar 3 lapis seperti banner. PILL.B = body gelap + telinga kucing (warna ikut tema), PILL.T = lapisan tint aksen (logo kucing + orbit + garis gelombang; ikut tema),
-- PILL.S = tulisan SPHINX putih (tetap). Gambar dimuat dari GitHub. Bar "II" + angka FPS digambar LIVE di atas gambar.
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

-- OVERLAY (FPS Overlay): bingkai bar + panel dalam 4 PNG putih+alpha (dimuat dari GitHub, lihat IMGSRC di atas): OV.BB / OV.BT = bar (body / tint aksen), OV.PB / OV.PT = panel (body / tint aksen).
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
    bg = Color3.fromRGB(13, 13, 15), side = Color3.fromRGB(15, 15, 18), el = Color3.fromRGB(22, 22, 27), field = Color3.fromRGB(30, 30, 36),
    hover = Color3.fromRGB(42, 42, 50), chip = Color3.fromRGB(28, 28, 34), outline = Color3.fromRGB(44, 44, 52), text = Color3.fromRGB(255, 255, 255),
    mid = Color3.fromRGB(176, 176, 186), dim = Color3.fromRGB(138, 138, 150), faint = Color3.fromRGB(112, 112, 124), off = Color3.fromRGB(46, 46, 54),
    ok = Color3.fromRGB(46, 204, 113), warn = Color3.fromRGB(241, 196, 15), bad = Color3.fromRGB(235, 80, 70),
    accent = Color3.fromRGB(255, 255, 255), accent2 = Color3.fromRGB(214, 219, 235),
    -- gaya baru: sidebar, kartu profil, track slider/toggle
    nav = Color3.fromRGB(255, 255, 255), navIc = Color3.fromRGB(255, 255, 255), iconOn = Color3.fromRGB(255, 255, 255), navOn = Color3.fromRGB(32, 32, 38),
    profile = Color3.fromRGB(28, 28, 34), track = Color3.fromRGB(20, 20, 26), trackLn = Color3.fromRGB(40, 40, 52), swLn = Color3.fromRGB(60, 60, 70), knobOff = Color3.fromRGB(226, 226, 230),
}
local function derive()
    T.accentL = T.accent:Lerp(WHITE, 0.42) -- judul halaman, angka slider
    T.accentH = T.accent:Lerp(WHITE, 0.24) -- ujung terang gradien slider
    T.chipOn = T.field:Lerp(T.accent, 0.14) -- chip sub-tab aktif
    T.iconOn = T.accentL -- ikon tab aktif = warna aksen terang (putih di tema Sphinx)
    -- warna judul seksi: aksen terang untuk tema berwarna; kalau aksen hampir putih (Sphinx) pakai abu terang supaya tetap beda dari judul baris
    T.secL = ((T.accent.R * 0.299 + T.accent.G * 0.587 + T.accent.B * 0.114) > 0.8) and T.mid or T.accentL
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
    "Sphinx FFFFFF D6DBEB",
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
-- gaya Napoleon: hampir semua teks GothamBold (hierarki lewat warna + ukuran), [5] = Gotham biasa untuk kotak search. FONT_I (italic, logo/key system) tetap Montserrat.
local FONT = {Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.Gotham)}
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
    local tk = SPHINX._tk or 1 -- skala ukuran teks (diisi CreateWindow, 1 = tidak diskalakan)
    for k, v in pairs(p) do
        if k == "W" then d.FontFace = FONT[v]
        elseif k == "TextSize" and tk ~= 1 and type(v) == "number" then d.TextSize = math.floor(v * tk + 0.5)
        else d[k] = v end
    end
    if tk ~= 1 and p.TextSize == nil then d.TextSize = math.floor(d.TextSize * tk + 0.5) end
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
-- logo kucing statis (dipakai toast): tidak mendaftar ke themeFns, jadi tidak menumpuk tiap toast muncul
local function staticMark(parent, H, props)
    if BANNER ~= "" and BANNER2 ~= "" and LOGO == "" then
        local im = new("ImageLabel", {Name = "SxMark", BackgroundTransparency = 1, BorderSizePixel = 0, Image = BANNER, ImageRectOffset = SXMARK_OFF, ImageRectSize = SXMARK_SIZE,
            Size = UDim2.fromOffset(math.floor(H * SXMARK_SIZE.X / SXMARK_SIZE.Y + 0.5), H), ScaleType = Enum.ScaleType.Stretch, ImageColor3 = bannerTint(T.accent):Lerp(WHITE, 0.1)}, parent)
        for k, v in pairs(props or {}) do im[k] = v end
        return im
    end
    return sxMark(parent, H, props, 0.1)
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
local function inputBox(parent, p)
    local wrap = new("Frame", {BackgroundColor3 = p.nap and WHITE or T.field, BackgroundTransparency = p.nap and 0.949 or 0, BorderSizePixel = 0, ClipsDescendants = true}, parent)
    corner(wrap, p.nap and 6 or 8)
    local st = stroke(wrap, p.nap and WHITE or T.outline, 1, p.nap and 0.85 or 0)
    local stC, stT = st.Color, st.Transparency
    for k, v in pairs(p.wrap or {}) do wrap[k] = v end
    local box = new("TextBox", {Size = p.nap and UDim2.new(1, -10, 1, 0) or UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(p.nap and 5 or 12, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = p.text or "", PlaceholderText = p.placeholder or "", PlaceholderColor3 = p.nap and Color3.fromRGB(120, 120, 120) or T.faint, TextColor3 = T.text, FontFace = FONT[2], TextSize = p.nap and 12 or 11,
        TextXAlignment = XL, ClearTextOnFocus = p.clear or false}, wrap)
    box.Focused:Connect(function() play(st, {Color = T.accent, Transparency = 0.45}, 0.2) end)
    box.FocusLost:Connect(function() play(st, {Color = stC, Transparency = stT}, 0.2) end)
    return wrap, box
end
----------------------------------------------------------------------
-- DRAWER: dropdown = panel geser di sisi kanan window (satu per host, dibuat saat pertama dipakai)
----------------------------------------------------------------------
local function makeDrawer(host, rad)
    local D, spec, rows, tok = {}, nil, {}, 0
    -- Napoleon: DropdownOverlay (tombol transparan penuh, klik di luar = tutup) + DropdownSelect (popup 170px tepat di bawah field)
    local ov = new("TextButton", {Name = "Drawer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, Visible = false, ClipsDescendants = true, ZIndex = 500, BorderSizePixel = 0}, host)
    corner(ov, rad)
    local DW, MAXH = 170, 175
    local dr = new("Frame", {Name = "DropdownSelect", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0, 0), Size = UDim2.fromOffset(DW, 0),
        BackgroundColor3 = Color3.fromRGB(16, 16, 16), BackgroundTransparency = 0.15, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, ov)
    corner(dr, 10)
    local body = dr
    local dtitle = text(body, {Text = "", Visible = false, Size = UDim2.fromOffset(1, 1)}) -- dipertahankan supaya referensi lama tetap valid (Napoleon: popup tanpa judul)
    local dcount = text(body, {Text = "", Visible = false, Size = UDim2.fromOffset(1, 1)})
    local box = new("TextBox", {Name = "SearchBox", Size = UDim2.new(1, 0, 0, 25), BackgroundColor3 = Color3.fromRGB(30, 30, 30), BackgroundTransparency = 0.9, BorderSizePixel = 0, Text = "",
        PlaceholderText = "Search...", PlaceholderColor3 = Color3.fromRGB(150, 150, 150), TextColor3 = WHITE, FontFace = FONT[5], TextSize = 12, TextXAlignment = XC, ClearTextOnFocus = false, Visible = false}, body)
    local list = new("ScrollingFrame", {Name = "ScrollSelect", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, body)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2)}, list)
    new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, list)
    local empty = text(list, {Text = "No results", Size = UDim2.new(1, 0, 0, 30), TextXAlignment = XC, W = 2, TextSize = 12, TextColor3 = T.faint, Visible = false, LayoutOrder = 999999})

    local function repaint()
        local n = 0
        for _, r in ipairs(rows) do
            r.paint()
            if spec and spec.isSel(r.name) then n = n + 1 end
        end
        if spec then dcount.Text = spec.multi and (n .. "/" .. #rows) or (#rows .. " options") end
    end
    -- letakkan popup tepat di bawah field (atau di atasnya kalau ruang bawah kurang); semua dihitung dalam skala supaya aman dari UIScale
    local function place(anchor, h)
        if not (anchor and anchor.Parent) then
            dr.AnchorPoint, dr.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
            return h
        end
        local sc = math.max(dr.AbsoluteSize.X / DW, 0.01)
        local oa, os = ov.AbsolutePosition, ov.AbsoluteSize
        local a, az = anchor.AbsolutePosition, anchor.AbsoluteSize
        local xr = math.max(a.X + az.X - oa.X, (DW + 4) * sc)
        local y = a.Y + az.Y - oa.Y + 4 * sc -- selalu buka ke bawah, tepat di bawah field
        local room = (os.Y - y) / sc - 4 -- sisa ruang ke bawah (satuan lokal)
        if room < 80 then -- field mepet bawah window: geser naik secukupnya supaya tetap muat
            h = math.min(h, 80)
            y = os.Y - (h + 4) * sc
        else
            h = math.min(h, room) -- daftar panjang: tinggi dibatasi sisa ruang, sisanya di-scroll
        end
        dr.AnchorPoint = Vector2.new(1, 0)
        dr.Position = UDim2.new(xr / math.max(os.X, 1), 0, y / math.max(os.Y, 1), 0)
        return h
    end
    function D.close()
        if not ov.Visible then return end
        spec = nil
        tok = tok + 1
        local my = tok
        play(dr, {Size = UDim2.fromOffset(DW, 0)}, 0.15)
        task.delay(NOANIM and 0 or aT(0.17), function() if tok == my then ov.Visible = false end end)
    end
    function D.open(sp)
        spec = sp
        tok = tok + 1
        box.Text = ""
        dtitle.Text = tostring(sp.title or "")
        list.CanvasPosition = Vector2.new(0, 0)
        for _, r in ipairs(rows) do r.btn:Destroy() end
        rows = {}
        for i, n in ipairs(sp.options) do
            local name = tostring(n)
            -- Napoleon: Option 30px corner 6, terpilih = putih tr 0.935 + stroke tr 0.85
            local b = new("TextButton", {Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i}, list)
            corner(b, 6)
            local ost = stroke(b, WHITE, 1, 1)
            local tx = 8
            local sc = sp.swatch and sp.swatch(name)
            if sc then
                local dot = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, tx, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = sc, BorderSizePixel = 0}, b)
                corner(dot, "full")
                tx = tx + 20
            end
            local lb = text(b, {Text = name, Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + 8), 1, 0), W = 3, TextSize = 13, TextColor3 = Color3.fromRGB(230, 230, 230)})
            local r = {btn = b, name = name}
            function r.paint()
                local on = sp.isSel(name)
                play(b, {BackgroundTransparency = on and 0.935 or 1}, 0.12)
                play(ost, {Transparency = on and 0.85 or 1}, 0.12)
            end
            b.MouseEnter:Connect(function()
                if not sp.isSel(name) then play(b, {BackgroundTransparency = 0.96}, 0.12) end
            end)
            b.MouseLeave:Connect(r.paint)
            b.MouseButton1Click:Connect(function()
                sp.pick(name)
                repaint()
                if not sp.multi then D.close() end
            end)
            rows[i] = r
        end
        local cnt = #sp.options
        local hasSearch = cnt > 6 -- kotak search hanya muncul untuk daftar panjang
        box.Visible = hasSearch
        list.Position = UDim2.fromOffset(5, hasSearch and 30 or 5)
        list.Size = UDim2.new(1, -10, 1, -(hasSearch and 35 or 10))
        local h = math.clamp(cnt * 33 + 12 + (hasSearch and 25 or 0), 45, MAXH)
        repaint()
        dr.Size = UDim2.fromOffset(DW, 0)
        ov.Visible = true
        h = place(sp.anchor, h)
        play(dr, {Size = UDim2.fromOffset(DW, h)}, 0.2)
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

local function newCtx(hostF, rad)
    local c = {}
    function c.drawer()
        if not c.d then c.d = makeDrawer(hostF, rad) end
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
    local function loadAsset(url, tag, ext) -- url GitHub -> file di folder SPHINX_HUB -> getcustomasset ("" kalau gagal / executor tanpa file API)
        if type(url) ~= "string" or url == "" then return "" end
        return fetchImage(url, "sphinx_key_" .. tag .. "_" .. IMGSRC.Ver .. ext)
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
    pcall(function() if gethui then host = gethui() end end) -- cadangan: gethui()
    pcall(function() -- UTAMA: CoreGui (dites dulu pakai Folder; kalau ditolak executor, tetap gethui() / PlayerGui)
        local cg = game:GetService("CoreGui")
        local t = Instance.new("Folder")
        t.Parent = cg
        local okp = (t.Parent == cg)
        t:Destroy()
        if okp then host = cg end
    end)
    do -- hapus sisa UI lama di semua tempat yang mungkin (CoreGui, gethui, PlayerGui)
        local list = {host, pg}
        pcall(function() if gethui then list[#list + 1] = gethui() end end)
        pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
        for _, h in ipairs(list) do
            pcall(function()
                local old = h:FindFirstChild("SPHINX_KEY")
                if old then old:Destroy() end
            end)
        end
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

-- ANTI MENTAL + ANTI RAGDOLL (Settings > General > Utilities). AUTO ON, tidak ada toggle & tidak bisa dimatikan.
-- 10 LAPIS pertahanan, semuanya ON default. Satu lapis bisa dimatikan lewat kode: SPHINX.AntiRagdoll.SetLayer("Nama", false)  (atau getgenv().AntiRagdollSetLayer)
--   1 State    : state Ragdoll/FallingDown/Physics dikunci OFF, kalau tetap masuk langsung dibalikin ke GettingUp
--   2 Platform : PlatformStand dipaksa false
--   3 Joints   : Motor6D di-cache (Enabled/C0/C1 dipulihkan, kalau dihapus dibuat ulang) + constraint ragdoll (BallSocket/Hinge/Rod) dihapus
--   4 Clamp    : kecepatan & putaran (spin) di-cap DUA kali per frame (Stepped sebelum fisika + Heartbeat sesudahnya), anggota badan yang lepas ikut di-nol-kan
--   5 Mover    : BodyMover / constraint mover berkekuatan ekstrem di karakter dihapus (BodyVelocity, BodyAngularVelocity, LinearVelocity, VectorForce, Torque, dll)
--   6 Collide  : bagian tubuh pemain lain CanCollide=false tiap frame (anti fling lewat tabrakan)
--   7 Mass     : HumanoidRootPart dibuat berat + tidak mantul (CustomPhysicalProperties), dikembalikan saat refresh
--   8 Void     : kalau terlempar sampai mau jatuh ke void, balik ke posisi aman terakhir
--   9 Flag     : atribut / BoolValue bernama "ragdoll" di karakter dipaksa false
--  10 Watchdog : tiap 0.25 dtk cek semua lapis masih hidup (karakter/humanoid diganti, game meng-enable state lagi, koneksi putus) lalu dipasang ulang
-- Deteksi mental : lonjakan kecepatan (relatif ke WalkSpeed, jadi jalan biasa tidak ke-freeze) atau spin berlebihan -> kecepatan di-cap, spin dibuang, balik ke posisi aman terakhir.
-- Teleport & tween CFrame tetap lolos. Tween yang pakai Anchored / PlatformStand / BodyMover kencang: panggil SPHINX.AntiRagdoll.AllowMove(detik) atau getgenv().AntiRagdollAllowMove(detik) sebelum mulai.
SPHINX.AntiRagdoll = (function()
    local LocalPlayer = Players.LocalPlayer
    local Workspace = game:GetService("Workspace")
    local Enabled = true
    local Character = nil
    local Humanoid = nil
    local RootPart = nil
    local Motors = {}
    local MotorConns = {}
    local StateConn = nil
    local PlatformConn = nil
    local DescendantConn = nil
    local HeartbeatConn = nil
    local LastStableCF = nil
    local LastSave = 0
    local Busy = false
    local LastSetPos = nil
    local ExternalUntil = 0
    local LastVelMag = 0
    local LastVoidFix = 0
    local WatchAcc = 0
    local SetupToken = 0
    local OrigPhys = nil
    local SetupCharacter = nil
    local VelThreshold = 110
    local AngLimit = 50 -- rad/s, di atas ini dianggap spin fling
    local MoverLinearMax = 400
    local MoverAngularMax = 150
    local MoverForceMax = 50000
    local MassDensity = 30
    local ZERO = Vector3.new(0, 0, 0)
    local Layers = {
        State = true,
        Platform = true,
        Joints = true,
        Clamp = true,
        Mover = true,
        Collide = true,
        Mass = true,
        Void = true,
        Flag = true
    }
    local RagdollStates = {
        [Enum.HumanoidStateType.Ragdoll] = true,
        [Enum.HumanoidStateType.FallingDown] = true,
        [Enum.HumanoidStateType.Physics] = true
    }
    local RagdollJoints = {
        BallSocketConstraint = true,
        HingeConstraint = true,
        RodConstraint = true
    }
    local MoverClasses = {
        BodyVelocity = true,
        BodyAngularVelocity = true,
        BodyThrust = true,
        BodyForce = true,
        BodyPosition = true,
        LinearVelocity = true,
        AngularVelocity = true,
        VectorForce = true,
        Torque = true
    }
    local function Active(Name)
        return Enabled and Layers[Name] == true
    end

    -- LAPIS 3: Joints
    local function ClearMotors()
        for _, Conn in pairs(MotorConns) do
            Conn:Disconnect()
        end
        table.clear(MotorConns)
        table.clear(Motors)
    end
    local function CacheMotor(Motor)
        if Motors[Motor] then
            return
        end
        Motors[Motor] = {
            C0 = Motor.C0,
            C1 = Motor.C1,
            Part0 = Motor.Part0,
            Part1 = Motor.Part1,
            Name = Motor.Name
        }
        MotorConns[Motor] = Motor:GetPropertyChangedSignal("Enabled"):Connect(function()
            if Active("Joints") and not Motor.Enabled then
                Motor.Enabled = true
            end
        end)
    end
    local function RecreateMotor(OldMotor, Data)
        if not Data.Part0 or not Data.Part1 then
            return
        end
        local NewMotor = Instance.new("Motor6D")
        NewMotor.Name = Data.Name
        NewMotor.Part0 = Data.Part0
        NewMotor.Part1 = Data.Part1
        NewMotor.C0 = Data.C0
        NewMotor.C1 = Data.C1
        NewMotor.Parent = Data.Part0
        Motors[OldMotor] = nil
        if MotorConns[OldMotor] then
            MotorConns[OldMotor]:Disconnect()
            MotorConns[OldMotor] = nil
        end
        CacheMotor(NewMotor)
    end

    -- LAPIS 4: Clamp (anggota badan yang terlepas dari assembly utama ikut di-nol-kan)
    local function ZeroLimbs()
        if not Character or not RootPart then
            return
        end
        pcall(function()
            local Main = RootPart.AssemblyRootPart
            for _, Part in ipairs(Character:GetChildren()) do
                if Part:IsA("BasePart") and Part.AssemblyRootPart ~= Main then
                    Part.AssemblyLinearVelocity = ZERO
                    Part.AssemblyAngularVelocity = ZERO
                end
            end
        end)
    end
    -- batas relatif ke WalkSpeed, jadi jalan biasa (termasuk speed tinggi) tidak kena. return true kalau ada yang di-cap
    local function ClampNow(State)
        local Vel = RootPart.AssemblyLinearVelocity
        local Ang = RootPart.AssemblyAngularVelocity
        local Horizontal = Vector3.new(Vel.X, 0, Vel.Z)
        local WalkSpeed = Humanoid.WalkSpeed
        local Walking = State == Enum.HumanoidStateType.Running or State == Enum.HumanoidStateType.RunningNoPhysics
        local Limit = math.max(VelThreshold, WalkSpeed * 1.6 + 30)
        if Walking then
            Limit = Limit * 1.5
        end
        if Horizontal.Magnitude > Limit or (Vel.Y > Limit and State ~= Enum.HumanoidStateType.Jumping) then
            if Horizontal.Magnitude > WalkSpeed then
                Horizontal = Horizontal.Unit * WalkSpeed
            end
            RootPart.AssemblyLinearVelocity = Vector3.new(Horizontal.X, math.clamp(Vel.Y, -35, 35), Horizontal.Z)
            RootPart.AssemblyAngularVelocity = ZERO
            ZeroLimbs()
            return true
        elseif Ang.Magnitude > AngLimit then
            RootPart.AssemblyAngularVelocity = ZERO
            ZeroLimbs()
            return true
        end
        return false
    end
    -- jalan SEBELUM fisika tiap frame (Stepped): lonjakan dibuang sebelum sempat menggerakkan karakter
    local function PreClamp()
        if not Active("Clamp") or not Humanoid or not RootPart or not RootPart.Parent then
            return
        end
        if os.clock() < ExternalUntil then
            return
        end
        local State = Humanoid:GetState()
        if State == Enum.HumanoidStateType.Seated or State == Enum.HumanoidStateType.Dead then
            return
        end
        ClampNow(State)
    end

    -- LAPIS 5: Mover
    local function MoverTooStrong(Obj)
        local Ok, Bad = pcall(function()
            local C = Obj.ClassName
            if C == "BodyVelocity" then
                return Obj.Velocity.Magnitude > MoverLinearMax
            elseif C == "BodyAngularVelocity" then
                return Obj.AngularVelocity.Magnitude > MoverAngularMax
            elseif C == "BodyThrust" or C == "BodyForce" then
                return Obj.Force.Magnitude > MoverForceMax
            elseif C == "BodyPosition" then
                return RootPart ~= nil and (Obj.Position - RootPart.Position).Magnitude > 600
            elseif C == "LinearVelocity" then
                return Obj.VectorVelocity.Magnitude > MoverLinearMax
            elseif C == "AngularVelocity" then
                return Obj.AngularVelocity.Magnitude > MoverAngularMax
            elseif C == "VectorForce" then
                return Obj.Force.Magnitude > MoverForceMax
            elseif C == "Torque" then
                return Obj.Torque.Magnitude > MoverForceMax
            end
            return false
        end)
        return Ok and Bad == true
    end
    local function CheckMover(Obj)
        if not Active("Mover") or os.clock() < ExternalUntil then
            return
        end
        if MoverClasses[Obj.ClassName] and MoverTooStrong(Obj) then
            pcall(function()
                Obj:Destroy()
            end)
        end
    end

    -- LAPIS 6: Collide (anti fling tabrakan). Bagian tubuh langsung dicek tiap frame, aksesori/tool (descendant) dicek tiap tick watchdog
    local function NoCollideChar(Char, Deep)
        local List = Deep and Char:GetDescendants() or Char:GetChildren()
        for _, Obj in ipairs(List) do
            if Obj:IsA("BasePart") and Obj.CanCollide then
                Obj.CanCollide = false
            end
        end
    end
    local function NoCollideOthers(Deep)
        for _, P in ipairs(Players:GetPlayers()) do
            if P ~= LocalPlayer then
                local Char = P.Character
                if Char then
                    NoCollideChar(Char, Deep)
                end
            end
        end
    end

    -- LAPIS 7: Mass
    local function ApplyMass()
        if not Active("Mass") or not RootPart then
            return
        end
        pcall(function()
            if OrigPhys == nil then
                OrigPhys = {Part = RootPart, Props = RootPart.CustomPhysicalProperties or false}
            end
            RootPart.CustomPhysicalProperties = PhysicalProperties.new(MassDensity, 0.3, 0, 1, 1)
        end)
    end
    local function RestoreMass()
        local Old = OrigPhys
        OrigPhys = nil
        if Old and Old.Part and Old.Part.Parent then
            pcall(function()
                Old.Part.CustomPhysicalProperties = Old.Props or nil
            end)
        end
    end

    -- LAPIS 9: Flag
    local function IsRagdollName(Name)
        return type(Name) == "string" and string.find(string.lower(Name), "ragdoll", 1, true) ~= nil
    end
    local function ClearFlagsOn(Holder)
        for Name, Value in pairs(Holder:GetAttributes()) do
            if type(Value) == "boolean" and Value and IsRagdollName(Name) then
                Holder:SetAttribute(Name, false)
            end
        end
        for _, Child in ipairs(Holder:GetChildren()) do
            if Child:IsA("BoolValue") and Child.Value and IsRagdollName(Child.Name) then
                Child.Value = false
            end
        end
    end
    local function ClearFlags()
        if not Active("Flag") then
            return
        end
        pcall(function()
            if Character then
                ClearFlagsOn(Character)
            end
            if Humanoid then
                ClearFlagsOn(Humanoid)
            end
            if RootPart then
                ClearFlagsOn(RootPart)
            end
            ClearFlagsOn(LocalPlayer)
        end)
    end

    local function DisconnectHumanoid()
        if StateConn then
            StateConn:Disconnect()
            StateConn = nil
        end
        if PlatformConn then
            PlatformConn:Disconnect()
            PlatformConn = nil
        end
        if DescendantConn then
            DescendantConn:Disconnect()
            DescendantConn = nil
        end
        if HeartbeatConn then
            HeartbeatConn:Disconnect()
            HeartbeatConn = nil
        end
        RestoreMass()
        LastStableCF = nil
        LastSetPos = nil
        Humanoid = nil
        RootPart = nil
        ClearMotors()
    end

    -- LAPIS 1-3: pemulihan penuh
    local function Recover(Snap)
        if Busy or not Enabled or not Character or not Humanoid or not RootPart then
            return
        end
        local External = os.clock() < ExternalUntil
        if External then
            Snap = false
        end
        Busy = true
        local Char = Character
        task.wait(0.01)
        pcall(function()
            for _, Desc in ipairs(Char:GetDescendants()) do
                if RagdollJoints[Desc.ClassName] then
                    Desc:Destroy()
                end
            end
            if not External then
                Humanoid.PlatformStand = false
            end
            Humanoid.AutoRotate = true
            RootPart.AssemblyLinearVelocity = ZERO
            RootPart.AssemblyAngularVelocity = ZERO
            ZeroLimbs()
            if Snap and LastStableCF then
                RootPart.CFrame = LastStableCF
                LastSetPos = LastStableCF.Position
            end
            Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
        task.wait(0.02)
        pcall(function()
            Humanoid:ChangeState(Enum.HumanoidStateType.Running)
        end)
        Busy = false
    end

    local function ForceStand(Dt)
        Dt = Dt or 1 / 60
        if not Enabled then
            return
        end
        if not Humanoid or not RootPart then
            return
        end
        local Now = os.clock()
        if Layers.Platform and Humanoid.PlatformStand and Now >= ExternalUntil then
            Humanoid.PlatformStand = false
        end
        local State = Humanoid:GetState()
        if Layers.State and RagdollStates[State] then
            task.spawn(Recover, true)
        end
        if Layers.Joints then
            local ToRecreate = {}
            for Motor, Data in pairs(Motors) do
                if not Motor.Parent then
                    table.insert(ToRecreate, {Motor, Data})
                elseif not Motor.Enabled then
                    Motor.Enabled = true
                elseif Motor.C0 ~= Data.C0 or Motor.C1 ~= Data.C1 then
                    Motor.C0 = Data.C0
                    Motor.C1 = Data.C1
                end
            end
            for _, Entry in ipairs(ToRecreate) do
                RecreateMotor(Entry[1], Entry[2])
            end
        end
        local CurrentPos = RootPart.Position
        local Vel = RootPart.AssemblyLinearVelocity
        local VelMag = Vel.Magnitude
        local PhysMax = math.max(VelMag, LastVelMag) * Dt * 1.5 + 0.02 + Dt * 2
        LastVelMag = VelMag
        if LastSetPos and (CurrentPos - LastSetPos).Magnitude > PhysMax then
            ExternalUntil = Now + 0.25
        end
        LastSetPos = CurrentPos
        if Now < ExternalUntil or State == Enum.HumanoidStateType.Seated or State == Enum.HumanoidStateType.Dead then
            LastStableCF = RootPart.CFrame
            return
        end
        -- LAPIS 8: Void. Terlempar sampai mau kena FallenPartsDestroyHeight -> balik ke posisi aman terakhir
        if Layers.Void and LastStableCF and Now - LastVoidFix > 1 then
            local VoidY = Workspace.FallenPartsDestroyHeight
            if VoidY > -1e6 and CurrentPos.Y < VoidY + 40 and LastStableCF.Position.Y > VoidY + 40 then
                LastVoidFix = Now
                pcall(function()
                    RootPart.AssemblyLinearVelocity = ZERO
                    RootPart.AssemblyAngularVelocity = ZERO
                    ZeroLimbs()
                    RootPart.CFrame = LastStableCF + Vector3.new(0, 3, 0)
                    LastSetPos = RootPart.Position
                end)
                return
            end
        end
        -- LAPIS 4 (sesudah fisika): cap lagi kalau masih ada yang lolos dari Stepped
        local Hit = false
        if Layers.Clamp then
            Hit = ClampNow(State)
        end
        local Walking = State == Enum.HumanoidStateType.Running or State == Enum.HumanoidStateType.RunningNoPhysics
        if not Hit and Walking and Now - LastSave > 0.15 then
            LastStableCF = RootPart.CFrame
            LastSave = Now
        end
        if RootPart.Anchored then
            RootPart.Anchored = false
        end
    end

    -- LAPIS 10: Watchdog (tiap 0.25 dtk)
    local function Watchdog()
        local Char = LocalPlayer.Character
        if Char and Char.Parent and Char ~= Character then
            task.spawn(SetupCharacter, Char)
            return
        end
        if not Character or not Humanoid or not RootPart then
            return
        end
        if not Humanoid.Parent or not RootPart.Parent then
            if Character.Parent and Character:FindFirstChildOfClass("Humanoid") and Character:FindFirstChild("HumanoidRootPart") then
                task.spawn(SetupCharacter, Character)
            end
            return
        end
        if not (HeartbeatConn and HeartbeatConn.Connected and StateConn and StateConn.Connected and PlatformConn and PlatformConn.Connected and DescendantConn and DescendantConn.Connected) then
            task.spawn(SetupCharacter, Character)
            return
        end
        if Layers.State then
            for State in pairs(RagdollStates) do
                if Humanoid:GetStateEnabled(State) then
                    Humanoid:SetStateEnabled(State, false)
                end
            end
        end
        Humanoid.RequiresNeck = false
        if Layers.Mass then
            local P = RootPart.CustomPhysicalProperties
            if not P or P.Density ~= MassDensity then
                ApplyMass()
            end
        end
        if Layers.Mover and os.clock() >= ExternalUntil then
            for _, Obj in ipairs(Character:GetDescendants()) do
                if MoverClasses[Obj.ClassName] then
                    CheckMover(Obj)
                end
            end
        end
        if Layers.Collide then
            NoCollideOthers(true)
        end
        ClearFlags()
    end

    SetupCharacter = function(Char)
        SetupToken = SetupToken + 1
        local Token = SetupToken
        DisconnectHumanoid()
        Character = Char
        local Hum = Char:WaitForChild("Humanoid")
        local Root = Char:WaitForChild("HumanoidRootPart")
        if Token ~= SetupToken or not Enabled then
            return
        end
        Humanoid = Hum
        RootPart = Root
        for _, Desc in ipairs(Char:GetDescendants()) do
            if Desc:IsA("Motor6D") then
                CacheMotor(Desc)
            end
        end
        Hum.BreakJointsOnDeath = false
        Hum.RequiresNeck = false
        Hum.AutoRotate = true
        if Layers.State then
            for State in pairs(RagdollStates) do
                Hum:SetStateEnabled(State, false)
            end
        end
        StateConn = Hum.StateChanged:Connect(function(_, NewState)
            if Active("State") and RagdollStates[NewState] then
                Hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                task.spawn(Recover, true)
            end
        end)
        PlatformConn = Hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
            if Active("Platform") and Hum.PlatformStand and os.clock() >= ExternalUntil then
                Hum.PlatformStand = false
                task.spawn(Recover, true)
            end
        end)
        DescendantConn = Char.DescendantAdded:Connect(function(Desc)
            if Desc:IsA("Motor6D") then
                CacheMotor(Desc)
            elseif RagdollJoints[Desc.ClassName] then
                if Active("Joints") then
                    Desc:Destroy()
                end
            elseif MoverClasses[Desc.ClassName] then
                task.defer(CheckMover, Desc)
            elseif Desc:IsA("BoolValue") and Active("Flag") and IsRagdollName(Desc.Name) then
                Desc.Value = false
            end
        end)
        LastStableCF = Root.CFrame
        ApplyMass()
        ClearFlags()
        HeartbeatConn = RunService.Heartbeat:Connect(ForceStand)
    end
    local function SetEnabled(_)
        Enabled = true -- auto ON, tidak bisa dimatikan
        if LocalPlayer.Character and not HeartbeatConn then
            task.spawn(SetupCharacter, LocalPlayer.Character)
        end
    end
    local CharAddedConn = LocalPlayer.CharacterAdded:Connect(function(Char)
        if Enabled then
            task.wait(0.1)
            SetupCharacter(Char)
        end
    end)
    -- jalan SEBELUM fisika: LAPIS 6 (Collide) + LAPIS 4 (Clamp pra-fisika)
    local SteppedConn = RunService.Stepped:Connect(function()
        if not Enabled then
            return
        end
        if Layers.Collide then
            pcall(NoCollideOthers, false)
        end
        pcall(PreClamp)
    end)
    local WatchConn = RunService.Heartbeat:Connect(function(Dt)
        if not Enabled then
            return
        end
        WatchAcc = WatchAcc + Dt
        if WatchAcc < 0.25 then
            return
        end
        WatchAcc = 0
        pcall(Watchdog)
    end)
    SPHINX.OnUnload(function() -- refresh: matikan instance lama (semua koneksi) supaya tidak numpuk
        Enabled = false
        pcall(function() CharAddedConn:Disconnect() end)
        pcall(function() SteppedConn:Disconnect() end)
        pcall(function() WatchConn:Disconnect() end)
        pcall(DisconnectHumanoid)
    end)
    SetEnabled(true)
    local function AllowMove(Duration)
        ExternalUntil = os.clock() + (Duration or 1)
    end
    local function SetLayer(Name, Value)
        if Layers[Name] == nil then
            return false
        end
        Layers[Name] = Value and true or false
        if Name == "Mass" then
            if Layers.Mass then
                ApplyMass()
            else
                RestoreMass()
            end
        elseif Name == "State" and not Layers.State and Humanoid then
            for State in pairs(RagdollStates) do
                pcall(function() Humanoid:SetStateEnabled(State, true) end)
            end
        end
        return true
    end
    pcall(function()
        local Env = (getgenv and getgenv()) or _G
        Env.AntiRagdollAllowMove = AllowMove
        Env.AntiRagdollSetLayer = SetLayer
    end)
    return {
        Set = SetEnabled,
        IsEnabled = function() return Enabled end,
        AllowMove = AllowMove,
        SetLayer = SetLayer,
        GetLayers = function()
            local Copy = {}
            for K, V in pairs(Layers) do
                Copy[K] = V
            end
            return Copy
        end
    }
end)()

function SPHINX:CreateWindow(C)
    C = C or {}
    SPHINX._tk = 1.25 -- ukuran teks sesuai video: judul baris ~14, deskripsi ~11, tab ~14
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
            if not C.CodeBanner then BANNER, BANNER2 = loadBanner() end -- banner gambar GitHub (default)
            if BANNER == "" then SXBANNER = true end                    -- gagal dimuat / executor tanpa file API -> banner buatan kode
        end
    end

    local pl = Players.LocalPlayer
    local pg = pl:WaitForChild("PlayerGui")
    local host = pg
    pcall(function() if gethui then host = gethui() end end) -- cadangan: gethui()
    pcall(function() -- UTAMA: CoreGui (dites dulu pakai Folder; kalau ditolak executor, tetap gethui() / PlayerGui)
        local cg = game:GetService("CoreGui")
        local t = Instance.new("Folder")
        t.Parent = cg
        local okp = (t.Parent == cg)
        t:Destroy()
        if okp then host = cg end
    end)
    do -- hapus sisa UI lama di semua tempat yang mungkin (CoreGui, gethui, PlayerGui)
        local list = {host, pg}
        pcall(function() if gethui then list[#list + 1] = gethui() end end)
        pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
        for _, h in ipairs(list) do
            pcall(function()
                local old = h:FindFirstChild("SPHINX_HUB")
                if old then old:Destroy() end
            end)
        end
    end
    pcall(function()
        local ob = Lighting:FindFirstChild("SPHINX_Blur")
        if ob then ob:Destroy() end
    end)
    local gui = new("ScreenGui", {Name = "SPHINX_HUB", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true, DisplayOrder = 100})
    gui.Parent = host
    SPHINX.OnUnload(function() pcall(function() gui:Destroy() end) end) -- refresh: UI lama dihapus saat script dijalankan ulang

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
    ANIM_SPEED = 1
    DEFAULT_STYLE = QUINT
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
    local DEFAULT, MINS, MAXS = Vector2.new(470, 270), Vector2.new(400, 240), Vector2.new(1000, 660)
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
    local VID_H = 323 / 720 -- video Napoleon: window 564x323 di layar 1616x720 -> tinggi window = 44,9% tinggi layar
    local function autoScale() -- HP/tablet: tinggi window ~45% tinggi layar (sama seperti video)
        if not UIS.TouchEnabled then return 1 end
        local vp = viewport()
        return math.clamp(VID_H * vp.Y / (winSize.Y * fitOf(vp)), 0.6, 1.5)
    end
    if F.SizeVideo ~= true then F.SizeVideo, F.UIScale = true, nil persist() end -- sekali saja: buang skala lama tersimpan supaya ukuran baru (sesuai video) dipakai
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
    local blurOn = false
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
    -- TOAST (kanan bawah, maksimal 5, klik untuk menutup) + riwayat untuk lonceng
    ------------------------------------------------------------------
    local TW = 321 -- lebar toast (video: 385px / 1,2 skala)
    local toastHolder = new("Frame", {Name = "Toasts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.928, 0, 0.146, 0), Size = UDim2.new(0, TW, 0.854, 0), BackgroundTransparency = 1, ZIndex = 200}, root)
    local toastLay = new("UIListLayout", {Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top}, toastHolder)
    local Toast = {side = 1} -- side: 1 = toast masuk dari kanan, -1 = dari kiri
    function Toast.setPos(name) -- "Bottom right" / "Bottom left" / "Top right" / "Top left"
        name = tostring(name or "")
        local left, top = name:find("left", 1, true) ~= nil, name:find("Top", 1, true) ~= nil
        Toast.side = left and -1 or 1
        toastHolder.AnchorPoint = Vector2.new(left and 0 or 1, top and 0 or 1)
        if top and not left then toastHolder.Position = UDim2.new(0.928, 0, 0.146, 0) -- "Top right" = posisi di video
        else toastHolder.Position = UDim2.new(left and 0 or 1, left and 20 or -20, top and 0 or 1, top and 12 or -20) end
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
        local GAP = 10 -- jarak antar toast ada DI DALAM wrap (di atas kartu), jadi tumpukan bisa menutup tanpa loncat
        local H = acts and 112 or 81 -- video: kartu 321x81
        local wrap = new("Frame", {Size = UDim2.new(1, 0, 0, NOANIM and (H + GAP) or 0), BackgroundTransparency = 1, LayoutOrder = toastN}, toastHolder)
        local m = new("Frame", {Position = UDim2.fromOffset((TW + 30) * Toast.side, GAP), Size = UDim2.new(1, 0, 1, -GAP), BackgroundColor3 = Color3.fromRGB(14, 14, 16), BackgroundTransparency = 0.08, BorderSizePixel = 0, ClipsDescendants = true}, wrap)
        corner(m, 8)
        stroke(m, WHITE, 1.2, 0.62) -- tepi abu terang seperti video
        local ic = new("Frame", {Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(176, 173, 176), BorderSizePixel = 0}, m)
        corner(ic, 6)
        staticMark(ic, 16, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}) -- logo di tiap toast (video)
        mkIcon(m, "close", 12, Color3.fromRGB(235, 235, 240), {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12)})
        text(m, {Text = tostring(C.Title or C.Name or LOGONAME), Position = UDim2.fromOffset(36, 6), Size = UDim2.new(1, -66, 0, 24), W = 3, TextSize = 10, TextColor3 = WHITE, TextTruncate = NOTRUNC}) -- nama script di samping ikon
        text(m, {Text = tostring(title or ""), Position = UDim2.fromOffset(6, 31), Size = UDim2.new(1, -36, 0, 15), W = 3, TextSize = 10, TextColor3 = WHITE})
        text(m, {Text = tostring(msg or ""), Position = UDim2.fromOffset(6, 47), Size = UDim2.new(1, -36, 0, 28), TextSize = 8, W = 3, TextColor3 = Color3.fromRGB(200, 200, 205), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top})
        local gone, entry = false, {}
        local function leave()
            if gone then return end
            gone = true
            for i, e in ipairs(toasts) do if e == entry then table.remove(toasts, i) break end end
            play(m, {Position = UDim2.fromOffset((TW + 30) * Toast.side, GAP)}, 0.45, QUINT, Enum.EasingDirection.In)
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
            local row = new("Frame", {Position = UDim2.fromOffset(6, 82), Size = UDim2.new(1, -12, 0, 22), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8}, m)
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
    gui.Destroying:Connect(function() pcall(function() shell:Destroy() end) end) -- shell bisa sedang dilepas dari gui (minimize), jadi hancurkan manual
    local wsh = shadow(shell)
    local win = new("Frame", {Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.03, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, shell)
    corner(win, 15) -- Napoleon: Main UICorner 15
    stroke(win, T.accent, 1.2, 1) -- Napoleon: stroke Main transparan penuh
    local winG = new("UIGradient", {Rotation = 135}, win)
    local function paintWin()
        winG.Color = ColorSequence.new(T.bg) -- latar polos gelap
    end
    paintWin()
    themeFns[#themeFns + 1] = paintWin
    -- ILUSTRASI LATAR: maskot SPHINX (gambar GitHub, latar putih sudah dihapus) di pojok kanan bawah window. Tanpa pengaturan: selalu tampil, transparansi tetap.
    -- Dibuat PERTAMA supaya selalu di belakang sidebar & konten. Ganti ART_T (0 = penuh, 1 = hilang) kalau mau lebih jelas / lebih samar.
    do
        local ART_T = 0.9
        local img = new("ImageLabel", {Name = "Mascot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.58, 0, 0.56, 0), Size = UDim2.fromScale(0.66, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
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
    local ctxWin = newCtx(win, 15)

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
    local SIDE_W, LOGO_H, FOOT_H = 148, 38, 45 -- LOGO_H sekarang = tinggi TOPBAR (logo + chip + tombol window), sidebar & konten mulai di bawahnya
    local sbg = new("Frame", {Name = "Sidebar", Position = UDim2.fromOffset(0, LOGO_H), Size = UDim2.new(0, SIDE_W, 1, -LOGO_H), BackgroundColor3 = T.side, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, win)
    corner(sbg, 12)
    new("Frame", {Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 12, 1, 0), BackgroundColor3 = T.side, BackgroundTransparency = 1, BorderSizePixel = 0}, sbg) -- luruskan sisi kanan
    new("Frame", {Name = "Separator", Position = UDim2.fromOffset(SIDE_W - 1, LOGO_H), Size = UDim2.new(0, 1, 1, -LOGO_H), BackgroundColor3 = T.outline, BackgroundTransparency = 1, BorderSizePixel = 0}, win) -- Napoleon: tidak ada garis pemisah sidebar

local dragLogo = new("Frame", {Name = "LogoArea", Size = UDim2.new(0, SIDE_W - 1, 0, LOGO_H), BackgroundTransparency = 1, Active = true}, win)
    local BS = 22                                    -- ukuran logo di topbar (px)
    local BX, BY = 8, math.floor((LOGO_H - BS) / 2) -- posisi badge: kiri, tengah vertikal

    -- glow aksen berlapis di belakang badge (berdenyut pelan, diam kalau "Reduce animation" aktif)
    for i, pad in ipairs({}) do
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
    if false then -- banner kartu lama (tidak dipakai di gaya video)
        -- banner SPHINX (cadangan buatan kode): kartu gelap | logo kucing | wordmark renggang
        local card = new("Frame", {Name = "SxBanner", Position = UDim2.fromOffset(9, 7), Size = UDim2.new(1, -18, 1, -14), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2}, dragLogo)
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
    elseif LOGO == "" then
        -- gaya video: logo kucing SPHINX kecil di kiri topbar (warna ikut aksen tema). Memakai lapisan tint banner; kalau gambar tidak termuat -> logo buatan kode.
        bnT = nil
        sxMark(dragLogo, BS, {Name = "TopMark", Position = UDim2.fromOffset(BX, BY), ZIndex = 2}, 0.15)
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
    local NX = 38 -- Napoleon: judul di x = 38
    local nm = text(dragLogo, {Name = "LogoName", Text = LOGONAME, Position = UDim2.fromOffset(NX, 0), Size = UDim2.new(1, -(NX + 8), 1, 0),
        W = 3, TextSize = 14, TextScaled = true, TextTruncate = NOTRUNC, ZIndex = 2})
    new("UITextSizeConstraint", {MinTextSize = 7, MaxTextSize = 14}, nm)
    local ng = new("UIGradient", {}, nm)
    nm.Visible = true

    -- garis pemisah tipis di bawah banner (nuansa ungu)
    local ll = new("Frame", {Name = "LogoLine", Position = UDim2.fromOffset(0, LOGO_H), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.5, BorderSizePixel = 0}, win)
    new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, ll) -- Napoleon: DecideFrame gradien memudar di tepi

    local function paintBanner()
        if bnT then bnT.ImageColor3 = bannerTint(T.accent) end
        if bgG then bgG.Color = ColorSequence.new(T.accent:Lerp(WHITE, 0.12), T.accent2) end
        if chG then chG.Color = ColorSequence.new(WHITE, T.accentL) end
        ng.Color = ColorSequence.new(WHITE, T.accentL:Lerp(WHITE, 0.5))
        ll.BackgroundColor3 = T.accent -- garis header (aksen)
    end
    paintBanner()
    themeFns[#themeFns + 1] = paintBanner
    
    local NAV_Y = 12
    local nav = new("ScrollingFrame", {Name = "Nav", Active = true, Position = UDim2.fromOffset(9, NAV_Y), Size = UDim2.new(1, -18, 1, -(NAV_Y + FOOT_H)), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y}, sbg)
    new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3)}, nav) -- jarak antar grup
    new("UIPadding", {PaddingLeft = UDim.new(0, 0), PaddingRight = UDim.new(0, 0), PaddingTop = UDim.new(0, 0)}, nav)

    -- kartu profil (kiri bawah): avatar + nama + @username. Klik = buka / tutup UI Settings
    local setBtn = new("TextButton", {Name = "UISettings", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -10), Size = UDim2.new(1, -18, 0, 35), BackgroundColor3 = WHITE, BackgroundTransparency = 0.935,
        Text = "", AutoButtonColor = false, BorderSizePixel = 0}, sbg)
    corner(setBtn, 6)
    stroke(setBtn, T.outline, 1, 1)
    do
        local avatar = new("ImageLabel", {Name = "Avatar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = T.chip, BorderSizePixel = 0,
            ScaleType = Enum.ScaleType.Crop}, setBtn)
        corner(avatar, "full")
        Window._prof = {avatar = avatar}
        task.spawn(function()
            local ok, img = pcall(function() return Players:GetUserThumbnailAsync(pl.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
            if ok and type(img) == "string" and img ~= "" then avatar.Image = img end
        end)
    end
    local setIc = mkIcon(setBtn, "settings", 11, T.dim, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0)})
    local setLb = text(setBtn, {Text = tostring((pl.DisplayName ~= "" and pl.DisplayName) or pl.Name), Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -56, 1, 0), W = 3, TextSize = 11, TextColor3 = Color3.fromRGB(231, 231, 231), TextTruncate = Enum.TextTruncate.AtEnd})
    Window._prof.name, Window._prof.user = setLb, text(setBtn, {Text = "@" .. pl.Name, Position = UDim2.fromOffset(42, 20), Size = UDim2.new(1, -64, 0, 14), W = 1, TextSize = 9, TextColor3 = T.dim, TextTruncate = Enum.TextTruncate.AtEnd, Visible = false})

    ------------------------------------------------------------------
    -- MAIN: judul halaman + subjudul, tombol bintang / lonceng / pencarian, chip sub-tab, konten
    ------------------------------------------------------------------
    local main = new("Frame", {Name = "Main", Position = UDim2.fromOffset(SIDE_W, LOGO_H), Size = UDim2.new(1, -(SIDE_W + 9), 1, -(LOGO_H + 9)), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, win)
    local dragMain = new("Frame", {Name = "DragZone", Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, Active = true}, main)
    local titleL = text(main, {Name = "Title", Text = "", Position = UDim2.fromOffset(14, 11), Size = UDim2.new(1, -270, 0, 18), W = 3, TextSize = 14})
    skin(titleL, "TextColor3", "accentL")
    local subL = text(main, {Name = "Subtitle", Text = "", Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -270, 0, 12), TextSize = 10, W = 1, TextColor3 = T.faint})
    titleL.Visible, subL.Visible = false, false -- gaya video: tidak ada judul halaman di header, hanya tombol back + search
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

    local sBox = new("Frame", {Name = "Search", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(25, 12), Size = UDim2.new(1, -25, 0, 29), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, main)
    corner(sBox, 10)
    local sStroke = stroke(sBox, WHITE, 1, 0.75)
    mkIcon(sBox, "search", 13, WHITE, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0)})
    local sInput = new("TextBox", {Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(24, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", PlaceholderText = "Search...",
        PlaceholderColor3 = Color3.fromRGB(150, 150, 150), TextColor3 = T.text, FontFace = FONT[5], TextSize = 11, TextXAlignment = XL, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd}, sBox)
    sInput.Focused:Connect(function() play(sStroke, {Transparency = 0.45}, 0.2) end)
    sInput.FocusLost:Connect(function() play(sStroke, {Transparency = 0.75}, 0.2) end)

    -- tombol back "<" (video): sembunyikan / tampilkan sidebar supaya area konten lebih lebar di layar kecil
    do
        local bkB = new("TextButton", {Name = "SidebarToggle", Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(20, 29), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, main)
        corner(bkB, 8)
        stroke(bkB, WHITE, 1, 0.75)
        local bkIc = mkIcon(bkB, "chevron", 12, T.text, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 90})
        bkB.MouseEnter:Connect(function() play(bkB, {BackgroundTransparency = 0.88}, 0.15) end)
        bkB.MouseLeave:Connect(function() play(bkB, {BackgroundTransparency = 0.93}, 0.15) end)
        local sideOpen = true
        bkB.MouseButton1Click:Connect(function()
            sideOpen = not sideOpen
            local x = sideOpen and SIDE_W or 9
            local sep = win:FindFirstChild("Separator")
            play(sbg, {Position = UDim2.fromOffset(sideOpen and 0 or -SIDE_W, LOGO_H)}, 0.22)
            if sep then play(sep, {Position = UDim2.fromOffset(sideOpen and (SIDE_W - 1) or -2, LOGO_H)}, 0.22) end
            play(main, {Position = UDim2.fromOffset(x, LOGO_H), Size = UDim2.new(1, -(x + 9), 1, -(LOGO_H + 9))}, 0.22)
            play(bkIc.inst, {Rotation = sideOpen and 90 or 270}, 0.22)
        end)
    end

    -- resize handle: tiga garis diagonal samar
    local rh = new("TextButton", {Name = "ResizeHandle", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 100}, win)
    local rLines = {}
    for _, cfg in ipairs({{6, -2, -2}, {10, -2, -6}, {14, -2, -10}}) do
        local ln = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, cfg[2], 1, cfg[3]), Size = UDim2.fromOffset(cfg[1], 1), Rotation = -45, BackgroundColor3 = T.faint, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 101}, rh)
        corner(ln, "full")
        rLines[#rLines + 1] = ln
    end
    rh.MouseEnter:Connect(function() for _, l in ipairs(rLines) do play(l, {BackgroundColor3 = T.accent}, 0.2) end end)
    rh.MouseLeave:Connect(function() for _, l in ipairs(rLines) do play(l, {BackgroundColor3 = T.faint}, 0.2) end end)

    ------------------------------------------------------------------
    -- LAUNCHER (gaya video): kotak kecil berisi logo kucing SPHINX di tepi kiri layar. Tap = buka/tutup window, tarik = pindah posisi. Tanpa loop per-frame.
    ------------------------------------------------------------------
    local launchPos = nil -- (x tengah, y atas) dalam koordinat virtual
    local launcher
    local setPillScale = function() end -- ubah ukuran launcher (persen), dipanggil dari Settings > Appearance > Pill size
    do
        local LS = 42 -- ukuran dasar kotak (px)
        local PS = math.clamp((tonumber(F.UIPillScale) or tonumber(C.PillScale) or 100) / 100, 0.6, 1.6)
        local s0 = math.floor(LS * PS + 0.5)
        launcher = new("Frame", {Name = "Launcher", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(s0, s0), BackgroundColor3 = T.side, BorderSizePixel = 0, Active = true, ZIndex = 90}, root)
        corner(launcher, 10)
        local ledge = stroke(launcher, T.outline, 1, 0.2)
        sxMark(launcher, 24, {Name = "LauncherMark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 91}, 0.2)
        setPillScale = function(v)
            PS = math.clamp(tonumber(v) or 1, 0.6, 1.6)
            local s = math.floor(LS * PS + 0.5)
            launcher.Size = UDim2.fromOffset(s, s)
        end
        launcher.MouseEnter:Connect(function() play(ledge, {Color = T.accent, Transparency = 0.3}, 0.15) end)
        launcher.MouseLeave:Connect(function() play(ledge, {Color = T.outline, Transparency = 0.2}, 0.15) end)
        themeFns[#themeFns + 1] = function() launcher.BackgroundColor3 = T.side ledge.Color = T.outline end
    end
    layoutLauncher = function()
        if not launchPos then launchPos = Vector2.new(34, math.floor(virt.Y * 0.34)) end -- default: tepi kiri layar (seperti video)
        local hw = math.max(16, math.floor(launcher.Size.X.Offset / 2)) -- setengah lebar pill (pill lama auto-size -> 40)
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
    corner(winVeil, 12)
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
        if shell.Parent ~= root then shell.Parent = root end -- window dipasang lagi (sebelumnya dilepas saat minimize)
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
        play(wsh, {ImageTransparency = 1}, 0.5) -- Napoleon: DropShadow ImageTransparency 1 (tanpa bayangan)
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
        if NOANIM then
            shell.Visible = false winVeil.Visible = false
            if C.DetachOnMinimize ~= false then shell.Parent = nil end -- minimize: window dilepas dari layar (CreateWindow({DetachOnMinimize = false}) untuk mematikan)
            return
        end
        local pc, sz = pillCenter(), shell.Size
        winVeil.BackgroundColor3 = T.bg
        winVeil.Visible = true
        play(winVeil, {BackgroundTransparency = 0}, 0.22, Enum.EasingStyle.Sine)
        play(shell, {Position = UDim2.fromOffset(pc.X - sz.X.Offset / 2, pc.Y - sz.Y.Offset / 2)}, 0.38, QUINT, Enum.EasingDirection.In)
        play(winScale, {Scale = 0.12}, 0.38, QUINT, Enum.EasingDirection.In)
        play(wsh, {ImageTransparency = 1}, 0.3)
        task.delay(aT(0.4), function() if not isOpen and vTok == my then
            shell.Visible = false winVeil.Visible = false
            if C.DetachOnMinimize ~= false then shell.Parent = nil end -- minimize: window dilepas dari layar
        end end)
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
    -- TOPBAR (gaya video): chip nama game | ping | executor + tombol minimize / maximize / close
    ------------------------------------------------------------------
    do
        local dragTop = new("Frame", {Name = "TopDrag", Position = UDim2.fromOffset(SIDE_W - 1, 0), Size = UDim2.new(1, -(SIDE_W - 1), 0, LOGO_H), BackgroundTransparency = 1, Active = true}, win)
        dragWin(dragTop)
        local bar = new("Frame", {Name = "TopControls", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0, math.floor(LOGO_H / 2)), Size = UDim2.fromOffset(0, 19), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 5}, win)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8)}, bar)
        local n = 0
        local function chip(txt, icon)
            n = n + 1
            local c = new("Frame", {LayoutOrder = n, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 19), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0}, bar)
            corner(c, "full")
            stroke(c, WHITE, 1, 0.85)
            new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, c)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4)}, c)
            if icon then mkIcon(c, icon, 11, WHITE, {LayoutOrder = 1}) end
            return text(c, {Text = txt, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 17), W = 5, TextSize = 11, TextColor3 = T.text, TextTruncate = NOTRUNC, LayoutOrder = 2})
        end
        chip(string.sub(curName, 1, 14))
        local pingLb = chip("-- ms", "signal")
        local exeName = "Executor"
        pcall(function() if identifyexecutor then exeName = tostring((identifyexecutor())) end end)
        chip(string.sub(exeName, 1, 12), "zap")
        -- ping dibaca tiap 2 detik dan hanya saat window terbuka (bukan loop per-frame)
        task.spawn(function()
            local Stats = game:GetService("Stats")
            while gui.Parent do
                if isOpen then
                    local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                    if ok and tonumber(v) then pingLb.Text = math.floor(v + 0.5) .. " ms" end
                end
                task.wait(2)
            end
        end)
        local wbar = new("Frame", {Name = "WinButtons", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, math.floor(LOGO_H / 2)), Size = UDim2.fromOffset(85, 25), BackgroundTransparency = 1, ZIndex = 5}, win)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5)}, wbar)
        local function wbtn(icon, act)
            n = n + 1
            local b = new("TextButton", {Name = icon, LayoutOrder = n, Size = UDim2.fromOffset(25, 25), BackgroundColor3 = WHITE, BackgroundTransparency = 0.999, Text = "", AutoButtonColor = false, BorderSizePixel = 0}, wbar)
            corner(b, 5)
            local bst = stroke(b, WHITE, 1, 1) -- Napoleon: stroke tombol muncul saat hover
            local ic = mkIcon(b, icon, 16, T.text, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            b.MouseEnter:Connect(function() play(bst, {Transparency = 0.85}, 0.12) end)
            b.MouseLeave:Connect(function() play(bst, {Transparency = 1}, 0.12) end)
            b.MouseButton1Click:Connect(act)
            return b, ic
        end
        wbtn("minus", function() closeA() end) -- minimize = sembunyikan ke launcher
        local maxed, prevSize = false, nil
        wbtn("maximize", function() -- maximize = besar / kembali ke ukuran semula
            if maxed then
                winSize = prevSize or DEFAULT
            else
                prevSize = winSize
                winSize = Vector2.new(math.clamp(virt.X - 40, MINS.X, MAXS.X), math.clamp(virt.Y - 40, MINS.Y, MAXS.Y))
            end
            maxed = not maxed
            winPos = nil
            layoutWin(0.25)
            syncSizeUI()
        end)
        local armed = false
        local _, cIc
        _, cIc = wbtn("close", function() -- close = tekan dua kali (tahan salah pencet), menutup UI sepenuhnya
            if armed then gui:Destroy() return end
            armed = true
            cIc.tint(T.bad, 0.15)
            notify("SPHINX", "Press X again to close the UI completely", T.warn, 2.5)
            task.delay(2.5, function()
                armed = false
                if cIc.inst and cIc.inst.Parent then cIc.tint(T.text, 0.15) end
            end)
        end)
    end

    ------------------------------------------------------------------
    -- NAVIGASI: grup (header + item halaman) -> halaman -> sub-tab (chip) -> kolom kartu
    ------------------------------------------------------------------
    local GH, IH, IGAP, HGAP = 0, 30, 3, 0 -- tinggi header grup, tinggi item, jarak antar item, jarak header -> item
    local TOP0, TOP1 = 45, 73 -- awal konten tanpa / dengan baris chip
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
        local scroll = new("ScrollingFrame", {Name = "Scroll", Active = true, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 0.3,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false}, parent)
        skin(scroll, "ScrollBarImageColor3", "accent")
        new("UIPadding", {PaddingTop = UDim.new(0, 0), PaddingBottom = UDim.new(0, 0), PaddingLeft = UDim.new(0, 0), PaddingRight = UDim.new(0, 0)}, scroll)
        local holder = new("Frame", {Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, scroll)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top}, holder)
        local single = true -- Napoleon: satu kolom penuh
        local function col(i)
            local c = new("Frame", {Name = "Col" .. i, Size = single and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i}, holder)
            new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, c)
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
            task.delay(d, function() if p.on then play(p.pill, {BackgroundTransparency = 1}, 0.12) end end)
        else
            set(p.pill, {BackgroundTransparency = 1})
        end
        set(p.pillSt, {Transparency = on and 0.85 or 1}) -- bingkai tipis aksen di item aktif
        if p.dot then set(p.dot, {BackgroundTransparency = 1}) end
        set(p.item, {BackgroundTransparency = on and 0.92 or 1}) -- Napoleon: Tab aktif = putih tr 0.92
        set(p.label, {TextColor3 = on and T.accentL or T.nav})
        p.label.FontFace = on and FONT[3] or FONT[2]
        p.icon.tint(on and T.iconOn or T.navIc, instant and 0 or 0.22)
        if p.badge then set(p.badge, {BackgroundTransparency = 1}) end
        set(p.bar, {Size = UDim2.fromOffset(3, 0)}) -- tanpa garis indikator (video)
        set(p.barGlow, {Size = UDim2.fromOffset(7, 0), BackgroundTransparency = 1})
        if p.iconGlow then set(p.iconGlow, {Transparency = 1}) end
    end
    local function paintSettingsBtn(on)
        play(setBtn, {BackgroundTransparency = on and 0.9 or 0.935}, 0.2)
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
            p.item = new("TextButton", {Name = name .. "Button", LayoutOrder = #g.pages + 1, Size = UDim2.new(1, 0, 0, IH), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = ""}, g.items)
            corner(p.item, 6)
            -- pil aktif (gradien horizontal), hanya tampil saat tab dipilih
            p.pill = new("Frame", {Name = "Pill", Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.pill, 4)
            p.pillG = new("UIGradient", {Rotation = 0}, p.pill)
            p.pillSt = skin(stroke(p.pill, T.accent, 1, 1), "Color", "accent")
            p.badge = new("Frame", {Name = "IconBadge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = T.chip, BackgroundTransparency = 1, BorderSizePixel = 0}, p.item)
            corner(p.badge, 6)
            new("UIGradient", {Rotation = 45, Color = ColorSequence.new(WHITE, Color3.fromRGB(170, 170, 182))}, p.badge)
            p.icon = mkIcon(p.badge, icon or "dot", 14, T.navIc, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)})
            if p.icon.inst:IsA("TextLabel") then -- ikon teks: outline lembut supaya terlihat bercahaya saat aktif
                p.iconGlow = skin(new("UIStroke", {Thickness = 1.5, Transparency = 1}, p.icon.inst), "Color", "accentL")
            end
            p.label = text(p.item, {Text = name, Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -30, 1, 0), W = 2, TextSize = 12, TextColor3 = T.nav})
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
                p.item.BackgroundColor3 = WHITE
                paintPill()
                paintItem(p, p.on, true)
            end
            g.pages[#g.pages + 1] = p
            relayoutGroup(g)
            p.item.MouseEnter:Connect(function()
                if not p.on then
                    play(p.item, {BackgroundTransparency = 0.96}, 0.15)
                    play(p.label, {TextColor3 = T.text}, 0.15)
                    p.icon.tint(T.iconOn, 0.15)
                end
            end)
            p.item.MouseLeave:Connect(function()
                if not p.on then
                    play(p.item, {BackgroundTransparency = 1}, 0.15)
                    play(p.label, {TextColor3 = T.nav}, 0.15)
                    p.icon.tint(T.navIc, 0.15)
                end
            end)
            p.item.MouseButton1Click:Connect(function()
                if ctxWin.d then ctxWin.d.close() end
                if cur ~= key then ripple(p.item, 120) end
                go(key)
            end)
        end
        p.frame = new("Frame", {Name = name, Position = UDim2.fromOffset(0, TOP0), Size = UDim2.new(1, 0, 1, -TOP0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, main)
        p.chips = new("ScrollingFrame", {Name = name .. "Chips", Active = true, Position = UDim2.fromOffset(0, 45), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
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
            if false and not instant and not NOANIM then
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
    -- GESER HALAMAN (sesuai video): halaman baru masuk dari kanan, halaman lama keluar ke kiri dengan jarak & kecepatan SAMA (carousel, tidak saling menimpa), ~0,42 dtk.
    -- Hanya 2 frame induk yang di-tween (bukan tiap elemen), jadi ringan. Klik tab lagi di tengah animasi = animasi sebelumnya langsung diselesaikan.
    local SLIDE_T = 0.42
    local slideOld, slideNew
    local function endSlide()
        if slideOld then slideOld.frame.Visible = false slideOld.frame.Position = UDim2.fromOffset(0, slideOld.top) slideOld.frame.ZIndex = 1 slideOld = nil end
        if slideNew then slideNew.frame.Position = UDim2.fromOffset(0, slideNew.top) slideNew.frame.ZIndex = 1 slideNew = nil end
    end
    local function showPage(p, old)
        p.frame.Visible = true
        p.chips.Visible = #p.subs > 0
        if #p.subs == 0 then p.dScroll.Visible = true end
        if old and old ~= p and not NOANIM and shell.Visible and main.AbsoluteSize.X > 2 then
            pvTok = pvTok + 1
            local my = pvTok
            slideOld, slideNew = old, p
            old.frame.Visible, old.frame.ZIndex, p.frame.ZIndex = true, 1, 2
            p.frame.Position = UDim2.new(1, 0, 0, p.top)
            play(p.frame, {Position = UDim2.new(0, 0, 0, p.top)}, SLIDE_T, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            play(old.frame, {Position = UDim2.new(-1, 0, 0, old.top)}, SLIDE_T, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            task.delay(aT(SLIDE_T + 0.04), function() if pvTok == my then endSlide() end end)
        else
            if old and old ~= p then old.frame.Visible = false end
            p.frame.Position = UDim2.fromOffset(0, p.top)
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
        if true or NOANIM or not old or not nw or old == nw or old.hidden or nw.hidden or not shell.Visible then return end -- pil melar dimatikan (berat)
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
        pvTok = pvTok + 1 -- batalkan timer geser sebelumnya
        endSlide()
        slideTo(old, pages[key])
        if old then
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
        showPage(p, old)
        updateStar()
    end

    themeFns[#themeFns + 1] = function()
        for _, p in pairs(pages) do
            if not p.hidden then
                p.item.BackgroundColor3 = WHITE
                p.label.TextColor3 = p.on and T.accentL or T.nav
                p.icon.tint(p.on and T.iconOn or T.navIc, 0)
            end
            for i, s in ipairs(p.subs) do
                s.chip.BackgroundColor3 = (p.curSub == i) and T.chipOn or T.chip
            end
        end
        if cur == SETTINGS then paintSettingsBtn(true) end
        updateStar()
    end

    setBtn.MouseEnter:Connect(function() if cur ~= SETTINGS then play(setBtn, {BackgroundTransparency = 0.9}, 0.15) end end)
    setBtn.MouseLeave:Connect(function() if cur ~= SETTINGS then play(setBtn, {BackgroundTransparency = 0.935}, 0.15) end end)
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
            pad = 0 -- Napoleon: tinggi baris tetap 46, isi diposisikan absolut (judul y10/y15, deskripsi y23)
            local f = new("Frame", {Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = WHITE, BackgroundTransparency = 0.935, BorderSizePixel = 0, LayoutOrder = nextOrder()}, K._cur or container) -- sedikit bening: maskot latar tembus tipis seperti di video
            corner(f, 13)
            new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, pad), PaddingBottom = UDim.new(0, pad)}, f)
            f:SetAttribute("Boxed", true)
            f:SetAttribute("PadY", pad)
            return f
        end
        local function overlay(f)
            local h = new("TextButton", {Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, f)
            if f:GetAttribute("Boxed") then -- tombol sentuh menutupi seluruh kotak (termasuk padding)
                local py = f:GetAttribute("PadY") or 0
                h.Position, h.Size = UDim2.fromOffset(-10, -py), UDim2.new(1, 20, 1, py * 2)
            end
            return h
        end
        -- judul + deskripsi di sisi kiri baris (rpad = ruang kosong di kanan)
        local function rowText(f, title, desc, rpad)
            local t = text(f, {Text = tostring(title), Position = UDim2.fromOffset(0, desc and 10 or 15), Size = UDim2.new(1, -rpad, 0, desc and 13 or 14), W = 3, TextSize = desc and 13 or 14, TextColor3 = Color3.fromRGB(230, 230, 230)})
            local d = desc and text(f, {Text = tostring(desc), Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, -rpad, 0, 12), TextSize = 12, W = 1, TextColor3 = WHITE, TextTransparency = 0.6})
            return t, d
        end
        -- baris berkotak: kotak menyala saat kursor di atasnya; baris biasa: judul menyala putih (dilewati di layar sentuh)
        local function hoverRow(hit, tl)
            if UIS.TouchEnabled and not UIS.MouseEnabled then return end
            local box = hit.Parent
            local boxed = box and box:GetAttribute("Boxed")
            hit.MouseEnter:Connect(function() if boxed then play(box, {BackgroundTransparency = 0.9}, 0.15) else play(tl, {TextColor3 = T.text}, 0.15) end end)
            hit.MouseLeave:Connect(function() if boxed then play(box, {BackgroundTransparency = 0.935}, 0.15) else play(tl, {TextColor3 = T.mid}, 0.15) end end)
        end

        ----------------------------------------------------------------
        -- SECTION / DIVIDER / LABEL / PARAGRAPH / INFO
        ----------------------------------------------------------------
        function K:Section(t)
            if type(t) == "table" then t = t.Title or t.Name or t.Text end
            local f = row(30)
            skin(text(f, {Text = tostring(t or ""), Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -50, 1, 0), W = 3, TextSize = 13, TextTruncate = NOTRUNC}), "TextColor3", "accent") -- judul seksi (Napoleon: SectionTitle 13, warna aksen)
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
            local f = new("Frame", {Name = "ParagraphFrame", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE, BackgroundTransparency = 0.935, BorderSizePixel = 0, LayoutOrder = nextOrder()}, K._cur or container)
            corner(f, 13)
            local tl = text(f, {Text = tostring(o.Title or o.Name or "Paragraph"), Size = UDim2.new(1, 0, 0, 13), W = 3, TextSize = 13, TextColor3 = Color3.fromRGB(231, 231, 231)})
            local dl = text(f, {Text = tostring(o.Desc or o.Content or ""), Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true, TextSize = 12, W = 1, TextColor3 = WHITE, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = NOTRUNC, RichText = true})
            new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10)}, f)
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
            local base = WHITE
            local b = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = base, BackgroundTransparency = 0.935, BorderSizePixel = 0, ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, f)
            corner(b, outlined and 6 or 13) -- Napoleon: tombol kartu corner 13, tombol kecil (Copy Link) corner 6
            local st = stroke(b, T.outline, 1, 1)
            local bsc = new("UIScale", {Scale = 1}, b) -- efek tekan: tombol mengecil sedikit lalu memantul balik
            local tl, dl
            if outlined then -- tombol kecil sebaris (K:Buttons), seperti tombol "Copy Link" di Paragraph Napoleon
                tl = text(b, {Text = tostring(title), Size = UDim2.fromScale(1, 1), TextXAlignment = XC, W = 3, TextSize = 12, TextColor3 = T.text})
            elseif desc then
                tl = text(b, {Text = tostring(title), Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 13), W = 3, TextSize = 13, TextColor3 = Color3.fromRGB(230, 230, 230)})
                dl = text(b, {Text = tostring(desc), Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -20, 0, 12), TextSize = 12, W = 1, TextColor3 = WHITE, TextTransparency = 0.6})
            else
                tl = text(b, {Text = tostring(title), Position = UDim2.fromOffset(10, 15), Size = UDim2.new(1, -20, 0, 14), W = 3, TextSize = 14, TextColor3 = Color3.fromRGB(230, 230, 230)})
            end
            local hit = overlay(b)
            local hov = false
            local function rest()
                play(b, {BackgroundTransparency = hov and 0.9 or 0.935}, 0.2)
            end
            hit.MouseEnter:Connect(function() hov = true rest() end)
            hit.MouseLeave:Connect(function() hov = false rest() play(bsc, {Scale = 1}, 0.25, BACK) end)
            hit.MouseButton1Down:Connect(function() play(bsc, {Scale = 0.97}, 0.08) end)
            hit.MouseButton1Up:Connect(function() play(bsc, {Scale = 1}, 0.4, BACK) end)
            hit.MouseButton1Click:Connect(function()
                ripple(b, 160)
                play(b, {BackgroundTransparency = 0.82}, 0.08)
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
            local sty = (o.Style == "outline") and "outline" or "card"
            return makeButton(row(sty == "outline" and 30 or 46), o, sty)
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
            local f = boxRow()
            local tl, dlab = rowText(f, title, desc, 80)
            local sw = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(35, 20), BackgroundColor3 = v and T.accent or WHITE, BackgroundTransparency = v and 0 or 0.92, BorderSizePixel = 0}, f)
            corner(sw, "full")
            local swSt = stroke(sw, v and T.accent or T.swLn, 1, 1)
            local function kpos(x) return UDim2.new(0, x and 18 or 3, 0.5, 0) end
            local function kcol(x) return x and onAcc() or T.knobOff end
            local knob = new("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = kpos(v), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = kcol(v), BorderSizePixel = 0}, sw)
            corner(knob, "full")
            local hit = overlay(f)
            hoverRow(hit, tl)
            local obj = {Value = v}
            local function upd(nv, silent)
                v, obj.Value = nv, nv
                play(sw, {BackgroundColor3 = v and T.accent or WHITE, BackgroundTransparency = v and 0 or 0.92}, 0.25)
                play(swSt, {Color = v and T.accent or T.swLn}, 0.25)
                play(knob, {Position = kpos(v)}, 0.34, BACK) -- knob meluncur dengan sedikit pantulan
                play(knob, {BackgroundColor3 = kcol(v)}, 0.2)
                F[flag] = v
                if not silent then persist() safe(o.Callback, v) end
            end
            hit.MouseButton1Click:Connect(function() upd(not v) end)
            themeFns[#themeFns + 1] = function() sw.BackgroundColor3 = v and T.accent or WHITE swSt.Color = v and T.accent or T.swLn knob.BackgroundColor3 = kcol(v) end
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
            local f = boxRow()
            local tl = text(f, {Text = tostring(o.Title or o.Name or flag or "Slider"), Position = UDim2.fromOffset(0, desc and 10 or 15), Size = UDim2.new(1, -160, 0, desc and 13 or 14), W = 3, TextSize = desc and 13 or 14, TextColor3 = Color3.fromRGB(231, 231, 231)})
            if desc then text(f, {Text = tostring(desc), Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, -160, 0, 12), TextSize = 12, W = 1, TextColor3 = WHITE, TextTransparency = 0.6}) end
            -- Napoleon: SliderFrame 100x3 (tr 0.8, corner 8) di kanan, kotak nilai (SliderInput) di kirinya
            local sbar = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(100, 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0}, f)
            corner(sbar, 8)
            local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0}, sbar)
            corner(fill, 8)
            local vl = new("TextBox", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -117, 0.5, 0), Size = UDim2.fromOffset(36, 20), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "",
                ClearTextOnFocus = false, FontFace = FONT[3], TextSize = 13, TextColor3 = WHITE, TextXAlignment = XC, TextTruncate = NOTRUNC, ZIndex = 3}, f) -- nilai (bisa diketik)
            local fg = new("UIGradient", {}, fill)
            local function paintFill() fg.Color = ColorSequence.new(T.accent, T.accent) end
            paintFill()
            themeFns[#themeFns + 1] = paintFill
            local knob = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2, Visible = true}, sbar) -- Napoleon: SliderCircle 8px
            corner(knob, "full")
            local kst = skin(stroke(knob, T.accent, 1, 0), "Color", "accent")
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
                    play(kst, {Transparency = 0, Thickness = 1}, 0.15)
                    task.delay(NOANIM and 0 or 0.18, function() if bTok == my then bub.Visible = false halo.Visible = false end end)
                end
            end
            local hit = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.fromOffset(116, 30), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4}, f)
            local function quant(x)
                x = math.clamp(mn + math.floor((x - mn) / step + 0.5) * step, mn, mx)
                return math.floor(x * 1000 + 0.5) / 1000
            end
            local curA = 0
            local function paintVal() -- teks nilai putih; gelap kalau isi bar (terang) menutupi teksnya
                local bw = sbar.AbsoluteSize.X / math.max(rootScale.Scale, 0.01)
                local tw = textW(vl.Text, 11) + 16
                local covered = bw > 0 and (curA * (bw - 4) + 2 > bw - tw)
                vl.TextColor3 = WHITE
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
            vl.FocusLost:Connect(function() -- kotak nilai bisa diketik
                local n = tonumber((vl.Text:gsub("[^%d%.%-]", "")))
                if n then
                    set(n)
                    if flag then F[flag] = val persist() end
                    safe(o.OnRelease, val)
                end
                render(val)
            end)
            track(hit,
                function(pos)
                    scroll.ScrollingEnabled = false
                    play(knob, {Size = UDim2.fromOffset(12, 12)}, 0.12)
                    play(tl, {TextColor3 = T.text}, 0.12)
                    bubble(true)
                    fromX(pos.X)
                    return true
                end,
                function(dx, dy, st, moved, pos) fromX(pos.X) end,
                function()
                    scroll.ScrollingEnabled = true
                    play(knob, {Size = UDim2.fromOffset(8, 8)}, 0.12)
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
            local f = boxRow()
            rowText(f, title, desc, 140)
            local _, box = inputBox(f, {nap = true, text = val, placeholder = o.Placeholder or "Type here...", clear = o.ClearOnFocus,
                wrap = {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(140, 30)}})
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

            local f = boxRow()
            rowText(f, title, desc, 160)
            local fld = new("Frame", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 3, 0.5, 0), Size = UDim2.fromOffset(148, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 0.949, BorderSizePixel = 0}, f)
            corner(fld, 8)
            local fst = stroke(fld, WHITE, 1, 0.85)
            local vl = text(fld, {Position = UDim2.fromOffset(5, 0), Size = UDim2.new(1, -30, 1, 0), TextSize = 12, W = 3, TextColor3 = WHITE})
            local dIc = mkIcon(fld, "chevron", 14, Color3.fromRGB(230, 230, 230), {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0)})
            local hit = overlay(fld)
            if not (UIS.TouchEnabled and not UIS.MouseEnabled) then
                hit.MouseEnter:Connect(function() play(fld, {BackgroundTransparency = 0.92}, 0.15) play(fst, {Transparency = 0.7}, 0.15) end)
                hit.MouseLeave:Connect(function() play(fld, {BackgroundTransparency = 0.949}, 0.15) play(fst, {Transparency = 0.85}, 0.15) end)
            end
            local function refresh()
                if multi then
                    local v = getVal()
                    vl.Text = (#v == 0) and "Select..." or ((#v == 1) and v[1] or (#v .. " Selected"))
                else
                    vl.Text = single or "Select..."
                end
                vl.TextColor3 = (vl.Text == "Select...") and T.dim or T.text -- placeholder abu, pilihan putih
            end
            local function commit()
                local v = getVal()
                F[flag] = v
                persist()
                safe(o.Callback, v)
            end
            hit.MouseButton1Click:Connect(function()
                ctx.drawer().open({
                    title = title, anchor = fld, options = opts, multi = multi, swatch = o.Swatch, isSel = isSel,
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
            local f = boxRow()
            local tl = rowText(f, title, desc, 80)
            local cap = new("TextButton", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, BackgroundTransparency = 0.92,
                BorderSizePixel = 0, FontFace = FONT[2], TextSize = 12, TextColor3 = Color3.fromRGB(225, 225, 225), Text = "", AutoButtonColor = false}, f)
            corner(cap, 8)
            new("UISizeConstraint", {MinSize = Vector2.new(65, 20)}, cap)
            new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, cap)
            local capSt = stroke(cap, T.outline, 1, 1)
            local listening, lastCancel = false, 0
            local function show()
                cap.Text = listening and "..." or (key and key.Name or "None")
                play(cap, {TextColor3 = listening and T.accentL or Color3.fromRGB(225, 225, 225)}, 0.2)
                play(capSt, {Color = T.accent, Transparency = listening and 0.4 or 1}, 0.2)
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
            local OPEN_H, open = 246, false
            local f = row(46)
            f.ClipsDescendants = true
            f.BackgroundColor3, f.BackgroundTransparency = WHITE, 0.935
            corner(f, 13)
            local tl = text(f, {Text = tostring(title), Position = UDim2.fromOffset(10, 15), Size = UDim2.new(1, -90, 0, 14), W = 3, TextSize = 14, TextColor3 = Color3.fromRGB(230, 230, 230)})
            local sw = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 15), Size = UDim2.fromOffset(28, 16), BackgroundColor3 = col, BorderSizePixel = 0}, f)
            corner(sw, 4)
            stroke(sw, WHITE, 1, 0.8)
            local head = new("TextButton", {Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2}, f)
            head.MouseEnter:Connect(function() play(f, {BackgroundTransparency = 0.9}, 0.15) end)
            head.MouseLeave:Connect(function() play(f, {BackgroundTransparency = 0.935}, 0.15) end)

            local pop = new("Frame", {Position = UDim2.fromOffset(10, 54), Size = UDim2.new(1, -20, 0, 182), BackgroundTransparency = 1}, f)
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
            local _, hexBox = inputBox(pop, {nap = true, placeholder = "#RRGGBB", wrap = {Position = UDim2.fromOffset(0, 154), Size = UDim2.new(1, 0, 0, 24)}})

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
                play(f, {Size = UDim2.new(1, 0, 0, open and OPEN_H or 46)}, 0.3)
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
            local HEAD = 30 -- Napoleon: SectionReal 30px
            local open, animating, tok = false, false, 0
            local nested = (cols == nil)
            local PADB, PADT = nested and 12 or 3, nested and 0 or 2
            local parent = K._cur or pickCol(o.Column) or container
            local box = new("Frame", {Name = "Card", Size = UDim2.new(1, 0, 0, HEAD), BackgroundColor3 = nested and T.field or T.el, BackgroundTransparency = glass and 0.45 or (nested and 0 or 1),
                BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nextOrder()}, parent)
            corner(box, nested and 8 or 10)
            if nested or glass then stroke(box, T.outline, 1, 0) end
            local hd2 = new("TextButton", {Name = "CardHeader", Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", BorderSizePixel = 0, ZIndex = 2}, box)
            local tx = 14
            if o.Icon then
                local cic = mkIcon(hd2, o.Icon, 13, T.accentL, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)})
                themeFns[#themeFns + 1] = function() cic.tint(T.accentL, 0) end
                tx = 32
            end
            local accT = text(hd2, {Text = tostring(o.Title or o.Name or "Card"), Position = UDim2.fromOffset(nested and tx or (o.Icon and 28 or 10), 0), Size = UDim2.new(1, -(tx + 30), 1, 0), W = 3, TextSize = nested and 12 or 13})
            if not nested then skin(accT, "TextColor3", "accent") end
            local chev = mkIcon(hd2, "chevron", 13, T.dim, {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Rotation = 0, ZIndex = 3})

            local hdl = new("Frame", {Name = "HeaderLine", Position = UDim2.fromOffset(10, HEAD - 1), Size = UDim2.new(1, -20, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2}, box)
            local wrap = new("Frame", {Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, box)
            local cont = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0}, wrap)
            new("UIPadding", {PaddingTop = UDim.new(0, PADT), PaddingBottom = UDim.new(0, PADB), PaddingLeft = UDim.new(0, nested and 12 or 0), PaddingRight = UDim.new(0, nested and 12 or 0)}, cont)
            local lay = new("UIListLayout", {Padding = UDim.new(0, nested and 8 or 3), SortOrder = Enum.SortOrder.LayoutOrder}, cont)

            local sub = buildComponents(scroll, cont, ctx, nil)
            sub._content = cont

            local function contentH()
                local ah = lay.AbsoluteContentSize.Y
                if ah <= 0 then return 0 end
                local fac = hd2.AbsoluteSize.Y / HEAD
                if fac < 0.01 then fac = math.max(rootScale.Scale, 0.01) end
                return math.floor(ah / fac + 0.5) + PADB + PADT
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

        -- LABEL DI ATAS KEPALA: "Member | Rank" (BillboardGui di CoreGui, jatuh ke gethui / PlayerGui kalau CoreGui ditolak).
        -- Hanya terlihat di layarmu sendiri. Rank naik otomatis, warna ikut tema, nyala / mati: Settings > Appearance > Overhead tag.
        -- Role diambil dari CreateWindow({Role = "..."}), default "Member". Script lain: Window._tag.show(true / false)
        local OHT = {role = tostring(C.Role or "Member")}
        OHT.staff = (OHT.role:lower() == "owner" or OHT.role:lower() == "admin") -- hanya owner / admin yang dapat mahkota + pill emas
        function OHT.init(rankFn)
            local TH, FS = 22, 11
            local function tw(str)
                local ok, v = pcall(function() return TextService:GetTextSize(tostring(str), FS, Enum.Font.GothamBold, Vector2.new(400, 30)).X end)
                return math.ceil(ok and v or (#tostring(str) * FS * 0.66))
            end
            local okc, cg = pcall(game.GetService, game, "CoreGui")
            local hosts = {okc and cg or false, host, pg}
            for _, h in ipairs(hosts) do -- sisa label dari run sebelumnya
                if h then pcall(function() local o = h:FindFirstChild("SPHINX_TAG") if o then o:Destroy() end end) end
            end
            local bb = new("BillboardGui", {Name = "SPHINX_TAG", AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, MaxDistance = 250,
                Size = UDim2.fromOffset(120, TH), StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0), Enabled = F.OverheadTag ~= false})
            local box = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.bg, BackgroundTransparency = 0.1, BorderSizePixel = 0}, bb)
            corner(box, "full")
            new("UIGradient", {Rotation = 90, Color = ColorSequence.new(T.el:Lerp(WHITE, 0.1), T.bg)}, box)
            skin(stroke(box, T.accent, 1.2, 0.3), "Color", "accent")
            local row = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, box)
            new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6)}, row)
            local paw = mkIcon(row, "paw", 10, T.accentL, {LayoutOrder = 1})
            themeFns[#themeFns + 1] = function() paw.tint(T.accentL, 0) end
            local function lab(order, col)
                return new("TextLabel", {LayoutOrder = order, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = FONT[4], TextSize = FS, Text = "",
                    TextColor3 = col, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Size = UDim2.fromOffset(10, 14)}, row)
            end
            local rl = lab(2, T.text)
            rl.Text = OHT.role
            local div = new("Frame", {LayoutOrder = 3, Size = UDim2.fromOffset(1, 10), BackgroundTransparency = 0.5, BorderSizePixel = 0}, row)
            skin(div, "BackgroundColor3", "accent")
            local kl = lab(4, T.accentL)
            skin(kl, "TextColor3", "accentL")
            function OHT.refresh()
                local rk = tostring(rankFn())
                kl.Text = rk
                local a, b = tw(OHT.role), tw(rk)
                rl.Size, kl.Size = UDim2.fromOffset(a, 14), UDim2.fromOffset(b, 14)
                bb.Size = UDim2.fromOffset(10 + 10 + 6 + a + 6 + 1 + 6 + b + 10, TH)
            end
            function OHT.show(v) bb.Enabled = v and true or false end
            for _, h in ipairs(hosts) do -- CoreGui dulu; kalau ditolak executor, pakai gethui / PlayerGui
                if h and pcall(function() bb.Parent = h end) and bb.Parent == h then break end
            end
            local function attach(ch)
                if not ch then return end
                local hd = ch:FindFirstChild("Head") or ch:WaitForChild("Head", 8)
                if hd and bb.Parent then bb.Adornee = hd end
            end
            local cn = LP.CharacterAdded:Connect(function(ch) task.spawn(attach, ch) end) -- respawn: pindah ke kepala yang baru
            task.spawn(attach, LP.Character)
            local function kill()
                pcall(function() cn:Disconnect() end)
                pcall(function() bb:Destroy() end)
            end
            SPHINX.OnUnload(kill)
            gui.Destroying:Connect(kill)
            OHT.refresh()
        end

        buildDashboard = function(p)
            local root, N, SAMPLE_S = p.dL, 40, 2 -- SAMPLE_S = detik per sampel statistik (makin besar = update makin jarang)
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
                if OHT.staff then mkIcon(pc, "crown", 14, T.warn, {Position = UDim2.fromOffset(bxr, 29)}) end
                local pw = mkIcon(pc, "paw", 13, T.accentL, {Position = UDim2.fromOffset(bxr + (OHT.staff and 19 or 0), 29)})
                themeFns[#themeFns + 1] = function() pw.tint(T.accentL, 0) end
            end
            lb(pc, "@" .. LP.Name, 78, 47, 150, 12, {W = 1, TextSize = 9, TextColor3 = T.faint})
            new("Frame", {Position = UDim2.fromOffset(14, 82), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = T.outline, BackgroundTransparency = 0.5, BorderSizePixel = 0}, pc)
            local bx = pill(pc, OHT.role:upper(), OHT.staff and T.warn or T.accent, 14, 92, not OHT.staff)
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
                if OHT.refresh then OHT.refresh() end -- label di atas kepala ikut rank terbaru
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
            for i, s in ipairs({math.floor(N * SAMPLE_S) .. "s", math.floor(N * SAMPLE_S * 0.75) .. "s", math.floor(N * SAMPLE_S * 0.5) .. "s", math.floor(N * SAMPLE_S * 0.25) .. "s", "Now"}) do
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
                if not isOpen then acc, frames = 0, 0 return end -- window tertutup: jangan sampling
                acc, frames = acc + dt, frames + 1
                if acc < SAMPLE_S then return end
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
            OHT.init(function() local _, lv = lvInfo() return LV[math.min(lv, #LV)] end)
            Window._tag = OHT
            task.spawn(function()
                local n = 0
                while gui.Parent do
                    task.wait(1)
                    n = n + 1
                    stats.secs = stats.secs + 1
                    if isOpen then
                        updTime()
                        infoV[3].Text = os.date("%H:%M:%S")
                    end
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
                            if p.frame.Visible and isOpen then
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
    -- Bingkai = 4 lapis PNG dari GitHub (OV.BB/BT bar, OV.PB/PT panel): body gelap + tint aksen (ikut tema). Isi (teks, sparkline, bar) digambar LIVE.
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
            if sizeUI.w then sizeUI.w:Set(DEFAULT.X) end
            if sizeUI.h then sizeUI.h:Set(DEFAULT.Y) end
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

        local ap = S:SubTab({Title = "Appearance", Icon = "palette"})
        local a1 = ap:Accordion({Title = "Display", Icon = "palette", Column = 1})
        a1:Toggle({Title = "Top pill", Desc = "Show the name + FPS pill at the top", Flag = "UIPill", Default = true,
            Callback = function(v) launcher.Visible = v and true or false end})
        a1:Toggle({Title = "Overhead tag", Desc = "Show Member | rank above your character's head", Flag = "OverheadTag", Default = true,
            Callback = function(v) if Window._tag and Window._tag.show then Window._tag.show(v) end end})

        local a2 = ap:Accordion({Title = "Window", Icon = "sliders", Column = 2})
        scaleS = a2:Slider({Title = "UI scale", Flag = "UIScale", Min = 60, Max = 150, Step = 5, Suffix = "%", Default = math.floor(userScale * 100 + 0.5),
            OnRelease = function(v) userScale = v / 100 applyScale() end})
        a2:Button({Title = "Reset window", Desc = "Back to the default size and scale", Callback = function()
            resetWindow()
            notify("Window reset", "Size and scale restored", T.accent, 2)
        end})


        local a4 = ap:Accordion({Title = "Motion", Icon = "activity", Column = 2})
        a4:Toggle({Title = "Reduce animation", Desc = "Instant changes, lightest on weak devices", Flag = "UINoAnim", Default = NOANIM,
            Callback = function(v) NOANIM = v and true or false end})

        ---------------- PERFORMANCE ----------------
        local pf = S:SubTab({Title = "Performance", Icon = "zap"})
        local p1 = pf:Accordion({Title = "FPS Overlay", Icon = "gauge", Column = 1})
        p1:Toggle({Title = "FPS Overlay", Desc = "Show the stats pill while gaming", Flag = "FpsOverlay", Default = false,
            Callback = function(v) Overlay.Show(v) end})
        p1:Toggle({Title = "Expanded details", Desc = "1% low, packet loss and GPU usage", Flag = "OvExpanded", Default = true,
            Callback = function(v) Overlay.Expand(v, booting) end})

        local p2 = pf:Accordion({Title = "Optimization", Icon = "zap", Column = 2})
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
        gui.Destroying:Connect(function() for _, c in ipairs(focusConns) do pcall(function() c:Disconnect() end) end focusConns = {} end)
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
        gui.Destroying:Connect(function()
            if volOrig then pcall(function() UserSettings():GetService("UserGameSettings").MasterVolume = volOrig end) end
        end)

        ---------------- NOTIFICATIONS ----------------
        local nf = S:SubTab({Title = "Notifications", Icon = "bell"})
        local n1 = nf:Accordion({Title = "Toasts", Icon = "bell", Column = 1})
        n1:Toggle({Title = "Show toasts", Desc = "Pop-ups at the corner of the screen", Flag = "NotifToasts", Default = true})
        n1:Dropdown({Title = "Toast position", Desc = "Where the pop-ups appear", Flag = "NotifPos",
            Options = {"Bottom right", "Bottom left", "Top right", "Top left"}, Default = "Top right",
            Callback = function(v) Toast.setPos(v) end})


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


        local b3 = ab:Accordion({Title = "Actions", Icon = "send", Column = 2})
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

-- DATA GAMBAR SPHINX: alamat PNG di GitHub (file ada di folder UI_images, alamat dasar di IMGSRC paling atas).
-- BANNER_B64 = lapisan tint banner 548x173 (logo kucing + orbit) -> diwarnai aksen tema | BANNER_B64S = lapisan statis (wordmark SPHINX + tagline BornToLead, putih)
-- PILL.B / PILL.T / PILL.S = pill 640x216: body gelap + telinga kucing (ikut tema) / tint aksen (logo kucing, orbit, garis gelombang) / tulisan SPHINX putih
BANNER_B64 = IMGSRC.Base .. "banner_tint.png"
BANNER_B64S = IMGSRC.Base .. "banner_shine.png"
-- OV.BB / OV.BT = bar overlay 1228x247 (body putih+alpha / tint halo+bingkai) | OV.PB / OV.PT = panel overlay 889x305. Bingkai polos tanpa logo, jangan diedit.
OV.BB = IMGSRC.Base .. "overlay_bar_body.png"
OV.BT = IMGSRC.Base .. "overlay_bar_tint.png"
OV.PB = IMGSRC.Base .. "overlay_panel_body.png"
OV.PT = IMGSRC.Base .. "overlay_panel_tint.png"

-- KEY SYSTEM: gambar untuk SPHINX:KeySystem. Logo = logo N + tulisan SPHINX (PNG alpha), Art = gambar anime (JPEG, tepi memudar ke warna panel 14,14,17). Ditulis ke folder SPHINX_HUB lewat writefile/getcustomasset.
SPHINX.KeyAssets = {
    Logo = IMGSRC.Base .. "key_logo.png",
    Art = IMGSRC.Base .. "key_art.jpg",
}

-- ART: ilustrasi latar UI (maskot SPHINX, latar putih SUDAH DIHAPUS; PNG abu-abu + alpha 464x640) -> dipasang di pojok kanan bawah window, transparan 35%.
-- Ganti gambar: isi SPHINX.ArtB64 dengan alamat PNG baru (dan SPHINX.ArtRatio = lebar / tinggi).
SPHINX.ArtB64 = IMGSRC.Base .. "mascot.png"
SPHINX.ArtRatio = 464 / 640

return SPHINX
