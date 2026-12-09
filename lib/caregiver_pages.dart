import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'care_log.dart';
import 'care_month_calendar.dart';
import 'photo_reference.dart';
import 'temperature_record.dart';

const careDeviceChannel = MethodChannel('skin_buddy/care_device');
bool get careDeviceAvailable =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<String?> chooseCarePhoto(
  BuildContext context,
  String kind, {
  String? owner,
}) async {
  if (!careDeviceAvailable) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('請使用 Android 手機或模擬器加入照片。')));
    return null;
  }
  final camera = await showModalBottomSheet<bool>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('拍攝照片'),
            onTap: () => Navigator.pop(sheet, true),
          ),
          ListTile(
            leading: const Icon(Icons.photo_outlined),
            title: const Text('從相簿選擇'),
            onTap: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    ),
  );
  if (camera == null || !context.mounted) return null;
  try {
    return await careDeviceChannel.invokeMethod<String>('pickPhoto', {
      'camera': camera,
      'kind': kind,
      'owner': owner,
    });
  } catch (error) {
    if (context.mounted) {
      final message = error is PlatformException ? error.message : null;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message ?? '無法加入照片，請重試。')));
    }
    return null;
  }
}

class CarePhoto extends StatelessWidget {
  const CarePhoto(this.path, {super.key, this.height = 156});
  final String path;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (PhotoReference.unavailable(path)) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('這部手機沒有這張照片，仍可查看文字紀錄。'),
      );
    }
    return Semantics(
      button: true,
      label: '檢視紀錄照片',
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialog) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: InteractiveViewer(child: _image(null))),
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('關閉'),
                ),
              ],
            ),
          ),
        ),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: _image(540),
        ),
      ),
    );
  }

  Widget _image(int? width) => kIsWeb
      ? const Center(child: Text('請在 Android 查看照片'))
      : Image.file(
          File(path),
          cacheWidth: width,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Center(child: Text('照片無法讀取')),
        );
}

class ObservationPage extends StatefulWidget {
  const ObservationPage({
    super.key,
    required this.log,
    this.initialSite,
    this.recoveredPhoto,
    this.photoOwner,
    this.patientName,
  });
  final CareLog log;
  final String? initialSite, recoveredPhoto, photoOwner;
  final String? patientName;

  @override
  State<ObservationPage> createState() => _ObservationPageState();
}

class _ObservationPageState extends State<ObservationPage> {
  late final _site = TextEditingController(text: _startingSite());
  final _note = TextEditingController();
  final _answers = List<String?>.filled(4, null);
  final _time = DateTime.now();
  // Only restore an unfinished capture, never a photo from a saved entry.
  late String? _photo = widget.recoveredPhoto;
  String? _scratch;
  String? _itch;
  String? _error;
  bool _busy = false;

  SkinObservation? get _previous =>
      previousObservation(widget.log.observations, _site.text, _time);

  String _startingSite() {
    final initial = widget.initialSite?.trim();
    if (initial != null && initial.isNotEmpty) return initial;
    SkinObservation? latest;
    for (final observation in widget.log.observations) {
      if (latest == null || observation.time.isAfter(latest.time)) {
        latest = observation;
      }
    }
    return latest?.site ?? '';
  }

  @override
  void dispose() {
    _site.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _picture() async {
    setState(() => _busy = true);
    final path = await chooseCarePhoto(
      context,
      'skin',
      owner: widget.photoOwner,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (path != null) {
        _photo = path;
        _answers.fillRange(0, _answers.length, null);
      }
    });
  }

