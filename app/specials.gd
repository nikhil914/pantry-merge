class_name Specials
extends RefCounted
## Today's specials: three small goals a day, picked from the date seed and the player's level, with
## one free swap. Finishing all three is what counts toward the streak and some looks. Goals that are
## not finished simply go at midnight.

const GAME: String = "pantry-merge"
const COUNT: int = 3
## Goal kinds. serve: orders served; fresh: orders served while fresh; merge: merges; make: make one
## item (chain, tier); two: two-item orders served; coins: coins earned from orders.
const KINDS: Array[String] = ["serve", "fresh", "merge", "make", "two", "coins"]

var day: String = ""
## Each goal: {"kind", "n", "chain", "tier", "have"}.
var goals: Array[Dictionary] = []
var swapped: bool = false
## True once all three were done today and the day was counted.
var claimed: bool = false


## Makes today's goals if the saved ones are from another day. Returns true when it made new ones.
func ensure(key: String, bal: MergeBalance, level: int) -> bool:
	if key == day and goals.size() == COUNT:
		return false
	day = key
	swapped = false
	claimed = false
	goals.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = DayKey.seed_for(GAME, key)
	var pool: Array[String] = kinds_for(bal, level)
	for i: int in COUNT:
		var kind: String = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(kind)
		goals.append(make_goal(kind, bal, level, rng))
	return true


static func kinds_for(bal: MergeBalance, level: int) -> Array[String]:
	var out: Array[String] = ["serve", "fresh", "merge", "make", "coins"]
	if level >= bal.two_item_from_level:
		out.append("two")
	return out


static func make_goal(kind: String, bal: MergeBalance, level: int, rng: RandomNumberGenerator) -> Dictionary:
	var g: Dictionary = {"kind": kind, "n": 1, "chain": -1, "tier": -1, "have": 0}
	match kind:
		"serve":
			g["n"] = rng.randi_range(3, 5)
		"fresh":
			g["n"] = rng.randi_range(2, 3)
		"merge":
			g["n"] = rng.randi_range(8, 12)
		"two":
			g["n"] = rng.randi_range(1, 2)
		"coins":
			g["n"] = 5 * int(round((15.0 + float(mini(level, 12)) * 5.0) * rng.randf_range(0.9, 1.1) / 5.0))
		"make":
			var open: Array[int] = []
			for i: int in bal.chains.size():
				if bal.chains[i].unlock_level <= level:
					open.append(i)
			var ch: int = open[rng.randi_range(0, open.size() - 1)]
			var top: int = bal.chains[ch].tiers.size() - 1
			g["chain"] = ch
			g["tier"] = mini(2 if level < 4 else 3, top)
	return g


## Replaces one unfinished goal with another kind, once a day. Returns true when it swapped.
func swap(i: int, bal: MergeBalance, level: int) -> bool:
	if swapped or i < 0 or i >= goals.size() or is_done(i):
		return false
	var used: Array[String] = []
	for g: Dictionary in goals:
		used.append(str(g["kind"]))
	var pool: Array[String] = []
	for k: String in kinds_for(bal, level):
		if not used.has(k):
			pool.append(k)
	if pool.is_empty():
		return false
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = DayKey.seed_for(GAME, day) + 7919 * (i + 1)
	goals[i] = make_goal(pool[rng.randi_range(0, pool.size() - 1)], bal, level, rng)
	swapped = true
	return true


func is_done(i: int) -> bool:
	return int(goals[i]["have"]) >= int(goals[i]["n"])


func done_count() -> int:
	var n: int = 0
	for i: int in goals.size():
		if is_done(i):
			n += 1
	return n


func all_done() -> bool:
	return goals.size() == COUNT and done_count() == COUNT


## Adds progress. Returns the indices of goals finished by this event.
func add(kind: String, amount: int = 1, chain: int = -1, tier: int = -1) -> Array[int]:
	var out: Array[int] = []
	for i: int in goals.size():
		var g: Dictionary = goals[i]
		if str(g["kind"]) != kind or is_done(i):
			continue
		if kind == "make" and (int(g["chain"]) != chain or int(g["tier"]) != tier):
			continue
		g["have"] = mini(int(g["n"]), int(g["have"]) + amount)
		if is_done(i):
			out.append(i)
	return out


## Marks the day counted. Returns true the first time all three are done today.
func claim() -> bool:
	if claimed or not all_done():
		return false
	claimed = true
	return true


func to_dict() -> Dictionary:
	return {"day": day, "goals": goals.duplicate(true), "swapped": swapped, "claimed": claimed}


func from_dict(d: Variant) -> void:
	day = ""
	goals.clear()
	swapped = false
	claimed = false
	if not d is Dictionary:
		return
	var s: Dictionary = d
	day = str(s.get("day", ""))
	swapped = bool(s.get("swapped", false))
	claimed = bool(s.get("claimed", false))
	for g: Variant in s.get("goals", []):
		if g is Dictionary and KINDS.has(str((g as Dictionary).get("kind", ""))):
			var gd: Dictionary = g
			goals.append({"kind": str(gd["kind"]), "n": maxi(1, int(gd.get("n", 1))), "chain": int(gd.get("chain", -1)), "tier": int(gd.get("tier", -1)), "have": maxi(0, int(gd.get("have", 0)))})
	if goals.size() != COUNT:
		goals.clear()
		day = ""
