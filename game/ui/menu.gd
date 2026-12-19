extends Control

signal command(action: String)
signal changed(key: String, value: Variant)

const Graphics = preload("res://display.gd")
const MenuButtonView = preload("res://ui/menu_button.gd")
const FONT = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const HEAD = preload("res://fonts/Anton-Regular.ttf")
const DISTRESS = preload("res://ui/wordmark.gdshader")
const WHITE := Color("f5f1df")
const FADED := Color("bac4bf")
const RED := Color("ef6038")

var can_resume := false
var mode := ""
var prefs: Dictionary
var _shade: GradientTexture2D
var _animated := false
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_shade = GradientTexture2D.new()
	_shade.gradient = Gradient.new()
	_shade.gradient.offsets = PackedFloat32Array([0, .29, .493, 1])
	_shade.gradient.colors = PackedColorArray(
		[Color("060e13ee"), Color("0a1118ce"), Color("14161507"), Color("06141a11")]
	)
	resized.connect(_build)


func open(screen: String, config: Dictionary) -> void:
	mode = screen
	prefs = config
	visible = mode not in ["play", "layout", "driving_layout", "pack", "service"]
	_animated = mode == "title"
	set_process(_animated)
	_build()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if not visible or mode.is_empty():
		return
	queue_redraw()
	match mode:
		"title":
			var origin := Vector2(size.x * .067, size.y * .5)
			var font_size := int(minf(122, size.x * .088))
			var title_pos := origin + Vector2(0, -208)
			var title := _label("AFTERFALL", title_pos, font_size, WHITE, HEAD)
			var mark := _label(
				"Z", title_pos + Vector2(title.get_minimum_size().x + 5, 0), font_size, RED, HEAD
			)
			var ink := ShaderMaterial.new()
			ink.shader = DISTRESS
			title.material = ink
			mark.material = ink
			if can_resume:
				_button("CONTINUE", "continue", origin + Vector2(0, 0), true)
				_button("NEW GAME", "confirm", origin + Vector2(0, 86))
				_button("SETTINGS", "settings", origin + Vector2(0, 172))
			else:
				_button("START GAME", "start", origin + Vector2(0, 14), true)
				_button("SETTINGS", "settings", origin + Vector2(0, 103))
			_label(
				"PRE-ALPHA     /     v" + ProjectSettings.get_setting("application/config/version"),
				Vector2(origin.x, size.y - 60),
				19,
				FADED
			)
		"confirm":
			var here := size * .5 - Vector2(256, 153)
			_label("START OVER?", here, 47, WHITE, HEAD)
			_label("Your current district save will be replaced.", here + Vector2(0, 77), 26)
			_button("CANCEL", "back", here + Vector2(0, 139), true, 470)
			_button("REPLACE SAVE", "start", here + Vector2(0, 226), false, 470)
		"pause":
			var p := size * .5 - Vector2(170, 240)
			_label("PAUSED", p, 64, WHITE, HEAD)
			_button("RESUME", "resume", p + Vector2(0, 112), true)
			_button("SETTINGS", "settings", p + Vector2(0, 200))
			_button("SAVE GAME", "save", p + Vector2(0, 288))
			_button("MAIN MENU", "title", p + Vector2(0, 376))
		"settings":
			_settings()
		"graphics":
			_graphics()
		"credits":
			_credits()


func _draw() -> void:
	if mode == "title":
		draw_texture_rect(_shade, Rect2(Vector2.ZERO, size), false)
		# Backlit flock over the valley.
		for i in 7:
			var p := Vector2(
				size.x * (.57 + sin(i * 7.4) * .056) + cos(.13 * _t + i) * 12,
				size.y * .18 + sin(i * 2.1) * 17 + sin(.52 * _t + i) * 9
			)
			var span := 4.0 + i * .72
			var wing := sin(3.2 * _t + i) * span * .36
			draw_polyline(
				PackedVector2Array(
					[
						p + Vector2(-span, wing),
						p + Vector2(-span * .57, -2),
						p,
						p + Vector2(span * .57, -2),
						p + Vector2(span, wing)
					]
				),
				Color("1b2529cc"),
				1.45,
				true
			)
		var p := Vector2(size.x * .067, size.y * .5 - 32)
		draw_rect(Rect2(p, Vector2(66, 3)), RED)
		draw_rect(Rect2(p + Vector2(72, 0), Vector2(266, 1)), Color(WHITE, .37))
		var pin := Vector2(size.x - 242, size.y - 49)
		draw_circle(pin, 8, RED, false, 2.6, true)
		draw_circle(pin, 2.4, RED)
		draw_line(pin + Vector2(-6, 6), pin + Vector2(0, 14), RED, 2.6, true)
		draw_line(pin + Vector2(6, 6), pin + Vector2(0, 14), RED, 2.6, true)
		draw_string(
			FONT,
			pin + Vector2(22, 9),
			"MERCY PASS    /    HWY 17",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			21,
			WHITE
		)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("081216e8"))


