<?php

/** Ends with 0 if there is a Moodle in the database, and with 1 if not. */

declare(strict_types=1);

$database = require __DIR__ . '/database.php';

exit($database->query("SHOW TABLES LIKE 'mdl_config'")->num_rows === 1 ? 0 : 1);
