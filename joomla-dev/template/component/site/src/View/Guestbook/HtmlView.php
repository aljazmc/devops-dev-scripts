<?php

declare(strict_types=1);

namespace Dev\Component\Guestbook\Site\View\Guestbook;

use Dev\Component\Guestbook\Site\Service\Guestbook;
use Joomla\CMS\Factory;
use Joomla\CMS\MVC\View\HtmlView as BaseHtmlView;
use Joomla\Database\DatabaseInterface;

/** Gives tmpl/guestbook/default.php what it shows. */
final class HtmlView extends BaseHtmlView
{
    public string $problem = '';
    public string $author = '';
    public string $message = '';
    public string $version = '';

    /** @var list<object{name: string, message: string, created_at: string}> */
    public array $messages = [];

    public function display($tpl = null): void
    {
        $this->messages = new Guestbook(Factory::getContainer()->get(DatabaseInterface::class))->latest();
        $this->version = getenv('APP_VERSION') ?: 'your files';
        $this->getDocument()->getWebAssetManager()
            ->registerAndUseStyle('com_guestbook', 'com_guestbook/guestbook.css', ['version' => 'auto']);

        parent::display($tpl);
    }
}
