import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MyApp(
      store: PreferencesRecordStore(),
      temperatureStore: PreferencesTemperatureStore(),
    ),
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
  final SharedPreferencesAsync preferences = SharedPreferencesAsync();
  static const key = 'skin_buddy.prototype.records.v1';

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
class TemperatureRecord {
  const TemperatureRecord({required this.time, required this.celsius});
  final DateTime time;
  final double celsius;

  Map<String, Object> toJson() => {
    'time': time.toIso8601String(),
    'celsius': celsius,
  };

  factory TemperatureRecord.fromJson(Map<String, dynamic> json) {
    final value = (json['celsius'] as num).toDouble();
    if (!value.isFinite || value < 0 || value > 100) {
      throw const FormatException('溫度紀錄格式不正確。');
    }
    return TemperatureRecord(
      time: DateTime.parse(json['time'] as String).toLocal(),
      celsius: value,
    );
  }
}

abstract class TemperatureStore {
  Future<List<TemperatureRecord>> load();
  Future<void> save(List<TemperatureRecord> records);
}

class PreferencesTemperatureStore implements TemperatureStore {
  final SharedPreferencesAsync preferences = SharedPreferencesAsync();
  static const key = 'skin_buddy.prototype.temperatures.v1';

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

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.store, this.temperatureStore});
  final RecordStore store;
  final TemperatureStore? temperatureStore;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '膚溫日誌',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB65C49)),
      scaffoldBackgroundColor: const Color(0xFFFFF8F0),
      cardTheme: CardThemeData(
        color: const Color(0xFFFFFDFA),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFEAD8C9)),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFFFFFDFA),
        indicatorColor: Color(0xFFF5E1D8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB65C49),
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 48),
        ),
      ),
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Color(0xFFFFFDFA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
    ),
    home: SkinBuddyHome(store: store, temperatureStore: temperatureStore),
  );
}

class SkinBuddyHome extends StatefulWidget {
  const SkinBuddyHome({super.key, required this.store, this.temperatureStore});
  final RecordStore store;
  final TemperatureStore? temperatureStore;

  @override
  State<SkinBuddyHome> createState() => _SkinBuddyHomeState();
}

class _SkinBuddyHomeState extends State<SkinBuddyHome> {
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
  final _temperatureInput = TextEditingController();
  late final TemperatureStore _temperatureStore;
  List<TemperatureRecord> _temperatures = [];
  bool _loadingTemperatures = true;
  bool _temperatureLoadFailed = false;
  bool _savingTemperature = false;
  String? _temperatureError;
  int _sourceIndex = 0;

  @override
  void initState() {
    super.initState();
    _temperatureStore = widget.temperatureStore ?? MemoryTemperatureStore();
    _load();
    _loadTemperatures();
  }

  @override
  void dispose() {
    _temperatureInput.dispose();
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
    if (_saving || _savingTemperature) return;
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已儲存這一天的紀錄')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('儲存失敗，輸入內容已保留，請再試一次。')));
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
  }

