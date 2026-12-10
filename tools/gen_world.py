# Generates npcs/factions/towns/dungeons/quests/tables for the saltreach pack. Run from content/saltreach.
import json
true=True; false=False
n=[]
def N(id,name,race,cls,level,**kw):
    d=dict(id=id,name=name,race=race,cls=cls,level=level,glyph="@",color="d0c0a0",disp=40,gold=30); d.update(kw); n.append(d)
N("wrecker","wrecker","saltborn","cutpurse",2,hostile=True,color="c07050",gear=["iron_dagger","leather_cuirass"],loot="bandit",generic=True)
N("wrecker_bow","wrecker archer","saltborn","marshwarden",3,hostile=True,color="c09050",gear=["shortbow","arrow_iron:20","iron_dagger","leather_cuirass"],loot="bandit",generic=True)
N("wrecker_bruiser","wrecker bruiser","gravelborn","reaver",5,hostile=True,color="e06040",gear=["iron_battleaxe","ring_cuirass","iron_helm"],loot="bandit",generic=True)
N("hedge_witch","renegade hexer","varnic","kilnmage",6,hostile=True,color="c060e0",gear=["oak_staff","robe_common"],spells=["cinder_dart","stoneskin","rime_lance"],loot="mage",generic=True)
N("wrecker_chief","Mad Jorrik Tarhand","gravelborn","reaver",8,hostile=True,color="ff4040",gear=["steel_war_axe","scale_cuirass","iron_helm","ring_shield","ring_greaves"],loot="bandit_chief",boss=True)
N("hollow_cultist","hollow cultist","cindermarked","gravespeaker",7,hostile=True,color="ff6080",gear=["steel_mace","robe_common","ring_cuirass"],spells=["cinder_dart","call_ember_imp"],loot="mage",generic=True)
N("warden_hesk","Warden Hesk","dalesman","reaver",8,color="80a0ff",disp=50,faction="reach_wardens",gear=["steel_longsword","steel_cuirass","steel_helm","steel_shield"],services=["quests","join"],greet="Papers. ...Fine. You're released into the Reach. Stay out of the Wreckers' way, or better, put them out of mine.",topics={"work":"The Wreckers in the grotto up the coast lure barges onto the flats. Their chief is a brute called Jorrik. The Wardens pay for his kind.","Gull's Rest":"Mud, gulls, and a customs hut. Harrowmead is east along the road; Caldwick north-east past the barrows."})
N("trader_mirelle","Mirelle Oakum","saltborn","factor",5,color="e0c060",disp=45,gold=450,services=["barter","repair"],sells="general",greet="Fresh off the barge? You'll want rope, bread and a blade. I sell two of the three.",topics={"rumors":"Old Sedge Barrow has been showing lights at night. The dead there were never restful."})
N("fen_asha","Asha-of-the-Reeds","fenwalker","wayfarer",6,color="60e0a0",disp=45,gold=200,services=["barter","training"],sells="alchemist",trains=["alchemy","restoration","unarmored"],greet="The fen gives, if you know how to ask. Lily, sedge, saltcap. Bring a mortar.",topics={"alchemy":"Grind two things that share a virtue and you have a draught. The more you know, the more virtues you can read in a single leaf."})
N("old_brann","Old Brann","dalesman","reaver",9,color="c0c0c0",disp=40,gold=120,services=["training"],trains=["long_blade","block","athletics"],greet="Thirty years a caravan guard. I can teach you to keep your guts in, for coin.")
N("fisher_tull","Tull","saltborn","marshwarden",2,color="a0b0c0",greet="Crabs bite, hoppers bite, striders bite worse. Welcome to the coast.",topics={"rumors":"Wreckers' Grotto is north along the beach. I don't fish near there."})
N("smith_dorga","Dorga Ironhand","gravelborn","reaver",10,color="ff9050",disp=40,gold=900,services=["barter","repair","training"],sells="smith",trains=["armorer","blunt","heavy_armor","axe"],greet="If it has an edge or a rivet, I made it or I can mend it.")
N("covenant_marshal","Marshal Edda Vance","dalesman","reaver",12,color="ff6060",disp=45,faction="iron_covenant",services=["quests","join","training"],trains=["long_blade","medium_armor","spear"],gear=["steel_longsword","scale_cuirass"],greet="The Iron Covenant takes contracts and keeps them. We could use another sword-arm.",topics={"Iron Covenant":"Mercenaries with a charter. We guard roads, clear dens, and never break a contract."})
N("innkeep_pol","Pol Harrow","dalesman","factor",4,color="e0b080",disp=50,gold=300,services=["barter","rest"],sells="inn",greet="A bed is ten coin. The stew is free if you don't ask what's in it.",topics={"rumors":"They say a brass door stands open in the hills east of here. Undervault Kesh. Nothing that walks out of it is alive."})
N("quiet_sela","Sela Threnn","hollin","cutpurse",9,color="a080c0",disp=35,gold=400,faction="quiet_hand",services=["quests","join","training","barter"],sells="thief",trains=["sneak","security","short_blade","marksman"],greet="You don't see me, I don't see you. Unless you have nimble fingers, in which case sit down.",topics={"Quiet Hand":"We're a fellowship of people who dislike locks. Dues are light. Rules are few: don't kill on a job, don't rob the Hand."})
N("farmer_wen","Goodwife Wen","dalesman","wayfarer",2,color="a0c080",greet="The boars have been at the barley again. Ash boars, down from the burnt hills.")
N("tide_priest","Sister Maruin","fenwalker","wayfarer",8,color="80e0ff",disp=55,gold=200,faction="tide_shrine",services=["quests","join","training","spells","heal"],trains=["restoration","alteration","speechcraft"],teaches=["mend","greater_mend","second_wind","purge_venom","purge_blight","ward_flame","stoneskin","lightstep","rebuke_dead"],greet="The Tide Mother takes all and returns all. Are you hurt, child? Sickness and sorrow are washed away here.",topics={"Tide Shrine":"We tend the sick, bury the drowned and keep the barrow-dead where they belong."})
N("lantern_magister","Magister Ilvane Sorrel","varnic","kilnmage",14,color="60a0ff",disp=40,gold=800,faction="lanternwrights",services=["quests","join","training","spells","spellmaking","enchanting"],trains=["destruction","mysticism","enchant","conjuration","illusion"],teaches=["cinder_dart","kiln_burst","rime_lance","storm_lash","soul_bind","unravel","leech_touch","anchor","return","sense_life","call_marsh_wisp","call_bone_thrall","call_ember_imp","ghost_blade","dusk_veil","unseen","owl_sight","glowmote","mirror_haze","soothe","dread","numbing_grasp","hush","silver_tongue","tumbler_knock","vault_knock","ironbark","millstone","sap_strength","leaden_limbs","ox_heart","keen_edge","bog_rot"],spells=["storm_lash","ironbark"],greet="The Lanternwrights keep the old knowledge lit. Membership has dues, duties, and a library.",topics={"Lanternwrights":"A college of practical sorcery. We study the Kesh ruins and what was lost when the makers went under."})
N("enchanter_quill","Quill","hollin","kilnmage",9,color="c0a0ff",disp=45,gold=700,services=["barter","enchanting"],sells="mage",greet="Shards, scrolls, and settings. Mind the jars.")
N("armorer_vesk","Captain Vesk","cindermarked","marshwarden",11,color="ffb060",disp=40,gold=1200,services=["barter","repair","training"],sells="armorer",trains=["marksman","light_armor","medium_armor"],greet="Garrison surplus. Don't ask which garrison.")
N("steward_caul","Steward Arlen Caul","varnic","factor",10,color="ffe080",disp=35,faction="house_morvane",services=["quests","join","training"],trains=["mercantile","speechcraft"],greet="House Morvane holds the charter of Caldwick. We reward usefulness and remember slights.",topics={"House Morvane":"The oldest merchant house in the Reach. The river tolls, the salt pans and half the council are ours."})
N("trader_bessa","Bessa Koll","dalesman","factor",6,color="e0c060",disp=45,gold=600,services=["barter"],sells="general2",greet="Finest goods north of the fen. Second-finest prices.")
N("brawler_kott","Kott the Knuckle","gravelborn","reaver",8,color="c0c0c0",disp=40,gold=100,services=["training"],trains=["hand_to_hand","unarmored","athletics"],greet="Hit me. No? Then pay me and I'll show you how.")
N("town_guard","Reach warden","dalesman","reaver",9,color="6080e0",disp=50,guard=True,generic=True,gear=["steel_longsword","scale_cuirass","iron_helm","ring_shield"],greet="Keep the peace and we'll have no quarrel.")
N("townsfolk","townsperson","dalesman","factor",1,generic=True,greet="Fair weather to you.",topics={"rumors":"Roads are safer than the fen, and the fen is safer than the barrows."})
json.dump(n,open("npcs.json","w"),indent=0)
factions=[
{"id":"reach_wardens","name":"Reach Wardens","desc":"The thin line of law on the coast.","skills":["long_blade","block","athletics","marksman","medium_armor","spear"],"attrs":["str","end"],"ranks":["Deputy","Warden","Reeve"]},
{"id":"iron_covenant","name":"Iron Covenant","desc":"Chartered mercenaries.","skills":["long_blade","axe","blunt","heavy_armor","block","armorer"],"attrs":["str","end"],"ranks":["Recruit","Shieldhand","Blade-Sworn","Captain","Marshal"]},
{"id":"quiet_hand","name":"The Quiet Hand","desc":"A fellowship of thieves.","skills":["sneak","security","short_blade","light_armor","marksman","mercantile"],"attrs":["agi","per"],"ranks":["Fingers","Footpad","Shadow","Keymaster","Whisper"]},
{"id":"lanternwrights","name":"Lanternwrights","desc":"College of practical sorcery.","skills":["destruction","alteration","mysticism","enchant","alchemy","illusion"],"attrs":["int","wil"],"ranks":["Novice","Kindler","Wright","Magister","Arch-Lantern"]},
{"id":"tide_shrine","name":"Shrine of the Tide Mother","desc":"Healers and keepers of the dead.","skills":["restoration","speechcraft","alchemy","blunt","unarmored","conjuration"],"attrs":["wil","per"],"ranks":["Layfolk","Acolyte","Tidewalker","Shrine-Keeper"]},
{"id":"house_morvane","name":"House Morvane","desc":"Merchant princes of Caldwick.","skills":["mercantile","speechcraft","short_blade","light_armor","illusion","security"],"attrs":["per","int"],"ranks":["Retainer","Agent","Factor","Kinsworn"]}]
json.dump(factions,open("factions.json","w"),indent=0)
towns=[
{"id":"gulls_rest","name":"Gull's Rest","x":14,"y":62,"w":30,"h":18,"start":[14,10],"buildings":[
 {"name":"Customs Hut","x":10,"y":3,"w":9,"h":6,"door":"s","npcs":["warden_hesk"]},
 {"name":"Oakum's Chandlery","x":21,"y":3,"w":8,"h":6,"door":"s","npcs":["trader_mirelle"]},
 {"name":"Reed House","x":2,"y":10,"w":7,"h":6,"door":"e","npcs":["fen_asha"]},
 {"name":"Brann's Yard","x":21,"y":11,"w":8,"h":6,"door":"w","npcs":["old_brann"]}],
 "outdoor":["fisher_tull","townsfolk"]},
{"id":"harrowmead","name":"Harrowmead","x":58,"y":38,"w":34,"h":20,"buildings":[
 {"name":"Ironhand Forge","x":2,"y":2,"w":9,"h":6,"door":"s","npcs":["smith_dorga"]},
 {"name":"Covenant Hall","x":13,"y":2,"w":10,"h":6,"door":"s","npcs":["covenant_marshal"]},
 {"name":"The Barley Mow","x":25,"y":2,"w":8,"h":6,"door":"s","npcs":["innkeep_pol","quiet_sela"]},
 {"name":"Tide Shrine","x":3,"y":12,"w":10,"h":7,"door":"e","npcs":["tide_priest"],"altar":true},
 {"name":"Wen's Farmhouse","x":24,"y":13,"w":8,"h":6,"door":"w","npcs":["farmer_wen"]}],
 "outdoor":["town_guard","townsfolk","townsfolk"]},
{"id":"caldwick","name":"Caldwick","x":98,"y":10,"w":36,"h":22,"walled":true,"buildings":[
 {"name":"Lanternwrights' College","x":3,"y":3,"w":12,"h":7,"door":"s","npcs":["lantern_magister","enchanter_quill"]},
 {"name":"Morvane Counting-House","x":18,"y":3,"w":10,"h":6,"door":"s","npcs":["steward_caul"]},
 {"name":"Garrison Stores","x":3,"y":13,"w":9,"h":6,"door":"e","npcs":["armorer_vesk"]},
 {"name":"Koll's Emporium","x":16,"y":14,"w":8,"h":6,"door":"n","npcs":["trader_bessa"]},
 {"name":"The Pit","x":26,"y":13,"w":7,"h":6,"door":"w","npcs":["brawler_kott"]}],
 "outdoor":["town_guard","town_guard","townsfolk","townsfolk"]}]
