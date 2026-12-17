import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../domain/models.dart';

/// Owns schema migrations and keeps user data on the local machine only.
class AppDatabase {
  AppDatabase._(this._database);

  final Database _database;
  static const _schemaVersion = 20;

  /// Backups de versões anteriores continuam restauráveis enquanto só
  /// diferirem por tabelas novas, listadas em [_tableIntroducedIn].
  static const _oldestRestorableSchema = 16;
  static const _tableIntroducedIn = <String, int>{'card_invoice_payments': 17};

  static const _backupTables = <String>[
    'accounts',
    'transactions',
    'tasks',
    'credit_cards',
    'card_purchases',
    'card_installment_payments',
    'card_invoice_payments',
    'investments',
    'budgets',
    'subscriptions',
    'salary_allocation',
    'financial_goals',
    'finance_categories',
    'finance_subcategories',
    'shopping_items',
    'salary_schedules',
    'app_settings',
    'goal_categories',
  ];

  static Future<AppDatabase> open() async {
    final appDirectory = await _applicationDataDirectory();
    final folder = Directory(path.join(appDirectory.path, 'Organiza'));
    if (!folder.existsSync()) folder.createSync(recursive: true);
    await _copyLegacyDatabaseIfNeeded(folder);
    final database = sqlite3.open(path.join(folder.path, 'organiza.db'));
    _configure(database, persistent: true);
    final instance = AppDatabase._(database);
    instance._migrate();
    return instance;
  }

  static AppDatabase openInMemory() {
    final database = sqlite3.openInMemory();
    _configure(database, persistent: false);
    final instance = AppDatabase._(database);
    instance._migrate();
    return instance;
  }

