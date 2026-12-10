class_name Rules
extends RefCounted
## Centralised mechanical formulas. Pure static functions; every constant is
## read from rules/constants.json so it can be tuned or corrected without
## touching logic. See MECHANICS_REFERENCE.md for sources and notes.

const TPS: int = 100  ## simulation ticks per second
const ATTRS: Array[String] = ["str", "int", "wil", "agi", "spd", "end", "per", "luc"]
const ATTR_NAMES: Dictionary = {"str": "Strength", "int": "Intelligence", "wil": "Willpower", "agi": "Agility",
	"spd": "Speed", "end": "Endurance", "per": "Personality", "luc": "Luck"}
const SCHOOLS: Array[String] = ["destruction", "alteration", "illusion", "conjuration", "mysticism", "restoration"]
const ARMOR_SLOTS: Dictionary = {"cuirass": 0.3, "helm": 0.1, "pauldrons": 0.2, "greaves": 0.1, "boots": 0.1,
	"gauntlets": 0.1, "shield": 0.1}

static var C: Dictionary = {}
static var SKILLS: Dictionary = {}
static var SKILL_IDS: Array[String] = []

static func load_rules(dir: String = "res://rules") -> void:
	C = read_json(dir + "/constants.json")
	SKILLS = {}
	SKILL_IDS = []
	var arr: Array = read_json(dir + "/skills.json")
	for s: Dictionary in arr:
		SKILLS[s["id"]] = s
		SKILL_IDS.append(s["id"])

static func read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + path)
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	if v == null:
		push_error("Bad JSON in " + path)
	return v

static func c(key: String) -> float:
	return float(C[key])

static func secs(seconds: float) -> int:
	return maxi(1, roundi(seconds * TPS))

# ---------------------------------------------------------------- derived stats
static func fatigue_term(fat: float, max_fat: float) -> float:
	var n: float = 1.0
	if max_fat > 0.0:
		n = clampf(fat / max_fat, 0.0, 1.0)
	return c("fFatigueBase") - c("fFatigueMult") * (1.0 - n)

static func start_health(strength: float, endurance: float) -> float:
	return floorf(0.5 * (strength + endurance))

static func health_per_level(endurance: float) -> float:
	return c("fLevelUpHealthEndMult") * endurance

static func max_magicka(intelligence: float, base_mult: float, fortify_mult_tenths: float) -> float:
	return intelligence * (base_mult + 0.1 * fortify_mult_tenths)

static func max_fatigue(strength: float, wil: float, agi: float, endurance: float) -> float:
	return strength + wil + agi + endurance

static func capacity(strength: float) -> float:
	return c("fEncumbranceStrMult") * strength

static func fatigue_regen_per_sec(endurance: float, enc_ratio: float) -> float:
	return c("fFatigueReturnBase") + c("fFatigueReturnMult") * endurance

static func run_fatigue_per_sec(enc_ratio: float) -> float:
	return c("fFatigueRunBase") + c("fFatigueRunMult") * enc_ratio

static func sneak_fatigue_per_sec(enc_ratio: float) -> float:
	return c("fFatigueSneakBase") + c("fFatigueSneakMult") * enc_ratio

static func attack_fatigue(enc_ratio: float, weapon_weight: float, charge: float = 1.0) -> float:
	return c("fFatigueAttackBase") + c("fFatigueAttackMult") * enc_ratio + c("fWeaponFatigueMult") * weapon_weight * charge

static func block_fatigue(enc_ratio: float, weapon_weight: float) -> float:
	return c("fFatigueBlockBase") + c("fFatigueBlockMult") * enc_ratio + c("fWeaponFatigueBlockMult") * weapon_weight

# ---------------------------------------------------------------- movement / time
static func walk_speed(speed: float, enc_ratio: float) -> float:
	var s: float = c("fMinWalkSpeed") + 0.01 * speed * (c("fMaxWalkSpeed") - c("fMinWalkSpeed"))
	s *= 1.0 - c("fEncumberedMoveEffect") * minf(enc_ratio, 1.0)
	return maxf(s, 0.0)

static func run_speed(speed: float, athletics: float, enc_ratio: float) -> float:
	return walk_speed(speed, enc_ratio) * (0.01 * athletics * c("fAthleticsRunBonus") + c("fBaseRunMultiplier"))

