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

namespace local_guestbook\privacy;

use core_privacy\local\metadata\collection;

/**
 * Tells the privacy tools of Moodle what the guestbook keeps. A visitor writes without an account, so
 * no message belongs to a user of the site.
 *
 * @package    local_guestbook
 * @copyright  2026 dev
 * @license    https://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */
final class provider implements \core_privacy\local\metadata\provider {
    /**
     * The table and its personal fields.
     *
     * @param collection $collection what the other parts of Moodle keep
     */
    public static function get_metadata(collection $collection): collection {
        return $collection->add_database_table('local_guestbook', [
            'name' => 'privacy:metadata:local_guestbook:name',
            'message' => 'privacy:metadata:local_guestbook:message',
            'timecreated' => 'privacy:metadata:local_guestbook:timecreated',
        ], 'privacy:metadata:local_guestbook');
    }
}
