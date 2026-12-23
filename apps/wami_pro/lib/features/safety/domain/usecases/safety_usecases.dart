import 'package:wami_core/wami_core.dart';

import '../repositories/safety_repository.dart';

class SendSos implements UseCase<void, String?> {
  const SendSos(this._repo);
  final SafetyRepository _repo;

  @override
  Future<Result<void>> call(String? missionId) => _repo.sendSos(missionId: missionId);
}

class ReportParams {
  const ReportParams({this.missionId, required this.reasons, this.comment});
  final String? missionId;
  final List<String> reasons;
  final String? comment;
}

/// Règle : au moins un motif.
class ReportPassenger implements UseCase<void, ReportParams> {
  const ReportPassenger(this._repo);
  final SafetyRepository _repo;

  @override
  Future<Result<void>> call(ReportParams p) async {
    if (p.reasons.isEmpty) return const Err(ValidationFailure('Choisissez au moins un motif.'));
    return _repo.reportPassenger(missionId: p.missionId, reasons: p.reasons, comment: p.comment);
  }
}
