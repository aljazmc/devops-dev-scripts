<?php

/** Starts the Moodle that ci/app.sh has installed into the database of ci/with-database.sh. */

declare(strict_types=1);

define('CLI_SCRIPT', true);

require_once dirname(__DIR__) . '/vendor/autoload.php';
require_once dirname(__DIR__) . '/config.php';
