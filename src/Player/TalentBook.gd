extends RefCounted
class_name TalentBook
## What every job can learn: three specializations each, in the order of its emblems (Job.emblem).
##
## A specialization is seven talents: [id, name, icon, ranks, text, effects per rank]
##   0: the root    1, 2, 3: left, middle, right above it    4, 5: left, right    6: the top talent
## The top talent changes the job's special move or attack; a hero can only ever hold one of the three.
## "about", "best" and "top" say what it is for, where it shines and what its top talent does.
## Effects are plain numbers that add up over all talents (TalentComponent.fx); FX says what each one does.

const FX := {
	# Plain numbers, used by PlayerBase.compute_stats
	"att": "his main stat (Attributes)", "def": "", "spd": "", "agility": "", "vit": "", "spirit": "",
	"max_mp": "size of the bar", "hp_pct": "", "flat_hp": "", "damage": "share of all damage", "crit": "", "crit_damage": "",
	"tempo": "attack speed", "reach": "reach of blows and range of shots", "potions": "", "regen": "stamina regeneration",
	"roll_cost": "stamina saved per escape", "roll_cooldown": "seconds saved per escape", "gold": "", "exp": "",
	"block_arc": "degrees", "block": "share of blocked damage", "block_cost": "share of stamina saved while blocking",
	# Damage in certain moments
	"execute": "against foes below 40% health", "first_strike": "against foes above 80% health", "far": "against foes further than 110 px",
	"low_fury": "at the brink of death, less the healthier he is", "vs_weak": "against foes that bleed, burn, are poisoned, slowed or held",
	# What a hit does besides
	"dot": "share of the hit again over 3 seconds", "chill": "slows for 2 seconds", "chain": "share of the hit that jumps to another foe",
	"hold_chance": "holds the foe for 0.8 seconds", "lifesteal": "", "twin": "chance for a second shot at half strength", "pierce": "foes a shot passes through",
	# Kills, crits, the bar that builds up
	"kill_heal": "share of max health", "kill_tempo": "seconds of frenzy", "kill_bar": "", "kill_burst": "explosion, share of a hit", "crit_bar": "",
	"bar_gain": "", "pain_gain": "rage from being hurt",
	# Defence and the escape of his job (Escape)
	"evade": "", "tough": "", "tough_low": "below half health", "thorns": "", "parry_wave": "", "parry_empower": "", "undying": "",
	"roll_slam": "a roll ends in a slam, a tackle hurts whoever it runs into", "roll_tempo": "seconds of frenzy",
	# The special move
	"special_cost": "share saved", "special_power": "", "special_size": "",
	# Top talents
	"cyclone": "", "aegis": "", "banner": "", "charge": "1 arrow, 2 fireball", "roots": "", "thorn_rain": "", "red_harvest": "", "shade": "", "knife_fan": "",
	"dual_wield": "", "aftershock": "", "leap": "", "seeking_souls": "", "raise_dead": "", "plague": "", "deep_freeze": "", "tempest": "",
}

