class_name WeaponDB

## Static database of every weapon in the game.
## "type" is either "gun" (spawns bullets, costs energy) or "melee"
## (arc swing in front of the wielder, free, destroys enemy bullets).

const WEAPONS: Dictionary = {
	"rusty_sword": {
		"name": "Rusty Sword", "type": "melee", "damage": 3, "energy": 0,
		"cooldown": 0.38, "range": 46.0, "length": 26.0, "width": 5.0,
		"color": Color(0.78, 0.8, 0.88),
	},
	"broad_sword": {
		"name": "Broadsword", "type": "melee", "damage": 7, "energy": 0,
		"cooldown": 0.55, "range": 62.0, "length": 34.0, "width": 7.0,
		"color": Color(0.95, 0.85, 0.5),
	},
	"bad_pistol": {
		"name": "Bad Pistol", "type": "gun", "damage": 2, "energy": 1,
		"cooldown": 0.32, "bullets": 1, "spread": 0.0, "jitter": 3.0,
		"speed": 430.0, "auto": false, "bullet_radius": 4.0,
		"bullet_color": Color(1.0, 0.9, 0.45), "length": 18.0, "width": 5.0,
		"color": Color(0.55, 0.6, 0.7), "sfx": "shoot",
	},
	"smg": {
		"name": "SMG", "type": "gun", "damage": 1, "energy": 1,
		"cooldown": 0.09, "bullets": 1, "spread": 0.0, "jitter": 9.0,
		"speed": 520.0, "auto": true, "bullet_radius": 3.0,
		"bullet_color": Color(0.7, 0.9, 1.0), "length": 20.0, "width": 5.0,
		"color": Color(0.45, 0.55, 0.65), "sfx": "shoot",
	},
	"shotgun": {
		"name": "Shotgun", "type": "gun", "damage": 2, "energy": 4,
		"cooldown": 0.75, "bullets": 5, "spread": 26.0, "jitter": 2.0,
		"speed": 380.0, "auto": false, "bullet_radius": 4.0,
		"bullet_color": Color(1.0, 0.65, 0.3), "length": 24.0, "width": 6.0,
		"color": Color(0.7, 0.45, 0.3), "sfx": "shoot_heavy",
	},
	"gatling": {
		"name": "Gatling", "type": "gun", "damage": 2, "energy": 1,
		"cooldown": 0.06, "bullets": 1, "spread": 0.0, "jitter": 8.0,
		"speed": 540.0, "auto": true, "bullet_radius": 4.0,
		"bullet_color": Color(1.0, 0.8, 0.5), "length": 28.0, "width": 7.0,
		"color": Color(0.4, 0.42, 0.5), "sfx": "shoot",
	},
	"crossbow": {
		"name": "Crossbow", "type": "gun", "damage": 6, "energy": 3,
		"cooldown": 0.8, "bullets": 1, "spread": 0.0, "jitter": 1.0,
		"speed": 700.0, "auto": false, "bullet_radius": 5.0, "pierce": 2,
		"bullet_color": Color(0.6, 1.0, 0.6), "length": 22.0, "width": 6.0,
		"color": Color(0.5, 0.38, 0.25), "sfx": "shoot",
	},
	"sniper": {
		"name": "Sniper Rifle", "type": "gun", "damage": 12, "energy": 5,
		"cooldown": 1.15, "bullets": 1, "spread": 0.0, "jitter": 0.5,
		"speed": 950.0, "auto": false, "bullet_radius": 5.0, "pierce": 1,
		"bullet_color": Color(1.0, 1.0, 1.0), "length": 32.0, "width": 5.0,
		"color": Color(0.3, 0.5, 0.4), "sfx": "shoot_heavy",
	},
	"blaster": {
		"name": "Energy Blaster", "type": "gun", "damage": 8, "energy": 5,
		"cooldown": 0.9, "bullets": 1, "spread": 0.0, "jitter": 2.0,
		"speed": 270.0, "auto": false, "bullet_radius": 9.0,
		"bullet_color": Color(0.5, 0.7, 1.0), "length": 24.0, "width": 8.0,
		"color": Color(0.35, 0.45, 0.75), "sfx": "shoot_heavy",
	},
	"twin_shot": {
		"name": "Twin Shot", "type": "gun", "damage": 2, "energy": 2,
		"cooldown": 0.3, "bullets": 2, "spread": 10.0, "jitter": 2.0,
		"speed": 460.0, "auto": false, "bullet_radius": 4.0,
		"bullet_color": Color(0.95, 0.6, 0.9), "length": 20.0, "width": 6.0,
		"color": Color(0.6, 0.4, 0.6), "sfx": "shoot",
	},
}

static func random_weapon(exclude: Array = []) -> String:
	var pool: Array[String] = []
	for id in WEAPONS:
		if not exclude.has(id):
			pool.append(id)
	if pool.is_empty():
		return "bad_pistol"
	return pool.pick_random()
