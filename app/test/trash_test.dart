import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yixia/features/trash_page.dart';
import 'package:yixia/domain/autofill.dart';
import 'package:yixia/localization.dart';
import 'package:yixia/security/failure.dart';
import 'package:yixia/services/backup_service.dart';

import 'support/test_vault.dart';
import 'auth_widget_test.dart' show mountVault;

void main() {
  testWidgets('library entry opens trash and restoring returns a normal item', (
    tester,
  ) async {
    final fixture = await mountVault(tester, page: 'library');
    final repo = fixture.controller.repository!;
    final item = repo.items.first;
    repo.delete(item.id);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(copy.trashTitle));
    await tester.pumpAndSettle();
    expect(find.byType(TrashPage), findsOneWidget);
    expect(find.text(item.title), findsOneWidget);
    await tester.tap(find.text(copy.trashRestore));
    await tester.pumpAndSettle();
    expect(repo.trashItems, isEmpty);
    expect(repo.items.any((i) => i.title == item.title), isTrue);
    await tester.pumpWidget(const SizedBox());
  });
  test(
    'delete retains encrypted body and history but hides all active access',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      var repo = fixture.controller.repository!;
      final item = repo.items.first;
      repo.save(item.copy(title: 'FICTIONAL trash record'));
      final current = repo.byId(item.id);
      repo.delete(item.id);
      final tombstones = repo.snapshot().deleted;
      expect(
        tombstones[item.id]['hash'],
        recordFingerprint(repo.crypto, current),
      );
      expect(repo.items.any((i) => i.id == item.id), isFalse);
      expect(
        autofillCandidates(
          repo.items,
          roles: const {'password'},
          package: 'test.fictional',
          domain: '',
          associations: repo.autofillAssociations,
        ).any((candidate) => candidate.item.id == item.id),
        isFalse,
      );
      expect(repo.search('FICTIONAL trash record'), isEmpty);
      expect(() => repo.byId(item.id), throwsStateError);
      expect(repo.history(item.id), isEmpty);
      expect(repo.trashItems.single.id, item.id);
      expect(repo.snapshot().settings.containsKey('trash'), isFalse);
      expect(repo.snapshot().items.any((i) => i.id == item.id), isFalse);
      expect(repo.snapshot().histories.containsKey(item.id), isFalse);
      await fixture.restart();
      repo = fixture.controller.repository!;
      expect(repo.trashItems.single.fields, current.fields);
      final restored = repo.restoreTrash(item.id);
      expect(restored.id, isNot(item.id));
      expect(restored.fields, current.fields);
      expect(repo.history(restored.id).length, 2);
      expect(repo.trashItems, isEmpty);
      expect(repo.snapshot().deleted, tombstones);
      final merged = mergeSnapshots(
        repo.crypto,
        repo.snapshot(),
        VaultSnapshot(
          items: const [],
          histories: const {},
          deleted: tombstones,
        ),
      );
      repo.applySnapshot(merged.snapshot, expectedGeneration: repo.generation);
      expect(repo.byId(restored.id).fields, current.fields);
      await fixture.restart();
      expect(
        fixture.controller.repository!.byId(restored.id).fields,
        current.fields,
      );
    },
  );

  test('permanent single and empty remove bodies and histories, retaining tombstones', () async {
    final fixture = await makeTestVault();
    addTearDown(fixture.dispose);
    var repo = fixture.controller.repository!;
    final ids = repo.items.take(2).map((i) => i.id).toList();
    for (final id in ids) {
      repo.delete(id);
    }
    final tombstones = repo.snapshot().deleted;
    repo.permanentlyDelete(ids.first);
    expect(repo.trashItems.single.id, ids.last);
    repo.emptyTrash();
    expect(repo.trashItems, isEmpty);
    expect(repo.snapshot().deleted, tombstones);
    await fixture.restart();
    repo = fixture.controller.repository!;
    expect(repo.trashItems, isEmpty);
    for (final id in ids) {
      expect(repo.history(id), isEmpty);
      expect(() => repo.restoreTrash(id), throwsA(isA<VaultFailure>()));
    }
    expect(repo.snapshot().deleted, tombstones);
  });

  test(
    'purge uses deletion time and exact 30-day boundary; unlock purges expired',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      var repo = fixture.controller.repository!;
      final ids = repo.items.take(2).map((i) => i.id).toList();
      repo.delete(ids.first);
      final deletedAt = repo.deletedAt(ids.first);
      repo.purgeExpiredTrash(
        now: deletedAt
            .add(const Duration(days: 30))
            .subtract(const Duration(microseconds: 1)),
      );
      expect(repo.trashItems.length, 1);
      repo.purgeExpiredTrash(now: deletedAt.add(const Duration(days: 30)));
      expect(repo.trashItems, isEmpty);
      repo.delete(ids.last);
      repo.updateSettings({
        'trash': {
          ids.last: DateTime.now()
              .toUtc()
              .subtract(const Duration(days: 31))
              .toIso8601String(),
        },
      });
      await fixture.restart();
      repo = fixture.controller.repository!;
      expect(repo.trashItems, isEmpty);
      expect(repo.snapshot().deleted.keys, containsAll(ids));
    },
  );

  test(
    'sync tombstone retains local body in trash and never uploads trash',
    () async {
      final fixture = await makeTestVault();
      addTearDown(fixture.dispose);
      final repo = fixture.controller.repository!;
      final ids = repo.items.take(2).map((i) => i.id).toList();
      repo.delete(ids.first);
      final current = repo.byId(ids.last);
      final remote = VaultSnapshot(
        items: const [],
        histories: const {},
        deleted: {
          current.id: {
            'hash': recordFingerprint(repo.crypto, current),
            'at': DateTime.now().toUtc().toIso8601String(),
          },
        },
      );
      final plan = mergeSnapshots(repo.crypto, repo.snapshot(), remote);
      repo.applySnapshot(plan.snapshot, expectedGeneration: repo.generation);
      expect(repo.trashItems.map((i) => i.id), containsAll(ids));
      expect(repo.snapshot().items.map((i) => i.id), isNot(contains(ids.last)));
      expect(repo.snapshot().settings.containsKey('trash'), isFalse);
      expect(repo.snapshot().deleted.keys, containsAll(ids));
    },
  );

  testWidgets(
    'trash lists deleted records and supports restore, permanent single and empty',
    (tester) async {
      final fixture = (await tester.runAsync(() => makeTestVault()))!;
      addTearDown(fixture.dispose);
      final repo = fixture.controller.repository!;
      final ids = repo.items.take(3).map((i) => i.id).toList();
      for (final id in ids) {
        repo.delete(id);
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: TrashPage(vault: repo)),
          ),
        ),
      );
      expect(find.text(copy.trashRestore), findsNWidgets(3));
      await tester.tap(find.text(copy.trashRestore).first);
      await tester.pumpAndSettle();
      expect(repo.trashItems.length, 2);
      await tester.tap(find.text(copy.trashDeleteForever).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(copy.trashDeleteForever).last);
      await tester.pumpAndSettle();
      expect(repo.trashItems.length, 1);
      await tester.tap(find.text(copy.trashEmptyAction));
      await tester.pumpAndSettle();
      await tester.tap(find.text(copy.trashEmptyAction).last);
      await tester.pumpAndSettle();
      expect(repo.trashItems, isEmpty);
      expect(find.text(copy.trashEmptyMessage), findsOneWidget);
    },
  );
}
