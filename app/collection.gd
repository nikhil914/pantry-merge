class_name Collection
extends RefCounted
## Looks for the pantry: shelf woods, wallpapers, crates and plate sets. Each unlocks by play, with
## its condition shown while locked. Looks never change the rules or how the board reads.

const SLOTS: Array[String] = ["shelf", "wall", "crate", "plates"]
const DEFAULTS: Dictionary = {"shelf": "oak", "wall": "cream", "crate": "pine", "plates": "plain"}
## id: slot, unlock stat, target. Stats: found (items discovered), level, specials (days all specials
## were done), achievements (unlocked).
const LOOKS: Dictionary = {
	"oak": {"slot": "shelf", "stat": "", "target": 0},
	"walnut": {"slot": "shelf", "stat": "found", "target": 12},
	"mint": {"slot": "shelf", "stat": "level", "target": 8},
	"cream": {"slot": "wall", "stat": "", "target": 0},
	"sage": {"slot": "wall", "stat": "specials", "target": 3},
	"night": {"slot": "wall", "stat": "specials", "target": 10},
	"pine": {"slot": "crate", "stat": "", "target": 0},
	"red": {"slot": "crate", "stat": "level", "target": 5},
	"basket": {"slot": "crate", "stat": "achievements", "target": 6},
	"plain": {"slot": "plates", "stat": "", "target": 0},
	"blue": {"slot": "plates", "stat": "found", "target": 20},
	"gold": {"slot": "plates", "stat": "specials", "target": 14},
}
const ORDER: Array[String] = ["oak", "walnut", "mint", "cream", "sage", "night", "pine", "red", "basket", "plain", "blue", "gold"]
## Colours for the 3D shelf. Dark theme dims the room, see palette().
const PALETTE: Dictionary = {
	"oak": {"wood": Color("#c99a66"), "wood_dark": Color("#a0744a"), "floor_a": Color("#eedbbb"), "floor_b": Color("#e2cba6")},
	"walnut": {"wood": Color("#8a5a3a"), "wood_dark": Color("#6b4428"), "floor_a": Color("#eddcc4"), "floor_b": Color("#e2ceb0")},
	"mint": {"wood": Color("#7fbfa6"), "wood_dark": Color("#5c9c84"), "floor_a": Color("#f1f7f2"), "floor_b": Color("#e1eee5")},
	"cream": {"wall": Color("#f6ead6"), "wall_b": Color("#eedcc0"), "pattern": "stripes"},
	"sage": {"wall": Color("#e3ecda"), "wall_b": Color("#cfdec3"), "pattern": "check"},
	"night": {"wall": Color("#34446a"), "wall_b": Color("#44587f"), "pattern": "dots"},
	"pine": {"crate": Color("#b07a4a"), "crate_dark": Color("#7a4f2c")},
	"red": {"crate": Color("#c8453c"), "crate_dark": Color("#8f2d27")},
	"basket": {"crate": Color("#d9a95b"), "crate_dark": Color("#a7783a"), "woven": true},
	"plain": {"plate": Color("#fbf6ee"), "rim": Color("#e3d6c3")},
	"blue": {"plate": Color("#fbf6ee"), "rim": Color("#4a86c5")},
	"gold": {"plate": Color("#fffaf0"), "rim": Color("#d9a21b")},
}
## Cells that take the held item glow in this colour; the keyboard cursor uses ink.
const HIGHLIGHT: Color = Color("#2f7d3e")
const HIGHLIGHT_DARK: Color = Color("#b4f5bd")
const DARK_WOOD: float = 0.5
## Turns the pale cell colours into cocoa ones, close to the flat board's dark cells.
const DARK_FLOOR: Color = Color(0.54, 0.5, 0.47)
const DARK_WALL: float = 0.5

var equipped: Dictionary = DEFAULTS.duplicate()


func from_dict(d: Variant) -> void:
	equipped = DEFAULTS.duplicate()
	if d is Dictionary:
		var src: Dictionary = d
		for slot: String in SLOTS:
			var id: String = str(src.get(slot, ""))
			if LOOKS.has(id) and str(LOOKS[id]["slot"]) == slot:
				equipped[slot] = id


func to_dict() -> Dictionary:
	return equipped.duplicate()


static func is_unlocked(id: String, values: Dictionary) -> bool:
	if not LOOKS.has(id):
		return false
	var look: Dictionary = LOOKS[id]
	if str(look["stat"]) == "":
		return true
	return int(values.get(str(look["stat"]), 0)) >= int(look["target"])


## Wears a look if it is unlocked. Returns true when it changed.
func equip(id: String, values: Dictionary) -> bool:
	if not is_unlocked(id, values):
		return false
	var slot: String = str(LOOKS[id]["slot"])
	if equipped.get(slot, "") == id:
		return false
	equipped[slot] = id
	return true


## Equipped looks, falling back to the defaults for any that are locked again (for example after a reset).
func worn(values: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for slot: String in SLOTS:
		var id: String = str(equipped.get(slot, DEFAULTS[slot]))
		out[slot] = id if is_unlocked(id, values) else str(DEFAULTS[slot])
	return out


static func unlocked_count(values: Dictionary) -> int:
	var n: int = 0
	for id: String in LOOKS:
		if str(LOOKS[id]["stat"]) != "" and is_unlocked(id, values):
			n += 1
	return n


static func locked_count() -> int:
	var n: int = 0
	for id: String in LOOKS:
		if str(LOOKS[id]["stat"]) != "":
			n += 1
	return n


## The locked look closest to unlocking, with its progress: {"id", "have", "need"}, or {} when all are open.
static func next_unlock(values: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_k: float = -1.0
	for id: String in ORDER:
		var look: Dictionary = LOOKS[id]
		if str(look["stat"]) == "" or is_unlocked(id, values):
			continue
		var need: int = int(look["target"])
		var have: int = int(values.get(str(look["stat"]), 0))
		var k: float = float(have) / float(need)
		if k > best_k:
			best_k = k
			best = {"id": id, "have": have, "need": need}
	return best


## Newly unlocked looks between two sets of values, to announce them.
static func newly_unlocked(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: String in ORDER:
		if str(LOOKS[id]["stat"]) != "" and not is_unlocked(id, before) and is_unlocked(id, after):
			out.append(id)
	return out


## Every colour the stage needs for the worn looks, dimmed for the dark theme.
static func palette(worn_looks: Dictionary, dark: bool) -> Dictionary:
	var out: Dictionary = {}
	for slot: String in SLOTS:
		var id: String = str(worn_looks.get(slot, DEFAULTS[slot]))
		var pal: Dictionary = PALETTE.get(id, PALETTE[DEFAULTS[slot]])
		for k: String in pal:
			out[k] = pal[k]
		out["look_" + slot] = id
	if dark:
		for k: String in ["wood", "wood_dark"]:
			out[k] = (out[k] as Color).darkened(DARK_WOOD)
		for k: String in ["floor_a", "floor_b"]:
			out[k] = (out[k] as Color) * DARK_FLOOR
		for k: String in ["wall", "wall_b"]:
			out[k] = (out[k] as Color).darkened(DARK_WALL)
	out["highlight"] = HIGHLIGHT_DARK if dark else HIGHLIGHT
	out["focus"] = Tokens.DARK["ink"] if dark else Tokens.LIGHT["ink"]
	out["id"] = "%s-%s-%s-%s" % [out["look_shelf"], out["look_wall"], out["look_crate"], "dark" if dark else "light"]
	return out