  Future<void> _save() async {
    final previous = _previous;
    final site = _site.text.trim();
    final photo = _photo;
    if (site.isEmpty ||
        photo == null ||
        (previous != null && _answers.contains(null)) ||
        _scratch == null ||
        _itch == null) {
      setState(() => _error = '請填寫部位、加入照片並完成問題。看不清楚或不能回答時，請選無法判斷或無法確認。');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.log.add(
        SkinObservation(
          id: _time.microsecondsSinceEpoch.toString(),
          time: _time,
          site: site,
          photo: photo,
          previousId: previous?.id,
          answers: [
            for (final value in _answers) previous == null ? '?' : value!,
          ],
          scratch: _scratch!,
          itch: int.tryParse(_itch!),
          note: _note.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '儲存失敗，請重試。輸入內容已保留。';
        });
      }
    }
  }

  Widget _question(
    String label,
    List<(String, String)> choices,
    String? value,
    ValueChanged<String> select,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(label),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (key, text) in choices)
            ChoiceChip(
              label: Text(text),
              selected: value == key,
              onSelected: _busy ? null : (_) => setState(() => select(key)),
            ),
        ],
      ),
    ],
  );

  Widget _photoComparison(SkinObservation? previous) {
    const previewHeight = 136.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('上次照片', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: previewHeight,
                child: previous == null
                    ? Card.outlined(
                        margin: EdgeInsets.zero,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              _site.text.trim().isEmpty
                                  ? '填寫部位後顯示'
                                  : '此部位還沒有前次照片',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: CarePhoto(previous.photo, height: previewHeight),
                      ),
              ),
              if (previous != null) ...[
                const SizedBox(height: 6),
                Text(
                  '${dayKey(previous.time)} ${clockLabel(previous.time)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('本次照片', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_photo case final current?)
                CarePhoto(current, height: previewHeight)
              else
                SizedBox(
                  height: previewHeight,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _picture,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_a_photo_outlined),
                        SizedBox(height: 6),
                        Text('新增照片', textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              if (_photo != null)
                TextButton(
                  onPressed: _busy ? null : _picture,
                  child: const Text('更換本次照片'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    final sites = widget.log.observations.map((row) => row.site).toSet();
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.patientName == null
                ? '拍照與皮膚問答'
                : '${widget.patientName}｜拍照與皮膚問答',
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('請用相近光線、距離和角度，拍攝同一個部位。'),
            const SizedBox(height: 12),
            TextField(
              controller: _site,
              maxLength: 50,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: '追蹤部位',
                hintText: '例如：左手肘內側',
              ),
              onChanged: (_) => setState(() => _answers.fillRange(0, 4, null)),
            ),
            if (sites.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  for (final site in sites)
                    ChoiceChip(
                      label: Text(site),
                      selected: _site.text == site,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _site.text = site;
                              _answers.fillRange(0, 4, null);
                            }),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            _photoComparison(previous),
            if (previous != null)
              for (var i = 0; i < observationQuestions.length; ++i)
                _question(
                  observationQuestions[i],
                  const [
                    ('-1', '−1 較不明顯'),
                    ('0', '0 差不多'),
                    ('1', '+1 更明顯'),
                    ('?', '無法判斷'),
                  ],
                  _answers[i],
                  (value) => _answers[i] = value,
                ),
            _question(
              '照護者觀察：今天抓撓是否比平常多？',
              const [('是', '是'), ('否', '否'), ('無法確認', '無法確認')],
              _scratch,
              (value) => _scratch = value,
            ),
            _question(
              '患者自述：過去 24 小時，最癢時有多癢？',
              [
                ('0', '0 不癢'),
                for (var i = 1; i <= 10; i++) ('$i', '$i'),
                ('?', '患者無法回答'),
              ],
              _itch,
              (value) => _itch = value,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              enabled: !_busy,
              maxLength: 400,
              decoration: const InputDecoration(labelText: '補充說明（選填）'),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? '處理中…' : '儲存皮膚觀察'),
            ),
          ],
        ),
      ),
    );
  }
}

typedef FoodDayEntry = ({String summary, String? photo});

class CareCalendarPage extends StatefulWidget {
  const CareCalendarPage({
    super.key,
    required this.log,
    required this.snapshot,
    required this.foodsOn,
    required this.temperaturesOn,
    required this.legacyOn,
    this.initialDate,
    this.showCalendar = true,
    this.patientName,
  });
  final CareLog log;
  final Future<void> Function() snapshot;
  final List<FoodDayEntry> Function(DateTime) foodsOn;
  final List<TemperatureRecord> Function(DateTime) temperaturesOn;
  final List<String> Function(DateTime) legacyOn;
  final DateTime? initialDate;
  final bool showCalendar;
  final String? patientName;

