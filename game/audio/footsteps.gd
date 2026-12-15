## Licensed field samples, loaded once. Each surface shuffles without repeats.
extends RefCounted

const COUNTS := {
	"asphalt": 6, "concrete": 5, "wood": 5, "grass": 5, "gravel": 6, "water": 3, "splash": 4
}
var _clips := {}
var _last := {}


func _init() -> void:
	for surface in COUNTS:
		var bank: Array[AudioStreamWAV] = []
		for i in COUNTS[surface]:
			bank.append(load("res://audio/field/%s%d.wav" % [surface, i]))
		_clips[surface] = bank


func next(surface: StringName) -> AudioStreamWAV:
	var count: int = COUNTS[surface]
	var index: int = (_last.get(surface, 0) + randi_range(1, count - 1)) % count
	_last[surface] = index
	return _clips[surface][index]
