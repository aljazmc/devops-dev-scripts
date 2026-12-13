<?php

declare(strict_types=1);

use App\Database;
use App\Guestbook;

require __DIR__ . '/../vendor/autoload.php';

if (parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) !== '/') {
    http_response_code(404);
    exit('There is no such page.');
}

session_start();
$_SESSION['token'] ??= bin2hex(random_bytes(16));

$guestbook = new Guestbook(Database::open());
$error = '';
$name = is_string($_POST['name'] ?? null) ? $_POST['name'] : '';
$message = is_string($_POST['message'] ?? null) ? $_POST['message'] : '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    ## only a form of this page knows the token, so another website can't write in your name
    if (!hash_equals($_SESSION['token'], (string) ($_POST['token'] ?? ''))) {
        http_response_code(403);
        exit('This form is too old. Please go back, reload the page and try again.');
    }
    try {
        $guestbook->write($name, $message);
        ## a reload of the page would send the form again otherwise
        header('Location: /', true, 303);
        exit;
    } catch (InvalidArgumentException $problem) {
        http_response_code(422);
        $error = $problem->getMessage();
    }
}

header("Content-Security-Policy: default-src 'self'; frame-ancestors 'none'");
$text = static fn (string $value): string => htmlspecialchars($value, ENT_QUOTES);

require __DIR__ . '/../src/page.php';
