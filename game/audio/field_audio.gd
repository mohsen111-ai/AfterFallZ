## Original station cues, layered wind and licensed samples. See docs/assets.md.
extends Node

const RATE := 16000
const Footsteps = preload("res://audio/footsteps.gd")

var _distant := AudioStreamPlayer.new()
var _distant_delay := 23.0
var _layers := {}
var _call_delay := 3.0
var _bank := Footsteps.new()

var _steps := AudioStreamPlayer.new()
var _water := AudioStreamPlayer.new()
var _tones := AudioStreamPlayer.new()
var _wind := AudioStreamPlayer.new()
var _click: AudioStreamWAV
var _finish: AudioStreamWAV


func _ready() -> void:
	_distant.stream = preload("res://audio/field/distant.ogg")
	for channel in [_wind, _tones, _steps, _water, _distant]:
		add_child(channel)
	_click = _sample("power", .32)
	_finish = _sample("signal", 1.34)
	_wind.stream = _sample("wind", 4)
	_wind.play()
	for key in ["night", "river", "rain", "bird"]:
		var channel := AudioStreamPlayer.new()
		var sample: AudioStreamOggVorbis = load("res://audio/field/" + key + ".ogg")
		sample.loop = key != "bird"
		channel.stream = sample
		channel.volume_db = -70
		add_child(channel)
		_layers[key] = channel
		if sample.loop:
			channel.play()


func pause_encounters(paused: bool) -> void:
	_distant.stream_paused = paused


func environment(delta: float, daylight: float, rain: float, water: float, indoors: bool) -> void:
	var shelter := .29 if indoors else 1.0
	_distant_delay -= delta
	_distant.volume_linear = lerpf(.23, .115, daylight) * shelter
	if _distant_delay <= 0:
		_distant_delay = randf_range(38, 88) + 29 * daylight
		_distant.pitch_scale = randf_range(.78, 1.12)
		_distant.play()
	_wind.volume_linear = shelter * (.76 + rain * .6)
	_layers.night.volume_linear = .105 * (1.0 - daylight) * shelter
	_layers.river.volume_linear = lerpf(
		_layers.river.volume_linear, .28 * water * shelter, minf(delta * 3, 1)
	)
	_layers.rain.volume_linear = .34 * rain * shelter
	_layers.bird.volume_linear = .18 * daylight * (1 - rain) * shelter
	_call_delay -= delta
	if _call_delay <= 0 and daylight > .68 and rain < .5:
		_layers.bird.pitch_scale = randf_range(.84, 1.09)
		_layers.bird.play()
		_call_delay = randf_range(13, 32)


func step(surface: StringName, quiet := false) -> void:
	_steps.volume_linear = .37 if quiet else .78
	_steps.stream = _bank.next(surface)
	_steps.pitch_scale = randf_range(.96, 1.04)
	_steps.play()


func splash(strong: bool) -> void:
	_water.volume_linear = .91 if strong else .58
	_water.pitch_scale = randf_range(.91, 1.06)
	_water.stream = _bank.next(&"splash")
	_water.play()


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
