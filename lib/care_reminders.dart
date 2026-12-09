import 'package:timezone/timezone.dart' as tz;

class CareReminder {
  const CareReminder(this.id, this.name, this.minutes);
  final String id;
  final String name;
  final int minutes;

  Map<String, Object> toJson() => {'id': id, 'name': name, 'minutes': minutes};

  factory CareReminder.fromJson(Object? value) {
    final map = value as Map<String, dynamic>;
    final id = map['id'] as String;
    final name = map['name'] as String;
    final minutes = map['minutes'] as int;
    if (id.isEmpty || name.trim().isEmpty || minutes < 0 || minutes >= 1440) {
      throw const FormatException('無效的提醒時間');
    }
    return CareReminder(id, name, minutes);
  }
}

class CareSettings {
  const CareSettings(
    this.threshold,
    this.moisturizers,
    this.meals, {
    this.remindersEnabled = false,
    this.photoReminder,
    this.medications = const [],
  });
  final double threshold;
  final bool remindersEnabled;
  final List<CareReminder> moisturizers;
  final List<CareReminder> meals;
  final CareReminder? photoReminder;
  final List<CareReminder> medications;

  CareSettings copyWith({
    double? threshold,
    List<CareReminder>? moisturizers,
    List<CareReminder>? meals,
    bool? remindersEnabled,
    CareReminder? photoReminder,
    bool clearPhoto = false,
    List<CareReminder>? medications,
  }) => CareSettings(
    threshold ?? this.threshold,
    moisturizers ?? this.moisturizers,
    meals ?? this.meals,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    photoReminder: clearPhoto ? null : photoReminder ?? this.photoReminder,
    medications: medications ?? this.medications,
  );

  static const defaults = CareSettings(
    36,
    [
      CareReminder('m1', '保濕', 480),
      CareReminder('m2', '保濕', 840),
      CareReminder('m3', '保濕', 1260),
    ],
    [
      CareReminder('f1', '早餐', 480),
      CareReminder('f2', '午餐', 720),
      CareReminder('f3', '晚餐', 1110),
    ],
  );

  Map<String, Object> toJson() => {
    'threshold': threshold,
    'remindersEnabled': remindersEnabled,
    'moisturizers': moisturizers.map((item) => item.toJson()).toList(),
    'meals': meals.map((item) => item.toJson()).toList(),
    if (photoReminder != null) 'photoReminder': photoReminder!.toJson(),
    'medications': medications.map((item) => item.toJson()).toList(),
  };

  factory CareSettings.fromJson(Object? value) {
    final map = value as Map<String, dynamic>;
    final threshold = (map['threshold'] as num).toDouble();
    if (!threshold.isFinite || threshold < 30 || threshold > 42) {
      throw const FormatException('無效的溫度門檻');
    }
    return CareSettings(
      threshold,
      (map['moisturizers'] as List).map(CareReminder.fromJson).toList(),
      (map['meals'] as List).map(CareReminder.fromJson).toList(),
      remindersEnabled: map['remindersEnabled'] as bool? ?? false,
      photoReminder: map['photoReminder'] == null
          ? null
          : CareReminder.fromJson(map['photoReminder']),
      medications: (map['medications'] as List? ?? const [])
          .map(CareReminder.fromJson)
          .toList(),
    );
  }
}

// Calendar arithmetic keeps the intended wall-clock time across DST changes.
tz.TZDateTime nextReminderTime(tz.TZDateTime now, int minutes) {
  if (minutes < 0 || minutes >= 1440) throw RangeError.range(minutes, 0, 1439);
  var next = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    minutes ~/ 60,
    minutes % 60,
  );
  if (!next.isAfter(now)) {
    next = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      minutes ~/ 60,
      minutes % 60,
    );
  }
  return next;
}

class DailyReminderPlan {
  const DailyReminderPlan(this.id, this.title, this.body, this.minutes);
  final int id;
  final String title;
  final String body;
  final int minutes;
}

List<DailyReminderPlan> makeFamilyReminderPlan(
  List<({String name, CareSettings settings})> patients,
) {
  final result = <DailyReminderPlan>[];
  for (final patient in patients) {
    for (final item in makeReminderPlan(patient.settings)) {
      if (result.length == 100) throw StateError('同一部手機最多安排 100 個提醒。');
      result.add(
        DailyReminderPlan(
          20000 + result.length,
          '${patient.name}｜${item.title}',
          item.body,
          item.minutes,
        ),
      );
    }
  }
  return result;
}

List<DailyReminderPlan> makeReminderPlan(CareSettings settings) {
  if (!settings.remindersEnabled) return [];
  final count =
      settings.moisturizers.length +
      settings.meals.length +
      settings.medications.length +
      (settings.photoReminder == null ? 0 : 1);
  if (count > 100) throw StateError('最多支援 100 個提醒時間。');
  var id = 20000;
  return [
    for (final reminder in settings.moisturizers)
      DailyReminderPlan(
        id++,
        '保濕提醒',
        '${reminder.name}時間到了，記得照顧肌膚。',
        reminder.minutes,
      ),
    for (final reminder in settings.meals)
      DailyReminderPlan(
        id++,
        '飲食紀錄提醒',
        '${reminder.name}時間到了，記得記錄餐點與飯後反應。',
        reminder.minutes,
      ),
    for (final reminder in settings.medications)
      DailyReminderPlan(
        id++,
        '照護提醒',
        '請確認並記錄：${reminder.name}',
        reminder.minutes,
      ),
    if (settings.photoReminder case final reminder?)
      DailyReminderPlan(
        id++,
        '皮膚拍照提醒',
        '請用相近的光線、距離和角度拍攝相同部位，並完成觀察問答。',
        reminder.minutes,
      ),
  ];
}
