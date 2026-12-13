<?php

declare(strict_types=1);

namespace Drupal\guestbook\Form;

use Drupal\Component\Datetime\TimeInterface;
use Drupal\Core\Cache\CacheTagsInvalidatorInterface;
use Drupal\Core\Database\Connection;
use Drupal\Core\Datetime\DateFormatterInterface;
use Drupal\Core\Form\FormBase;
use Drupal\Core\Form\FormStateInterface;
use Symfony\Component\DependencyInjection\ContainerInterface;

/**
 * The form of the guestbook, with the messages below.
 */
final class GuestbookForm extends FormBase {

  public const int LONGEST_NAME = 50;

  public const int LONGEST_MESSAGE = 280;

  /**
   * Pages with this tag are made again after a new message.
   */
  private const string CACHE_TAG = 'guestbook_messages';

  public function __construct(
    private readonly Connection $database,
    private readonly CacheTagsInvalidatorInterface $cacheTags,
    private readonly DateFormatterInterface $dates,
    private readonly TimeInterface $time,
  ) {}

  /**
   * {@inheritdoc}
   */
  public static function create(ContainerInterface $container): self {
    return new self(
      $container->get('database'),
      $container->get('cache_tags.invalidator'),
      $container->get('date.formatter'),
      $container->get('datetime.time'),
    );
  }

  /**
   * {@inheritdoc}
   */
  public function getFormId(): string {
    return 'guestbook';
  }

  /**
   * {@inheritdoc}
   */
  public function buildForm(array $form, FormStateInterface $form_state): array {
    // Drupal checks what is required and too long, and says so on the page.
    $form['name'] = [
      '#type' => 'textfield',
      '#title' => $this->t('Name'),
      '#maxlength' => self::LONGEST_NAME,
      '#required' => TRUE,
    ];
    $form['message'] = [
      '#type' => 'textarea',
      '#title' => $this->t('Message'),
      '#maxlength' => self::LONGEST_MESSAGE,
      '#required' => TRUE,
    ];
    $form['send'] = ['#type' => 'submit', '#value' => $this->t('Send')];

    $form['messages'] = ['#weight' => 10];
    foreach ($this->latest() as $entry) {
      // Twig makes the text safe for HTML.
      $form['messages'][] = [
        '#type' => 'inline_template',
        '#template' => '<article><p>{{ message }}</p><footer>{{ name }}, <time>{{ time }}</time></footer></article>',
        '#context' => [
          'message' => $entry->message,
          'name' => $entry->name,
          'time' => $this->dates->format((int) $entry->created, 'custom', 'Y-m-d H:i:s'),
        ],
      ];
    }
    $form['version'] = [
      '#type' => 'inline_template',
      '#template' => '<footer>Deployed from {{ version }}</footer>',
      '#context' => ['version' => getenv('APP_VERSION') ?: 'your files'],
      '#weight' => 20,
    ];

    $form['#attached']['library'][] = 'guestbook/page';
    $form['#cache']['tags'][] = self::CACHE_TAG;

    return $form;
  }

  /**
   * {@inheritdoc}
   */
  public function submitForm(array &$form, FormStateInterface $form_state): void {
    $this->database->insert('guestbook')->fields([
      'name' => mb_trim($form_state->getValue('name')),
      'message' => mb_trim($form_state->getValue('message')),
      'created' => $this->time->getRequestTime(),
    ])->execute();
    $this->cacheTags->invalidateTags([self::CACHE_TAG]);
    $form_state->setRedirect('<front>');
  }

  /**
   * The messages, the newest first.
   *
   * @return object[]
   *   The rows, with the fields name, message and created.
   */
  private function latest(int $count = 20): array {
    return $this->database->select('guestbook', 'g')
      ->fields('g')
      ->orderBy('id', 'DESC')
      ->range(0, $count)
      ->execute()
      ->fetchAll();
  }

}
