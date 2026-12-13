<?php
/**
 * What [guestbook] shows.
 *
 * @package Guestbook
 * @var array{problem: string, name: string, message: string} $form
 */

namespace Guestbook;

defined( 'ABSPATH' ) || exit;

?>
<form method="post" action="<?php echo esc_url( home_url( '/' ) ); ?>">
	<?php if ( '' !== $form['problem'] ) : ?>
		<p role="alert"><?php echo esc_html( $form['problem'] ); ?></p>
	<?php endif; ?>
	<input type="hidden" name="guestbook" value="1">
	<input type="hidden" name="token" value="<?php echo esc_attr( wp_create_nonce( 'guestbook' ) ); ?>">
	<label>Name <input name="author_name" maxlength="50" required value="<?php echo esc_attr( $form['name'] ); ?>"></label>
	<label>Message <textarea name="message" maxlength="280" required><?php echo esc_textarea( $form['message'] ); ?></textarea></label>
	<button>Send</button>
</form>
<?php foreach ( latest() as $guestbook_entry ) : ?>
	<article>
		<p><?php echo esc_html( $guestbook_entry->message ); ?></p>
		<footer><?php echo esc_html( $guestbook_entry->name ); ?>, <time><?php echo esc_html( $guestbook_entry->created_at ); ?></time></footer>
	</article>
<?php endforeach; ?>
<p class="version">Deployed from <?php echo esc_html( getenv( 'APP_VERSION' ) ?: 'your files' ); ?></p>