  static AppDatabase openInMemoryFromVersion1ForTest() {
    final database = sqlite3.openInMemory();
    _configure(database, persistent: false);
    database.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        opening_balance_cents INTEGER NOT NULL,
        created_at TEXT NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY NOT NULL,
        account_id TEXT NOT NULL REFERENCES accounts(id),
        destination_account_id TEXT REFERENCES accounts(id),
        type TEXT NOT NULL CHECK(type IN ('income', 'expense', 'transfer')),
        amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
        description TEXT NOT NULL,
        occurred_on TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
      CREATE INDEX idx_transactions_occurred_on ON transactions(occurred_on);
      CREATE INDEX idx_transactions_account_id ON transactions(account_id);
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY NOT NULL,
        title TEXT NOT NULL,
        due_on TEXT,
        is_done INTEGER NOT NULL DEFAULT 0 CHECK(is_done IN (0, 1)),
        created_at TEXT NOT NULL
      );
      PRAGMA user_version = 1;
    ''');
    final instance = AppDatabase._(database);
    instance._migrate();
    return instance;
  }

  static AppDatabase openInMemoryFromVersion15ForTest() {
    final database = sqlite3.openInMemory();
    _configure(database, persistent: false);
    database.execute('''
      CREATE TABLE credit_cards (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL,
        brand TEXT NOT NULL,
        last_four TEXT NOT NULL CHECK(length(last_four) = 4),
        limit_cents INTEGER NOT NULL CHECK(limit_cents > 0),
        closing_day INTEGER NOT NULL CHECK(closing_day BETWEEN 1 AND 28),
        due_day INTEGER NOT NULL CHECK(due_day BETWEEN 1 AND 28),
        color_value INTEGER NOT NULL,
        created_at TEXT NOT NULL
      );
      CREATE TABLE card_purchases (
        id TEXT PRIMARY KEY NOT NULL,
        card_id TEXT NOT NULL REFERENCES credit_cards(id) ON DELETE RESTRICT,
        description TEXT NOT NULL,
        amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
        purchased_on TEXT NOT NULL,
        installments INTEGER NOT NULL DEFAULT 1 CHECK(installments BETWEEN 1 AND 48),
        created_at TEXT NOT NULL
      );
      INSERT INTO credit_cards VALUES
        ('card-v15', 'Principal', 'visa', '4242', 500000, 10, 17, 4285658943, '2026-09-10T00:00:00.000');
      INSERT INTO card_purchases VALUES
        ('purchase-v15', 'card-v15', 'Notebook', 120000, '2026-09-10T00:00:00.000', 3, '2026-09-10T00:00:00.000');
      PRAGMA user_version = 15;
    ''');
    final instance = AppDatabase._(database);
    instance._migrate();
    return instance;
  }

  int get schemaVersion =>
      _database.select('PRAGMA user_version').first['user_version'] as int;

  /// Exports every user table as a versioned, JSON-compatible snapshot.
  ///
  /// The snapshot is intentionally separate from the SQLite file so it can be
  /// encrypted and validated before a restore. It is only accepted for the
  /// current schema version; older database files must first pass the normal
  /// SQLite migration path.
  Map<String, Object?> exportSnapshot() {
    _database.execute('BEGIN IMMEDIATE');
    try {
      final snapshot = <String, Object?>{
        'schemaVersion': schemaVersion,
        'tables': <String, Object?>{
          for (final table in _backupTables) table: _rows(table),
        },
      };
      _database.execute('COMMIT');
      return snapshot;
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Replaces all user tables atomically after validating the snapshot.
  void restoreSnapshot(Map<String, dynamic> snapshot) {
    final version = snapshot['schemaVersion'];
    final compatible = version == schemaVersion ||
        (version is int &&
            version >= _oldestRestorableSchema &&
            version < schemaVersion);
    if (!compatible) {
      throw FormatException(
          'Backup usa o schema $version; esta instalação usa $schemaVersion.');
    }
    final rawTables = snapshot['tables'];
    if (rawTables is! Map) {
      throw const FormatException('Backup sem a seção de tabelas.');
    }
    final tables = <String, List<Map<String, dynamic>>>{};
    for (final table in _backupTables) {
      final rawRows = rawTables[table] ??
          ((_tableIntroducedIn[table] ?? 0) > (version as int)
              ? const <Object?>[]
              : null);
      if (rawRows is! List) {
        throw FormatException('Backup sem a tabela $table.');
      }
      tables[table] = rawRows.map<Map<String, dynamic>>((row) {
        if (row is! Map) {
          throw FormatException('Linha inválida na tabela $table.');
        }
        return Map<String, dynamic>.from(row);
      }).toList();
    }

    _database.execute('BEGIN IMMEDIATE');
    try {
      for (final table in _backupTables.reversed) {
        _database.execute('DELETE FROM "$table"');
      }
      for (final table in _backupTables) {
        final columns = _tableColumns(table);
        for (final row in tables[table]!) {
          if (row.keys.any((key) => !columns.contains(key))) {
            throw FormatException('Coluna desconhecida na tabela $table.');
          }
          if (row.isEmpty) continue;
          final names = row.keys.toList();
          final placeholders = List.filled(names.length, '?').join(', ');
          _database.execute(
            'INSERT INTO "$table" (${names.join(', ')}) VALUES ($placeholders)',
            names.map((name) => row[name]).toList(),
          );
        }
      }
      final foreignKeys = _database.select('PRAGMA foreign_key_check');
      if (foreignKeys.isNotEmpty) {
        throw const FormatException('Backup viola integridade referencial.');
      }
      final integrity = _database.select('PRAGMA integrity_check').first.values;
      if (integrity.isEmpty || integrity.first != 'ok') {
        throw const FormatException(
            'Backup falhou na verificação de integridade.');
      }
      _database.execute('COMMIT');
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Tabelas apagadas por [resetFinancialData], das dependentes para as
  /// principais, para respeitar as chaves estrangeiras.
  static const _financialTables = <String>[
    'card_invoice_payments',
    'card_installment_payments',
    'card_purchases',
    'credit_cards',
    'salary_schedules',
    'transactions',
    'investments',
    'budgets',
    'subscriptions',
    'financial_goals',
    'shopping_items',
    'tasks',
    'accounts',
    'finance_subcategories',
    'finance_categories',
    'goal_categories',
  ];

  /// Preferências que guardam dados financeiros (renda e divisões da renda).
  static const _financialPreferenceKeys = <String>[
    'profile_income_cents',
    'salary_allocation_buckets',
  ];

  static const _defaultGoalCategories = <String>[
    'Reserva',
    'Casa',
    'Viagem',
    'Estudos',
    'Veículo',
    'Outros',
  ];

  /// Apaga os dados financeiros e devolve categorias e divisões ao padrão de
  /// uma instalação nova. Perfil (nome e foto), pet e preferências visuais
  /// ficam intactos. Tudo acontece numa única transação.
  void resetFinancialData() {
    transaction(() {
      for (final table in _financialTables) {
        _database.execute('DELETE FROM "$table"');
      }
      for (final key in _financialPreferenceKeys) {
        _database.execute('DELETE FROM app_settings WHERE key = ?', [key]);
      }
      _database.execute('''INSERT OR REPLACE INTO salary_allocation(
          id, essentials_percent, goals_percent, free_percent
        ) VALUES (1, 50, 30, 20)''');
      _seedDefaultGoalCategories();
      _seedDefaultCategories();
    });
  }

  void _seedDefaultGoalCategories() {
    for (final name in _defaultGoalCategories) {
      _database.execute(
          'INSERT OR IGNORE INTO goal_categories(name) VALUES (?)', [name]);
    }
  }

  List<Map<String, Object?>> _rows(String table) => _database
      .select('SELECT * FROM "$table"')
      .map((row) => <String, Object?>{
            for (final key in row.keys) key: row[key],
          })
      .toList();

  Set<String> _tableColumns(String table) => _database
      .select('PRAGMA table_info("$table")')
      .map((row) => row['name'] as String)
      .toSet();

  void _migrate() {
    final current =
        _database.select('PRAGMA user_version').first['user_version'] as int;
    if (current > _schemaVersion) {
      throw StateError(
          'O banco foi criado por uma versão mais recente do Organiza.');
    }
    if (current < 1) {
      _database.execute('''
        CREATE TABLE accounts (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          opening_balance_cents INTEGER NOT NULL,
          created_at TEXT NOT NULL
        );
        CREATE TABLE transactions (
          id TEXT PRIMARY KEY NOT NULL,
          account_id TEXT NOT NULL REFERENCES accounts(id),
          destination_account_id TEXT REFERENCES accounts(id),
          type TEXT NOT NULL CHECK(type IN ('income', 'expense', 'transfer')),
          amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
          description TEXT NOT NULL,
          occurred_on TEXT NOT NULL,
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_transactions_occurred_on ON transactions(occurred_on);
        CREATE INDEX idx_transactions_account_id ON transactions(account_id);
        CREATE TABLE tasks (
          id TEXT PRIMARY KEY NOT NULL,
          title TEXT NOT NULL,
          due_on TEXT,
          is_done INTEGER NOT NULL DEFAULT 0 CHECK(is_done IN (0, 1)),
          created_at TEXT NOT NULL
        );
      ''');
      _database.execute('PRAGMA user_version = 1');
    }
    if (current < 2) {
      _database.execute('''
        CREATE TABLE credit_cards (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          brand TEXT NOT NULL,
          last_four TEXT NOT NULL CHECK(length(last_four) = 4),
          limit_cents INTEGER NOT NULL CHECK(limit_cents > 0),
          closing_day INTEGER NOT NULL CHECK(closing_day BETWEEN 1 AND 28),
          due_day INTEGER NOT NULL CHECK(due_day BETWEEN 1 AND 28),
          color_value INTEGER NOT NULL,
          created_at TEXT NOT NULL
        );
        CREATE TABLE card_purchases (
          id TEXT PRIMARY KEY NOT NULL,
          card_id TEXT NOT NULL REFERENCES credit_cards(id) ON DELETE RESTRICT,
          description TEXT NOT NULL,
          amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
          purchased_on TEXT NOT NULL,
          installments INTEGER NOT NULL DEFAULT 1 CHECK(installments BETWEEN 1 AND 48),
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_card_purchases_card_date
          ON card_purchases(card_id, purchased_on DESC);
      ''');
      _database.execute('PRAGMA user_version = 2');
    }
    if (current < 3) {
      _database.execute('''
        ALTER TABLE accounts
          ADD COLUMN institution TEXT NOT NULL DEFAULT 'generic';
        CREATE TABLE investments (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          invested_amount_cents INTEGER NOT NULL CHECK(invested_amount_cents > 0),
          current_value_cents INTEGER NOT NULL CHECK(current_value_cents >= 0),
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_investments_created_at
          ON investments(created_at DESC);
      ''');
      _database.execute('PRAGMA user_version = 3');
    }
    if (current < 4) {
      _database.execute('''
        ALTER TABLE transactions
          ADD COLUMN category TEXT NOT NULL DEFAULT 'Outros';
        CREATE TABLE budgets (
          id TEXT PRIMARY KEY NOT NULL,
          category TEXT NOT NULL,
          limit_cents INTEGER NOT NULL CHECK(limit_cents > 0),
          year INTEGER NOT NULL CHECK(year BETWEEN 2000 AND 2100),
          month INTEGER NOT NULL CHECK(month BETWEEN 1 AND 12),
          created_at TEXT NOT NULL
        );
        CREATE UNIQUE INDEX idx_budgets_category_period
          ON budgets(category, year, month);
      ''');
      _database.execute('PRAGMA user_version = 4');
    }
    if (current < 5) {
      _database.execute('''
        ALTER TABLE transactions
          ADD COLUMN subcategory TEXT NOT NULL DEFAULT 'Geral';
        CREATE TABLE subscriptions (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
          billing_day INTEGER NOT NULL CHECK(billing_day BETWEEN 1 AND 31),
          category TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_subscriptions_active ON subscriptions(is_active, billing_day);
      ''');
      _database.execute('PRAGMA user_version = 5');
    }
    if (current < 6) {
      _database.execute('''
        CREATE TABLE salary_allocation (
          id INTEGER PRIMARY KEY NOT NULL CHECK(id = 1),
          essentials_percent INTEGER NOT NULL,
          goals_percent INTEGER NOT NULL,
          free_percent INTEGER NOT NULL,
          CHECK(essentials_percent + goals_percent + free_percent = 100)
        );
        INSERT INTO salary_allocation(id, essentials_percent, goals_percent, free_percent)
        VALUES (1, 50, 30, 20);
      ''');
      _database.execute('PRAGMA user_version = 6');
    }
    if (current < 7) {
      _database.execute('''
        CREATE TABLE financial_goals (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          target_cents INTEGER NOT NULL CHECK(target_cents > 0),
          saved_cents INTEGER NOT NULL DEFAULT 0 CHECK(saved_cents >= 0),
          deadline TEXT,
          icon_key TEXT NOT NULL DEFAULT 'savings',
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_financial_goals_deadline
          ON financial_goals(deadline ASC, created_at DESC);
      ''');
      _database.execute('PRAGMA user_version = 7');
    }
    if (current < 8) {
      _database.execute('''
        ALTER TABLE transactions
          ADD COLUMN schedule_type TEXT NOT NULL DEFAULT 'single';
        ALTER TABLE transactions ADD COLUMN series_id TEXT;
        ALTER TABLE transactions
          ADD COLUMN installment_number INTEGER NOT NULL DEFAULT 1;
        ALTER TABLE transactions
          ADD COLUMN installment_count INTEGER NOT NULL DEFAULT 1;
        ALTER TABLE transactions
          ADD COLUMN is_settled INTEGER NOT NULL DEFAULT 1 CHECK(is_settled IN (0, 1));
        ALTER TABLE investments ADD COLUMN fixed_income_type TEXT;
        ALTER TABLE investments ADD COLUMN institution_name TEXT;
        ALTER TABLE investments ADD COLUMN maturity_date TEXT;
        CREATE TABLE finance_categories (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
          is_system INTEGER NOT NULL DEFAULT 0 CHECK(is_system IN (0, 1)),
          created_at TEXT NOT NULL
        );
        CREATE UNIQUE INDEX idx_finance_categories_name_type
          ON finance_categories(name COLLATE NOCASE, type);
        CREATE TABLE finance_subcategories (
          id TEXT PRIMARY KEY NOT NULL,
          category_id TEXT NOT NULL REFERENCES finance_categories(id) ON DELETE CASCADE,
          name TEXT NOT NULL,
          is_system INTEGER NOT NULL DEFAULT 0 CHECK(is_system IN (0, 1)),
          created_at TEXT NOT NULL
        );
        CREATE UNIQUE INDEX idx_finance_subcategories_name_category
          ON finance_subcategories(category_id, name COLLATE NOCASE);
      ''');
      _seedDefaultCategories();
      _database.execute('PRAGMA user_version = 8');
    }
    if (current < 9) {
      _database.execute('''
        CREATE TABLE shopping_items (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          quantity INTEGER NOT NULL CHECK(quantity BETWEEN 1 AND 9999),
          estimated_unit_price_cents INTEGER CHECK(estimated_unit_price_cents >= 0),
          priority TEXT NOT NULL DEFAULT 'normal' CHECK(priority IN ('low', 'normal', 'high')),
          is_purchased INTEGER NOT NULL DEFAULT 0 CHECK(is_purchased IN (0, 1)),
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_shopping_items_state_priority
          ON shopping_items(is_purchased, priority, created_at DESC);
      ''');
      _database.execute('PRAGMA user_version = 9');
    }
    if (current < 10) {
      _database.execute('''
        ALTER TABLE investments ADD COLUMN quoted_rate_bps INTEGER
          CHECK(quoted_rate_bps BETWEEN -10000 AND 100000);
        ALTER TABLE investments ADD COLUMN quoted_rate_period TEXT
          CHECK(quoted_rate_period IN ('monthly', 'annual'));
      ''');
      _database.execute('PRAGMA user_version = 10');
    }
    if (current < 11) {
      _database.execute('''
        ALTER TABLE investments ADD COLUMN yield_payment_day INTEGER
          CHECK(yield_payment_day BETWEEN 1 AND 31);
        CREATE TABLE salary_schedules (
          id TEXT PRIMARY KEY NOT NULL,
          account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
          amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
          description TEXT NOT NULL,
          subcategory TEXT NOT NULL,
          first_due_on TEXT NOT NULL,
          payment_day INTEGER NOT NULL CHECK(payment_day BETWEEN 1 AND 31),
          created_at TEXT NOT NULL
        );
        CREATE INDEX idx_salary_series_month ON transactions(series_id, occurred_on);
        CREATE TABLE app_settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL);
        ALTER TABLE financial_goals ADD COLUMN category TEXT NOT NULL DEFAULT 'Reserva';
        CREATE TABLE goal_categories (name TEXT PRIMARY KEY NOT NULL);
      ''');
      _seedDefaultGoalCategories();
      _seedDefaultCategories();
      _database.execute('PRAGMA user_version = 11');
    }
    if (current < 12) {
      _database
          .execute('ALTER TABLE shopping_items ADD COLUMN image_path TEXT');
      _database.execute('PRAGMA user_version = 12');
    }
    if (current < 13) {
      _database.execute('''
        ALTER TABLE accounts ADD COLUMN custom_institution_name TEXT;
        ALTER TABLE accounts ADD COLUMN custom_icon_key TEXT;
      ''');
      _database.execute('PRAGMA user_version = 13');
    }
    if (current < 14) {
      _database.execute(
          "ALTER TABLE shopping_items ADD COLUMN description TEXT NOT NULL DEFAULT ''");
      _database.execute('PRAGMA user_version = 14');
    }
    if (current < 15) {
      _database.execute('''
        DELETE FROM transactions
        WHERE series_id IS NOT NULL
          AND rowid NOT IN (
            SELECT MIN(rowid)
            FROM transactions
            WHERE series_id IS NOT NULL
            GROUP BY series_id, occurred_on
          );
        CREATE UNIQUE INDEX IF NOT EXISTS idx_salary_series_date_unique
          ON transactions(series_id, occurred_on)
          WHERE series_id IS NOT NULL;
      ''');
      _database.execute('PRAGMA user_version = 15');
    }
    if (current < 16) {
      _database.execute('''
        CREATE TABLE card_installment_payments (
          purchase_id TEXT NOT NULL
            REFERENCES card_purchases(id) ON DELETE CASCADE,
          installment_number INTEGER NOT NULL CHECK(installment_number BETWEEN 1 AND 48),
          paid_on TEXT NOT NULL,
          PRIMARY KEY (purchase_id, installment_number)
        );
      ''');
      _database.execute('PRAGMA user_version = 16');
    }
    if (current < 17) {
      _database.execute('''
        CREATE TABLE IF NOT EXISTS card_invoice_payments (
          id TEXT PRIMARY KEY NOT NULL,
          card_id TEXT NOT NULL REFERENCES credit_cards(id) ON DELETE CASCADE,
          cycle_closing_on TEXT NOT NULL,
          amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
          account_id TEXT NOT NULL REFERENCES accounts(id),
          transaction_id TEXT NOT NULL,
          paid_on TEXT NOT NULL,
          created_at TEXT NOT NULL,
          installments_json TEXT NOT NULL DEFAULT '{}',
          UNIQUE(card_id, cycle_closing_on)
        );
      ''');
      _database.execute('PRAGMA user_version = 17');
    }
    if (current < 18) {
      // Ícones de categorias e assinaturas (galeria, plataforma ou imagem
      // própria). Idempotente: só cria a coluna que ainda não existe.
      for (final table in ['finance_categories', 'subscriptions']) {
        final columns = _tableColumns(table);
        if (columns.isEmpty) continue; // tabela ainda não existe
        for (final column in ['icon_key', 'custom_icon_path']) {
          if (!columns.contains(column)) {
            _database.execute('ALTER TABLE $table ADD COLUMN $column TEXT');
          }
        }
      }
      _database.execute('PRAGMA user_version = 18');
    }
    if (current < 19) {
      // Tipo da conta: 'checking' (dia a dia) ou 'investment'. Idempotente.
      final columns = _tableColumns('accounts');
      if (columns.isNotEmpty && !columns.contains('account_kind')) {
        _database.execute('''ALTER TABLE accounts ADD COLUMN account_kind TEXT
            NOT NULL DEFAULT 'checking'
            CHECK(account_kind IN ('checking', 'investment'))''');
      }
      _database.execute('PRAGMA user_version = 19');
    }
    if (current < 20) {
      // Categoria de despesa "Assinaturas". As subcategorias vêm das
      // assinaturas cadastradas (veja OrganizaStore). Idempotente.
      if (_tableColumns('finance_categories').isNotEmpty) {
        _seedDefaultCategories();
      }
      _database.execute('PRAGMA user_version = 20');
    }
  }

  static Future<Directory> _applicationDataDirectory() async {
    if (Platform.isWindows) {
      final local = Platform.environment['LOCALAPPDATA'];
      if (local != null && local.isNotEmpty) return Directory(local);
    }
    return getApplicationSupportDirectory();
  }

  static Future<void> _copyLegacyDatabaseIfNeeded(
      Directory targetFolder) async {
    if (!Platform.isWindows) return;
    final target = File(path.join(targetFolder.path, 'organiza.db'));
    if (target.existsSync()) return;
    final legacyRoot = await getApplicationSupportDirectory();
    final legacyFolder = Directory(path.join(legacyRoot.path, 'Organiza'));
    final legacyDatabase = File(path.join(legacyFolder.path, 'organiza.db'));
    if (!legacyDatabase.existsSync() ||
        path.normalize(targetFolder.path).toLowerCase() ==
            path.normalize(legacyFolder.path).toLowerCase()) {
      return;
    }
    await legacyDatabase.copy(target.path);
    for (final suffix in const ['-wal', '-shm']) {
      final sidecar = File('${legacyDatabase.path}$suffix');
      if (sidecar.existsSync()) await sidecar.copy('${target.path}$suffix');
    }
  }

  static void _configure(Database database, {required bool persistent}) {
    database.execute('PRAGMA foreign_keys = ON');
    database.execute('PRAGMA busy_timeout = 5000');
    database.execute('PRAGMA synchronous = NORMAL');
    if (persistent) database.execute('PRAGMA journal_mode = WAL');
  }

  void _seedDefaultCategories() {
    final defaults = <(String, String, TransactionType, List<String>)>[
      (
        'expense_food',
        'Alimentação',
        TransactionType.expense,
        [
          'Mercado',
          'Restaurantes',
          'Delivery',
          'Padaria',
          'Açougue',
          'Feira',
          'Bar e bebidas',
          'Cafeterias'
        ]
      ),
      (
        'expense_home',
        'Moradia',
        TransactionType.expense,
        ['Aluguel', 'Condomínio', 'Energia', 'Internet', 'Manutenção']
      ),
      (
        'expense_transport',
        'Transporte',
        TransactionType.expense,
        ['Combustível', 'Aplicativos', 'Transporte público', 'Manutenção']
      ),
      (
        'expense_services',
        'Contas e serviços',
        TransactionType.expense,
        ['Água', 'Energia', 'Internet', 'Telefone', 'Seguros']
      ),
      (
        'expense_health',
        'Saúde',
        TransactionType.expense,
        ['Farmácia', 'Consultas', 'Exames', 'Academia']
      ),
      (
        'expense_education',
        'Educação',
        TransactionType.expense,
        ['Cursos', 'Livros', 'Material']
      ),
      (
        'expense_leisure',
        'Lazer',
        TransactionType.expense,
        ['Streaming', 'Viagens', 'Eventos', 'Hobbies']
      ),
      (
        'expense_other',
        'Outros',
        TransactionType.expense,
        ['Geral', 'Presentes', 'Imprevistos']
      ),
      (
        'expense_pets',
        'Pets',
        TransactionType.expense,
        ['Ração', 'Veterinário', 'Higiene']
      ),
      (
        'expense_clothing',
        'Vestuário',
        TransactionType.expense,
        ['Roupas', 'Calçados', 'Acessórios']
      ),
      (
        'expense_taxes',
        'Impostos e taxas',
        TransactionType.expense,
        ['IPTU', 'IPVA', 'Tarifas bancárias']
      ),
      (
        'expense_family',
        'Família',
        TransactionType.expense,
        ['Filhos', 'Cuidados', 'Apoio familiar']
      ),
      (
        'expense_donations',
        'Doações',
        TransactionType.expense,
        ['Instituições', 'Pessoas']
      ),
      (
        'expense_work',
        'Trabalho',
        TransactionType.expense,
        ['Equipamentos', 'Software', 'Deslocamento']
      ),
      // Sem subcategorias fixas: cada assinatura cadastrada vira uma.
      ('expense_subscriptions', 'Assinaturas', TransactionType.expense, []),
      (
        'income_salary',
        'Salário',
        TransactionType.income,
        ['Salário mensal', 'Adiantamento', '13º salário', 'Bônus']
      ),
      (
        'income_freelance',
        'Freelance',
        TransactionType.income,
        ['Projeto', 'Consultoria', 'Serviço']
      ),
      (
        'income_investments',
        'Rendimentos',
        TransactionType.income,
        ['Juros', 'Dividendos', 'Aluguel', 'Resgate']
      ),
      (
        'income_other',
        'Outros',
        TransactionType.income,
        ['Geral', 'Presente', 'Prêmio', 'Cashback']
      ),
    ];
    final createdAt = DateTime(2026).toIso8601String();
    for (final (id, name, type, subcategories) in defaults) {
      _database.execute(
        '''INSERT OR IGNORE INTO finance_categories(
          id, name, type, is_system, created_at
        ) VALUES (?, ?, ?, 1, ?)''',
        [id, name, type.name, createdAt],
      );
      for (var index = 0; index < subcategories.length; index++) {
        // Se o usuário já tinha uma categoria com o mesmo nome, a padrão
        // não é criada; então as subcategorias dela também ficam de fora.
        _database.execute(
          '''INSERT OR IGNORE INTO finance_subcategories(
            id, category_id, name, is_system, created_at
          ) SELECT ?, ?, ?, 1, ?
            WHERE EXISTS (SELECT 1 FROM finance_categories WHERE id = ?)''',
          ['${id}_$index', id, subcategories[index], createdAt, id],
        );
      }
    }
  }

  List<Account> loadAccounts() => _database
      .select('SELECT * FROM accounts ORDER BY created_at ASC')
      .map((row) => Account(
            id: row['id'] as String,
            name: row['name'] as String,
            openingBalanceInCents: row['opening_balance_cents'] as int,
            createdAt: DateTime.parse(row['created_at'] as String),
            institution:
                AccountInstitution.values.byName(row['institution'] as String),
            customInstitutionName: row['custom_institution_name'] as String?,
            customIconKey: row['custom_icon_key'] as String?,
            kind: row['account_kind'] == 'investment'
                ? AccountKind.investment
                : AccountKind.checking,
          ))
      .toList();

  List<TransactionRecord> loadTransactions() => _database
      .select(
          'SELECT * FROM transactions ORDER BY occurred_on DESC, created_at DESC')
      .map((row) => TransactionRecord(
            id: row['id'] as String,
            accountId: row['account_id'] as String,
            destinationAccountId: row['destination_account_id'] as String?,
            type: TransactionType.values.byName(row['type'] as String),
            amountInCents: row['amount_cents'] as int,
            description: row['description'] as String,
            category: row['category'] as String? ?? 'Outros',
            subcategory: row['subcategory'] as String? ?? 'Geral',
            scheduleType: TransactionScheduleType.values
                .byName(row['schedule_type'] as String),
            seriesId: row['series_id'] as String?,
            installmentNumber: row['installment_number'] as int,
            installmentCount: row['installment_count'] as int,
            isSettled: (row['is_settled'] as int) == 1,
            occurredOn: DateTime.parse(row['occurred_on'] as String),
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<TaskItem> loadTasks() => _database
      .select(
          'SELECT * FROM tasks ORDER BY is_done ASC, due_on ASC, created_at DESC')
      .map((row) => TaskItem(
            id: row['id'] as String,
            title: row['title'] as String,
            dueOn: row['due_on'] == null
                ? null
                : DateTime.parse(row['due_on'] as String),
            isDone: (row['is_done'] as int) == 1,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<ShoppingItem> loadShoppingItems() => _database
      .select(
          'SELECT * FROM shopping_items ORDER BY is_purchased ASC, created_at DESC')
      .map((row) => ShoppingItem(
            id: row['id'] as String,
            name: row['name'] as String,
            quantity: row['quantity'] as int,
            estimatedUnitPriceInCents:
                row['estimated_unit_price_cents'] as int?,
            priority: ShoppingPriority.values.byName(row['priority'] as String),
            isPurchased: (row['is_purchased'] as int) == 1,
            imagePath: row['image_path'] as String?,
            description: row['description'] as String? ?? '',
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<CreditCard> loadCreditCards() => _database
      .select('SELECT * FROM credit_cards ORDER BY created_at ASC')
      .map((row) => CreditCard(
            id: row['id'] as String,
            name: row['name'] as String,
            brand: CardBrand.values.byName(row['brand'] as String),
            lastFour: row['last_four'] as String,
            limitInCents: row['limit_cents'] as int,
            closingDay: row['closing_day'] as int,
            dueDay: row['due_day'] as int,
            colorValue: row['color_value'] as int,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<CardPurchase> loadCardPurchases() {
    final paidInstallments = <String, Set<int>>{};
    for (final row in _database.select(
      'SELECT purchase_id, installment_number FROM card_installment_payments',
    )) {
      paidInstallments
          .putIfAbsent(row['purchase_id'] as String, () => <int>{})
          .add(row['installment_number'] as int);
    }
    return _database
        .select(
            'SELECT * FROM card_purchases ORDER BY purchased_on DESC, created_at DESC')
        .map((row) => CardPurchase(
              id: row['id'] as String,
              cardId: row['card_id'] as String,
              description: row['description'] as String,
              amountInCents: row['amount_cents'] as int,
              purchasedOn: DateTime.parse(row['purchased_on'] as String),
              installments: row['installments'] as int,
              createdAt: DateTime.parse(row['created_at'] as String),
              paidInstallments:
                  paidInstallments[row['id'] as String] ?? const <int>{},
            ))
        .toList();
  }

  List<CardInvoicePayment> loadCardInvoicePayments() => _database
      .select(
          'SELECT * FROM card_invoice_payments ORDER BY cycle_closing_on DESC')
      .map((row) => CardInvoicePayment(
            id: row['id'] as String,
            cardId: row['card_id'] as String,
            cycleClosingOn: DateTime.parse(row['cycle_closing_on'] as String),
            amountInCents: row['amount_cents'] as int,
            accountId: row['account_id'] as String,
            transactionId: row['transaction_id'] as String,
            paidOn: DateTime.parse(row['paid_on'] as String),
            createdAt: DateTime.parse(row['created_at'] as String),
            installments: (jsonDecode(row['installments_json'] as String)
                    as Map<String, dynamic>)
                .map((key, value) => MapEntry(key, value as int)),
          ))
      .toList();

  void insertCardInvoicePayment(CardInvoicePayment payment) =>
      _database.execute(
        '''INSERT INTO card_invoice_payments(
          id, card_id, cycle_closing_on, amount_cents, account_id,
          transaction_id, paid_on, created_at, installments_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          payment.id,
          payment.cardId,
          _dateOnly(payment.cycleClosingOn),
          payment.amountInCents,
          payment.accountId,
          payment.transactionId,
          _dateOnly(payment.paidOn),
          payment.createdAt.toIso8601String(),
          jsonEncode(payment.installments),
        ],
      );

  void deleteCardInvoicePayment(String id) =>
      _database.execute('DELETE FROM card_invoice_payments WHERE id = ?', [id]);

  /// Marca parcelas como pagas (id da compra → número da parcela).
  /// Não abre transação própria: chame dentro de [transaction].
  void addCardInstallmentPayments(
      Map<String, int> installments, DateTime paidOn) {
    for (final entry in installments.entries) {
      _database.execute(
        '''INSERT OR IGNORE INTO card_installment_payments(
          purchase_id, installment_number, paid_on) VALUES (?, ?, ?)''',
        [entry.key, entry.value, _dateOnly(paidOn)],
      );
    }
  }

  /// Desmarca parcelas. Não abre transação própria.
  void removeCardInstallmentPayments(Map<String, int> installments) {
    for (final entry in installments.entries) {
      _database.execute(
        '''DELETE FROM card_installment_payments
          WHERE purchase_id = ? AND installment_number = ?''',
        [entry.key, entry.value],
      );
    }
  }

  static String _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day).toIso8601String();

  List<InvestmentPosition> loadInvestments() => _database
      .select('SELECT * FROM investments ORDER BY created_at DESC')
      .map((row) => InvestmentPosition(
            id: row['id'] as String,
            name: row['name'] as String,
            type: InvestmentType.values.byName(row['type'] as String),
            investedAmountInCents: row['invested_amount_cents'] as int,
            currentValueInCents: row['current_value_cents'] as int,
            fixedIncomeType: row['fixed_income_type'] == null
                ? null
                : FixedIncomeType.values
                    .byName(row['fixed_income_type'] as String),
            institutionName: row['institution_name'] as String?,
            maturityDate: row['maturity_date'] == null
                ? null
                : DateTime.parse(row['maturity_date'] as String),
            quotedRateBasisPoints: row['quoted_rate_bps'] as int?,
            quotedRatePeriod: row['quoted_rate_period'] == null
                ? null
                : InvestmentRatePeriod.values
                    .byName(row['quoted_rate_period'] as String),
            yieldPaymentDay: row['yield_payment_day'] as int?,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<Budget> loadBudgets() => _database
      .select(
          'SELECT * FROM budgets ORDER BY year DESC, month DESC, created_at DESC')
      .map((row) => Budget(
            id: row['id'] as String,
            category: row['category'] as String,
            limitInCents: row['limit_cents'] as int,
            year: row['year'] as int,
            month: row['month'] as int,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<Subscription> loadSubscriptions() => _database
      .select(
          'SELECT * FROM subscriptions ORDER BY is_active DESC, billing_day ASC, created_at DESC')
      .map((row) => Subscription(
            id: row['id'] as String,
            name: row['name'] as String,
            amountInCents: row['amount_cents'] as int,
            billingDay: row['billing_day'] as int,
            category: row['category'] as String,
            isActive: (row['is_active'] as int) == 1,
            createdAt: DateTime.parse(row['created_at'] as String),
            iconKey: row['icon_key'] as String?,
            customIconPath: row['custom_icon_path'] as String?,
          ))
      .toList();

  SalaryAllocation loadSalaryAllocation() {
    final row =
        _database.select('SELECT * FROM salary_allocation WHERE id = 1').single;
    return SalaryAllocation(
      essentialsPercent: row['essentials_percent'] as int,
      goalsPercent: row['goals_percent'] as int,
      freePercent: row['free_percent'] as int,
    );
  }

  List<FinancialGoal> loadFinancialGoals() => _database
      .select(
          'SELECT * FROM financial_goals ORDER BY deadline IS NULL, deadline ASC, created_at DESC')
      .map((row) => FinancialGoal(
            id: row['id'] as String,
            name: row['name'] as String,
            targetInCents: row['target_cents'] as int,
            savedInCents: row['saved_cents'] as int,
            deadline: row['deadline'] == null
                ? null
                : DateTime.parse(row['deadline'] as String),
            iconKey: row['icon_key'] as String,
            category: row['category'] as String,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  List<String> loadGoalCategories() => _database
      .select('SELECT name FROM goal_categories ORDER BY name COLLATE NOCASE')
      .map((row) => row['name'] as String)
      .toList();

  List<int> loadMobileQuickPages() {
    final rows = _database.select(
        "SELECT value FROM app_settings WHERE key = 'mobile_quick_pages'");
    if (rows.isEmpty) return [0, 1, 6, 8];
    final parsed =
        (rows.first['value'] as String).split(',').map(int.tryParse).toList();
    if (parsed.length != 4 ||
        parsed.contains(null) ||
        parsed.any((value) => value! < 0 || value > 11 || value == 9)) {
      return [0, 1, 6, 8];
    }
    final normalized = <int>[];
    for (final page in parsed.cast<int>()) {
      final mapped = page == 4 ? 6 : page;
      if (!normalized.contains(mapped)) normalized.add(mapped);
    }
    for (final fallback in [0, 1, 6, 8]) {
      if (normalized.length == 4) break;
      if (!normalized.contains(fallback)) normalized.add(fallback);
    }
    return normalized;
  }

  String? loadPreference(String key) {
    final rows =
        _database.select('SELECT value FROM app_settings WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  void savePreference(String key, String value) => _database.execute(
      'INSERT OR REPLACE INTO app_settings(key, value) VALUES (?, ?)',
      [key, value]);

  void saveMobileQuickPages(List<int> pages) => _database.execute(
      "INSERT OR REPLACE INTO app_settings(key, value) VALUES ('mobile_quick_pages', ?)",
      [pages.join(',')]);

  List<SalarySchedule> loadSalarySchedules() => _database
      .select('SELECT * FROM salary_schedules ORDER BY created_at')
      .map((row) => SalarySchedule(
            id: row['id'] as String,
            accountId: row['account_id'] as String,
            amountInCents: row['amount_cents'] as int,
            description: row['description'] as String,
            subcategory: row['subcategory'] as String,
            firstDueOn: DateTime.parse(row['first_due_on'] as String),
            paymentDay: row['payment_day'] as int,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  void insertSalarySchedule(SalarySchedule item) =>
      _database.execute('''INSERT INTO salary_schedules
      (id, account_id, amount_cents, description, subcategory, first_due_on, payment_day, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)''', [
        item.id,
        item.accountId,
        item.amountInCents,
        item.description,
        item.subcategory,
        item.firstDueOn.toIso8601String(),
        item.paymentDay,
        item.createdAt.toIso8601String()
      ]);

  void deleteSalarySchedule(String id) =>
      _database.execute('DELETE FROM salary_schedules WHERE id = ?', [id]);

  void insertGoalCategory(String name) =>
      _database.execute('INSERT INTO goal_categories(name) VALUES (?)', [name]);

  List<FinanceCategory> loadFinanceCategories() => _database
      .select('SELECT * FROM finance_categories ORDER BY is_system DESC, name')
      .map((row) => FinanceCategory(
            id: row['id'] as String,
            name: row['name'] as String,
            type: TransactionType.values.byName(row['type'] as String),
            isSystem: (row['is_system'] as int) == 1,
            createdAt: DateTime.parse(row['created_at'] as String),
            iconKey: row['icon_key'] as String?,
            customIconPath: row['custom_icon_path'] as String?,
          ))
      .toList();

  List<FinanceSubcategory> loadFinanceSubcategories() => _database
      .select(
          'SELECT * FROM finance_subcategories ORDER BY is_system DESC, name')
      .map((row) => FinanceSubcategory(
            id: row['id'] as String,
            categoryId: row['category_id'] as String,
            name: row['name'] as String,
            isSystem: (row['is_system'] as int) == 1,
            createdAt: DateTime.parse(row['created_at'] as String),
          ))
      .toList();

  void insertAccount(Account account) => _database.execute(
        '''INSERT INTO accounts(
          id, name, opening_balance_cents, created_at, institution,
          custom_institution_name, custom_icon_key, account_kind
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          account.id,
          account.name,
          account.openingBalanceInCents,
          account.createdAt.toIso8601String(),
          account.institution.name,
          account.customInstitutionName,
          account.customIconKey,
          account.kind.name,
        ],
      );

  void updateAccountDetails({
    required String id,
    required String name,
    required AccountInstitution institution,
    String? customInstitutionName,
    String? customIconKey,
    AccountKind kind = AccountKind.checking,
  }) =>
      _database.execute(
        '''UPDATE accounts SET
          name = ?, institution = ?, custom_institution_name = ?,
          custom_icon_key = ?, account_kind = ?
        WHERE id = ?''',
        [
          name,
          institution.name,
          customInstitutionName,
          customIconKey,
          kind.name,
          id,
        ],
      );

  void updateAccountOpeningBalance(String id, int cents) => _database.execute(
      'UPDATE accounts SET opening_balance_cents = ? WHERE id = ?',
      [cents, id]);

  void insertTransaction(TransactionRecord item) => _database.execute(
        '''INSERT INTO transactions(
          id, account_id, destination_account_id, type, amount_cents,
          description, category, subcategory, occurred_on, created_at,
          schedule_type, series_id, installment_number, installment_count, is_settled
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          item.id,
          item.accountId,
          item.destinationAccountId,
          item.type.name,
          item.amountInCents,
          item.description,
          item.category,
          item.subcategory,
          item.occurredOn.toIso8601String(),
          item.createdAt.toIso8601String(),
          item.scheduleType.name,
          item.seriesId,
          item.installmentNumber,
          item.installmentCount,
          item.isSettled ? 1 : 0,
        ],
      );

  void insertTask(TaskItem item) => _database.execute(
        'INSERT INTO tasks(id, title, due_on, is_done, created_at) VALUES (?, ?, ?, ?, ?)',
        [
          item.id,
          item.title,
          item.dueOn?.toIso8601String(),
          item.isDone ? 1 : 0,
          item.createdAt.toIso8601String()
        ],
      );

  void setTaskDone(String id, bool value) => _database.execute(
        'UPDATE tasks SET is_done = ? WHERE id = ?',
        [value ? 1 : 0, id],
      );

  void deleteTask(String id) =>
      _database.execute('DELETE FROM tasks WHERE id = ?', [id]);

  void insertShoppingItem(ShoppingItem item) => _database.execute(
        '''INSERT INTO shopping_items(
          id, name, quantity, estimated_unit_price_cents, priority, is_purchased,
          image_path, description, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          item.id,
          item.name,
          item.quantity,
          item.estimatedUnitPriceInCents,
          item.priority.name,
          item.isPurchased ? 1 : 0,
          item.imagePath,
          item.description,
          item.createdAt.toIso8601String(),
        ],
      );

  void setShoppingItemImage(String id, String? imagePath) => _database.execute(
        'UPDATE shopping_items SET image_path = ? WHERE id = ?',
        [imagePath, id],
      );

  void setShoppingItemPurchased(String id, bool value) => _database.execute(
        'UPDATE shopping_items SET is_purchased = ? WHERE id = ?',
        [value ? 1 : 0, id],
      );

  void updateShoppingItem(ShoppingItem item) => _database.execute(
        '''UPDATE shopping_items SET name = ?, quantity = ?,
          estimated_unit_price_cents = ?, priority = ?, is_purchased = ?,
          image_path = ?, description = ? WHERE id = ?''',
        [
          item.name,
          item.quantity,
          item.estimatedUnitPriceInCents,
          item.priority.name,
          item.isPurchased ? 1 : 0,
          item.imagePath,
          item.description,
          item.id,
        ],
      );

  void deleteShoppingItem(String id) =>
      _database.execute('DELETE FROM shopping_items WHERE id = ?', [id]);

  void insertCreditCard(CreditCard card) => _database.execute(
        '''INSERT INTO credit_cards(
          id, name, brand, last_four, limit_cents, closing_day, due_day, color_value, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          card.id,
          card.name,
          card.brand.name,
          card.lastFour,
          card.limitInCents,
          card.closingDay,
          card.dueDay,
          card.colorValue,
          card.createdAt.toIso8601String(),
        ],
      );

  void insertCardPurchase(CardPurchase purchase) => _database.execute(
        '''INSERT INTO card_purchases(
          id, card_id, description, amount_cents, purchased_on, installments, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?)''',
        [
          purchase.id,
          purchase.cardId,
          purchase.description,
          purchase.amountInCents,
          purchase.purchasedOn.toIso8601String(),
          purchase.installments,
          purchase.createdAt.toIso8601String(),
        ],
      );

  void setCardPurchaseInstallmentsPaid(
    String purchaseId,
    Set<int> paidInstallments,
    DateTime paidOn,
  ) {
    final purchase = _database.select(
      'SELECT installments FROM card_purchases WHERE id = ?',
      [purchaseId],
    );
    if (purchase.isEmpty) throw ArgumentError('Compra não encontrada.');
    final installmentCount = purchase.single['installments'] as int;
    if (paidInstallments
        .any((number) => number < 1 || number > installmentCount)) {
      throw ArgumentError('Parcela inválida para esta compra.');
    }
    final current = _database
        .select(
          'SELECT installment_number FROM card_installment_payments WHERE purchase_id = ?',
          [purchaseId],
        )
        .map((row) => row['installment_number'] as int)
        .toSet();
    final toAdd = paidInstallments.difference(current);
    final toRemove = current.difference(paidInstallments);
    transaction(() {
      for (final installment in toRemove) {
        _database.execute(
          'DELETE FROM card_installment_payments WHERE purchase_id = ? AND installment_number = ?',
          [purchaseId, installment],
        );
      }
      for (final installment in toAdd) {
        _database.execute(
          'INSERT INTO card_installment_payments(purchase_id, installment_number, paid_on) VALUES (?, ?, ?)',
          [purchaseId, installment, paidOn.toIso8601String()],
        );
      }
    });
  }

  void insertInvestment(InvestmentPosition investment) => _database.execute(
        '''INSERT INTO investments(
          id, name, type, invested_amount_cents, current_value_cents, created_at,
          fixed_income_type, institution_name, maturity_date
          , quoted_rate_bps, quoted_rate_period, yield_payment_day
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          investment.id,
          investment.name,
          investment.type.name,
          investment.investedAmountInCents,
          investment.currentValueInCents,
          investment.createdAt.toIso8601String(),
          investment.fixedIncomeType?.name,
          investment.institutionName,
          investment.maturityDate?.toIso8601String(),
          investment.quotedRateBasisPoints,
          investment.quotedRatePeriod?.name,
          investment.yieldPaymentDay,
        ],
      );

  void updateInvestment(InvestmentPosition investment) => _database.execute(
        '''UPDATE investments SET
          name = ?, type = ?, invested_amount_cents = ?, current_value_cents = ?,
          fixed_income_type = ?, institution_name = ?, maturity_date = ?,
          quoted_rate_bps = ?, quoted_rate_period = ?, yield_payment_day = ?
        WHERE id = ?''',
        [
          investment.name,
          investment.type.name,
          investment.investedAmountInCents,
          investment.currentValueInCents,
          investment.fixedIncomeType?.name,
          investment.institutionName,
          investment.maturityDate?.toIso8601String(),
          investment.quotedRateBasisPoints,
          investment.quotedRatePeriod?.name,
          investment.yieldPaymentDay,
          investment.id,
        ],
      );

  void insertFinanceCategory(FinanceCategory category) => _database.execute(
        '''INSERT INTO finance_categories(
          id, name, type, is_system, created_at, icon_key, custom_icon_path
        ) VALUES (?, ?, ?, ?, ?, ?, ?)''',
        [
          category.id,
          category.name,
          category.type.name,
          category.isSystem ? 1 : 0,
          category.createdAt.toIso8601String(),
          category.iconKey,
          category.customIconPath,
        ],
      );

  void updateFinanceCategoryIcon(
          String id, String? iconKey, String? customIconPath) =>
      _database.execute(
        'UPDATE finance_categories SET icon_key = ?, custom_icon_path = ? '
        'WHERE id = ?',
        [iconKey, customIconPath, id],
      );

  void insertFinanceSubcategory(FinanceSubcategory subcategory) =>
      _database.execute(
        '''INSERT INTO finance_subcategories(
          id, category_id, name, is_system, created_at
        ) VALUES (?, ?, ?, ?, ?)''',
        [
          subcategory.id,
          subcategory.categoryId,
          subcategory.name,
          subcategory.isSystem ? 1 : 0,
          subcategory.createdAt.toIso8601String(),
        ],
      );

  void setTransactionSettled(String id, bool value) => _database.execute(
        'UPDATE transactions SET is_settled = ? WHERE id = ?',
        [value ? 1 : 0, id],
      );

  void updateTransactionDetails(String id, int cents, String description) =>
      _database.execute(
          'UPDATE transactions SET amount_cents = ?, description = ? WHERE id = ?',
          [cents, description, id]);

  void updateTransaction(TransactionRecord item) => _database.execute(
        '''UPDATE transactions SET
          account_id = ?, destination_account_id = ?, type = ?, amount_cents = ?,
          description = ?, occurred_on = ?, category = ?, subcategory = ?,
          schedule_type = ?, series_id = ?, installment_number = ?,
          installment_count = ?, is_settled = ?
        WHERE id = ?''',
        [
          item.accountId,
          item.destinationAccountId,
          item.type.name,
          item.amountInCents,
          item.description,
          item.occurredOn.toIso8601String(),
          item.category,
          item.subcategory,
          item.scheduleType.name,
          item.seriesId,
          item.installmentNumber,
          item.installmentCount,
          item.isSettled ? 1 : 0,
          item.id,
        ],
      );

  void insertBudget(Budget budget) => _database.execute(
        '''INSERT INTO budgets(id, category, limit_cents, year, month, created_at)
        VALUES (?, ?, ?, ?, ?, ?)''',
        [
          budget.id,
          budget.category,
          budget.limitInCents,
          budget.year,
          budget.month,
          budget.createdAt.toIso8601String(),
        ],
      );

  void insertSubscription(Subscription subscription) => _database.execute(
        '''INSERT INTO subscriptions(id, name, amount_cents, billing_day,
          category, is_active, created_at, icon_key, custom_icon_path)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          subscription.id,
          subscription.name,
          subscription.amountInCents,
          subscription.billingDay,
          subscription.category,
          subscription.isActive ? 1 : 0,
          subscription.createdAt.toIso8601String(),
          subscription.iconKey,
          subscription.customIconPath,
        ],
      );

  void updateSubscription(Subscription item) => _database.execute(
          '''UPDATE subscriptions SET name = ?, amount_cents = ?, billing_day = ?,
      category = ?, is_active = ?, icon_key = ?, custom_icon_path = ?
      WHERE id = ?''',
          [
            item.name,
            item.amountInCents,
            item.billingDay,
            item.category,
            item.isActive ? 1 : 0,
            item.iconKey,
            item.customIconPath,
            item.id
          ]);

  void setSubscriptionActive(String id, bool active) => _database.execute(
      'UPDATE subscriptions SET is_active = ? WHERE id = ?',
      [active ? 1 : 0, id]);

  void insertFinancialGoal(FinancialGoal goal) => _database.execute(
        '''INSERT INTO financial_goals(
          id, name, target_cents, saved_cents, deadline, icon_key, created_at, category
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          goal.id,
          goal.name,
          goal.targetInCents,
          goal.savedInCents,
          goal.deadline?.toIso8601String(),
          goal.iconKey,
          goal.createdAt.toIso8601String(),
          goal.category,
        ],
      );

  void updateFinancialGoalSaved(String id, int savedInCents) =>
      _database.execute(
        'UPDATE financial_goals SET saved_cents = ? WHERE id = ?',
        [savedInCents, id],
      );

  void deleteAccount(String id) =>
      _database.execute('DELETE FROM accounts WHERE id = ?', [id]);

  void deleteTransaction(String id) =>
      _database.execute('DELETE FROM transactions WHERE id = ?', [id]);
  void deleteBudget(String id) =>
      _database.execute('DELETE FROM budgets WHERE id = ?', [id]);
  void deleteSubscription(String id) =>
      _database.execute('DELETE FROM subscriptions WHERE id = ?', [id]);
  void deleteFinancialGoal(String id) =>
      _database.execute('DELETE FROM financial_goals WHERE id = ?', [id]);
  void deleteInvestment(String id) =>
      _database.execute('DELETE FROM investments WHERE id = ?', [id]);

  void saveSalaryAllocation(SalaryAllocation allocation) => _database.execute(
        '''UPDATE salary_allocation
        SET essentials_percent = ?, goals_percent = ?, free_percent = ?
        WHERE id = 1''',
        [
          allocation.essentialsPercent,
          allocation.goalsPercent,
          allocation.freePercent
        ],
      );

  void transaction(void Function() operation) {
    _database.execute('BEGIN IMMEDIATE');
    try {
      operation();
      _database.execute('COMMIT');
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  void close() => _database.close();
}