func _label(title: String, p: Vector2, fs: int, color := WHITE, font: Font = FONT) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", fs)
	label.add_theme_color_override("font_color", color)
	label.text = title
	label.position = p
	add_child(label)
	return label


func _button(title: String, action: String, p: Vector2, primary := false, width := 340) -> void:
	var btn := MenuButtonView.new(title, primary)
	btn.position = p
	btn.size = Vector2(width, 72)
	btn.pressed.connect(command.emit.bind(action))
	add_child(btn)


func _settings() -> void:
	var p := size * .5 - Vector2(510, 310)
	_label("SETTINGS", p, 54, WHITE, HEAD)
	_button("ADVANCED GRAPHICS", "graphics", p + Vector2(550, 0), false, 468)
	_slider(p + Vector2(0, 92), "sensitivity", "Look sensitivity", .3, 2.5)
	_slider(p + Vector2(0, 182), "pitch_scale", "Vertical swipe", .4, 1.4)
	_slider(p + Vector2(0, 272), "scale", "Control size", .75, 1.35)
	_slider(p + Vector2(0, 362), "opacity", "Control opacity", .3, 1)
	_slider(p + Vector2(0, 452), "volume", "Sound volume", 0, 1)
	var quality := Button.new()
	for i in 3:
		var key: String = ["quality", "fps", "stats"][i]
		var options: Array = [["LOW", "MEDIUM", "HIGH"], Graphics.FPS, [false, true]][i]
		var names: Array = ["Graphics", "Frame limit", "Diagnostics"]
		_label(names[i], p + Vector2(550, 117 + i * 92), 26)
		var btn := quality if i == 0 else Button.new()
		btn.size = Vector2(241, 62)
		btn.position = p + Vector2(777, 105 + i * 92)
		btn.add_theme_font_override("font", FONT)
		btn.add_theme_font_size_override("font_size", 24)
		btn.add_theme_color_override("font_color", WHITE)
		btn.text = Graphics.label(prefs) if key == "quality" else _choice(prefs[key])
		btn.pressed.connect(
			func():
				var next: Variant = options[(options.find(prefs[key]) + 1) % options.size()]
				btn.text = _choice(next)
				changed.emit(key, next)
				quality.text = Graphics.label(prefs)
		)
		add_child(btn)
	_slider(p + Vector2(550, 364), "brightness", "Brightness", .75, 1.5)
	_button("EDIT TOUCH LAYOUT", "layout", p + Vector2(550, 457), false, 468)
	_button("DRIVING LAYOUT", "driving_layout", p + Vector2(249, 552), false, 360)
	_button("CREDITS", "credits", p + Vector2(0, 552), false, 210)
	_button("DONE", "back", p + Vector2(777, 552), true, 241)


func _graphics() -> void:
	var p := size * .5 - Vector2(510, 310)
	_label("ADVANCED GRAPHICS", p, 47, WHITE, HEAD)
	var labels := [
		"3D resolution",
		"Shadows",
		"Ground cover",
		"Draw distance",
		"Texture detail",
		"Anti-aliasing",
		"Adaptive resolution"
	]
	var hint := _label("", p + Vector2(0, 501), 23, FADED)
	_graphics_hint(hint)
	_button("APPLY BALANCED 60", "balanced_60", p + Vector2(537, 398), true, 483)
	for i in labels.size():
		var key: String = Graphics.CONTROLS.keys()[i]
		var options: Array = Graphics.CONTROLS[key]
		var at := p + Vector2(537 * (i >> 2), 113 + 96 * (i % 4))
		_label(labels[i], at + Vector2(0, 13), 26)
		var btn := Button.new()
		btn.size = Vector2(222, 66)
		btn.position = at + Vector2(261, 0)
		btn.add_theme_font_override("font", FONT)
		btn.add_theme_font_size_override("font_size", 26)
		btn.add_theme_color_override("font_color", WHITE)
		btn.text = _choice(prefs[key])
		btn.pressed.connect(
			func():
				var next: Variant = options[(options.find(prefs[key]) + 1) % options.size()]
				btn.text = _choice(next)
				changed.emit(key, next)
				_graphics_hint(hint)
		)
		add_child(btn)
	var refresh := DisplayServer.screen_get_refresh_rate()
	var rate := "%d Hz display" % roundi(refresh) if refresh > 0. else "Display rate unavailable"
	_label(
		(
			"%s     /     %d FPS limit     /     %.2f ms per frame"
			% [rate, prefs.fps, 1000. / prefs.fps]
		),
		p + Vector2(0, 564),
		26,
		WHITE
	)
	_button("DONE", "back", p + Vector2(777, 552), true, 241)