json.dump(towns,open("towns.json","w"),indent=0)
dungeons=[
{"id":"wreckers_grotto","name":"Wreckers' Grotto","type":"cave","x":20,"y":44,"levels":2,"table":"cave_wreckers","boss":"npc:wrecker_chief","relic":"smuggled_silk","min_level":1},
{"id":"sedge_barrow","name":"Sedge Barrow","type":"tomb","x":50,"y":66,"levels":2,"table":"tomb","boss":"barrow_king","relic":"barrow_seal","min_level":3},
{"id":"boar_den","name":"Cinderhill Den","type":"cave","x":70,"y":24,"levels":1,"table":"cave_beasts","boss":"reed_stalker","relic":"amber","min_level":2},
{"id":"undervault_kesh","name":"Undervault Kesh","type":"ruin","x":108,"y":48,"levels":3,"table":"ruin","boss":"kesh_warden","relic":"resonator","min_level":6},
{"id":"wight_barrow","name":"Thornmound","type":"tomb","x":84,"y":14,"levels":2,"table":"tomb","boss":"pale_shade","relic":"tax_ledger","min_level":4},
{"id":"hollow_shrine","name":"Shrine of the Hollow King","type":"shrine","x":126,"y":70,"levels":3,"table":"shrine","boss":"hollow_herald","relic":"hollow_idol","min_level":9}]
json.dump(dungeons,open("dungeons.json","w"),indent=0)
quests=[
{"id":"q_wreckers","giver":"warden_hesk","faction":"reach_wardens","rank":0,"title":"The Wreckers' Chief","offer":"Jorrik Tarhand runs the Wreckers out of the grotto north along the beach. End him and the Reach pays 150 coin.","type":"kill","target":"wrecker_chief","dungeon":"wreckers_grotto","done":"Jorrik's dead? The barges will sleep easier. Here's your coin, and the Wardens' thanks.","gold":150,"rep":10,"items":["potion_mending_strong"]},
{"id":"q_silk","giver":"warden_hesk","faction":"reach_wardens","rank":1,"title":"Contraband","offer":"The Wreckers took a bolt of silk off a Morvane barge. It's evidence. Bring it back from the grotto.","type":"fetch","target":"smuggled_silk","dungeon":"wreckers_grotto","done":"That's the Morvane seal on the selvage, all right.","gold":120,"rep":10},
{"id":"q_boars","giver":"covenant_marshal","faction":"iron_covenant","rank":0,"title":"Cinderhill Den","offer":"Something in the den north of here is driving boars onto the farms. Kill what leads the pack.","type":"kill","target":"reed_stalker","dungeon":"boar_den","done":"A reed stalker, this far inland? Good work. Contract paid.","gold":140,"rep":10},
{"id":"q_kesh","giver":"covenant_marshal","faction":"iron_covenant","rank":1,"title":"The Warden-Engine","offer":"The Lanternwrights want Undervault Kesh made safe. Destroy the engine that guards its lowest hall.","type":"kill","target":"kesh_warden","dungeon":"undervault_kesh","done":"You broke the Warden-Engine. The Covenant will sing of that, in our tuneless way.","gold":600,"rep":20,"items":["steel_greatsword"]},
{"id":"q_ledger","giver":"quiet_sela","faction":"quiet_hand","rank":0,"title":"A Matter of Record","offer":"A tax ledger went into Thornmound with a dead clerk. The Hand would like it found before the Morvanes find it.","type":"fetch","target":"tax_ledger","dungeon":"wight_barrow","done":"Lovely. So many names. You've a future, friend.","gold":200,"rep":10,"items":["lockpick_fine"]},
{"id":"q_seal","giver":"tide_priest","faction":"tide_shrine","rank":0,"title":"The Restless King","offer":"Othrem, the barrow-king, walks again in Sedge Barrow. Lay him down and bring me his seal, that I may bind the mound.","type":"fetch","target":"barrow_seal","dungeon":"sedge_barrow","done":"The Tide Mother receives him. You have done a holy thing.","gold":250,"rep":15,"items":["scroll_purge","potion_mending_strong"]},
{"id":"q_resonator","giver":"lantern_magister","faction":"lanternwrights","rank":0,"title":"The Kesh Resonator","offer":"Deep in Undervault Kesh lies a resonator, a maker's device. Recover it intact.","type":"fetch","target":"resonator","dungeon":"undervault_kesh","done":"Intact! Do you know what this means? No, of course not. Take this.","gold":500,"rep":20,"items":["soulgem_greater","ring_silver"]},
{"id":"q_idol","giver":"steward_caul","faction":"house_morvane","rank":0,"title":"The Hollow King's Idol","offer":"A cult in the eastern shrine holds an idol my House wants removed from the world's attention. Bring it to me.","type":"fetch","target":"hollow_idol","dungeon":"hollow_shrine","done":"House Morvane is in your debt. We pay our debts.","gold":1200,"rep":25,"items":["ring_warding"]},
{"id":"q_herald","giver":"tide_priest","faction":"tide_shrine","rank":1,"title":"Silence the Herald","offer":"The Herald of the Hollow King gathers the lost in the eastern shrine. It must be unmade.","type":"kill","target":"hollow_herald","dungeon":"hollow_shrine","done":"The Reach breathes again. Go with the tide.","gold":1000,"rep":30,"items":["embertongue"]}]
json.dump(quests,open("quests.json","w"),indent=0)
tables={
"loot":{
 "rat":[["rat_tail",60,1,1]],"crab":[["crab_meat",80,1,2],["pearl",3,1,1]],"hopper":[["gullwort",30,1,1]],
 "strider":[["bog_strider_gland",70,1,1]],"hound":[["hound_fang",70,1,2]],"boar":[["hound_fang",30,1,1]],
 "wisp":[["wisp_dust",80,1,1]],"bones":[["bone_meal",70,1,1],["iron_dagger",8,1,1]],
 "barrow":[["bone_meal",60,1,2],["grave_dust",40,1,1],["iron_longsword",15,1,1],["gold",60,5,30]],
 "shade":[["grave_dust",80,1,2],["soulgem_lesser",15,1,1]],
 "barrow_king":[["barrow_seal",100,1,1],["gravebrand",100,1,1],["gold",100,80,200],["soulgem_common",100,1,1]],
 "brass":[["brass_cog",70,1,2],["brass_filings",50,1,2],["brass_core",10,1,1]],
 "brass_boss":[["brass_core",100,2,3],["gold",100,150,300],["blacksteel_cuirass",100,1,1]],
 "imp":[["emberbloom",60,1,2]],"hollow":[["hollow_heart",35,1,1],["gold",50,20,80],["soulgem_common",10,1,1]],
 "hollow_boss":[["hollow_heart",100,2,2],["blacksteel_longsword",100,1,1],["gold",100,300,600],["soulgem_greater",100,1,1]],
 "bandit":[["gold",80,3,25],["bread",30,1,1],["potion_mending",15,1,1],["lockpick_crude",15,1,1]],
 "bandit_chief":[["gold",100,60,150],["potion_mending_strong",100,1,2],["ring_silver",50,1,1]],
 "mage":[["gold",70,10,40],["potion_clarity",40,1,2],["soulgem_petty",30,1,1],["scroll_flame",15,1,1]]},
"chest":{
 "cave":[["gold",90,10,60],["potion_mending",40,1,2],["arrow_iron",30,10,25],["lockpick_crude",30,1,2],["iron_shortsword",15,1,1],["leather_gauntlets",15,1,1],["amber",15,1,1],["probe_crude",20,1,1],["potion_vigor",30,1,2]],
 "tomb":[["gold",90,15,90],["grave_dust",40,1,2],["silver_cup",30,1,1],["scroll_ward",15,1,1],["soulgem_petty",25,1,1],["silver_stiletto",8,1,1],["amulet_bone",20,1,1],["potion_cure_disease",25,1,1],["ring_copper",20,1,1],["silver_longsword",5,1,1],["book_restoration",4,1,1],["book_mysticism",4,1,1]],
 "ruin":[["gold",90,30,150],["brass_cog",60,1,3],["brass_core",20,1,1],["soulgem_lesser",25,1,1],["scroll_knock",20,1,1],["steel_mace",10,1,1],["scale_gauntlets",10,1,1],["lockpick_fine",20,1,1],["book_armorer",5,1,1],["book_security",5,1,1],["book_enchant",5,1,1],["ring_mending",4,1,1]],
 "shrine":[["gold",90,50,250],["hollow_heart",20,1,1],["scroll_flame",25,1,1],["scroll_unseen",15,1,1],["soulgem_common",20,1,1],["potion_mending_strong",40,1,2],["blacksteel_tanto",6,1,1],["amulet_owl",6,1,1],["book_destruction",6,1,1],["book_conjuration",6,1,1],["blacksteel_gauntlets",5,1,1],["pearl",25,1,2]]},
"spawn":{
 "cave_wreckers":[["mud_rat",0],["shore_crab",0],["npc:wrecker",0],["npc:wrecker_bow",0],["npc:wrecker_bruiser",1]],
 "cave_beasts":[["mud_rat",0],["marsh_hound",0],["ash_boar",0],["bog_strider",0]],
 "tomb":[["mud_rat",0],["bone_thrall",0],["bone_thrall",0],["pale_shade",1],["barrow_guard",1]],
 "ruin":[["brass_scuttler",0],["brass_scuttler",0],["marsh_wisp",0],["brass_sentinel",1],["npc:hedge_witch",1]],
 "shrine":[["ember_imp",0],["npc:hollow_cultist",0],["hollow_knight",1],["hollow_seer",1]]},
"wild":{
 "sand":["shore_crab","shore_crab","mud_rat"],"swamp":["marsh_hopper","bog_strider","mud_rat","marsh_wisp","marsh_hound"],
 "grass":["mud_rat","marsh_hound","marsh_hopper","ash_boar"],"ash":["ash_boar","reed_stalker","ember_imp","marsh_hound"]},
"flora":{"swamp":["marsh_lily","sedge_root","saltcap"],"grass":["gullwort","sedge_root"],"sand":["gullwort"],"ash":["ashmoss","emberbloom"],"cave":["glowcap","saltcap"]},
"shops":{
 "general":["bread:8","torch:5","lockpick_crude:3","probe_crude:2","iron_dagger","iron_shortsword","hand_axe","club","iron_spear","shortbow","arrow_iron:60","leather_cuirass","leather_boots","leather_helm","buckler","potion_mending:3","potion_vigor:3","hammer_apprentice:2","mortar_apprentice","robe_common"],
 "general2":["bread:8","lantern","lockpick_fine:3","probe_fine:2","steel_dagger","steel_shortsword","steel_sabre","longbow","arrow_steel:80","eelskin_cuirass","eelskin_boots","eelskin_gauntlets","potion_mending_strong:3","potion_fleet:2","potion_oxblood:2","hammer_journeyman:2","mortar_journeyman","ring_copper","amulet_bone","robe_fine","book_mercantile","book_speechcraft"],
 "alchemist":["marsh_lily:6","sedge_root:6","gullwort:6","saltcap:4","glowcap:3","eel_oil:3","ashmoss:2","mortar_apprentice","mortar_journeyman","potion_mending:4","potion_cure_disease:2","potion_cure_poison:2","potion_clarity:2","book_alchemy"],
 "smith":["iron_longsword","steel_longsword","iron_greatsword","steel_war_axe","iron_battleaxe","iron_mace","steel_mace","iron_warhammer","steel_spear","iron_cuirass","iron_helm","iron_pauldrons","iron_greaves","iron_boots","iron_gauntlets","iron_shield","steel_cuirass","steel_helm","steel_shield","hammer_apprentice:3","hammer_journeyman:3","hammer_master","book_armorer","book_blunt"],
 "armorer":["ring_cuirass","ring_helm","ring_pauldrons","ring_greaves","ring_boots","ring_gauntlets","ring_shield","scale_cuirass","scale_helm","scale_greaves","scale_boots","steel_pauldrons","steel_greaves","steel_boots","steel_gauntlets","longbow","horn_bow","arrow_steel:100","arrow_silver:30","steel_halberd","steel_greatsword","silver_longsword","hammer_journeyman:2","book_marksman","book_medium_armor"],
 "mage":["soulgem_petty:3","soulgem_lesser:2","soulgem_common","scroll_flame:2","scroll_knock:2","scroll_return:2","scroll_ward:2","scroll_unseen","potion_clarity:5","oak_staff","robe_fine","ring_silver","amulet_silver","wisp_dust:2","grave_dust:2","book_enchant","book_destruction","book_illusion","book_alteration"],
 "thief":["lockpick_crude:4","lockpick_fine:3","lockpick_master","probe_crude:3","probe_fine:2","silver_stiletto","potion_shadow:3","eelskin_helm","book_sneak","book_security"],
 "inn":["bread:10","potion_vigor:4","potion_mending:2","torch:4"]},
"diseases":{
 "swamp_ague":{"name":"Swamp Ague","effects":[{"eff":"drain_attribute","arg":"end","mag":10},{"eff":"drain_attribute","arg":"str","mag":5}]},
 "marsh_mange":{"name":"Marsh Mange","effects":[{"eff":"drain_attribute","arg":"per","mag":15},{"eff":"drain_attribute","arg":"agi","mag":5}]}}
}
json.dump(tables,open("tables.json","w"),indent=0)
items={i["id"] for i in json.load(open("items.json"))}
bad=[]
for sec in ("loot","chest"):
    for k,v in tables[sec].items():
        bad+=[e[0] for e in v if e[0]!="gold" and e[0] not in items]
for k,v in tables["shops"].items(): bad+=[e for e in v if e.split(":")[0] not in items]
for k,v in tables["flora"].items(): bad+=[e for e in v if e not in items]
for x in n: bad+=[g for g in x.get("gear",[]) if g.split(":")[0] not in items]
for c in json.load(open("classes.json")): bad+=[g for g in c["gear"] if g.split(":")[0] not in items]
for q in quests: bad+=[g for g in q.get("items",[]) if g not in items]
print("bad refs:",bad)
