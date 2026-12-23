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
 * Takes the form of the front page.
 *
 * @package    local_guestbook
 * @copyright  2026 dev
 * @license    https://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */

use local_guestbook\guestbook;
use local_guestbook\page;

// Moodle reaches this directory through a link, and PHP sees where it really is: next to config.php.
// The front page shows the guestbook to every visitor, so everyone may write in it, also without an account.
require(dirname(__DIR__) . '/config.php'); // phpcs:ignore moodle.Files.RequireLogin.Missing

$PAGE->set_context(context_system::instance());
$PAGE->set_url(new moodle_url('/local/guestbook/index.php'));
$PAGE->set_pagelayout('frontpage');
$PAGE->set_title(get_string('pluginname', 'local_guestbook'));

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    redirect(new moodle_url('/'));
}

// Only a form of this site knows the sesskey, so another one can't write in a visitor's name.
require_sesskey();

// The text stays as it was written: the template makes it harmless in the page.
$author = optional_param('author', '', PARAM_RAW);
$message = optional_param('message', '', PARAM_RAW);
try {
    (new guestbook($DB))->write($author, $message);
} catch (InvalidArgumentException $problem) {
    http_response_code(422);
    echo $OUTPUT->header();
    echo page::html($author, $message, $problem->getMessage());
    echo $OUTPUT->footer();
    exit;
}

// A reload of the page would send the form again otherwise.
redirect(new moodle_url('/'));