  @override
  State<CareCalendarPage> createState() => _CareCalendarPageState();
}

class _CareCalendarPageState extends State<CareCalendarPage>
    with WidgetsBindingObserver {
  late var _date = DateUtils.dateOnly(widget.initialDate ?? DateTime.now());
  String? _error;
  bool _busy = false;
  final _shareButton = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      await widget.log.load();
      if (widget.log.loaded) await widget.snapshot();
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = '照護待辦讀取失敗，請重試。');
    }
  }

  Future<void> _mark(CareCheck check, bool value) async {
    final date = _date;
    setState(() => _busy = true);
    try {
      final by = value ? await _taskName(check) : '';
      if (by == null || !mounted) return;
      await widget.log.mark(date, check.id, value, by: by);
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = '無法儲存勾選結果，請重試。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _taskName(CareCheck check) {
    var name = '';
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('確認已執行'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.patientName case final patient?) Text(patient),
            Text(check.label),
            TextFormField(
              maxLength: 24,
              onChanged: (value) => name = value,
              decoration: const InputDecoration(labelText: '照護者暱稱（可留白）'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, name),
            child: const Text('確認勾選'),
          ),
        ],
      ),
    );
  }

  Future<void> _editHandoff() async {
    final date = _date, previous = widget.log.handoff(_date);
    var note = previous?.note ?? '', by = previous?.by ?? '';
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('編輯交接備註｜${dayKey(date)}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.patientName case final patient?) Text(patient),
              TextFormField(
                initialValue: note,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(labelText: '要提醒下一位照護者的事'),
                onChanged: (value) => note = value,
              ),
              TextFormField(
                initialValue: by,
                maxLength: 24,
                decoration: const InputDecoration(labelText: '留註者暱稱（可留白）'),
                onChanged: (value) => by = value,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          if (previous != null)
            TextButton(
              onPressed: () {
                note = '';
                Navigator.pop(dialog, true);
              },
              child: const Text('清除備註'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('儲存'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.log.saveHandoff(date, note, by);
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = '交接備註未能儲存，請重試。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _obsText(SkinObservation item) =>
      '${clockLabel(item.time)}｜${item.site}｜${item.summary}\n'
      '抓撓比平常多：${item.scratch}｜自述搔癢：${item.itch ?? '患者無法回答'}'
      '${item.note.isEmpty ? '' : '\n備註：${item.note}'}';

  String _checkText(CareCheck task) => task.completedAt == null
      ? '${task.label}｜尚未確認'
      : '${task.label}｜${_checkedText(task)}';

  String _checkedText(CareCheck task) =>
      '已確認 ${clockLabel(task.completedAt!)}'
      '${task.completedBy == null ? '' : ' · ${task.completedBy}'}';

  Future<void> _share(
    List<SkinObservation> obs,
    List<CareCheck> checks,
    List<FoodDayEntry> food,
    List<TemperatureRecord> temperatures,
    List<String> legacy,
  ) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('分享當日照護紀錄'),
        content: const Text('將分享本日摘要、前後皮膚照片和餐點照片。請只分享給你信任的接收者。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('繼續分享'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    final photos = <String, String>{};
    for (var i = 0; i < obs.length; i++) {
      final item = obs[i];
      final previous = _previous(item);
      if (previous != null) {
        photos[previous.photo] = '皮膚${i + 1}_前次_${dayKey(previous.time)}';
      }
      photos[item.photo] = '皮膚${i + 1}_本次_${dayKey(item.time)}';
    }
    for (var i = 0; i < food.length; i++) {
      final path = food[i].photo;
      if (path != null) photos[path] = '餐點${i + 1}';
    }
    final text = [
      'Skin Buddy｜${dayKey(_date)}',
      if (widget.patientName case final patient?) '患者：$patient',
      '照護觀察紀錄，供就診參考。',
      '',
      '皮膚觀察',
      ...obs.map(_obsText),
      '',
      '飲食',
      ...food.map((item) => item.summary),
      '',
      '照護執行確認',
      ...checks.map(_checkText),
      ...legacy,
      '',
      '溫度記錄（選配）',
      if (temperatures.isEmpty)
        '當日沒有溫度資料'
      else
        for (final source in temperatures.map((x) => x.sourceLabel).toSet())
          _temperatureSummary(
            temperatures.where((x) => x.sourceLabel == source).toList(),
          ),
    ].join('\n');
    try {
      final box = _shareButton.currentContext?.findRenderObject();
      final present = [
        for (final path in photos.keys)
          if (!PhotoReference.unavailable(path) && await File(path).exists())
            path,
      ];
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Skin Buddy ${dayKey(_date)}',
          files: present.isEmpty
              ? null
              : [for (final path in present) XFile(path)],
          fileNameOverrides: present.isEmpty
              ? null
              : [
                  for (final path in present)
                    '${photos[path]}${path.substring(path.lastIndexOf('.'))}',
                ],
          sharePositionOrigin: box is RenderBox && box.attached
              ? box.localToGlobal(Offset.zero) & box.size
              : null,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('分享失敗，請重試。')));
      }
    }
  }

  SkinObservation? _previous(SkinObservation item) =>
      widget.log.observations.where((x) => x.id == item.previousId).firstOrNull;

  Widget _section(String name, List<Widget> body) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...body,
        ],
      ),
    ),
  );

  Widget _handoffCard(
    List<SkinObservation> observations,
    List<CareCheck> checks, {
    required bool today,
    required int foodCount,
    required int temperatureCount,
  }) {
    final note = widget.log.handoff(_date);
    return _section('照護交接卡', [
      Text([?widget.patientName, dayKey(_date)].join('｜')),
      const Divider(),
      const Text('皮膚觀察與搔癢'),
      if (observations.isEmpty) const Text('這天尚未留下照片問答。'),
      for (final item in observations) ...[
        Text(_obsText(item)),
        OutlinedButton.icon(
          onPressed: () => _showComparison(item),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(_previous(item) == null ? '查看本次照片' : '查看前後照片'),
        ),
      ],
      const Divider(),
      const Text('照護確認'),
      if (checks.isEmpty) Text(today ? '尚無保濕、吃藥或擦藥待辦。' : '這天沒有勾選清單紀錄。'),
      for (final task in checks)
        if (today)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(task.label),
            subtitle: Text(
              task.completedAt == null ? '尚未確認' : _checkedText(task),
            ),
            value: task.completedAt != null,
            onChanged: _busy ? null : (value) => _mark(task, value ?? false),
          )
        else
          Text(_checkText(task)),
      Text('當日飲食 $foodCount 筆・溫度紀錄 $temperatureCount 筆'),
      const Divider(),
      const Text('交接備註'),
      Text(note?.note ?? '尚無交接備註。'),
      if (note != null)
        Text(
          '${note.by.isEmpty ? '' : '${note.by} · '}${dayKey(note.at)} ${clockLabel(note.at)} 更新',
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: _busy || !widget.log.loaded ? null : _editHandoff,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('編輯交接備註'),
        ),
      ),
    ]);
  }

  void _showComparison(SkinObservation item) {
    final previous = _previous(item);
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(item.site),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(child: _photoComparison(item, previous)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }

  Widget _photoComparison(SkinObservation item, SkinObservation? previous) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (previous != null)
            Expanded(
              child: Column(
                children: [
                  Text('前次 ${dayKey(previous.time)}'),
                  CarePhoto(previous.photo),
                ],
              ),
            ),
          Expanded(
            child: Column(children: [const Text('本次'), CarePhoto(item.photo)]),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.log,
    builder: (context, _) {
      final obs = widget.log.observations
          .where((x) => dayKey(x.time) == dayKey(_date))
          .toList();
      final checks = widget.log.checks(_date);
      final food = widget.foodsOn(_date);
      final temperatures = widget.temperaturesOn(_date)
        ..sort((a, b) => a.time.compareTo(b.time));
      final legacy = widget.legacyOn(_date);
      final today = DateUtils.isSameDay(_date, DateTime.now());
      return Scaffold(
        appBar: AppBar(title: Text(widget.showCalendar ? '照護日曆' : '今日照護交接')),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (widget.showCalendar)
              CareMonthCalendar(
                selected: _date,
                today: DateTime.now(),
                hasEntry: (date) =>
                    widget.log.observations.any(
                      (item) => DateUtils.isSameDay(item.time, date),
                    ) ||
                    widget.log
                        .checks(date)
                        .any((task) => task.completedAt != null) ||
                    widget.foodsOn(date).isNotEmpty ||
                    widget.log.handoff(date) != null ||
                    widget.legacyOn(date).isNotEmpty,
                onSelected: (date) => setState(() => _date = date),
              ),
            Text(
              dayKey(_date),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (_error != null || widget.log.error != null) ...[
              Text(_error ?? widget.log.error!),
              OutlinedButton(onPressed: _refresh, child: const Text('重新讀取')),
            ] else if (!widget.log.loaded)
              const LinearProgressIndicator(),
            if (widget.log.loaded)
              _handoffCard(
                obs,
                checks,
                today: today,
                foodCount: food.length,
                temperatureCount: temperatures.length,
              ),
            if (legacy.isNotEmpty)
              _section('每日自評', [for (final line in legacy) Text(line)]),
            if (widget.showCalendar) ...[
              _section('皮膚觀察', [
                if (obs.isEmpty) const Text('這天沒有照片問答紀錄。'),
                for (final item in obs) ...[
                  Text(_obsText(item)),
                  _photoComparison(item, _previous(item)),
                  const Divider(),
                ],
              ]),
              _section('同期溫度趨勢', [
                if (temperatures.isEmpty)
                  const Text('當日沒有溫度資料。仍可查看照片、飲食和照護紀錄。'),
                for (final source
                    in temperatures.map((x) => x.sourceLabel).toSet())
                  _TemperaturePlot(
                    temperatures.where((x) => x.sourceLabel == source).toList(),
                  ),
              ]),
              _section('當日飲食', [
                if (food.isEmpty) const Text('這天沒有飲食紀錄。'),
                for (final item in food) ...[
                  Text(item.summary),
                  if (item.photo case final path?) CarePhoto(path),
                  const Divider(),
                ],
              ]),
              OutlinedButton.icon(
                key: _shareButton,
                onPressed: widget.log.loaded
                    ? () => _share(obs, checks, food, temperatures, legacy)
                    : null,
                icon: const Icon(Icons.share_outlined),
                label: const Text('分享當日紀錄給醫師'),
              ),
            ],
          ],
        ),
      );
    },
  );
}

