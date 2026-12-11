-- ICON PACK (1030 icon). Tanpa upload ke Roblox, tanpa asset id (khusus executor).
-- 1) Upload semua file .png + Icons.lua ini ke repo GitHub PUBLIC
-- 2) Ganti BASE di bawah jadi link raw repo kamu (akhiri dengan /)
local BASE = "https://raw.githubusercontent.com/dam45383-netizen/Loader/main/"
local FOLDER = "MyIcons"
local VERSION = "1" -- naikkan angka ini kalau PNG di GitHub kamu ganti

-- urutan nama = posisi di gambar, jadi jangan diacak (ganti nama boleh)
local PACKS = {
fantasy = [[
pistol revolver smg carbine assault-rifle marksman sniper heavy-sniper shotgun combat-shotgun lmg minigun grenade-launcher rocket-launcher rpg railgun plasma-rifle laser-gun flamethrower turret laser-turret mech
ammo heavy-bullet shotgun-shell grenade-shell ammo-clip ammo-box grenade frag flashbang smoke molotov c4 claymore-mine landmine rocket missile scope suppressor laser-sight bipod mag-upgrade drone
sword shortsword longsword greatsword claymore katana rapier scimitar cutlass gladius dagger stiletto dual-daggers hunting-knife karambit kunai shuriken throwing-star throwing-knife axe hatchet battle-axe
double-axe halberd poleaxe spear javelin trident pike lance glaive scythe sickle mace morningstar flail warhammer heavy-hammer sledgehammer maul club spiked-club brass-knuckles combat-claws
bow shortbow recurve-bow longbow crossbow heavy-crossbow arrow fire-arrow ice-arrow poison-arrow quiver slingshot boomerang blowgun catapult trebuchet ballista cannon harpoon shield buckler round-shield
heater-shield kite-shield tower-shield spiked-shield helmet open-helm knight-helm barbuta visor crown circlet chestplate chainmail leather-armor pauldrons bracers gauntlets armored-gloves belt greaves boots cape
cloak ring signet-ring amulet necklace talisman pendant brooch earrings pouch coin-bag wallet backpack satchel duffel-bag key brass-key skeleton-key keycard lock padlock handcuffs
chest treasure-chest locked-chest crate barrel urn pot vase safe vault shackles rope grappling-hook climbing-gear compass spyglass hourglass clock pocket-watch map scroll-map torch
lantern campfire tent bedroll bonfire wand apprentice-wand wizard-wand staff magical-staff crystal-staff orb crystal-ball crystal-cluster gem ruby emerald sapphire diamond gold-nugget rune-stone ancient-rune
magic-seal spellbook grimoire tome parchment-scroll sealed-scroll potion health-potion mana-potion stamina-potion antidote poison-flask elixir vial cauldron mortar-pestle alembic pentagram summon-circle portal rift totem
dragon wyvern demon horned-skull skull skeleton zombie ghost vampire-fangs werewolf gargoyle goblin orc ogre slime spider scorpion snake bat wolf bear phoenix
angel-wings halo crown-of-thorns curse blessing fire-burn ice-freeze lightning-shock wind-gale earth-stone water-splash acid-burn poison-status bleeding stun-daze sleep blindness silence fear rage regeneration stealth
car buggy truck apc tank motorcycle boat submarine helicopter fighter-jet spaceship ufo satellite rover parachute jetpack battery energy-cell microchip circuit-board gears cogs
screwdriver wrench pliers hammer-tool anvil forge furnace pickaxe shovel axe-tool saw fishing-rod hook-tackle sickle-tool hoe watering-can bucket wheat meat fish apple bread
heart broken-heart shield-stat sword-stat boot-speed stamina-bolt mana-drop star double-star trophy medal ribbon crown-stat coin gold-bars diamond-currency ticket card dice d20-dice level-up game-over
]],
scifi = [[
laser-pistol plasma-pistol blaster laser-rifle plasma-rifle railgun pulse-rifle heavy-laser laser-cannon disintegrator emp-gun sonic-blaster ion-rifle gauss-rifle beam-rifle nanite-gun plasma-cannon grenade-launcher micro-rocket laser-turret
laser-sword plasma-blade energy-dagger nano-scythe power-glove emp-grenade plasma-grenade gravity-grenade flash-grenade laser-mine proximity-mine detonator rocket missile smart-ammo energy-cell power-core plasma-canister battery fuel-rod
cyber-arm cyber-hand cyber-leg cyber-foot neural-implant brain-chip cyber-eye bionic-ear spine-implant heart-pump nanobots cyber-skull android-head cyborg exo-suit power-armor visor cyber-goggles headset neural-jack
dna-helix biohazard radiation-sign geiger-counter cryo-pod stasis-chamber medical-scanner injector stim-pack medkit bio-sensor serum-vial cloning-pod regenerator neural-net nanite-swarm synth-flesh cyber-heart respirator oxygen-tank
spaceship starfighter shuttle cargo-ship carrier scout-ship ufo alien-craft mothership space-station orbital-ring satellite rover moon-buggy hover-bike hoverboard jetpack drop-pod escape-pod lunar-lander
planet ringed-planet moon sun galaxy black-hole nebula asteroid comet meteor constellation star-cluster wormhole teleporter jump-gate stargate hyperdrive thruster solar-panel cockpit
drone scout-drone combat-drone repair-drone spider-bot quadcopter mech heavy-mech walker loader-bot assembly-bot turret mini-turret ai-core processor microchip circuit-board cpu gpu ram-module
server-rack mainframe hard-drive usb-drive data-disc keycard data-pad hacking-device terminal console holocron hologram vr-headset ar-glasses projector radar-dish satellite-dish antenna signal-tower comms-array
force-field energy-shield plasma-shield deflector dome-shield cloaking stealth-field glitch bug virus worm-virus firewall padlock-digital unlocked-digital encryption decryption signal-wave wifi bluetooth cloud-data
cyber-key biometric fingerprint retina-scan hand-scan face-id code-matrix binary-code cyber-grid hud-display crosshair targeting lock-on minimap scan-radius laser-tripwire motion-sensor tracker beacon flare
dark-matter antimatter unobtainium plasma-core uranium crystal-fuel alloy-ingot nano-carbon scrap-metal gears wrench welder fusion-reactor generator transformer power-grid valve pipe ventilator airlock
alien-skull alien-egg tentacle mutant scavenger bounty-hunter faction-star crest hazard-tape warning-triangle error loading sync download upload credit-chip data-coin rank-insignia trophy level-up
]],
vehicle = [[
sedan sports-car suv pickup-truck van delivery-truck bus taxi police-car ambulance fire-truck motorcycle dirt-bike scooter bicycle skateboard tractor bulldozer excavator forklift
semi-truck tow-truck garbage-truck snowplow golf-cart go-kart quad-bike snowmobile train train-engine tram subway monorail fuel-tanker flatbed limousine classic-car tire steering-wheel speedometer
armored-car humvee apc tank heavy-tank artillery missile-truck radar-truck military-jeep supply-truck combat-buggy mobile-sam turret fortified-bunker barricade sandbags barbed-wire roadblock watchtower military-tent
helicopter attack-heli transport-heli scout-copter biplane propeller-plane fighter-jet bomber stealth-jet cargo-plane uav-drone glider hot-air-balloon blimp parachute ejection-seat windsock runway radar-screen flight-helmet
rowboat kayak canoe raft inflatable-boat sailboat yacht speedboat jet-ski ferry cargo-ship tanker-ship warship destroyer battleship aircraft-carrier submarine mini-sub hovercraft airboat
anchor life-buoy paddle oar propeller steering-helm lighthouse dock buoy sonar depth-charge torpedo periscope fishing-trawler net harpoon diving-helmet snorkel swim-fins life-vest
dog-tags walkie-talkie radio-pack binoculars night-vision gas-mask flak-jacket kevlar-helmet tactical-vest combat-boots camo-net ghillie-suit ammunition-box flare-gun smoke-grenade frag-grenade flashbang landmine claymore detonator
canteen mess-kit ration-pack can-opener multitool tactical-knife bayonet trench-shovel wire-cutters handcuffs whistle compass map gps beacon strobe-light headlamp searchlight radar-dish field-desk
campfire bonfire firewood matchstick lighter flint-steel tent cabin tarp-shelter lean-to sleeping-bag camp-mat lantern flashlight torch rope grappling-hook carabiner climbing-axe backpack
axe hatchet chainsaw handsaw hammer screwdriver wrench pliers crowbar shovel pickaxe hoe rake bucket nails screw gear duct-tape workbench anvil
water-bottle canteen-water water-drop water-filter apple berries mushroom corn wheat bread canned-food raw-meat cooked-meat fish egg milk honey wood-log stone iron-ore
coal sulfur gold-ore sun moon cloud rain storm snow wind tornado fire thermometer radiation biohazard skull-danger bandage first-aid-kit syringe pills
]],
game = [[
coin coin-stack coin-pile coin-bag money-pouch dollar-bill cash-stack gold-bar gold-stack diamond gem-ruby gem-emerald gem-sapphire crystal-shard gem-cluster token gold-token ticket raffle-ticket voucher
credit-card wallet piggy-bank safe-box bank-vault atm-machine scale-balance tax-percent inflation-up price-tag discount-tag sale-badge free-tag gift-box ribbon-box mystery-box gacha-capsule loot-crate chest-closed chest-open
shopping-cart shopping-basket store-front merchant-stall shop-vendor auction-hammer trade-arrows handshake-deal contract-paper bag-capacity weight-limit backpack inventory-grid item-slot equip-item unequip-item lock-item unlock-item upgrade-arrow fuse-combine
dismantle repair-wrench craft-anvil blueprint recipe-scroll forge-fire rarity-star vip-crown battle-pass membership subscription coupon loyalty-card pawn-shop scale-weight cargo-crate supply-drop delivery-box cart-empty purchase-bag
trophy gold-medal silver-medal bronze-medal award-ribbon laurel-wreath shield-rank chevron-rank star-badge prestige-emblem leaderboard podium crown-rank angel-halo champion-belt quest-exclamation quest-question quest-check scroll-mission bounty-poster
compass-waypoint flag-checkpoint finish-line target-objective hourglass-timer stopwatch timer-clock calendar-daily streak-flame level-up exp-bar rank-up star-rating milestone-flag key-quest map-marker boss-target guild-quest achievement-unlock game-over
heart-hp broken-heart shield-armor sword-attack boots-speed feather-agility muscle-strength brain-intellect eye-vision stealth-eye-off lucky-clover xp-boost gold-boost damage-buff armor-buff speed-buff regen-aura heal-plus shield-effect magnet-pull
fire-burn ice-freeze lightning-shock poison-skull bleed-drop stun-stars sleep-zzz silence-mute blind-cross confusion-spiral rage-anger curse-hex slow-foot weakness-broken fear-ghost acid-corrosion gravity-down vampirism-fang shield-broken doom-timer
gamepad touch-tap swipe-gesture joystick d-pad keyboard mouse-click crosshair settings-gear sliders-config audio-on audio-off music-note mute-music mic-on mic-off headset-audio speaker-volume vibration screen-rotate
save-game cloud-save load-game pause-game play-game rewind-game fast-forward restart-reload quit-exit power-off wifi-ping battery-full battery-low charging-power storage-disk search-glass filter-funnel sort-arrows info-circle help-question
chat-bubble chat-typing chat-multiple emoji-happy guild-banner clan-shield party-group friend-add friend-remove user-profile block-user report-flag crown-leader party-invite megaphone-news bell-notification mail-inbox mail-open heart-like share-network
]],
}

