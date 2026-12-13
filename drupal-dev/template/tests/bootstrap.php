<?php

/**
 * @file
 * Starts the Drupal that ci/app.sh has installed for the tests.
 *
 * The package of Drupal 12 comes without the classes for kernel tests, such as
 * KernelTestBase. So these tests use a whole website, which is what counts.
 */

declare(strict_types=1);

use Drupal\Core\DrupalKernel;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Session\Session;
use Symfony\Component\HttpFoundation\Session\Storage\MockArraySessionStorage;

chdir(__DIR__ . '/../web');
$autoloader = require 'autoload.php';

$request = Request::create('http://localhost/');
$request->setSession(new Session(new MockArraySessionStorage()));
$kernel = DrupalKernel::createFromRequest($request, $autoloader, 'prod');
$kernel->boot();
$kernel->preHandle($request);
