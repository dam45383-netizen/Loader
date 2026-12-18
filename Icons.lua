-- Icons.lua v6 (SPHINX ICON LIB) — 6814 icon, 17 genre (+3355 di v6). Semua icon dibikin via KODE.
-- Nama template lama 100% dipertahankan & urutan sheet tidak diubah; top-up semua genre ke 400 (fantasy tetap 414).
-- Genre baru v6: shooter / marketplace / puzzle / social / music / adventure (masing2 400).
-- Gambar: lucide 0.544 + tabler 3.34 (stroke-2, gaya Codium) + painter vector custom + sigil unik per nama.
-- Sheet: grid 10x10 cell 96px, 100 icon/sheet — persis format template lu.
-- CARA PAKAI (sekali saja, bukan 1-per-1):
--   1) Upload folder MyIcons/ (PNG sheets) + Icons.lua ini ke repo GitHub PUBLIC lu.
--   2) Set BASE di bawah ke raw URL repo lu (harus diakhiri "/").
--   3) Executor otomatis unduh sekali -> writefile -> getcustomasset -> cache selamanya.
--   4) Update: upload ulang cuma PNG yang masuk daftar SHEETV di bawah. Sheet lain tetap pakai cache lama (nggak diunduh ulang).
-- API: Icons.new(name,parent,size,color) | Icons.apply(image,name) | Icons.has(name) | Icons.search("kata") | Icons.genre("tycoon") | Icons.preload() | Icons.stats()
local BASE = "https://raw.githubusercontent.com/dam45383-netizen/Loader/main/"
local FOLDER = "MyIcons"
local VERSION = "3" -- versi dasar semua sheet. Naikkan per-sheet lewat SHEETV di bawah kalau PNG-nya diganti
local SHEETV = {
    ["fantasy4.png"] = "5", ["fantasy5.png"] = "5", ["game3.png"] = "5", ["game4.png"] = "6", ["horror3.png"] = "6", ["mini4.png"] = "4", ["rpg3.png"] = "6", ["sandbox3.png"] = "5", ["sandbox4.png"] = "6", ["scifi3.png"] = "5", ["scifi4.png"] = "6", ["simulation3.png"] = "5", ["simulation4.png"] = "6", ["sport3.png"] = "6", ["tycoon3.png"] = "5", ["tycoon4.png"] = "6", ["vehicle3.png"] = "6",
}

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
dragon-egg beast-track ancient-turtle forest-squirrel white-rabbit raven-scout wild-cat loyal-hound sea-shell giant-snail
bone-relic tree-of-life elven-forest pine-woods enchanted-berry fairy-bloom rose-thorn lucky-leaf heal-herb seed-sprout
moon-shrine star-chart sun-sigil wish-sparkle castle-keep tavern-ale roast-feast apple-heal grail-goblet mystic-lens
feather-quill harvest-wheat
wizard-rod spell-sparkle rainbow-bridge cyclone-spell rain-omen snow-omen drizzle-mist storm-wind winter-sun dawn-light
fading-light wild-shrub green-herb hop-brew magic-bean wine-amphora gem-cut paper-crane witch-candy frost-pop
ring-pastry ginger-cookie baker-roll ration-sandwich tavern-pizza elixir-glass royal-dessert cake-slice frost-cone vine-grape
fried-egg wood-fence stone-wall river-dam scholar-stand bard-piano bard-lute war-drum bard-voice rune-disc
iris-gate single-spark soft-seal stone-pillar wizard-hat pocket-pouch ranger-knife dwarf-anvil hero-sword crown-gold
silk-ribbon charm-sticker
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
radar-scan data-feed atom-core binary-stream robot-head ai-brain cpu-chip node-hook database-core network-node
hologram-cube orbit-path planet-earth telescope-array microscope-lab test-tube flask-lab magnet-field infinity-loop bluetooth-link
usb-port sigma-core terminal-shell code-brackets fingerprint-scan qr-code radiation-hazard biohazard-alert power-plug cable-link
fan-cooling thermo-sensor gauge-meter
orbit-satellite data-router micro-chip scifi-circuit-board signal-antenna comm-receiver cast-screen broadcast-pod eye-cam holo-projector
hdmi-port ethernet-port memory-stick pc-tower main-computer full-screen expand-view shrink-ray scale-field radius-scan
diameter-line ratio-grid variable-x regex-pattern code-braces cmd-terminal code-block code-search workflow-flow git-branch
git-fork component-part sandbox-cube cargo-boxes combine-modules blend-layers contrast-lens scifi-data-disc wifi-strong wifi-weak
wifi-none signal-strong signal-mid signal-weak signal-zero bt-linked bt-search nfc-tap phone-nfc phone-charge
battery-max battery-mid battery-weak battery-critical battery-charge unplug-cable plug-socket dna-strand server-config server-crash
db-backup bolt-nut gear-single settings-dual cmd-key option-key hash-tag scifi-at-sign wildcard and-sign
omega-sign pi-sign root-sign
alien bot bot-message-square brain-circuit circuit-battery circuit-switch-closed circuit-switch-open cpu-2 atom-2 dna
dna-2 telescope orbit radar radar-2 moon-2 moon-star moon-stars ufo-off rocket-off
broadcast broadcast-off battery-spark battery-charging-2 plug plug-2 server server-2 terminal-2 database
scan-eye bolt-off robot robot-face robot-off circuit-ammeter circuit-bulb circuit-capacitor circuit-capacitor-polarized circuit-cell
circuit-cell-plus circuit-changeover circuit-diode circuit-diode-zener circuit-ground circuit-ground-digital circuit-inductor circuit-motor circuit-pushbutton circuit-resistor
circuit-voltmeter cpu-off atom-off dna-2-off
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
flight-ticket luggage-bag ferry-ship ship-wheel road-merge cargo-truck bus-stop road-split turn-right turn-left
plane-takeoff plane-landing airplane circular-route car-taxi airport-carousel fuel-pump ev-charger parking-spot traffic-cone
parking-sign car-front caravan race-flag route-line navigation-arrow gps-locate map-pin milestone-post
car-side bus-front tram-front train-front train-tunnel train-track cable-car forklift-lift ambulance-van sailboat-sea
ship-anchor rocket-ship signpost-fork signpost-big parking-meter road-works vehicle-roller-coaster vehicle-ferris-wheel nav-arrow-two locate-me
compass-nav golf-course waypoints rail-symbol farm-tractor control-tower hard-hat utility-pole
air-traffic-control baby-carriage bus-off car-4wd car-crane car-crash car-fan car-fan-1 car-fan-2 car-fan-3
car-fan-auto car-garage car-off car-suv car-taxi-front car-turbine crane engine engine-off firetruck
fuel garden-cart garden-cart-off gas-station-off gauge gauge-off helicopter-landing motorbike parking parking-circle
parking-circle-off parking-off plane-arrival plane-departure plane-inflight plane-off plane-tilt propeller-off radio-tower road
road-off rv-truck sailboat-2 sailboat-off scooter-electric ship-off skateboarding steering-wheel-off tickets-plane tower-control
traffic-cone-off traffic-lights traffic-lights-off train-front-tunnel truck-delivery truck-electric truck-loading truck-off truck-return wheel
wheelchair wheelchair-off building-carousel aerial-lift air-balloon balloon-off parachute-off battery-automotive air-conditioning air-conditioning-disabled
direction-sign route route-2 earth globe location-off hearse tuktuk monster-truck ice-cream-van
steam-locomotive seaplane gondola rickshaw stagecoach semi-trailer tanker-truck patrol-car drag-racer bike
bike-off circle-parking circle-parking-off parking-square parking-square-off square-parking square-parking-off circle-gauge gauge-circle anchor-off
drone-off crane-off cone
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
dice-one dice-two dice-three dice-four dice-five dice-six puzzle-piece suit-spade suit-club suit-heart
suit-diamond joker-mask crosshair-lock aim-focus crossed-swords repair-tool shovel-dig bomb-fuse heart-pulse activity-rate
award-medal flag-capture idea-bulb keyhole-open round-key headphones-mic flame-element snow-element volt-element water-element
gale-element earth-element ghost-spook danger-sign dice-set toy-brick drama-masks theater-stage pyramid-relic candy-reward
arcade-stick retro-pad modern-pad battle-axe-two mining-pick target-ring tally-1 tally-2 tally-3 tally-4
tally-5 game-sand-timer history-rewind rewind-turn fast-turn skip-turn step-next step-prev play-arrow pause-bars
play-circle pause-circle stop-circle octagon-pause loop-level loop-once swap-item refresh-run undo-turn redo-turn
loading-ring loading-wheel smile-face frown-face meh-face laugh-face angry-face annoyed-face vote-ballot speech-talk
sticky-note snack-popcorn track-two track-three track-four disc-two album-disc album-cover gift-present star-score
star-half
dice-1 dice-2 dice-3 dice-4 dice-5 dice-6 dices chess chess-bishop chess-king
chess-knight chess-queen chess-rook spade cards puzzle puzzle-2 puzzle-off play-card-a play-card-k
play-card-q play-card-j play-card-star play-card-off loader-pinwheel badge-vr badge-ar device-floppy flag-3 player-play
player-stop player-record player-track-next player-track-prev loader-2 loader-3 grid-dots dpad-left dpad-right button-a
button-b trigger-lt trigger-rt analog-stick fight-stick combo-counter crit-hit hp-bar mana-bar xp-bar
skill-point perk-slot loadout-screen quickslot save-slot checkpoint-flag respawn-point spawn-zone kill-streak score-streak
versus-screen team-select squad-lobby clan-banner guild-crest party-up invite-friend spectate-mode emote-wheel taunt-gesture
ready-up queue-pop matchmaking-search elo-rating mmr-rank season-pass drop-rate rng-luck afk-status rematch-request
draw-game victory-royale defeat-screen tie-breaker overtime-game handicap-mode difficulty-easy difficulty-normal difficulty-hard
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
crypt-hall tomb-cross door-locked door-ajar flashlight-dim flashlight-dead cctv-feed fog-creep night-cloud syringe-dose
pills-sedative radio-static whisper-wave skull-bones heart-stopped eye-closed worm-crawl bug-swarm siren-alert thunder-storm
plague-rat ghost-bell alarm-bell midnight-rain hail-curse blood-sunset dense-haze eclipse-omen hanging-ham butcher-meat
cigarette-butt old-glasses warning-note
ghost-2 ghost-3 ghost-off grave grave-2 mood-angry mood-cry mood-sad mood-sad-2 mood-sad-dizzy
mood-sick mood-nervous mood-confuzed mood-empty mood-wrrr mood-silence mood-puzzled mood-annoyed mood-annoyed-2 mood-look-down
mood-look-left mood-look-right mood-look-up mood-crazy-happy zzz zzz-off pill pill-bottle pill-off brain
brain-cog medical-cross medical-cross-circle medical-cross-off hospital hospital-circle prison siren eye eye-off
eye-dotted mask mask-off venetian-mask masks-theater masks-theater-off building-castle church building-church door-closed-locked
door-open door-closed door-enter door-exit door-off key-off key-round key-square lock-access lock-access-off
lock-keyhole lock-keyhole-open lock-open lock-open-2 lock-open-off lock-password lock-square-rounded flame flame-off flame-kindling
cloud-storm cloud-lightning cloud-fog cloud-moon haze haze-moon sun-moon rat fish-bone bone-off
pumpkin-scary tower tower-off face-mask face-mask-off bandage-off heart-crack fork-knife fork-knife-crossed pocket-knife
wave-saw-tool vibrate vibrate-off flashlight-off cross bug-off alert-hexagon scuba-mask scuba-mask-off claw-mark
blood-drop plague-doctor ouija-board seance skull-cup dark-book chain-link watcher-eyes hex-sign salt-circle
hell-gate void-spiral ritual-knife cursed-doll cobweb moth beetle larva leech worm
cocoon ectoplasm static-tv emf-meter uv-lamp evidence-bag missing-poster morgue-drawer asylum-window padded-cell
straightjacket scalpel bone-saw stitches venom-fangs owl-face crow-bird dark-altar holy-water rosary
incense pentacle-dark eye-rune moon-phase-blood cursed-scroll crypt-gate shackle-snare bear-trap dust-cloud mold-blot
spores swarm-bats swarm-rats centipede millipede tick mosquito hornet wasp nest-hive
ooze-drip miasma-fog bigfoot-print yeti-track wraith-cloak banshee-wail poltergeist-levitate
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
flex-arm beach-volley goal-net bike-race rescue-ring run-person stretch-person timer-stop weight-plate check-up
sport-award start-flag trophy-cup dawn-run banana-fuel speed-dial
vitamin-citrus vision-carrot timer-reset dribbble-ball
archery-arrow gymnastics run walk yoga stretching stretching-2 treadmill weight barbell-off
golf-off pool pool-off heartbeat heart-rate-monitor activity-heartbeat timer medal-2 trophy-off play-basketball
play-football play-handball play-volleyball ball-american-football ball-baseball ball-basketball ball-bowling ball-football ball-tennis ball-volleyball
soccer-field flag-2 flag-2-off scuba-mask scuba-mask-off dartboard billiards soccer-goal penalty-foul penalty-card
timeout-halftime overtime-extra kickoff-whistle freekick-corner offside-flag tackle-slide bicycle-kick hat-trick mvp-award coach-board
substitute-bench captain-armband lineup-formation stadium-bowl arena-court race-track starting-block photo-finish personal-best world-record
champion-laurel podium-rank medal-ribbon olympic-rings torch-relay flame-cauldron esports-pad fantasy-league draft-pick transfer-deal
contract-sign training-drill warmup-stretch cooldown-ice resistance-band battle-rope punching-bag speed-bag pull-up-bar bench-press
squat-rack deadlift-bar protein-shaker hydration-pack race-bib timing-chip pace-split trail-run ultra-run orienteer-map
corner-post free-throw slam-dunk three-pointer alley-oop buzzer-beater spike-block serve-ace rally-point net-touch
love-score deuce-point match-point gutter-strike spare-pin rack-setup cue-ball break-shot bank-shot combo-billiard
line-judge bench-coach physio-table physio-treatment taping-kit massage-gun recovery-boot ice-bath heat-pack foam-roller
massage-roller acupressure dry-needle cupping-therapy cryo-chamber sauna-sport steam-room ice-tub hot-tub-sport plunge-pool
contrast-therapy compression-sleeve kinesio-tape elastic-band sports-drink sports-gel sports-bar energy-chew recovery-drink corner-flag
coach-whistle referee-flag team-huddle umpire-call team-logo fan-club fan-chant chant-sheet tifo-display drum-beat
stadium-announcer commentary-booth broadcast-sport sports-news transfer-news injury-report fitness-test ball-american-football-off ball-football-off skateboard-off
ice-skating roller-skating scuba-diving scuba-diving-tank timer-off award-off helmet-off mountain mountain-off mountain-snow
cricket lasso lasso-off lasso-polygon horse-toy ski-jumping target target-arrow target-off track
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
mini-396 mini-397 mini-398 mini-399 mini-400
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
hero-party hero-recruit hero-fallen hero-verified class-settings lore-book quest-log journal-notes library-archive world-atlas
fast-travel scout-binoculars camp-tent wild-camp snow-peak river-cross foot-tracks inn-bed stew-pot cook-pot
catch-fish smith-hammer wisdom-mind alliance-pact pay-gold healing-touch rally-cry help-hand loot-grab
book-closed book-alpha rpg-book-copy book-draft book-upgrade audio-tome audio-lore ancient-scroll town-crier adventurer-pack
tavern-chair elder-chair inn-double inn-single guild-card contact-npc contact-round team-round hero-round class-gear
hero-portrait hero-circle scholar-cap academy-hall old-tongue ligature-rune field-bandage medic-kit rpg-potion-bottle alchemy-beaker
round-flask tube-rack test-vial shield-guard shield-half shield-plus
map-pin-heart world users-group users-plus users-minus user-plus-2 user-x-2 user-scan keyframes shield-star
book-2 books book-open-check library class-warrior class-mage class-rogue class-cleric class-ranger class-paladin
class-barbarian class-bard class-druid class-monk class-warlock class-necromancer quest-board quest-scroll side-quest daily-quest
weekly-quest guild-hall guild-rank reputation-bar faction-crest renown-title mount-horse pet-food pet-level tame-whistle
supply-line world-map-pin fast-travel-point discover-zone fog-of-war minimap-toggle compass-rose sextant-navigate dig-spot artifact-case
museum-donate bestiary-page monster-log codex-entry achievement-frame trophy-room hall-of-fame arena-ticket duel-token curse-mark
blessing-rune rune-socket gem-socket weapon-upgrade armor-upgrade enchant-scroll transmute-scroll identify-scroll portal-scroll town-portal
recall-stone home-bind bind-point respawn-shrine inn-rest tavern-meal bath-house barber-chair tailor-shop leather-works
fletcher-shop bowyer-workshop smithy-forge stable-mount caravan-camp supply-cache ration-ration heal-resurrect statue-blessing scroll-text
drag-drop drag-drop-2 drop-circle fish-hook fish-hook-off fish-off fish-symbol layout-board layout-board-split tournament
sword-off hammer-off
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
home-house apartment-block office-tower hospital-cross school-house church-hall corner-store factory-plant warehouse-depot hotel-bed
beach-palm street-lamp sofa-living bath-tub shower-head clothes-shirt microwave-oven fridge-cool tv-screen desktop-pc
laptop-work tablet-pad coffee-cup dining-set grocery-basket spray-can ruler-tape power-drill thermo-sun room-heater
rain-umbrella door-bell calendar-days gym-dumbbell baby-care birthday-cake party-popper trash-bin recycle-bin mail-box
toilet-room floor-lamp desk-lamp ceiling-lamp blinds-window laundry-machine tv-mini tv-play keyboard-desk touchpad-pad
headset-support calendar-day calendar-range calendar-clock calendar-sync calendar-fold clock-12 clock-3 clock-6 clock-9
clock-face kitchen-cross simulation-chef-hat fire-extinguisher kindling-fire smoke-alarm cold-thermo vegan-leaf wall-paper pip-view
photo-set picture-frame mail-stack mail-opened inbox-tray archive-box archive-restore save-disk dock-bar vault-safe
salad-bowl milk-carton water-glass soda-cup clipboard-board
dashboard-off id-card-lanyard tractor-cab combine-harvester seeder-machine sprayer-rig irrigation-pivot drip-line greenhouse-glass hydroponic-rack
aquaponic-tank mushroom-shed dairy-parlor milking-machine cheese-press butter-churn honey-extractor beehive-frame chicken-coop egg-collector
pig-pen cow-pasture sheep-shears goat-milk alpaca-wool horse-barn bale-wrapper silage-pit grain-elevator feed-mixer
vet-kit livestock-scale auction-hammer-sim cockpit-view throttle-quadrant yoke-pedals attitude-indicator altimeter-gauge heading-bug nav-radio
ils-approach glide-slope flaps-lever gear-lever mixture-knob prop-pitch preflight-list walkaround-check atc-tower-flight flight-plan-sheet
vfr-chart ifr-rules autopilot-hold turbulence-report weather-radar-sim hangar-slot refuel-truck pushback-tug jetway-bridge boarding-stairs
ground-power deice-spray city-zone-block sewage-pipe garbage-truck-sim transit-route budget-sheet council-hall mayor-office policy-paper
land-plot survey-stake architect-blueprint demolition-ball construction-crane crop plant plant-2 plant-2-off plant-off
milk-off cheese egg-cracked egg-fried egg-off grain wheat-off tree tree-deciduous tree-palm
tree-pine flower flower-2 flower-off heading building-airport power power-circle power-square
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
block-cuboid block-build layer-stack snap-grid-3d move-gizmo rotate-gizmo scale-gizmo paint-bucket color-palette color-picker
eraser-tool brush-tool pencil-tool shape-set hexagon-shape triangle-shape circle-shape square-shape pentagon-shape octagon-shape
spline-curve scissors-cut copy-object paste-object undo-step redo-step group-objects ungroup-objects flip-horizontal flip-vertical
crop-frame
sandbox-axis-3d align-top align-bottom align-mid-h align-left align-right align-mid-v space-between-h space-between-v space-around-h
space-around-v bring-front send-back layers-two layers-three replace-all dashed-square dashed-circle square-stack rect-wide
rect-tall minimize-box maximize-box minimize-two maximize-two fold-h fold-v unfold-h unfold-v stretch-h
stretch-v grip-dots grip-v grip-h grid-2x2 paintbrush-tool paintbrush-vert highlight-pen vector-pen pencil-ruler
drafting-compass slice-tool lasso-select swatch-book image-upscale cursor-arrow cursor-click split-h-box split-v-box torus-shape
grid-4x4 grid-3x3 layout-grid layout-grid-add layers-2 shape-2 shape-3 brush-off eraser-off ruler-measure
tool layer-select terrain-paint brush-size smooth-tool flatten-tool raise-tool lower-tool noise-tool texture-splat
water-level lava-level biome-select rock-scatter grass-paint flower-place path-draw road-sandbox tunnel-dig cave-carve
cliff-form slope-tool mirror-mode symmetry-axis angle-snap vertex-move edge-loop face-select extrude-face inset-face
bevel-edge subsurf-mod boolean-op array-mod curve-mod deform-cage weight-paint rig-bones keyframe-set timeline-edit
play-test stop-test physics-toggle gravity-slider wind-zone buoyancy-set joint-create hinge-joint ball-joint spring-link
motor-spin thruster-attach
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
trend-up trend-down chart-columns chart-pie chart-area chart-line chart-candle coins-pile banknote-cash receipt-bill
calculator-desk briefcase-deal handshake-trade badge-dollar circle-dollar piggy-save card-payment shopping-bag package-box package-ok
container-ship scale-justice gavel-court stamp-approve clipboard-tasks sign-contract presentation-pitch megaphone-promo percent-rate ticket-pass
price-label barcode-scan
bitcoin-coin dollar-sign euro-sign pound-sign rupee-sign yen-sign ruble-sign franc-sign peso-sign currency-gen
receipt-euro receipt-cent receipt-pound receipt-yen receipt-rupee tycoon-badge-percent diamond-percent circle-percent square-percent ticket-percent
tickets-set tags-set biz-briefcase luggage-belt package-two package-open chart-bar-h chart-bar-big chart-bar-up chart-bar-down
chart-col-up chart-col-down chart-stack chart-scatter chart-spline chart-network chart-combo chart-gantt shop-cart barcode-lines
serving-tray
basket-discount basket-dollar basket-heart basket-star basket-plus basket-off shopping-cart-plus shopping-cart-off shopping-cart-star shopping-cart-discount
shopping-cart-dollar credit-card-pay credit-card-refund receipt-dollar businessplan briefcase-business chart-candlestick chart-infographic report-money file-dollar
folder-dollar user-dollar message-dollar mail-dollar world-dollar cloud-dollar device-desktop-dollar bell-dollar badge-dollar-sign map-dollar
map-pin-dollar navigation-dollar location-dollar camera-dollar photo-dollar filter-dollar adjustments-dollar robotic-arm palletizer shrink-wrapper
label-printer filling-line packaging-line qc-station reject-bin rework-loop supply-chain-map warehouse-aisle picking-cart putwall
crossdock-hub lastmile-courier courier-van dropbox-parcel mailbox-tycoon storefront-sign display-window mannequin-display price-tag-pen sale-banner
clearance-rack gift-card-tycoon coupon-book flash-sale-timer bundle-deal upsell-arrow cross-sell-arrows cart-abandon checkout-tycoon pos-terminal
receipt-roll tip-jar change-tray vault-door night-drop cash-count coin-sort bill-straps safe-bag deposit-slip
ledger-book balance-sheet profit-loss cashflow-chart breakeven-point roi-chart margin-chart expense-track payroll-run tax-quarter
vat-return invoice-batch credit-note refund-request
    ]],
    shooter = [[
focus focus-2 viewfinder scan lifebuoy shield-checkered antenna-bars-5 antenna-bars-4 military-rank military-award
pistol revolver smg carbine assault-rifle marksman sniper heavy-sniper shotgun combat-shotgun
lmg minigun grenade-launcher rocket-launcher rpg railgun plasma-rifle laser-gun flamethrower turret
laser-turret mech ammo heavy-bullet shotgun-shell grenade-shell ammo-clip ammo-box grenade frag
flashbang smoke molotov c4 claymore-mine landmine rocket missile scope suppressor
laser-sight bipod mag-upgrade drone broadcast akimbo-pistols bolt-rifle dmr-rifle battle-rifle pdw-smg
machine-pistol sawn-off auto-shotgun snub-revolver hand-cannon plasma-smg arc-rifle gauss-gun charge-rifle pulse-carbine
rail-pistol drum-mag extended-mag fast-mag cross-mag foregrip-vertical foregrip-angled stock-tactical stock-skeleton muzzle-brake
flash-hider red-dot-sight holo-sight acog-scope thermal-scope night-scope tac-light underbarrel-gl grenade-bandolier armor-plate
trauma-kit plate-carrier quick-drop-holster sidearm-draw two-hand-grip hip-fire ads-aim recoil-pattern spray-control fire-rate-icon
damage-range velocity-tracer caliber-tag hollow-point armor-piercing pump-action lever-action burst-mode semi-auto full-auto
single-fire bolt-action shell-holder pellet-spread slug-round buckshot-round gas-grenade stun-grenade concussion-grenade decoy-grenade
incendiary-round thermite-charge napalm-jar cluster-bomb artillery-strike mortar-tube uav-drone-call airstrike-marker killcam-icon headshot-counter
bullet-holes ricochet-shot wallbang-penetration peek-lean slide-move jump-peak crouch-prone sprint-stamina breath-hold sway-control
hold-breath bipod-deployed rest-supported quadrail-mount pistol-grip ergo-grip thumbhole-stock adjustable-stock collapsible-stock stippled-grip
suppressor-cover thermal-optic dual-optic offset-mount canted-sight bullpup-frame folding-stock rail-section picatinny-rail mlok-handguard
keymod-handguard quad-rail round-handguard slick-side piston-system gas-block gas-tube charging-handle side-charge ambidextrous-safety
safety-selector mag-release bolt-release forward-assist ejection-port dust-cover bolt-carrier firing-pin hammer-sear trigger-group
two-stage-trigger match-trigger light-pull heavy-pull single-action double-action decock-lever slide-stop magwell-flare grip-tape
palm-swell beavertail sight-ramps front-post rear-notch rear-blade ghost-ring fiber-optic tritium-dot night-sights
laser-grip bore-sight zero-target windage-knob elevation-knob parallax-knob diopter-adjust reticle-illum turrets-lock mil-dot-moa
bdc-dial bullet-drop holdover-mark rangefinder-ret spotter-scope ballistics-app wind-meter chrono-device range-bag shooting-mat
ear-pro eye-pro gun-cleaning bore-snake oil-bottle solvent-bottle patch-kit armorer-block vise-block torque-wrench
armorers-tools armorer-wrench action-wrench stock-wrench sight-pusher pin-punch starter-punch roll-pin brass-punch gun-smith
workbench-armorer spare-parts springs-kit o-rings-kit repair-kit field-strip detail-strip reassembly-guide function-test safety-check
dry-fire snap-caps dummy-rounds blank-fire live-round chamber-check chamber-flag case-gauge headspace-gauge gauge-block
press-reload case-tumbler powder-measure scale-reload priming-tool bullet-feeder case-trimmer deburr-tool tumbler-media lube-pad
sizing-die seating-die crimp-die carbine-compact smg-tactical pistol-compact pistol-target pistol-match pistol-competition derringer
flintlock musket blunderbuss crossbow-repeater wrist-crossbow bolt-thrower net-gun taser-gun stun-baton slug-thrower
shotgun-pump shotgun-double shotgun-auto rifle-hunting rifle-sporting rifle-tactical rifle-scout magnum-hunter rifle-ar rifle-ak
rifle-scar rifle-aug pistol-glock pistol-1911 pistol-deagle pistol-usp pistol-makarov pistol-sig smg-mp5 smg-uzi
smg-p90 smg-vector smg-mac10 lmg-m249 lmg-rpk lmg-m60 dmr-svd dmr-m14 sniper-awp sniper-m40
sniper-barrett launcher-thumper launcher-rpg7 launcher-javelin launcher-stinger launcher-at4 mortar-field howitzer-cannon cannon-naval flak-cannon
aa-cannon turret-naval turret-flak at-missile ag-missile missile-guided missile-homing missile-cruise missile-ballistic warhead-rocket
bomb-cluster bomb-frag bomb-pipe bomb-thermite charge-breach charge-demolition mine-bouncing mine-antitank grenade-impact grenade-training
grenade-paint grenade-rubber grenade-gas round-tracer round-incendiary round-explosive round-armor round-rubber round-blank reload
spray brick-wall-shield clock-shield home-shield photo-shield shield-alert shield-ban shield-bolt shield-cancel shield-check
shield-chevron shield-close shield-code shield-cog shield-dollar shield-down shield-ellipsis shield-exclamation shield-heart shield-lock
shield-minus shield-off shield-pause shield-pin shield-question shield-question-mark shield-search shield-share shield-up shield-user
shield-x user-shield chart-radar radar-off cell-signal-1 cell-signal-2 cell-signal-3 cell-signal-4 cell-signal-5 cell-signal-off
    ]],
    marketplace = [[
basket basket-bolt basket-cancel basket-check basket-code basket-cog basket-down basket-exclamation basket-minus basket-pause
basket-pin basket-question basket-search basket-share basket-up basket-x shopping-cart-bolt shopping-cart-cancel shopping-cart-check shopping-cart-code
shopping-cart-cog shopping-cart-copy shopping-cart-down shopping-cart-exclamation shopping-cart-heart shopping-cart-minus shopping-cart-pause shopping-cart-pin shopping-cart-question shopping-cart-search
shopping-cart-share shopping-cart-up shopping-cart-x credit-card-off discount discount-off message-circle-dollar message-2-dollar wallet-cards gift-card
price-sticker sale-flag escrow-shield swap-arrows barter-exchange buyout-tag reserve-bid lot-number instant-buy flash-deal
countdown-sale last-chance limited-edition rare-item unique-item authentic-badge verified-seller trusted-buyer rating-stars review-list
feedback-loop vendor-booth shopkeeper-counter bazaar-tent emporium-gate outlet-store mall-plaza storefront-display shelf-stock display-case
parcel-box package-tape shipping-label freight-container tracking-number status-update transit-map delivery-van-mk pickup-point courier-route
address-tag dispatch-center sort-line fulfill-order order-list catalog-book browse-grid compare-items similar-items recommend-ai
trending-now popular-list featured-item deal-of-day sold-out-tag in-stock-tag preorder-tag backorder-tag restock-notify subscription-plan
membership-tier vip-badge premium-tier points-balance reward-points cashback-icon bonus-gift gift-wrap present-box loyalty-stamp
voucher-code promo-code qr-pay crypto-pay wallet-scan secure-payment fraud-shield dispute-resolve paper-bag paper-bag-off
shopping-bag-check shopping-bag-discount shopping-bag-edit shopping-bag-exclamation shopping-bag-heart shopping-bag-minus shopping-bag-plus shopping-bag-search shopping-bag-x building-store
store tag tag-minus tag-off tag-plus tag-starred eye-discount filter-2-discount filter-discount flag-discount
location-discount map-discount music-discount navigation-discount pencil-discount rosette-discount rosette-discount-check rosette-discount-check-off rosette-discount-off cash
cash-banknote cash-banknote-edit cash-banknote-heart cash-banknote-minus cash-banknote-move cash-banknote-move-back cash-banknote-off cash-banknote-plus cash-edit cash-heart
cash-minus cash-move cash-move-back cash-off cash-plus coin-bitcoin coin-euro coin-monero coin-off coin-pound
coin-rupee coin-taka coin-yen coin-yuan pig-money zoom-money moneybag moneybag-edit moneybag-heart moneybag-minus
moneybag-move moneybag-move-back moneybag-plus wallet-2 wallet-minimal wallet-off building-bank card-sim id-card play-card
play-card-1 play-card-10 play-card-2 play-card-3 play-card-4 play-card-5 play-card-6 play-card-7 play-card-8 play-card-9
file-invoice receipt-2 receipt-indian-rupee receipt-japanese-yen receipt-off receipt-pound-sterling receipt-refund receipt-russian-ruble receipt-swiss-franc receipt-tax
receipt-text receipt-turkish-lira receipt-yuan arrows-exchange arrows-exchange-2 exchange exchange-off rating-12-plus rating-14-plus rating-16-plus
rating-18-plus rating-21-plus outlet building-warehouse package package-2 package-check package-export package-import package-minus
package-off package-plus package-search package-x boom-box box-align-bottom box-align-bottom-left box-align-bottom-right box-align-left box-align-right
box-align-top box-align-top-left box-align-top-right box-margin box-model box-model-2 box-model-2-off box-model-off box-multiple box-multiple-0
box-multiple-1 box-multiple-2 box-multiple-3 box-multiple-4 box-multiple-5 box-multiple-6 box-multiple-7 box-multiple-8 box-multiple-9 box-off
box-padding box-select file-box pen-box status-change address-book address-book-off map-route route-alt-left route-alt-right
route-off route-scan route-square route-square-2 route-x route-x-2 arrows-sort sort-0-9 sort-9-0 sort-a-z
sort-asc sort-ascending sort-ascending-2 sort-ascending-letters sort-ascending-numbers sort-ascending-shapes sort-ascending-small-big sort-desc sort-descending sort-descending-2
sort-descending-letters sort-descending-numbers sort-descending-shapes sort-descending-small-big sort-z-a menu-order adjustments-search bell-search calendar-search camera-search
clipboard-search clock-search cloud-search database-search devices-search droplet-search eye-search file-search file-search-2 filter-2-search
filter-search flag-search folder-search folder-search-2 home-search input-search location-search lock-search mail-search map-pin-search
map-search message-2-search message-circle-search message-search music-search navigation-search pencil-search photo-search pointer-search report-search
scan-search search search-check search-code search-off search-slash search-x settings-search user-round-search user-search
virus-search world-search color-filter filter filter-2 filter-2-bolt filter-2-cancel filter-2-check filter-2-code filter-2-cog
filter-2-dollar filter-2-down filter-2-edit filter-2-exclamation filter-2-minus filter-2-pause filter-2-pin filter-2-plus filter-2-question filter-2-share
filter-2-spark filter-2-up filter-2-x filter-bolt filter-cancel filter-check filter-code filter-cog filter-down filter-edit
filter-exclamation filter-heart filter-minus filter-off filter-pause filter-pin filter-plus filter-question filter-share filter-spark
filter-star filter-up filter-x list-filter list-filter-plus trending-down trending-down-2 trending-down-3 trending-up trending-up-2
trending-up-3 trending-up-down chart-bar-popular vip vip-off premium-rights ease-in-out-control-points gift gift-off wrap-text
    ]],
    puzzle = [[
layout-cards binary-tree topology-star topology-ring network-off jigsaw-piece jigsaw-corner jigsaw-edge jigsaw-center piece-fit
piece-missing match-pair connect-line sequence-order arrange-tiles tile-swap cube-rotate cube-solve pyramid-shape pattern-copy
logic-gate-logic riddle-scroll enigma-box cipher-wheel decode-key encode-mask hint-coin clue-card solve-check answer-mark
brain-spark mind-flex idea-bulb-puzzle insight-flash reveal-eye hidden-door secret-passage quiz-timer trivia-card word-cross
letter-tile number-tile math-count calc-grid equation-balance formula-scale checkers-board tic-tac-grid sudoku-cell crossword-grid
wordsearch-line mahjong-tile solitaire-card memory-card concentration-pair slide-tile rubik-cube rotate-cube spin-wheel flip-card
mirror-reflect maze-path labyrinth-gate exit-door-puzzle entrance-gate prism-bend refract-light reflect-mirror color-match palette-mix
paint-fill draw-trace escape-timer move-counter step-path undo-arrow-puzzle redo-arrow-puzzle reset-loop shuffle-cards star-rating-complete
progress-ring level-door stage-flag chapter-book act-curtain scene-clap room-key master-key-puzzle combination-dial vault-dial
wire-connect plug-socket-puzzle battery-slot power-flow switch-lever valve-turn gear-mesh cog-engage contraption-build gadget-invent
mechanism-gear physics-balance weight-scale-puzzle beam-plank bridge-support structure-tower stack-blocks topple-domino dot-line node-link
flow-pipe pipe-connect water-flow-puzzle liquid-fill funnel-pour bubble-rise spark-connect bolt-circuit-puzzle charge-battery-puzzle compass-point-puzzle
beacon-signal frequency-tune tone-note melody-sequence harmony-pair chord-stack rhythm-tap beat-line tempo-slider gear-train
gear-rack cam-shaft cam-lobe crank-arm crank-slider ratchet-pawl detent-click detent-ball spring-plunger spring-loaded
toggle-lever lever-arm push-rod pull-cord pull-chain hand-crank foot-pedal knee-lever ball-socket socket-joint
slip-ring pivot-point fulcrum-bar lever-class lever-load effort-arm resistance-arm torque-arm see-saw tilt-board
wobble-plank rocker-arm rocker-switch toggle-switch dip-switch slide-switch rotary-switch push-switch limit-switch float-switch
pressure-switch temp-switch proximity-switch reed-switch hall-sensor ir-sensor photo-cell light-gate beam-break trip-wire
trip-alarm alarm-trip trap-trigger trap-plate plate-trigger hidden-plate secret-lever hidden-switch false-wall fake-floor
trap-door pit-trap spike-trap dart-trap arrow-trap flame-jet steam-vent gas-vent water-jet crusher-block
stamper-block press-block hammer-block piston-pull piston-double piston-timed timing-belt timing-gear cam-timer clock-works
clockwork-gear clockwork-spring wind-up-key wind-up-toy puzzle-box box-in-box nested-box matryoshka stack-rings ring-tower
hanoi-tower peg-board peg-solitaire marble-run marble-track ball-run ramp-ball chute-ball funnel-ball domino-run
domino-curve domino-spiral domino-chain chain-reaction reaction-chain cascade-event cascade-chain link-chain link-loop loop-the-loop
loop-track spiral-track helix-track wave-track zigzag-track switch-track track-switch rail-switch junction-point fork-track
merge-track split-track cross-track turntable-track elevator-track lift-block teleport-pad portal-pad warp-pad gate-pad
launcher-pad bounce-pad jump-pad boost-pad speed-pad slow-pad stop-pad reverse-pad conveyor-speed conveyor-stop
conveyor-reverse conveyor-corner corner-belt curve-belt spiral-belt helix-belt water-wheel wheel-rotate wheel-spin gear-water
wind-mill mill-blade sail-spin turbine-spin solar-spin sun-tracker moon-dial-track star-align align-star constellation-connect
constellation-line pattern-match shape-match color-sequence sequence-memory memory-sequence repeat-pattern copy-pattern mirror-pattern rotate-pattern
flip-pattern scale-pattern slide-pattern shift-pattern swap-pattern sort-pattern group-pattern count-shapes count-dots count-stars
count-moons weigh-balance scale-compare measure-compare ruler-compare code-crack crack-code safe-crack lock-crack hint-lamp
lamp-hint tip-lamp clue-lamp reveal-card card-reveal flip-reveal unveil-box open-box unlock-box seal-box
wrap-box plug-connected plug-connected-x grid grid-2-x-2 grid-2-x-2-check grid-2-x-2-plus grid-2-x-2-x grid-2x2-check grid-2x2-plus
grid-2x2-x grid-3-x-3 grid-3x2 grid-pattern grid-scan layout-grid-remove barrier-block barrier-block-off cube-3d-sphere cube-3d-sphere-off
cube-off cube-plus cube-send cube-spark cube-unfolded meter-cube sphere sphere-off sphere-plus hexagonal-pyramid
hexagonal-pyramid-off hexagonal-pyramid-plus pyramid pyramid-off pyramid-plus shape shape-off logic-and logic-buffer logic-nand
logic-nor logic-not logic-or logic-xnor logic-xor circle-key rotate-ccw-key square-key earth-lock globe-lock
lock-bolt lock-cancel lock-check lock-code lock-cog lock-dollar lock-down lock-exclamation lock-heart lock-minus
lock-off lock-pause lock-pin lock-plus lock-question lock-share lock-square lock-star lock-up lock-x
    ]],
    social = [[
user-share mood-happy mood-smile mood-kid mood-boy mood-wink mood-wink-2 mood-tongue mood-tongue-wink mood-tongue-wink-2
mood-sing mood-nerd mood-smile-beam mood-surprised mood-up mood-plus mood-check mood-heart mood-spark mood-edit
mood-search mood-share mood-pin story-add story-view story-hide story-archive post-schedule post-draft post-publish
boost-post promote-post ad-social sponsored-post go-live-social room-open room-join room-leave room-lock room-moderate
streak-days streak-freeze streak-bonus friendship-day anniversary-social profile-visit poke-nudge wave-reply quote-reply react-custom
add-friend remove-friend report-user follow-user unfollow-user mutual-friends friend-request friend-accept friend-list best-friends
close-friends online-now away-status busy-status dnd-status invisible-mode mute-user unmute-user kick-member ban-member
promote-mod demote-mod owner-crown member-list group-chat chat-read chat-unread chat-reply chat-forward chat-pin
chat-archive chat-delete chat-search chat-filter chat-image chat-audio chat-gif chat-sticker chat-reaction love-react
haha-react wow-react sad-react angry-react clap-react fire-react event-rsvp event-calendar-social meet-up hangout-spot
voice-channel video-room screen-share-social watch-party listen-together co-watch duet-sing collab-play squad-up lobby-join
ready-check team-invite clan-recruit guild-apply raid-party pug-group mvp-vote vote-poll poll-result survey-social
quiz-social gift-send gift-receive tip-send donate-support subs-gift hype-train emote-spam wave-hello wave-bye
handshake-greet high-five fist-bump hug-react salute-gesture applause-clap heart-hands finger-heart peace-sign thumbs-up-social
thumbs-down-social ok-hand point-up point-down face-palm shrug-gesture nod-agree shake-head whisper-quiet shout-loud
speak-mic listen-ear mute-mic deafen-audio camera-on camera-off mic-on-social broadcast-live stream-start stream-end
viewer-count follower-count following-list profile-view profile-edit profile-badge avatar-frame name-tag bio-info status-message
custom-status activity-status presence-dot community-post community-board forum-thread forum-post topic-thread thread-lock topic-pin
qna-thread help-thread calendar-user circle-user circle-user-round file-user message-circle-user message-user replace-user square-user
square-user-round user user-2 user-bolt user-cancel user-check user-check-2 user-circle user-circle-2 user-code
user-cog user-cog-2 user-down user-edit user-exclamation user-heart user-hexagon user-lock user-minus user-minus-2
user-off user-pause user-pen user-pentagon user-pin user-plus user-question user-round-check user-round-cog user-round-minus
user-round-pen user-round-plus user-round-x user-screen user-square user-square-2 user-square-rounded user-star user-up user-x
users-2 users-round friends friends-off group building-community arrows-join arrows-join-2 join-round join-straight
file-report message-report report report-analytics report-medical report-off ad-circle ad-circle-off alert-circle alert-circle-off
arrow-down-circle arrow-down-left-circle arrow-down-left-from-circle arrow-down-right-circle arrow-down-right-from-circle arrow-left-circle arrow-right-circle arrow-up-circle arrow-up-left-circle arrow-up-left-from-circle
arrow-up-right-circle arrow-up-right-from-circle check-circle check-circle-2 chevron-down-circle chevron-left-circle chevron-right-circle chevron-up-circle circle circle-alert
circle-arrow-down circle-arrow-down-left circle-arrow-down-right circle-arrow-left circle-arrow-out-down-left circle-arrow-out-down-right circle-arrow-out-up-left circle-arrow-out-up-right circle-arrow-right circle-arrow-up
circle-arrow-up-left circle-arrow-up-right circle-caret-down circle-caret-left circle-caret-right circle-caret-up circle-check circle-check-big circle-chevron-down circle-chevron-left
circle-chevron-right circle-chevron-up circle-chevrons-down circle-chevrons-left circle-chevrons-right circle-chevrons-up circle-dashed circle-dashed-check circle-dashed-letter-a circle-dashed-letter-b
circle-dashed-letter-c circle-dashed-letter-d circle-dashed-letter-e circle-dashed-letter-f circle-dashed-letter-g circle-dashed-letter-h circle-dashed-letter-i circle-dashed-letter-j circle-dashed-letter-k circle-dashed-letter-l
circle-dashed-letter-m circle-dashed-letter-n circle-dashed-letter-o circle-dashed-letter-p circle-dashed-letter-q circle-dashed-letter-r circle-dashed-letter-s circle-dashed-letter-t circle-dashed-letter-u circle-dashed-letter-v
circle-dashed-letter-w circle-dashed-letter-x circle-dashed-letter-y circle-dashed-letter-z circle-dashed-minus circle-dashed-number-0 circle-dashed-number-1 circle-dashed-number-2 circle-dashed-number-3 circle-dashed-number-4
circle-dashed-number-5 circle-dashed-number-6 circle-dashed-number-7 circle-dashed-number-8 circle-dashed-number-9 circle-dashed-percentage circle-dashed-plus circle-dashed-x circle-divide circle-dollar-sign
circle-dot circle-dot-dashed circle-dotted circle-dotted-letter-a circle-dotted-letter-b circle-dotted-letter-c circle-dotted-letter-d circle-dotted-letter-e circle-dotted-letter-f circle-dotted-letter-g
circle-dotted-letter-h circle-dotted-letter-i circle-dotted-letter-j circle-dotted-letter-k circle-dotted-letter-l circle-dotted-letter-m circle-dotted-letter-n circle-dotted-letter-o circle-dotted-letter-p circle-dotted-letter-q
circle-dotted-letter-r circle-dotted-letter-s circle-dotted-letter-t circle-dotted-letter-u circle-dotted-letter-v circle-dotted-letter-w circle-dotted-letter-x circle-dotted-letter-y circle-dotted-letter-z circle-ellipsis
circle-equal circle-fading-arrow-up circle-fading-plus circle-half circle-half-2 circle-half-vertical circle-help circle-letter-a circle-letter-b circle-letter-c
circle-letter-d circle-letter-e circle-letter-f circle-letter-g circle-letter-h circle-letter-i circle-letter-j circle-letter-k circle-letter-l circle-letter-m
circle-letter-n circle-letter-o circle-letter-p circle-letter-q circle-letter-r circle-letter-s circle-letter-t circle-letter-u circle-letter-v circle-letter-w
    ]],
    music = [[
music music-2 music-3 music-4 music-bolt music-cancel music-check music-code music-cog music-dollar
music-down music-exclamation music-heart music-minus music-off music-pause music-pin music-plus music-question music-share
music-star music-up music-x guitar guitar-pick piano keyboard-music drum microphone microphone-2
microphone-2-off microphone-off headphones headphones-off headphone-off speakerphone device-audio-tape file-music file-audio file-audio-2
list-music book-headphones vinyl disc disc-2 album playlist radio volume volume-2
volume-3 volume-off wave-sine wave-square violin-bow trumpet-horn sax-body harp-strings flute-pipe banjo-body
accordion-bellows tambourine-loop maracas-shake cymbal-crash hi-hat drum-kit drum-stick snare-drum bass-drum tom-drum
conga-drum bongo-pair timpani-drum xylophone-keys glockenspiel triangle-inst cowbell shaker-egg castanets kazoo-pipe
harmonica-blues recorder-flute clarinet-reed oboe-reed bassoon-pipe tuba-horn trombone-slide french-horn cornet-valve ukulele-small
mandolin-round banjo-round sitar-long lute-old lyre-greek zither-box dulcimer-hammer bagpipes-celtic pan-flute ocarina-blue
didgeridoo-pole theremin-wave synthesizer-keys turntable-dj mixer-deck fader-slide crossfader-dj cue-button jog-wheel vinyl-scratch
needle-arm tonearm-arm slipmat-dj headphone-cue studio-monitor subwoofer-box tweeter-horn woofer-cone speaker-stack pa-system
mic-stand condenser-mic dynamic-mic ribbon-mic lav-mic headset-mic pop-filter shock-mount xlr-cable trs-cable
midi-keyboard pad-controller fader-mixer eq-band low-shelf high-shelf peaking-filter notch-filter compressor-gain limiter-ceiling
gate-threshold reverb-wet delay-echo chorus-effect flanger-sweep phaser-shift distortion-drive overdrive-crunch lo-fi-filter bit-crusher
vocoder-robot autotune-pitch harmonizer-octave metronome-click tuning-fork pitch-pipe capo-clamp slide-tube picks-pack string-set
fret-wire sheet-music lyric-sheet chord-chart tab-notation staff-lines clef-mark time-signature key-signature tempo-mark
fermata-hold crescendo-mark decrescendo-mark song-write demo-track demo-tape mixtape-release ep-release lp-release single-release
album-cover-music track-list track-number track-length play-count skip-count like-track save-track share-track artist-page
tour-date venue-map ticket-music backstage-pass soundcheck-time linecheck-mic setlist-board encore-call crowd-cheer stage-light
spotlight-beam laser-show pyro-hit fog-machine confetti-blast open-mic jam-session freestyle-rap beatbox-loop cappella-group
choir-practice vocal-warm scale-practice sight-read ear-train perfect-pitch relative-pitch interval-drill chord-drill scale-run
arpeggio-run song-key key-change modulate-key transpose-note harmonize-part duet-part backing-vocal lead-vocal count-in
downbeat-upbeat syncopation-pattern groove-lock swing-feel straight-feel half-time-feel double-time-feel bar-line measure-count bar-count
phrase-loop intro-bar verse-part chorus-part bridge-part outro-fade hook-line riff-line lick-line riff-repeat
solo-section solo-take take-one take-two master-track stem-track bus-track aux-track send-return insert-fx
parallel-comp sidechain-duck ducking-gain deesser-fix exciter-add saturator-warm clipper-soft normalize-loud loudness-target spotify-tag
playlist-add playlist-sort radio-edit clean-edit explicit-tag intro-cut fade-edit loop-edit bpm-match key-match
bpm-detector key-detector beat-grid warp-mark sample-slice chop-beat flip-sample reverse-sample stretch-time pitch-shift
formant-keep gain-stage gain-staging unity-gain headroom-peak noise-floor hum-buzz hiss-reduce click-remove bass-clef
treble-clef alto-clef tenor-clef percussion-clef note-whole note-half note-quarter note-eighth note-sixteenth rest-whole
rest-half rest-quarter rest-eighth dot-note tie-note slur-mark octave-mark ledger-line beam-note flag-note
accent-note staccato-mark tenuto-mark breath-mark caesura-mark glissando-line vibrato-mark tremolo-mark turn-ornament mordent-ornament
trill-mark arpeggio-mark mini-speaker micro-speaker nano-note tiny-note note-spark note-bolt note-star note-heart
micro-music mini-music genre-pop genre-rock genre-jazz genre-classical genre-hiphop genre-edm genre-lofi genre-funk
genre-soul genre-reggae genre-country genre-metal genre-punk genre-folk genre-blues genre-rnb genre-latin genre-afro
genre-kpop genre-jpop genre-techno genre-house mic mic-2 mic-vocal device-speaker device-speaker-off monitor-speaker
speaker radio-off radio-receiver playlist-off playlist-x note note-off notes notes-off disc-3
disc-album disc-off album-off clock-record stack-pop stereo-glasses arrow-loop-left arrow-loop-left-2 arrow-loop-right arrow-loop-right-2
calendar-repeat repeat repeat-1 repeat-2 repeat-off repeat-once arrows-shuffle arrows-shuffle-2 shuffle arrow-wave-left-down
    ]],
    adventure = [[
map-2 sunrise sunset-2 trail-marker path-signpost fork-path crossroad-sign summit-flag basecamp-tent canteen-flask
trek-pole hike-boot nature-leaf wilderness-pine expedition-pack survival-kit outdoor-stove wilderness-map terrain-hike treasure-relic
artifact-ruins temple-ruins shrine-gate monument-stone statue-ancient ancient-tomb lost-city hidden-valley secret-cave mystery-island
legend-scroll myth-rune lore-stone expedition-log jungle-vine desert-dune island-palm beach-coast cliff-edge canyon-rim
valley-view lake-ferry waterfall-fall glacier-ice volcano-crater cave-mouth cavern-depth swamp-bog meadow-bloom field-wheat
grove-tree ancient-bridge rope-bridge suspension-bridge carabiner-clip climb-rope piton-hammer chalk-bag boulder-problem crag-wall
ledge-rest rappel-descend via-ferrata zipline-cross canopy-tour raft-paddle kayak-paddle canoe-row oar-paddle life-jacket
dry-bag river-rapids lake-calm sea-kayak coastal-tide tide-chart reef-snorkel monsoon-rain jungle-humid savanna-hot
tundra-cold taiga-snow steppe-grass plateau-high mesa-flat mesa-land butte-rock dune-walk oasis-palm mirage-view
caravan-route camel-trek dune-bash expedition-team guide-local native-guide porter-crew mule-train pack-llama supply-cache-adventure
cache-hidden cache-found treasure-hunt treasure-map-adventure x-mark dig-site brush-clear machete-cut vine-cut torch-light
flare-signal signal-mirror whistle-signal radio-adventure sat-phone bearing-set azimuth-read declination-set altimeter-baro barometer-read
hygrometer-check thermometer-camp wind-meter-camp rain-gauge sun-dial-camp star-nav moon-nav cloud-read weather-lore storm-watch
lightning-watch frost-morning first-aid-adventure blister-kit snake-bite-kit bug-spray sun-screen-camp water-purify boil-water water-collect
rain-catch food-ration trail-mix jerky-pack can-opener-camp grill-grate skewer-camp foil-meal dutch-oven coffee-perk
tea-brew kettle-camp mug-camp dish-wash soap-biodegr towel-camp trash-carry leave-no-trace perm-permit fee-pay
trail-register sign-in-camp day-pass group-permit camp-site-book site-number pad-site fire-ring bear-bag food-hang
bear-canister critter-proof mouse-guard tent-strap guy-line stake-tent pole-repair fabric-patch seam-seal rain-fly
footprint-ground vestibule-door mesh-panel bug-net shade-tarp rain-poncho wind-shell layer-base layer-mid layer-shell
glove-liner sock-liner boot-gaiter pant-convert jacket-packable hat-wide buff-neck glove-touch glasses-sun glasses-safety
helmet-climb-adventure headlamp-red lamp-lantern battery-spare fuel-canister stove-lite pot-grip spork-cut knife-multi saw-fold
axe-hatch-adventure mallet-stake hammer-stake crowbar-mini digi-multi usb-solar power-cell-camp map-case compass-case gps-handheld
radio-hand cell-signal sat-text emergency-beacon rescue-call whistle-emergency mirror-signal dye-marker bivy-sack hammock-camp
rope-hammock cot-camp pad-sleep pillow-camp blanket-wool liner-silk bag-warm bag-cold bag-summer temp-rate
comfort-rate limit-rate extreme-rate expedition-team-adventure scout-ahead trail-blaze blaze-mark trail-marker-post path-marker cairn-stack
cairn-waymark quest-giver quest-start quest-turn quest-done quest-fail quest-retry quest-chain quest-line quest-mark
main-quest sub-quest hidden-quest bonus-quest timed-quest repeat-quest unlock-quest secret-quest epic-quest rare-quest
common-quest daily-board weekly-board event-board season-board battle-board clan-board war-board raid-board boss-board
hunt-board map-board sign-post-adventure map-legends scale-bar north-arrow grid-ref coordinate-read gps-mark altitude-read
elevation-gain elevation-loss grade-slope contour-read terrain-read vista-point lookout-point photo-point panorama-view viewpoint-rest
bench-rest shade-rest water-rest food-rest sleep-rest wake-rest pack-up pack-down camp-break tent-up
tent-down fire-up fire-out ash-out wood-gather kindling-split log-split axe-sharpen knife-sharpen tool-clean
gear-dry boot-dry sock-dry jacket-dry map-dry bag-dry rope-dry tent-dry boot-clean boot-repair
sole-fix lace-fix buckle-fix strap-fix clip-fix zip-fix pole-fix tip-fix gear-check map-fold
tent-pitch stove-boot flame-check ember-out map-bolt map-cancel map-check map-code map-cog map-down
map-east map-exclamation map-heart map-minus map-north map-off map-pause map-pin-2 map-pin-bolt map-pin-cancel
map-pin-check map-pin-check-inside map-pin-code map-pin-cog map-pin-down map-pin-exclamation map-pin-house map-pin-minus map-pin-minus-inside map-pin-off
map-pin-pause map-pin-pen map-pin-pin map-pin-plus map-pin-plus-inside map-pin-question map-pin-share map-pin-star map-pin-up map-pin-x
map-pin-x-inside map-pinned map-pins map-plus map-question map-share map-south map-star map-up map-west
map-x compass-off landmark beach beach-off cliff-jumping volcano tent-off tent-tree backpack-off
    ]],
}