func _graphics_hint(hint: Label) -> void:
	hint.add_theme_color_override("font_color", FADED)
	if Graphics.label(prefs) == "BALANCED 60":
		hint.text = "Balanced 60 active    /    Full textures, near shadows and adaptive resolution"
	elif prefs.aa == "MSAA 4X" or prefs.resolution == "NATIVE":
		hint.add_theme_color_override("font_color", Color("ffc170"))
		hint.text = "High GPU load    /    Try Balanced 60 for driving and dense forests."
	else:
		hint.text = "Balanced 60 sets a 60 FPS limit and replaces manual graphics overrides."


func _choice(value: Variant) -> String:
	if value is bool:
		return "ON" if value else "OFF"
	return str(value)


func _slider(p: Vector2, key: String, title: String, lo: float, hi: float) -> void:
	_label(title, p, 26)
	var number := _label("%d%%" % roundi(prefs[key] * 100), p + Vector2(367, 0), 25, RED)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = .05
	slider.size = Vector2(436, 55)
	slider.position = p + Vector2(0, 34)
	slider.value = prefs[key]
	slider.value_changed.connect(
		func(value: float):
			number.text = "%d%%" % roundi(value * 100)
			changed.emit(key, value)
	)
	add_child(slider)


func _credits() -> void:
	var p := size * .5 - Vector2(510, 310)
	_label("CREDITS", p, 54, WHITE, HEAD)
	var credits := TextEdit.new()
	credits.editable = false
	credits.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	credits.position = p + Vector2(0, 91)
	credits.size = Vector2(1020, 426)
	credits.add_theme_font_size_override("font_size", 19)
	var info := "AfterFallZ  /  Mercy Pass\nOriginal district design, interface and sound.\n"
	info += "Kenney Furniture, Nature, Food and Survival Kits (CC0)  /  kenney.nl\n\n"
	info += "Models, arm and infected animations adapted from Quaternius (CC0)  /  quaternius.com\n"
	info += "Sound effects by Kenney, Fantozzi and CC0 sample libraries (CC0)\n"
	info += "Best Cardinal Bird by PsychoBird, soundbible.com/1515-Best-Cardinal-Bird.html\n"
	info += "Crickets At Night by Mike Koenig, soundbible.com/365-Crickets-At-Night.html\n"
	info += "Both field recordings converted, leveled and edited for playback.\n"
	info += "CC BY 3.0 https://creativecommons.org/licenses/by/3.0/\n\n"
	info += "Vehicle models by Daniel Zhabotinsky  /  https://sketchfab.com/DanielZhabotinsky\n"
	info += "Creative Commons Attribution 4.0  /  https://creativecommons.org/licenses/by/4.0/\n"
	info += "Adapted GLBs with new colors, simplified meshes, animated wheels and accessories.\n"
	var vehicles := {
		"Conquer '89 Pickup": "6c48c94be8974dc7a5932f697c0ba68f",
		"Doutrive '78": "30700a84311c4bea9ef722f0773ce92a",
		"Bokaroo '67": "22015d1863d6455aa31cfd738b972c50",
		"Shvan '92": "09d718c9cf72401b8534d265a06a803f"
	}
	for title in vehicles:
		info += title + "  /  https://sketchfab.com/3d-models/" + vehicles[title] + "\n"
	info += "Source adaptations from distrito593-mundo-abierto, portfolio-game, "
	info += "open-road and mellow-miles. Full credits in docs/assets.md.\n\n"
	for font in ["Anton", "BarlowCondensed"]:
		info += FileAccess.get_file_as_string("res://fonts/" + font + "-OFL.txt") + "\n\n"
	info += "Godot Engine\n" + Engine.get_license_text() + "\n"
	for component in Engine.get_copyright_info():
		info += "\n" + component.name + "\n"
		for part in component.parts:
			info += "\n".join(part.copyright) + "\n" + part.license + "\n"
	var licenses := Engine.get_license_info()
	for key in licenses:
		info += "\n" + key + "\n" + licenses[key] + "\n"
	credits.text = info
	add_child(credits)
	_button("BACK", "back", p + Vector2(0, 552), true, 210)
