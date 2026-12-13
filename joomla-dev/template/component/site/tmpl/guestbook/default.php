<?php

/** @var Dev\Component\Guestbook\Site\View\Guestbook\HtmlView $this */

defined('_JEXEC') || exit;

use Joomla\CMS\HTML\HTMLHelper;
use Joomla\CMS\Router\Route;

?>
<div class="guestbook">
    <h1>Guestbook</h1>
    <form method="post" action="<?= Route::_('index.php?option=com_guestbook&view=guestbook') ?>">
        <?php if ($this->problem !== '') : ?>
            <p role="alert"><?= $this->escape($this->problem) ?></p>
        <?php endif ?>
        <input type="hidden" name="task" value="write">
        <?= HTMLHelper::_('form.token') ?>
        <label>Name <input name="author" maxlength="50" required value="<?= $this->escape($this->author) ?>"></label>
        <label>Message
            <textarea name="message" maxlength="280" required><?= $this->escape($this->message) ?></textarea>
        </label>
        <button>Send</button>
    </form>
    <?php foreach ($this->messages as $entry) : ?>
        <article>
            <p><?= $this->escape($entry->message) ?></p>
            <footer><?= $this->escape($entry->name) ?>, <time><?= $this->escape($entry->created_at) ?></time></footer>
        </article>
    <?php endforeach ?>
    <footer>Deployed from <?= $this->escape($this->version) ?></footer>
</div>
