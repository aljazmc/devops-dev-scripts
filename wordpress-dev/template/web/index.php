<?php
/**
 * WordPress itself is a package in wp/, so an update is one line in composer.lock.
 *
 * @package Guestbook
 */

define( 'WP_USE_THEMES', true );
require __DIR__ . '/wp/wp-blog-header.php';
