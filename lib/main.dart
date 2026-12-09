import 'dart:async';
import 'dart:convert';

import 'care_reminders.dart';
import 'care_preferences.dart';
import 'cloud_account.dart';
import 'care_log.dart';
import 'caregiver_pages.dart';
import 'firebase_config.dart';
import 'firebase_sensor.dart';
import 'temperature_record.dart';
import 'temperature_watch.dart';

export 'temperature_record.dart';
import 'reminder_notifications.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

// A shared opaque earth palette keeps every page consistent.
abstract final class EarthColors {
  static const background = Color(0xFFF4F0E8);
  static const surface = Color(0xFFFFFCF7);
  static const surfaceAlt = Color(0xFFEDE5D9);
  static const summary = Color(0xFFE5D8C4);
  static const selected = Color(0xFFE2D3BE);
  static const primary = Color(0xFF765B45);
  static const olive = Color(0xFF687052);
  static const clay = Color(0xFF9A573D);
  static const text = Color(0xFF352D26);
  static const muted = Color(0xFF706458);
  static const border = Color(0xFFD9CEBF);
  static const borderStrong = Color(0xFF8A7968);
  static const flareFill = Color(0xFFD9C9AC);
  static const error = Color(0xFF9D4336);
  static const errorFill = Color(0xFFF1DDD5);
}

ThemeData buildEarthTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: EarthColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: EarthColors.primary,
        onPrimary: EarthColors.surface,
        primaryContainer: EarthColors.selected,
        onPrimaryContainer: EarthColors.text,
        secondary: EarthColors.olive,
        onSecondary: EarthColors.surface,
        secondaryContainer: EarthColors.surfaceAlt,
        onSecondaryContainer: EarthColors.text,
        tertiary: EarthColors.clay,
        onTertiary: EarthColors.surface,
        tertiaryContainer: EarthColors.summary,
        onTertiaryContainer: EarthColors.text,
        error: EarthColors.error,
        onError: EarthColors.surface,
        errorContainer: EarthColors.errorFill,
        onErrorContainer: EarthColors.text,
        surface: EarthColors.surface,
        onSurface: EarthColors.text,
        onSurfaceVariant: EarthColors.muted,
        surfaceContainerLowest: EarthColors.surface,
        surfaceContainerLow: EarthColors.background,
        surfaceContainer: EarthColors.surfaceAlt,
        surfaceContainerHigh: EarthColors.surfaceAlt,
        surfaceContainerHighest: EarthColors.selected,
        outline: EarthColors.borderStrong,
        outlineVariant: EarthColors.border,
        surfaceTint: Colors.transparent,
        inverseSurface: EarthColors.text,
        onInverseSurface: EarthColors.surface,
        inversePrimary: EarthColors.selected,
      );
  const radius = BorderRadius.all(Radius.circular(16));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: EarthColors.background,
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: EarthColors.text,
      displayColor: EarthColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: EarthColors.background,
      foregroundColor: EarthColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: EarthColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: EarthColors.border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: EarthColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: EarthColors.selected,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? EarthColors.primary
              : EarthColors.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? EarthColors.primary
              : EarthColors.muted,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EarthColors.primary,
        foregroundColor: EarthColors.surface,
        minimumSize: const Size(44, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EarthColors.primary,
        side: const BorderSide(color: EarthColors.borderStrong),
        minimumSize: const Size(44, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: EarthColors.primary),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: EarthColors.surface,
      hintStyle: TextStyle(color: EarthColors.muted),
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: EarthColors.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: EarthColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: EarthColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: EarthColors.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: EarthColors.surface,
      selectedColor: EarthColors.selected,
      side: const BorderSide(color: EarthColors.borderStrong),
      labelStyle: const TextStyle(color: EarthColors.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: EarthColors.border),
    dialogTheme: const DialogThemeData(
      backgroundColor: EarthColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: EarthColors.surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: EarthColors.surfaceAlt,
      headerForegroundColor: EarthColors.text,
    ),
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: EarthColors.surface,
      dialBackgroundColor: EarthColors.surfaceAlt,
      dialHandColor: EarthColors.primary,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: EarthColors.text,
      contentTextStyle: TextStyle(color: EarthColors.surface),
      actionTextColor: EarthColors.selected,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: EarthColors.primary,
      selectionColor: EarthColors.selected,
      selectionHandleColor: EarthColors.primary,
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifications = CareNotifications();
  runApp(
    MaterialApp(
      title: '膚溫日誌',
      debugShowCheckedModeBanner: false,
      theme: buildEarthTheme(),
      home: CloudAccountGate(
        switchReminders: (prefs, reset) async {
          if (reset) await notifications.clearForProfileSwitch();
          await _applyProfileReminders(prefs, notifications);
        },
        home: (prefs, button, patient, choosePatient) => _ActiveHome(
          prefs: prefs,
          notifications: notifications,
          button: button,
          patientName: patient?.name,
          choosePatient: choosePatient,
        ),
      ),
    ),
  );
}

Future<void> _applyProfileReminders(
  CarePreferences prefs,
  CareNotifications notifications,
) async {
  if (!notifications.supported) return;
  if (prefs is PatientCarePreferences) {
    await notifications.applyFamily(
      () async => [
        for (final patient in await prefs.account.patients())
          (
            name: patient.name,
            settings: await PreferencesCareSettingsStore(
              PatientCarePreferences(prefs.account, patient.id),
            ).load(),
          ),
      ],
    );
  } else {
    await notifications.apply(await PreferencesCareSettingsStore(prefs).load());
  }
}

class _ActiveHome extends StatefulWidget {
  const _ActiveHome({
    required this.prefs,
    required this.notifications,
    required this.button,
    required this.patientName,
    required this.choosePatient,
  });
  final CarePreferences prefs;
  final CareNotifications notifications;
  final Widget button;
  final String? patientName;
  final VoidCallback? choosePatient;

  @override
  State<_ActiveHome> createState() => _ActiveHomeState();
}

class _ActiveHomeState extends State<_ActiveHome> {
  late final _records = PreferencesRecordStore(widget.prefs);
  late final _temperatures = PreferencesTemperatureStore(widget.prefs);
  late final _flares = PreferencesFlareStore(widget.prefs);
  late final _food = PreferencesFoodStore(widget.prefs);
  late final _sensor = FirebaseSensorSource(
    databaseUrl: FirebaseSensorConfig.databaseUrl,
  );

  @override
  Widget build(BuildContext context) => SkinBuddyHome(
    store: _records,
    temperatureStore: _temperatures,
    flareStore: _flares,
    foodStore: _food,
    notifications: widget.notifications,
    firebaseSensor: widget.prefs.uid == null ? _sensor : null,
    profilePrefs: widget.prefs,
    accountButton: widget.button,
    patientName: widget.patientName,
    choosePatient: widget.choosePatient,
    caregiverMode: true,
  );
}

// 一筆每日自評；不把示範感測數值混入使用者紀錄。
class SkinRecord {
  const SkinRecord({
    required this.date,
    required this.itch,
    required this.moisturized,
    required this.note,
  });

  final DateTime date;
  final int itch;
  final bool moisturized;
  final String note;

  String get dateKey => dateLabel(date);

  Map<String, Object> toJson() => {
    'date': dateKey,
    'itch': itch,
    'moisturized': moisturized,
    'note': note,
  };

  factory SkinRecord.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    final itch = json['itch'] as int;
    if (itch < 0 || itch > 10) {
      throw const FormatException('搔癢自評必須介於 0 到 10。');
    }
    return SkinRecord(
      date: DateTime(date.year, date.month, date.day),
      itch: itch,
      moisturized: json['moisturized'] as bool,
      note: json['note'] as String,
    );
  }
}

