<?php
// Kopieer dit bestand naar config.php en pas de waarden aan.
// config.php staat in .gitignore en wordt nooit gecommit.

define('APP_ENV', 'local');   // 'local' of 'production'
define('BASE_PATH', '');      // '' lokaal (Herd serveert vanuit public/), '/budget-app' op productie

define('DB_HOST', '127.0.0.1');
define('DB_PORT', 3306);
define('DB_NAME', 'budget_app');
define('DB_USER', 'root');
define('DB_PASS', '');
define('DB_CHARSET', 'utf8mb4');