const BOOK := {
	"Warrior": [
		{"name": "Berserker", "subtitle": "Steel & Storm", 
			"about": "All-out attack. Kills faster than any other Warrior.",
			"best": "Damage, critical hits and attack speed. Hits wounded foes even harder.",
			"top": "Whirlwind keeps spinning around you, and every further cast makes it stronger.",
			"color": Color(0.76, 0.27, 0.20), "talents": [
			["iron_might", "Iron Might", "SWORD 4", 5, "+7% damage and +2 Strength per rank.", {"damage": 0.07, "att": 2}],
			["keen_edge", "Keen Edge", "DAGGER 7", 3, "+5% critical chance and +15% critical damage per rank.", {"crit": 0.05, "crit_damage": 0.15}],
			["battle_tempo", "Battle Tempo", "SWORD 7", 3, "+8% attack speed and +2 Agility per rank.", {"tempo": 0.08, "agility": 2}],
			["sweeping_blade", "Sweeping Blade", "AXE 5", 3, "+12% reach and knockback per rank.", {"reach": 0.12}],
			["executioner", "Executioner", "AXE 9", 3, "+15% damage per rank to enemies below 40% health.", {"execute": 0.15}],
			["cyclone_training", "Cyclone Training", "AXE 10", 3, "Whirlwind costs 12% less and hits 12% harder per rank.", {"special_cost": 0.12, "special_power": 0.12}],
			["endless_cyclone", "Endless Cyclone", "SWORD 9", 1, "Whirlwind keeps spinning around you for 2.5 seconds after the cast, while you fight on. Cast it again before it dies down and it grows stronger, wider and longer, up to four times.", {"cyclone": 1}]]},
		{"name": "Vanguard", "subtitle": "Shield & Parry", 
			"about": "The safest of all, but slow to kill.",
			"best": "Blocking, parrying and armor. Whoever strikes you gets hurt as well.",
			"top": "Whirlwind sweeps shots out of the air, then wards you on all sides.",
			"color": Color(0.22, 0.45, 0.78), "talents": [
			["shield_wall", "Ironclad Bulwark", "SHIELD 3", 5, "+3 DEF, +7% damage and 5% more damage blocked per rank.", {"def": 3, "block": 0.05, "damage": 0.07}],
			["riposte", "Sword Parry", "SHIELD 1", 3, "A timed parry sends out a shockwave for 75% more damage per rank.", {"parry_wave": 0.75}],
			["stalwart_guard", "Stalwart Guard", "ARMOR 4", 3, "Per rank your guard covers 30° more (120° to start with) and costs 20% less stamina. +20 health.", {"block_arc": 30, "block_cost": 0.20, "flat_hp": 20}],
			["spiked_mail", "Spiked Mail", "HELMET 3", 3, "Whoever hits you takes 12 damage plus half your DEF per rank.", {"thorns": 1}],
			["shield_slam", "Shield Slam", "HAMMER 6", 3, "After a parry your next blow hits 50% harder per rank.", {"parry_empower": 0.50}],
			["unbreakable", "Unbreakable", "SHIELD 5", 3, "Take 8% less damage per rank while below half health.", {"tough_low": 0.08}],
			["aegis_of_kings", "Aegis of the Realm", "HELMET 5", 1, "Whirlwind sweeps every enemy shot near you out of the air and leaves a ward for 4 seconds: hits from any side are blocked without raising your shield. Your raised guard covers every direction.", {"aegis": 1, "block_arc": 240}]]},
		{"name": "Warlord", "subtitle": "Vigor & Command", 
			"about": "Tough and tireless, made for long fights.",
			"best": "Health, stamina, speed and stronger potions. Finds more gold and learns faster.",
			"top": "Whirlwind plants a banner. Near it you hit much harder and heal.",
			"color": Color(0.20, 0.62, 0.36), "talents": [
			["vital_blood", "Vitality of the Bear", "POTION 1", 5, "+7% health, +2 Vitality and +8% damage per rank.", {"hp_pct": 0.07, "vit": 2, "damage": 0.08}],
			["battle_breathing", "Battle Breathing", "SCROLL 3", 3, "+20% stamina regeneration, +12 stamina and +5% damage per rank.", {"regen": 0.20, "max_mp": 12, "damage": 0.05}],
			["fleet_footwork", "Fleet Footwork", "FOOTWEAR 5", 3, "+2 Speed per rank, and a roll costs 5 less stamina.", {"spd": 2, "roll_cost": 5}],
			["field_alchemy", "Field Alchemy", "POTION 6", 3, "Potions restore 18% more per rank.", {"potions": 0.18}],
			["crushing_roll", "Crushing Roll", "HAMMER 9", 3, "Your roll ends in a slam for 90% damage per rank.", {"roll_slam": 0.90}],
			["spoils_of_war", "Spoils of War", "RING 4", 3, "+15% gold and +12% experience per rank.", {"gold": 0.15, "exp": 0.12}],
			["war_banner", "War Banner", "STONE 5", 1, "Whirlwind plants your banner for 8 seconds. Near it you deal 50% more damage, and 3% of your health comes back every second.", {"banner": 1}]]}],
	"Druid": [
		{"name": "Hunter", "subtitle": "Aim & Distance", 
			"about": "A sharpshooter. The further away the foe, the better.",
			"best": "Damage, critical hits, attack speed and range. Arrows pass through foes.",
			"top": "Hold the attack to draw the bow to its limit, for one mighty shot.",
			"color": Color(0.74, 0.46, 0.22), "talents": [
			["true_aim", "True Aim", "BOW 3", 5, "+7% damage and +1 Agility per rank.", {"damage": 0.07, "agility": 1}],
			["eagle_eye", "Eagle Eye", "STONE 8", 3, "+5% critical chance and +15% critical damage per rank.", {"crit": 0.05, "crit_damage": 0.15}],
			["quick_draw", "Quick Draw", "BOW 6", 3, "+8% attack speed per rank.", {"tempo": 0.08}],
			["long_shot", "Long Shot", "BOW 10", 3, "+10% range per rank, and +8% damage to enemies far from you.", {"reach": 0.10, "far": 0.08}],
			["last_arrow", "Finishing Shot", "DAGGER 10", 3, "+15% damage per rank to enemies below 40% health.", {"execute": 0.15}],
			["broadheads", "Broadheads", "BOW 5", 2, "Your arrows pass through one more enemy per rank.", {"pierce": 1}],
			["heartseeker", "Heartseeker", "BOW 8", 1, "Hold the attack to draw your bow to the limit, let go to shoot. A full draw hits more than four times as hard and flies through everything in its way.", {"charge": 1}]]},
		{"name": "Thornwarden", "subtitle": "Bark & Bramble", 
			"about": "The toughest Druid. Wears foes down and keeps them where they are.",
			"best": "Armor, bleeding and slowed foes. Whoever strikes you gets hurt as well.",
			"top": "Thorn Volley also flies in every other direction, and roots those it hits.",
			"color": Color(0.45, 0.42, 0.30), "talents": [
			["oakskin", "Oakskin", "ARMOR 10", 5, "+3 DEF and +3% health per rank.", {"def": 3, "hp_pct": 0.03}],
			["barbed_arrows", "Barbed Arrows", "DAGGER 4", 3, "Enemies you hit bleed for another 8% of the damage per rank.", {"dot": 0.08}],
			["clinging_vines", "Clinging Vines", "STONE 7", 3, "Your hits slow enemies by 12% per rank for 2 seconds.", {"chill": 0.12}],
			["bramble_mail", "Bramble Mail", "RING 3", 3, "Whoever hits you takes 12 damage plus half your DEF per rank.", {"thorns": 1}],
			["hardened_bark", "Hardened Bark", "SHIELD 10", 3, "Take 4% less damage per rank.", {"tough": 0.04}],
			["overgrowth", "Overgrowth", "MAGIC STAFF 9", 3, "Thorn Volley costs 12% less and hits 15% harder per rank.", {"special_cost": 0.12, "special_power": 0.15}],
			["grasping_roots", "Grasping Roots", "SCROLL 10", 1, "Thorn Volley flies in every direction, and roots hold every enemy it hits for 1.5 seconds.", {"roots": 1}]]},
		{"name": "Wildrunner", "subtitle": "Hoof & Wind", 
			"about": "Never stands still, and never runs out of breath.",
			"best": "Speed, health and stamina. Heals with every kill, and shoots faster after a leap.",
			"top": "Thorns keep raining down where you aimed your Thorn Volley.",
			"color": Color(0.22, 0.60, 0.30), "talents": [
			["heart_of_the_wild", "Heart of the Wild", "POTION 3", 5, "+5% health, +2 Vitality and +4% damage per rank.", {"hp_pct": 0.05, "vit": 2, "damage": 0.04}],
			["forest_breath", "Forest Breath", "MAGIC BOOK 7", 3, "+20% stamina regeneration and +12 stamina per rank.", {"regen": 0.20, "max_mp": 12}],
			["fleet_hooves", "Fleet Hooves", "FOOTWEAR 8", 3, "+2 Speed per rank, and a leap costs 5 less stamina.", {"spd": 2, "roll_cost": 5}],
			["split_arrow", "Split Arrow", "BOW 1", 3, "20% chance per rank to loose a second arrow at half strength.", {"twin": 0.20}],
			["wild_mending", "Wild Mending", "POTION 4", 3, "Every kill heals you by 2% of your health per rank.", {"kill_heal": 0.02}],
			["stampede", "Stampede", "FOOTWEAR 5", 3, "After a leap you move and shoot 25% faster for 1 second per rank.", {"roll_tempo": 1.0}],
			["rain_of_thorns", "Rain of Thorns", "STONE 5", 1, "After Thorn Volley, thorns keep raining down for 3 seconds where you aimed.", {"thorn_rain": 1}]]}],
	"Assassin": [
		{"name": "Bloodletter", "subtitle": "Blood & Backstabs", 
			"about": "One foe at a time, one huge backstab after another.",
			"best": "Critical hits, bleeding wounds, and a stronger, cheaper Shadow Step.",
			"top": "If Shadow Step kills, you can step again at once, for free.",
			"color": Color(0.72, 0.14, 0.18), "talents": [
			["cold_steel", "Cold Steel", "DAGGER 3", 5, "+6% damage and +2 Dexterity per rank.", {"damage": 0.06, "att": 2}],
			["vital_points", "Vital Points", "DAGGER 7", 3, "+3% critical chance and +12% critical damage per rank.", {"crit": 0.03, "crit_damage": 0.12}],
			["thirsting_blades", "Thirsting Blades", "POTION 6", 3, "Your hits build 10% more bloodlust per rank.", {"bar_gain": 0.10}],
			["open_wounds", "Open Wounds", "DAGGER 4", 3, "Enemies you hit bleed for another 6% of the damage per rank.", {"dot": 0.06}],
			["cutting_throats", "No Mercy", "AXE 9", 3, "+12% damage per rank to enemies below 40% health.", {"execute": 0.12}],
			["knife_in_the_back", "Knife in the Back", "DAGGER 9", 3, "Shadow Step costs 5% less bloodlust and hits 10% harder per rank.", {"special_cost": 0.05, "special_power": 0.10}],
			["red_harvest", "Red Harvest", "STONE 2", 1, "If Shadow Step kills, all the bloodlust it cost comes back and you can step again at once.", {"red_harvest": 1}]]},
		{"name": "Phantom", "subtitle": "Shadow & Deceit", 
			"about": "Hard to hit, and gone before they strike back.",
			"best": "Dodging, speed and vanishing often. Hits hardest when the foe is still unhurt.",
			"top": "Shadow Step leaves your shade behind, which throws daggers for you.",
			"color": Color(0.38, 0.40, 0.62), "talents": [
			["shadow_skin", "Shadow Skin", "ARMOR 7", 5, "3% chance per rank that a hit misses you. +1 Speed and +7% damage.", {"evade": 0.03, "spd": 1, "damage": 0.07}],
			["smoke_step", "Smoke Step", "FOOTWEAR 6", 3, "You can vanish again 0.2 seconds sooner per rank.", {"roll_cooldown": 0.2}],
			["first_blood", "First Blood", "SWORD 5", 3, "+20% damage per rank to enemies above 80% health.", {"first_strike": 0.20}],
			["night_rush", "Night Rush", "FOOTWEAR 7", 3, "After you vanish you move and throw 25% faster for 1 second per rank.", {"roll_tempo": 1.0}],
			["blur", "Blur", "HELMET 4", 3, "Take 8% less damage per rank while below half health.", {"tough_low": 0.08}],
			["long_shadows", "Long Shadows", "SCROLL 7", 3, "Shadow Step reaches 15% further per rank.", {"special_size": 0.15}],
			["twin_shade", "Twin Shade", "STONE 4", 1, "Shadow Step leaves your shade behind. For 4 seconds it throws daggers at whoever is closest.", {"shade": 1}]]},
		{"name": "Cutthroat", "subtitle": "Tricks & Gold", 
			"about": "Fast hands and dirty tricks, best against groups.",
			"best": "Attack speed, extra daggers, and hits that jump to the next foe. Finds more gold.",
			"top": "Shadow Step cuts everyone around you and throws a ring of daggers.",
			"color": Color(0.70, 0.55, 0.24), "talents": [
			["quick_hands", "Quick Hands", "DAGGER 1", 5, "+4% attack speed and +2 Agility per rank.", {"tempo": 0.04, "agility": 2}],
			["two_at_once", "Two at Once", "DAGGER 10", 3, "15% chance per rank to throw a second dagger at half strength.", {"twin": 0.15}],
			["balanced_blades", "Balanced Blades", "DAGGER 5", 3, "+12% range per rank.", {"reach": 0.12}],
			["pickpocket", "Pickpocket", "RING 5", 3, "+20% gold per rank.", {"gold": 0.20}],
			["ricochet", "Ricochet", "STONE 9", 3, "20% of each hit per rank jumps to another enemy nearby.", {"chain": 0.20}],
			["crippling_cuts", "Crippling Cuts", "POTION 4", 3, "Your hits slow enemies by 10% per rank, and you deal 5% more damage to weakened ones.", {"chill": 0.10, "vs_weak": 0.05}],
			["fan_of_knives", "Fan of Knives", "SWORD 10", 1, "Shadow Step also cuts everyone around you, and throws a ring of 14 daggers.", {"knife_fan": 1}]]}],
	"Barbarian": [
		{"name": "Berserker", "subtitle": "Rage & Slaughter", 
			"about": "The closer to death, the harder the blows.",
			"best": "Damage, critical hits, attack speed and rage. Heals by hurting others.",
			"top": "Wield a weapon in each hand, but without blocking: you can only parry.",
			"color": Color(0.80, 0.26, 0.14), "talents": [
			["brutal_might", "Brutal Might", "HAMMER 3", 5, "+7% damage and +2 Strength per rank.", {"damage": 0.07, "att": 2}],
			["savage_blows", "Savage Blows", "AXE 5", 3, "+4% critical chance and +20% critical damage per rank.", {"crit": 0.04, "crit_damage": 0.20}],
			["boiling_blood", "Boiling Blood", "POTION 6", 3, "Your blows build 15% more rage per rank.", {"bar_gain": 0.15}],
			["battle_frenzy", "Battle Frenzy", "FOOTWEAR 9", 3, "+8% attack speed per rank.", {"tempo": 0.08}],
			["bloodthirst", "Bloodthirst", "STONE 6", 3, "1.5% of your damage per rank comes back as health.", {"lifesteal": 0.015}],
			["red_haze", "Red Haze", "HELMET 7", 3, "The lower your health, the harder you hit: up to +15% damage per rank.", {"low_fury": 0.15}],
			["wrath_and_fury", "Wrath and Fury", "AXE 7", 1, "Wield a one-handed weapon in each hand. You strike 25% faster and 20% harder with them, but can only parry, not block.", {"dual_wield": 1}]]},
		{"name": "Ironhide", "subtitle": "Scars & Stone", 
			"about": "Takes the worst beating, and turns it into rage.",
			"best": "Health, armor and a stronger Earth Shaker. Survives a deadly blow once a minute.",
			"top": "Earth Shaker sends out two more shockwaves that stun.",
			"color": Color(0.58, 0.42, 0.24), "talents": [
			["thick_hide", "Thick Hide", "ARMOR 1", 5, "+5% health, +2 DEF and +3% damage per rank.", {"hp_pct": 0.05, "def": 2, "damage": 0.03}],
			["scar_tissue", "Scar Tissue", "ARMOR 5", 3, "Take 4% less damage per rank.", {"tough": 0.04}],
			["fueled_by_pain", "Fueled by Pain", "STONE 6", 3, "Being hurt builds 50% more rage per rank.", {"pain_gain": 0.50}],
			["spiked_hide", "Spiked Hide", "HELMET 3", 3, "Whoever hits you takes 12 damage plus half your DEF per rank.", {"thorns": 1}],
			["too_angry_to_die", "Too Angry to Die", "HELMET 8", 1, "A blow that would kill you leaves you with 35% health instead, once a minute.", {"undying": 1}],
			["quake", "Quake", "HAMMER 7", 3, "Earth Shaker hits 15% harder and reaches 10% further per rank.", {"special_power": 0.15, "special_size": 0.10}],
			["mountains_wrath", "Mountain's Wrath", "HAMMER 9", 1, "Earth Shaker sends out two more shockwaves, each wider than the last. They stun everyone they reach for a second.", {"aftershock": 1}]]},
		{"name": "Wolfheart", "subtitle": "Hunt & Pounce", 
			"about": "Leaps from kill to kill, and grows stronger with each.",
			"best": "Speed, health and reach. Kills give back health and rage, and make you faster.",
			"top": "Earth Shaker becomes a leap to where you aim, out of harm's way.",
			"color": Color(0.30, 0.48, 0.66), "talents": [
			["wolf_blood", "Wolf Blood", "POTION 2", 5, "+1 Speed, +2 Vitality and +7% damage per rank.", {"spd": 1, "vit": 2, "damage": 0.07}],
			["scent_of_prey", "Scent of Prey", "FOOTWEAR 1", 3, "After a kill you move and strike 25% faster for 1.5 seconds per rank.", {"kill_tempo": 1.5}],
			["long_fangs", "Long Fangs", "SWORD 8", 3, "+10% reach and knockback per rank.", {"reach": 0.10}],
			["howl", "Howl", "SCROLL 4", 3, "Every kill gives 6 rage per rank.", {"kill_bar": 6}],
			["crushing_roll", "Bone Breaker", "HAMMER 6", 3, "Your tackle hurts: everyone you run into takes 90% damage per rank.", {"roll_slam": 0.90}],
			["feast", "Feast", "POTION 9", 3, "Every kill heals you by 2% of your health per rank.", {"kill_heal": 0.02}],
			["savage_leap", "Savage Leap", "FOOTWEAR 10", 1, "Earth Shaker becomes a leap: you jump to where you aim, out of harm's way, and come down on them with the full blow.", {"leap": 1}]]}],
	"Necromancer": [
		{"name": "Reaper", "subtitle": "Souls & Scythe", 
			"about": "The most damage a Necromancer can do.",
			"best": "Damage, critical hits and a stronger Soul Harvest. Heals by hurting others.",
			"top": "Every soul you tear at flies off and hunts down another foe.",
			"color": Color(0.46, 0.56, 0.44), "talents": [
			["grave_power", "Grave Power", "MAGIC STAFF 9", 5, "+7% damage and +2 Intellect per rank.", {"damage": 0.07, "att": 2}],
			["soul_drain", "Soul Drain", "STONE 5", 3, "1.5% of your damage per rank comes back as health.", {"lifesteal": 0.015}],
			["cold_hand", "Cold Hand", "RING 6", 3, "+5% critical chance and +15% critical damage per rank.", {"crit": 0.05, "crit_damage": 0.15}],
			["wide_harvest", "Wide Harvest", "AXE 6", 3, "Soul Harvest reaches 12% further per rank.", {"special_size": 0.12}],
			["deaths_door", "Death's Door", "STONE 1", 3, "+15% damage per rank to enemies below 40% health.", {"execute": 0.15}],
			["ripe_souls", "Ripe Souls", "MAGIC BOOK 7", 3, "Soul Harvest costs 10% less and hits 15% harder per rank.", {"special_cost": 0.10, "special_power": 0.15}],
			["grim_harvest", "Grim Harvest", "AXE 7", 1, "Every soul you tear at with Soul Harvest flies up and hunts down another enemy, even around corners.", {"seeking_souls": 1}]]},
		{"name": "Gravelord", "subtitle": "Bone & Command", 
			"about": "Lets the dead do the fighting.",
			"best": "Armor, slowed foes, and bolts that pass through them. The slain burst and hurt others.",
			"top": "Those slain by Soul Harvest get up as skeletons, fight for you and take the blows.",
			"color": Color(0.26, 0.52, 0.48), "talents": [
			["bone_armor", "Bone Armor", "ARMOR 3", 5, "+3 DEF, +3% health and +6% damage per rank.", {"def": 3, "hp_pct": 0.03, "damage": 0.06}],
			["grave_chill", "Grave Chill", "STONE 3", 3, "Your hits slow enemies by 12% per rank for 2 seconds.", {"chill": 0.12}],
			["bone_spikes", "Bone Spikes", "HELMET 3", 3, "Whoever hits you takes 12 damage plus half your DEF per rank.", {"thorns": 1}],
			["corpse_burst", "Corpse Burst", "STONE 9", 3, "Slain enemies burst and hurt those around them for 50% of a hit per rank.", {"kill_burst": 0.50}],
			["deaths_embrace", "Death's Embrace", "SHIELD 8", 3, "Take 8% less damage per rank while below half health.", {"tough_low": 0.08}],
			["bone_shards", "Bone Shards", "DAGGER 10", 2, "Your bolts pass through one more enemy per rank.", {"pierce": 1}],
			["raise_the_dead", "Raise the Dead", "HELMET 10", 1, "Every enemy slain by Soul Harvest stands up again as a skeleton and fights for you for 30 seconds, with a bow if the hit was critical. If nobody dies, spirits come instead for 10 seconds. Up to three swordsmen and three archers. Skeletons draw your enemies away from you, and can be broken.", {"raise_dead": 1}]]},
		{"name": "Plaguebringer", "subtitle": "Rot & Venom", 
			"about": "A slow death for everyone at once.",
			"best": "Poison, slowed foes, and hits that jump to the next one. Stronger potions.",
			"top": "Soul Harvest leaves a cloud of plague that rots and slows all in it.",
			"color": Color(0.36, 0.66, 0.22), "talents": [
			["virulence", "Virulence", "POTION 4", 5, "Your hits poison for another 5% of the damage per rank. +2 Spirit.", {"dot": 0.05, "spirit": 2}],
			["withering", "Withering", "STONE 7", 3, "+6% damage per rank to weakened enemies: poisoned, slowed or held.", {"vs_weak": 0.06}],
			["foul_breath", "Foul Breath", "MAGIC BOOK 2", 3, "+20% stamina regeneration and +12 stamina per rank.", {"regen": 0.20, "max_mp": 12}],
			["strange_brews", "Strange Brews", "POTION 8", 3, "Potions restore 18% more per rank.", {"potions": 0.18}],
			["contagion", "Contagion", "POTION 3", 3, "20% of each hit per rank jumps to another enemy nearby.", {"chain": 0.20}],
			["rotting_limbs", "Rotting Limbs", "FOOTWEAR 8", 3, "Your hits slow enemies by 12% per rank for 2 seconds.", {"chill": 0.12}],
			["plague_cloud", "Plague Cloud", "POTION 5", 1, "Soul Harvest leaves a cloud of plague for 5 seconds. Everything in it rots and is slowed to half speed.", {"plague": 1}]]}],
	"Sorceress": [
		{"name": "Pyromancer", "subtitle": "Fire & Ruin", 
			"about": "Burns everything down fast, with nothing to protect you.",
			"best": "Damage, critical hits, attack speed and burning. The slain explode.",
			"top": "Hold the attack to feed a great fireball that bursts where it lands.",
			"color": Color(0.82, 0.38, 0.14), "bolt": Color(1.0, 0.36, 0.07), "talents": [
			["kindle", "Kindle", "SCROLL 9", 5, "+7% damage and +2 Intellect per rank.", {"damage": 0.07, "att": 2}],
			["ignite", "Ignite", "STONE 2", 3, "Enemies you hit burn for another 8% of the damage per rank.", {"dot": 0.08}],
			["quick_tongue", "Quick Tongue", "MAGIC BOOK 8", 3, "+8% attack speed per rank.", {"tempo": 0.08}],
			["white_heat", "White Heat", "RING 5", 3, "+5% critical chance and +15% critical damage per rank.", {"crit": 0.05, "crit_damage": 0.15}],
			["twin_flame", "Twin Flame", "MAGIC STAFF 5", 3, "15% chance per rank to cast a second bolt at half strength.", {"twin": 0.15}],
			["combustion", "Combustion", "MAGIC BOOK 4", 3, "Slain enemies explode and hurt those around them for 35% of a hit per rank.", {"kill_burst": 0.35}],
			["great_fireball", "Great Fireball", "SCROLL 6", 1, "Hold the attack to feed a fireball, let go to throw it. Fully grown it bursts and burns everything around where it lands.", {"charge": 2}]]},
		{"name": "Frostweaver", "subtitle": "Ice & Control", 
			"about": "Foes freeze before they ever reach you.",
			"best": "Health, less damage taken, slowed and frozen foes. Hits those even harder.",
			"top": "Star Burst becomes a wave of ice that freezes everything around you.",
			"color": Color(0.28, 0.58, 0.78), "bolt": Color(0.24, 0.60, 1.0), "talents": [
			["frozen_heart", "Frozen Heart", "STONE 4", 5, "+5% health, +1 DEF and +2% damage per rank.", {"hp_pct": 0.05, "def": 1, "damage": 0.02}],
			["bitter_cold", "Bitter Cold", "MAGIC STAFF 3", 3, "Your hits slow enemies by 12% per rank for 2 seconds.", {"chill": 0.12}],
			["ice_armor", "Ice Armor", "ARMOR 4", 3, "Take 4% less damage per rank.", {"tough": 0.04}],
			["shatter", "Shatter", "SWORD 9", 3, "+8% damage per rank to weakened enemies: burning, slowed or frozen.", {"vs_weak": 0.08}],
			["numbing_touch", "Numbing Touch", "RING 7", 3, "4% chance per rank that a hit freezes an enemy solid for 0.8 seconds.", {"hold_chance": 0.04}],
			["winters_reach", "Winter's Reach", "MAGIC STAFF 7", 3, "Star Burst costs 12% less, hits 10% harder and reaches 10% further per rank.", {"special_cost": 0.12, "special_power": 0.10, "special_size": 0.10}],
			["absolute_zero", "Absolute Zero", "RING 10", 1, "Star Burst becomes a wave of ice that freezes everything around you for 2 seconds. Frozen enemies take 25% more damage.", {"deep_freeze": 1}]]},
		{"name": "Stormcaller", "subtitle": "Lightning & Speed", 
			"about": "Quick casting, and lightning that jumps from foe to foe.",
			"best": "Attack speed, stamina and speed. A cheaper, stronger Star Burst.",
			"top": "Star Burst wakes a storm that strikes one foe after another.",
			"color": Color(0.52, 0.36, 0.78), "bolt": Color(0.60, 0.34, 1.0), "talents": [
			["static_charge", "Static Charge", "MAGIC STAFF 10", 5, "+4% attack speed and +2 Agility per rank.", {"tempo": 0.04, "agility": 2}],
			["forked_lightning", "Forked Lightning", "MAGIC BOOK 6", 3, "20% of each hit per rank jumps to another enemy nearby.", {"chain": 0.20}],
			["conduit", "Conduit", "MAGIC BOOK 5", 3, "+20% stamina regeneration and +12 stamina per rank.", {"regen": 0.20, "max_mp": 12}],
			["lightning_step", "Lightning Step", "FOOTWEAR 7", 3, "+2 Speed per rank, and a blink costs 5 less stamina.", {"spd": 2, "roll_cost": 5}],
			["overload", "Overload", "RING 8", 3, "Critical hits restore 3 stamina per rank. +3% critical chance.", {"crit_bar": 3, "crit": 0.03}],
			["eye_of_the_storm", "Eye of the Storm", "STONE 8", 3, "Star Burst costs 12% less and hits 20% harder per rank.", {"special_cost": 0.12, "special_power": 0.20}],
			["tempest", "Tempest", "MAGIC STAFF 6", 1, "Star Burst wakes a storm above you. For 4 seconds lightning strikes one enemy after another.", {"tempest": 1}]]}],
}

