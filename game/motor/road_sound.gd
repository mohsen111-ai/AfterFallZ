## One loop per surface. Blend without restarting when crossing the verge.
extends AudioStreamPlayer

var _asphalt := AudioStreamPlayer.new()
var _gravel := AudioStreamPlayer.new()
var _bump := AudioStreamPlayer.new()
var _mix := 0.0
var _rpm := 1.0


func _ready() -> void:
	stream = preload("res://audio/field/motor.ogg")
	_asphalt.stream = preload("res://audio/field/tarmac.ogg")
	_gravel.stream = preload("res://audio/field/grit.ogg")
	_bump.stream = preload("res://audio/field/thud.ogg")
	for layer in [_asphalt, _gravel, _bump]:
		add_child(layer)


func silence() -> void:
	stop()
	_asphalt.stop()
	_gravel.stop()
	_bump.stop()
	_rpm = 1.0


func bump(speed: float) -> void:
	if speed >= 1.6:
		_bump.pitch_scale = .7
		_bump.volume_db = -14 + minf(10, speed * .7)
		_bump.play()


func mix_road(
	delta: float, speed: float, gear: int, pedal: float, rough: bool, pitch: float
) -> void:
	var target: float = .82 + .15 * pedal + speed * .21 / [1.24, 1.0, 1.78, 2.58][gear]
	_rpm = move_toward(_rpm, target, delta * (3.8 if target < _rpm else 2.6))
	pitch_scale = _rpm * pitch
	volume_db = -22 + pedal * 5 + minf(speed * .24, 4)
	_mix = move_toward(_mix, float(rough), delta * 4.3)
	var volume := smoothstep(0, 5, speed) * (.10 + speed * .005)
	_surface(_asphalt, volume * (1 - _mix), speed)
	_surface(_gravel, volume * _mix * 1.15, speed)


func _surface(layer: AudioStreamPlayer, gain: float, speed: float) -> void:
	if gain < .001:
		layer.stop()
		return
	layer.volume_db = linear_to_db(gain)
	layer.pitch_scale = .71 + speed * .035
	if not layer.playing:
		layer.play()
