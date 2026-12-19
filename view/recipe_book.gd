class_name RecipeBook
extends ScrollContainer
## Every family and every step, with the ones made so far drawn in full.

const TILE: float = 170.0


## With meta, the book ends with the pantry looks; on_wear(id) wears one. show_3d puts each family
## on a 3D shelf above its grid.
func setup(bal: MergeBalance, found: Discovery, level: int, meta: PantryMeta = null, on_wear: Callable = Callable(), show_3d: bool = false) -> void:
	var pal: Dictionary = Collection.palette(meta.looks.worn(meta.values()) if meta != null else Collection.DEFAULTS, Tokens.dark)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list: VBoxContainer = Ui.vbox(Tokens.space(1))
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ci: int in bal.chains.size():
		var ch: MergeChain = bal.chains[ci]
		var open: bool = ch.unlock_level <= level
		var p: PanelContainer = Ui.panel(Ui.col("surface"), Tokens.RADIUS_CARD)
		var v: VBoxContainer = Ui.vbox(12)
		var head: HBoxContainer = Ui.hbox(16)
		var t: Label = Ui.label(ch.title, Ui.fs("title"), Ui.col("ink"), HORIZONTAL_ALIGNMENT_LEFT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		var status: String = Strings.BOOK_FOUND % [found.count_in(ci), ch.tiers.size()] if open else Strings.BOOK_LOCKED % ch.unlock_level
		var st: Label = Ui.label(status, Ui.fs("label"), Ui.col("muted"))
		st.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.add_child(st)
		v.add_child(head)
		if show_3d and open:
			var shelf: ShelfShowcase = ShelfShowcase.new()
			shelf.chain = ch
			shelf.chain_index = ci
			shelf.found = found
			shelf.palette = pal
			v.add_child(shelf)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		for ti: int in ch.tiers.size():
			var known: bool = found.has(ci, ti)
			var cell: VBoxContainer = Ui.vbox(4)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var icon: ItemIcon = ItemIcon.new()
			icon.chain = ch
			icon.tier = ti
			icon.hidden_item = not known
			icon.custom_minimum_size = Vector2(TILE, TILE)
			icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(icon)
			var caption: Label = Ui.label(ch.tiers[ti] if known else Strings.BOOK_UNKNOWN, Ui.fs("caption"), Ui.col("ink") if known else Ui.col("muted"))
			cell.add_child(caption)
			cell.accessibility_name = Describe.item_line(bal, ci, ti) if known else "%s %d: %s" % [ch.title, ti + 1, Strings.BOOK_UNKNOWN]
			grid.add_child(cell)
		v.add_child(grid)
		p.add_child(v)
		list.add_child(p)
	if meta != null:
		list.add_child(MetaUi.looks_panel(meta, on_wear))
	add_child(list)
