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

use moodle_url;

/**
 * The guestbook as part of a page: the form, and the messages under it.
 *
 * @package    local_guestbook
 * @copyright  2026 dev
 * @license    https://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */
final class page {
    /**
     * The HTML of templates/guestbook.mustache, which escapes every value.
     *
     * @param string $author the name in the form, after a problem
     * @param string $message the message in the form, after a problem
     * @param string $problem what is wrong with them, or nothing
     */
    public static function html(string $author = '', string $message = '', string $problem = ''): string {
        global $DB, $OUTPUT;

        $messages = array_map(fn($entry) => [
            'name' => $entry->name,
            'message' => $entry->message,
            'time' => userdate($entry->timecreated),
        ], (new guestbook($DB))->latest());

        return $OUTPUT->render_from_template('local_guestbook/guestbook', [
            'action' => (new moodle_url('/local/guestbook/index.php'))->out(false),
            'sesskey' => sesskey(),
            'author' => $author,
            'message' => $message,
            'problem' => $problem,
            'longestname' => guestbook::LONGEST_NAME,
            'longestmessage' => guestbook::LONGEST_MESSAGE,
            'messages' => $messages,
            'deployedfrom' => get_string(
                'deployedfrom',
                'local_guestbook',
                getenv('APP_VERSION') ?: get_string('yourfiles', 'local_guestbook')
            ),
        ]);
    }
}
