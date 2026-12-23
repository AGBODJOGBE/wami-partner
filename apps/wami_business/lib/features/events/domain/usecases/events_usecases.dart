import 'package:wami_core/wami_core.dart';

import '../entities/event.dart';
import '../repositories/events_repository.dart';

class GetEvents implements UseCase<List<WamiEvent>, String> {
  const GetEvents(this._repo);
  final EventsRepository _repo;

  @override
  Future<Result<List<WamiEvent>>> call(String establishmentId) => _repo.events(establishmentId);
}

/// Règles de création : nom, lieu, au moins une catégorie de pass, prix et quantités positifs,
/// limite par acheteur entre 1 et 10 (RG-39).
class SubmitEvent implements UseCase<WamiEvent, (String, WamiEvent)> {
  const SubmitEvent(this._repo);
  final EventsRepository _repo;

  @override
  Future<Result<WamiEvent>> call((String, WamiEvent) p) async {
    final e = p.$2;
    if (e.name.trim().length < 3) return const Err(ValidationFailure('Donnez un nom à l’événement.'));
    if (e.venue.trim().isEmpty) return const Err(ValidationFailure('Choisissez le lieu.'));
    if (e.categories.isEmpty) return const Err(ValidationFailure('Ajoutez au moins une catégorie de pass.'));
    for (final c in e.categories) {
      if (c.price <= 0 || c.quantity <= 0) return Err(ValidationFailure('« ${c.name} » : prix et quantité doivent être positifs.'));
      if (c.perBuyerLimit < 1 || c.perBuyerLimit > 10) return Err(ValidationFailure('« ${c.name} » : limite par acheteur entre 1 et 10.'));
    }
    return _repo.submit(p.$1, e);
  }
}

class WatchSales implements StreamUseCase<WamiEvent, String> {
  const WatchSales(this._repo);
  final EventsRepository _repo;

  @override
  Stream<WamiEvent> call(String eventId) => _repo.sales(eventId);
}

class DownloadEntryList implements UseCase<EntryList, String> {
  const DownloadEntryList(this._repo);
  final EventsRepository _repo;

  @override
  Future<Result<EntryList>> call(String eventId) => _repo.downloadEntryList(eventId);
}

class SyncEntries implements UseCase<List<String>, (String, List<String>)> {
  const SyncEntries(this._repo);
  final EventsRepository _repo;

  @override
  Future<Result<List<String>>> call((String, List<String>) p) => _repo.syncEntries(p.$1, p.$2);
}

class RequestEventCancel implements UseCase<void, (String, String, String?)> {
  const RequestEventCancel(this._repo);
  final EventsRepository _repo;

  @override
  Future<Result<void>> call((String, String, String?) p) => _repo.requestCancel(p.$1, p.$2, message: p.$3);
}

/// Contrôle d'un pass à l'entrée, sans réseau (RG-40) : un QR ne laisse entrer qu'une fois.
/// [scannedHere] : codes déjà acceptés sur ce téléphone depuis le téléchargement.
abstract final class CheckPass {
  static EntryCheck check(EntryList list, String rawCode, Set<String> scannedHere) {
    final code = rawCode.trim().toUpperCase();
    final p = list.passes[code];
    if (p == null) return EntryCheck(verdict: EntryVerdict.unknown, code: code, detail: 'Ce code n’est pas dans la liste téléchargée.');
    if (p.eventId != list.eventId) {
      return EntryCheck(verdict: EntryVerdict.otherEvent, code: code, holder: p.holder, category: p.category, detail: 'Valable pour un autre événement.');
    }
    if (p.refunded) return EntryCheck(verdict: EntryVerdict.refunded, code: code, holder: p.holder, category: p.category, detail: 'Pass remboursé.');
    if (p.usedAt != null || scannedHere.contains(code)) {
      return EntryCheck(
        verdict: EntryVerdict.alreadyUsed,
        code: code,
        holder: p.holder,
        category: p.category,
        detail: p.usedAt == null ? 'Déjà scanné sur ce téléphone.' : 'Entré à ${p.usedAt}.',
      );
    }
    return EntryCheck(verdict: EntryVerdict.valid, code: code, holder: p.holder, category: p.category);
  }
}
