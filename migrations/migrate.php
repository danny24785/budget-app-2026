<?php
declare(strict_types=1);

require __DIR__ . '/../bootstrap.php';

use App\Core\Database;

$pdo = Database::pdo();

$pdo->exec("
    CREATE TABLE IF NOT EXISTS migrations (
        id     INT UNSIGNED  NOT NULL AUTO_INCREMENT,
        name   VARCHAR(255)  NOT NULL,
        ran_at DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (id),
        UNIQUE KEY uk_migrations_name (name)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
");

$applied = array_flip(
    $pdo->query('SELECT name FROM migrations')->fetchAll(PDO::FETCH_COLUMN)
);

$files = glob(__DIR__ . '/[0-9]*.sql') ?: [];
sort($files);

$ran = 0;
foreach ($files as $file) {
    $name = basename($file);
    if (isset($applied[$name])) {
        echo "  skip  {$name}\n";
        continue;
    }

    $sql = file_get_contents($file);
    if ($sql === false) {
        fwrite(STDERR, "  FAIL  kon {$name} niet lezen\n");
        exit(1);
    }

    try {
        $pdo->exec($sql);
        $stmt = $pdo->prepare('INSERT INTO migrations (name) VALUES (?)');
        $stmt->execute([$name]);
        echo "  run   {$name}\n";
        $ran++;
    } catch (\Throwable $e) {
        fwrite(STDERR, "  FAIL  {$name}: " . $e->getMessage() . "\n");
        exit(1);
    }
}

echo "\nKlaar. {$ran} migratie(s) toegepast.\n";