const TIER := [0, 1, 1, 1, 2, 2, 3]
const COLUMN := [1, 0, 1, 2, 0, 2, 1]
const POINTS_BELOW := [0, 1, 4, 8] # Spent in the same tree, by tier
const NEEDS := [[], [0], [0], [0], [1, 2], [2, 3], [4, 5]] # Any one of these

static var _trees := {}

static func tabs(job: String) -> Array:
	return BOOK.get(job, BOOK[Job.FIRST])

## All talents of a job by id, with everything the rules and the window need to know.
static func tree(job: String) -> Dictionary:
	if not BOOK.has(job):
		job = Job.FIRST
	if not _trees.has(job):
		var all := {}
		for tab in 3:
			var talents: Array = BOOK[job][tab]["talents"]
			for i in talents.size():
				var t: Array = talents[i]
				var kind: String = t[2].rsplit(" ", true, 1)[0]
				all[t[0]] = {
					"tab": tab, "tier": TIER[i], "col": COLUMN[i], "min_tab_pts": POINTS_BELOW[TIER[i]],
					"prereqs": NEEDS[i].map(func(n: int) -> String: return talents[n][0]),
					"name": t[1], "icon": "res://src/Assets/INVENTORY ICONS/%sS/%s.png" % [kind, t[2]],
					"max_rank": t[3], "desc": t[4], "fx": t[5],
				}
		_trees[job] = all
	return _trees[job]
