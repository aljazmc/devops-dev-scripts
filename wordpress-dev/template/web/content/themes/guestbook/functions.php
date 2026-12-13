<?php
/**
 * The theme.
 *
 * @package Guestbook
 */

add_action(
	'wp_enqueue_scripts',
	function () {
		// The time of the file makes browsers load it again after a change.
		wp_enqueue_style( 'guestbook', get_stylesheet_uri(), array(), (string) filemtime( __DIR__ . '/style.css' ) );
	}
);
