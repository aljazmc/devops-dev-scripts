<?php
/**
 * All settings come from the environment, see ci/app.sh. So this file has no password and can be in git.
 *
 * @package Guestbook
 */

$guestbook_env    = getenv( 'APP_ENV' ) ?: 'local';
$guestbook_secret = (string) getenv( 'APP_SECRET' );

define( 'DB_NAME', (string) getenv( 'DB_NAME' ) );
define( 'DB_USER', (string) getenv( 'DB_USER' ) );
define( 'DB_PASSWORD', (string) getenv( 'DB_PASSWORD' ) );
define( 'DB_HOST', getenv( 'DB_HOST' ) . ':' . ( getenv( 'DB_PORT' ) ?: '3306' ) );
define( 'DB_CHARSET', 'utf8mb4' );
define( 'DB_COLLATE', '' );
$table_prefix = 'wp_';

/* The keys for cookies and forms, all different and all made of one secret. */
foreach ( array( 'AUTH', 'SECURE_AUTH', 'LOGGED_IN', 'NONCE' ) as $guestbook_key ) {
	define( "{$guestbook_key}_KEY", hash_hmac( 'sha256', "{$guestbook_key}_KEY", $guestbook_secret ) );
	define( "{$guestbook_key}_SALT", hash_hmac( 'sha256', "{$guestbook_key}_SALT", $guestbook_secret ) );
}

define( 'WP_HOME', getenv( 'APP_URL' ) ?: 'http://localhost' );
define( 'WP_SITEURL', WP_HOME . '/wp' );
define( 'WP_CONTENT_DIR', __DIR__ . '/content' );
define( 'WP_CONTENT_URL', WP_HOME . '/content' );

define( 'WP_ENVIRONMENT_TYPE', 'production' === $guestbook_env ? 'production' : 'local' );
define( 'WP_DEBUG', 'production' !== $guestbook_env );
define( 'WP_DEBUG_DISPLAY', 'development' === $guestbook_env );

// Plugins and updates come through the repository and its tests. What somebody installs with the mouse
// would be gone after the next deployment.
define( 'DISALLOW_FILE_MODS', true );
define( 'AUTOMATIC_UPDATER_DISABLED', true );

if ( ! defined( 'ABSPATH' ) ) {
	define( 'ABSPATH', __DIR__ . '/wp/' );
}
require_once ABSPATH . 'wp-settings.php';
