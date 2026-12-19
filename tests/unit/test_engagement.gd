extends GutTest

var bal: MergeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _day(key: String) -> int:
	return DayKey.day_number(key)


func test_day_keys_and_seed() -> void:
	assert_eq(DayKey.from_dict({"year": 2026, "month": 3, "day": 7}), "2026-03-07")
	assert_eq(_day("2026-12-20") - _day("2026-12-19"), 1)
	assert_eq(_day("2027-01-01") - _day("2026-12-31"), 1)
	assert_eq(DayKey.from_number(_day("2026-02-28") + 1), "2026-03-01")
	assert_eq(DayKey.day_number("nope"), -1)
	assert_eq(DayKey.seed_for("g", "2026-12-19"), DayKey.seed_for("g", "2026-12-19"))
	assert_ne(DayKey.seed_for("g", "2026-12-19"), DayKey.seed_for("g", "2026-12-20"))


func test_streak_counts_days_in_a_row() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-12-01")
	assert_true(s.complete(d))
	assert_false(s.complete(d), "same day counts once")
	assert_true(s.complete(d + 1))
	assert_eq(s.current, 2)
	assert_eq(s.best, 2)
	assert_eq(s.total_days, 2)
	assert_eq(s.shown(d + 2), 2, "streak still shows on a day not done yet")


func test_streak_freeze_covers_a_missed_day_kindly() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-12-01")
	s.complete(d)
	s.complete(d + 1)
	assert_eq(s.settle(d + 3), 1)
	assert_eq(s.freezes, 1)
	assert_eq(s.take_note(), 1)
	assert_eq(s.take_note(), 0)
	s.complete(d + 3)
	assert_eq(s.current, 3, "a freeze keeps the run but adds no day")
	assert_eq(s.total_days, 3)


func test_streak_restart_keeps_best_and_total() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-12-01")
	for i: int in 4:
		s.complete(d + i)
	s.complete(d + 10)
	assert_eq(s.current, 1)
	assert_eq(s.best, 4)
	assert_eq(s.total_days, 5)
	assert_eq(s.freezes, 2, "freezes are not spent on a run that breaks anyway")


func test_streak_clock_moved_back_never_grants_or_punishes() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-12-10")
	s.complete(d)
	s.complete(d + 1)
	assert_false(s.complete(d - 3))
	assert_eq(s.settle(d - 3), 0)
	assert_eq(s.current, 2)
	assert_eq(s.total_days, 2)
	assert_true(s.complete(d + 2))
	assert_eq(s.current, 3)


func test_streak_time_zone_change_is_safe() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-12-10")
	s.complete(d)
	# Flying east can show the same date again, or skip straight to the day after.
	assert_false(s.complete(d))
	assert_true(s.complete(d + 1))
	assert_eq(s.current, 2)


func test_streak_freeze_refills_every_seven_days_played() -> void:
	var s: Streak = Streak.new()
	var d: int = _day("2026-11-01")
	s.complete(d)
	s.complete(d + 2)
	assert_eq(s.freezes, 1)
	for i: int in 5:
		s.complete(d + 3 + i)
	assert_eq(s.total_days, 7)
	assert_eq(s.freezes, 2)
	for i: int in 7:
		s.complete(d + 8 + i)
	assert_eq(s.freezes, 2, "never more than two")


func test_streak_save_round_trip() -> void:
	var s: Streak = Streak.new()
	s.complete(_day("2026-12-01"))
	var t: Streak = Streak.new()
	t.from_dict(s.to_dict())
	assert_eq(t.to_dict(), s.to_dict())


func test_specials_are_the_same_for_a_date() -> void:
	var a: Specials = Specials.new()
	var b: Specials = Specials.new()
	a.ensure("2026-12-19", bal, 3)
	b.ensure("2026-12-19", bal, 3)
	assert_eq(a.to_dict(), b.to_dict())
	assert_eq(a.goals.size(), 3)
	var kinds: Array[String] = []
	for g: Dictionary in a.goals:
		assert_false(kinds.has(str(g["kind"])), "three different kinds")
		kinds.append(str(g["kind"]))


