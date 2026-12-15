-- Icons.lua v3 (SPHINX ICON LIB) — 2764 icon, 11 genre. Semua icon dibikin via KODE.
-- Nama template lama 100% dipertahankan; genre baru: rpg / simulation / sandbox / tycoon.
-- Gambar: lucide 1.92 (stroke-2, gaya Codium) + painter vector custom + sigil unik per nama.
-- Sheet: grid 10x10 cell 96px, 100 icon/sheet — persis format template lu.
-- CARA PAKAI (sekali saja, bukan 1-per-1):
--   1) Upload folder MyIcons/ (PNG sheets) + Icons.lua ini ke repo GitHub PUBLIC lu.
--   2) Set BASE di bawah ke raw URL repo lu (harus diakhiri "/").
--   3) Executor otomatis unduh sekali -> writefile -> getcustomasset -> cache selamanya.
local BASE = "https://raw.githubusercontent.com/dam45383-netizen/Loader/main/"
local FOLDER = "MyIcons"
local VERSION = "3" -- naikkan kalau PNG di repo diganti

-- urutan nama = posisi grid, JANGAN diacak (rename boleh)
local PACKS = {
    fantasy = [[
pistol revolver smg carbine assault-rifle marksman sniper heavy-sniper shotgun combat-shotgun
lmg minigun grenade-launcher rocket-launcher rpg railgun plasma-rifle laser-gun flamethrower turret
laser-turret mech ammo heavy-bullet shotgun-shell grenade-shell ammo-clip ammo-box grenade frag
flashbang smoke molotov c4 claymore-mine landmine rocket missile scope suppressor
laser-sight bipod mag-upgrade drone sword shortsword longsword greatsword claymore katana
rapier scimitar cutlass gladius dagger stiletto dual-daggers hunting-knife karambit kunai
shuriken throwing-star throwing-knife axe hatchet battle-axe double-axe halberd poleaxe spear
javelin trident pike lance glaive scythe sickle mace morningstar flail
warhammer heavy-hammer sledgehammer maul club spiked-club brass-knuckles combat-claws bow shortbow
recurve-bow longbow crossbow heavy-crossbow arrow fire-arrow ice-arrow poison-arrow quiver slingshot
boomerang blowgun catapult trebuchet ballista cannon harpoon shield buckler round-shield
heater-shield kite-shield tower-shield spiked-shield helmet open-helm knight-helm barbuta visor crown
circlet chestplate chainmail leather-armor pauldrons bracers gauntlets armored-gloves belt greaves
boots cape cloak ring signet-ring amulet necklace talisman pendant brooch
earrings pouch coin-bag wallet backpack satchel duffel-bag key brass-key skeleton-key
keycard lock padlock handcuffs chest treasure-chest locked-chest crate barrel urn
pot vase safe vault shackles rope grappling-hook climbing-gear compass spyglass
hourglass clock pocket-watch map scroll-map torch lantern campfire tent bedroll
bonfire wand apprentice-wand wizard-wand staff magical-staff crystal-staff orb crystal-ball crystal-cluster
gem ruby emerald sapphire diamond gold-nugget rune-stone ancient-rune magic-seal spellbook
grimoire tome parchment-scroll sealed-scroll potion health-potion mana-potion stamina-potion antidote poison-flask
elixir vial cauldron mortar-pestle alembic pentagram summon-circle portal rift totem
dragon wyvern demon horned-skull skull skeleton zombie ghost vampire-fangs werewolf
gargoyle goblin orc ogre slime spider scorpion snake bat wolf
bear phoenix angel-wings halo crown-of-thorns curse blessing fire-burn ice-freeze lightning-shock
wind-gale earth-stone water-splash acid-burn poison-status bleeding stun-daze sleep blindness silence
fear rage regeneration stealth car buggy truck apc tank motorcycle
boat submarine helicopter fighter-jet spaceship ufo satellite rover parachute jetpack
battery energy-cell microchip circuit-board gears cogs screwdriver wrench pliers hammer-tool
anvil forge furnace pickaxe shovel axe-tool saw fishing-rod hook-tackle sickle-tool
hoe watering-can bucket wheat meat fish apple bread heart broken-heart
shield-stat sword-stat boot-speed stamina-bolt mana-drop star double-star trophy medal ribbon
crown-stat coin gold-bars diamond-currency ticket card dice d20-dice level-up game-over
    ]],
    scifi = [[
laser-pistol plasma-pistol blaster laser-rifle plasma-rifle railgun pulse-rifle heavy-laser laser-cannon disintegrator
emp-gun sonic-blaster ion-rifle gauss-rifle beam-rifle nanite-gun plasma-cannon grenade-launcher micro-rocket laser-turret
laser-sword plasma-blade energy-dagger nano-scythe power-glove emp-grenade plasma-grenade gravity-grenade flash-grenade laser-mine
proximity-mine detonator rocket missile smart-ammo energy-cell power-core plasma-canister battery fuel-rod
cyber-arm cyber-hand cyber-leg cyber-foot neural-implant brain-chip cyber-eye bionic-ear spine-implant heart-pump
nanobots cyber-skull android-head cyborg exo-suit power-armor visor cyber-goggles headset neural-jack
dna-helix biohazard radiation-sign geiger-counter cryo-pod stasis-chamber medical-scanner injector stim-pack medkit
bio-sensor serum-vial cloning-pod regenerator neural-net nanite-swarm synth-flesh cyber-heart respirator oxygen-tank
spaceship starfighter shuttle cargo-ship carrier scout-ship ufo alien-craft mothership space-station
orbital-ring satellite rover moon-buggy hover-bike hoverboard jetpack drop-pod escape-pod lunar-lander
planet ringed-planet moon sun galaxy black-hole nebula asteroid comet meteor
constellation star-cluster wormhole teleporter jump-gate stargate hyperdrive thruster solar-panel cockpit
drone scout-drone combat-drone repair-drone spider-bot quadcopter mech heavy-mech walker loader-bot
assembly-bot turret mini-turret ai-core processor microchip circuit-board cpu gpu ram-module
server-rack mainframe hard-drive usb-drive data-disc keycard data-pad hacking-device terminal console
holocron hologram vr-headset ar-glasses projector radar-dish satellite-dish antenna signal-tower comms-array
force-field energy-shield plasma-shield deflector dome-shield cloaking stealth-field glitch bug virus
worm-virus firewall padlock-digital unlocked-digital encryption decryption signal-wave wifi bluetooth cloud-data
cyber-key biometric fingerprint retina-scan hand-scan face-id code-matrix binary-code cyber-grid hud-display
crosshair targeting lock-on minimap scan-radius laser-tripwire motion-sensor tracker beacon flare
dark-matter antimatter unobtainium plasma-core uranium crystal-fuel alloy-ingot nano-carbon scrap-metal gears
wrench welder fusion-reactor generator transformer power-grid valve pipe ventilator airlock
alien-skull alien-egg tentacle mutant scavenger bounty-hunter faction-star crest hazard-tape warning-triangle
error loading sync download upload credit-chip data-coin rank-insignia trophy level-up
    ]],
    vehicle = [[
sedan sports-car suv pickup-truck van delivery-truck bus taxi police-car ambulance
fire-truck motorcycle dirt-bike scooter bicycle skateboard tractor bulldozer excavator forklift
semi-truck tow-truck garbage-truck snowplow golf-cart go-kart quad-bike snowmobile train train-engine
tram subway monorail fuel-tanker flatbed limousine classic-car tire steering-wheel speedometer
armored-car humvee apc tank heavy-tank artillery missile-truck radar-truck military-jeep supply-truck
combat-buggy mobile-sam turret fortified-bunker barricade sandbags barbed-wire roadblock watchtower military-tent
helicopter attack-heli transport-heli scout-copter biplane propeller-plane fighter-jet bomber stealth-jet cargo-plane
uav-drone glider hot-air-balloon blimp parachute ejection-seat windsock runway radar-screen flight-helmet
rowboat kayak canoe raft inflatable-boat sailboat yacht speedboat jet-ski ferry
cargo-ship tanker-ship warship destroyer battleship aircraft-carrier submarine mini-sub hovercraft airboat
anchor life-buoy paddle oar propeller steering-helm lighthouse dock buoy sonar
depth-charge torpedo periscope fishing-trawler net harpoon diving-helmet snorkel swim-fins life-vest
dog-tags walkie-talkie radio-pack binoculars night-vision gas-mask flak-jacket kevlar-helmet tactical-vest combat-boots
camo-net ghillie-suit ammunition-box flare-gun smoke-grenade frag-grenade flashbang landmine claymore detonator
canteen mess-kit ration-pack can-opener multitool tactical-knife bayonet trench-shovel wire-cutters handcuffs
whistle compass map gps beacon strobe-light headlamp searchlight radar-dish field-desk
campfire bonfire firewood matchstick lighter flint-steel tent cabin tarp-shelter lean-to
sleeping-bag camp-mat lantern flashlight torch rope grappling-hook carabiner climbing-axe backpack
axe hatchet chainsaw handsaw hammer screwdriver wrench pliers crowbar shovel
pickaxe hoe rake bucket nails screw gear duct-tape workbench anvil
water-bottle canteen-water water-drop water-filter apple berries mushroom corn wheat bread
canned-food raw-meat cooked-meat fish egg milk honey wood-log stone iron-ore
coal sulfur gold-ore sun moon cloud rain storm snow wind
tornado fire thermometer radiation biohazard skull-danger bandage first-aid-kit syringe pills
    ]],
    game = [[
coin coin-stack coin-pile coin-bag money-pouch dollar-bill cash-stack gold-bar gold-stack diamond
gem-ruby gem-emerald gem-sapphire crystal-shard gem-cluster token gold-token ticket raffle-ticket voucher
credit-card wallet piggy-bank safe-box bank-vault atm-machine scale-balance tax-percent inflation-up price-tag
discount-tag sale-badge free-tag gift-box ribbon-box mystery-box gacha-capsule loot-crate chest-closed chest-open
shopping-cart shopping-basket store-front merchant-stall shop-vendor auction-hammer trade-arrows handshake-deal contract-paper bag-capacity
weight-limit backpack inventory-grid item-slot equip-item unequip-item lock-item unlock-item upgrade-arrow fuse-combine
dismantle repair-wrench craft-anvil blueprint recipe-scroll forge-fire rarity-star vip-crown battle-pass membership
subscription coupon loyalty-card pawn-shop scale-weight cargo-crate supply-drop delivery-box cart-empty purchase-bag
trophy gold-medal silver-medal bronze-medal award-ribbon laurel-wreath shield-rank chevron-rank star-badge prestige-emblem
leaderboard podium crown-rank angel-halo champion-belt quest-exclamation quest-question quest-check scroll-mission bounty-poster
compass-waypoint flag-checkpoint finish-line target-objective hourglass-timer stopwatch timer-clock calendar-daily streak-flame level-up
exp-bar rank-up star-rating milestone-flag key-quest map-marker boss-target guild-quest achievement-unlock game-over
heart-hp broken-heart shield-armor sword-attack boots-speed feather-agility muscle-strength brain-intellect eye-vision stealth-eye-off
lucky-clover xp-boost gold-boost damage-buff armor-buff speed-buff regen-aura heal-plus shield-effect magnet-pull
fire-burn ice-freeze lightning-shock poison-skull bleed-drop stun-stars sleep-zzz silence-mute blind-cross confusion-spiral
rage-anger curse-hex slow-foot weakness-broken fear-ghost acid-corrosion gravity-down vampirism-fang shield-broken doom-timer
gamepad touch-tap swipe-gesture joystick d-pad keyboard mouse-click crosshair settings-gear sliders-config
audio-on audio-off music-note mute-music mic-on mic-off headset-audio speaker-volume vibration screen-rotate
save-game cloud-save load-game pause-game play-game rewind-game fast-forward restart-reload quit-exit power-off
wifi-ping battery-full battery-low charging-power storage-disk search-glass filter-funnel sort-arrows info-circle help-question
chat-bubble chat-typing chat-multiple emoji-happy guild-banner clan-shield party-group friend-add friend-remove user-profile
block-user report-flag crown-leader party-invite megaphone-news bell-notification mail-inbox mail-open heart-like share-network
    ]],
    horror = [[
haunted-house graveyard-gate tombstone stone-arch coffin crypt candle candelabra skull-face ghost-cute
ghost-sheet vampire wolf-head witch-hat witch-broom witch-cauldron spell-tome pentacle fortune-ball tarot-cards
voodoo-doll cursed-mirror sand-timer black-cat raven bat-wings hanging-spider spider-web crescent-moon mist
old-lantern jack-o-lantern potion-bottle eye-amulet church-bell bone haunted-portrait spooky-mask antique-key locked-diary
evil-eye-door dead-tree grave-cross ghost-ship pentagram-seal music-box stopwatch zombie-hand a-arrow-down a-arrow-up
a-large-small activity ad air-vent airplay alarm-clock alarm-smoke ambulance ampersand ampersands
amphora anchor angle antenna anvil aperture app-window app-window-mac app-window-x apple
archive archive-x armchair armenian-dram arrow-big-down arrow-big-left arrow-big-up arrow-down arrow-down-0-1 arrow-down-1-0
arrow-down-a-z arrow-down-up arrow-down-z-a arrow-left arrow-right arrow-up arrow-up-0-1 arrow-up-1-0 arrow-up-a-z arrow-up-down
arrow-up-left arrow-up-right arrow-up-z-a asterisk asterism astroid at-sign atom audio-lines audio-lines-x
audio-waveform avocado award axe axis-3d baby backpack bacon badge badge-cent
badge-check badge-euro badge-info badge-minus badge-percent badge-plus badge-x baggage-claim balcony ball-wave
balloon ban banana bandage banknote banknote-check banknote-x barcode barrel baseball
baseline basketball bath battery battery-full battery-low battery-medium battery-plus beach-ball beaker
bean bean-off bed bed-double bed-single beef beef-off beer beer-off bell
bell-check bell-dot bell-electric bell-minus bell-off bell-plus bell-ring biceps-flexed big-wave binary
binoculars biohazard bird birdhouse bitcoin blend blender blinds blocks bluetooth
bluetooth-off bolt bomb bone-fracture book book-a book-audio book-bookmark book-check book-copy
book-dashed book-down book-heart book-image book-key book-lock book-minus book-open book-open-text book-plus
book-search book-text book-type book-up book-up-2 book-user book-x bookmark bookmark-check bookmark-minus
    ]],
    sport = [[
soccer-ball wheel-ball basketball baseball tennis-racket ping-pong shuttlecock volleyball rugby-ball american-football
hockey baseball-bat cricket-bat golf bowling target-dart bullseye dumbbell muscle barbell
sneaker winged-shoe bicycle cyclist road-bike bike-front swimming swimmer meditation running
sailing rowing canoe kayak rafting duo-rafting paddling surfing paddleboard snowboard
sandboard curling ice-hockey freestyle-ski bobsled skiing ski-race ski-jump horse-riding polo
equestrian sledding judo sumo wrestling karate boxing grappling soccer-kick batting
boxer clinch fighter pitcher yoga-stretch squash-racket badminton-racket long-racket small-racket oval-racket
knit-ball lacrosse-stick twin-balls balls stopper-ball jump-rope skipping-band chess-pawn globe-ball scoreboard
ring-ball jersey id-tag net-ball card-o card-b team-shirts jersey-set locker bandage
medal-coin sedan sports-car hatchback go-kart coupe jet-ski race-kart roadster formula-car
speedboat sail-boat yacht buoy a-arrow-down a-arrow-up a-large-small activity ad air-vent
airplay alarm-clock alarm-smoke ambulance ampersand ampersands amphora anchor angle antenna
anvil aperture app-window app-window-mac app-window-x apple archive archive-x armchair armenian-dram
arrow-big-down arrow-big-left arrow-big-up arrow-down arrow-down-0-1 arrow-down-1-0 arrow-down-a-z arrow-down-up arrow-down-z-a arrow-left
arrow-right arrow-up arrow-up-0-1 arrow-up-1-0 arrow-up-a-z arrow-up-down arrow-up-left arrow-up-right arrow-up-z-a asterisk
asterism astroid at-sign atom audio-lines audio-lines-x audio-waveform avocado award axe
axis-3d baby backpack bacon badge badge-cent badge-check badge-euro badge-info badge-minus
badge-percent badge-plus badge-x baggage-claim balcony ball-wave balloon ban banana banknote
banknote-check banknote-x barcode barrel baseline bath battery battery-full battery-low battery-medium
battery-plus beach-ball beaker bean bean-off bed bed-double bed-single beef beef-off
    ]],
    mini = [[
mini-001 mini-002 mini-003 mini-004 mini-005 mini-006 mini-007 mini-008 mini-009 mini-010
mini-011 mini-012 mini-013 mini-014 mini-015 mini-016 mini-017 mini-018 mini-019 mini-020
mini-021 mini-022 mini-023 mini-024 mini-025 mini-026 mini-027 mini-028 mini-029 mini-030
mini-031 mini-032 mini-033 mini-034 mini-035 mini-036 mini-037 mini-038 mini-039 mini-040
mini-041 mini-042 mini-043 mini-044 mini-045 mini-046 mini-047 mini-048 mini-049 mini-050
mini-051 mini-052 mini-053 mini-054 mini-055 mini-056 mini-057 mini-058 mini-059 mini-060
mini-061 mini-062 mini-063 mini-064 mini-065 mini-066 mini-067 mini-068 mini-069 mini-070
mini-071 mini-072 mini-073 mini-074 mini-075 mini-076 mini-077 mini-078 mini-079 mini-080
mini-081 mini-082 mini-083 mini-084 mini-085 mini-086 mini-087 mini-088 mini-089 mini-090
mini-091 mini-092 mini-093 mini-094 mini-095 mini-096 mini-097 mini-098 mini-099 mini-100
mini-101 mini-102 mini-103 mini-104 mini-105 mini-106 mini-107 mini-108 mini-109 mini-110
mini-111 mini-112 mini-113 mini-114 mini-115 mini-116 mini-117 mini-118 mini-119 mini-120
mini-121 mini-122 mini-123 mini-124 mini-125 mini-126 mini-127 mini-128 mini-129 mini-130
mini-131 mini-132 mini-133 mini-134 mini-135 mini-136 mini-137 mini-138 mini-139 mini-140
mini-141 mini-142 mini-143 mini-144 mini-145 mini-146 mini-147 mini-148 mini-149 mini-150
mini-151 mini-152 mini-153 mini-154 mini-155 mini-156 mini-157 mini-158 mini-159 mini-160
mini-161 mini-162 mini-163 mini-164 mini-165 mini-166 mini-167 mini-168 mini-169 mini-170
mini-171 mini-172 mini-173 mini-174 mini-175 mini-176 mini-177 mini-178 mini-179 mini-180
mini-181 mini-182 mini-183 mini-184 mini-185 mini-186 mini-187 mini-188 mini-189 mini-190
mini-191 mini-192 mini-193 mini-194 mini-195 mini-196 mini-197 mini-198 mini-199 mini-200
mini-201 mini-202 mini-203 mini-204 mini-205 mini-206 mini-207 mini-208 mini-209 mini-210
mini-211 mini-212 mini-213 mini-214 mini-215 mini-216 mini-217 mini-218 mini-219 mini-220
mini-221 mini-222 mini-223 mini-224 mini-225 mini-226 mini-227 mini-228 mini-229 mini-230
mini-231 mini-232 mini-233 mini-234 mini-235 mini-236 mini-237 mini-238 mini-239 mini-240
mini-241 mini-242 mini-243 mini-244 mini-245 mini-246 mini-247 mini-248 mini-249 mini-250
mini-251 mini-252 mini-253 mini-254 mini-255 mini-256 mini-257 mini-258 mini-259 mini-260
mini-261 mini-262 mini-263 mini-264 mini-265 mini-266 mini-267 mini-268 mini-269 mini-270
mini-271 mini-272 mini-273 mini-274 mini-275 mini-276 mini-277 mini-278 mini-279 mini-280
mini-281 mini-282 mini-283 mini-284 mini-285 mini-286 mini-287 mini-288 mini-289 mini-290
mini-291 mini-292 mini-293 mini-294 mini-295 mini-296 mini-297 mini-298 mini-299 mini-300
mini-301 mini-302 mini-303 mini-304 mini-305 mini-306 mini-307 mini-308 mini-309 mini-310
mini-311 mini-312 mini-313 mini-314 mini-315 mini-316 mini-317 mini-318 mini-319 mini-320
mini-321 mini-322 mini-323 mini-324 mini-325 mini-326 mini-327 mini-328 mini-329 mini-330
mini-331 mini-332 mini-333 mini-334 mini-335 mini-336 mini-337 mini-338 mini-339 mini-340
mini-341 mini-342 mini-343 mini-344 mini-345 mini-346 mini-347 mini-348 mini-349 mini-350
mini-351 mini-352 mini-353 mini-354 mini-355 mini-356 mini-357 mini-358 mini-359 mini-360
mini-361 mini-362 mini-363 mini-364 mini-365 mini-366 mini-367 mini-368 mini-369 mini-370
mini-371 mini-372 mini-373 mini-374 mini-375 mini-376 mini-377 mini-378 mini-379 mini-380
mini-381 mini-382 mini-383 mini-384 mini-385 mini-386 mini-387 mini-388 mini-389 mini-390
mini-391 mini-392 mini-393 mini-394 mini-395
    ]],
    rpg = [[
sword greatsword katana dagger axe warhammer spear bow crossbow arrow
shield shield-cross shield-tower helmet knight-helm chestplate chainmail gauntlets greaves cloak
cape crown circlet amulet ring potion health-potion mana-potion elixir poison-flask
antidote vial scroll spellbook grimoire tome wand wizard-wand staff magical-staff
rune-stone magic-seal summon-circle portal crystal orb crystal-ball gem ruby emerald
sapphire diamond gold-nugget treasure-chest locked-chest key brass-key skeleton-key map compass
spyglass torch lantern campfire tent bedroll horse dragon wyvern phoenix
ghost zombie skeleton skull vampire-fangs werewolf goblin orc ogre slime-mutant
spider scorpion snake bat wolf bear phoenix-fire demon gargoyle angel-wings
halo blessing curse fire-burn ice-freeze lightning-shock wind-gale earth-stone water-splash poison-status
bleed stun-daze sleep-zzz silence-mute blindness fear rage regeneration stealth inn
tavern blacksmith forge anvil market-bazaar guild-banner quest-exclamation quest-check bounty-poster level-up
exp-bar rank-up star-rating milestone-flag boss-target dungeon-gate castle-tower throne healer priest
mage warrior rogue paladin necromancer druid bard ranger summoner alchemist
enchantress fame reputation karma honor glory valor wisdom-stone strength-idol agility-totem
luck-charm fish mushrooms herbs ore-ingot leather-roll wood-log alchemy-lab magic-forge rune-table
campfire-cook fishing-rod hunting-trap taming-whistle pet-egg mount-saddle cart-carriage party-group friend-companion trade-stall
bank-vault courier-post mailbox letter-scroll day-cycle night-cycle weather-rain weather-snow weather-storm season-spring
season-summer season-fall season-winter mana-crystal soul-gem blood-chalice bone-dust ash-urn relic-fragment artifact-shard
legendary-blade potion-strength potion-healing potion-invis potion-luck potion-giant potion-fire shield-bash power-slash combo-hit
critical-strike dodge-roll parry-stance counter-attack mount-griffin mount-wyvern mount-stag summon-wolf summon-golem summon-spirit
arena-duel tournament-melee joust-lance archery-contest melee-clash skill-tree talent-point passive-aura active-ability ultimate-move
cooldown-timer vendor-discount barter-trade loot-roll rare-drop epic-legendary mythic-gear craft-armor craft-weapon craft-ring
craft-amulet craft-boots craft-helm
    ]],
    simulation = [[
person-standing user-round users family baby elderly chef farmer doctor nurse
pilot police-fire engineer construction-worker mechanic scientist teacher student artist musician
driver captain house home apartment building office factory warehouse store-farm
barn greenhouse windmill silo plant-crop wheat corn apple-tree vegetable-garden orchard
vineyard beehive chicken-cow pig-sheep tractor harvester plow seeder irrigation sprinkler
fertilizer pesticide harvest-basket hay-bale kitchen oven stove refrigerator sink dishwasher
washing-machine vacuum cleaner broom mop bed-double sofa armchair table-2 lamp
tv remote phone smartphone computer laptop keyboard mouse printer camera
photo-frame clock calendar alarm stopwatch hourglass thermometer scale-weight car sedan
motorcycle bicycle bus train tram plane helicopter boat ship sailboat
truck tractor-sim traffic-light road-sign parking-garage gas-station charging-station car-wash garage-repair fuel-gauge
speedometer dashboard gps-navigator rearview-mirror tire-tool engine-check oil-change battery-jump brake-service spare-tire
jack-lift tow-service shopping-cart shopping-basket grocery-list price-tag receipt invoice credit-card payment-terminal
banknote coins-transaction wallet-digital money-transfer savings-account loan-mortgage interest-rate budget-planner expense-tracker income-statement
tax-form audit-report payroll salary-slip restaurant-menu chef-hat food-delivery order-ticket kitchen-timer recipe-book
ingredient-basket spoon-knife fork-plate cup-mug teapot coffee-machine blender toaster microwave cleaning-schedule
laundry-basket iron-board sewing-machine knitting-needle garden-tools lawn-mower hedge-trimmer leaf-blower rake-shovel watering-can
pet-care dog-walk cat-feed fish-tank bird-cage hamster-wheel vet-visit fitness-tracker workout-plan gym-membership
yoga-mat dumbbell-home treadmill-run sleep-tracker alarm-morning routine-daily habit-streak checklist todo-list calendar-schedule
appointment booking reservation reminder-note weather-forecast news-feed stock-ticker crypto-chart currency-exchange flight-booking
hotel-checkin luggage-scale passport-visa boarding-pass driving-test parking-parallel traffic-rule speed-limit fuel-economy mileage-log
home-repair electric-panel plumbing-fix paint-roller drill-power ladder-safety
    ]],
    sandbox = [[
cube box brick wall fence floor roof window-door stairs ladder
bridge tunnel hammer saw drill screwdriver wrench pliers shovel pickaxe
axe-tool paint-brush roller block-place block-break block-stack grid-snap blueprint-plan foundation-frame wood-plank
stone-brick glass-pane metal-ingot clay-shape sand-pile gravel-path tree-chop tree-plant sapling-grow leaf-pile
flower-bed grass-tile moss-stone water-flow lava-pool fire-spread ice-melt sand-slide gravity-drop physics-push
redstone-circuit lever-switch button-press pressure-plate tripwire-hook rail-track minecart boat-raft balloon-fly parachute-glide
elytra-glide crafting-table furnace-smelt brewing-stand enchant-table anvil-repair inventory-grid hotbar-slot item-drop item-pickup
stack-count durability-bar armor-stand weapon-rack tool-belt storage-chest ender-backpack shulker-box spawn-point respawn-anchor
bed-sleep clock-time day-night moon-phase biome-forest biome-desert biome-tundra biome-jungle biome-ocean biome-mountain
biome-swamp biome-cave ore-coal ore-iron ore-gold ore-diamond ore-emerald ore-redstone ore-lapis mob-spawn
mob-creeper mob-skeleton mob-zombie mob-spider mob-ender mob-slime mob-pig mob-cow mob-sheep tame-wolf
tame-cat tame-horse pet-follow pet-sit pet-breed farm-wheat farm-carrot farm-potato farm-beetroot farm-melon
farm-pumpkin breed-cow breed-pig breed-chicken breed-sheep egg-hatch baby-animal fishing-rod fishing-cast fishing-catch
fish-cook fish-raw potion-brew potion-splash potion-lingering potion-regen potion-speed potion-strength portal-nether portal-end
portal-frame portal-ignite boss-dragon boss-wither boss-raid boss-loot command-block datapack-load mod-config plugin-enable
server-join server-leave server-chat server-rank server-whitelist world-create world-seed world-type world-border chunk-load
chunk-reset creative-fly survival-hp hardcore-skull adventure-quest spectator-cam skin-change cape-wear emote-wave dance-loop
pvp-arena pvp-kit pvp-rank pvp-duel pvp-clan-war build-contest build-showcase build-vote build-plot build-schematic
redstone-torch repeater-block observer-block hopper-drop dropper-item dispenser-shoot piston-push piston-sticky note-block jukebox-play
jukebox-disc bedrock-layer obsidian-wall cobble-gen flint-steel tnt-blast tnt-chain boat-chest raft-bridge ice-road
soul-sand slime-block honey-block beacon-beam conduit-power conduit-water prismarine-shard sea-lantern trident-throw riptide-swim
channeling-bolt loyalty-return elytra-rocket firework-launch firework-star firework-burst shield-block sword-block axe-parry bow-draw
arrow-charge hunger-bar saturation-food food-cook food-eat golden-apple villager-trade villager-farm villager-smith villager-lib
librarian-trade iron-golem snow-golem wither-skeleton phantom-mob drowned-mob husk-mob pillage-raid patrol-captain outpost-camp
banner-pattern shield-banner map-explore treasure-map compass-recovery locator-map item-frame armor-dye banner-loom cartography
fletching grindstone smithing smoker-cook blast-furnace campfire-cook soul-campfire
    ]],
    tycoon = [[
plot-buy plot-sell plot-upgrade land-deed property-tax estate-sign cash-stack money-bag income-passive profit-margin
revenue-stream expense-cut factory-build assembly-line conveyor-belt robot-arm quality-check mine-shaft mine-cart mine-exca
mine-drill mine-blast mine-refine oil-rig oil-pump oil-tank oil-refinery oil-barrel oil-ship lumber-mill
lumberjack-axe log-stack plank-cut saw-blade farm-tycoon crop-wheat crop-corn crop-soy harvest-yield greenhouse-auto
bakery-shop bakery-oven bread-loaf cake-display cash-register pizza-shop pizza-oven pizza-deliver order-queue customer-happy
customer-angry burger-grill hotdog-stand fries-basket soda-machine icecream-cone coffee-shop coffee-roast espresso-machine latte-art
barista-apron store-chain store-expand store-manager store-stock store-discount bank-tycoon vault-gold interest-compound loan-shark
atm-fee stock-market stock-buy stock-sell stock-crash stock-dividend real-estate house-flip rent-collect tenant-evict
mortgage-pay skyscraper-build elevator-install penthouse-suite casino-tycoon slot-machine roulette-wheel poker-table chip-stack theme-park
roller-coaster ferris-wheel ticket-booth mascot-suit zoo-tycoon animal-enclosure visitor-path snack-stand aquarium-park dolphin-show
shark-tank employee-hire employee-fire employee-train employee-salary employee-promotion manager-desk office-cubicle meeting-room presentation-board
research-lab research-tech research-bio research-ai research-fund upgrade-tier upgrade-max prestige-reset prestige-multiplier golden-statue
luxury-yacht private-jet supercar-gold mansion-gate trophy-tycoon leaderboard-top net-worth empire-crown supply-chain logistics-hub
warehouse-auto forklift-bot delivery-drone power-plant solar-farm wind-turbine water-dam nuclear-reactor city-build road-build
bridge-build sewage-tunnel power-grid-city mayor-desk city-budget city-census city-event parade-float disaster-earthquake disaster-tornado
disaster-flood disaster-fire rebuild-crew staff-hire staff-train staff-promote staff-quit staff-morale vip-customer bulk-order
rush-order order-cancel refund-process advert-billboard advert-tv advert-radio advert-social campaign-launch insurance-buy insurance-claim
lawsuit-defend audit-tax fine-pay product-design product-prototype product-launch product-recall product-patent brand-logo brand-ambassador
brand-loyalty brand-rebrand franchise-buy franchise-fee franchise-expand monopoly-buy monopoly-rent monopoly-bankrupt monopoly-jail market-research
competitor-spy price-war price-fixing demand-surge shoplift-catch thief-alarm security-guard camera-cctv clean-crew pest-control
trash-collect recycling-sort parking-lot valet-service taxi-fleet bus-route hotel-star hotel-lobby hotel-spa hotel-pool
room-service restaurant-star michelin-guide food-truck pop-up-shop tech-startup angel-invest venture-capital ipo-launch stock-split
crypto-mine crypto-wallet nft-art nft-rare token-airdrop museum-exhibit art-auction art-heist artifact-fake stadium-build
league-create transfer-window scout-report
    ]],
}

local M = {List = {}}
local index = {}
local ORDER = {"fantasy", "scifi", "vehicle", "game", "horror", "sport", "mini", "rpg", "simulation", "sandbox", "tycoon"}
for _, pack in ipairs(ORDER) do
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

-- pasang icon ke ImageLabel/ImageButton. name: "sword" atau "rpg/potion"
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

-- jumlah icon per genre (debug)
function M.stats()
    local t = {}
    for _, full in ipairs(M.List) do
        local g = full:match("^(%w+)/") or "?"
        t[g] = (t[g] or 0) + 1
    end
    return t
end

return M
