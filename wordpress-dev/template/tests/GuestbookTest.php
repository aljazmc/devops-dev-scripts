<?php

declare(strict_types=1);

namespace Tests;

use PHPUnit\Framework\Attributes\TestWith;
use PHPUnit\Framework\TestCase;

use function Guestbook\latest;
use function Guestbook\migrate;
use function Guestbook\problem;
use function Guestbook\write;

final class GuestbookTest extends TestCase
{
    protected function setUp(): void
    {
        global $wpdb;
        $wpdb->query("DELETE FROM {$wpdb->prefix}guestbook");
    }

    #[TestWith(['', 'Hello'])]
    #[TestWith(['Ana', ''])]
    public function testWhatIsMissingIsRefused(string $name, string $message): void
    {
        $this->assertStringContainsString('Please write', problem($name, $message));
    }

    public function testLettersCountAndNotBytes(): void
    {
        $this->assertSame('', problem('Ana', str_repeat('ž', 280)));
        $this->assertStringContainsString('longer', problem('Ana', str_repeat('a', 281)));
        $this->assertStringContainsString('longer', problem(str_repeat('a', 51), 'Hello'));
    }

    public function testTheNewestMessageIsFirst(): void
    {
        write('Ana', 'First');
        write('Žiga', "It's the second; -- 🙂");
        write('Ana', "  \n ");

        $this->assertSame(["It's the second; -- 🙂", 'First'], array_column(latest(), 'message'));
    }

    public function testThePageShowsTextAndNotHtml(): void
    {
        write('<b>Eve</b>', '<script>alert(1)</script>');

        $page = do_shortcode('[guestbook]');
        $this->assertStringContainsString('&lt;script&gt;', $page);
        $this->assertStringNotContainsString('<script>', $page);
        $this->assertStringNotContainsString('<b>', $page);
    }

    public function testMigratingTwiceKeepsTheMessages(): void
    {
        write('Ana', 'Still here');
        update_option('guestbook_version', 0);
        migrate();

        $this->assertCount(1, latest());
    }
}
