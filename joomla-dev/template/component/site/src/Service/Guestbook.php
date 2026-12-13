<?php

declare(strict_types=1);

namespace Dev\Component\Guestbook\Site\Service;

use InvalidArgumentException;
use Joomla\Database\DatabaseInterface;

/** The messages, and the rules for them. */
final class Guestbook
{
    public const int LONGEST_NAME = 50;
    public const int LONGEST_MESSAGE = 280;

    public function __construct(private readonly DatabaseInterface $database)
    {
    }

    /** @throws InvalidArgumentException with a text for the visitor */
    public function write(string $name, string $message): void
    {
        [$name, $message] = self::checked($name, $message);
        $query = $this->database->createQuery()
            ->insert('#__guestbook')
            ->columns(['name', 'message'])
            ->values(':name, :message')
            ->bind(':name', $name)
            ->bind(':message', $message);
        $this->database->setQuery($query)->execute();
    }

    /** @return list<object{name: string, message: string, created_at: string}> the newest first */
    public function latest(int $count = 20): array
    {
        $query = $this->database->createQuery()
            ->select(['name', 'message', 'created_at'])
            ->from('#__guestbook')
            ->order('id DESC');

        return $this->database->setQuery($query, 0, $count)->loadObjectList();
    }

    /**
     * The rules alone, which need no database.
     *
     * @return array{string, string}
     */
    public static function checked(string $name, string $message): array
    {
        $name = mb_trim($name);
        $message = mb_trim($message);

        if ($name === '' || $message === '') {
            throw new InvalidArgumentException('Please write a name and a message.');
        }
        if (mb_strlen($name) > self::LONGEST_NAME) {
            throw new InvalidArgumentException('The name is longer than ' . self::LONGEST_NAME . ' letters.');
        }
        if (mb_strlen($message) > self::LONGEST_MESSAGE) {
            throw new InvalidArgumentException('The message is longer than ' . self::LONGEST_MESSAGE . ' letters.');
        }

        return [$name, $message];
    }
}
