<?php

declare(strict_types=1);

namespace Tests;

use Dev\Component\Guestbook\Site\Service\Guestbook;
use InvalidArgumentException;
use Joomla\CMS\Factory;
use Joomla\Database\DatabaseInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/** With the database of ci/with-database.sh, and a Joomla in it. */
final class GuestbookTest extends TestCase
{
    private Guestbook $guestbook;

    protected function setUp(): void
    {
        $database = Factory::getContainer()->get(DatabaseInterface::class);
        $database->truncateTable('#__guestbook');
        $this->guestbook = new Guestbook($database);
    }

    public function testTheNewestMessageIsFirst(): void
    {
        $this->guestbook->write('Ana', 'First');
        $this->guestbook->write('Žiga', " It's the second; -- 🙂 ");

        $messages = array_column($this->guestbook->latest(), 'message');
        $this->assertSame(["It's the second; -- 🙂", 'First'], $messages);
        $this->assertCount(1, $this->guestbook->latest(1));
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
        $this->guestbook->write($name, $message);
    }
}