static func sneak_speed(speed: float, enc_ratio: float) -> float:
	return walk_speed(speed, enc_ratio) * c("fSneakSpeedMultiplier")

static func creature_walk_speed(speed: float) -> float:
	return c("fMinWalkSpeedCreature") + 0.01 * speed * (c("fMaxWalkSpeedCreature") - c("fMinWalkSpeedCreature"))

## Ticks needed to cross one tile at `units_per_sec`.
static func move_ticks(units_per_sec: float) -> int:
	if units_per_sec <= 1.0:
		return 100 * TPS
	return maxi(1, roundi(c("aTileUnits") * TPS / units_per_sec))

## Ticks for one weapon swing. `charge` 0..1 is how far the wind-up is held.
static func attack_ticks(weapon_speed: float, charge: float) -> int:
	var q: float = c("aQuickAttackFraction")
	var t: float = c("aAttackBaseSeconds") * (q + (1.0 - q) * clampf(charge, 0.0, 1.0)) / maxf(weapon_speed, 0.1)
	return secs(t)

# ---------------------------------------------------------------- combat
static func hit_chance(skill: float, agi: float, luck: float, fterm: float, fortify_attack: float, blind: float) -> float:
	return (skill + 0.2 * agi + 0.1 * luck) * fterm + fortify_attack - blind

static func evasion(agi: float, luck: float, fterm: float, sanctuary: float) -> float:
	return (0.2 * agi + 0.1 * luck) * fterm + minf(sanctuary, 100.0)

static func weapon_damage(dmin: float, dmax: float, charge: float) -> float:
	return dmin + (dmax - dmin) * clampf(charge, 0.0, 1.0)

static func strength_mult(strength: float) -> float:
	return c("fDamageStrengthBase") + strength * c("fDamageStrengthMult") * 0.1

static func armor_reduce(damage: float, ar: float) -> float:
	if damage <= 0.0:
		return 0.0
	var x: float = damage / (damage + maxf(ar, 0.0))
	return damage * maxf(c("fCombatArmorMinMult"), x)

static func armor_piece_rating(base_ar: float, armor_skill: float, cond_ratio: float = 1.0) -> float:
	return base_ar * armor_skill / c("iBaseArmorSkill") * cond_ratio

static func unarmored_rating(skill: float) -> float:
	return c("fUnarmoredBase1") * c("fUnarmoredBase2") * skill * skill

static func block_chance(block: float, b_agi: float, b_luck: float, b_fterm: float,
		a_skill: float, a_agi: float, a_luck: float, a_fterm: float) -> int:
	var bt: float = (block + 0.2 * b_agi + 0.1 * b_luck) * c("fBlockStillBonus") * b_fterm
	var at: float = (a_skill + 0.2 * a_agi + 0.1 * a_luck) * a_fterm
	return clampi(int(bt - at), int(c("iBlockMinChance")), int(c("iBlockMaxChance")))

static func hand_damage(skill: float, charge: float) -> float:
	var lo: float = c("fMinHandToHandMult") * skill
	var hi: float = c("fMaxHandToHandMult") * skill
	return lo + (hi - lo) * clampf(charge, 0.0, 1.0)

## 0 = stays up, 1 = knocked down. `roll` is 0..99.
static func knockdown(damage: float, agi: float, fterm: float, roll: int) -> bool:
	if damage <= 0.0 or damage < agi * c("fKnockDownMult"):
		return false
	return roll >= agi * c("iKnockDownOddsMult") * 0.01 + c("iKnockDownOddsBase")

static func armor_weight_class(slot: String, weight: float) -> String:
	var ref_key: String = {"helm": "iHelmWeight", "pauldrons": "iPauldronWeight", "cuirass": "iCuirassWeight",
		"gauntlets": "iGauntletWeight", "greaves": "iGreavesWeight", "boots": "iBootsWeight",
		"shield": "iShieldWeight"}.get(slot, "iCuirassWeight")
	var r: float = c(ref_key)
	if slot == "pauldrons" or slot == "gauntlets":
		r *= 2.0  # paired pieces (see ADAPTATIONS.md)
	if weight <= r * c("fLightMaxMod") + 0.0005:
		return "light_armor"
	if weight <= r * c("fMedMaxMod") + 0.0005:
		return "medium_armor"
	return "heavy_armor"

