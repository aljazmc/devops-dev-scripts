<?php

declare(strict_types=1);

namespace Tests;

use App\Database;
use App\Guestbook;
use PDO;
use PHPUnit\Framework\TestCase;

/** With the database of ci/with-database.sh. */
final class DatabaseTest extends TestCase
{
    private PDO $database;

    protected function setUp(): void
    {
        $this->database = Database::open();
        Database::migrate($this->database, __DIR__ . '/../migrations');
        $this->database->exec('DELETE FROM messages');
    }

    public function testMigrationsRunOnce(): void
    {
        $this->assertSame([], Database::migrate($this->database, __DIR__ . '/../migrations'));
    }

    public function testTheNewestMessageIsFirst(): void
    {
        $guestbook = new Guestbook($this->database);
        $guestbook->write('Ana', 'First');
        $guestbook->write('Žiga', "It's the second; -- 🙂");

        $this->assertSame(["It's the second; -- 🙂", 'First'], array_column($guestbook->latest(), 'message'));
        $this->assertCount(1, $guestbook->latest(1));
    }
}
