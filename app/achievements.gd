class_name Achievements
extends RefCounted
## Fifteen local achievements: steady ones in tiers and one for skill. None for logging in or time.

## id: stat, target. Stats come from Pantry values (see PantryMeta.values).
const LIST: Array[Array] = [
	["merge_1", "merges", 10], ["merge_2", "merges", 100], ["merge_3", "merges", 500],
	["serve_1", "served", 10], ["serve_2", "served", 50], ["serve_3", "served", 200],
	["fresh_1", "fresh", 5], ["fresh_2", "fresh", 25], ["fresh_3", "fresh", 100],
	["found_1", "found", 10], ["found_2", "found", 20], ["found_3", "found", -1],
	["level_1", "level", 5], ["level_2", "level", 10],
	["top_1", "tops", 1],
]

var unlocked: Array[String] = []


static func target(entry: Array, values: Dictionary) -> int:
	var t: int = int(entry[2])
	return int(values.get("found_total", 27)) if t < 0 else t


## Unlocks what the values reach. Returns the ids that are new.
func evaluate(values: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for entry: Array in LIST:
		var id: String = str(entry[0])
		if unlocked.has(id):
			continue
		if int(values.get(str(entry[1]), 0)) >= target(entry, values):
			unlocked.append(id)
			out.append(id)
	return out


static func progress(id: String, values: Dictionary) -> Vector2i:
	for entry: Array in LIST:
		if str(entry[0]) == id:
			var t: int = target(entry, values)
			return Vector2i(mini(int(values.get(str(entry[1]), 0)), t), t)
	return Vector2i.ZERO


func count() -> int:
	return unlocked.size()


func to_array() -> Array:
	return unlocked.duplicate()


func from_array(a: Variant) -> void:
	unlocked.clear()
	if a is Array:
		for v: Variant in a:
			var id: String = str(v)
			for entry: Array in LIST:
				if str(entry[0]) == id and not unlocked.has(id):
					unlocked.append(id)
