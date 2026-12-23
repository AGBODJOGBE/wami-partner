import 'package:wami_core/wami_core.dart';

import '../../../../shared/location_service.dart';

abstract interface class SafetyRemoteDataSource {
  Future<void> sos(String? missionId);
  Future<void> report(String? missionId, List<String> reasons, String? comment);
}

/// Routes à créer côté serveur (voir API.md) : `POST /api/driver/sos` et `POST /api/driver/reports`.
class SafetyApiDataSource implements SafetyRemoteDataSource {
  const SafetyApiDataSource(this._api, this._loc);
  final ApiClient _api;
  final LocationService _loc;

  @override
  Future<void> sos(String? missionId) async {
    final pos = _loc.last;
    await _api.post('/api/driver/sos', body: {
      if (missionId != null) 'missionId': missionId,
      if (pos != null) 'lat': pos.lat,
      if (pos != null) 'lng': pos.lng,
    });
  }

  @override
  Future<void> report(String? missionId, List<String> reasons, String? comment) async {
    await _api.post('/api/driver/reports', body: {
      if (missionId != null) 'missionId': missionId,
      'reasons': reasons,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
  }
}

class SafetyFakeDataSource implements SafetyRemoteDataSource {
  const SafetyFakeDataSource(this._fake);
  final FakeBackend _fake;

  @override
  Future<void> sos(String? missionId) => _fake.latency(0.4);

  @override
  Future<void> report(String? missionId, List<String> reasons, String? comment) => _fake.latency(0.6);
}
