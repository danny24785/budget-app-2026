# Plan — Huishoudboekje Webapp

> **Status:** plan, nog niets gebouwd. Laatst bijgewerkt op 2026-05-12.
>
> Dit document bevat alleen ontwerp- en architectuurkeuzes. Implementatie volgt pas na akkoord.

---

## 1. Doel & scope

Een persoonlijke webapp om maandelijks inkomsten en uitgaven bij te houden, met overzicht per maand, archief, vaste lasten en categoriebeheer. Eén gebruiker, achter login, gehost op bestaande shared hosting in een subfolder van het bestaande domein.

---

## 2. Bevestigde keuzes

| Onderwerp | Keuze |
|---|---|
| Hosting | Shared hosting (DirectAdmin) — al beschikbaar |
| Domein | Bestaand, app komt in **subfolder `/budget-app/`** |
| HTTPS | Aan via Let's Encrypt (DirectAdmin) |
| PHP-versie | **8.5** |
| Database | **MySQL** (al beschikbaar) |
| Backend | **Plain PHP 8.5 + PDO** (geen framework) |
| Frontend | Server-rendered HTML + minimale vanilla JS — **mobile-first SCSS (Sass) volgens BEM** |
| Authenticatie | E-mail + wachtwoord (één gebruiker, schema laat uitbreiding toe) |
| Categorieën | **Twee aparte lijsten**: inkomsten vs. uitgaven |
| Backup | Handmatige **CSV-export** vanuit beheerscherm |
| Salaris-detectie | **Checkbox "dit is salaris"** op inkomst |
| Bewerken/verwijderen | Inkomsten en uitgaven zijn achteraf bewerk- en verwijderbaar |

---

## 3. Waarom plain PHP + PDO (en geen framework)?

- **Past 1-op-1 op DirectAdmin shared hosting** — geen Composer/CLI/SSH vereist om te deployen.
- **Geen overhead** voor een persoonlijke app met ~paar honderd records per jaar. KISS.
- **PDO** geeft veilige prepared statements (geen SQL-injectie) en een schone OO-API.
- Laravel/Symfony kan technisch wel, maar vraagt meer hostingcapaciteit en deploy-complexiteit (composer install, queue workers, .env handling). Voor deze scope is dat overkill.

> Composer wordt **niet** vereist. Mocht er later toch een library nodig zijn, kan Composer lokaal draaien en de `vendor/`-map worden meegedeployd.

---

## 4. Architectuur — mappenstructuur

```
budget-app/
├── public/                 ← document root (subfolder van public_html)
│   ├── index.php           ← front controller (router)
│   ├── .htaccess           ← rewrite alle requests naar index.php
│   └── assets/
│       ├── css/app.css     ← gecompileerde output van scss/app.scss
│       └── js/app.js
├── scss/                   ← SCSS-bronbestanden, lokaal gecompileerd
│   ├── app.scss            ← entry point, importeert de rest
│   ├── abstracts/          ← _variables, _mixins, _functions
│   ├── base/               ← _reset, _typography
│   ├── layout/             ← _header, _nav, _footer
│   └── components/         ← _button, _form, _transaction-list, _saldo, ...
├── src/
│   ├── Core/               ← Router, Database (PDO wrapper), Auth, View, Csrf
│   ├── Controllers/        ← Home, Transactions, Archive, Recurring,
│   │                         Categories, Auth, Export
│   ├── Repositories/       ← TransactionRepository, CategoryRepository,
│   │                         RecurringRepository, UserRepository
│   └── Helpers/            ← Money, DateRange, Validation
├── views/                  ← PHP-templates (layout + partials per scherm)
├── migrations/             ← genummerde .sql bestanden voor schema-updates
├── storage/
│   └── logs/               ← errorlog (buiten document root)
├── config.php              ← DB-credentials, base URL — buiten document root
└── PLAN.md
```

**Belangrijk:** alleen `public/` wordt door de webserver geserveerd. `src/`, `config.php` en `storage/` staan **buiten** de document root zodat ze niet via een URL te benaderen zijn.

### Concrete plaatsing op DirectAdmin (subfolder-scenario)

