<?php

/**
 * All settings of Joomla. Those that differ between computers, and the secrets, come from the environment,
 * see ci/app.sh. So this file has no password and can be in git. Joomla finds it through a link.
 */

class JConfig
{
    public $offline = false;
    public $offline_message = 'This site is down for maintenance.<br>Please check back again soon.';
    public $display_offline_message = 1;
    public $offline_image = '';
    public $sitename = 'Guestbook';
    public $editor = 'tinymce';
    public $captcha = '0';
    public $list_limit = 20;
    public $access = 1;
    public $frontediting = 1;
    public $debug = false;
    public $debug_lang = false;
    public $debug_lang_const = true;
    public $dbtype = 'mysqli';
    public $dbprefix = 'jml_';
    public $dbencryption = 0;
    public $dbsslverifyservercert = false;
    public $dbsslkey = '';
    public $dbsslcert = '';
    public $dbsslca = '';
    public $dbsslcipher = '';
    public $force_ssl = 0;
    public $live_site = '';
    public $gzip = false;
    public $helpurl = 'https://help.joomla.org/proxy?keyref=Help{major}{minor}:{keyref}&lang={langcode}';
    public $offset = 'UTC';
    public $cors = false;
    public $cors_allow_origin = '*';
    public $cors_allow_methods = '';
    public $cors_allow_headers = 'Content-Type,X-Joomla-Token,Authorization';
    public $mailonline = false;
    public $mailer = 'mail';
    public $mailfrom = 'dev@example.com';
    public $fromname = 'Guestbook';
    public $sendmail = '/usr/sbin/sendmail';
    public $smtpauth = false;
    public $smtpuser = '';
    public $smtppass = '';
    public $smtphost = 'localhost';
    public $smtpsecure = 'none';
    public $smtpport = 25;
    public $caching = 0;
    public $cache_handler = 'file';
    public $cachetime = 15;
    public $cache_platformprefix = false;
    public $MetaDesc = '';
    public $MetaAuthor = true;
    public $MetaVersion = false;
    public $robots = '';
    public $sef = true;
    public $sef_rewrite = true;
    public $sef_suffix = false;
    public $unicodeslugs = false;
    public $feed_limit = 10;
    public $feed_email = 'none';
    public $lifetime = 15;
    public $session_handler = 'database';
    public $shared_session = false;
    public $session_metadata = true;

    public $host;
    public $user;
    public $password;
    public $db;
    public $secret;
    public $error_reporting;
    public $log_path = __DIR__ . '/joomla/administrator/logs';
    public $tmp_path = __DIR__ . '/joomla/tmp';

    public function __construct()
    {
        $this->host = getenv('DB_HOST') . ':' . (getenv('DB_PORT') ?: '3306');
        $this->user = (string) getenv('DB_USER');
        $this->password = (string) getenv('DB_PASSWORD');
        $this->db = (string) getenv('DB_NAME');
        $this->secret = hash_hmac('sha256', 'joomla', (string) getenv('APP_SECRET'));
        $this->error_reporting = getenv('APP_ENV') === 'development' ? 'maximum' : 'default';
    }
}
