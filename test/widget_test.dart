import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skin_buddy/main.dart';

class MemoryStore implements RecordStore {
  List<SkinRecord> records = [];
  bool failSave = false;
  bool failLoad = false;

  @override
  Future<List<SkinRecord>> load() async {
    if (failLoad) throw StateError('load failed');
    return [...records];
  }

  @override
  Future<void> save(List<SkinRecord> next) async {
    if (failSave) throw StateError('save failed');
    records = [...next];
  }
}

Future<void> openForm(WidgetTester tester) async {
  await tester.tap(find.text('每日紀錄'));
  await tester.pumpAndSettle();
}

Future<void> saveForm(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('saveRecord')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('saveRecord')));
  await tester.pumpAndSettle();
}


void main() {
  testWidgets('save, edit the same date, and reload without a duplicate', (
    tester,
  ) async {
    final store = MemoryStore();
    await tester.pumpWidget(MyApp(store: store));
    await tester.pumpAndSettle();
    await openForm(tester);
    await tester.enterText(find.byType(TextField), '第一次紀錄');
    await saveForm(tester);
    expect(store.records, hasLength(1));
    expect(find.textContaining('第一次紀錄'), findsOneWidget);

    await tester.tap(find.textContaining('第一次紀錄'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '已修改');
    await saveForm(tester);
    expect(store.records, hasLength(1));
    expect(store.records.single.note, '已修改');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MyApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('歷史紀錄'));
    await tester.pumpAndSettle();
    expect(find.textContaining('已修改'), findsOneWidget);
  });

  testWidgets('save failure retains form input and does not report success', (
    tester,
  ) async {
    final store = MemoryStore()..failSave = true;
    await tester.pumpWidget(MyApp(store: store));
    await tester.pumpAndSettle();
    await openForm(tester);
    await tester.enterText(find.byType(TextField), '不要遺失這段文字');
    await saveForm(tester);
    expect(store.records, isEmpty);
    expect(find.text('不要遺失這段文字'), findsOneWidget);
    expect(find.textContaining('儲存失敗'), findsOneWidget);
    expect(find.text('已儲存這一天的紀錄'), findsNothing);
  });

  testWidgets('read failure blocks writes until retry succeeds', (
    tester,
  ) async {
    final store = MemoryStore()..failLoad = true;
    await tester.pumpWidget(MyApp(store: store));
    await tester.pumpAndSettle();
    expect(find.textContaining('讀取紀錄失敗'), findsOneWidget);
    expect(find.byKey(const Key('saveRecord')), findsNothing);
    store.failLoad = false;
    await tester.tap(find.text('重新讀取'));
    await tester.pumpAndSettle();
    expect(find.text('一起記錄皮膚的每一天'), findsOneWidget);
  });
}
