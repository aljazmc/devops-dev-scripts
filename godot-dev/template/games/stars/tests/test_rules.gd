extends SceneTree
## Plays the rules without a screen: godot --headless --script tests/test_rules.gd

var _failed := 0


func _initialize() -> void:
	for method in get_method_list():
		if method.name.begins_with("test_"):
			var before := _failed
			call(method.name)
			print("%s: %s" % [method.name, "OK" if _failed == before else "FAILED"])
	quit(mini(_failed, 1))


## assert() would not do: Godot leaves it out of everything but debug builds, and goes on after it.
func _check(good: bool, what: String) -> void:
	if not good:
		_failed += 1
		printerr("  expected: ", what)


## Plays for some seconds, in steps as long as a picture.
func _play(rules: Rules, seconds: float, direction := 0.0) -> void:
	for i in roundi(seconds * 60):
		rules.step(1.0 / 60, direction)


func test_the_basket_stays_on_the_screen() -> void:
	var rules := Rules.new(func() -> float: return 0.5)
	_play(rules, 3, -1)
	_check(rules.basket == Rules.BASKET_WIDTH / 2, "the basket at the left edge")
	_play(rules, 3, 1)
	_check(rules.basket == Rules.WIDTH - Rules.BASKET_WIDTH / 2, "the basket at the right edge")


func test_a_star_in_the_basket_scores() -> void:
	# 0.5 is the middle, where the basket begins
	var rules := Rules.new(func() -> float: return 0.5)
	_play(rules, 4)
	_check(rules.score > 0, "a score")
	_check(rules.misses == 0, "no misses")


func test_three_misses_end_the_game() -> void:
	var rules := Rules.new(func() -> float: return 0.0)
	_play(rules, 10)
	_check(rules.is_over(), "the end")
	_check(rules.misses == Rules.LIVES, "three misses")
	_check(rules.score == 0, "no score")


func test_nothing_moves_after_the_end() -> void:
	var rules := Rules.new(func() -> float: return 0.0)
	_play(rules, 10)
	var basket := rules.basket
	_play(rules, 1, 1)
	_check(rules.basket == basket, "a basket that stands still")


func test_a_fast_star_does_not_jump_over_the_basket() -> void:
	var rules := Rules.new(func() -> float: return 0.5)
	# half a second for each picture, as on a computer that is busy
	for i in 8:
		rules.step(0.5, 0)
	_check(rules.score > 0, "a score")
	_check(rules.misses == 0, "no misses")