Op standaard DirectAdmin shared hosting kun je de document root van een **subfolder** van het hoofddomein niet verleggen — alles onder `public_html/` is publiek, en de URL `https://domein.tld/budget-app/` mapt 1-op-1 naar `public_html/budget-app/`. De projectstructuur uit het schema hierboven wordt daarom als volgt fysiek gedeployed:

```
public_html/
└── budget-app/                ← inhoud van project-map public/ komt HIER
    ├── index.php
    ├── .htaccess
    └── assets/...
~/private_budget-app/          ← één niveau boven public_html (indien toegankelijk)
├── bootstrap.php              ← initialiseert autoload, config, router
├── src/
├── views/
├── migrations/
├── storage/
└── config.php
```

`public_html/budget-app/index.php` doet `require __DIR__ . '/../../private_budget-app/bootstrap.php';`. Als je hostingaccount geen toegang geeft buiten `public_html`, dan plaatsen we deze map als `public_html/_private_budget-app/` met een `.htaccess` die **alle** requests blokkeert (`Require all denied`).

> **Extra veiligheidslaag bij de fallback**: omdat een `.htaccess`-parsefout `Require all denied` kortstondig kan uitschakelen, voegen we daarnaast een expliciete `<Files config.php> Require all denied </Files>`-regel toe én plaatsen we `config.php` met restrictieve filesystem-permissies (`0640`). Zo blijft het secrets-bestand beschermd ook als de map-regel zou falen.

**Alternatief (aanbevolen op termijn):** maak `budget.<jouwdomein>` aan als subdomein in DirectAdmin en wijs de docroot rechtstreeks naar `public/`. Dan vervalt de subfolder-truc en is `RewriteBase` simpelweg `/`.

---

## 5. Database-ontwerp (MySQL, InnoDB, utf8mb4)

### Tabellen

**`users`**
```
id              INT UNSIGNED PK AUTO_INCREMENT
email           VARCHAR(255) UNIQUE NOT NULL
password_hash   VARCHAR(255) NOT NULL          -- bcrypt via password_hash()
created_at      DATETIME NOT NULL
```

**`categories`**
```
id              INT UNSIGNED PK AUTO_INCREMENT
user_id         INT UNSIGNED NOT NULL FK → users.id
name            VARCHAR(100) NOT NULL
type            ENUM('income','expense') NOT NULL
created_at      DATETIME NOT NULL
UNIQUE KEY (user_id, type, name)               -- uniek binnen lijst
```

**`transactions`** — één tabel voor inkomsten én uitgaven
```
id              INT UNSIGNED PK AUTO_INCREMENT
user_id         INT UNSIGNED NOT NULL FK → users.id
type            ENUM('income','expense') NOT NULL
date            DATE NOT NULL
title           VARCHAR(150) NOT NULL          -- "korte omschrijving" / titel
description     TEXT NULL
amount_cents    INT UNSIGNED NOT NULL          -- bedragen als integer (eurocenten)
category_id     INT UNSIGNED NOT NULL FK → categories.id
is_salary       TINYINT(1) NOT NULL DEFAULT 0  -- alleen relevant bij type='income'
recurring_id    INT UNSIGNED NULL FK → recurring_expenses.id
created_at      DATETIME NOT NULL
updated_at      DATETIME NOT NULL
INDEX (user_id, date)
INDEX (user_id, type, date)
```

**`recurring_expenses`**
```
id              INT UNSIGNED PK AUTO_INCREMENT
user_id         INT UNSIGNED NOT NULL FK → users.id
title           VARCHAR(150) NOT NULL
amount_cents    INT UNSIGNED NOT NULL
category_id     INT UNSIGNED NOT NULL FK → categories.id
frequency       ENUM('monthly','4weeks','quarterly','halfyear','yearly') NOT NULL
next_due_date   DATE NOT NULL                  -- volgende verwachte boekingsdatum
active          TINYINT(1) NOT NULL DEFAULT 1
created_at      DATETIME NOT NULL
```

### Ontwerpkeuzes

