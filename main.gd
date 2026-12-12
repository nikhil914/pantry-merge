extends Shell

var balance: MergeBalance = load("res://data/balance.tres")


func app_title() -> String:
	return "Pantry Merge"


func tagline() -> String:
	return "Merge ingredients into treats and fill the orders."


func accent() -> Color:
	return Color("#f0a04b")


func play_label() -> String:
	return "Open the pantry"


func title_extras(box: VBoxContainer) -> void:
	var saved: Variant = Save.get_value("pantry")
	if saved is Dictionary:
		var d: Dictionary = saved
		box.add_child(Ui.label("Level %d, %d coins" % [int(d.get("level", 1)), int(d.get("coins", 0))], Ui.FONT, Ui.GOLD))


func make_game(_level: int) -> Control:
	var view: PantryView = PantryView.new()
	view.setup(balance)
	return view