String _temperatureSummary(List<TemperatureRecord> records) {
  final values = records.map((r) => r.celsius).toList()..sort();
  return '${records.first.sourceLabel}｜${clockLabel(records.first.time)}–${clockLabel(records.last.time)}'
      '｜${values.first.toStringAsFixed(1)}–${values.last.toStringAsFixed(1)} °C｜${records.length} 筆';
}

class _TemperaturePlot extends StatelessWidget {
  const _TemperaturePlot(this.records);
  final List<TemperatureRecord> records;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(_temperatureSummary(records)),
      if (records.length > 1)
        SizedBox(
          height: 84,
          width: double.infinity,
          child: CustomPaint(
            painter: _Trend(records, Theme.of(context).colorScheme.primary),
          ),
        ),
    ],
  );
}

class _Trend extends CustomPainter {
  const _Trend(this.points, this.color);
  final List<TemperatureRecord> points;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((x) => x.celsius).toList()..sort();
    final min = values.first - .25, max = values.last + .25;
    final start = points.first.time.millisecondsSinceEpoch;
    final span = (points.last.time.millisecondsSinceEpoch - start).clamp(
      1,
      86400000,
    );
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    Offset? previous;
    TemperatureRecord? last;
    for (final point in points) {
      final pos = Offset(
        4 +
            (size.width - 8) *
                (point.time.millisecondsSinceEpoch - start) /
                span,
        size.height -
            4 -
            (size.height - 8) * (point.celsius - min) / (max - min),
      );
      if (previous != null &&
          point.time.difference(last!.time) <= const Duration(minutes: 5)) {
        canvas.drawLine(previous, pos, line);
      } else {
        canvas.drawCircle(pos, 2, line);
      }
      previous = pos;
      last = point;
    }
  }

  @override
  bool shouldRepaint(_Trend oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}