- **Bedragen als `INT` in centen** — vermijdt floating-point afrondingsfouten. Bij weergave delen door 100 en formatteren als `€ 1.234,56`.
- **Eén `transactions`-tabel** voor inkomst én uitgave — DRY: dezelfde queries en views, gefilterd op `type`. Geen dubbele logica.
- **`recurring_id` op transactie** — zo kun je later een geboekte transactie traceren naar zijn vaste-lasten-regel (handig bij wijzigen/verwijderen).
- **Categorieën gescheiden via `type`** — voldoet aan de wens "twee aparte lijsten" zonder twee tabellen.
- **Verwijderen van categorie** alleen mogelijk als er **geen transacties én geen actieve recurring_expenses** aan hangen. Wordt afgedwongen in repository (controle vooraf) plus FK `ON DELETE RESTRICT`.

### Migrations

Genummerde SQL-bestanden in `migrations/` (bv. `001_init.sql`, `002_add_recurring.sql`). Een simpel `migrate.php`-script (CLI of via afgeschermde URL) voert ongedraaide migraties uit en houdt bij in tabel `migrations(name, ran_at)`.

---

## 6. Schermen & routes

Alle routes achter login, behalve `/login`.

| Pad | Methode | Scherm / actie |
|---|---|---|
| `/login` | GET, POST | Login-formulier |
| `/logout` | POST | Uitloggen |
| `/` | GET | **Home** — saldo + snelinvoer-formulier |
| `/transactions` | POST | Snelinvoer of normale invoer opslaan |
| `/transactions/{id}/edit` | GET, POST | Bewerken |
| `/transactions/{id}/delete` | POST | Verwijderen |
| `/this-month` | GET | **Inkomsten/uitgaven deze maand** (vanaf laatste salarisdatum) |
| `/archive` | GET | **Archief** — overzicht jaren (uitklapbaar naar maanden) |
| `/archive/{year}/{month}` | GET | **Maanddetail** |
| `/recurring` | GET | **Beheer — vaste lasten** (lijst + toevoegen/bewerken/verwijderen) |
| `/categories` | GET, POST | **Beheer — categorieën** (twee secties: inkomst / uitgave) |
| `/categories/{id}` | POST | Hernoemen / verwijderen |
| `/export.csv` | GET | CSV-export (alle transacties of per jaar/maand) |

### Routing

`public/index.php` is een front controller. Een simpele router-class (regex match op `$_SERVER['REQUEST_URI']`, rekening houdend met de subfolder via `BASE_PATH` uit `config.php`) dispatcht naar de juiste controller-methode.

`.htaccess` (subfolder-scenario, in `public_html/budget-app/`):
```apache
RewriteEngine On
RewriteBase /budget-app/
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule ^ index.php [QSA,L]
```
Bij subdomein wordt dit `RewriteBase /`.

---

## 7. Home-saldo — berekeningsregel

```
saldo = laatste_salarisbedrag
      + alle inkomsten met datum > laatste_salarisdatum
      − alle uitgaven met datum > laatste_salarisdatum
      − som van vaste lasten van deze salarisperiode
        die nog NIET als transactie zijn geboekt
```

**Toelichting:**
- **Laatste salaris** = meest recente `transactions`-rij met `type='income'` en `is_salary=1`.
- **Vaste lasten worden direct verrekend**, ook al is de afschrijfdatum nog niet geweest — je moet ze hoe dan ook betalen, dus het saldo toont meteen de "echte" beschikbare ruimte.
- **Geen dubbele aftrek**: zodra een vaste last via "Boek deze termijn" als transactie is opgenomen, telt hij mee als gewone uitgave en niet meer als pending vaste last. De query gebruikt `recurring_id` om dat te detecteren.
- **Salarisperiode** = van `laatste_salarisdatum` tot `laatste_salarisdatum + 1 maand`. Vaste lasten met `next_due_date` in dit venster worden meegerekend.
- **Afronding**: het saldo wordt **altijd naar beneden** afgerond op 2 decimalen. Omdat alle bedragen als integer in centen worden opgeslagen en alle berekeningen ook in centen plaatsvinden, zijn 2 decimalen exact — er ontstaan geen fractionele centen. Bij weergave: `number_format($saldo_cents / 100, 2, ',', '.')`. Mocht er ooit met floats gerekend worden, dan moet de waarde expliciet via `floor($x * 100) / 100` (i.p.v. `round`) zodat de "naar beneden"-regel gegarandeerd blijft, ook bij negatieve saldi.

