## Shared by the menu, config validator and render loop. Changing render
## resolution leaves touch controls and the UI at the panel resolution.
extends RefCounted

const FPS := [30, 60, 90, 120]
const LEVELS := ["LOW", "MEDIUM", "HIGH"]
const CONTROLS := {
	"resolution": ["PRESET", "60%", "75%", "90%", "NATIVE"],
	"shadows": ["PRESET", "OFF", "NEAR", "FAR"],
	"foliage": ["PRESET", "SPARSE", "NORMAL", "DENSE"],
	"distance": ["PRESET", "SHORT", "NORMAL", "LONG"],
	"textures": ["PRESET", "ECONOMY", "BALANCED", "FULL"],
	"aa": ["PRESET", "OFF", "FXAA", "MSAA 2X", "MSAA 4X"],
	"adaptive": [false, true]
}

# The saved fields are ordinary overrides, so every choice remains editable.
const BALANCED := {
	"quality": "HIGH", "fps": 60, "resolution": "PRESET", "aa": "OFF",
	"shadows": "NEAR", "foliage": "NORMAL", "distance": "NORMAL",
	"textures": "FULL", "adaptive": true
}

var factor := 1.0
var _minimum := .76
var _refresh := 0
var _late := 0.
var _early_frames := 0
var _early_time := 0.
var _last := 0
var _frames := 0
var _slow := 0
var _overrun := 0.
var _fast_windows := 0
var _elapsed := 0.0


static func tier(prefs: Dictionary, key: String) -> int:
	var custom: int = CONTROLS[key].find(prefs[key]) - 1
	return LEVELS.find(prefs.quality) if custom < 0 else custom


static func label(prefs: Dictionary) -> String:
	var tuned := true
	for key in BALANCED:
		if prefs[key] != BALANCED[key]:
			tuned = false
			break
	if tuned:
		return "BALANCED 60"
	for key in CONTROLS:
		if key != "adaptive" and prefs[key] != "PRESET":
			return prefs.quality + " / CUSTOM"
	return prefs.quality


func reset(height := 0., refresh := 0) -> void:
	factor = 1.
	# Native on a tall panel used to bottom out above High's starting
	# resolution. Allow the same pixel budget as Low on dense displays.
	_minimum = clampf(640. / maxf(1., height), .50, .76)
	_refresh = refresh
	_fast_windows = 0
	_last = 0
	_clear()


func _clear() -> void:
	_frames = 0
	_slow = 0
	_overrun = 0.
	_elapsed = 0.
	_late = 0.
	_early_time = 0.
	_early_frames = 0


func _reduce(step: float) -> bool:
	var previous := factor
	factor = maxf(_minimum, factor - step)
	_fast_windows = 0
	_clear()
	# Reallocating the target can stall one frame. Never measure it as load.
	_last = 0
	return not is_equal_approx(previous, factor)


# React early to sustained misses. Ignore isolated streaming or save spikes.
# Wall time is independent of the physics tick and the capped simulation delta.
func sample(now: int, target: int) -> bool:
	var dt := (now - _last) * .000001
	var first := _last == 0
	_last = now
	if first or dt <= 0. or dt > .18:
		_clear()
		return false
	if _refresh > 0:
		target = mini(target, _refresh)
	var ratio := dt * target
	_elapsed += dt
	_frames += 1
	_overrun += clampf(ratio - 1., -.22, .22)
	if ratio > 1.17:
		_slow += 1
	_early_time += dt
	_early_frames += 1
	_late += clampf(ratio - 1., -.25, 1.)
	if _early_time >= .65 and _early_frames >= 10:
		var excess := _late / _early_frames
		if excess > .18 and factor > _minimum:
			return _reduce(.16 if excess > .48 else .10)
		_late = 0.
		_early_time = 0.
		_early_frames = 0
	if _elapsed < 2.5:
		return false
	if _slow > _frames * .23 or _overrun > _frames * .07:
		return _reduce(.08)
	if _slow < _frames * .035 and _overrun < _frames * .035:
		_fast_windows += 1
	else:
		_fast_windows = 0
	_clear()
	if _fast_windows >= 2 and factor < 1.:
		factor = minf(1., factor + .08)
		_fast_windows = 0
		_last = 0
		return true
	return false
