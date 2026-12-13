<?php

declare(strict_types=1);

use App\Database;

require __DIR__ . '/../vendor/autoload.php';

$done = Database::migrate(Database::open(), __DIR__ . '/../migrations');

echo $done === [] ? "The database is up to date.\n" : 'Migrated ' . implode(', ', $done) . "\n";
