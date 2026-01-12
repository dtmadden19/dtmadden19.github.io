import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

LazyDatabase openNativeConnection() {
  return LazyDatabase(() async {
    // Web support with Drift using WasmDatabase
    // Both sqlite3.wasm and drift_worker.dart.js should be in the web/ directory
    final result = await WasmDatabase.open(
      databaseName: 'workout_tracker',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.dart.js'),
    );
    return result.resolvedExecutor;
  });
}
