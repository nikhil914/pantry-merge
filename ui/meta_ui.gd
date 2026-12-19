class_name MetaUi
extends RefCounted
## Words and panels for Today's specials, the streak, looks, achievements and stats.


static func goal_text(g: Dictionary, bal: MergeBalance) -> String:
	var n: int = int(g["n"])
	match str(g["kind"]):
		"serve":
			return Strings.GOAL_SERVE % n
		"fresh":
			return Strings.GOAL_FRESH % n
		"merge":
			return Strings.GOAL_MERGE % n
		"make":
			return Strings.GOAL_MAKE % Describe.item_name(bal, int(g["chain"]), int(g["tier"]))
		"two":
			return Strings.GOAL_TWO_ONE if n == 1 else Strings.GOAL_TWO % n
		"coins":
			return Strings.GOAL_COINS % n
	return ""


static func look_name(id: String) -> String:
	return str(Strings.LOOK_NAMES.get(id, id))


static func look_need(id: String) -> String:
	var look: Dictionary = Collection.LOOKS[id]
	return str(Strings.LOOK_NEED.get(str(look["stat"]), "%d")) % int(look["target"])


static func ach_need(entry: Array, values: Dictionary) -> String:
	var stat: String = str(entry[1])
	var text: String = str(Strings.ACH_NEED.get(stat, ""))
	return text % Achievements.target(entry, values) if text.contains("%d") else text


static func clock_text(seconds: float) -> String:
	var s: int = int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]


static func streak_line(meta: PantryMeta, today: int) -> String:
	if meta.streak.best == 0:
		return Strings.STREAK_START
	return Strings.STREAK_LINE % [meta.streak.shown(today), meta.streak.best, meta.stats.days_played]


