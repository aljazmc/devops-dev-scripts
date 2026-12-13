<?php

/** Starts the Joomla that ci/app.sh has installed for the tests. */

declare(strict_types=1);

define('_JEXEC', 1);
define('JPATH_BASE', dirname(__DIR__) . '/joomla');

require_once JPATH_BASE . '/includes/defines.php';
require_once JPATH_BASE . '/includes/framework.php';
require_once dirname(__DIR__) . '/vendor/autoload.php';

JLoader::registerNamespace('Dev\\Component\\Guestbook\\Site', dirname(__DIR__) . '/component/site/src');
