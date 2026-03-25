import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// Exports list data to JSON or CSV files stored in the app documents folder.
class ExportService {
  const ExportService();

  /// Writes a JSON file and returns the generated file path.
  Future<String> exportJson({
    required String fileName,
    required List<Map<String, dynamic>> rows,
  }) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final File file = File(path.join(directory.path, '$fileName.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(rows));
    return file.path;
  }

  /// Writes a CSV file and returns the generated file path.
  Future<String> exportCsv({
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final File file = File(path.join(directory.path, '$fileName.csv'));
    final String content = const ListToCsvConverter().convert(<List<dynamic>>[
      headers,
      ...rows,
    ]);
    await file.writeAsString(content);
    return file.path;
  }
}
