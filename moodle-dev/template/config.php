<?php

/**
 * The settings of Moodle that are not in the database. Those that differ between computers, and the
 * secrets, come from the environment, see ci/app.sh. So this file has no password and can be in git.
 * Moodle finds it through a link in moodle/.
 */

unset($CFG);
global $CFG;
$CFG = new stdClass();

$CFG->dbtype = 'mariadb';
$CFG->dblibrary = 'native';
$CFG->dbhost = (string) getenv('DB_HOST');
$CFG->dbname = (string) getenv('DB_NAME');
$CFG->dbuser = (string) getenv('DB_USER');
$CFG->dbpass = (string) getenv('DB_PASSWORD');
$CFG->prefix = 'mdl_';
$CFG->dboptions = [
    'dbport' => (int) (getenv('DB_PORT') ?: 3306),
    'dbcollation' => 'utf8mb4_unicode_ci',
];

$CFG->wwwroot = rtrim((string) getenv('APP_URL'), '/');
$CFG->admin = 'admin';
## what people upload, and the caches: next to the releases on the website, and here on your side
$CFG->dataroot = getenv('SHARED_DIR') ? getenv('SHARED_DIR') . '/moodledata' : __DIR__ . '/moodledata';
$CFG->directorypermissions = 02770;

## the guestbook on the front page, for every visitor: a new Moodle shows its visitors the login instead
$CFG->customfrontpageinclude = __DIR__ . '/guestbook/frontpage.php';
$CFG->forcelogin = false;
$CFG->enablemyhome = true;
## the routes of Moodle 5 need a rule of the web server that apache.sh doesn't have
$CFG->routerconfigured = false;
## there is no mail server: set one up in Site administration > Server > Email, and remove this
$CFG->noemailever = true;
## nobody changes the paths of programs in the browser
$CFG->preventexecpath = true;

if (getenv('APP_ENV') === 'development') {
    ## the errors in the page, and your changes of templates, JavaScript and texts without a purge
    $CFG->debug = E_ALL;
    $CFG->debugdisplay = 1;
    $CFG->cachejs = false;
    $CFG->cachetemplates = false;
    $CFG->langstringcache = false;
}

require_once __DIR__ . '/moodle/lib/setup.php';
