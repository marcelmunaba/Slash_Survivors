class_name Upgrades
#What the player can choose at a level up. They last until the end of the run, Global.upgrades counts them

const ICONS = "res://assets/icons/%s.PNG"
const DAMAGE = 5 #base damage
const SPEED = 12
const SAVED_ENERGY = 0.15 #share of the energy for attacks and sprinting
const ENERGY = 1.0 #per second
const HEALTH = 0.5 #per second
const MAX_HEALTH = 20
const COOLDOWN = 4.0 #seconds of the cleave
const DASH_COOLDOWN = 1.5 #seconds, from the second time on
const SHOCKWAVE_COOLDOWN = 4.0 #the same
#most = how often it can be chosen
const LIST = {
	"damage": {"title": "Damage", "icon": "attack_up", "most": 99},
	"saver": {"title": "Efficiency", "icon": "energy", "tint": Color(0.45, 1, 0.6), "most": 4},
	"health": {"title": "Healing", "icon": "hp", "most": 3},
	"max_health": {"title": "Max health", "icon": "health_filled", "most": 5},
	"energy": {"title": "Energy", "icon": "energy", "most": 3},
	"cooldown": {"title": "Cleave", "icon": "", "skill": "cleave", "most": 5}, #the picture from its button
	"dash": {"title": "Dash", "icon": "", "skill": "dash", "most": 4}, #the first one unlocks it
	"shockwave": {"title": "Shockwave", "icon": "", "skill": "shockwave", "most": 4}, #the same
	"speed": {"title": "Speed", "icon": "speed", "most": 4},
}

static func count(id: String) -> int:
	return Global.upgrades.get(id, 0)

#up to so many different ones that are not used up
static func pick(amount: int) -> Array:
	var ids: Array = LIST.keys().filter(func(id: String) -> bool: return count(id) < LIST[id].most)
	ids.shuffle()
	return ids.slice(0, amount)

static func take(id: String) -> void:
	Global.upgrades[id] = count(id) + 1
	match id: #on top of a running powerup
		"damage":
			Global.base_damage += DAMAGE
			Global.damage += DAMAGE
		"max_health":
			Global.max_health += MAX_HEALTH
			Global.health += MAX_HEALTH
		"speed":
			Global.base_speed += SPEED
			Global.speed += SPEED

#a short note, if the title is not enough, then the number now and after it, or only one text
static func describe(id: String) -> Array:
	var now: int = count(id)
	match id:
		"damage":
			return ["", Global.base_damage, Global.base_damage + DAMAGE]
		"saver":
			return ["Attack and sprint cost", percent(energy_cost(now)), percent(energy_cost(now + 1))]
		"health":
			return ["Per minute", roundi(now * HEALTH * 60), roundi((now + 1) * HEALTH * 60)]
		"max_health":
			return ["", Global.max_health, Global.max_health + MAX_HEALTH]
		"energy":
			return ["Per second", roundi(Player.ENERGY_REGEN + now * ENERGY), roundi(Player.ENERGY_REGEN + (now + 1) * ENERGY)]
		"cooldown":
			return ["Cooldown in seconds", roundi(cooldown(now)), roundi(cooldown(now + 1))]
		"dash":
			if now == 0:
				return ["Unharmed through enemies", "New skill"]
			return ["Cooldown in seconds", String.num(dash_cooldown(now), 1), String.num(dash_cooldown(now + 1), 1)]
		"shockwave":
			if now == 0:
				return ["Throws back and stuns", "New skill"]
			return ["Cooldown in seconds", roundi(shockwave_cooldown(now)), roundi(shockwave_cooldown(now + 1))]
	return ["", Global.base_speed, Global.base_speed + SPEED]

static func percent(share: float) -> String:
	return "%d%%" % roundi(share * 100)

#share of the usual cost
static func energy_cost(times: int) -> float:
	return 1 - SAVED_ENERGY * times

static func cooldown(times: int) -> float:
	return Cleave.COOLDOWN - COOLDOWN * times

static func dash_cooldown(times: int) -> float:
	return Dash.COOLDOWN - DASH_COOLDOWN * maxi(times - 1, 0)

static func shockwave_cooldown(times: int) -> float:
	return Shockwave.COOLDOWN - SHOCKWAVE_COOLDOWN * maxi(times - 1, 0)
