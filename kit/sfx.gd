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
## Major pentatonic steps as frequency ratios, two octaves.
const PENTATONIC: Array[float] = [1.0, 1.125, 1.25, 1.5, 1.6667, 2.0, 2.25, 2.5, 3.0, 3.3333]
## Pulse length in ms per event.
const HAPTICS: Dictionary = {
	"spawn": 10,
	"merge": 25,
	"serve": 40,
	"level": 80,
	"bonk": 15,
}
const HAPTIC_MS: int = 25

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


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
	p.pitch_scale = pitch
	p.play()


## Merge tone that climbs the scale with the tier the merge made.
func merge(tier: int) -> void:
	play("merge", PENTATONIC[clampi(tier, 0, PENTATONIC.size() - 1)])


func buzz(ms: int = HAPTIC_MS) -> void:
	if Save.haptics_on():
		Input.vibrate_handheld(ms)


func feel(event: String) -> void:
	buzz(int(HAPTICS.get(event, HAPTIC_MS)))


func _make_tone(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * seconds)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var k: float = float(i) / float(count)
		var hz: float = lerpf(from_hz, to_hz, k)
		phase += TAU * hz / MIX_RATE
		var env: float = minf(1.0, k * 40.0) * (1.0 - k)
		var s: float = (sin(phase) * 0.7 + signf(sin(phase)) * 0.15) * env
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = bytes
	return wav
