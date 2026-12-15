import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'database_service.dart';

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  Future<String> exportAndShare() async {
    final jsonContent = await DatabaseService.instance.exportToJson();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/mywallet_backup_$stamp.json');
    await file.writeAsString(jsonContent, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Backup My Wallet ($stamp)',
        text: 'Backup locale dei dati di My Wallet.',
      ),
    );

    return file.path;
  }

  Future<String?> pickBackupJson() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return null;
    final path = files.single.path;
    if (path == null) return null;
    return File(path).readAsString();
  }
}
