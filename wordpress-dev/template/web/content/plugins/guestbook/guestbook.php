<?php
/**
 * Plugin Name: Guestbook
 * Description: A guestbook, with the shortcode [guestbook].
 * Version: 1.0.0
 * Requires PHP: 8.5
 * License: GPL-2.0-or-later
 *
 * @package Guestbook
 */

namespace Guestbook;

defined( 'ABSPATH' ) || exit;

require_once __DIR__ . '/rules.php';

const VERSION = 1; // Of the table: raise it with every change in migrate().

/**
 * Brings the table to the state that this code needs. The deployment calls it, see ci/app.sh.
 */
function migrate(): void {
	global $wpdb;

	if ( (int) get_option( 'guestbook_version' ) === VERSION ) {
		return;
	}

	require_once ABSPATH . 'wp-admin/includes/upgrade.php';
	// WordPress compares this with the table, and adds what is missing.
	dbDelta(
		"CREATE TABLE {$wpdb->prefix}guestbook (
			id bigint(20) unsigned NOT NULL AUTO_INCREMENT,
			name varchar(50) NOT NULL,
			message varchar(280) NOT NULL,
			created_at datetime NOT NULL,
			PRIMARY KEY  (id)
		) {$wpdb->get_charset_collate()};"
	);
	update_option( 'guestbook_version', VERSION );
}
register_activation_hook( __FILE__, __NAMESPACE__ . '\migrate' );

/**
 * Saves a message.
 *
 * @param string $name    Who writes.
 * @param string $message What they write.
 * @return string What is wrong, or nothing.
 */
function write( string $name, string $message ): string {
	global $wpdb;

	$name    = mb_trim( $name );
	$message = mb_trim( $message );
	$problem = problem( $name, $message );
	if ( '' === $problem ) {
		// phpcs:ignore WordPress.DB.DirectDatabaseQuery -- WordPress has no other way to a table of a plugin.
		$wpdb->insert(
			"{$wpdb->prefix}guestbook",
			array(
				'name'       => $name,
				'message'    => $message,
				'created_at' => current_time( 'mysql', true ),
			)
		);
	}

	return $problem;
}

/**
 * The messages, the newest first.
 *
 * @param int $count How many.
 */
function latest( int $count = 20 ): array {
	global $wpdb;

	// phpcs:ignore WordPress.DB.DirectDatabaseQuery -- As above, and nobody should see an old list.
	return $wpdb->get_results( $wpdb->prepare( "SELECT * FROM {$wpdb->prefix}guestbook ORDER BY id DESC LIMIT %d", $count ) );
}

/**
 * Takes the form before anything is printed, so that it can send the browser on to the page.
 */
function receive(): void {
	if ( ! isset( $_POST['guestbook'] ) ) {
		return;
	}
	if ( ! isset( $_POST['token'] ) || ! wp_verify_nonce( sanitize_key( $_POST['token'] ), 'guestbook' ) ) {
		wp_die( 'This form is too old. Please go back, reload the page and try again.', '', array( 'response' => 403 ) );
	}

	// The text is kept as it was written, and made safe where it is printed.
	// phpcs:disable WordPress.Security.ValidatedSanitizedInput.InputNotSanitized
	$name    = isset( $_POST['author_name'] ) && is_string( $_POST['author_name'] ) ? wp_unslash( $_POST['author_name'] ) : '';
	$message = isset( $_POST['message'] ) && is_string( $_POST['message'] ) ? wp_unslash( $_POST['message'] ) : '';
	// phpcs:enable

	$problem = write( $name, $message );
	if ( '' === $problem ) {
		wp_safe_redirect( home_url( '/' ), 303 );
		exit;
	}
	status_header( 422 );
	$GLOBALS['guestbook_form'] = compact( 'problem', 'name', 'message' );
}
add_action( 'template_redirect', __NAMESPACE__ . '\receive' );

/**
 * The form and the messages, for [guestbook].
 */
function page(): string {
	$form = $GLOBALS['guestbook_form'] ?? array(
		'problem' => '',
		'name'    => '',
		'message' => '',
	);

	ob_start();
	require __DIR__ . '/page.php';
	return (string) ob_get_clean();
}
add_shortcode( 'guestbook', __NAMESPACE__ . '\page' );
