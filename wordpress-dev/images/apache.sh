#!/bin/bash

set -euo pipefail

## Serves a directory with Apache and PHP, in the foreground and without root: apache.sh <directory> <port>
## The website, your dev site and the tests of the CI all use it, so a rule in .htaccess means the same
## in all of them.

root=$(cd "${1:?which directory?}" && pwd)
port=${2:?which port?}
run=$(mktemp -d)

## people see errors on the dev site, and the log has them everywhere
errors=off
timestamps=0
if [[ ${APP_ENV:-production} == development ]]; then
    errors=on
    timestamps=1
fi

cat << CONF > "$run/apache.conf"
ServerRoot /var/www
ServerName localhost
Listen $port
PidFile $run/apache.pid
Mutex file:$run
DocumentRoot "$root"
ServerTokens Prod
ServerSignature Off
TraceEnable Off

LoadModule mpm_prefork_module modules/mod_mpm_prefork.so
LoadModule authz_core_module modules/mod_authz_core.so
LoadModule alias_module modules/mod_alias.so
LoadModule deflate_module modules/mod_deflate.so
LoadModule dir_module modules/mod_dir.so
LoadModule env_module modules/mod_env.so
LoadModule expires_module modules/mod_expires.so
LoadModule filter_module modules/mod_filter.so
LoadModule headers_module modules/mod_headers.so
LoadModule log_config_module modules/mod_log_config.so
LoadModule mime_module modules/mod_mime.so
LoadModule rewrite_module modules/mod_rewrite.so
LoadModule setenvif_module modules/mod_setenvif.so
LoadModule unixd_module modules/mod_unixd.so
LoadModule php_module modules/mod_php85.so

StartServers 2
MinSpareServers 1
MaxSpareServers 4
MaxRequestWorkers 16

TypesConfig /etc/apache2/mime.types
DirectoryIndex index.php index.html
ErrorLog /dev/stderr
LogFormat "%t \"%r\" %>s %b" short
CustomLog /dev/stdout short

Header always set X-Content-Type-Options nosniff

## nothing outside of the website, and no .htaccess there either
<Directory />
    AllowOverride None
    Require all denied
</Directory>
<Directory "$root">
    Options FollowSymLinks
    AllowOverride All
    Require all granted
</Directory>
<FilesMatch "\.php$">
    SetHandler application/x-httpd-php
</FilesMatch>
## .git, .env and their like
<LocationMatch "/\.(?!well-known/)">
    Require all denied
</LocationMatch>

php_admin_flag expose_php off
php_flag display_errors $errors
php_flag log_errors on
php_value error_log /dev/stderr
php_value upload_max_filesize 32M
php_value post_max_size 32M
php_value memory_limit 256M
php_admin_value upload_tmp_dir $run
php_admin_value session.save_path $run
php_admin_flag session.cookie_httponly on
php_admin_value session.cookie_samesite Lax
php_admin_flag opcache.validate_timestamps $timestamps
php_admin_value opcache.revalidate_freq 0
CONF

exec httpd -D FOREGROUND -f "$run/apache.conf"
