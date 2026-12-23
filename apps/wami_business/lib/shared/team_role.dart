/// Rôle d'un membre de l'équipe d'un établissement (cahier des charges 4.1).
///
/// Partagé par plusieurs features (équipe, établissement courant, navigation) :
/// vit dans `shared/`, sans dépendance.
enum TeamRole {
  owner('Titulaire', 'Tout, y compris finances et équipe'),
  manager('Gérant', 'Page, menu, commandes, réservations, publications. Pas les finances ni l’équipe'),
  staff('Employé', 'Activité du jour uniquement'),
  gatekeeper('Contrôleur d’entrée', 'Scanner les pass d’un événement, rien d’autre');

  const TeamRole(this.label, this.rights);
  final String label;
  final String rights;

  bool get seesFinances => this == owner;
  bool get managesTeam => this == owner;

  /// Le contrôleur d'entrée n'a que l'écran de scan.
  bool get scanOnly => this == gatekeeper;

  static TeamRole parse(Object? name) => TeamRole.values.where((r) => r.name == name).firstOrNull ?? TeamRole.owner;
}
