import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// ============================================================================
// Drift ローカルSQLiteテーブル定義（オフラインファースト＆LWW同期対応）
// ============================================================================

class LocalTactics extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get authorId => text()();
  TextColumn get authorRole => text()(); // 'coach' | 'player'
  TextColumn get title => text()();
  TextColumn get courtType => text()(); // 'full' | 'half'
  TextColumn get keyframesJson => text().withDefault(const Constant('[]'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get aiProvider => text().withDefault(const Constant('manual'))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))(); // 未同期フラグ

  @override
  Set<Column> get primaryKey => {id};
}

class LocalPracticeMenus extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get authorId => text()();
  TextColumn get authorRole => text()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  IntColumn get requiredPlayers => integer().withDefault(const Constant(1))();
  TextColumn get memo => text().withDefault(const Constant(''))();
  IntColumn get durationMin => integer().nullable()();
  IntColumn get courtCount => integer().nullable()();
  TextColumn get linkedTacticId => text().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalPracticeSchedules extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get authorId => text()();
  TextColumn get authorRole => text()();
  DateTimeColumn get targetDate => dateTime()();
  TextColumn get title => text()();
  TextColumn get itemsJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalVideos extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get uploaderId => text()();
  TextColumn get title => text()();
  TextColumn get localFilePath => text().nullable()(); // 端末内動画パス
  TextColumn get storagePath => text().nullable()();   // クラウド共有パス
  IntColumn get fileSizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get durationSec => integer().withDefault(const Constant(0))();
  BoolColumn get isSharedCloud => boolean().withDefault(const Constant(false))();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalGames extends Table {
  TextColumn get id => text()();
  TextColumn get teamId => text()();
  TextColumn get ruleType => text()(); // 'fiba' | 'mini' | '3x3' | 'custom'
  TextColumn get ruleConfigJson => text()();
  TextColumn get opponentName => text()();
  IntColumn get homeScore => integer().withDefault(const Constant(0))();
  IntColumn get awayScore => integer().withDefault(const Constant(0))();
  TextColumn get gameLogJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get playedAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  LocalTactics,
  LocalPracticeMenus,
  LocalPracticeSchedules,
  LocalVideos,
  LocalGames,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'basketball_team_local_db',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }
}
