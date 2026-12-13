<?php

/** Ends with 0 if there is a Joomla in the database, and with 1 if not. */

declare(strict_types=1);

$database = require __DIR__ . '/database.php';

exit($database->query("SHOW TABLES LIKE 'jml_extensions'")->num_rows === 1 ? 0 : 1);
