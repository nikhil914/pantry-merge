class_name PantryMeta
extends RefCounted
## What sits around the board: Today's specials, the streak, stats, achievements and looks.
## The view tells it what happened; it answers with notes for the player (a goal done, a new look).
## Rewards are looks only: energy, coins and orders stay exactly as the rules have them.

const KEYS: Array[String] = ["stats", "streak", "specials", "achievements", "looks"]

var bal: MergeBalance
var stats: PantryStats = PantryStats.new()
var streak: Streak = Streak.new()
var specials: Specials = Specials.new()
var achievements: Achievements = Achievements.new()
var looks: Collection = Collection.new()
var level: int = 1
var found: int = 0
var found_total: int = 0
## True when the player opened the game after two or more days away.
var welcome_back: bool = false


func _init(balance: MergeBalance) -> void:
	bal = balance
	for ch: MergeChain in bal.chains:
		found_total += ch.tiers.size()


func from_save(data: Dictionary) -> void:
	stats.from_dict(data.get("stats"))
	streak.from_dict(data.get("streak"))
	specials.from_dict(data.get("specials"))
	achievements.from_array(data.get("achievements"))
	looks.from_dict(data.get("looks"))


func to_save() -> Dictionary:
	return {
		"stats": stats.to_dict(), "streak": streak.to_dict(), "specials": specials.to_dict(),
		"achievements": achievements.to_array(), "looks": looks.to_dict(),
	}


## Extras (specials, looks, stats) show once the first order is served.
func extras_open() -> bool:
	return stats.served > 0


## Call when the game opens or a new day starts. Settles the streak and makes today's specials.
func open_day(key: String, player_level: int, found_count: int) -> void:
	level = player_level
	found = found_count
	var today: int = DayKey.day_number(key)
	var last: int = DayKey.day_number(stats.last_played)
	welcome_back = last >= 0 and today - last >= 2
	stats.touch_day(key)
	streak.settle(today)
	specials.ensure(key, bal, level)
	achievements.evaluate(values())


func values() -> Dictionary:
	return {
		"found": found, "found_total": found_total, "level": level, "specials": stats.specials_days,
		"achievements": achievements.count(), "merges": stats.merges, "served": stats.served,
		"fresh": stats.fresh, "tops": stats.tops,
	}


## A merge made (chain, tier).
func on_merge(key: String, chain: int, tier: int, player_level: int, found_count: int) -> Array[Dictionary]:
	var before: Dictionary = values()
	_roll(key, player_level)
	found = found_count
	stats.on_merge(chain, tier >= bal.chains[chain].tiers.size() - 1)
	var notes: Array[Dictionary] = []
	for i: int in specials.add("merge"):
		notes.append({"kind": "goal", "index": i})
	for i: int in specials.add("make", 1, chain, tier):
		notes.append({"kind": "goal", "index": i})
	return _finish(key, before, notes)


## A new item from the crate, which may be a discovery.
func on_spawn(key: String, player_level: int, found_count: int) -> Array[Dictionary]:
	var before: Dictionary = values()
	_roll(key, player_level)
	found = found_count
	stats.crate_taps += 1
	return _finish(key, before, [])


## An order served.
func on_serve(key: String, items: int, was_fresh: bool, seconds: float, coins: int, player_level: int, found_count: int) -> Array[Dictionary]:
	var before: Dictionary = values()
	_roll(key, player_level)
	var notes: Array[Dictionary] = []
	var bests: Dictionary = stats.on_serve(key, was_fresh, seconds, items, coins)
	level = player_level
	found = found_count
	if bool(bests["best_day"]):
		notes.append({"kind": "best_day"})
	if bool(bests["fastest"]):
		notes.append({"kind": "fastest"})
	for i: int in specials.add("serve"):
		notes.append({"kind": "goal", "index": i})
	if was_fresh:
		for i: int in specials.add("fresh"):
			notes.append({"kind": "goal", "index": i})
	if items >= 2:
		for i: int in specials.add("two"):
			notes.append({"kind": "goal", "index": i})
	for i: int in specials.add("coins", coins):
		notes.append({"kind": "goal", "index": i})
	return _finish(key, before, notes)


func swap(i: int) -> bool:
	return specials.swap(i, bal, level)


func _roll(key: String, player_level: int) -> void:
	level = player_level
	if specials.day != key:
		open_day(key, player_level, found)


func _finish(key: String, before: Dictionary, notes: Array[Dictionary]) -> Array[Dictionary]:
	if specials.claim():
		stats.specials_days += 1
		streak.complete(DayKey.day_number(key))
		notes.append({"kind": "specials_done"})
	for id: String in achievements.evaluate(values()):
		notes.append({"kind": "achievement", "id": id})
	for id: String in Collection.newly_unlocked(before, values()):
		notes.append({"kind": "look", "id": id})
	return notes