# ---------------------------------------------------------------- progression
static func skill_requirement(level: float, kind: String, is_specialization: bool) -> float:
	var f: float = c("fMiscSkillBonus")
	if kind == "major":
		f = c("fMajorSkillBonus")
	elif kind == "minor":
		f = c("fMinorSkillBonus")
	var r: float = (1.0 + level) * f
	if is_specialization:
		r *= c("fSpecialSkillBonus")
	return r

static func attribute_multiplier(skill_ups: int) -> int:
	if skill_ups <= 0:
		return 1
	var k: int = mini(skill_ups, 10)
	return int(C["iLevelUp%02dMult" % k])

static func training_cost(skill_level: float) -> float:
	return skill_level * c("iTrainingMod")

static func rest_health_per_hour(endurance: float) -> float:
	return c("fRestHealthEndMult") * endurance

static func rest_magicka_per_hour(intelligence: float) -> float:
	return c("fRestMagicMult") * intelligence

# ---------------------------------------------------------------- magic
## Cost of a single spell effect. `base` is the effect's base cost.
static func effect_cost(base: float, mag_min: float, mag_max: float, duration: float, area: float,
		ranged: bool, has_mag: bool = true, has_dur: bool = true) -> float:
	var lo: float = maxf(1.0, mag_min) if has_mag else 1.0
	var hi: float = maxf(1.0, mag_max) if has_mag else 1.0
	var dur: float = maxf(1.0, duration) if has_dur else 1.0
	var x: float = 0.5 * (lo + hi)
	x *= 0.1 * base
	x *= dur
	x += 0.05 * maxf(1.0, area) * base
	x *= c("fEffectCostMult")
	if ranged:
		x *= 1.5
	return x

static func spell_chance(skill: float, wil: float, luck: float, cost: float, sound: float, fterm: float) -> float:
	return (2.0 * skill + 0.2 * wil + 0.1 * luck - cost - sound) * fterm

static func spellmaking_price(cost: float) -> float:
	return cost * c("fSpellMakingValueMult")

static func enchant_points(effect_cost_sum: float) -> float:
	return effect_cost_sum

static func enchant_chance(enchant: float, intel: float, luck: float, points: float, constant: bool) -> float:
	var x: float = enchant + 0.2 * intel + 0.1 * luck - c("fEnchantmentChanceMult") * points
	if constant:
		x *= c("fEnchantmentConstantChanceMult")
	return x

static func enchant_cast_cost(base_cost: float, enchant: float) -> float:
	return maxf(1.0, base_cost - base_cost * (enchant - 10.0) / 100.0)

static func resisted(mag: float, resist: float, weakness: float) -> float:
	return maxf(0.0, mag * (1.0 - (resist - weakness) / 100.0))

# ---------------------------------------------------------------- alchemy
static func alchemy_factor(alchemy: float, intel: float, luck: float) -> float:
	return alchemy + 0.1 * intel + 0.1 * luck

static func potion_magnitude(factor: float, mortar_q: float, base_cost: float) -> float:
	return maxf(1.0, roundf(factor * mortar_q * c("fPotionStrengthMult") / c("fPotionT1MagMult") / maxf(base_cost, 0.1)))

static func potion_duration(factor: float, mortar_q: float, base_cost: float) -> float:
	return maxf(1.0, roundf(factor * mortar_q * c("fPotionStrengthMult") / c("fPotionT1DurMult") / maxf(base_cost, 0.1)))

static func potion_value(factor: float, mortar_q: float) -> int:
	return maxi(1, int(c("iAlchemyMod") * factor * mortar_q * c("fPotionStrengthMult")))

static func visible_ingredient_effects(alchemy: float) -> int:
	return clampi(int(alchemy / c("fWortChanceValue")), 0, 4)

# ---------------------------------------------------------------- social / economy
static func disposition(base: float, pc_per: float, same_race: bool, same_faction: bool, pc_rank: int,
		bounty: float, temp: float) -> int:
	var x: float = base + (pc_per - c("fDispPersonalityBase")) * c("fDispPersonalityMult")
	if same_race:
		x += c("fDispRaceMod")
	if same_faction:
		x += c("fDispFactionMod") * (c("fDispFactionRankBase") + c("fDispFactionRankMult") * pc_rank)
	x -= c("fDispCrimeMod") * bounty
	x += temp
	return clampi(int(x), 0, 100)

