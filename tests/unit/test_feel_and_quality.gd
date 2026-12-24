extends GutTest


func test_hit_stop_pauses_effect_time_only_briefly() -> void:
	var fx: EffectsClock = EffectsClock.new()
	fx.hit_stop(0.5)
	assert_eq(fx.advance(0.05), 0.0)
	assert_almost_eq(fx.advance(0.05), 0.01, 0.0001, "capped at 90 ms")
	assert_almost_eq(fx.advance(0.1), 0.1, 0.0001)


func test_trauma_decays_and_shake_is_bounded() -> void:
	var fx: EffectsClock = EffectsClock.new()
	fx.add_trauma(2.0)
	assert_eq(fx.trauma, 1.0)
	for i: int in 50:
		fx.advance(0.016)
		var s: Vector3 = fx.shake()
		assert_true(absf(s.x) <= EffectsClock.MAX_OFFSET and absf(s.y) <= EffectsClock.MAX_OFFSET and absf(s.z) <= EffectsClock.MAX_ROLL)
	fx.advance(3.0)
	assert_eq(fx.trauma, 0.0)
	assert_eq(fx.shake(), Vector3.ZERO)


func test_reduce_motion_and_shake_off() -> void:
	var fx: EffectsClock = EffectsClock.new()
	fx.reduce_motion = true
	fx.hit_stop(0.08)
	fx.add_trauma(1.0)
	assert_eq(fx.advance(0.02), 0.02)
	assert_eq(fx.shake(), Vector3.ZERO)
	var off: EffectsClock = EffectsClock.new()
	off.shake_level = 0
	off.add_trauma(1.0)
	assert_eq(off.trauma, 0.0)


func test_graphics_levels() -> void:
	assert_eq(Graphics.level_for(Graphics.AUTO, Graphics.Level.BALANCED), Graphics.Level.BALANCED)
	assert_eq(Graphics.level_for(Graphics.AUTO, 9), Graphics.Level.SAVER, "Auto never picks the simple board")
	assert_eq(Graphics.level_for(Graphics.SET_SIMPLE, 0), Graphics.Level.SIMPLE)
	assert_false(Graphics.is_3d(Graphics.Level.SIMPLE))
	assert_true(bool(Graphics.params(Graphics.Level.HIGH)["shadows"]))
	assert_false(bool(Graphics.params(Graphics.Level.SAVER)["idle"]))


func _feed(w: QualityWatch, ms: float, seconds: float) -> Array[String]:
	var out: Array[String] = []
	var t: float = 0.0
	while t < seconds:
		var ev: String = w.push(ms, ms / 1000.0)
		if ev != "":
			out.append(ev)
		t += ms / 1000.0
	return out


func test_quality_watch_steps_down_on_slow_frames() -> void:
	var w: QualityWatch = QualityWatch.new(Graphics.Level.HIGH)
	assert_eq(_feed(w, 16.0, 10.0).size(), 0, "smooth play changes nothing")
	var ev: Array[String] = _feed(w, 25.0, 8.0)
	assert_true(ev.has("step_down"))
	assert_true(w.level > Graphics.Level.HIGH)


func test_quality_watch_ignores_scene_change_hitch() -> void:
	var w: QualityWatch = QualityWatch.new(Graphics.Level.HIGH)
	w.reset()
	assert_eq(_feed(w, 60.0, 1.9).size(), 0)
	assert_eq(w.level, Graphics.Level.HIGH)


func test_quality_watch_offers_simple_board_once_and_never_steps_up() -> void:
	var w: QualityWatch = QualityWatch.new(Graphics.Level.SAVER)
	var ev: Array[String] = _feed(w, 40.0, 30.0)
	assert_eq(ev.count("offer_simple"), 1)
	assert_eq(w.level, Graphics.Level.SAVER)
	_feed(w, 8.0, 10.0)
	assert_eq(w.level, Graphics.Level.SAVER)
	var asked: QualityWatch = QualityWatch.new(Graphics.Level.SAVER, true)
	assert_eq(_feed(asked, 40.0, 30.0).size(), 0)


func test_haptic_patterns_stay_short() -> void:
	for name: String in ["tick", "select", "thud", "success", "error", "spawn", "merge", "serve", "level", "bonk", "unknown"]:
		var pat: Dictionary = Sfx.pattern(name)
		for pulse: Array in pat["pulses"]:
			assert_true(int(pulse[0]) <= 30, name)
			assert_between(float(pulse[1]), 0.0, 1.0)
	assert_eq((Sfx.pattern("success")["pulses"] as Array).size(), 3)


func test_merge_streak_climbs_a_semitone_capped_at_an_octave() -> void:
	assert_almost_eq(Sfx.combo_pitch(0, 0), 1.0, 0.0001)
	assert_almost_eq(Sfx.combo_pitch(0, 12) / Sfx.combo_pitch(0, 0), 2.0, 0.0001)
	assert_almost_eq(Sfx.combo_pitch(0, 40), Sfx.combo_pitch(0, 12), 0.0001)
	assert_gt(Sfx.combo_pitch(3, 0), Sfx.combo_pitch(1, 0))


func test_motion_curves_start_and_settle() -> void:
	assert_almost_eq(EffectsClock.hop(0.0), 0.0, 0.0001)
	assert_almost_eq(EffectsClock.hop(0.5), 1.0, 0.0001)
	assert_almost_eq(EffectsClock.hop(1.0), 0.0, 0.0001)
	assert_almost_eq(EffectsClock.pop(0.0), 0.0, 0.0001)
	assert_almost_eq(EffectsClock.pop(1.0), 1.0, 0.0001)
	assert_gt(EffectsClock.pop(0.45), 1.05, "goes past its size before it settles")
	assert_almost_eq(EffectsClock.squash(0.0, 0.2), 1.0, 0.0001)
	assert_almost_eq(EffectsClock.squash(1.0, 0.2), 1.0, 0.0001)
	assert_lt(EffectsClock.squash(0.3, 0.2), 0.9)


func test_spotlight_fades_and_skips_reduce_motion() -> void:
	var fx: EffectsClock = EffectsClock.new()
	assert_eq(fx.spotlight(), 0.0)
	fx.celebrate(1.0)
	fx.advance(0.3)
	assert_eq(fx.spotlight(), 1.0)
	fx.advance(1.0)
	assert_eq(fx.spotlight(), 0.0)
	fx.reduce_motion = true
	fx.celebrate(1.0)
	fx.advance(0.3)
	assert_eq(fx.spotlight(), 0.0)


func test_effects_scale_down_the_quality_ladder() -> void:
	for key: String in ["particles", "hop", "squash"]:
		var high: float = float(Graphics.params(Graphics.Level.HIGH)[key])
		var mid: float = float(Graphics.params(Graphics.Level.BALANCED)[key])
		var low: float = float(Graphics.params(Graphics.Level.SAVER)[key])
		assert_true(high > mid and mid > low, key)
	assert_false(bool(Graphics.params(Graphics.Level.SAVER)["stop"]))
