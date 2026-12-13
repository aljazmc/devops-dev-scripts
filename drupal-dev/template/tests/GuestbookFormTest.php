<?php

declare(strict_types=1);

use Drupal\Core\Form\FormState;
use Drupal\guestbook\Form\GuestbookForm;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

/**
 * Sends the form to a Drupal with the database of ci/with-database.sh.
 */
final class GuestbookFormTest extends TestCase {

  /**
   * {@inheritdoc}
   */
  protected function setUp(): void {
    \Drupal::database()->truncate('guestbook')->execute();
  }

  /**
   * Sends the form, and returns the fields that are wrong.
   *
   * @return string[]
   *   Their names.
   */
  private function send(string $name, string $message): array {
    $state = (new FormState())->setValues(['name' => $name, 'message' => $message, 'op' => 'Send']);
    \Drupal::formBuilder()->submitForm(GuestbookForm::class, $state);
    $fields = array_keys($state->getErrors());
    $state->clearErrors();
    return $fields;
  }

  /**
   * The page with the form and the messages.
   */
  private function page(): string {
    $form = \Drupal::formBuilder()->getForm(GuestbookForm::class);
    return (string) \Drupal::service('renderer')->renderRoot($form);
  }

  /**
   * The order, letters of other languages, and signs that SQL knows.
   */
  public function testTheNewestMessageIsFirst(): void {
    $this->assertSame([], $this->send('Ana', 'First'));
    $this->assertSame([], $this->send('Žiga', " It's the second; -- 🙂 "));

    preg_match_all('|<article><p>(.*?)</p>|', $this->page(), $messages);
    $this->assertSame(['It&#039;s the second; -- 🙂', 'First'], $messages[1]);
  }

  /**
   * HTML in a message is text.
   */
  public function testThePageShowsTextAndNotHtml(): void {
    $this->send('<b>Eve</b>', '<script>alert(1)</script>');
    $page = $this->page();
    $this->assertStringContainsString('&lt;script&gt;', $page);
    $this->assertStringNotContainsString('<script>alert', $page);
    $this->assertStringNotContainsString('<b>Eve', $page);
  }

  /**
   * What the rules refuse.
   */
  #[DataProvider('refused')]
  public function testWhatIsRefused(string $name, string $message, string $field): void {
    $this->assertSame([$field], $this->send($name, $message));
    $this->assertStringNotContainsString('<article>', $this->page());
  }

  /**
   * Examples for the test above.
   */
  public static function refused(): iterable {
    yield 'no name' => ['', 'Hello', 'name'];
    yield 'only spaces' => ['Ana', "  \n ", 'message'];
    yield 'a long name' => [str_repeat('a', 51), 'Hello', 'name'];
    yield 'a long message' => ['Ana', str_repeat('a', 281), 'message'];
  }

}
