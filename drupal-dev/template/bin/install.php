<?php

/**
 * @file
 * Installs Drupal into an empty database: php bin/install.php.
 *
 * The profile and all settings come from config/sync, so a new website is like
 * the old one. The command "dr install" of Drupal can only do SQLite. Without
 * config/sync, it installs the profile minimal, to make a first one.
 */

declare(strict_types=1);

chdir(__DIR__ . '/../web');
$autoloader = require 'autoload.php';
require_once 'core/includes/install.core.inc';

$name = getenv('ADMIN_USER');
$password = getenv('ADMIN_PASSWORD');
if ($name === FALSE || $password === FALSE) {
  fwrite(STDERR, "ADMIN_USER and ADMIN_PASSWORD are missing.\n");
  exit(1);
}

$configured = file_exists('../config/sync/core.extension.yml');

install_drupal($autoloader, [
  'interactive' => FALSE,
  'parameters' => ['langcode' => 'en', 'profile' => 'minimal']
    + ($configured ? ['existing_config' => TRUE] : []),
  'forms' => [
    'install_configure_form' => [
      'site_name' => 'Guestbook',
      'site_mail' => 'dev@example.com',
      'account' => [
        'name' => $name,
        'mail' => "$name@example.com",
        'pass' => ['pass1' => $password, 'pass2' => $password],
      ],
      'enable_update_status_module' => FALSE,
      'enable_update_status_emails' => NULL,
    ],
  ],
]);

echo 'Installed Drupal ' . \Drupal::VERSION . ", with the administrator $name.\n";
