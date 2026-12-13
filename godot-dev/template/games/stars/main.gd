extends Node2D
## Draws the rules and passes the keys on to them.

const GOLD := Color("ffd166")
const TEAL := Color("2ec4b6")
const WHITE := Color("f4f4f8")

var rules := Rules.new(randf)
var running := false
var title := "STARS"
var hint := "Catch them with the arrow keys. Space starts."


func _ready() -> void:
	rules.stars = [Vector2(200, 120), Vector2(760, 90), Vector2(640, 400)]


func _process(delta: float) -> void:
	if not running:
		if Input.is_action_just_pressed("ui_select"):
			rules = Rules.new(randf)
			running = true
		return

	rules.step(delta, Input.get_axis("ui_left", "ui_right"))
	if rules.is_over():
		running = false
		title = "GAME OVER"
		hint = "Space starts again."
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(rules.basket - Rules.BASKET_WIDTH / 2, Rules.BASKET_Y, Rules.BASKET_WIDTH, 24), TEAL)
	for star in rules.stars:
		draw_colored_polygon(_star(star), GOLD)

	_write("Score %d   Lives %d" % [rules.score, Rules.LIVES - rules.misses], 40, 24, HORIZONTAL_ALIGNMENT_LEFT)
	if not running:
		_write(title, 230, 80, HORIZONTAL_ALIGNMENT_CENTER)
		_write(hint, 300, 24, HORIZONTAL_ALIGNMENT_CENTER)


func _star(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := 20.0 if i % 2 == 0 else 9.0
		points.append(center + Vector2.from_angle(PI * (i / 5.0 - 0.5)) * radius)
	return points


func _write(text: String, y: float, size: int, align: HorizontalAlignment) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(20, y), text, align, Rules.WIDTH - 40, size, WHITE)