### Voorbeeld
Salaris € 2.500,00 op 25 april. Vandaag is 28 april. Sindsdien:
- 1 inkomst € 50,00 (cadeau)
- 2 uitgaven samen € 120,00
- Vaste lasten in deze periode: huur € 900,00 (1 mei, nog niet geboekt) en Netflix € 12,99 (8 mei, nog niet geboekt)

**Saldo** = 2500,00 + 50,00 − 120,00 − 900,00 − 12,99 = **€ 1.517,01**

---

## 8. Snelinvoer-formulier (Home)

Velden conform spec:
- **Titel** — tekstveld, verplicht.
- **Omschrijving** — textarea, optioneel.
- **Bedrag** — tekstveld met `inputmode="decimal"`. Op submit:
  - alleen cijfers, één optionele komma of punt
  - geen komma → server voegt `,00` toe
  - max 2 decimalen — meer wordt geweigerd met validatiefout (zowel client-side via `pattern` attribuut als server-side hard).
- **Categorie** — `<select>` met bestaande categorieën + extra optie `"+ nieuwe categorie"`. JS toggelt naar tekstveld. Server controleert uniciteit binnen `(user_id, type)` en maakt aan indien nodig.
- **Type** (inkomst/uitgave) — radio of toggle. Bepaalt welke categorielijst wordt getoond.
- **"Dit is salaris"** — checkbox, alleen zichtbaar als type = inkomst. Zet `is_salary=1` op de transactie en herstart daarmee de salarisperiode (zie sectie 7).

Alle formulieren gebruiken een **CSRF-token** uit de sessie.

---

## 9. Vaste lasten — gedrag

- Bij invoer van een uitgave kun je het vinkje "terugkerend" zetten + frequentie kiezen → er wordt een `recurring_expenses`-regel aangemaakt en de transactie krijgt `recurring_id`.
- **Boeken van toekomstige termijnen**: voor nu **handmatig** — de vaste-lasten-pagina toont voor elke regel een knop "Boek deze termijn" zodra `next_due_date <= vandaag`. Daarna schuift `next_due_date` één periode op.
- Reden: automatische cron op shared hosting kan later toegevoegd worden als je dat wil; nu eerst werkende app.

> **Open vraag (kleine):** wil je later automatisch boeken via een DirectAdmin cronjob (1× per dag), of blijft handmatig prima?

---

## 10. Authenticatie & beveiliging

- **Wachtwoord** opgeslagen met `password_hash($pw, PASSWORD_DEFAULT)` (bcrypt). Verificatie met `password_verify()`.
- **Sessies** via PHP-sessies; `session_set_cookie_params(['secure'=>true,'httponly'=>true,'samesite'=>'Lax'])`.
- **Brute-force**: simpele rate-limit op `/login` (max 5 pogingen per 15 min per IP, in een tabel `login_attempts`).
- **CSRF**: token in sessie, in elk POST-formulier hidden field, server-side gecontroleerd.
- **SQL**: uitsluitend prepared statements via PDO. Nooit string-concatenatie van user input.
- **XSS**: alle output door `htmlspecialchars($x, ENT_QUOTES, 'UTF-8')` heen, via een `e()`-helper.
- **Headers** (.htaccess): `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: same-origin`, `Content-Security-Policy: default-src 'self'`.
- **Eerste user**: aangemaakt via **handmatige SQL-insert in phpMyAdmin**. De bcrypt-hash wordt lokaal gegenereerd met een one-liner (`php -r 'echo password_hash("...", PASSWORD_DEFAULT);'`) en in de `INSERT INTO users` gezet. Geen registratie-endpoint op de productie-app.

---

## 11. Frontend (mobile-first SCSS + BEM)

- **Geen JS-framework** (geen React/Vue) — server-rendered PHP-views met een paar kleine vanilla-JS-snippets voor: bedrag-formattering, categorie-toggle, archief uitklappen.
- **Touch-vriendelijk**: invoervelden minimaal 44px hoog, knoppen voldoende groot, formulier op Home past op één scherm.

### SCSS-structuur (7-1-light)

