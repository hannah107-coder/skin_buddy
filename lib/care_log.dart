import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'care_preferences.dart';

const observationFields = ['顏色', '腫起或凸點', '抓痕', '皮膚增厚'];
const observationQuestions = [
  '跟上次相比，這一塊皮膚的顏色變化有沒有更明顯？不只看紅色，也留意和平常膚色的差異。',
  '跟上次相比，有沒有更腫，或出現更多小凸點？如果照片看不清楚，請以現場觀察為主。',
  '跟上次相比，有沒有出現新的抓痕，或原有抓痕變多？',
  '跟上次相比，這一塊的皮膚看起來有沒有更厚，或皮膚紋路更明顯？',
];

String dayKey(DateTime time) =>
    '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

String clockLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String changeLabel(String value) => switch (value) {
  '-1' => '較不明顯',
  '0' => '差不多',
  '1' => '更明顯',
  _ => '無法判斷',
};

class SkinObservation {
  const SkinObservation({
    required this.id,
    required this.time,
    required this.site,
    required this.photo,
    this.previousId,
    required this.answers,
    required this.scratch,
    this.itch,
    this.note = '',
  });
  final String id, site, photo, scratch, note;
  final DateTime time;
  final String? previousId;
  final List<String> answers;
  final int? itch;

  String get summary => previousId == null
      ? '首張照片（比較基準）'
      : [
          for (var i = 0; i < observationFields.length; i++)
            '${observationFields[i]}：${changeLabel(answers[i])}',
        ].join('、');

  Map<String, Object?> toJson() => {
    'id': id,
    'time': time.toUtc().toIso8601String(),
    'site': site,
    'photo': photo,
    'previousId': previousId,
    'answers': answers,
    'scratch': scratch,
    'itch': itch,
    'note': note,
  };

  factory SkinObservation.fromJson(Map<String, dynamic> row) {
    final answers = (row['answers'] as List).cast<String>();
    final itch = row['itch'] as int?;
    final scratch = row['scratch'] as String;
    if (answers.length != 4 ||
        answers.any((a) => !const ['-1', '0', '1', '?'].contains(a)) ||
        (itch != null && (itch < 0 || itch > 10)) ||
        !const ['是', '否', '無法確認'].contains(scratch)) {
      throw const FormatException('皮膚觀察格式錯誤');
    }
    return SkinObservation(
      id: row['id'] as String,
      time: DateTime.parse(row['time'] as String).toLocal(),
      site: row['site'] as String,
      photo: row['photo'] as String,
      previousId: row['previousId'] as String?,
      answers: answers,
      scratch: scratch,
      itch: itch,
      note: row['note'] as String,
    );
  }
}

SkinObservation? previousObservation(
  Iterable<SkinObservation> records,
  String site,
  DateTime before,
) {
  final matching =
      records
          .where((row) => row.site == site.trim() && row.time.isBefore(before))
          .toList()
        ..sort((a, b) => b.time.compareTo(a.time));
  return matching.firstOrNull;
}

class CareCheck {
  const CareCheck(
    this.id,
    this.name,
    this.kind,
    this.minutes,
    this.completedAt, {
    this.completedBy,
  });
  final String id, name, kind;
  final int minutes;
  final DateTime? completedAt;
  final String? completedBy;
  String get label =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')} $name';
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    'minutes': minutes,
    'completedAt': completedAt?.toUtc().toIso8601String(),
    if (completedBy != null) 'completedBy': completedBy,
  };
  factory CareCheck.fromJson(Map<String, dynamic> row) => CareCheck(
    row['id'] as String,
    row['name'] as String,
    row['kind'] as String,
    row['minutes'] as int,
    DateTime.tryParse(row['completedAt'] as String? ?? '')?.toLocal(),
    completedBy: row['completedBy'] as String?,
  );
}

class CareHandoff {
  const CareHandoff(this.note, this.by, this.at);
  final String note, by;
  final DateTime at;

  Map<String, String> toJson() => {
    'note': note,
    'by': by,
    'at': at.toUtc().toIso8601String(),
  };

  factory CareHandoff.fromJson(Map<String, dynamic> row) => CareHandoff(
    row['note'] as String,
    row['by'] as String,
    DateTime.parse(row['at'] as String).toLocal(),
  );
}

