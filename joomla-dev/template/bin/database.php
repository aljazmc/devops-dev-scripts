<?php

/** The database that the environment names, for the scripts next to this one. */

declare(strict_types=1);

return new mysqli(
    (string) getenv('DB_HOST'),
    (string) getenv('DB_USER'),
    (string) getenv('DB_PASSWORD'),
    (string) getenv('DB_NAME'),
    (int) (getenv('DB_PORT') ?: 3306),
);
