<?php

/* The settings of phpMyAdmin. People log in with a user of the database, so there is no password here. */

$cfg['Servers'][1] = [
    'host' => 'database',
    'auth_type' => 'cookie',
    'AllowRoot' => false,
];
$cfg['blowfish_secret'] = getenv('COOKIE_SECRET');
$cfg['TempDir'] = sys_get_temp_dir();
$cfg['VersionCheck'] = false;
$cfg['SendErrorReports'] = 'never';
/* tables for bookmarks and the like, which nobody needs here */
$cfg['PmaNoRelation_DisableWarning'] = true;