/// Observations and dated task snapshots in the active local profile.
class CareLog extends ChangeNotifier {
  CareLog({CarePreferences? prefs}) : _preferences = prefs ?? CarePreferences();
  final CarePreferences _preferences;
  static const _key = CareKeys.log;
  List<SkinObservation> _observations = [];
  Map<String, List<CareCheck>> _checks = {};
  Map<String, CareHandoff> _handoffs = {};
  CareHandoff? handoff(DateTime date) => _handoffs[dayKey(date)];
  List<SkinObservation> get observations => List.unmodifiable(_observations);
  List<CareCheck> checks(DateTime date) =>
      List.unmodifiable(_checks[dayKey(date)] ?? []);
  Future<void> _tail = Future.value();
  bool get loaded => _loaded;
  bool _loaded = false;
  bool _closed = false;
  String? error;

  void close() {
    _closed = true;
    dispose();
  }

  void _changed() {
    if (!_closed) notifyListeners();
  }

  Future<void> _queue(Future<void> Function() f) {
    final next = _tail.then((_) => f());
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> load() => _queue(() async {
    if (_loaded) return;
    try {
      final raw = await _preferences.getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final observations = (data['observations'] as List)
            .cast<Map<String, dynamic>>()
            .map(SkinObservation.fromJson)
            .toList();
        final checks = (data['checks'] as Map<String, dynamic>).map(
          (key, rows) => MapEntry(
            key,
            (rows as List)
                .cast<Map<String, dynamic>>()
                .map(CareCheck.fromJson)
                .toList(),
          ),
        );
        final handoffs = (data['handoffs'] as Map<String, dynamic>? ?? {}).map(
          (day, row) =>
              MapEntry(day, CareHandoff.fromJson(row as Map<String, dynamic>)),
        );
        _observations = observations;
        _checks = checks;
        _handoffs = handoffs;
      }
      _loaded = true;
      error = null;
    } catch (_) {
      error = '無法讀取照護紀錄，請重試。原有資料不會被覆寫。';
    }
    _changed();
  });

  Future<void> _save(
    List<SkinObservation> observations,
    Map<String, List<CareCheck>> checks, {
    Map<String, CareHandoff>? handoffs,
  }) async {
    if (!_loaded) throw StateError('照護紀錄尚未讀取');
    await _preferences.setString(
      _key,
      jsonEncode({
        'observations': observations.map((x) => x.toJson()).toList(),
        'checks': checks.map(
          (key, rows) => MapEntry(key, rows.map((x) => x.toJson()).toList()),
        ),
        'handoffs': (handoffs ?? _handoffs).map(
          (key, entry) => MapEntry(key, entry.toJson()),
        ),
      }),
    );
    _observations = observations;
    _checks = checks;
    _handoffs = handoffs ?? _handoffs;
    _changed();
  }

  Future<void> add(SkinObservation row) => _queue(
    () => _save([
      row,
      ..._observations.where((entry) => entry.id != row.id),
    ], _checks),
  );

  Future<void> snapshotToday(List<CareCheck> plan, DateTime date) =>
      _queue(() async {
        if (dayKey(date) != dayKey(DateTime.now())) return;
        final old = checks(date);
        final merged = [
          for (final task in plan)
            old
                    .where(
                      (item) => item.id == task.id && item.completedAt != null,
                    )
                    .firstOrNull ??
                task,
          ...old.where(
            (oldTask) =>
                oldTask.completedAt != null &&
                !plan.any((task) => task.id == oldTask.id),
          ),
        ]..sort((a, b) => a.minutes.compareTo(b.minutes));
        if (listEquals(
          old.map((x) => jsonEncode(x.toJson())).toList(),
          merged.map((x) => jsonEncode(x.toJson())).toList(),
        )) {
          return;
        }
        await _save(_observations, {..._checks, dayKey(date): merged});
      });

  Future<void> saveHandoff(DateTime date, String note, String by) =>
      _queue(() async {
        final cleanNote = note.trim(), cleanBy = by.trim();
        if (cleanNote.runes.length > 500 || cleanBy.runes.length > 24) {
          throw const FormatException('Handoff entry too long');
        }
        final next = {..._handoffs};
        final day = dayKey(date);
        if (cleanNote.isEmpty) {
          next.remove(day);
        } else {
          next[day] = CareHandoff(cleanNote, cleanBy, DateTime.now());
        }
        await _save(_observations, _checks, handoffs: next);
      });

  Future<void> mark(DateTime date, String id, bool done, {String? by}) =>
      _queue(() async {
        final now = DateTime.now();
        if (dayKey(date) != dayKey(now)) return;
        final label = by?.trim() ?? '';
        if (label.runes.length > 24) {
          throw const FormatException('Caregiver name too long');
        }
        final next = [
          for (final task in checks(date))
            if (task.id == id)
              CareCheck(
                task.id,
                task.name,
                task.kind,
                task.minutes,
                done ? now : null,
                completedBy: done && label.isNotEmpty ? label : null,
              )
            else
              task,
        ];
        await _save(_observations, {..._checks, dayKey(date): next});
      });
}
