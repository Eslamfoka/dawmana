## ضومنة — Phase 5 (رقم 3): صفحة تعليم الورق والقوانين
## بتتبني برمجيًا بالكامل (من غير مشهد .tscn) عشان تتركب على واجهة
## Phase 3 بسهولة: المدير يعمل LearnPage.new() ويضيفها لأي حاوية.
## كل ورقة بتترسم بنقطها (TileCard._draw) وتحتها اسمها المصري.

class_name LearnPage
extends ScrollContainer

## كارت ورقة واحدة: نصين، نقط مرسومة، واسم تحتها.
class TileCard:
	extends Control
	var a: int = 0
	var b: int = 0
	var tile_name: String = ""

	func _init(p_a: int, p_b: int, p_name: String) -> void:
		a = p_a
		b = p_b
		tile_name = p_name
		custom_minimum_size = Vector2(84, 132)

	func _draw() -> void:
		var rect := Rect2(Vector2(6, 4), Vector2(72, 96))
		draw_rect(rect, Color(0.96, 0.93, 0.85), true)
		draw_rect(rect, Color(0.25, 0.18, 0.10), false, 2.0)
		## خط النص
		var mid_y := rect.position.y + rect.size.y * 0.5
		draw_line(Vector2(rect.position.x + 6, mid_y),
				Vector2(rect.position.x + rect.size.x - 6, mid_y),
				Color(0.25, 0.18, 0.10), 1.5)
		_draw_half(a, Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5)))
		_draw_half(b, Rect2(rect.position + Vector2(0, rect.size.y * 0.5),
				Vector2(rect.size.x, rect.size.y * 0.5)))
		var font := get_theme_default_font()
		draw_string(font, Vector2(0, 122), tile_name,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.15, 0.10, 0.05))

	func _draw_half(value: int, half: Rect2) -> void:
		for p in LearnContent.pip_layout(value):
			var pos := half.position + Vector2(p.x * half.size.x, p.y * half.size.y)
			draw_circle(pos, 5.0, Color(0.15, 0.10, 0.05))

func _ready() -> void:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(vbox)

	var title := Label.new()
	title.text = "تعلّم الضومنة"
	title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(title)

	var tiles_title := Label.new()
	tiles_title.text = "الورق الـ28 وأسماؤه"
	tiles_title.add_theme_font_size_override("font_size", 22)
	vbox.add_child(tiles_title)

	var grid := GridContainer.new()
	grid.columns = 4
	vbox.add_child(grid)
	for card in LearnContent.tile_cards():
		grid.add_child(TileCard.new(card["a"], card["b"], card["name"]))

	var rules_title := Label.new()
	rules_title.text = "القوانين"
	rules_title.add_theme_font_size_override("font_size", 22)
	vbox.add_child(rules_title)

	for section in LearnContent.RULE_SECTIONS:
		var head := Label.new()
		head.text = section[0]
		head.add_theme_font_size_override("font_size", 19)
		vbox.add_child(head)
		var body := Label.new()
		body.text = section[1]
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(body)
