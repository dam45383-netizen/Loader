local HttpService = game:GetService("HttpService")
local BASE = "https://raw.githubusercontent.com/dam45383-netizen/Loader/refs/heads/main/"
local BASE_NEXCAT = "https://raw.githubusercontent.com/dam45383-netizen/NexCat/refs/heads/main/"
local WEBHOOK = "https://discord.com/api/webhooks/1573351410307833916/X3xRfuBdib3tZeWh8mjFr-Vpxg_Ra7N7y3mch496R7aM6hLgJ8QkvapMEhNl3pJ8R42y"
local FOLDER = "SORU_HUB"
local loadstringFn = loadstring or load
local getgenvFn = getgenv or function() return _G end
local GENV = getgenvFn()
local function repo(file) return BASE .. HttpService:UrlEncode(file) end
local function repoNex(file) return BASE_NEXCAT .. HttpService:UrlEncode(file) end
local VBL = repo("VBL.lua")
local GAMES = {
[114326934417838] = repo("BAS.lua"),
[134649509355224] = repo("Snipe For Animal.lua"),
[9872472334] = repo("Evade.lua"),
[72981495076369] = repo("sae.lua"),
[6331902150] = repo("Forsaken.lua"),
[7464167604] = repo("Forsaken.lua"),
[131378148336503] = repo("DDS.lua"),
[129081220403721] = repo("Throw A Seed"),
[93978595733734] = repo("Violence Discrict"),
[127888232241302] = repo("APL.lua"),
[97927337336367] = repo("Scrooms"),
[17516596118] = repo("HyperShoot"),
[129827112113663] = repo("Prospecting.lua"),
[101051454784523] = repo("Malam Bersama Opah"),
[120219252362013] = repo("Throw Food For Animal"),
[73956553001240] = VBL,
[134314141048307] = VBL,
[96802054849934] = VBL,
[126509999114328] = repo("nitf.lua"),
[16732694052] = repo("Fisch"),
[131716211654599] = repo("Fisch"),
[86473586185495] = repo("CT.lua"),
[128516664027669] = repo("TEIS.lua"),
[2753915549] = repo("SphinxBF.lua"),
[4442272183] = repo("SphinxBF.lua"),
[7449423635] = repo("SphinxBF.lua"),
[96713292621821] = repo("SADP.lua"),
[133151378618377] = repo("Steal An Anime Pack.lua"),
}
local NEXCAT_GAMES = {
[120413462077800] = repoNex("Spider Arm.lua"),
[110651873558077] = repoNex("Unlock For Pet.lua"),
[128749725449995] = repoNex("Shoot Arrow.lua"),
}
local function gameUrl() return GAMES[game.PlaceId] or GAMES[game.GameId] or NEXCAT_GAMES[game.PlaceId] or NEXCAT_GAMES[game.GameId] end
pcall(function() if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end end)
local function fetchSource(url)
local cacheFile = FOLDER .. "/cache_" .. url:gsub("[^%w]", "_"):sub(-80) .. ".lua"
local ok, body = pcall(function() if game.HttpGet then return game:HttpGet(url) elseif game.HttpGetAsync then return game:HttpGetAsync(url) else return nil end end)
if ok and type(body) == "string" and body ~= "" and not body:match("^%s*404: Not Found") then if writefile then pcall(writefile, cacheFile, body) end return body end
if isfile and readfile and isfile(cacheFile) then return readfile(cacheFile) end
return nil, tostring(body)
end
local function loadRaw(url)
local src, err = fetchSource(url)
if not src then warn("[SORU] gagal ambil " .. url .. " : " .. tostring(err)) return end
local fn, cerr = loadstringFn(src)
if not fn then warn("[SORU] syntax error " .. url .. " : " .. tostring(cerr)) return end
local ok, rerr = pcall(fn)
if not ok then warn("[SORU] error " .. url .. " : " .. tostring(rerr)) end
end
local function sendLog()
local req = (syn and syn.request) or (http and http.request) or http_request or request
if not req then return end
local Players = game:GetService("Players")
repeat task.wait() until Players.LocalPlayer
local lp = Players.LocalPlayer
local gameName = "Unknown"
pcall(function() gameName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name end)
local executor = "Unknown"
pcall(function() if identifyexecutor then executor = tostring(identifyexecutor()) end end)
req({ Url = WEBHOOK, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = HttpService:JSONEncode({ username = "SORU HUB Logs", embeds = {{ title = "Script executed", color = 0xE5202E, fields = { {name = "User", value = lp.Name .. " (" .. lp.DisplayName .. ")", inline = true}, {name = "User ID", value = "[" .. lp.UserId .. "](https://www.roblox.com/users/" .. lp.UserId .. "/profile)", inline = true}, {name = "Executor", value = executor, inline = true}, {name = "Game", value = gameName .. " (" .. game.PlaceId .. ")"}, {name = "Supported", value = gameUrl() and "Yes" or "No", inline = true}, {name = "Server", value = "`" .. (game.JobId ~= "" and game.JobId or "n/a") .. "`", inline = true}, }, timestamp = DateTime.now():ToIsoDate(), }}, }), })
end
task.spawn(function() pcall(sendLog) end)
local function loadHub()
local url = gameUrl()
if url then loadRaw(url) end
end
loadHub()
