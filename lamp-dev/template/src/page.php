<?php

/**
 * @var App\Guestbook $guestbook
 * @var Closure(string): string $text makes text safe for HTML
 * @var string $error
 * @var string $name
 * @var string $message
 */

?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width">
    <title>Guestbook</title>
    <link rel="stylesheet" href="/style.css">
</head>
<body>
    <main>
        <h1>Guestbook</h1>
        <form method="post" action="/">
            <?php if ($error !== '') : ?>
                <p role="alert"><?= $text($error) ?></p>
            <?php endif ?>
            <input type="hidden" name="token" value="<?= $text($_SESSION['token']) ?>">
            <label>Name <input name="name" maxlength="50" required value="<?= $text($name) ?>"></label>
            <label>Message <textarea name="message" maxlength="280" required><?= $text($message) ?></textarea></label>
            <button>Send</button>
        </form>
        <?php foreach ($guestbook->latest() as $entry) : ?>
            <article>
                <p><?= $text($entry['message']) ?></p>
                <footer><?= $text($entry['name']) ?>, <time><?= $text($entry['created_at']) ?></time></footer>
            </article>
        <?php endforeach ?>
    </main>
    <footer>Deployed from <?= $text(getenv('APP_VERSION') ?: 'your files') ?></footer>
</body>
</html>
