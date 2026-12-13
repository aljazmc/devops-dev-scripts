<?php

namespace Tests;

use App\Models\Message;
use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\TestWith;

/** Each test runs in a transaction that is taken back, on the database of ci/with-database.sh. */
class GuestbookTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->withoutVite(); // the design isn't built for these tests
    }

    public function test_the_newest_message_is_first(): void
    {
        foreach (['First', "It's the second; -- 🙂"] as $message) {
            $this->post('/', ['name' => 'Žiga', 'message' => $message])->assertRedirect('/');
        }

        $this->get('/')->assertOk()->assertSeeInOrder(["It's the second; -- 🙂", 'First']);
    }

    public function test_letters_count_and_not_bytes(): void
    {
        $this->post('/', ['name' => 'Ana', 'message' => str_repeat('ž', 280)])->assertSessionHasNoErrors();
        $this->assertSame(280, mb_strlen(Message::sole()->message));
    }

    #[TestWith(['', 'Hello', 'name'])]
    #[TestWith(['Ana', "  \n ", 'message'])]
    #[TestWith(['Ana', null, 'message'])]
    public function test_what_is_missing_is_refused(string $name, ?string $message, string $field): void
    {
        $this->post('/', ['name' => $name, 'message' => $message])->assertSessionHasErrors($field);
        $this->assertDatabaseEmpty('messages');
    }

    public function test_what_is_too_long_is_refused(): void
    {
        $this->post('/', ['name' => str_repeat('a', 51), 'message' => str_repeat('a', 281)])
            ->assertSessionHasErrors(['name', 'message']);
        $this->assertDatabaseEmpty('messages');
    }
}
