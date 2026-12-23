<?php
// This file is part of Moodle - https://moodle.org/
//
// Moodle is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Moodle is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Moodle.  If not, see <https://www.gnu.org/licenses/>.

namespace local_guestbook;

use InvalidArgumentException;
use moodle_database;
use stdClass;

/**
 * The messages, and the rules for them.
 *
 * @package    local_guestbook
 * @copyright  2026 dev
 * @license    https://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */
final class guestbook {
    /** @var int the most letters of a name */
    public const LONGEST_NAME = 50;

    /** @var int the most letters of a message */
    public const LONGEST_MESSAGE = 280;

    /**
     * The guestbook in a database.
     *
     * @param moodle_database $db usually the global $DB
     */
    public function __construct(
        /** @var moodle_database the database of Moodle */
        private readonly moodle_database $db,
    ) {
    }

    /**
     * Keeps a message.
     *
     * @param string $name who writes
     * @param string $message what they write
     * @throws InvalidArgumentException with a text for the visitor
     */
    public function write(string $name, string $message): void {
        [$name, $message] = self::checked($name, $message);
        $this->db->insert_record('local_guestbook', [
            'name' => $name,
            'message' => $message,
            'timecreated' => time(),
        ]);
    }

    /**
     * The newest messages, the newest first.
     *
     * @param int $count how many
     * @return list<stdClass> with name, message and timecreated
     */
    public function latest(int $count = 20): array {
        $fields = 'id, name, message, timecreated';

        return array_values($this->db->get_records('local_guestbook', null, 'id DESC', $fields, 0, $count));
    }

    /**
     * The rules alone, which need no database.
     *
     * @param string $name who writes
     * @param string $message what they write
     * @return array{string, string} both without spaces around
     * @throws InvalidArgumentException with a text for the visitor
     */
    public static function checked(string $name, string $message): array {
        $name = mb_trim($name);
        $message = mb_trim($message);

        if ($name === '' || $message === '') {
            throw new InvalidArgumentException(get_string('nomessage', 'local_guestbook'));
        }
        if (mb_strlen($name) > self::LONGEST_NAME) {
            throw new InvalidArgumentException(get_string('toolongname', 'local_guestbook', self::LONGEST_NAME));
        }
        if (mb_strlen($message) > self::LONGEST_MESSAGE) {
            throw new InvalidArgumentException(get_string('toolongmessage', 'local_guestbook', self::LONGEST_MESSAGE));
        }

        return [$name, $message];
    }
}
