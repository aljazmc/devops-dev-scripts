class_name Rules
extends RefCounted
## The rules of the game: catch the stars, and don't miss three.
##
## Nothing here knows of a screen or a keyboard, so tests/test_rules.gd plays it without either, and
## the numbers are the same as in heaps-dev.

const WIDTH := 960.0
const HEIGHT := 540.0
const BASKET_Y := 490.0
const BASKET_WIDTH := 120.0
const LIVES := 3

const BASKET_SPEED := 600.0

var basket := WIDTH / 2
var stars: Array[Vector2] = []
var score := 0
var misses := 0

## Chance comes from outside, so that a test can decide where the stars are.
var _random: Callable
var _until_next := 0.0


func _init(random: Callable) -> void:
	_random = random


func is_over() -> bool:
	return misses >= LIVES


## Goes on by some seconds. The direction is -1 for left, 1 for right, or 0.
func step(seconds: float, direction: float) -> void:
	if is_over():
		return

	var half := BASKET_WIDTH / 2
	basket = clampf(basket + direction * BASKET_SPEED * seconds, half, WIDTH - half)

	_until_next -= seconds
	if _until_next <= 0:
		stars.append(Vector2(40 + _random.call() * (WIDTH - 80), -20))
		_until_next = maxf(1.2 - score * 0.02, 0.5)

	var fall := (180 + score * 6) * seconds
	var left: Array[Vector2] = []
	for star in stars:
		var now := star + Vector2(0, fall)
		# where it was counts too: a fast star could jump over the basket between two pictures
		if star.y < BASKET_Y and now.y >= BASKET_Y and absf(now.x - basket) <= half:
			score += 1
		elif now.y > HEIGHT + 20:
			misses += 1
		else:
			left.append(now)
	stars = left