local M = {List = {}}
local index = {}
for _, pack in ipairs({"fantasy", "scifi", "vehicle", "game"}) do
    local i = 0
    for name in PACKS[pack]:gmatch("%S+") do
        local entry = {pack = pack, i = i}
        index[pack .. "/" .. name] = entry
        index[name] = index[name] or entry
        table.insert(M.List, pack .. "/" .. name)
        i = i + 1
    end
end

local cache = {}
local function sheet(file)
    if cache[file] then return cache[file] end
    local getasset = getcustomasset or getsynasset
    assert(getasset and writefile and isfile, "[Icons] executor tidak support getcustomasset/writefile")
    if not isfolder(FOLDER) then makefolder(FOLDER) end
    local path = FOLDER .. "/v" .. VERSION .. "_" .. file
    if not isfile(path) then
        local data = game:HttpGet(BASE .. file)
        assert(data:sub(2, 4) == "PNG", "[Icons] gagal unduh " .. file .. " (cek BASE)")
        writefile(path, data)
    end
    cache[file] = getasset(path)
    return cache[file]
end

-- pasang icon ke ImageLabel / ImageButton. name: "sword" atau "vehicle/tank"
function M.apply(image, name)
    local e = index[name]
    if not e then warn("[Icons] tidak ada: " .. tostring(name)) return false end
    local ok, asset = pcall(sheet, e.pack .. (math.floor(e.i / 100) + 1) .. ".png")
    if not ok then warn(asset) return false end
    image.Image = asset
    image.ImageRectOffset = Vector2.new((e.i % 10) * 96, math.floor((e.i % 100) / 10) * 96)
    image.ImageRectSize = Vector2.new(96, 96)
    return true
end

function M.new(name, parent, size, color)
    local image = Instance.new("ImageLabel")
    image.BackgroundTransparency = 1
    image.Size = UDim2.fromOffset(size or 32, size or 32)
    if color then image.ImageColor3 = color end
    M.apply(image, name)
    image.Parent = parent
    return image
end

return M
