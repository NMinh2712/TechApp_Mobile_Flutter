import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';

/// Loads JSON or CSV content selected by the user for bulk imports.
class ImportService {
  const ImportService();

  /// Opens a file picker and returns parsed JSON rows.
  Future<List<Map<String, dynamic>>> importJson() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
      withData: true,
    );
    if (result == null || result.files.single.bytes == null) {
      return <Map<String, dynamic>>[];
    }

    final String content = utf8.decode(result.files.single.bytes!);
    final List<dynamic> decoded = jsonDecode(content) as List<dynamic>;
    return decoded
        .map((dynamic row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  /// Opens a file picker and returns parsed CSV rows keyed by header.
  Future<List<Map<String, dynamic>>> importCsv() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['csv'],
      withData: true,
    );
    if (result == null || result.files.single.bytes == null) {
      return <Map<String, dynamic>>[];
    }

    final String content = utf8.decode(result.files.single.bytes!);
    final List<List<dynamic>> rows = const CsvToListConverter().convert(
      content,
    );
    if (rows.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final List<String> headers = rows.first
        .map((dynamic value) => value.toString())
        .toList();
    return rows.skip(1).map((List<dynamic> row) {
      return Map<String, dynamic>.fromIterables(headers, row);
    }).toList();
  }
}
