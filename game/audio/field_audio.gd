## Short original PCM cues, generated once. No network or sample libraries.
extends Node

const RATE := 16000
const Footsteps = preload("res://audio/footsteps.gd")

var _bank := Footsteps.new()

var _steps := AudioStreamPlayer.new()
var _tones := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
var _click: AudioStreamWAV
var _finish: AudioStreamWAV


func _ready() -> void:
	for channel in [_wind, _tones, _steps]:
		add_child(channel)
	_click = _sample("power", .32)
	_finish = _sample("signal", 1.34)
	_wind.stream = _sample("wind", 4)
	_wind.play()


func step(surface: StringName) -> void:
	_steps.stream = _bank.next(surface)
	_steps.pitch_scale = randf_range(.96, 1.04)
	_steps.play()


func power(done: bool) -> void:
	_tones.stream = _finish if done else _click
	_tones.play()


func _sample(kind: String, duration: float) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var count := roundi(RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 367
	var filtered := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		filtered = lerpf(filtered, noise, .055)
		var amplitude := 0.0
		match kind:
			"wind":
				amplitude = (
					filtered
					* (.083 + .026 * cos(TAU * t / duration) + .019 * sin(TAU * 3 * t / duration))
				)
			"power":
				amplitude = sin(TAU * 740 * t) * exp(-13 * t) * .21 + noise * .3 * exp(-85 * t)
			"signal":
				for note in 3:
					var u := t - .22 * note
					if u >= 0:
						amplitude += sin(TAU * [330, 495, 660][note] * u) * exp(-5 * u) * .18
		var envelope := clampf(minf(t, duration - t) * 140, 0, 1)
		pcm.encode_s16(i * 2, int(32767 * clampf(amplitude * envelope, -1, 1)))
	clip.data = pcm
	if kind == "wind":
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = count
	return clip
