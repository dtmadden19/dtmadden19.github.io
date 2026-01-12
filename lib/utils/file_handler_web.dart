// Web implementation using dart:html
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

Future<Uint8List?> pickFile() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
  
  if (result != null && result.files.single.bytes != null) {
    return result.files.single.bytes;
  }
  return null;
}

Future<void> downloadFile(String filename, String content) async {
  final blob = html.Blob([content], 'application/json');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..click();
  html.Url.revokeObjectUrl(url);
}
