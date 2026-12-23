import 'package:equatable/equatable.dart';

enum EventStatus {
  draft('Brouillon'),
  review('En validation'),
  onSale('En vente'),
  cancelRequested('Annulation demandée'),
  past('Terminé');

  const EventStatus(this.label);
  final String label;
}

/// Catégorie de pass (cahier des charges 7.5). Pas de plan de salle.
class PassCategory extends Equatable {
  const PassCategory({
    required this.name,
    required this.price,
    required this.quantity,
    this.sold = 0,
    this.perBuyerLimit = 10,
    this.salesEnd = '',
  });

  final String name;
  final int price;
  final int quantity;
  final int sold;

  /// Au plus 10 pass par catégorie et par acheteur par défaut (RG-39, paramétrable).
  final int perBuyerLimit;

  /// Fin de vente affichée (« jusqu'au 14 févr. 18 h »).
  final String salesEnd;

  int get remaining => quantity - sold;
  double get progress => quantity == 0 ? 0 : sold / quantity;

  PassCategory copyWith({int? sold}) =>
      PassCategory(name: name, price: price, quantity: quantity, sold: sold ?? this.sold, perBuyerLimit: perBuyerLimit, salesEnd: salesEnd);

  @override
  List<Object?> get props => [name, price, quantity, sold, perBuyerLimit, salesEnd];
}

class WamiEvent extends Equatable {
  const WamiEvent({
    required this.id,
    required this.name,
    required this.venue,
    required this.date,
    required this.hours,
    required this.status,
    required this.categories,
    this.edition = '',
    this.description = '',
    this.artists = const [],
  });

  final String id;
  final String name;

  /// Lieu choisi dans le catalogue WAMI (ou proposé).
  final String venue;
  final DateTime date;

  /// « 20 h – 4 h ».
  final String hours;
  final EventStatus status;
  final List<PassCategory> categories;
  final String edition;
  final String description;
  final List<String> artists;

  int get sold => categories.fold(0, (a, c) => a + c.sold);
  int get capacity => categories.fold(0, (a, c) => a + c.quantity);
  int get gross => categories.fold(0, (a, c) => a + c.sold * c.price);

  WamiEvent copyWith({EventStatus? status, List<PassCategory>? categories}) => WamiEvent(
        id: id,
        name: name,
        venue: venue,
        date: date,
        hours: hours,
        status: status ?? this.status,
        categories: categories ?? this.categories,
        edition: edition,
        description: description,
        artists: artists,
      );

  @override
  List<Object?> get props => [id, name, venue, date, hours, status, categories, edition, description, artists];
}

/// Pass vendu, tel que téléchargé pour le scan hors ligne.
class EntryPass extends Equatable {
  const EntryPass({required this.code, required this.eventId, required this.holder, required this.category, this.usedAt, this.refunded = false});
  final String code;
  final String eventId;

  /// Prénom et initiale seulement.
  final String holder;
  final String category;
  final String? usedAt;
  final bool refunded;

  @override
  List<Object?> get props => [code, eventId, holder, category, usedAt, refunded];
}

/// Liste des pass téléchargée avant l'ouverture des portes.
class EntryList extends Equatable {
  const EntryList({required this.eventId, required this.downloadedAt, required this.passes});
  final String eventId;
  final DateTime downloadedAt;
  final Map<String, EntryPass> passes;

  @override
  List<Object?> get props => [eventId, downloadedAt, passes];
}

enum EntryVerdict {
  valid('Valide'),
  alreadyUsed('Déjà utilisé'),
  refunded('Remboursé'),
  otherEvent('Autre événement'),
  unknown('Pass inconnu');

  const EntryVerdict(this.label);
  final String label;
  bool get ok => this == valid;
}

class EntryCheck extends Equatable {
  const EntryCheck({required this.verdict, required this.code, this.holder, this.category, this.detail});
  final EntryVerdict verdict;
  final String code;
  final String? holder;
  final String? category;
  final String? detail;

  @override
  List<Object?> get props => [verdict, code, holder, category, detail];
}
