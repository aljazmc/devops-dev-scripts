<?php

/**
 * Gives the administrator the password in ADMIN_PASSWORD. The installer takes it only as an argument,
 * which everyone may read, so it gets a random one and this script the real one.
 */

declare(strict_types=1);

define('CLI_SCRIPT', true);

require dirname(__DIR__) . '/config.php';
require_once $CFG->libdir . '/moodlelib.php';

update_internal_user_password(get_admin(), (string) getenv('ADMIN_PASSWORD'));
