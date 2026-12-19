extends Node
## Short synthesised tones and haptic pulses. Both respect the saved settings.

const MIX_RATE: int = 22050
const VOLUME_DB: float = -10.0
const PLAYERS: int = 8
## name: [start Hz, end Hz, seconds]
const TONES: Dictionary = {
	"tap": [720.0, 640.0, 0.05],
	"good": [520.0, 880.0, 0.12],
	"bad": [220.0, 140.0, 0.18],
	"win": [440.0, 1320.0, 0.45],
	"lose": [330.0, 110.0, 0.5],
	"coin": [990.0, 1480.0, 0.08],
	"spawn": [380.0, 620.0, 0.07],
	"merge": [523.25, 523.25, 0.16],
	"swap": [600.0, 480.0, 0.06],
	"bonk": [180.0, 120.0, 0.14],
	"serve": [880.0, 1760.0, 0.18],
	"level": [392.0, 1568.0, 0.55],
	"sheet": [500.0, 560.0, 0.05],
}
## Tones that get a small random pitch so repeats do not sound mechanical.
const JITTER: Array[String] = ["tap", "coin", "spawn", "swap", "bonk"]
## Major pentatonic steps as frequency ratios, two octaves.
const PENTATONIC: Array[float] = [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0, 2.25, 2.5, 3.0, 3.3333]
## Merges within this many ms of the last one climb a semitone, up to an octave.
const COMBO_MS: int = 1500
const COMBO_MAX: int = 12
## Haptic patterns: pulses of [ms, amplitude 0..1], with the gap in ms between pulses.
const PATTERNS: Dictionary = {
	"tick": {"pulses": [[12, 0.35]], "gap": 0},
	"select": {"pulses": [[15, 0.5]], "gap": 0},
	"thud": {"pulses": [[25, 0.8]], "gap": 0},
	"success": {"pulses": [[12, 0.5], [12, 0.5], [12, 0.5]], "gap": 70},
	"error": {"pulses": [[20, 0.7], [20, 0.7]], "gap": 90},
}
## Older event names, kept so every caller maps to a pattern.
const ALIASES: Dictionary = {"spawn": "tick", "merge": "select", "serve": "success", "level": "success", "bonk": "error"}
const MAX_PULSE_MS: int = 30

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _combo: int = 0
var _last_merge: int = -100000


func _ready() -> void:
	for key: String in TONES:
		var t: Array = TONES[key]
		_streams[key] = _make_tone(float(t[0]), float(t[1]), float(t[2]))
	for i: int in PLAYERS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


func play(tone: String, pitch: float = 1.0) -> void:
	if not Save.sound_on() or not _streams.has(tone):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[tone]
	p.pitch_scale = pitch * (randf_range(0.97, 1.03) if JITTER.has(tone) else 1.0)
	p.play()


## Merge tone that climbs the scale with the tier the merge made, and a semitone more for each quick
## merge in a row.
func merge(tier: int) -> void:
	var now: int = Time.get_ticks_msec()
	_combo = mini(_combo + 1, COMBO_MAX) if now - _last_merge <= COMBO_MS else 0
	_last_merge = now
	play("merge", combo_pitch(tier, _combo))


static func combo_pitch(tier: int, combo: int) -> float:
	return PENTATONIC[clampi(tier, 0, PENTATONIC.size() - 1)] * pow(2.0, float(clampi(combo, 0, COMBO_MAX)) / 12.0)


## A single short pulse, capped at MAX_PULSE_MS.
func buzz(ms: int = 15, amplitude: float = 0.5) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(mini(ms, MAX_PULSE_MS), amplitude)


## Plays a named haptic pattern: tick, select, thud, success or error.
func feel(event: String) -> void:
	if not Save.haptics_on():
		return
	var pat: Dictionary = pattern(event)
	var pulses: Array = pat["pulses"]
	for i: int in pulses.size():
		var pulse: Array = pulses[i]
		if i == 0:
			buzz(int(pulse[0]), float(pulse[1]))
		else:
			get_tree().create_timer(float(int(pat["gap"]) * i) / 1000.0).timeout.connect(buzz.bind(int(pulse[0]), float(pulse[1])))


static func pattern(event: String) -> Dictionary:
	var key: String = str(ALIASES.get(event, event))
	return PATTERNS.get(key, PATTERNS["tick"])


func _make_tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	var click: int = int(MIX_RATE * 0.006)
	var seed_v: int = 12345
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 40.0) * (1.0 - k)
		var s: float = (sin(phase) * 0.7 + signf(sin(phase)) * 0.15) * env
		# A soft click on top of the body, so taps land crisply.
		if i < click:
			seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
			var noise: float = float(seed_v % 2000) / 1000.0 - 1.0
			s += noise * 0.18 * (1.0 - float(i) / float(click))
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
