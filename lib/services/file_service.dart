import 'dart:io';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';

class FileService {
  Future<FileResult?> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'csv'],
    );

    if (result == null || result.files.isEmpty) return null;
    
    final filePath = result.files.single.path;
    if (filePath == null) return null;

    final content = await File(filePath).readAsString();
    final extension = filePath.split('.').last.toLowerCase();

    return FileResult(
      content: content,
      fileType: extension == 'csv' ? FileResultType.csv : FileResultType.txt,
    );
  }

  Future<String?> saveTextFile(String content, String defaultName) async {
    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'TXT 파일 저장',
      fileName: defaultName,
      type: FileType.custom,
      allowedExtensions: ['txt'],
    );

    if (outputPath == null) return null;

    final file = File(outputPath);
    await file.writeAsString(content);
    
    return outputPath;
  }

  Future<String?> saveCsvFile(List<List<String>> rows, String defaultName) async {
    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'CSV 파일 저장',
      fileName: defaultName,
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (outputPath == null) return null;

    final csv = const ListToCsvConverter().convert(rows);
    final file = File(outputPath);
    
    // UTF-8 BOM 추가하여 Excel에서 한글 깨짐 방지
    const utf8Bom = '\uFEFF';
    await file.writeAsString(utf8Bom + csv, encoding: utf8);
    
    return outputPath;
  }

  Future<Directory> getOutputDirectory() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return await getApplicationDocumentsDirectory();
    }
    return await getTemporaryDirectory();
  }
}

enum FileResultType { txt, csv }

class FileResult {
  final String content;
  final FileResultType fileType;

  FileResult({
    required this.content,
    required this.fileType,
  });
}