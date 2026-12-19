## Shared by the menu, config validator and render loop. Profile settings
## are independent of the frame cap and of the touch UI's native resolution.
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

var factor := 1.0
var _last := 0
var _frames := 0
var _slow := 0
var _overrun := 0.
var _fast_windows := 0
var _elapsed := 0.0


static func tier(prefs: Dictionary, key: String) -> int:
	var custom: int = CONTROLS[key].find(prefs[key]) - 1
	return LEVELS.find(prefs.quality) if custom < 0 else custom


func reset() -> void:
	factor = 1.
	_fast_windows = 0
	_last = 0
	_clear()


func _clear() -> void:
	_frames = 0
	_slow = 0
	_overrun = 0.
	_elapsed = 0.


# Use wall time, not the physics delta. A single long save or loading stall
# must not cause a costly viewport reallocation. Recovery is deliberately slow.
func sample(now: int, target: int) -> bool:
	var dt := (now - _last) * .000001
	_last = now
	if dt <= 0. or dt > .18:
		_clear()
		return false
	_elapsed += dt
	_frames += 1
	# Detect a steady near miss such as 55 FPS at a 60 FPS target.
	# Bound the contribution of a hitch so a burst of streaming work
	# at the start of a recovered window cannot trigger a second drop.
	_overrun += clampf(dt * target - 1., -.22, .22)
	if dt * target > 1.17:
		_slow += 1
	if _elapsed < 2.5:
		return false
	var previous := factor
	if _slow > _frames * .23 or _overrun > _frames * .07:
		factor = maxf(.76, factor - .08)
		_fast_windows = 0
	elif _slow < _frames * .035 and _overrun < _frames * .035:
		_fast_windows += 1
		if _fast_windows >= 3:
			factor = minf(1., factor + .08)
			_fast_windows = 0
	else:
		_fast_windows = 0
	_clear()
	return not is_equal_approx(previous, factor)
