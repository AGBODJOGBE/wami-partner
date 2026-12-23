import 'package:wami_core/wami_core.dart';

/// Sécurité du partenaire : bouton Urgence et signalement d'un passager (cahier des charges 6.7, RG-60).
abstract interface class SafetyRepository {
  /// Alerte l'équipe Opérations avec la position (et la mission en cours, s'il y en a une).
  Future<Result<void>> sendSos({String? missionId});

  /// Signalement d'un passager, anonyme pour lui.
  Future<Result<void>> reportPassenger({String? missionId, required List<String> reasons, String? comment});
}