String dateLabel(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

// 之後接 SQLite 或雲端時，可以替換此介面，保留畫面。
abstract class RecordStore {
  Future<List<SkinRecord>> load();
  Future<void> save(List<SkinRecord> records);
}

class PreferencesRecordStore implements RecordStore {
  PreferencesRecordStore([CarePreferences? prefs])
    : preferences = prefs ?? CarePreferences();
  final CarePreferences preferences;
  static const key = CareKeys.records;

  @override
  Future<List<SkinRecord>> load() async {
    final value = await preferences.getString(key);
    if (value == null) return [];
    final rows = jsonDecode(value) as List<dynamic>;
    return rows
        .map(
          (row) => SkinRecord.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> save(List<SkinRecord> records) => preferences.setString(
    key,
    jsonEncode(records.map((record) => record.toJson()).toList()),
  );
}

// 溫度紀錄與每日自評使用不同儲存鍵，更新首頁不會改寫舊紀錄。
abstract class TemperatureStore {
  Future<List<TemperatureRecord>> load();
  Future<void> save(List<TemperatureRecord> records);
}

class PreferencesTemperatureStore implements TemperatureStore {
  PreferencesTemperatureStore([CarePreferences? prefs])
    : preferences = prefs ?? CarePreferences();
  final CarePreferences preferences;
  static const key = CareKeys.temperatures;

  @override
  Future<List<TemperatureRecord>> load() async {
    final value = await preferences.getString(key);
    if (value == null) return [];
    return (jsonDecode(value) as List<dynamic>)
        .map(
          (row) =>
              TemperatureRecord.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> save(List<TemperatureRecord> records) => preferences.setString(
    key,
    jsonEncode(records.map((record) => record.toJson()).toList()),
  );
}

// 只供未注入溫度儲存器的元件測試使用；正式入口會注入本機儲存器。
class MemoryTemperatureStore implements TemperatureStore {
  List<TemperatureRecord> records = [];

  @override
  Future<List<TemperatureRecord>> load() async => [...records];

  @override
  Future<void> save(List<TemperatureRecord> next) async {
    records = [...next];
  }
}

String timeLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

class FlareRecord {
  const FlareRecord({
    required this.id,
    required this.start,
    required this.durationMinutes,
    required this.severity,
    required this.location,
    required this.note,
  });
  final String id;
  final DateTime start;
  final int durationMinutes;
  final int severity;
  final String location;
  final String note;
  DateTime get end => start.add(Duration(minutes: durationMinutes));

  Map<String, Object> toJson() => {
    'id': id,
    'start': start.toIso8601String(),
    'durationMinutes': durationMinutes,
    'severity': severity,
    'location': location,
    'note': note,
  };
  factory FlareRecord.fromJson(Map<String, dynamic> json) {
    final duration = json['durationMinutes'] as int;
    final severity = json['severity'] as int;
    if (duration < 1 || duration > 10080 || severity < 1 || severity > 5) {
      throw const FormatException('發炎紀錄格式不正確。');
    }
    return FlareRecord(
      id: json['id'] as String,
      start: DateTime.parse(json['start'] as String).toLocal(),
      durationMinutes: duration,
      severity: severity,
      location: json['location'] as String,
      note: json['note'] as String,
    );
  }
}

abstract class FlareStore {
  Future<List<FlareRecord>> load();
  Future<void> save(List<FlareRecord> records);
}

class PreferencesFlareStore implements FlareStore {
  PreferencesFlareStore([CarePreferences? prefs])
    : preferences = prefs ?? CarePreferences();
  final CarePreferences preferences;
  static const key = CareKeys.flares;
  @override
  Future<List<FlareRecord>> load() async {
    final value = await preferences.getString(key);
    if (value == null) return [];
    return (jsonDecode(value) as List<dynamic>)
        .map(
          (row) => FlareRecord.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> save(List<FlareRecord> records) => preferences.setString(
    key,
    jsonEncode(records.map((record) => record.toJson()).toList()),
  );
}

class MemoryFlareStore implements FlareStore {
  List<FlareRecord> records = [];
  @override
  Future<List<FlareRecord>> load() async => [...records];
  @override
  Future<void> save(List<FlareRecord> next) async {
    records = [...next];
  }
}

// 時間範圍包含起點、不包含終點；不改動儲存器傳回的原始清單。
List<TemperatureRecord> selectTemperatures(
  List<TemperatureRecord> records, {
  DateTime? from,
  DateTime? until,
}) {
  final selected = records
      .where(
        (record) =>
            (from == null || !record.time.isBefore(from)) &&
            (until == null || record.time.isBefore(until)),
      )
      .toList();
  selected.sort((a, b) => a.time.compareTo(b.time));
  return selected;
}

String flaresToCsv(List<FlareRecord> records) {
  String cell(String value) {
    // 避免試算表把使用者備註當成公式執行。
    final text = RegExp(r'^\s*[=+@-]').hasMatch(value) ? "'$value" : value;
    return '"${text.replaceAll('"', '""')}"';
  }

  final rows = <List<String>>[
    ['日期', '開始時間', '持續時長（分鐘）', '嚴重度（1-5）', '部位', '備註'],
    for (final record in records)
      [
        dateLabel(record.start),
        timeLabel(record.start),
        record.durationMinutes.toString(),
        record.severity.toString(),
        record.location,
        record.note,
      ],
  ];
  return '\uFEFF${rows.map((row) => row.map(cell).join(',')).join('\r\n')}\r\n';
}

typedef FlareCsvExporter = Future<void> Function(String csv, Rect origin);
Future<void> shareFlareCsv(String csv, Rect origin) async {
  await SharePlus.instance.share(
    ShareParams(
      title: '發炎紀錄 CSV',
      files: [XFile.fromData(utf8.encode(csv), mimeType: 'text/csv')],
      fileNameOverrides: ['skin_flare_records.csv'],
      sharePositionOrigin: origin,
    ),
  );
}

const mealTypes = ['早餐', '午餐', '晚餐', '點心', '飲料', '其他'];

class FoodRecord {
  const FoodRecord({
    required this.id,
    required this.time,
    required this.meal,
    required this.food,
    required this.provider,
    required this.reaction,
    this.items = const [],
    this.photo,
  });
  final String id;
  final DateTime time;
  final String meal;
  final String food;
  final String provider;
  final String reaction;
  final List<String> items;
  final String? photo;

  Map<String, Object> toJson() => {
    'id': id,
    'time': time.toIso8601String(),
    'meal': meal,
    'food': food,
    'provider': provider,
    'reaction': reaction,
    'items': items,
    'photo': ?photo,
  };
  factory FoodRecord.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final meal = json['meal'] as String;
    final food = json['food'] as String;
    final provider = json['provider'] as String;
    if (id.isEmpty ||
        !mealTypes.contains(meal) ||
        food.trim().isEmpty ||
        provider.trim().isEmpty) {
      throw const FormatException('飲食紀錄格式不正確。');
    }
    return FoodRecord(
      id: id,
      time: DateTime.parse(json['time'] as String).toLocal(),
      meal: meal,
      food: food,
      provider: provider,
      reaction: json['reaction'] as String,
      items: (json['items'] as List? ?? const []).cast<String>(),
      photo: json['photo'] as String?,
    );
  }
}

int compareFoodRecords(FoodRecord a, FoodRecord b) {
  final byTime = b.time.compareTo(a.time);
  return byTime != 0 ? byTime : b.id.compareTo(a.id);
}

List<FoodRecord> upsertFoodRecord(
  List<FoodRecord> records,
  FoodRecord record,
) =>
    (records.where((row) => row.id != record.id).toList()..add(record))
      ..sort(compareFoodRecords);

abstract class FoodStore {
  Future<List<FoodRecord>> load();
  Future<void> save(List<FoodRecord> records);
}

class PreferencesFoodStore implements FoodStore {
  PreferencesFoodStore([CarePreferences? prefs])
    : preferences = prefs ?? CarePreferences();
  final CarePreferences preferences;
  static const key = CareKeys.food;
  @override
  Future<List<FoodRecord>> load() async {
    final value = await preferences.getString(key);
    if (value == null) return [];
    return (jsonDecode(value) as List<dynamic>)
        .map(
          (row) => FoodRecord.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<void> save(List<FoodRecord> records) => preferences.setString(
    key,
    jsonEncode(records.map((record) => record.toJson()).toList()),
  );
}

class MemoryFoodStore implements FoodStore {
  List<FoodRecord> records = [];
  @override
  Future<List<FoodRecord>> load() async => [...records];
  @override
  Future<void> save(List<FoodRecord> next) async {
    records = [...next];
  }
}

abstract class CareSettingsStore {
  Future<CareSettings> load();
  Future<void> save(CareSettings value);
}

class PreferencesCareSettingsStore implements CareSettingsStore {
  PreferencesCareSettingsStore([CarePreferences? prefs])
    : _prefs = prefs ?? CarePreferences();
  static const _key = CareKeys.settings;
  final CarePreferences _prefs;

  @override
  Future<CareSettings> load() async {
    final raw = await _prefs.getString(_key);
    return raw == null
        ? CareSettings.defaults
        : CareSettings.fromJson(jsonDecode(raw));
  }

  @override
  Future<void> save(CareSettings value) =>
      _prefs.setString(_key, jsonEncode(value.toJson()));
}

class CareSettingsPage extends StatefulWidget {
  const CareSettingsPage({
    super.key,
    required this.store,
    required this.notifications,
    this.applyReminders,
    this.patientName,
  });
  final CareSettingsStore store;
  final CareNotifications notifications;
  final Future<void> Function(CareSettings)? applyReminders;
  final String? patientName;

  @override
  State<CareSettingsPage> createState() => _CareSettingsPageState();
}

class _CareSettingsPageState extends State<CareSettingsPage>
    with WidgetsBindingObserver {
  Future<void> _applyReminders(CareSettings value) =>
      (widget.applyReminders ?? widget.notifications.apply)(value);
  CareSettings? _settings;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;
  double? _draftThreshold;
  bool _notifying = false;
  CareNotificationStatus? _notificationStatus;
  String? _notificationError;
  bool get _busy => _saving || _notifying;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy && _settings != null) {
      _notificationAction(() => _applyReminders(_settings!));
    }
  }

  Future<bool> _notificationAction(
    Future<void> Function() action, {
    String? success,
  }) async {
    if (!widget.notifications.supported) return false;
    setState(() {
      _notifying = true;
      _notificationError = null;
    });
    var ok = false;
    try {
      await action();
      final status = await widget.notifications.status();
      if (!mounted) return false;
      setState(() => _notificationStatus = status);
      ok = true;
      if (success != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (error) {
      if (mounted) setState(() => _notificationError = '提醒尚未同步：$error');
      try {
        final status = await widget.notifications.status();
        if (mounted) setState(() => _notificationStatus = status);
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _notifying = false);
    }
    return ok;
  }

  Future<void> _toggleReminders(bool enabled) async {
    if (_busy) return;
    if (enabled && !(_notificationStatus?.allowed ?? false)) {
      final permitted = await _notificationAction(() async {
        if (!await widget.notifications.requestPermission()) {
          throw StateError('系統未允許通知，請到系統通知設定開啟。');
        }
      });
      if (!permitted || !mounted) return;
    }
    final current = _settings!;
    await _commit(current.copyWith(remindersEnabled: enabled));
  }

  Widget _notificationPanel() => _section('手機通知', [
    if (!widget.notifications.supported)
      const Text('請在 Android 手機或 Pixel 7 Pro 模擬器上啟用通知。')
    else ...[
      Text(
        _notificationStatus == null
            ? '尚未確認系統通知權限'
            : _notificationStatus!.allowed
            ? '系統通知：已允許'
            : '系統通知：未允許',
      ),
      if (_notificationStatus != null) ...[
        Text(_notificationStatus!.exact ? '準時提醒：已允許' : '一般排程：Android 可能延後發送'),
        Text('系統中已排程 ${_notificationStatus!.pending} 個每日提醒'),
        Text('依手機時區：${_notificationStatus!.timezone}'),
      ],
      if (_notificationError != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _notificationError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('啟用每日照護與飲食提醒'),
        subtitle: const Text('開啟後，依下面的時間發送手機通知'),
        value: _settings!.remindersEnabled,
        onChanged: _busy ? null : _toggleReminders,
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _notificationAction(() async {
                    if (!await widget.notifications.requestPermission()) {
                      throw StateError('未取得通知權限，請開啟系統通知設定。');
                    }
                    await _applyReminders(_settings!);
                  }),
            child: const Text('允許顯示通知'),
          ),
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _notificationAction(
                    widget.notifications.showTest,
                    success: '已送出測試通知，請從手機頂端下拉查看。',
                  ),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('發送測試通知'),
          ),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _notificationAction(() async {
                    await widget.notifications.requestExactPermission();
                    await _applyReminders(_settings!);
                  }),
            child: const Text('允許準時提醒'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _notificationAction(
                    widget.notifications.openSystemSettings,
                  ),
            child: const Text('開啟系統通知設定'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _notificationAction(() => _applyReminders(_settings!)),
            child: const Text('重新同步提醒'),
          ),
        ],
      ),
      if (_notifying) const LinearProgressIndicator(),
      const SizedBox(height: 8),
      const Text('一般關閉或滑掉 App 後仍可提醒；在系統中強制停止 App 後，請重新開啟 App 恢復排程。'),
    ],
  ]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final loaded = await widget.store.load();
      if (!mounted) return;
      setState(() {
        _settings = loaded;
        _draftThreshold = loaded.threshold;
        _loading = false;
      });
      await _notificationAction(() => _applyReminders(loaded));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _commit(CareSettings next) async {
    if (_busy || _failed) return;
    setState(() => _saving = true);
    try {
      await widget.store.save(next);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _draftThreshold = _settings!.threshold;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('儲存失敗，設定沒有變更。請重試。')));
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _settings = next;
      _draftThreshold = next.threshold;
      _saving = false;
    });
    await _notificationAction(() => _applyReminders(next));
  }

  Future<void> _editReminder({
    required bool meal,
    CareReminder? original,
    bool medication = false,
    bool photo = false,
  }) async {
    if (_busy) return;
    final name = TextEditingController(
      text:
          original?.name ??
          (photo
              ? '皮膚拍照'
              : medication || meal
              ? ''
              : '保濕'),
    );
    var minutes =
        original?.minutes ??
        (photo
            ? 1200
            : meal
            ? 720
            : 480);
    try {
      final edited = await showDialog<CareReminder>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, updateDialog) => AlertDialog(
            title: Text(
              photo
                  ? '每日拍照時間'
                  : medication
                  ? '吃藥、擦藥或其他照護提醒'
                  : original == null
                  ? (meal ? '新增餐點' : '新增保濕時間')
                  : '編輯提醒',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!photo)
                  TextField(
                    controller: name,
                    maxLength: 40,
                    decoration: InputDecoration(
                      labelText: meal ? '餐點名稱' : '提醒名稱（例如：擦藥）',
                    ),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.schedule),
                  label: Text('時間 ${_formatTime(minutes)}'),
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: minutes ~/ 60,
                        minute: minutes % 60,
                      ),
                    );
                    if (picked != null && context.mounted) {
                      updateDialog(
                        () => minutes = picked.hour * 60 + picked.minute,
                      );
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () {
                  final label = name.text.trim();
                  if (label.isEmpty) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('請輸入提醒名稱')));
                    return;
                  }
                  Navigator.pop(
                    context,
                    CareReminder(
                      original?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      label,
                      minutes,
                    ),
                  );
                },
                child: const Text('儲存'),
              ),
            ],
          ),
        ),
      );
      if (edited == null || !mounted) return;
      final current = _settings!;
      if (photo) {
        await _commit(current.copyWith(photoReminder: edited));
        return;
      }
      final items = [
        ...(medication
            ? current.medications
            : meal
            ? current.meals
            : current.moisturizers),
      ];
      if (original == null) {
        items.add(edited);
      } else {
        final index = items.indexWhere((item) => item.id == original.id);
        if (index < 0) return;
        items[index] = edited;
      }
      items.sort((a, b) => a.minutes.compareTo(b.minutes));
      await _commit(
        medication
            ? current.copyWith(medications: items)
            : meal
            ? current.copyWith(meals: items)
            : current.copyWith(moisturizers: items),
      );
    } finally {
      name.dispose();
    }
  }

  Future<void> _removeReminder(
    bool meal,
    CareReminder item, {
    bool medication = false,
  }) async {
    final current = _settings!;
    final items =
        (medication
                ? current.medications
                : meal
                ? current.meals
                : current.moisturizers)
            .where((entry) => entry.id != item.id)
            .toList();
    await _commit(
      medication
          ? current.copyWith(medications: items)
          : meal
          ? current.copyWith(meals: items)
          : current.copyWith(moisturizers: items),
    );
  }

  static String _formatTime(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  Widget _section(String title, List<Widget> children) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  Widget _reminderSection(bool meal, {bool medication = false}) {
    final items = medication
        ? _settings!.medications
        : meal
        ? _settings!.meals
        : _settings!.moisturizers;
    return _section(
      medication
          ? '吃藥、擦藥與其他照護'
          : meal
          ? '用餐時間'
          : '保濕時間',
      [
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('尚未設定時間'),
          ),
        for (final item in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item.name),
            subtitle: Text(_formatTime(item.minutes)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '編輯 ${item.name}',
                  onPressed: _busy
                      ? null
                      : () => _editReminder(
                          meal: meal,
                          original: item,
                          medication: medication,
                        ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: '刪除 ${item.name}',
                  onPressed: _busy
                      ? null
                      : () =>
                            _removeReminder(meal, item, medication: medication),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () => _editReminder(meal: meal, medication: medication),
          icon: const Icon(Icons.add),
          label: Text(
            medication
                ? '新增照護提醒'
                : meal
                ? '新增餐點'
                : '新增保濕時間',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.patientName == null ? '提醒設定' : '${widget.patientName}｜提醒設定',
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _failed
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('讀取設定失敗，原有設定沒有被覆寫。'),
                FilledButton(onPressed: _load, child: const Text('重新讀取')),
              ],
            ),
          )
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('設定儲存在這部裝置上。'),
              const SizedBox(height: 16),
              _notificationPanel(),
              _section('溫度參考門檻', [
                Text(
                  '${(_draftThreshold ?? _settings!.threshold).toStringAsFixed(1)} °C',
                ),
                Slider(
                  value: _draftThreshold ?? _settings!.threshold,
                  min: 30,
                  max: 42,
                  divisions: 120,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _draftThreshold = value),
                  onChangeEnd: _busy
                      ? null
                      : (value) =>
                            _commit(_settings!.copyWith(threshold: value)),
                ),
                const Text('這是自訂參考值；本版尚未啟用超溫通知。'),
              ]),
              _reminderSection(false),
              _reminderSection(true),
              _reminderSection(false, medication: true),
              _section('每日皮膚拍照', [
                Text(
                  _settings!.photoReminder == null
                      ? '尚未設定拍照提醒'
                      : '每天 ${_formatTime(_settings!.photoReminder!.minutes)}',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _editReminder(
                              meal: false,
                              photo: true,
                              original: _settings!.photoReminder,
                            ),
                      child: const Text('設定拍照時間'),
                    ),
                    if (_settings!.photoReminder != null)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _commit(
                                _settings!.copyWith(clearPhoto: true),
                              ),
                        child: const Text('移除拍照提醒'),
                      ),
                  ],
                ),
              ]),
            ],
          ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.store,
    this.temperatureStore,
    this.flareStore,
    this.csvExporter,
    this.foodStore,
    this.notifications,
    this.firebaseSensor,
    this.caregiverMode = false,
  });
  final RecordStore store;
  final TemperatureStore? temperatureStore;
  final FlareStore? flareStore;
  final FlareCsvExporter? csvExporter;
  final FoodStore? foodStore;
  final CareNotifications? notifications;
  final FirebaseSensorSource? firebaseSensor;
  final bool caregiverMode;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '膚溫日誌',
    debugShowCheckedModeBanner: false,
    theme: buildEarthTheme(),
    home: SkinBuddyHome(
      store: store,
      temperatureStore: temperatureStore,
      flareStore: flareStore,
      csvExporter: csvExporter,
      foodStore: foodStore,
      notifications: notifications,
      firebaseSensor: firebaseSensor,
      caregiverMode: caregiverMode,
    ),
  );
}

