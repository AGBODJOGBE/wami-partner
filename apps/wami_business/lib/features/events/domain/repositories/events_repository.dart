import 'package:wami_core/wami_core.dart';

import '../entities/event.dart';

abstract interface class EventsRepository {
  Future<Result<List<WamiEvent>>> events(String establishmentId);

  /// Envoie l'événement à l'équipe Catalogue : il passe « En validation ».
  Future<Result<WamiEvent>> submit(String establishmentId, WamiEvent draft);

  /// Ventes en direct (temps réel en production).
  Stream<WamiEvent> sales(String eventId);

  /// Liste des pass pour le scan hors ligne.
  Future<Result<EntryList>> downloadEntryList(String eventId);

  /// Envoie les entrées scannées hors ligne au retour du réseau.
  /// Le serveur répond par les codes refusés (double passage détecté sur un autre téléphone).
  Future<Result<List<String>>> syncEntries(String eventId, List<String> codes);

  Future<Result<void>> requestCancel(String eventId, String reason, {String? message});
}
