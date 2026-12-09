import 'care_lunar_years.dart';
import 'care_solar_terms.dart';

/// A fixed Sunday-first grid including the adjacent months, like a desk calendar.
List<DateTime> careMonthDays(DateTime month) {
  final first = DateTime(month.year, month.month);
  final offset = first.weekday % 7;
  return [
    for (var i = 0; i < 42; ++i)
      DateTime(first.year, first.month, 1 - offset + i),
  ];
}

const _lunarDays = [
  '初一',
  '初二',
  '初三',
  '初四',
  '初五',
  '初六',
  '初七',
  '初八',
  '初九',
  '初十',
  '十一',
  '十二',
  '十三',
  '十四',
  '十五',
  '十六',
  '十七',
  '十八',
  '十九',
  '二十',
  '廿一',
  '廿二',
  '廿三',
  '廿四',
  '廿五',
  '廿六',
  '廿七',
  '廿八',
  '廿九',
  '三十',
];
const _lunarMonths = [
  '正月',
  '二月',
  '三月',
  '四月',
  '五月',
  '六月',
  '七月',
  '八月',
  '九月',
  '十月',
  '冬月',
  '臘月',
];
const _solarTerms = [
  '小寒',
  '大寒',
  '立春',
  '雨水',
  '驚蟄',
  '春分',
  '清明',
  '穀雨',
  '立夏',
  '小滿',
  '芒種',
  '夏至',
  '小暑',
  '大暑',
  '立秋',
  '處暑',
  '白露',
  '秋分',
  '寒露',
  '霜降',
  '立冬',
  '小雪',
  '大雪',
  '冬至',
];

String? careLunarLabel(DateTime day) {
  final date = DateTime.utc(day.year, day.month, day.day);
  var year = day.year;
  var index = year - firstLunarYear;
  if (index < 0 || index >= careLunarYears.length) return null;
  if (date.isBefore(DateTime.utc(year, 1, careLunarYears[index].$1))) {
    index--;
    year--;
  }
  if (index < 0) return null;
  final (newYear, leap, monthMask) = careLunarYears[index];
  var remaining = date.difference(DateTime.utc(year, 1, newYear)).inDays;
  for (var month = 1; month <= (leap == 0 ? 12 : 13); month++) {
    final length = 29 + ((monthMask >> (month - 1)) & 1);
    if (remaining < length) {
      if (remaining > 0) return _lunarDays[remaining];
      final regularMonth = (leap > 0 && month >= leap) ? month - 1 : month;
      return '${month == leap ? '閏' : ''}${_lunarMonths[regularMonth - 1]}';
    }
    remaining -= length;
  }
  return null;
}

String? careCalendarCaption(DateTime day) {
  final days = careSolarTermDays[day.year];
  final index = (day.month - 1) * 2;
  if (days != null) {
    if (day.day == days[index]) return _solarTerms[index];
    if (day.day == days[index + 1]) return _solarTerms[index + 1];
  }
  return careLunarLabel(day);
}