class SkinBuddyHome extends StatefulWidget {
  const SkinBuddyHome({
    super.key,
    this.profilePrefs,
    this.accountButton,
    this.patientName,
    this.choosePatient,
    required this.store,
    this.temperatureStore,
    this.flareStore,
    this.csvExporter,
    this.foodStore,
    this.notifications,
    this.firebaseSensor,
    this.caregiverMode = false,
  });
  final RecordStore store;
  final TemperatureStore? temperatureStore;
  final FlareStore? flareStore;
  final FlareCsvExporter? csvExporter;
  final FoodStore? foodStore;
  final CareNotifications? notifications;
  final FirebaseSensorSource? firebaseSensor;
  final bool caregiverMode;
  final CarePreferences? profilePrefs;
  final Widget? accountButton;
  final String? patientName;
  final VoidCallback? choosePatient;

  @override
  State<SkinBuddyHome> createState() => _SkinBuddyHomeState();
}

class _SkinBuddyHomeState extends State<SkinBuddyHome>
    with WidgetsBindingObserver {
  // Only the mounted patient may receive native photo and BLE callbacks.
  static _SkinBuddyHomeState? _bridgeOwner;
  final _note = TextEditingController();
  final _scroll = ScrollController();
  List<SkinRecord> _records = [];
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  int _tab = 0;
  double _itch = 0;
  bool _moisturized = false;
  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;
  late final TemperatureStore _temperatureStore;
  List<TemperatureRecord> _temperatures = [];
  bool _loadingTemperatures = true;
  bool _temperatureLoadFailed = false;
  bool _savingTemperature = false;
  FirebaseSensorReading? _firebaseReading;
  Timer? _firebaseTimer;
  bool _fetchingFirebase = false;
  bool _appInForeground = true;
  String? _firebaseError;
  String? _temperatureSaveError;
  late final FlareStore _flareStore;
  List<FlareRecord> _flares = [];
  bool _loadingFlares = true;
  bool _flareLoadFailed = false;
  bool _savingFlare = false;
  bool _exportingFlares = false;
  final _flareFormKey = GlobalKey<FormState>();
  DateTime _flareDate = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _flareTime = TimeOfDay.now();
  final _flareDuration = TextEditingController(text: '30');
  final _flareLocation = TextEditingController();
  final _flareNote = TextEditingController();
  int _flareSeverity = 3;
  String? _flareDateError;
  int _chartDays = 0;
  DateTime? _selectedChartTime;
  final _referenceInput = TextEditingController();
  late final FoodStore _foodStore;
  List<FoodRecord> _foods = [];
  bool _loadingFoods = true;
  bool _foodLoadFailed = false;
  bool _savingFood = false;
  final _foodFormKey = GlobalKey<FormState>();
  DateTime _foodDate = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _foodTime = TimeOfDay.now();
  String _meal = '早餐';
  String? _editingFoodId;
  String? _foodDateError;
  final _foodText = TextEditingController();
  final _foodProvider = TextEditingController();
  final _foodReaction = TextEditingController();
  List<TextEditingController> _foodItems = [];
  String? _foodPhoto;
  String? _foodRecoveredPhoto;
  bool _pickingFoodPhoto = false;
  late final _careLog = CareLog(prefs: widget.profilePrefs);
  String? get _photoOwner => widget.profilePrefs?.photoOwner;
  late final _settingsStore = PreferencesCareSettingsStore(widget.profilePrefs);
  String _sensorMode = 'off';
  final _sensorSite = TextEditingController();
  String? _connectedSite;
  String _bleStatus = '尚未連線。';
  final _nearby = <String, String>{};
  final _bleWatch = TemperatureWatch(maxGap: const Duration(seconds: 12));
  final _cloudWatch = TemperatureWatch(maxGap: const Duration(seconds: 20));
  DateTime? _bleTime;
  double? _bleTemperature;
  String? _temperatureNotice;
  Timer? _bleExpiry;
  bool _deviceBusy = false;
  bool _openingObservation = false;
  bool _readingRecovered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _temperatureStore = widget.temperatureStore ?? MemoryTemperatureStore();
    _load();
    _loadTemperatures();
    _flareStore = widget.flareStore ?? MemoryFlareStore();
    _loadFlares();
    _foodStore = widget.foodStore ?? MemoryFoodStore();
    _loadFoods();
    if (widget.caregiverMode) {
      if (careDeviceAvailable) {
        if (_bridgeOwner != null) unawaited(_disconnectDevice());
        _bridgeOwner = this;
        careDeviceChannel.setMethodCallHandler(_nativeEvent);
      }
      unawaited(_loadCareFeatures());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _firebaseTimer?.cancel();
    _bleExpiry?.cancel();
    if (identical(_bridgeOwner, this)) {
      _bridgeOwner = null;
      careDeviceChannel.setMethodCallHandler(null);
      unawaited(_disconnectDevice());
    }
    _sensorSite.dispose();
    // Log is owned by this home; do not notify after outstanding work finishes.
    _careLog.close();
    for (final item in _foodItems) {
      item.dispose();
    }
    widget.firebaseSensor?.close();
    _foodText.dispose();
    _foodProvider.dispose();
    _foodReaction.dispose();
    _referenceInput.dispose();
    _flareDuration.dispose();
    _flareLocation.dispose();
    _flareNote.dispose();
    _note.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final records = await widget.store.load();
      records.sort((a, b) => b.date.compareTo(a.date));
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
        _fillForm(_date);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  SkinRecord? _recordOn(DateTime date) {
    for (final record in _records) {
      if (record.dateKey == dateLabel(date)) return record;
    }
    return null;
  }

  void _fillForm(DateTime date) {
    _date = DateUtils.dateOnly(date);
    final record = _recordOn(_date);
    _itch = record?.itch.toDouble() ?? 0;
    _moisturized = record?.moisturized ?? false;
    _note.text = record?.note ?? '';
  }

  void _changeTab(int tab) {
    if (_saving ||
        _savingTemperature ||
        _savingFlare ||
        _exportingFlares ||
        _savingFood) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: today.isAfter(_date) ? today : _date,
    );
    if (selected != null && mounted) {
      setState(() => _fillForm(selected));
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || _loadFailed) return;
    FocusScope.of(context).unfocus();
    final record = SkinRecord(
      date: _date,
      itch: _itch.round(),
      moisturized: _moisturized,
      note: _note.text.trim(),
    );
    final next = _records.where((row) => row.dateKey != record.dateKey).toList()
      ..add(record)
      ..sort((a, b) => b.date.compareTo(a.date));
    setState(() => _saving = true);
    try {
      await widget.store.save(next);
      if (!mounted) return;
      setState(() {
        _records = next;
        _saving = false;
        _tab = 2;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已儲存這一天的紀錄')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('儲存失敗，輸入內容已保留，請再試一次。')));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appInForeground = state == AppLifecycleState.resumed;
    if (_appInForeground) {
      _startFirebase();
      if (widget.caregiverMode) {
        unawaited(_syncCareDay());
        unawaited(_recoverPhoto());
      }
    } else {
      _firebaseTimer?.cancel();
      _bleWatch.reset();
      _cloudWatch.reset();
    }
  }

  Future<void> _loadCareFeatures() async {
    await _syncCareDay();
    if (!mounted) return;
    try {
      final mode = await _devicePreference('skin_buddy.temperature_mode');
      final site = await _devicePreference('skin_buddy.temperature_site');
      if (!mounted) return;
      if ((mode == 'firebase' && _photoOwner == null) || mode == 'ble') {
        setState(() => _sensorMode = mode!);
      }
      _sensorSite.text = site ?? '';
      if (_sensorMode == 'firebase') _startFirebase();
    } catch (_) {}
    await _recoverPhoto();
  }

  Future<String?> _devicePreference(String key) async {
    if (_photoOwner != null) return widget.profilePrefs!.getString(key);
    return (await SharedPreferences.getInstance()).getString(key);
  }

  Future<void> _setDevicePreference(String key, String value) async {
    if (_photoOwner != null) return widget.profilePrefs!.setString(key, value);
    await (await SharedPreferences.getInstance()).setString(key, value);
  }

  Future<void> _syncCareDay() async {
    if (!widget.caregiverMode) return;
    try {
      await _careLog.load();
      if (!mounted || !_careLog.loaded) return;
      final settings = await _settingsStore.load();
      if (!mounted) return;
      await _careLog.snapshotToday([
        for (final task in settings.moisturizers)
          CareCheck(
            'moisturizer:${task.id}',
            task.name,
            '保濕',
            task.minutes,
            null,
          ),
        for (final task in settings.medications)
          CareCheck(
            'medication:${task.id}',
            task.name,
            '照護',
            task.minutes,
            null,
          ),
      ], DateTime.now());
    } catch (_) {
      if (mounted) _toast('無法讀取今日照護待辦，請稍後重試。');
    }
  }

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _recoverPhoto() async {
    if (!mounted ||
        !careDeviceAvailable ||
        _readingRecovered ||
        _openingObservation ||
        _pickingFoodPhoto ||
        !_careLog.loaded) {
      return;
    }
    _readingRecovered = true;
    try {
      final result = await careDeviceChannel.invokeMapMethod<String, String>(
        'recoveredPhoto',
        {'owner': _photoOwner},
      );
      final path = result?['path'];
      if (!mounted || path == null) return;
      if (result?['kind'] == 'food') {
        setState(() => _foodRecoveredPhoto = path);
        _changeTab(4);
        _toast('已找回餐點照片，點「使用找回的照片」繼續。');
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_openObservation(recovered: path));
        });
      }
    } on PlatformException {
      if (mounted) _toast('未能取回先前的照片。');
    } on MissingPluginException {
      // The feature also works without Android in widget tests.
    } finally {
      _readingRecovered = false;
    }
  }

  Future<void> _clearRecovered(String path) async {
    if (!careDeviceAvailable) return;
    try {
      await careDeviceChannel.invokeMethod<void>('clearRecoveredPhoto', {
        'path': path,
        'owner': _photoOwner,
      });
    } catch (_) {}
  }

  Future<void> _openObservation({String? recovered}) async {
    if (_openingObservation) return;
    _openingObservation = true;
    try {
      await _careLog.load();
      if (!mounted) return;
      if (!_careLog.loaded) {
        _toast(_careLog.error ?? '無法開啟照護紀錄。');
        return;
      }
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ObservationPage(
            log: _careLog,
            recoveredPhoto: recovered,
            photoOwner: _photoOwner,
            patientName: widget.patientName,
          ),
        ),
      );
      if (recovered != null) await _clearRecovered(recovered);
      if (mounted && saved == true) _toast('已儲存皮膚觀察紀錄');
    } finally {
      _openingObservation = false;
    }
  }

  void _openCalendar({bool calendar = true}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CareCalendarPage(
          log: _careLog,
          snapshot: _syncCareDay,
          showCalendar: calendar,
          patientName: widget.patientName,
          foodsOn: (date) => [
            for (final item in _foods.where(
              (x) => DateUtils.isSameDay(x.time, date),
            ))
              (
                summary:
                    '${timeLabel(item.time)}｜${item.meal}｜${item.food}'
                    '${item.items.isEmpty ? '' : '\n明細：${item.items.join('、')}'}'
                    '\n來源：${item.provider}'
                    '${item.reaction.isEmpty ? '' : '\n飯後反應：${item.reaction}'}',
                photo: item.photo,
              ),
          ],
          temperaturesOn: (date) => _temperatures
              .where((x) => DateUtils.isSameDay(x.time, date))
              .toList(),
          legacyOn: (date) => [
            if (_recordOn(date) case final daily?)
              '原每日紀錄｜保濕：${daily.moisturized ? '已勾選' : '未勾選'}｜搔癢：${daily.itch}/10'
                  '${daily.note.isEmpty ? '' : '｜${daily.note}'}',
          ],
        ),
      ),
    );
  }

  Future<void> _disconnectDevice() async {
    try {
      await careDeviceChannel.invokeMethod<void>('bleDisconnect');
    } catch (_) {}
  }

  Future<void> _setSensorMode(String value) async {
    if (_sensorMode == value || _deviceBusy) return;
    setState(() {
      _sensorMode = value;
      _bleStatus = '尚未連線。';
      _nearby.clear();
      _temperatureNotice = null;
      _bleTime = null;
      _bleTemperature = null;
      _connectedSite = null;
    });
    _bleExpiry?.cancel();
    _bleWatch.reset();
    _cloudWatch.reset();
    _startFirebase();
    if (value != 'ble' && careDeviceAvailable) await _disconnectDevice();
    try {
      await _setDevicePreference('skin_buddy.temperature_mode', value);
    } catch (_) {
      if (mounted) _toast('溫度選配設定未能保存。');
    }
  }

  Future<void> _bleAction(String method, {String? id}) async {
    if (_deviceBusy || _sensorMode != 'ble') return;
    if (!careDeviceAvailable) {
      _toast('請使用實體 Android 手機連線感測裝置。');
      return;
    }
    if (method == 'bleScan' && _sensorSite.text.trim().isEmpty) {
      _toast('請先填寫裝置佩戴的部位。');
      return;
    }
    final site = _sensorSite.text.trim();
    setState(() {
      _deviceBusy = true;
      _bleTime = null;
      _bleTemperature = null;
      _temperatureNotice = null;
      if (method == 'bleScan') _nearby.clear();
      _bleStatus = switch (method) {
        'bleScan' => '正在搜尋裝置…',
        'bleConnect' => '正在連線…',
        _ => '已中斷連線。',
      };
      _connectedSite = method == 'bleConnect' ? site : null;
    });
    _bleExpiry?.cancel();
    _bleWatch.reset();
    try {
      await careDeviceChannel.invokeMethod<void>(
        method,
        id == null ? null : {'id': id},
      );
      if (method == 'bleConnect') {
        await _setDevicePreference('skin_buddy.temperature_site', site);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _connectedSite = null;
          _bleStatus = error is PlatformException
              ? (error.message ?? '藍牙操作失敗。')
              : '無法啟動藍牙。';
        });
      }
    } finally {
      if (mounted) setState(() => _deviceBusy = false);
    }
  }

  Future<Object?> _nativeEvent(MethodCall event) async {
    if (!mounted) return null;
    if (event.method == 'photoRecovered') {
      unawaited(_recoverPhoto());
      return null;
    }
    if (_sensorMode != 'ble') return null;
    switch (event.method) {
      case 'bleFound':
        final data = event.arguments as Map;
        final id = data['id'] as String, name = data['name'] as String;
        if (_nearby[id] != name) setState(() => _nearby[id] = name);
      case 'bleStatus':
        final status = event.arguments as String;
        setState(() {
          _bleStatus = status;
          if (!status.startsWith('已連線')) {
            _connectedSite = null;
            _bleTemperature = null;
          }
        });
        _bleWatch.reset();
      case 'blePacket':
        final site = _connectedSite;
        if (!_appInForeground || site == null) return null;
        final value = parseBleTemperature(event.arguments as String);
        if (value == null) {
          _bleWatch.reset();
          setState(() {
            _bleTemperature = null;
            _bleStatus = '感測器回報異常，目前無可用讀數。';
          });
          return null;
        }
        final now = DateTime.now();
        setState(() {
          _bleTemperature = value;
          _bleTime = now;
          _bleStatus = '已收到感測資料';
        });
        _bleExpiry?.cancel();
        _bleExpiry = Timer(const Duration(seconds: 15), () {
          if (mounted && _sensorMode == 'ble') {
            setState(() {
              _bleTemperature = null;
              _bleStatus = '超過 15 秒未收到資料，請確認連線和裝置。';
            });
          }
        });
        _watchTemperature(_bleWatch, now, value, site);
        unawaited(_saveBleReading(now, value, site));
    }
    return null;
  }

  void _watchTemperature(
    TemperatureWatch watch,
    DateTime time,
    double value,
    String? site,
  ) {
    if (!watch.add(time, value)) return;
    setState(
      () => _temperatureNotice = '${site ?? '追蹤部位'}的溫度持續高於量測基準，請查看皮膚及裝置貼合。',
    );
    final notifications = widget.notifications;
    if (notifications != null) {
      unawaited(
        notifications
            .showTemperatureChange(
              value,
              watch.reference!,
              patient: widget.patientName,
            )
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> _saveBleReading(DateTime time, double value, String site) async {
    if (_savingTemperature || _loadingTemperatures || _temperatureLoadFailed) {
      return;
    }
    final bucket = time.millisecondsSinceEpoch ~/ 60000;
    if (_temperatures.any(
      (record) =>
          record.source == 'ble' &&
          record.site == site &&
          record.time.millisecondsSinceEpoch ~/ 60000 == bucket,
    )) {
      return;
    }
    final cutoff = time.subtract(const Duration(days: 30));
    final next = [
      TemperatureRecord(time: time, celsius: value, source: 'ble', site: site),
      ..._temperatures.where(
        (record) => record.source != 'ble' || !record.time.isBefore(cutoff),
      ),
    ]..sort((a, b) => b.time.compareTo(a.time));
    setState(() => _savingTemperature = true);
    try {
      await _temperatureStore.save(next);
      if (mounted) {
        setState(() {
          _temperatures = next;
          _temperatureSaveError = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _temperatureSaveError = '溫度紀錄保存失敗，之後會重試。');
    } finally {
      if (mounted) setState(() => _savingTemperature = false);
    }
  }

  Future<void> _loadTemperatures() async {
    setState(() {
      _loadingTemperatures = true;
      _temperatureLoadFailed = false;
    });
    try {
      final records = await _temperatureStore.load();
      records.sort((a, b) => b.time.compareTo(a.time));
      if (!mounted) return;
      setState(() {
        _temperatures = records;
        _loadingTemperatures = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingTemperatures = false;
        _temperatureLoadFailed = true;
      });
    }
    if (mounted) _startFirebase();
  }

  void _startFirebase() {
    _firebaseTimer?.cancel();
    if (!_appInForeground ||
        (widget.caregiverMode && _sensorMode != 'firebase') ||
        !(widget.firebaseSensor?.isConfigured ?? false)) {
      return;
    }
    _readFirebase();
    _firebaseTimer = Timer.periodic(
      FirebaseSensorConfig.refreshInterval,
      (_) => _readFirebase(),
    );
  }

  Future<void> _readFirebase() async {
    final source = widget.firebaseSensor;
    if (source == null ||
        !source.isConfigured ||
        _fetchingFirebase ||
        (widget.caregiverMode && _sensorMode != 'firebase') ||
        !_appInForeground) {
      return;
    }
    setState(() => _fetchingFirebase = true);
    try {
      final reading = await source.fetch();
      if (!mounted ||
          !_appInForeground ||
          (widget.caregiverMode && _sensorMode != 'firebase')) {
        return;
      }
      final previousTime = _firebaseReading?.updatedAt;
      if (previousTime != null &&
          reading.updatedAt != null &&
          reading.updatedAt!.isBefore(previousTime)) {
        throw const FirebaseSensorException('Firebase 更新時間倒退，暫時保留上次資料。');
      }
      setState(() {
        _firebaseReading = reading;
        _firebaseError = null;
      });
      final updated = reading.updatedAt;
      if (widget.caregiverMode &&
          updated != null &&
          !reading.isStale(DateTime.now(), const Duration(seconds: 20))) {
        _watchTemperature(_cloudWatch, updated, reading.temperature, null);
      }
      await _saveFirebaseReading(reading);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _firebaseError = error is FirebaseSensorException
            ? error.message
            : '暫時無法讀取 Firebase，稍後會自動重試。',
      );
    } finally {
      if (mounted) setState(() => _fetchingFirebase = false);
    }
  }

  Future<void> _saveFirebaseReading(FirebaseSensorReading reading) async {
    if (_savingTemperature || _loadingTemperatures || _temperatureLoadFailed) {
      return;
    }
    final next = collectFirebaseReading(_temperatures, reading, DateTime.now());
    if (identical(next, _temperatures)) return;
    setState(() => _savingTemperature = true);
    try {
      await _temperatureStore.save(next);
      if (!mounted) return;
      setState(() {
        _temperatures = next;
        _temperatureSaveError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _temperatureSaveError = 'Firebase 已讀取，但本機圖表紀錄儲存失敗，會再重試。',
        );
      }
    } finally {
      if (mounted) setState(() => _savingTemperature = false);
    }
  }

  String _firebaseStatus(DateTime now) {
    if (!(widget.firebaseSensor?.isConfigured ?? false)) {
      return '尚未設定 Firebase 資料庫網址';
    }
    if (_firebaseError != null) return _firebaseError!;
    final reading = _firebaseReading;
    if (reading == null) {
      return _fetchingFirebase ? '正在讀取 Firebase…' : '等待 Firebase 資料';
    }
    if (reading.updatedAt == null) return '已讀取 Firebase，但無法確認量測時間';
    if (reading.isStale(now, FirebaseSensorConfig.staleAfter)) {
      return '感測資料已超過 2 分鐘未更新';
    }
    return 'Firebase 資料已更新';
  }

  Future<void> _loadFlares() async {
    setState(() {
      _loadingFlares = true;
      _flareLoadFailed = false;
    });
    try {
      final records = await _flareStore.load();
      records.sort((a, b) => b.start.compareTo(a.start));
      if (!mounted) return;
      setState(() {
        _flares = records;
        _loadingFlares = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFlares = false;
        _flareLoadFailed = true;
      });
    }
  }

  Future<void> _pickFlareDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _flareDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() {
        _flareDate = selected;
        _flareDateError = null;
      });
    }
  }

  Future<void> _pickFlareTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _flareTime,
    );
    if (selected != null && mounted) {
      setState(() {
        _flareTime = selected;
        _flareDateError = null;
      });
    }
  }

  Future<void> _saveFlare() async {
    if (_savingFlare || _loadingFlares || _flareLoadFailed) return;
    if (!(_flareFormKey.currentState?.validate() ?? false)) return;
    final start = DateTime(
      _flareDate.year,
      _flareDate.month,
      _flareDate.day,
      _flareTime.hour,
      _flareTime.minute,
    );
    if (start.isAfter(DateTime.now())) {
      setState(() => _flareDateError = '開始時間不能晚於目前時間。');
      return;
    }
    FocusScope.of(context).unfocus();
    final record = FlareRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      start: start,
      durationMinutes: int.parse(_flareDuration.text.trim()),
      severity: _flareSeverity,
      location: _flareLocation.text.trim(),
      note: _flareNote.text.trim(),
    );
    final next = [..._flares, record]
      ..sort((a, b) => b.start.compareTo(a.start));
    setState(() {
      _savingFlare = true;
      _flareDateError = null;
    });
    try {
      await _flareStore.save(next);
      if (!mounted) return;
      setState(() {
        _flares = next;
        _savingFlare = false;
        _flareLocation.clear();
        _flareNote.clear();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已儲存發炎紀錄')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingFlare = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('發炎紀錄儲存失敗，輸入內容已保留。')));
    }
  }

  Future<void> _exportFlares(BuildContext buttonContext) async {
    if (_exportingFlares ||
        _loadingFlares ||
        _flareLoadFailed ||
        _flares.isEmpty) {
      return;
    }
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null
        ? const Rect.fromLTWH(0, 0, 1, 1)
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _exportingFlares = true);
    try {
      final exporter = widget.csvExporter ?? shareFlareCsv;
      await exporter(flaresToCsv(_flares), origin);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('無法開啟 CSV 分享選單，請稍後再試。')));
    } finally {
      if (mounted) setState(() => _exportingFlares = false);
    }
  }

  List<Widget> _charts() {
    final now = DateTime.now();
    final from = _chartDays == 0
        ? null
        : DateTime(now.year, now.month, now.day - _chartDays + 1);
    final series = selectTemperatures(_temperatures, from: from);
    final mean = series.isEmpty
        ? null
        : series.fold<double>(0, (sum, record) => sum + record.celsius) /
              series.length;
    final referenceText = _referenceInput.text.trim();
    final reference = double.tryParse(referenceText);
    final referenceValid =
        referenceText.isEmpty ||
        (reference != null &&
            reference.isFinite &&
            reference >= 0 &&
            reference <= 100);
    final ready = !_loadingFlares && !_flareLoadFailed;
    final busy = !ready || _savingFlare;
    final selected = _selectedChartTime == null
        ? null
        : series
              .where((record) => record.time == _selectedChartTime)
              .firstOrNull;
    return [
      const SizedBox(height: 12),
      const Text(
        '溫度趨勢',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: EarthColors.text,
        ),
      ),
      const SizedBox(height: 6),
      const Text('折線圖與發炎事件紀錄'),
      const SizedBox(height: 24),
      _panel([
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in [
              (1, '今日'),
              (7, '7 天'),
              (30, '30 天'),
              (0, '全部'),
            ])
              ChoiceChip(
                key: Key('chart-range-${option.$1}'),
                label: Text(option.$2),
                selected: _chartDays == option.$1,
                onSelected: (_) => setState(() {
                  _chartDays = option.$1;
                  _selectedChartTime = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loadingTemperatures)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_temperatureLoadFailed) ...[
          const Text('暫時無法讀取溫度，請重新讀取。'),
          TextButton(onPressed: _loadTemperatures, child: const Text('重試溫度讀取')),
        ] else if (series.isEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Text('這個時段尚無溫度紀錄。先到「今日」新增一筆吧。'),
          ),
          OutlinedButton(
            onPressed: () => _changeTab(0),
            child: const Text('前往記錄溫度'),
          ),
        ] else ...[
          Text('共 ${series.length} 筆 · 平均 ${mean!.toStringAsFixed(1)} °C'),
          const SizedBox(height: 12),
          Semantics(
            label: '溫度折線圖，共 ${series.length} 筆。點選圖表可查看數值。',
            child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                key: const Key('temperatureChart'),
                onTapDown: (details) {
                  final bounds = chartTimeBounds(series);
                  final fraction =
                      ((details.localPosition.dx - 48) /
                              (constraints.maxWidth - 64))
                          .clamp(0.0, 1.0);
                  final target =
                      bounds.$1 + ((bounds.$2 - bounds.$1) * fraction).round();
                  final nearest = series.reduce(
                    (a, b) =>
                        (a.time.millisecondsSinceEpoch - target).abs() <=
                            (b.time.millisecondsSinceEpoch - target).abs()
                        ? a
                        : b,
                  );
                  setState(() => _selectedChartTime = nearest.time);
                },
                child: SizedBox(
                  height: 290,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: TemperatureChartPainter(
                      records: series,
                      flares: _flareLoadFailed ? [] : _flares,
                      reference: referenceValid ? reference : null,
                      selectedTime: _selectedChartTime,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (series.length == 1) const Text('目前只有 1 筆資料；新增其他時間的紀錄後，就能看見變化。'),
          if (selected != null) ...[
            const SizedBox(height: 8),
            Text(
              '${dateLabel(selected.time)} ${timeLabel(selected.time)}'
              ' · ${selected.celsius.toStringAsFixed(1)} °C',
              key: const Key('selectedChartValue'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const Key('chartReference'),
            controller: _referenceInput,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '自訂參考線（選填）',
              suffixText: '°C',
              hintText: '例如 36.0',
              errorText: referenceValid ? null : '請輸入 0～100 之間的數字。',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          const Text(
            '參考線僅供數值比對，不會依溫度判定發炎。',
            style: TextStyle(fontSize: 12, color: EarthColors.muted),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(
                '● 溫度紀錄（含舊資料）',
                style: TextStyle(color: EarthColors.primary),
              ),
              Text('▌ 自填發炎時段', style: TextStyle(color: EarthColors.clay)),
            ],
          ),
          if (_loadingFlares) const Text('正在讀取事件標記…'),
          if (_flareLoadFailed) const Text('事件標記暫時無法載入。'),
        ],
      ]),
      const SizedBox(height: 24),
      if (_flareLoadFailed) ...[
        _panel([
          const Text('讀取發炎紀錄失敗。重新讀取成功後才能新增，避免覆寫原有資料。'),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('retryFlareLoad'),
            onPressed: _loadFlares,
            child: const Text('重新讀取發炎紀錄'),
          ),
        ]),
        const SizedBox(height: 20),
      ],
      _panel([
        const Row(
          children: [
            Icon(
              Icons.local_fire_department_outlined,
              color: EarthColors.primary,
            ),
            SizedBox(width: 8),
            Text('新增發炎紀錄', style: TextStyle(fontSize: 20)),
          ],
        ),
        const SizedBox(height: 8),
        const Text('請自行填寫觀察到的情況。'),
        const SizedBox(height: 20),
        Form(
          key: _flareFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final dateButton = OutlinedButton.icon(
                    key: const Key('flareDate'),
                    onPressed: busy ? null : _pickFlareDate,
                    icon: const Icon(Icons.calendar_month, size: 18),
                    label: Text('日期：${dateLabel(_flareDate)}'),
                  );
                  final timeButton = OutlinedButton.icon(
                    key: const Key('flareTime'),
                    onPressed: busy ? null : _pickFlareTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text('開始：${_flareTime.format(context)}'),
                  );
                  if (constraints.maxWidth < 420) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        dateButton,
                        const SizedBox(height: 8),
                        timeButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: dateButton),
                      const SizedBox(width: 12),
                      Expanded(child: timeButton),
                    ],
                  );
                },
              ),
              if (_flareDateError != null)
                Text(
                  _flareDateError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('flareDuration'),
                controller: _flareDuration,
                enabled: !busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '持續時長（分鐘）'),
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? '');
                  return minutes == null || minutes < 1 || minutes > 10080
                      ? '請輸入 1～10080 的整數分鐘。'
                      : null;
                },
              ),
              const SizedBox(height: 16),
              Text('嚴重度 1–5（自評）：$_flareSeverity'),
              Slider(
                key: const Key('flareSeverity'),
                value: _flareSeverity.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: _flareSeverity.toString(),
                onChanged: busy
                    ? null
                    : (value) => setState(() => _flareSeverity = value.round()),
              ),
              const Text('1 代表輕微，5 代表自覺最嚴重。'),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('flareLocation'),
                controller: _flareLocation,
                enabled: !busy,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: '部位（選填）',
                  hintText: '例如：手肘內側',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('flareNote'),
                controller: _flareNote,
                enabled: !busy,
                maxLength: 500,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: '備註（選填）',
                  hintText: '搔癢、脫屑、擦藥情形…',
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    key: const Key('saveFlare'),
                    onPressed: busy ? null : _saveFlare,
                    icon: const Icon(Icons.add),
                    label: Text(_savingFlare ? '儲存中…' : '新增'),
                  ),
                  Builder(
                    builder: (buttonContext) => OutlinedButton.icon(
                      key: const Key('exportFlareCsv'),
                      onPressed:
                          !ready ||
                              _flares.isEmpty ||
                              _savingFlare ||
                              _exportingFlares
                          ? null
                          : () => _exportFlares(buttonContext),
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: Text(_exportingFlares ? '開啟分享中…' : '匯出 CSV'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ]),
      const SizedBox(height: 24),
      _panel([
        Text(
          '發炎歷史（${_flares.length}）',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (_loadingFlares)
          const Text('正在讀取發炎紀錄…')
        else if (_flareLoadFailed)
          const Text('暫時無法顯示發炎紀錄。')
        else if (_flares.isEmpty)
          const Text('尚無發炎紀錄。')
        else
          for (final record in _flares) ...[
            ListTile(
              key: Key('flare-history-${record.id}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.local_fire_department_outlined),
              title: Text(
                '${dateLabel(record.start)} ${timeLabel(record.start)}',
              ),
              subtitle: Text(
                [
                  '持續 ${record.durationMinutes} 分鐘 · 嚴重度 ${record.severity}/5',
                  if (record.location.isNotEmpty) '部位：${record.location}',
                  if (record.note.isNotEmpty) record.note,
                ].join('\n'),
              ),
              isThreeLine: true,
            ),
            const Divider(),
          ],
      ]),
    ];
  }

  Future<void> _loadFoods() async {
    setState(() {
      _loadingFoods = true;
      _foodLoadFailed = false;
    });
    try {
      final records = await _foodStore.load();
      records.sort(compareFoodRecords);
      if (!mounted) return;
      setState(() {
        _foods = records;
        _loadingFoods = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFoods = false;
        _foodLoadFailed = true;
      });
    }
  }

  Future<void> _pickFoodDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _foodDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() {
        _foodDate = selected;
        _foodDateError = null;
      });
    }
  }

  Future<void> _pickFoodTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _foodTime,
    );
    if (selected != null && mounted) {
      setState(() {
        _foodTime = selected;
        _foodDateError = null;
      });
    }
  }

  void _editFood(FoodRecord record) {
    if (_savingFood) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _editingFoodId = record.id;
      _foodDate = DateUtils.dateOnly(record.time);
      _foodTime = TimeOfDay.fromDateTime(record.time);
      _meal = record.meal;
      _foodText.text = record.food;
      _foodProvider.text = record.provider;
      _foodReaction.text = record.reaction;
      _replaceFoodItems(record.items);
      _foodPhoto = record.photo;
      _foodDateError = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clearFoodForm() {
    _foodFormKey.currentState?.reset();
    _editingFoodId = null;
    _foodText.clear();
    _foodProvider.clear();
    _foodReaction.clear();
    _replaceFoodItems(const []);
    _foodPhoto = null;
    _foodDateError = null;
  }

  void _replaceFoodItems(List<String> items) {
    final old = _foodItems;
    _foodItems = [for (final item in items) TextEditingController(text: item)];
    _disposeFoodAfterLayout(old);
  }

  void _disposeFoodAfterLayout(List<TextEditingController> old) {
    if (old.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final item in old) {
        item.dispose();
      }
    });
  }

  Future<void> _pickFoodPhoto() async {
    if (_pickingFoodPhoto) return;
    setState(() => _pickingFoodPhoto = true);
    final path = await chooseCarePhoto(context, 'food', owner: _photoOwner);
    if (!mounted) return;
    setState(() {
      if (path != null) _foodPhoto = path;
      _pickingFoodPhoto = false;
    });
  }

  Future<void> _saveFood() async {
    if (_savingFood || _loadingFoods || _foodLoadFailed || _pickingFoodPhoto) {
      return;
    }
    if (!(_foodFormKey.currentState?.validate() ?? false)) return;
    final time = DateTime(
      _foodDate.year,
      _foodDate.month,
      _foodDate.day,
      _foodTime.hour,
      _foodTime.minute,
    );
    if (time.isAfter(DateTime.now())) {
      setState(() => _foodDateError = '用餐時間不能晚於目前時間。');
      return;
    }
    FocusScope.of(context).unfocus();
    final editing = _editingFoodId != null;
    final record = FoodRecord(
      id: _editingFoodId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      time: time,
      meal: _meal,
      food: _foodText.text.trim().isEmpty
          ? _foodItems
                .map((e) => e.text.trim())
                .where((e) => e.isNotEmpty)
                .join('、')
          : _foodText.text.trim(),
      provider: _foodProvider.text.trim(),
      reaction: _foodReaction.text.trim(),
      items: _foodItems
          .map((e) => e.text.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      photo: _foodPhoto,
    );
    final next = upsertFoodRecord(_foods, record);
    setState(() {
      _savingFood = true;
      _foodDateError = null;
    });
    try {
      await _foodStore.save(next);
      if (record.photo != null) unawaited(_clearRecovered(record.photo!));
      if (!mounted) return;
      setState(() {
        _foods = next;
        _savingFood = false;
        _clearFoodForm();
        if (_foodRecoveredPhoto == record.photo) _foodRecoveredPhoto = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(editing ? '已更新飲食紀錄' : '已儲存飲食紀錄')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingFood = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('飲食紀錄儲存失敗，輸入內容已保留。')));
    }
  }

  List<Widget> _foodPage() {
    final busy =
        _loadingFoods || _foodLoadFailed || _savingFood || _pickingFoodPhoto;
    return [
      const SizedBox(height: 12),
      const Text(
        '飲食紀錄',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: EarthColors.text,
        ),
      ),
      const SizedBox(height: 6),
      const Text('記錄每一餐與飯後的觀察。'),
      const SizedBox(height: 24),
      if (_foodLoadFailed) ...[
        _panel([
          const Text('讀取飲食紀錄失敗。重新讀取成功後才能新增，避免覆寫原有資料。'),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('retryFoodLoad'),
            onPressed: _loadFoods,
            child: const Text('重新讀取飲食紀錄'),
          ),
        ]),
        const SizedBox(height: 20),
      ],
      _panel([
        Row(
          children: [
            const Icon(Icons.restaurant_outlined, color: EarthColors.primary),
            const SizedBox(width: 8),
            Text(
              _editingFoodId == null ? '新增紀錄' : '編輯紀錄',
              style: const TextStyle(fontSize: 20),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Form(
          key: _foodFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final dateButton = OutlinedButton.icon(
                    key: const Key('foodDate'),
                    onPressed: busy ? null : _pickFoodDate,
                    icon: const Icon(Icons.calendar_month, size: 18),
                    label: Text('日期：${dateLabel(_foodDate)}'),
                  );
                  final timeButton = OutlinedButton.icon(
                    key: const Key('foodTime'),
                    onPressed: busy ? null : _pickFoodTime,
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text('時間：${_foodTime.format(context)}'),
                  );
                  if (constraints.maxWidth < 420) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        dateButton,
                        const SizedBox(height: 8),
                        timeButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: dateButton),
                      const SizedBox(width: 12),
                      Expanded(child: timeButton),
                    ],
                  );
                },
              ),
              if (_foodDateError != null)
                Text(
                  _foodDateError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              const Text('餐別'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in mealTypes)
                    ChoiceChip(
                      key: Key('meal-$type'),
                      label: Text(type),
                      selected: _meal == type,
                      onSelected: busy
                          ? null
                          : (_) => setState(() => _meal = type),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('foodInput'),
                controller: _foodText,
                enabled: !busy,
                minLines: 2,
                maxLines: 5,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: '吃了什麼',
                  hintText: '例如：鮮奶吐司、蝦仁炒飯',
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) &&
                        !_foodItems.any((item) => item.text.trim().isNotEmpty)
                    ? '請填寫吃了什麼或至少一項餐點明細。'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('foodProvider'),
                controller: _foodProvider,
                enabled: !busy,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: '誰提供的',
                  hintText: '例如：媽媽、學校營養午餐、便利商店',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? '請填寫食物來源或提供者。'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('foodReaction'),
                controller: _foodReaction,
                enabled: !busy,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: '飯後反應（選填）',
                  hintText: '例如：兩小時後手臂發紅',
                ),
              ),
              const SizedBox(height: 16),
              if (widget.caregiverMode) ...[
                for (var i = 0; i < _foodItems.length; ++i)
                  Row(
                    key: ObjectKey(_foodItems[i]),
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _foodItems[i],
                          enabled: !busy,
                          maxLength: 100,
                          decoration: InputDecoration(
                            labelText: '餐點明細 ${i + 1}',
                            hintText: '例如：炒飯、牛奶',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '移除明細',
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: busy
                            ? null
                            : () {
                                setState(
                                  () => _disposeFoodAfterLayout([
                                    _foodItems.removeAt(i),
                                  ]),
                                );
                              },
                      ),
                    ],
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.playlist_add),
                  onPressed: busy || _foodItems.length >= 30
                      ? null
                      : () => setState(
                          () => _foodItems.add(TextEditingController()),
                        ),
                  label: const Text('新增一項餐點明細'),
                ),
                if (_foodRecoveredPhoto != null &&
                    _foodRecoveredPhoto != _foodPhoto)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () =>
                              setState(() => _foodPhoto = _foodRecoveredPhoto),
                    child: const Text('使用找回的照片'),
                  ),
                if (_foodPhoto != null) ...[
                  CarePhoto(_foodPhoto!),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => _foodPhoto = null),
                    child: const Text('移除餐點照片'),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: busy ? null : _pickFoodPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(_foodPhoto == null ? '加入餐點照片' : '更換餐點照片'),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton.icon(
                key: const Key('saveFood'),
                onPressed: busy ? null : _saveFood,
                icon: const Icon(Icons.add),
                label: Text(
                  _savingFood
                      ? '儲存中…'
                      : _editingFoodId == null
                      ? '新增紀錄'
                      : '儲存修改',
                ),
              ),
              if (_editingFoodId != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('cancelFoodEdit'),
                  onPressed: _savingFood
                      ? null
                      : () => setState(() => _clearFoodForm()),
                  child: const Text('取消編輯'),
                ),
              ],
            ],
          ),
        ),
      ]),
      const SizedBox(height: 24),
      _panel([
        Text(
          '歷史紀錄（${_foods.length}）',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (_loadingFoods)
          const Text('正在讀取飲食紀錄…')
        else if (_foodLoadFailed)
          const Text('暫時無法顯示飲食紀錄。')
        else if (_foods.isEmpty)
          const Text('尚無紀錄。')
        else ...[
          const Text('點選紀錄可修改內容或補上飯後反應。'),
          const SizedBox(height: 8),
          for (final record in _foods) ...[
            ListTile(
              key: Key('food-history-${record.id}'),
              contentPadding: EdgeInsets.zero,
              enabled: !_savingFood,
              leading: const Icon(Icons.restaurant_outlined),
              title: Text(
                '${dateLabel(record.time)} ${timeLabel(record.time)} · ${record.meal}',
              ),
              subtitle: Text(
                [
                  record.food,
                  if (record.items.isNotEmpty) '明細：${record.items.join('、')}',
                  '提供者：${record.provider}',
                  if (record.reaction.isNotEmpty) '飯後反應：${record.reaction}',
                ].join('\n'),
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () => _editFood(record),
              isThreeLine: true,
            ),
            if (record.photo case final path?) CarePhoto(path),
            const Divider(),
          ],
        ],
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.patientName != null
        ? AppBar(
            title: OutlinedButton.icon(
              icon: const Icon(Icons.person_outline),
              label: Text(
                '患者：${widget.patientName!} ▾',
                overflow: TextOverflow.ellipsis,
              ),
              onPressed:
                  (_saving ||
                      _savingTemperature ||
                      _savingFlare ||
                      _exportingFlares ||
                      _savingFood ||
                      _pickingFoodPhoto ||
                      _openingObservation ||
                      _deviceBusy)
                  ? null
                  : widget.choosePatient,
            ),
          )
        : (_tab == 0 || _tab == 3 || _tab == 4)
        ? null
        : AppBar(
            title: Text(_tab == 1 ? '每日紀錄' : '歷史紀錄'),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 16),
                child: Chip(label: Text('專題原型')),
              ),
            ],
          ),
    body: DecoratedBox(
      decoration: const BoxDecoration(color: EarthColors.background),
      child: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadFailed
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('讀取紀錄失敗。請重試；原有資料不會被覆寫。'),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: _load, child: const Text('重新讀取')),
                    ],
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: switch (_tab) {
                      0 => _dashboard(),
                      1 => _dailyForm(),
                      3 => _charts(),
                      4 => _foodPage(),
                      _ => _history(),
                    },
                  ),
                ),
              ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: switch (_tab) {
        3 => 1,
        4 => 2,
        1 => 3,
        2 => 4,
        _ => 0,
      },
      onDestinationSelected:
          (_saving ||
              _savingTemperature ||
              _savingFlare ||
              _exportingFlares ||
              _savingFood)
          ? null
          : (index) => _changeTab([0, 3, 4, 1, 2][index]),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.thermostat_outlined),
          label: '今日',
        ),
        NavigationDestination(icon: Icon(Icons.show_chart), label: '圖表'),
        NavigationDestination(
          icon: Icon(Icons.restaurant_outlined),
          label: '飲食',
        ),
        NavigationDestination(icon: Icon(Icons.edit_note), label: '每日紀錄'),
        NavigationDestination(icon: Icon(Icons.history), label: '歷史紀錄'),
      ],
    ),
  );

  Widget _temperatureOptions() => _panel([
    Text('溫度監測（選配）', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 6),
    const Text('不用感測器，也能拍照、記錄飲食和使用提醒。'),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final (value, label) in [
          ('off', '關閉'),
          ('ble', '藍牙裝置'),
          if (_photoOwner == null) ('firebase', 'Firebase 舊來源'),
        ])
          ChoiceChip(
            label: Text(label),
            selected: _sensorMode == value,
            onSelected: _deviceBusy ? null : (_) => _setSensorMode(value),
          ),
      ],
    ),
    if (_sensorMode == 'ble') ...[
      const SizedBox(height: 12),
      TextField(
        controller: _sensorSite,
        enabled: !_deviceBusy && _connectedSite == null,
        maxLength: 50,
        decoration: const InputDecoration(
          labelText: '佩戴部位',
          hintText: '例如：左手肘內側',
        ),
      ),
      Text(_bleStatus),
      if (_bleTemperature case final reading?)
        Text(
          '${reading.toStringAsFixed(1)} °C',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      if (_bleTime case final time?) Text('最後收到資料：${clockLabel(time)}'),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _deviceBusy ? null : () => _bleAction('bleScan'),
            icon: const Icon(Icons.bluetooth_searching),
            label: const Text('搜尋 SkinBuddy 裝置'),
          ),
          if (_connectedSite != null)
            TextButton(
              onPressed: _deviceBusy ? null : () => _bleAction('bleDisconnect'),
              child: const Text('中斷連線'),
            ),
        ],
      ),
      if (_connectedSite == null)
        for (final device in _nearby.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(device.value),
            subtitle: Text(device.key),
            trailing: const Icon(Icons.chevron_right),
            onTap: _deviceBusy
                ? null
                : () => _bleAction('bleConnect', id: device.key),
          ),
    ],
    if (_sensorMode != 'off') ...[
      const SizedBox(height: 8),
      const Text('App 在前景且資料持續更新時，先用 3 分鐘建立本次量測基準。持續升溫才提醒查看；提醒不代表發炎。'),
    ],
  ]);

  List<Widget> _dashboard() {
    final now = DateTime.now();
    final today = _recordOn(now);
    final reading = _firebaseReading;
    final configured = widget.firebaseSensor?.isConfigured ?? false;
    final stale =
        reading?.isStale(now, FirebaseSensorConfig.staleAfter) ?? false;
    final warning =
        _firebaseError != null ||
        stale ||
        (reading != null && reading.updatedAt == null);
    final todayCount = _temperatures
        .where(
          (record) =>
              record.isFirebase && DateUtils.isSameDay(record.time, now),
        )
        .length;
    return [
      const SizedBox(height: 12),
      Text(
        '${dateLabel(now)}  ·  ${timeLabel(now)}',
        style: const TextStyle(color: EarthColors.muted),
      ),
      const SizedBox(height: 4),
      const Text(
        '膚溫日誌',
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: EarthColors.text,
        ),
      ),
      const SizedBox(height: 6),
      const Text('一起記錄皮膚的每一天'),
      const SizedBox(height: 12),
      if (widget.accountButton case final button?)
        Align(alignment: Alignment.centerLeft, child: button),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CareSettingsPage(
                  store: _settingsStore,
                  notifications: widget.notifications ?? CareNotifications(),
                  patientName: widget.patientName,
                  applyReminders:
                      widget.profilePrefs is PatientCarePreferences &&
                          widget.notifications != null
                      ? (_) => _applyProfileReminders(
                          widget.profilePrefs!,
                          widget.notifications!,
                        )
                      : null,
                ),
              ),
            );
            if (mounted && widget.caregiverMode) unawaited(_syncCareDay());
          },
          icon: const Icon(Icons.settings_outlined),
          label: const Text('提醒設定'),
        ),
      ),
      const SizedBox(height: 24),
      if (widget.caregiverMode) ...[
        _panel([
          Text('照護工具', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _openObservation(),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('拍照與皮膚問答'),
              ),
              OutlinedButton.icon(
                onPressed: _openCalendar,
                icon: const Icon(Icons.calendar_month),
                label: const Text('照護日曆'),
              ),
              OutlinedButton.icon(
                onPressed: () => _openCalendar(calendar: false),
                icon: const Icon(Icons.checklist),
                label: const Text('今日照護交接'),
              ),
            ],
          ),
        ]),
        const SizedBox(height: 12),
        _temperatureOptions(),
        if (_temperatureNotice != null) _panel([Text(_temperatureNotice!)]),
        const SizedBox(height: 12),
      ],
      _panel([
        const Row(
          children: [
            Icon(Icons.notifications_none, color: EarthColors.primary),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('照護提醒', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('拍照、保濕、用餐與用藥通知可在「提醒設定」中啟用。'),
                ],
              ),
            ),
          ],
        ),
      ]),
      const SizedBox(height: 20),
      if (!widget.caregiverMode || _sensorMode == 'firebase') ...[
        Container(
          key: const Key('temperatureSummary'),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: EarthColors.summary,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: EarthColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.thermostat_outlined, size: 22),
                  SizedBox(width: 8),
                  Expanded(child: Text('最新皮膚溫度')),
                  Chip(label: Text('Firebase')),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                reading == null
                    ? '-- °C'
                    : '${reading.temperature.toStringAsFixed(1)} °C',
                key: const Key('firebaseTemperature'),
                style: const TextStyle(
                  fontSize: 42,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: EarthColors.text,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _firebaseStatus(now),
                key: const Key('firebaseStatus'),
                style: TextStyle(
                  color: warning ? EarthColors.error : EarthColors.text,
                ),
              ),
              if (_firebaseError != null && reading != null)
                const Text('目前顯示上次成功讀取的數值。'),
              if (reading?.updatedAt != null)
                Text(
                  '資料更新：${dateLabel(reading!.updatedAt!)} ${timeLabel(reading.updatedAt!)}',
                )
              else if (reading != null)
                const Text('裝置未提供 updatedAt，暫不加入圖表紀錄。'),
              if (reading != null)
                Text(
                  'App 讀取：${dateLabel(reading.receivedAt)} ${timeLabel(reading.receivedAt)}',
                ),
              const SizedBox(height: 6),
              Text('今日共 $todayCount 筆 Firebase 溫度紀錄'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('refreshFirebase'),
                onPressed: configured && !_fetchingFirebase
                    ? _readFirebase
                    : null,
                icon: const Icon(Icons.refresh),
                label: Text(_fetchingFirebase ? '讀取中…' : '重新讀取'),
              ),
              if (_fetchingFirebase) const LinearProgressIndicator(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'App 開啟時每 5 秒讀取 Firebase；每分鐘保存一筆有更新時間的新資料供圖表使用。',
          style: TextStyle(fontSize: 12, color: EarthColors.muted),
        ),
      ],
      if (_temperatureSaveError != null) ...[
        const SizedBox(height: 12),
        Text(
          _temperatureSaveError!,
          style: const TextStyle(color: EarthColors.error),
        ),
      ],
      if (_temperatureLoadFailed) ...[
        const SizedBox(height: 20),
        _panel([
          const Text('本機溫度紀錄讀取失敗，暫停新增圖表資料，避免覆寫既有紀錄。'),
          OutlinedButton(
            key: const Key('retryTemperatureLoad'),
            onPressed: _loadTemperatures,
            child: const Text('重新讀取本機紀錄'),
          ),
        ]),
      ],
      const SizedBox(height: 20),
      if (!widget.caregiverMode ||
          _sensorMode != 'off' ||
          _temperatures.isNotEmpty)
        _panel([
          Text('最近紀錄', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_loadingTemperatures)
            const Text('正在讀取溫度紀錄…')
          else if (_temperatureLoadFailed)
            const Text('暫時無法顯示本機紀錄。')
          else if (_temperatures.isEmpty)
            const Text('尚無保存的溫度資料。')
          else ...[
            for (final record in _temperatures.take(10))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.thermostat_outlined),
                title: Text('${record.celsius.toStringAsFixed(1)} °C'),
                subtitle: Text(
                  '${dateLabel(record.time)} ${timeLabel(record.time)} · ${record.sourceLabel}',
                ),
              ),
            if (_temperatures.length > 10)
              Text('顯示最近 10 筆，已儲存共 ${_temperatures.length} 筆。'),
          ],
        ]),
      const SizedBox(height: 20),
      _panel([
        Text('今日照護', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        Text(today == null ? '今天還沒有照護紀錄。' : '搔癢自評 ${today.itch} / 10'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _savingTemperature
              ? null
              : () {
                  setState(() => _fillForm(DateTime.now()));
                  _changeTab(1);
                },
          icon: const Icon(Icons.edit_note),
          label: Text(today == null ? '填寫今日照護' : '編輯今日照護'),
        ),
      ]),
      const SizedBox(height: 16),
      const Text(
        '皮膚溫度僅作紀錄，不會自動判定皮膚發炎。',
        style: TextStyle(fontSize: 12, color: EarthColors.muted),
      ),
    ];
  }

  List<Widget> _dailyForm() => [
    Text('每日紀錄', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 8),
    const Text('每個日期保存一筆，可再次開啟修改。'),
    const SizedBox(height: 20),
    _panel([
      OutlinedButton.icon(
        onPressed: _saving ? null : _pickDate,
        icon: const Icon(Icons.calendar_month),
        label: Text('日期：${dateLabel(_date)}'),
      ),
      const SizedBox(height: 20),
      Text(
        '搔癢自評：${_itch.round()} / 10',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text('0 代表沒有搔癢，10 代表自覺最嚴重。'),
      Slider(
        value: _itch,
        min: 0,
        max: 10,
        divisions: 10,
        label: '${_itch.round()}',
        onChanged: _saving ? null : (value) => setState(() => _itch = value),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('今天有保濕'),
        value: _moisturized,
        onChanged: _saving
            ? null
            : (value) => setState(() => _moisturized = value),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _note,
        enabled: !_saving,
        minLines: 3,
        maxLines: 6,
        maxLength: 500,
        decoration: const InputDecoration(
          labelText: '備註（選填）',
          hintText: '例如：今天的活動或想記下來的變化。',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const Key('saveRecord'),
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save_outlined),
        label: Text(_saving ? '儲存中…' : '儲存紀錄'),
      ),
    ]),
  ];

  List<Widget> _history() => [
    Text('歷史紀錄', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 8),
    Text('共 ${_records.length} 筆，點選紀錄可編輯。'),
    const SizedBox(height: 20),
    if (_records.isEmpty)
      _panel([
        const Icon(Icons.event_note, size: 44),
        const SizedBox(height: 12),
        const Text('還沒有紀錄，先新增第一筆吧。'),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => _changeTab(1), child: const Text('開始記錄')),
      ]),
    for (final record in _records)
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          title: Text(record.dateKey),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              [
                '搔癢自評 ${record.itch} / 10',
                record.moisturized ? '今天有保濕' : '今天未記錄保濕',
                if (record.note.isNotEmpty) record.note,
              ].join('\n'),
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            setState(() => _fillForm(record.date));
            _changeTab(1);
          },
        ),
      ),
  ];

  Widget _panel(List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

(int, int) chartTimeBounds(List<TemperatureRecord> records) {
  final first = records.first.time.millisecondsSinceEpoch;
  final last = records.last.time.millisecondsSinceEpoch;
  if (first == last) return (first - 1800000, last + 1800000);
  return (first, last);
}

class TemperatureChartPainter extends CustomPainter {
  TemperatureChartPainter({
    required this.records,
    required this.flares,
    required this.reference,
    required this.selectedTime,
  });
  final List<TemperatureRecord> records;
  final List<FlareRecord> flares;
  final double? reference;
  final DateTime? selectedTime;

  @override
  void paint(Canvas canvas, Size size) {
    if (records.isEmpty || size.width < 80) return;
    final plot = Rect.fromLTRB(48, 16, size.width - 16, size.height - 48);
    final bounds = chartTimeBounds(records);
    final values = [...records.map((record) => record.celsius), ?reference];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final padding = (high - low) < 1 ? 0.5 : (high - low) * 0.15;
    final minY = low - padding;
    final maxY = high + padding;
    double x(int millis) =>
        plot.left + (millis - bounds.$1) / (bounds.$2 - bounds.$1) * plot.width;
    double y(double value) =>
        plot.bottom - (value - minY) / (maxY - minY) * plot.height;

    void label(String text, Offset position, {bool right = false}) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 10,
            color: EarthColors.muted,
            height: 1.3,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(right ? position.dx - painter.width : position.dx, position.dy),
      );
    }

    void dashed(Offset start, Offset end, Paint paint) {
      final distance = (end - start).distance;
      if (distance == 0) return;
      final unit = (end - start) / distance;
      for (double step = 0; step < distance; step += 9) {
        final stop = step + 5 < distance ? step + 5 : distance;
        canvas.drawLine(start + unit * step, start + unit * stop, paint);
      }
    }

    final grid = Paint()
      ..color = EarthColors.border
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final value = minY + (maxY - minY) * index / 4;
      final posY = y(value);
      dashed(Offset(plot.left, posY), Offset(plot.right, posY), grid);
      label(
        value.toStringAsFixed(2),
        Offset(plot.left - 6, posY - 6),
        right: true,
      );
    }

    canvas.save();
    canvas.clipRect(plot.inflate(1));
    final band = Paint()..color = EarthColors.flareFill;
    for (final event in flares) {
      final start = event.start.millisecondsSinceEpoch;
      final end = event.end.millisecondsSinceEpoch;
      if (end < bounds.$1 || start > bounds.$2) continue;
      final left = x(start).clamp(plot.left, plot.right).toDouble();
      final rawRight = x(end).clamp(plot.left, plot.right).toDouble();
      final right = (rawRight - left) < 2 ? left + 2 : rawRight;
      canvas.drawRect(Rect.fromLTRB(left, plot.top, right, plot.bottom), band);
    }

    if (reference != null) {
      dashed(
        Offset(plot.left, y(reference!)),
        Offset(plot.right, y(reference!)),
        Paint()
          ..color = EarthColors.primary
          ..strokeWidth = 1.2,
      );
    }
    final points = records
        .map(
          (record) =>
              Offset(x(record.time.millisecondsSinceEpoch), y(record.celsius)),
        )
        .toList();
    if (points.length > 1) {
      final line = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        line.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = EarthColors.primary
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke,
      );
    }
    for (var index = 0; index < points.length; index++) {
      final selected = records[index].time == selectedTime;
      if (selected) {
        dashed(
          Offset(points[index].dx, plot.top),
          Offset(points[index].dx, plot.bottom),
          grid,
        );
      }
      // 大量紀錄仍畫折線；只畫抽樣圓點，避免畫面被圓點覆蓋。
      if (points.length <= 100 ||
          selected ||
          index == 0 ||
          index == points.length - 1) {
        canvas.drawCircle(
          points[index],
          selected ? 5 : 3,
          Paint()..color = EarthColors.primary,
        );
      }
    }
    canvas.restore();
    canvas.drawLine(Offset(plot.left, plot.bottom), plot.bottomRight, grid);
    final first = records.first.time;
    final last = records.last.time;
    String stamp(DateTime time) =>
        '${time.month}/${time.day}\n${timeLabel(time)}';
    if (records.length == 1) {
      label(stamp(first), Offset(points.first.dx - 14, plot.bottom + 8));
    } else {
      label(stamp(first), Offset(plot.left, plot.bottom + 8));
      label(stamp(last), Offset(plot.right, plot.bottom + 8), right: true);
    }
  }

  @override
  bool shouldRepaint(covariant TemperatureChartPainter oldDelegate) =>
      records != oldDelegate.records ||
      flares != oldDelegate.flares ||
      reference != oldDelegate.reference ||
      selectedTime != oldDelegate.selectedTime;
}
