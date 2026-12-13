import utest.Assert;
import utest.Test;

/** Plays the rules without a screen: haxe test.hxml **/
class TestRules extends Test {
    static function main() {
        utest.UTest.run([new TestRules()]);
    }

    /** Plays for some seconds, in steps as long as a picture. **/
    function play(rules:Rules, seconds:Float, direction = 0.0) {
        for (_ in 0...Math.round(seconds * 60))
            rules.step(1 / 60, direction);
    }

    function testTheBasketStaysOnTheScreen() {
        final rules = new Rules(() -> 0.5);
        play(rules, 3, -1);
        Assert.equals(Rules.BASKET_WIDTH / 2, rules.basket);
        play(rules, 3, 1);
        Assert.equals(Rules.WIDTH - Rules.BASKET_WIDTH / 2, rules.basket);
    }

    function testAStarInTheBasketScores() {
        // 0.5 is the middle, where the basket begins
        final rules = new Rules(() -> 0.5);
        play(rules, 4);
        Assert.isTrue(rules.score > 0);
        Assert.equals(0, rules.misses);
    }

    function testThreeMissesEndTheGame() {
        final rules = new Rules(() -> 0.0);
        play(rules, 10);
        Assert.isTrue(rules.isOver());
        Assert.equals(Rules.LIVES, rules.misses);
        Assert.equals(0, rules.score);
    }

    function testNothingMovesAfterTheEnd() {
        final rules = new Rules(() -> 0.0);
        play(rules, 10);
        final basket = rules.basket;
        play(rules, 1, 1);
        Assert.equals(basket, rules.basket);
    }

    function testAFastStarDoesNotJumpOverTheBasket() {
        final rules = new Rules(() -> 0.5);
        // half a second for each picture, as on a computer that is busy
        for (_ in 0...8)
            rules.step(0.5, 0);
        Assert.isTrue(rules.score > 0);
        Assert.equals(0, rules.misses);
    }
}
