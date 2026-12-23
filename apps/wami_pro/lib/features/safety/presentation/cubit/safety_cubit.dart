import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wami_core/wami_core.dart';

import '../../domain/usecases/safety_usecases.dart';

class SafetyState extends Equatable {
  const SafetyState({this.busy = false, this.sent = false, this.failure});
  final bool busy;

  /// Alerte ou signalement envoyé.
  final bool sent;
  final Failure? failure;

  @override
  List<Object?> get props => [busy, sent, failure];
}

class SafetyCubit extends Cubit<SafetyState> {
  SafetyCubit(this._sos, this._report) : super(const SafetyState());
  final SendSos _sos;
  final ReportPassenger _report;

  Future<void> sos(String? missionId) async {
    emit(const SafetyState(busy: true));
    final r = await _sos(missionId);
    emit(r.fold((f) => SafetyState(failure: f), (_) => const SafetyState(sent: true)));
  }

  Future<void> report({String? missionId, required List<String> reasons, String? comment}) async {
    emit(const SafetyState(busy: true));
    final r = await _report(ReportParams(missionId: missionId, reasons: reasons, comment: comment));
    emit(r.fold((f) => SafetyState(failure: f), (_) => const SafetyState(sent: true)));
  }
}