## Today's specials with their progress. on_swap(i) is called for the swap button; pass an invalid
## Callable to leave swapping out.
static func specials_card(meta: PantryMeta, on_swap: Callable) -> PanelContainer:
	var p: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
	var v: VBoxContainer = Ui.vbox(12)
	var head: HBoxContainer = Ui.hbox(12)
	head.add_child(UiIcons.Glyph.new("star", Ui.col("gold"), 56))
	var t: Label = Ui.label(Strings.SPECIALS, Ui.fs("body"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var sp: Specials = meta.specials
	var count: Label = Ui.label(Strings.SPECIALS_PROGRESS % sp.done_count(), Ui.fs("label"), Ui.col("muted"))
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(count)
	v.add_child(head)
	for i: int in sp.goals.size():
		var g: Dictionary = sp.goals[i]
		var row: HBoxContainer = Ui.hbox(12)
		var done: bool = sp.is_done(i)
		var mark: UiIcons.Glyph = UiIcons.Glyph.new("check" if done else "plus", Ui.col("success") if done else Ui.col("muted"), 44)
		row.add_child(mark)
		var text: String = goal_text(g, meta.bal)
		var l: Label = Ui.label(text, Ui.fs("label"), Ui.col("ink") if not done else Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var prog: Label = Ui.label(Strings.GOAL_COUNT % [int(g["have"]), int(g["n"])], Ui.fs("label"), Ui.col("muted"))
		prog.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(prog)
		if on_swap.is_valid() and not sp.swapped and not done:
			var idx: int = i
			var b: Button = Ui.button(Strings.SWAP, func() -> void: on_swap.call(idx), 0.0, "SecondaryButton")
			b.custom_minimum_size = Vector2(0, 96)
			b.accessibility_name = "%s: %s" % [Strings.SWAP_NAME, text]
			row.add_child(b)
		row.accessibility_name = "%s, %s" % [text, Strings.GOAL_COUNT % [int(g["have"]), int(g["n"])]]
		v.add_child(row)
	var today: int = DayKey.day_number(sp.day)
	v.add_child(Ui.label(streak_line(meta, today), Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	p.add_child(v)
	return p


## The locked look closest to opening, with a bar.
static func next_look_row(meta: PantryMeta) -> Control:
	var next: Dictionary = Collection.next_unlock(meta.values())
	if next.is_empty():
		return Ui.label(Strings.ALL_LOOKS, Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT)
	var v: VBoxContainer = Ui.vbox(8)
	var id: String = str(next["id"])
	v.add_child(Ui.label(Strings.NEXT_LOOK % look_name(id), Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(Ui.label(Strings.NEXT_LOOK_PROGRESS % [look_need(id), int(next["have"]), int(next["need"])], Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(bar(int(next["have"]), int(next["need"])))
	return v


static func bar(have: int, need: int) -> ProgressBar:
	var pb: ProgressBar = ProgressBar.new()
	pb.show_percentage = false
	pb.max_value = maxi(1, need)
	pb.value = mini(have, need)
	pb.custom_minimum_size = Vector2(0, 18)
	pb.add_theme_stylebox_override("background", Ui.box(Ui.col("surface_alt"), 9))
	var fill: StyleBoxFlat = Ui.box(Ui.col("primary"), 9)
	fill.content_margin_left = 0
	fill.content_margin_right = 0
	pb.add_theme_stylebox_override("fill", fill)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb


## Rows of looks per slot; on_wear(id) wears an unlocked look.
static func looks_panel(meta: PantryMeta, on_wear: Callable) -> VBoxContainer:
	var v: VBoxContainer = Ui.vbox(Tokens.space(1))
	v.add_child(Ui.label(Strings.LOOKS, Ui.fs("title"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
	v.add_child(Ui.label(Strings.LOOKS_BODY, Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	var values: Dictionary = meta.values()
	var worn: Dictionary = meta.looks.worn(values)
	for slot: String in Collection.SLOTS:
		var p: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
		var col: VBoxContainer = Ui.vbox(10)
		col.add_child(Ui.label(str(Strings.LOOK_SLOTS[slot]), Ui.fs("body"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
		for id: String in Collection.ORDER:
			if str(Collection.LOOKS[id]["slot"]) != slot:
				continue
			var row: HBoxContainer = Ui.hbox(12)
			var open: bool = Collection.is_unlocked(id, values)
			var swatch: ColorRect = ColorRect.new()
			swatch.custom_minimum_size = Vector2(56, 56)
			swatch.color = _swatch(id) if open else Color(Ui.col("muted"), 0.35)
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(swatch)
			var tv: VBoxContainer = Ui.vbox(2)
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_child(Ui.label(look_name(id), Ui.fs("label"), Ui.col("ink") if open else Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
			if not open:
				var look: Dictionary = Collection.LOOKS[id]
				var have: int = int(values.get(str(look["stat"]), 0))
				tv.add_child(Ui.label("%s · %s" % [look_need(id), Strings.LOOK_PROGRESS % [mini(have, int(look["target"])), int(look["target"])]], Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
			row.add_child(tv)
			if open:
				var wearing: bool = str(worn[slot]) == id
				var look_id: String = id
				var b: Button = Ui.button(Strings.LOOK_WEARING if wearing else Strings.LOOK_WEAR, func() -> void: on_wear.call(look_id), 220.0, "SuccessButton" if wearing else "SecondaryButton")
				b.disabled = wearing
				b.accessibility_name = "%s: %s" % [look_name(id), b.text]
				row.add_child(b)
			else:
				row.accessibility_name = "%s, %s" % [look_name(id), look_need(id)]
			col.add_child(row)
		p.add_child(col)
		v.add_child(p)
	return v


static func _swatch(id: String) -> Color:
	var pal: Dictionary = Collection.PALETTE.get(id, {})
	for k: String in ["wood", "wall_b", "crate", "rim"]:
		if pal.has(k):
			return pal[k]
	return Ui.col("surface_alt")


## Achievements with progress bars, and the local stats.
static func trophies(meta: PantryMeta, today: int) -> VBoxContainer:
	var v: VBoxContainer = Ui.vbox(Tokens.space(1))
	var values: Dictionary = meta.values()
	var sp: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	var st: PantryStats = meta.stats
	var fav: int = st.favourite()
	var cells: Array[String] = [
		str(st.days_played), str(meta.streak.shown(today)), str(meta.streak.best), "%d" % meta.streak.freezes,
		str(st.served), str(st.fresh), str(st.best_day),
		clock_text(st.fastest_fresh) if st.fastest_fresh > 0.0 else Strings.NONE_YET, str(st.merges),
		"%d of %d" % [meta.found, meta.found_total], meta.bal.chains[fav].title if fav >= 0 else Strings.NONE_YET,
	]
	for i: int in Strings.STAT_ROWS.size():
		var l: Label = Ui.label(Strings.STAT_ROWS[i], Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(l)
		var val: Label = Ui.label(cells[i], Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_RIGHT)
		val.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(val)
	var sv: VBoxContainer = Ui.vbox(12)
	sv.add_child(Ui.label(Strings.STATS, Ui.fs("body"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
	sv.add_child(grid)
	sv.add_child(Ui.label(Strings.STATS_LOCAL, Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	sp.add_child(sv)
	v.add_child(sp)
	v.add_child(Ui.label(Strings.ACHIEVEMENTS_COUNT % [meta.achievements.count(), Achievements.LIST.size()], Ui.fs("label"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
	for entry: Array in Achievements.LIST:
		var id: String = str(entry[0])
		var got: bool = meta.achievements.unlocked.has(id)
		var p: PanelContainer = Ui.panel(Ui.col("surface") if got else Ui.col("surface_alt"), Tokens.RADIUS_CARD)
		var row: HBoxContainer = Ui.hbox(16)
		row.add_child(UiIcons.Glyph.new("star" if got else "plus", Ui.col("gold") if got else Ui.col("muted"), 56))
		var tv: VBoxContainer = Ui.vbox(6)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(Ui.label(str(Strings.ACH_NAMES.get(id, id)), Ui.fs("label"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT))
		tv.add_child(Ui.label(ach_need(entry, values), Ui.fs("caption"), Ui.col("muted"), HORIZONTAL_ALIGNMENT_LEFT))
		var prog: Vector2i = Achievements.progress(id, values)
		if not got:
			tv.add_child(bar(prog.x, prog.y))
		row.add_child(tv)
		var pl: Label = Ui.label(Strings.LOOK_PROGRESS % [prog.x, prog.y], Ui.fs("caption"), Ui.col("muted"))
		pl.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(pl)
		p.accessibility_name = "%s, %s, %s" % [Strings.ACH_NAMES.get(id, id), ach_need(entry, values), Strings.LOOK_PROGRESS % [prog.x, prog.y]]
		p.add_child(row)
		v.add_child(p)
	return v
