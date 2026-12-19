class_name QualityWatch
extends RefCounted
## Watches frame times on the play screen when Graphics is Auto. If the slowest tenth of frames
## stays over 20 ms for 3 seconds it steps down one level (High, Balanced, Saver). If Saver still
## misses 33 ms for 5 seconds it asks once whether to use the Simple board. It never steps up
## during a session and never switches to the Simple board by itself.

const WINDOW: int = 180
const SETTLE: float = 2.0
const STEP_MS: float = 20.0
const STEP_HOLD: float = 3.0
const SIMPLE_MS: float = 33.0
const SIMPLE_HOLD: float = 5.0
const CHECK_EVERY: int = 15

var level: int = Graphics.Level.HIGH
## Set once the Simple board was offered, so it is never asked twice.
var offered: bool = false
var _frames: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _since_change: float = 0.0
var _over: float = 0.0
var _count: int = 0
var _p90: float = 0.0


func _init(start_level: int = Graphics.Level.HIGH, already_offered: bool = false) -> void:
	level = clampi(start_level, Graphics.Level.HIGH, Graphics.Level.SAVER)
	offered = already_offered
	_frames.resize(WINDOW)


## Call after a scene change; the first seconds after one are ignored.
func reset() -> void:
	_since_change = 0.0
	_over = 0.0
	_count = 0
	_next = 0


## Adds one frame. Returns "step_down", "offer_simple" or "".
func push(frame_ms: float, delta: float) -> String:
	if _since_change < SETTLE:
		_since_change += delta
		return ""
	_frames[_next] = frame_ms
	_next = (_next + 1) % WINDOW
	_count = mini(_count + 1, WINDOW)
	if _count < 60:
		return ""
	if _count % CHECK_EVERY == 0 or _next % CHECK_EVERY == 0:
		_p90 = percentile(90.0)
	if level < Graphics.Level.SAVER:
		_over = _over + delta if _p90 > STEP_MS else 0.0
		if _over >= STEP_HOLD:
			level += 1
			reset()
			return "step_down"
	elif not offered:
		_over = _over + delta if _p90 > SIMPLE_MS else 0.0
		if _over >= SIMPLE_HOLD:
			offered = true
			_over = 0.0
			return "offer_simple"
	return ""


func percentile(p: float) -> float:
	if _count <= 0:
		return 0.0
	var arr: Array[float] = []
	for i: int in _count:
		arr.append(_frames[i])
	arr.sort()
	var idx: int = clampi(int(ceil(p / 100.0 * float(arr.size()))) - 1, 0, arr.size() - 1)
	return arr[idx]
