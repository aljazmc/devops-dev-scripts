<?php
/**
 * The rules for messages. They need nothing of WordPress, so their tests don't either.
 *
 * @package Guestbook
 */

namespace Guestbook;

const LONGEST_NAME    = 50;
const LONGEST_MESSAGE = 280;

/**
 * What is wrong with a message, for the visitor, or nothing.
 *
 * @param string $name    Who writes, without spaces around.
 * @param string $message What they write, without spaces around.
 */
function problem( string $name, string $message ): string {
	return match ( true ) {
		'' === $name || '' === $message        => 'Please write a name and a message.',
		mb_strlen( $name ) > LONGEST_NAME       => 'The name is longer than ' . LONGEST_NAME . ' letters.',
		mb_strlen( $message ) > LONGEST_MESSAGE => 'The message is longer than ' . LONGEST_MESSAGE . ' letters.',
		default                                 => '',
	};
}
