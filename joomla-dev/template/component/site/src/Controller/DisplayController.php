<?php

declare(strict_types=1);

namespace Dev\Component\Guestbook\Site\Controller;

use Dev\Component\Guestbook\Site\Service\Guestbook;
use InvalidArgumentException;
use Joomla\CMS\Factory;
use Joomla\CMS\MVC\Controller\BaseController;
use Joomla\CMS\Session\Session;
use Joomla\CMS\Uri\Uri;
use Joomla\Database\DatabaseInterface;
use RuntimeException;

/** Shows the page, and takes the form: task=write. */
final class DisplayController extends BaseController
{
    protected $default_view = 'guestbook';

    public function write(): void
    {
        ## only a form of this website knows the token, so another one can't write in your name
        if (!Session::checkToken()) {
            throw new RuntimeException('This form is too old. Please go back, reload the page and try again.', 403);
        }

        ## getString() would remove everything that looks like HTML. The page makes it harmless instead.
        $post = $this->input->post;
        $name = (string) $post->get('author', '', 'raw');
        $message = (string) $post->get('message', '', 'raw');
        try {
            new Guestbook(Factory::getContainer()->get(DatabaseInterface::class))->write($name, $message);
        } catch (InvalidArgumentException $problem) {
            $this->app->setHeader('status', '422', true);
            $view = $this->getView('guestbook', 'html');
            $view->problem = $problem->getMessage();
            $view->author = $name;
            $view->message = $message;
            $this->input->set('view', 'guestbook');
            $this->display();

            return;
        }

        ## a reload of the page would send the form again otherwise
        $this->setRedirect(Uri::base());
    }
}
