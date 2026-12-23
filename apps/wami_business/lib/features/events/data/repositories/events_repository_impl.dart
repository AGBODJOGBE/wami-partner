import 'package:wami_core/wami_core.dart';

import '../../domain/entities/event.dart';
import '../../domain/repositories/events_repository.dart';
import '../datasources/events_data_sources.dart';

class EventsRepositoryImpl implements EventsRepository {
  const EventsRepositoryImpl(this._remote);
  final EventsRemoteDataSource _remote;

  @override
  Future<Result<List<WamiEvent>>> events(String establishmentId) => guard(() => _remote.events(establishmentId));

  @override
  Future<Result<WamiEvent>> submit(String establishmentId, WamiEvent draft) => guard(() => _remote.submit(establishmentId, draft));

  @override
  Stream<WamiEvent> sales(String eventId) => _remote.sales(eventId);

  @override
  Future<Result<EntryList>> downloadEntryList(String eventId) => guard(() => _remote.entryList(eventId));

  @override
  Future<Result<List<String>>> syncEntries(String eventId, List<String> codes) => guard(() => _remote.sync(eventId, codes));

  @override
  Future<Result<void>> requestCancel(String eventId, String reason, {String? message}) =>
      guard(() => _remote.requestCancel(eventId, reason, message));
}