```
scss/
├── app.scss            ← entry point: @use de andere bestanden
├── abstracts/
│   ├── _variables.scss ← kleuren, breakpoints, spacing-schaal
│   ├── _mixins.scss    ← media-query mixin (mobile-first), focus-styles
│   └── _functions.scss
├── base/
│   ├── _reset.scss
│   └── _typography.scss
├── layout/
│   ├── _header.scss
│   └── _nav.scss
└── components/
    ├── _button.scss        → .button, .button--primary, .button--danger
    ├── _form.scss          → .form, .form__field, .form__label, .form__input
    ├── _saldo.scss         → .saldo, .saldo__amount, .saldo__period
    ├── _transaction-list.scss
    ├── _transaction-item.scss
    └── _category-list.scss
```

### BEM-conventie

- **Block**: `.transaction-item`
- **Element**: `.transaction-item__date`, `.transaction-item__amount`
- **Modifier**: `.transaction-item--income`, `.transaction-item--expense`
- Geen tag- of ID-selectors voor styling, alleen klassen. Maximaal 2 levels nesting in SCSS — voorkom selector-explosie.

### Compilatie

SCSS wordt **lokaal** gecompileerd (geen Node/Composer op shared hosting nodig). Twee opties:

1. **Sass via npm** lokaal: `npx sass --watch scss/app.scss:public/assets/css/app.css --style=compressed`. De gecompileerde `app.css` (en optioneel `.css.map`) wordt mee-geüpload via SFTP.
2. **Dart Sass standalone binary** als je geen Node wilt installeren.

`scss/`-map staat wel in het project (en in Git als je dat later toevoegt) maar wordt **niet** geserveerd — alleen `public/assets/css/app.css` is publiek.

### Mobile-first

Standaard styling targets de smalste viewport. Breakpoints worden alleen als `min-width` media queries via een mixin toegevoegd:
```scss
@mixin from($bp) { @media (min-width: $bp) { @content; } }
// gebruik:
.saldo { font-size: 2rem; @include from(768px) { font-size: 3rem; } }
```

---

## 12. CSV-export

- Eén knop op het beheerscherm: "Exporteer alle transacties (CSV)".
- Filtertje voor jaar/maand-bereik.
- Streaming output via `fputcsv()` met headers `Content-Type: text/csv; charset=utf-8` en `Content-Disposition: attachment`.
- Kolommen: `datum, type, titel, omschrijving, bedrag, categorie, is_salaris, vaste_last_id`.

---

## 13. Lokale ontwikkelomgeving (macOS)

Voor lokale development gebruiken we **Laravel Herd + DBngin**. Beide zijn gratis, lichtgewicht en passen exact bij het plain PHP + MySQL profiel van dit project.

### Stack

| Tool | Doel |
|---|---|
| **Laravel Herd** | PHP-runtime (incl. PHP 8.5, matcht productie) + lokale webserver met `.test`-domeinen |
| **DBngin** | MySQL service (echte MySQL, geen MariaDB — matcht productie) |
| **TablePlus** (optioneel) | GUI voor MySQL, fijner dan phpMyAdmin lokaal |
| **Dart Sass** | SCSS → CSS compilatie (zie sectie 11) |
| **VS Code** | Editor — aanbevolen extensions: PHP Intelephense, SCSS IntelliSense, MySQL |

### Installatie & setup (eenmalig)