static func barter_terms(disp: float, pc_merc: float, pc_luck: float, pc_per: float, pc_fterm: float,
		npc_merc: float, npc_luck: float, npc_per: float, npc_fterm: float) -> Vector2:
	var pc_term: float = (clampf(disp, 0, 100) - 50.0 + minf(pc_merc, 100.0) + minf(0.1 * pc_luck, 10.0)
		+ minf(0.2 * pc_per, 10.0)) * pc_fterm
	var npc_term: float = (minf(npc_merc, 100.0) + minf(0.1 * npc_luck, 10.0) + minf(0.2 * npc_per, 10.0)) * npc_fterm
	return Vector2(pc_term, npc_term)

static func barter_price(base_price: float, buying: bool, pc_term: float, npc_term: float) -> int:
	var buy_term: float = 0.01 * (100.0 - 0.5 * (pc_term - npc_term))
	var sell_term: float = 0.01 * (50.0 - 0.5 * (npc_term - pc_term))
	var x: float = buy_term
	if not buying:
		x = minf(buy_term, sell_term)
	return maxi(1, int(x * base_price))

## Chance (0..100) the merchant accepts an offer `pct` percent better for the player.
static func haggle_chance(pct: float, pc_term: float, npc_term: float) -> float:
	return c("fBargainOfferMulti") * pct + c("fBargainOfferBase") + (pc_term - npc_term)

static func persuasion_rating(skill: float, per: float, luck: float, reputation: float, fterm: float, level_bonus: float) -> float:
	return (reputation * c("fReputationMod") + luck / c("fLuckMod") + per / c("fPersonalityMod") + skill) * fterm + level_bonus

static func persuasion_target(pc_rating: float, npc_rating: float, disp: float, bribe_mod: float) -> float:
	var d: float = 1.0 - 0.02 * absf(disp - 50.0)
	return maxf(c("iPerMinChance"), d * (pc_rating - npc_rating + 50.0) + bribe_mod)

static func persuasion_change(target: float, roll: int) -> int:
	return maxi(int(c("iPerMinChange")), int(c("fPerDieRollMult") * absf(target - roll)))

# ---------------------------------------------------------------- stealth / tools
static func sneak_term(sneak: float, agi: float, luck: float, fterm: float, dist_units: float, chameleon: float, invisible: bool) -> float:
	if invisible:
		return 100.0
	var dist_term: float = c("fSneakDistanceBase") + c("fSneakDistanceMultiplier") * dist_units
	return (c("fSneakSkillMult") * sneak + 0.2 * agi + 0.1 * luck) * dist_term * fterm + chameleon

static func observer_term(sneak: float, agi: float, luck: float, blind: float, fterm: float, facing: bool) -> float:
	var y: float = (sneak + 0.2 * agi + 0.1 * luck - blind) * fterm
	return y * (c("fSneakViewMult") if facing else c("fSneakNoViewMult"))

static func lockpick_chance(security: float, agi: float, luck: float, pick_q: float, fterm: float, lock_level: float) -> float:
	return (0.2 * agi + 0.1 * luck + security) * pick_q * fterm + c("fPickLockMult") * lock_level

static func disarm_chance(security: float, agi: float, luck: float, probe_q: float, fterm: float, trap_cost: float) -> float:
	return (0.2 * agi + 0.1 * luck + security + c("fTrapCostMult") * trap_cost) * probe_q * fterm

static func pickpocket_chance(sneak: float, agi: float, luck: float, fterm: float, v_sneak: float, v_agi: float,
		v_luck: float, v_fterm: float, value: float) -> int:
	var x: float = (0.2 * agi + 0.1 * luck + sneak) * fterm
	var y: float = (0.2 * v_agi + 0.1 * v_luck + v_sneak) * v_fterm
	return clampi(int(2.0 * x - y - c("fPickPocketMod") * value), int(c("iPickMinChance")), int(c("iPickMaxChance")))

static func repair_roll_target(armorer: float, strength: float, luck: float, fterm: float) -> float:
	return (0.1 * strength + 0.1 * luck + armorer) * fterm

static func repair_amount(hammer_q: float, roll: int) -> int:
	return maxi(1, int(c("fRepairAmountMult") * hammer_q * roll))
