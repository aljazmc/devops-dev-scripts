<?php

/**
 * @file
 * All settings come from the environment, see ci/app.sh.
 *
 * So this file has no password and can be in git. What you set with the mouse
 * is in the database, and goes to config/sync with "dr config:export".
 */

$databases['default']['default'] = [
  'driver' => 'mysql',
  'host' => (string) getenv('DB_HOST'),
  'port' => getenv('DB_PORT') ?: '3306',
  'database' => (string) getenv('DB_NAME'),
  'username' => (string) getenv('DB_USER'),
  'password' => (string) getenv('DB_PASSWORD'),
  'init_commands' => [
    'isolation_level' => 'SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED',
  ],
];

$settings['hash_salt'] = hash_hmac('sha256', 'hash_salt', (string) getenv('APP_SECRET'));
$settings['config_sync_directory'] = '../config/sync';
$settings['update_free_access'] = FALSE;

// Drupal remembers the paths of its files in the database. Every release is in
// another directory, so each needs a memory of its own.
$settings['deployment_identifier'] = hash('xxh3', __DIR__);

// The addresses that this website answers to. Others are refused.
$guestbook_host = parse_url(getenv('APP_URL') ?: 'http://localhost', PHP_URL_HOST);
$settings['trusted_host_patterns'] = ['^' . preg_quote($guestbook_host) . '$', '^localhost$'];

// Drupal would make the directory read-only, and the next deployment couldn't
// remove it.
$settings['skip_permissions_hardening'] = TRUE;

if (getenv('APP_ENV') === 'development') {
  $config['system.logging']['error_level'] = 'verbose';
  $config['system.performance']['css']['preprocess'] = FALSE;
  $config['system.performance']['js']['preprocess'] = FALSE;
}