  Future<void> _saveTemperature() async {
    if (_savingTemperature || _loadingTemperatures || _temperatureLoadFailed) {
      return;
    }
    final value = double.tryParse(_temperatureInput.text.trim());
    if (value == null || !value.isFinite || value < 0 || value > 100) {
      setState(() => _temperatureError = '請輸入 0～100 之間的溫度數字。');
      return;
    }
    FocusScope.of(context).unfocus();
    final next = [
      TemperatureRecord(time: DateTime.now(), celsius: value),
      ..._temperatures,
    ];
    setState(() {
      _savingTemperature = true;
      _temperatureError = null;
    });
    try {
      await _temperatureStore.save(next);
      if (!mounted) return;
      setState(() {
        _temperatures = next;
        _savingTemperature = false;
        _sourceIndex = 0;
        _temperatureInput.clear();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已儲存手動溫度紀錄')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingTemperature = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('溫度儲存失敗，輸入內容已保留。')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _tab == 0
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
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFEDDD), Color(0xFFFFF9F1), Color(0xFFEDF8EE)],
        ),
      ),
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
                      _ => _history(),
                    },
                  ),
                ),
              ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (_saving || _savingTemperature)
          ? null
          : _changeTab,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.thermostat_outlined),
          label: '今日',
        ),
        NavigationDestination(icon: Icon(Icons.edit_note), label: '每日紀錄'),
        NavigationDestination(icon: Icon(Icons.history), label: '歷史紀錄'),
      ],
    ),
  );

  List<Widget> _dashboard() {
    final now = DateTime.now();
    final today = _recordOn(now);
    final demo = _sourceIndex == 1;
    final latest = _temperatures.isEmpty ? null : _temperatures.first;
    final todayCount = _temperatures
        .where((record) => DateUtils.isSameDay(record.time, now))
        .length;
    final latestValue = demo ? 33.2 : latest?.celsius;
    final temperatureAvailable =
        !_loadingTemperatures && !_temperatureLoadFailed;
    return [
      const SizedBox(height: 12),
      Text(
        '${dateLabel(now)}  ·  ${timeLabel(now)}',
        style: const TextStyle(color: Color(0xFF856B5D)),
      ),
      const SizedBox(height: 4),
      const Text(
        '膚溫日誌',
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: Color(0xFF44291F),
        ),
      ),
      const SizedBox(height: 6),
      const Text('一起記錄皮膚的每一天'),
      const SizedBox(height: 24),
      _panel([
        const Row(
          children: [
            Icon(Icons.notifications_none, color: Color(0xFFB65C49)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('照護提醒', style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('手機通知尚未啟用，目前不會在背景發送提醒。'),
                ],
              ),
            ),
          ],
        ),
      ]),
      const SizedBox(height: 20),
      Container(
        key: const Key('temperatureSummary'),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFEAD8C9)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFDFC5), Color(0xFFF9F2D9), Color(0xFFCFF2E6)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.thermostat_outlined, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text(demo ? '示範皮膚溫度' : '最新皮膚溫度')),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              _loadingTemperatures
                  ? '讀取中…'
                  : _temperatureLoadFailed
                  ? '-- °C'
                  : '${latestValue?.toStringAsFixed(1) ?? '--'} °C',
              style: const TextStyle(
                fontSize: 42,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF44291F),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _temperatureLoadFailed
                  ? '溫度紀錄尚未成功讀取'
                  : demo
                  ? '示範資料 · 非實際測量 · 不會存入紀錄'
                  : latest == null
                  ? '尚無資料，先記一筆吧'
                  : '手動輸入 · ${dateLabel(latest.time)} ${timeLabel(latest.time)}',
            ),
            const SizedBox(height: 4),
            Text('今日共 $todayCount 筆手動溫度紀錄'),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (_temperatureLoadFailed) ...[
        _panel([
          const Text('讀取溫度失敗。重新讀取成功後才能新增，避免覆寫原有資料。'),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('retryTemperatureLoad'),
            onPressed: _loadTemperatures,
            child: const Text('重新讀取溫度'),
          ),
        ]),
        const SizedBox(height: 20),
      ],
      _panel([
        const Text('手動記錄溫度', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        TextField(
          key: const Key('temperatureInput'),
          controller: _temperatureInput,
          enabled: temperatureAvailable && !_savingTemperature,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '例如 36.2',
            suffixText: '°C',
            errorText: _temperatureError,
          ),
          onChanged: (_) {
            if (_temperatureError != null) {
              setState(() => _temperatureError = null);
            }
          },
          onSubmitted: (_) => _saveTemperature(),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            key: const Key('saveTemperature'),
            onPressed: temperatureAvailable && !_savingTemperature
                ? _saveTemperature
                : null,
            icon: const Icon(Icons.add, size: 20),
            label: Text(_savingTemperature ? '儲存中…' : '記錄'),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '請記錄實際量測值；這裡不會自動判斷發燒或皮膚發炎。',
          style: TextStyle(fontSize: 12, color: Color(0xFF856B5D)),
        ),
      ]),
      const SizedBox(height: 20),
      _panel([
        Text('感測器資料來源', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        const Text('先用手動紀錄；模擬模式只供畫面展示。'),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _sourceChip(0, '關閉', Icons.power_settings_new),
            _sourceChip(1, '模擬', Icons.sensors),
            _sourceChip(2, '藍牙', Icons.bluetooth),
            _sourceChip(3, 'API', Icons.cloud_outlined),
            _sourceChip(4, 'Firebase', Icons.local_fire_department_outlined),
          ],
        ),
        const SizedBox(height: 16),
        _sourceDetails(),
      ]),
      const SizedBox(height: 20),
      _panel([
        Row(
          children: [
            const Icon(Icons.show_chart, color: Color(0xFFB65C49)),
            const SizedBox(width: 8),
            Text('最近紀錄', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
        const SizedBox(height: 16),
        if (_loadingTemperatures)
          const Text('正在讀取溫度紀錄…')
        else if (_temperatureLoadFailed)
          const Text('暫時無法顯示紀錄，請先重新讀取。')
        else if (_temperatures.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('還沒有任何溫度紀錄。'),
          )
        else ...[
          for (final record in _temperatures.take(10))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.thermostat_outlined),
              title: Text('${record.celsius.toStringAsFixed(1)} °C'),
              subtitle: Text(
                '${dateLabel(record.time)} ${timeLabel(record.time)} · 手動輸入',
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
        '專題原型 · 請先使用虛構資料測試。',
        style: TextStyle(fontSize: 12, color: Color(0xFF856B5D)),
      ),
    ];
  }

  Widget _sourceChip(int index, String label, IconData icon) => ChoiceChip(
    key: Key('source-$index'),
    avatar: Icon(icon, size: 18),
    label: Text(label),
    selected: _sourceIndex == index,
    selectedColor: const Color(0xFFF6E4DC),
    onSelected: _savingTemperature
        ? null
        : (_) => setState(() => _sourceIndex = index),
  );

  Widget _sourceDetails() {
    final text = switch (_sourceIndex) {
      0 => '自動感測已關閉，仍可手動記錄溫度。',
      1 => '示範溫度 33.2 °C、相對濕度 58 %RH。兩者都是固定示範數值，不會儲存。',
      2 => '藍牙尚未串接，尚未收到裝置資料。',
      3 => 'API 尚未串接，尚未收到外部資料。',
      _ => 'Firebase 尚未串接，尚未讀取雲端資料。',
    };
    return Container(
      key: const Key('sourceStatus'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EDE1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          if (_sourceIndex == 4) ...[
            const SizedBox(height: 12),
            const Text('預計讀取的資料節點：temperature'),
            const SizedBox(height: 6),
            const Text('此處選擇來源不會改動你的 Firebase 權限或資料。'),
          ],
        ],
      ),
    );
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
