import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the on-disk database in the app's data folder (not in the user's
/// Documents folder, which is drift_flutter's default).
QueryExecutor openAppDatabaseConnection() {
  return driftDatabase(
    name: 'kirokuvn',
    native: const DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );
}
