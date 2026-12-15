## Original mono footstep bank, prepared at startup. Each contact combines
## a damped heel, a lighter toe and a material-specific scuff or crunch.
extends RefCounted

const RATE := 16000
const TAKES := 3
const SURFACES := [&"asphalt", &"concrete", &"gravel", &"grass", &"wood"]
var _clips := {}
var _last := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 7401
	for surface in SURFACES:
		var variants: Array[AudioStreamWAV] = []
		for i in TAKES:
			variants.append(_synthesize(surface))
		_clips[surface] = variants


func next(surface: StringName) -> AudioStreamWAV:
	var index := (_last.get(surface, 0) as int) + _rng.randi_range(1, TAKES - 1)
	index %= TAKES
	_last[surface] = index
	return _clips[surface][index]


func _synthesize(surface: StringName) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	var count := roundi(RATE * .29)
	var data := PackedByteArray()
	data.resize(count * 2)
	var soft := surface == &"grass"
	var solid := surface == &"concrete"
	var loose := surface == &"gravel"
	var tone := _rng.randf_range(84, 112) * (1.4 if solid else 1.0)
	var toe_at := _rng.randf_range(.058, .091)
	var low := 0.0
	var mid := 0.0
	var grit := 0.0
	var burst := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1, 1)
		low = lerpf(low, noise, .05)
		mid = lerpf(mid, noise, .31)
		var toe := maxf(0, t - toe_at)
		var heel := exp(-32 * t)
		var contact := heel + .61 * minf(1, toe * 185) * exp(-30 * toe)
		var thump := sin(TAU * tone * t) * heel + .43 * sin(TAU * tone * .83 * toe) * exp(-38 * toe)
		var sample := .19 * thump + .39 * low * contact
		if soft:
			# A quiet impact under a pair of longer, brushing leaf sounds.
			var brush := minf(1, t * 38) * exp(-12 * t) + minf(1, toe * 32) * exp(-18 * toe)
			sample = sample * .53 + (mid - low) * brush * .32
		elif loose:
			# Many small independent stone impacts, clustered around heel and toe.
			if _rng.randf() < .026 * contact:
				burst = _rng.randf_range(.13, .46)
			burst *= .976
			grit = .4 * grit + burst * noise
			sample = sample * .7 + grit + .11 * (noise - mid) * contact
		elif surface == &"wood":
			sample += .21 * sin(TAU * 176 * t) * exp(-22 * t) + .13 * mid * contact
		elif solid:
			sample += (
				.23 * (noise - mid) * exp(-110 * t) + .09 * sin(TAU * tone * 3.1 * t) * exp(-25 * t)
			)
		else:
			sample += .23 * mid * contact + .07 * (noise - mid) * exp(-18 * t)
		var fade := clampf(minf(t, .29 - t) * 640, 0, 1)
		data.encode_s16(i * 2, roundi(32767 * clampf(sample * fade, -1, 1)))
	clip.data = data
	return clip
