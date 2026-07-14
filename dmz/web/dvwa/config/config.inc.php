<?php

$DBMS = 'MySQL';

$_DVWA = array();
$_DVWA[ 'db_server' ]   = getenv('DVWA_DB_HOST') ?: getenv('DB_SERVER') ?: '127.0.0.1';
$_DVWA[ 'db_database' ] = getenv('DVWA_DB_NAME') ?: getenv('DB_DATABASE') ?: 'dvwa';
$_DVWA[ 'db_user' ]     = getenv('DVWA_DB_USER') ?: getenv('DB_USER') ?: 'dvwa';
$_DVWA[ 'db_password' ] = getenv('DVWA_DB_PASSWORD') ?: getenv('DB_PASSWORD') ?: 'p@ssw0rd';
$_DVWA[ 'db_port']      = getenv('DVWA_DB_PORT') ?: getenv('DB_PORT') ?: '3306';
$_DVWA[ 'recaptcha_public_key' ]  = getenv('RECAPTCHA_PUBLIC_KEY') ?: '';
$_DVWA[ 'recaptcha_private_key' ] = getenv('RECAPTCHA_PRIVATE_KEY') ?: '';
$_DVWA[ 'default_security_level' ] = getenv('DEFAULT_SECURITY_LEVEL') ?: 'impossible';
$_DVWA[ 'default_locale' ] = getenv('DEFAULT_LOCALE') ?: 'en';
$_DVWA[ 'disable_authentication' ] = getenv('DISABLE_AUTHENTICATION') ?: false;
define ('MYSQL', 'mysql');
define ('SQLITE', 'sqlite');
$_DVWA['SQLI_DB'] = getenv('SQLI_DB') ?: MYSQL;
?>
