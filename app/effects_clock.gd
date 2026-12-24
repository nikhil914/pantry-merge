class_name EffectsClock
extends RefCounted
## Time for board effects. Hit stop pauses it and trauma drives a camera shake, without touching
## Engine.time_scale, so the HUD, tweens and the rules keep real time.

const MAX_STOP: float = 0.09
const DECAY: float = 0.5
## Shake at full trauma, in board units and degrees.
const MAX_OFFSET: float = 0.06
const MAX_ROLL: float = 1.5
## Shake setting: 0 off, 1 low, 2 full.
const SHAKE_SCALE: Array[float] = [0.0, 0.5, 1.0]

var time: float = 0.0
var trauma: float = 0.0
var shake_level: int = 2
var reduce_motion: bool = false
var _stop: float = 0.0
var _spot: float = 0.0
var _spot_full: float = 1.0


## Advances by real seconds and returns the effect seconds that passed (0 during a hit stop).
func advance(real_delta: float) -> float:
	trauma = maxf(0.0, trauma - DECAY * real_delta)
	_spot = maxf(0.0, _spot - real_delta)
	if _stop > 0.0:
		_stop -= real_delta
		if _stop >= 0.0:
			return 0.0
		real_delta = -_stop
		_stop = 0.0
	time += real_delta
	return real_delta


func hit_stop(seconds: float) -> void:
	if reduce_motion:
		return
	_stop = maxf(_stop, clampf(seconds, 0.0, MAX_STOP))


func stopped() -> bool:
	return _stop > 0.0


func add_trauma(amount: float) -> void:
	if reduce_motion or shake_level <= 0:
		return
	trauma = minf(1.0, trauma + amount)


## Camera offset x, y in board units and roll in degrees. Smooth, not random jumps.
func shake() -> Vector3:
	if reduce_motion or trauma <= 0.0:
		return Vector3.ZERO
	var amount: float = trauma * trauma * SHAKE_SCALE[clampi(shake_level, 0, SHAKE_SCALE.size() - 1)]
	if amount <= 0.0:
		return Vector3.ZERO
	var t: float = time * 18.0
	var nx: float = sin(t * 1.0) * 0.6 + sin(t * 2.3 + 1.7) * 0.4
	var ny: float = sin(t * 1.3 + 4.1) * 0.6 + sin(t * 2.9 + 0.3) * 0.4
	var nr: float = sin(t * 0.9 + 2.2) * 0.6 + sin(t * 2.1 + 5.0) * 0.4
	return Vector3(nx * MAX_OFFSET, ny * MAX_OFFSET, nr * MAX_ROLL) * amount


## Holds a spotlight on something new for a moment.
func celebrate(seconds: float) -> void:
	if reduce_motion:
		return
	_spot = seconds
	_spot_full = maxf(0.01, seconds)


## Spotlight strength now: rises fast, stays, then fades. 0 when there is none.
func spotlight() -> float:
	if _spot <= 0.0:
		return 0.0
	var k: float = 1.0 - _spot / _spot_full
	return clampf(minf(k / 0.15, (1.0 - k) / 0.4), 0.0, 1.0)


# Motion curves, all from k = 0 to 1

## Height of a thrown item: a parabola that peaks at 1 halfway.
static func hop(k: float) -> float:
	return 4.0 * k * (1.0 - k)


## Grows from 0 past 1, dips and settles on 1.
static func pop(k: float) -> float:
	return 1.0 - (1.0 - k) * exp(-3.2 * k) * cos(k * PI * 2.2)


## Height of something squashed by landing or by a tap: dips by depth, springs a little over, settles on 1.
static func squash(k: float, depth: float) -> float:
	return 1.0 - depth * sin(k * PI * 1.5) * (1.0 - k) * 1.5
