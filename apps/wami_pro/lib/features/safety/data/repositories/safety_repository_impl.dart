import 'package:wami_core/wami_core.dart';

import '../../domain/repositories/safety_repository.dart';
import '../datasources/safety_data_sources.dart';

class SafetyRepositoryImpl implements SafetyRepository {
  const SafetyRepositoryImpl(this._remote);
  final SafetyRemoteDataSource _remote;

  @override
  Future<Result<void>> sendSos({String? missionId}) => guard(() => _remote.sos(missionId));

  @override
  Future<Result<void>> reportPassenger({String? missionId, required List<String> reasons, String? comment}) =>
      guard(() => _remote.report(missionId, reasons, comment));
}
