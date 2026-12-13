import hxd.Key;

/** Draws the rules and passes the keys on to them. **/
class Main extends hxd.App {
    static inline final NIGHT = 0x141a36;
    static inline final GOLD = 0xffd166;
    static inline final TEAL = 0x2ec4b6;
    static inline final WHITE = 0xf4f4f8;

    var rules:Rules;
    var running = false;
    var canvas:h2d.Graphics;
    var title:h2d.Text;
    var hint:h2d.Text;
    var status:h2d.Text;

    static function main() {
        new Main();
    }

    override function init() {
        engine.backgroundColor = 0xff000000 | NIGHT;
        // the picture grows with the window, and keeps its proportions
        s2d.scaleMode = LetterBox(Std.int(Rules.WIDTH), Std.int(Rules.HEIGHT));

        canvas = new h2d.Graphics(s2d);
        title = label(6, Rules.WIDTH / 2, 170, Center);
        hint = label(2, Rules.WIDTH / 2, 280, Center);
        status = label(2, 20, 16, Left);
        rules = new Rules(Math.random);
        say("STARS", "Catch them with the arrow keys. Space starts.");
        draw([{x: 200, y: 120}, {x: 760, y: 90}, {x: 640, y: 400}]);
    }

    override function update(dt:Float) {
        if (!running) {
            if (Key.isPressed(Key.SPACE)) {
                rules = new Rules(Math.random);
                running = true;
                say("", "");
            }
            return;
        }

        final left = Key.isDown(Key.LEFT) ? 1 : 0;
        final right = Key.isDown(Key.RIGHT) ? 1 : 0;
        rules.step(dt, right - left);
        draw(rules.stars);
        if (rules.isOver()) {
            running = false;
            say("GAME OVER", "Space starts again.");
        }
    }

    function draw(stars:Array<Rules.Star>) {
        canvas.clear();
        canvas.beginFill(TEAL);
        canvas.drawRect(rules.basket - Rules.BASKET_WIDTH / 2, Rules.BASKET_Y, Rules.BASKET_WIDTH, 24);
        canvas.endFill();
        for (star in stars)
            drawStar(star.x, star.y);
        status.text = 'Score ${rules.score}   Lives ${Rules.LIVES - rules.misses}';
    }

    function drawStar(x:Float, y:Float) {
        canvas.beginFill(GOLD);
        for (i in 0...10) {
            final radius = i % 2 == 0 ? 20 : 9;
            final angle = Math.PI * (i / 5 - 0.5);
            canvas.lineTo(x + Math.cos(angle) * radius, y + Math.sin(angle) * radius);
        }
        // without this, the next star would be joined to this one
        canvas.endFill();
    }

    function say(big:String, small:String) {
        title.text = big;
        hint.text = small;
    }

    function label(scale:Float, x:Float, y:Float, align:h2d.Text.Align):h2d.Text {
        final text = new h2d.Text(hxd.res.DefaultFont.get(), s2d);
        text.setScale(scale);
        text.setPosition(x, y);
        text.textAlign = align;
        text.textColor = WHITE;
        return text;
    }
}
