extends Node

## Procedurally synthesized sound effects. No audio assets needed:
## every effect is a short generated waveform (sine / square / noise sweep).

const MIX_RATE := 22050

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _idx := 0

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_streams["shoot"] = _tone(880.0, 220.0, 0.08, 0.22, "square")
	_streams["shoot_heavy"] = _tone(300.0, 70.0, 0.2, 0.3, "square")
	_streams["hit"] = _tone(220.0, 60.0, 0.09, 0.3, "noise")
	_streams["hurt"] = _tone(170.0, 50.0, 0.25, 0.4, "square")
	_streams["coin"] = _tone(988.0, 1319.0, 0.09, 0.22, "sine")
	_streams["pickup"] = _tone(523.0, 1047.0, 0.16, 0.28, "sine")
	_streams["empty"] = _tone(140.0, 110.0, 0.07, 0.25, "square")
	_streams["door"] = _tone(130.0, 60.0, 0.3, 0.35, "square")
	_streams["portal"] = _tone(220.0, 880.0, 0.45, 0.3, "sine")
	_streams["explode"] = _tone(140.0, 25.0, 0.5, 0.5, "noise")
	_streams["swing"] = _tone(450.0, 900.0, 0.07, 0.18, "sine")
	_streams["boss"] = _tone(90.0, 35.0, 0.8, 0.45, "square")

func play(name: String, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var p := _players[_idx]
	_idx = (_idx + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = clampf(pitch * randf_range(0.95, 1.05), 0.1, 3.0)
	p.play()

func _tone(f0: float, f1: float, dur: float, vol: float, kind: String) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		var f := lerpf(f0, f1, t)
		phase += f / MIX_RATE
		var s := 0.0
		match kind:
			"sine":
				s = sin(TAU * phase)
			"square":
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			"noise":
				s = randf() * 2.0 - 1.0
		var env := 1.0 - t
		var v := int(clampf(s * env * vol, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.data = data
	return w
