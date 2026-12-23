import 'package:flutter_test/flutter_test.dart';
import 'package:wami_pro/features/missions/domain/entities/fare.dart';
import 'package:wami_pro/features/missions/domain/entities/mission.dart';

void main() {
  const afi = GroupParticipant(id: 'p1', firstName: 'Afi', organizer: true);
  const kevin = GroupParticipant(id: 'p2', firstName: 'Kevin');
  const sena = GroupParticipant(id: 'p3', firstName: 'Sena');

  test('le prix est divisé entre les présents, l’organisatrice paie l’arrondi (RG-22, RG-27)', () {
    final shares = GroupShare.split(2600, [afi, kevin, sena]);
    expect(shares.map((s) => s.amount), [900, 850, 850]);
    expect(shares.fold<int>(0, (a, s) => a + s.amount), 2600);
  });

  test('un absent ne paie rien (RG-24)', () {
    final shares = GroupShare.split(2600, [afi, sena]);
    expect(shares.length, 2);
    expect(shares.map((s) => s.amount), [1300, 1300]);
  });

  test('sans organisatrice présente, le premier présent paie l’arrondi', () {
    final shares = GroupShare.split(2650, [kevin, sena]);
    expect(shares.map((s) => s.amount), [1350, 1300]);
  });
}