1. **Herd** downloaden van [herd.laravel.com](https://herd.laravel.com) → `.dmg` installeren.
2. In Herd: project-folder `~/Projects/budget-app-2026` toevoegen → Herd serveert hem automatisch als `http://budget-app-2026.test`. **Belangrijk**: in de site-instellingen de **"Public directory"** op `public` zetten zodat alleen de inhoud van `public/` via HTTP bereikbaar is. Hiermee matcht de lokale isolatie de productie-situatie en zijn `src/`, `config.php` en `storage/` ook lokaal niet via een URL benaderbaar.
3. In Herd-instellingen: PHP-versie voor dit project zetten op **8.5** (zelfde als hosting).
4. **DBngin** downloaden van [dbngin.com](https://dbngin.com) → nieuwe **MySQL 8.x** service aanmaken op default poort 3306, geen wachtwoord (alleen lokaal).
5. Database `budget_app` aanmaken (via DBngin GUI of TablePlus).
6. `config.php` lokaal met:
   ```php
   define('DB_HOST', '127.0.0.1');
   define('DB_PORT', 3306);
   define('DB_NAME', 'budget_app');
   define('DB_USER', 'root');
   define('DB_PASS', '');
   define('BASE_PATH', ''); // leeg lokaal (Herd serveert vanaf public/), '/budget-app' op productie
   ```
7. Migraties draaien om schema op te zetten.
8. Eerste user inserten via TablePlus / DBngin met lokaal gegenereerde bcrypt-hash.
9. **SCSS watcher** starten in een terminal:
   ```bash
   npx sass --watch scss/app.scss:public/assets/css/app.css --style=expanded
   ```
   (Voor productie-build: `--style=compressed` zonder `--watch`.)

### Verschillen lokaal vs. productie

| Aspect | Lokaal | Productie |
|---|---|---|
| URL | `http://budget-app-2026.test` | `https://jouwdomein.tld/budget-app/` |
| `BASE_PATH` config | `''` | `/budget-app` |
| HTTPS | Optioneel (Herd kan dit) | Verplicht |
| Database wachtwoord | leeg | sterk wachtwoord |
| Error display | Aan (development mode) | Uit, errors naar `storage/logs/` |

Eén schakelaar in `config.php` (`define('APP_ENV', 'local')` vs `'production'`) bepaalt error-display, log-niveau en eventueel debug-banner.

---

## 14. Deploy-flow

Geen Composer, geen build-step op de server → deploy is simpel:

1. Lokaal ontwikkelen via Herd + DBngin (zie sectie 13).
2. **SCSS compileren** met `npx sass scss/app.scss:public/assets/css/app.css --style=compressed --no-source-map` voor productie-build.
3. Code naar hosting via SFTP / DirectAdmin file manager (eventueel later via rsync/Git als SSH beschikbaar is).
4. Eenmalig `config.php` op de server zetten met productie-credentials + `APP_ENV='production'` + `BASE_PATH='/budget-app'`.
5. Migraties draaien via afgeschermde URL `/migrate.php?token=...` of handmatig in DirectAdmin → phpMyAdmin.

Optioneel later: een Git-repo + deploy via SSH/rsync.

---

## 15. Roadmap (voorgestelde fases)

| Fase | Inhoud | Doel |
|---|---|---|
| **0** | **Herd + DBngin installeren**, project-map opzetten, DB aanmaken, eerste user, hosting voorbereiden | Lokaal + productie skeleton draait |
| **1** | Auth (login/logout) + layout + navigatie | Beveiligde shell |
| **2** | Categorieën-beheer (CRUD met restrict-on-use) | Voorwaarde voor invoer |
| **3** | Transacties (invoer, lijst "deze maand", bewerken, verwijderen) | Kernfunctionaliteit |
| **4** | Home-scherm met saldoberekening + snelinvoer | Dagelijks gebruik mogelijk |
| **5** | Vaste lasten (recurring CRUD + handmatig boeken) | Volledige spec |
| **6** | Archief (jaren/maanden, detailweergave) | Historisch overzicht |
| **7** | CSV-export + security hardening (CSP, rate-limit) | Productie-klaar |
| **Later** | Cronjob voor automatisch boeken, grafieken, multi-user | Optioneel |

---

## 16. Bevestigde antwoorden op open punten

1. **Vaste lasten op Home**: worden direct van het saldo afgetrokken zodra ze in de huidige salarisperiode vallen, ongeacht of de afschrijfdatum al geweest is — geen dubbele aftrek nadat ze geboekt zijn.
2. **Eerste user**: handmatige SQL-insert in phpMyAdmin met lokaal gegenereerde bcrypt-hash. Geen registratie-endpoint op productie.
3. **Automatisch boeken vaste lasten**: voor nu handmatig via knop "Boek deze termijn"; cronjob is een latere uitbreiding.
4. **Styling**: helemaal eigen, **SCSS (Sass) volgens BEM-methodiek**, mobile-first.
5. **Subfolder**: `/budget-app/`.

---

## 17. Wat dit plan bewust **niet** doet

- Geen multi-user, rollen, of delen van data.
- Geen budgetten / limieten per categorie (kan in een latere fase).
- Geen grafieken / statistieken (kan in een latere fase).
- Geen native mobiele app — de webapp is mobile-first en kan als PWA worden aangevuld indien gewenst.
- Geen koppeling met bank-API's (PSD2) — alle invoer is handmatig.