func test_specials_stay_small_for_400_days() -> void:
	var s: Specials = Specials.new()
	var start: int = _day("2026-12-19")
	for i: int in 400:
		var level: int = 1 + i % 12
		s.ensure(DayKey.from_number(start + i), bal, level)
		for g: Dictionary in s.goals:
			match str(g["kind"]):
				"serve":
					assert_between(int(g["n"]), 3, 5)
				"fresh":
					assert_between(int(g["n"]), 2, 3)
				"merge":
					assert_between(int(g["n"]), 8, 12)
				"two":
					assert_true(level >= bal.two_item_from_level)
				"coins":
					assert_between(int(g["n"]), 10, 90)
				"make":
					var ch: int = int(g["chain"])
					assert_true(bal.chains[ch].unlock_level <= level, "make goals use open families")
					assert_true(int(g["tier"]) <= 3, "make goals need at most 8 basic items")


func test_specials_progress_swap_and_claim() -> void:
	var s: Specials = Specials.new()
	s.ensure("2026-12-19", bal, 3)
	assert_true(s.swap(0, bal, 3))
	assert_false(s.swap(1, bal, 3), "one swap a day")
	for i: int in 3:
		var g: Dictionary = s.goals[i]
		g["have"] = int(g["n"]) - 1
	assert_false(s.claim())
	for g: Dictionary in s.goals:
		g["have"] = int(g["n"])
	assert_true(s.claim())
	assert_false(s.claim(), "claimed once")


func test_specials_make_goal_needs_the_right_item() -> void:
	var s: Specials = Specials.new()
	s.goals = [{"kind": "make", "n": 1, "chain": 0, "tier": 2, "have": 0}, {"kind": "merge", "n": 2, "chain": -1, "tier": -1, "have": 0}, {"kind": "serve", "n": 3, "chain": -1, "tier": -1, "have": 0}] as Array[Dictionary]
	s.day = "2026-12-19"
	assert_eq(s.add("make", 1, 0, 1).size(), 0)
	assert_eq(s.add("make", 1, 1, 2).size(), 0)
	assert_eq(s.add("make", 1, 0, 2), [0] as Array[int])


func test_unfinished_specials_go_at_midnight() -> void:
	var s: Specials = Specials.new()
	s.ensure("2026-12-19", bal, 3)
	s.goals[0]["have"] = 1
	assert_true(s.ensure("2026-12-20", bal, 3))
	for g: Dictionary in s.goals:
		assert_eq(int(g["have"]), 0)
	assert_false(s.swapped)


func test_stats_bests() -> void:
	var st: PantryStats = PantryStats.new()
	var first: Dictionary = st.on_serve("2026-12-19", true, 50.0, 1, 6)
	assert_false(bool(first["best_day"]), "the first day is not called a new best")
	assert_false(bool(first["fastest"]))
	st.on_serve("2026-12-19", false, 10.0, 2, 6)
	var faster: Dictionary = st.on_serve("2026-12-19", true, 20.0, 1, 6)
	assert_true(bool(faster["fastest"]))
	assert_eq(st.best_day, 3)
	assert_eq(st.two_item, 1)
	var next_day: Dictionary = st.on_serve("2026-12-20", false, 10.0, 1, 3)
	assert_false(bool(next_day["best_day"]))
	assert_eq(st.today_served("2026-12-20"), 1)
	st.on_merge(2, false)
	st.on_merge(2, true)
	assert_eq(st.favourite(), 2)
	assert_eq(st.tops, 1)


func test_achievements_unlock_from_play_only() -> void:
	var a: Achievements = Achievements.new()
	assert_eq(Achievements.LIST.size(), 15)
	for entry: Array in Achievements.LIST:
		assert_false(["days", "logins", "minutes"].has(str(entry[1])), "nothing for showing up or time spent")
	var got: Array[String] = a.evaluate({"merges": 12, "served": 0, "found": 27, "found_total": 27})
	assert_true(got.has("merge_1"))
	assert_true(got.has("found_3"))
	assert_eq(a.evaluate({"merges": 12}).size(), 0, "each unlocks once")
	assert_eq(Achievements.progress("merge_2", {"merges": 40}), Vector2i(40, 100))


func test_collection_unlocks_by_stated_conditions() -> void:
	var c: Collection = Collection.new()
	assert_eq(Collection.locked_count(), 8)
	var none: Dictionary = {}
	assert_false(c.equip("walnut", none))
	assert_eq(c.worn(none)["shelf"], "oak")
	var some: Dictionary = {"found": 12}
	assert_true(c.equip("walnut", some))
	assert_eq(c.worn(some)["shelf"], "walnut")
	assert_eq(c.worn(none)["shelf"], "oak", "a look that is locked again falls back to the default")
	assert_eq(Collection.newly_unlocked({"level": 4}, {"level": 5}), ["red"] as Array[String])
	var next: Dictionary = Collection.next_unlock({"found": 11})
	assert_eq(next["id"], "walnut")
	for id: String in Collection.LOOKS:
		var look: Dictionary = Collection.LOOKS[id]
		if str(look["stat"]) != "":
			assert_true(int(look["target"]) <= 20, "every look is reachable within a few weeks")


