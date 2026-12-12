extends SceneTree
## Writes res://data/balance.tres. Run: godot --headless --path apps/pantry_merge -s res://tools/make_data.gd

const CHAINS: Array = [
	["Grain", "#e8c170", 1, 1, ["Wheat", "Flour", "Dough", "Bun", "Loaf", "Layer cake"]],
	["Berry", "#e2557a", 0, 1, ["Berry", "Berry bowl", "Jam jar", "Berry tart", "Berry pie", "Berry gateau"]],
	["Dairy", "#cfe3f2", 4, 2, ["Milk drop", "Milk bottle", "Cream", "Butter", "Cheese wheel"]],
	["Leaf", "#6cc070", 2, 4, ["Sprout", "Herb", "Salad", "Herb soup", "Garden platter"]],
	["Bean", "#a0704a", 3, 6, ["Bean", "Roasted bean", "Ground coffee", "Coffee cup", "Coffee pot"]],
]


func _init() -> void:
	var bal: MergeBalance = MergeBalance.new()
	for c: Array in CHAINS:
		var ch: MergeChain = MergeChain.new()
		ch.title = c[0]
		ch.colour = Color(c[1])
		ch.shape = c[2]
		ch.unlock_level = c[3]
		ch.tiers = PackedStringArray(c[4])
		bal.chains.append(ch)
	print("err %d" % ResourceSaver.save(bal, "res://data/balance.tres"))
	quit()
