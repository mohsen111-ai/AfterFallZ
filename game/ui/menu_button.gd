extends Button

const FONT = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const ACCENT := Color("e55a31")
const WHITE := Color("fff4d9")
var caption: String
var primary: bool


func _init(title: String, highlighted := false) -> void:
	caption = title
	primary = highlighted
	flat = true
	for state in ["normal", "pressed", "hover", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _draw() -> void:
	var fill := ACCENT if primary else Color("121d20cc")
	var active := is_hovered() or has_focus()
	if active:
		fill = fill.lightened(.12)
	if is_pressed():
		fill = fill.darkened(.26)
	var w := size.x
	var h := size.y
	var edge := PackedVector2Array(
		[
			Vector2.ZERO,
			Vector2(w, 0),
			Vector2(w, h - 13),
			Vector2(w - 13, h),
			Vector2(0, h),
			Vector2.ZERO
		]
	)
	draw_colored_polygon(edge, fill)
	draw_polyline(edge, WHITE if active else Color(WHITE, .28), 1.5, true)
	var left := 24.0
	if caption in ["START GAME", "RESUME", "CONTINUE"]:
		draw_colored_polygon(
			PackedVector2Array([Vector2(26, h * .34), Vector2(26, h * .66), Vector2(44, h * .5)]),
			WHITE
		)
		left = 66
	elif caption == "SETTINGS":
		for i in 3:
			var y := h * .5 + i * 9 - 9
			draw_line(Vector2(22, y), Vector2(48, y), WHITE, 2)
			draw_circle(Vector2(29 if i != 1 else 41, y), 3.6, WHITE)
		left = 66
	draw_string(FONT, Vector2(left, h * .5 + 9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, WHITE)
	for i in 2 if primary else 1:
		var p := Vector2(w - 31 - i * 9, h * .5)
		draw_polyline(
			PackedVector2Array([p + Vector2(-5, -8), p + Vector2(2, 0), p + Vector2(-5, 8)]),
			Color(WHITE, .9 - i * .42),
			2.8,
			true
		)
