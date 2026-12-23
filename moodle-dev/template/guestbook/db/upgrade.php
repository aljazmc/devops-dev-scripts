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

/**
 * Brings the tables of a site that has an older version of the guestbook to this one.
 *
 * @package    local_guestbook
 * @copyright  2026 dev
 * @license    https://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */

/**
 * Runs the steps that are newer than the version in the database.
 *
 * A new site gets db/install.xml instead, so change both: the XMLDB editor of the dev site, in
 * Site administration > Development, writes the file and the code for this step.
 *
 * @param int $oldversion the version in the database
 */
function xmldb_local_guestbook_upgrade(int $oldversion): bool {
    // Each step compares $oldversion with the version that you set in version.php, changes the
    // tables, and ends with upgrade_plugin_savepoint(true, <that version>, 'local', 'guestbook').

    return true;
}
