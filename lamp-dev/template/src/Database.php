<?php

declare(strict_types=1);

namespace App;

use PDO;

/** Opens the database that the environment names, and brings its tables up to date. */
final class Database
{
    public static function open(): PDO
    {
        $dsn = sprintf(
            'mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4',
            getenv('DB_HOST'),
            getenv('DB_PORT') ?: '3306',
            getenv('DB_NAME'),
        );

        return new PDO($dsn, (string) getenv('DB_USER'), (string) getenv('DB_PASSWORD'), [
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]);
    }

    /**
     * Runs the files of the directory that this database hasn't seen yet, by name.
     *
     * @return list<string> the names of the files it ran
     */
    public static function migrate(PDO $database, string $directory): array
    {
        $database->exec('CREATE TABLE IF NOT EXISTS migrations (name VARCHAR(190) NOT NULL PRIMARY KEY)');
        $known = $database->query('SELECT name FROM migrations')->fetchAll(PDO::FETCH_COLUMN);
        $done = [];

        foreach (glob($directory . '/*.sql') ?: [] as $file) {
            $name = basename($file);
            if (!in_array($name, $known, true)) {
                $database->exec((string) file_get_contents($file));
                $database->prepare('INSERT INTO migrations (name) VALUES (?)')->execute([$name]);
                $done[] = $name;
            }
        }

        return $done;
    }
}
