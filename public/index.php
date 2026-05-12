<?php
declare(strict_types=1);

require __DIR__ . '/../bootstrap.php';

use App\Core\Database;

$dbStatus  = 'fail';
$dbMessage = '';
$migrationsTableExists = false;
$migrationsApplied = [];

try {
    $pdo = Database::pdo();
    $row = $pdo->query('SELECT 1 AS ok')->fetch();
    $dbStatus = ($row && (int) $row['ok'] === 1) ? 'ok' : 'fail';

    $migrationsTableExists = (bool) $pdo->query("SHOW TABLES LIKE 'migrations'")->fetch();
    if ($migrationsTableExists) {
        $migrationsApplied = $pdo
            ->query('SELECT name FROM migrations ORDER BY id')
            ->fetchAll(\PDO::FETCH_COLUMN);
    }
} catch (\Throwable $e) {
    $dbMessage = $e->getMessage();
}
?><!doctype html>
<html lang="nl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Budget App — skeleton</title>
    <link rel="stylesheet" href="<?= e(asset('assets/css/app.css')) ?>">
</head>
<body class="skeleton">
    <main class="skeleton__main">
        <h1 class="skeleton__title">Budget App</h1>
        <p class="skeleton__intro">Skeleton draait. Fase 0 controle:</p>

        <dl class="skeleton__checks">
            <dt>PHP-versie</dt>
            <dd><?= e(PHP_VERSION) ?></dd>

            <dt>APP_ENV</dt>
            <dd><?= e(APP_ENV) ?></dd>

            <dt>BASE_PATH</dt>
            <dd><code><?= e(BASE_PATH === '' ? '(leeg)' : BASE_PATH) ?></code></dd>

            <dt>Database</dt>
            <dd class="skeleton__status skeleton__status--<?= e($dbStatus) ?>">
                <?= e($dbStatus) ?><?= $dbMessage !== '' ? ' — ' . e($dbMessage) : '' ?>
            </dd>

            <dt>Migrations-tabel</dt>
            <dd><?= $migrationsTableExists ? 'aanwezig' : 'nog niet aangemaakt — draai <code>php migrations/migrate.php</code>' ?></dd>

            <dt>Toegepaste migraties</dt>
            <dd><?= $migrationsApplied
                ? e(implode(', ', $migrationsApplied))
                : '(nog geen)' ?></dd>
        </dl>
    </main>
</body>
</html>
