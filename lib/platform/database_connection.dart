import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Opens the on-disk database in the app's data folder.
QueryExecutor openAppDatabaseConnection() {
  return driftDatabase(name: 'kirokuvn');
}
