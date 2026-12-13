<?php

/** Makes the guestbook the start page of a new website. Later, people do that with the mouse, in the menus. */

declare(strict_types=1);

$database = require __DIR__ . '/database.php';

$id = $database->query("SELECT extension_id FROM jml_extensions WHERE element = 'com_guestbook'")->fetch_column();
if (!$id) {
    fwrite(STDERR, "Joomla has not installed the guestbook.\n");
    exit(1);
}

$database->execute_query(
    "UPDATE jml_menu SET title = 'Guestbook', link = 'index.php?option=com_guestbook&view=guestbook',
        component_id = ?, params = '{\"show_page_heading\":0}' WHERE client_id = 0 AND home = 1",
    [$id],
);