local M = {List = {}}
local index = {}
local ORDER = {"fantasy", "scifi", "vehicle", "game", "horror", "sport", "mini", "rpg", "simulation", "sandbox", "tycoon", "shooter", "marketplace", "puzzle", "social", "music", "adventure"}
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
    local path = FOLDER .. "/v" .. (SHEETV[file] or VERSION) .. "_" .. file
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

-- cek icon ada atau nggak: Icons.has("sword") / Icons.has("tycoon/trend-up")
function M.has(name)
    return index[name] ~= nil
end

-- cari icon by kata kunci (substring). return list "genre/nama"
function M.search(keyword)
    keyword = tostring(keyword):lower()
    local out = {}
    for _, full in ipairs(M.List) do
        if full:find(keyword, 1, true) then table.insert(out, full) end
    end
    return out
end

-- semua icon satu genre: Icons.genre("scifi")
function M.genre(pack)
    local out, prefix = {}, pack .. "/"
    for _, full in ipairs(M.List) do
        if full:sub(1, #prefix) == prefix then table.insert(out, full) end
    end
    return out
end

-- unduh semua sheet di awal biar icon langsung muncul (opsional). pack boleh nil = semua genre
function M.preload(pack)
    for _, p in ipairs(ORDER) do
        if not pack or p == pack then
            local count = 0
            for _ in PACKS[p]:gmatch("%S+") do count = count + 1 end
            for n = 1, math.ceil(count / 100) do pcall(sheet, p .. n .. ".png") end
        end
    end
end

return M
