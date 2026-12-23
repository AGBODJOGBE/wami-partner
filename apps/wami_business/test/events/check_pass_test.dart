import 'package:flutter_test/flutter_test.dart';
import 'package:wami_business/features/events/domain/entities/event.dart';
import 'package:wami_business/features/events/domain/usecases/events_usecases.dart';

void main() {
  final list = EntryList(
    eventId: 'ev-1',
    downloadedAt: DateTime(2026, 12, 31, 19),
    passes: const {
      'P0001': EntryPass(code: 'P0001', eventId: 'ev-1', holder: 'Afi D.', category: 'Standard'),
      'P0002': EntryPass(code: 'P0002', eventId: 'ev-1', holder: 'Kevin D.', category: 'VIP', usedAt: '20 h 14'),
      'P0003': EntryPass(code: 'P0003', eventId: 'ev-1', holder: 'Sena B.', category: 'Standard', refunded: true),
      'S0001': EntryPass(code: 'S0001', eventId: 'ev-2', holder: 'Joël A.', category: 'Standard'),
    },
  );

  test('un pass valide entre une seule fois (RG-40)', () {
    expect(CheckPass.check(list, 'p0001', {}).verdict, EntryVerdict.valid);
    expect(CheckPass.check(list, 'P0001', {'P0001'}).verdict, EntryVerdict.alreadyUsed);
  });

  test('déjà utilisé, remboursé, autre événement, inconnu', () {
    expect(CheckPass.check(list, 'P0002', {}).verdict, EntryVerdict.alreadyUsed);
    expect(CheckPass.check(list, 'P0003', {}).verdict, EntryVerdict.refunded);
    expect(CheckPass.check(list, 'S0001', {}).verdict, EntryVerdict.otherEvent);
    expect(CheckPass.check(list, 'X9999', {}).verdict, EntryVerdict.unknown);
  });
}
