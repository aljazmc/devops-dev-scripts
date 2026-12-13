typedef Star = {x:Float, y:Float};

/**
    The rules of the game: catch the stars, and don't miss three.

    Nothing here knows of a screen or a keyboard, so tests/TestRules.hx plays it without either, and
    the numbers are the same as in godot-dev.
**/
class Rules {
    public static inline final WIDTH = 960.0;
    public static inline final HEIGHT = 540.0;
    public static inline final BASKET_Y = 490.0;
    public static inline final BASKET_WIDTH = 120.0;
    public static inline final LIVES = 3;

    static inline final BASKET_SPEED = 600.0;

    public var basket(default, null) = WIDTH / 2;
    public var stars(default, null):Array<Star> = [];
    public var score(default, null) = 0;
    public var misses(default, null) = 0;

    /** Chance comes from outside, so that a test can decide where the stars are. **/
    final random:() -> Float;

    var untilNext = 0.0;

    public function new(random:() -> Float) {
        this.random = random;
    }

    public function isOver():Bool {
        return misses >= LIVES;
    }

    /** Goes on by some seconds. The direction is -1 for left, 1 for right, or 0. **/
    public function step(seconds:Float, direction:Float):Void {
        if (isOver())
            return;

        final half = BASKET_WIDTH / 2;
        basket = Math.min(Math.max(basket + direction * BASKET_SPEED * seconds, half), WIDTH - half);

        untilNext -= seconds;
        if (untilNext <= 0) {
            stars.push({x: 40 + random() * (WIDTH - 80), y: -20});
            untilNext = Math.max(1.2 - score * 0.02, 0.5);
        }

        final fall = (180 + score * 6) * seconds;
        final left = [];
        for (star in stars) {
            final before = star.y;
            star.y += fall;
            // where it was counts too: a fast star could jump over the basket between two pictures
            if (before < BASKET_Y && star.y >= BASKET_Y && Math.abs(star.x - basket) <= half)
                score++;
            else if (star.y > HEIGHT + 20)
                misses++;
            else
                left.push(star);
        }
        stars = left;
    }
}
