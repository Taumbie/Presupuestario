import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/budget.dart';
import '../../domain/models/budget_item.dart';
import '../../domain/models/client.dart';
import '../../domain/models/user_settings.dart';

const int _currentVersion = 1;
const String _appName = 'Presupuestario';

class BackupBundle {
  BackupBundle({
    required this.settings,
    required this.clients,
    required this.budgets,
    required this.budgetItems,
    required this.exportedAt,
  });

  final UserSettings settings;
  final List<Client> clients;
  final List<Budget> budgets;
  final List<BudgetItem> budgetItems;
  final DateTime exportedAt;
}

class BackupData {
  const BackupData({
    required this.version,
    required this.exportedAt,
    required this.settings,
    required this.clients,
    required this.budgets,
    required this.budgetItems,
  });

  final int version;
  final DateTime exportedAt;
  final UserSettings settings;
  final List<Client> clients;
  final List<Budget> budgets;
  final List<BudgetItem> budgetItems;

  Map<String, dynamic> toJson() => {
        'app': _appName,
        'version': version,
        'exported_at': exportedAt.toIso8601String(),
        'settings': settings.toJson(),
        'clients': clients.map((c) => c.toJson()).toList(),
        'budgets': budgets.map((b) => b.toJson()).toList(),
        'budget_items': budgetItems.map((i) => i.toJson()).toList(),
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static BackupData decode(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    if ((json['app'] as String?) != _appName) {
      throw const FormatException(
        'El archivo no parece ser un respaldo de Presupuestario.',
      );
    }
    final version = (json['version'] as num?)?.toInt() ?? 1;
    if (version > _currentVersion) {
      throw FormatException(
        'El respaldo es de una version mas nueva (v$version). '
        'Actualiza la aplicacion antes de importarlo.',
      );
    }
    final settingsJson = json['settings'] as Map<String, dynamic>?;
    if (settingsJson == null) {
      throw const FormatException('Falta la seccion "settings" en el respaldo.');
    }
    return BackupData(
      version: version,
      exportedAt: DateTime.parse(json['exported_at'] as String),
      settings: UserSettings.fromJson(settingsJson),
      clients: ((json['clients'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(Client.fromJson)
          .toList(),
      budgets: ((json['budgets'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(Budget.fromJson)
          .toList(),
      budgetItems: ((json['budget_items'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(BudgetItem.fromJson)
          .toList(),
    );
  }
}

class BackupFileResult {
  const BackupFileResult(this.path, this.bytes);
  final String path;
  final int bytes;
}

class BackupService {
  BackupService();

  static const String folderName = 'backups';

  Future<BackupBundle> buildBundle({
    required UserSettings settings,
    required List<Client> clients,
    required List<Budget> budgets,
    required List<BudgetItem> budgetItems,
  }) async {
    return BackupBundle(
      settings: settings,
      clients: clients,
      budgets: budgets,
      budgetItems: budgetItems,
      exportedAt: DateTime.now(),
    );
  }

  Future<BackupFileResult> exportToFile(BackupBundle bundle) async {
    final data = BackupData(
      version: _currentVersion,
      exportedAt: bundle.exportedAt,
      settings: bundle.settings,
      clients: bundle.clients,
      budgets: bundle.budgets,
      budgetItems: bundle.budgetItems,
    );
    final encoded = data.encode();
    final bytes = utf8.encode(encoded);
    final dir = await _backupDir();
    final timestamp = bundle.exportedAt
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(':', '-');
    final filename = 'presupuestario-respaldos-$timestamp.json';
    final file = File(p.join(dir.path, filename));
    await file.writeAsBytes(bytes, flush: true);
    return BackupFileResult(file.path, bytes.length);
  }
}

Future<Directory> _backupDir() async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(base.path, BackupService.folderName));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}
