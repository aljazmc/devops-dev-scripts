<?php

declare(strict_types=1);

namespace Tests;

use App\Guestbook;
use InvalidArgumentException;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/** The rules alone, without a database. */
final class RulesTest extends TestCase
{
    public function testSpacesAroundAreRemoved(): void
    {
        $this->assertSame(['Ana', 'Hello'], Guestbook::checked(" Ana\u{a0}", "\n Hello "));
    }

    public function testLettersCountAndNotBytes(): void
    {
        $this->assertSame(280, mb_strlen(Guestbook::checked('Ana', str_repeat('ž', 280))[1]));
    }

    /** @return iterable<string, array{string, string}> */
    public static function refused(): iterable
    {
        yield 'no name' => ['', 'Hello'];
        yield 'only spaces' => ['Ana', "  \n "];
        yield 'a long name' => [str_repeat('a', 51), 'Hello'];
        yield 'a long message' => ['Ana', str_repeat('a', 281)];
    }

    #[DataProvider('refused')]
    public function testWhatIsRefused(string $name, string $message): void
    {
        $this->expectException(InvalidArgumentException::class);
        Guestbook::checked($name, $message);
    }
}