func test_every_look_keeps_highlights_readable() -> void:
	for shelf: String in ["oak", "walnut", "mint"]:
		for wall: String in ["cream", "sage", "night"]:
			for dark: bool in [false, true]:
				var pal: Dictionary = Collection.palette({"shelf": shelf, "wall": wall, "crate": "pine", "plates": "plain"}, dark)
				for floor_key: String in ["floor_a", "floor_b"]:
					var fl: Color = pal[floor_key]
					assert_gte(Tokens.contrast(pal["highlight"], fl), 3.0, "%s %s %s highlight" % [shelf, floor_key, dark])
					assert_gte(Tokens.contrast(pal["focus"], fl), 3.0, "%s %s %s focus" % [shelf, floor_key, dark])
					assert_gte(Tokens.contrast(FoodMeshes.INK, FoodMeshes.BADGE), 4.5)


func test_meta_day_of_play() -> void:
	var m: PantryMeta = PantryMeta.new(bal)
	m.open_day("2026-12-19", 3, 4)
	assert_false(m.extras_open())
	m.specials.goals = [{"kind": "serve", "n": 1, "chain": -1, "tier": -1, "have": 0}, {"kind": "merge", "n": 1, "chain": -1, "tier": -1, "have": 0}, {"kind": "fresh", "n": 1, "chain": -1, "tier": -1, "have": 0}] as Array[Dictionary]
	var notes: Array[Dictionary] = m.on_serve("2026-12-19", 1, true, 30.0, 6, 3, 4)
	assert_true(m.extras_open())
	assert_eq(m.specials.done_count(), 2)
	notes = m.on_merge("2026-12-19", 0, 1, 3, 5)
	var kinds: Array[String] = []
	for n: Dictionary in notes:
		kinds.append(str(n["kind"]))
	assert_true(kinds.has("specials_done"))
	assert_eq(m.streak.current, 1)
	assert_eq(m.stats.specials_days, 1)
	assert_eq(m.found, 5)


func test_meta_rolls_over_at_midnight() -> void:
	var m: PantryMeta = PantryMeta.new(bal)
	m.open_day("2026-12-19", 3, 4)
	m.on_merge("2026-12-20", 0, 1, 3, 4)
	assert_eq(m.specials.day, "2026-12-20")
	assert_eq(m.stats.days_played, 2)


func test_welcome_back_after_days_away() -> void:
	var m: PantryMeta = PantryMeta.new(bal)
	m.open_day("2026-12-01", 1, 0)
	assert_false(m.welcome_back)
	m.open_day("2026-12-05", 1, 0)
	assert_true(m.welcome_back)


func test_a_1_1_save_loads_with_defaults() -> void:
	# Save written by 1.1.0: no specials, streak, stats, achievements or looks.
	var old: Dictionary = {
		"version": 1, "stars": {}, "sound": true, "haptics": true, "theme": 0, "tips": ["crate", "merge"],
		"discovered": ["0:0", "0:1", "1:0"],
		"pantry": {"chain": [], "tier": [], "energy": 21, "stamp": 1000.0, "coins": 40, "xp": 3, "level": 2, "orders": [], "rng": "0"},
	}
	var m: PantryMeta = PantryMeta.new(bal)
	m.from_save(old)
	assert_eq(m.stats.served, 0)
	assert_eq(m.streak.freezes, Streak.MAX_FREEZES)
	assert_eq(m.looks.worn(m.values()), Collection.DEFAULTS)
	m.open_day("2026-12-19", 2, 3)
	assert_eq(m.specials.goals.size(), 3)
	var saved: Dictionary = m.to_save()
	for k: String in PantryMeta.KEYS:
		assert_true(saved.has(k))
	var g: MergeGame = MergeGame.new(bal)
	g.start(1000.0)
	var d: Dictionary = g.to_dict()
	d["coins"] = 40
	assert_true(g.from_dict(d), "the 1.1 board still loads")
	assert_eq(g.coins, 40)
