import 'package:equatable/equatable.dart';

/// Publication au nom de l'établissement (cahier des charges 7.2).
/// « Ce soir » : en tête de Découvrir pendant 24 h pour les clients proches.
class Publication extends Equatable {
  const Publication({
    required this.id,
    required this.text,
    required this.createdAt,
    this.tonight = false,
    this.views = 0,
    this.goClicks = 0,
    this.orders = 0,
    this.photoPath,
  });

  final String id;
  final String text;
  final DateTime createdAt;
  final bool tonight;
  final int views;

  /// Clics « Y aller » depuis la publication.
  final int goClicks;

  /// Commandes ou réservations attribuées à la publication.
  final int orders;
  final String? photoPath;

  /// « Ce soir » reste visible 24 h.
  bool liveAt(DateTime now) => tonight && now.difference(createdAt) < const Duration(hours: 24);

  @override
  List<Object?> get props => [id, text, createdAt, tonight, views, goClicks, orders, photoPath];
}

enum StatsPeriod {
  week('7 jours'),
  month('30 jours'),
  year('12 mois');

  const StatsPeriod(this.label);
  final String label;
}

/// Abonnés : des chiffres seulement, jamais les noms ni les numéros (cahier des charges 7.2).
class FollowerStats extends Equatable {
  const FollowerStats({
    required this.total,
    required this.gained,
    required this.lost,
    required this.series,
    required this.sources,
  });

  final int total;
  final int gained;
  final int lost;
  final List<int> series;

  /// Part de chaque provenance (Découvrir, carte, après une commande…), en pourcentage.
  final Map<String, int> sources;

  @override
  List<Object?> get props => [total, gained, lost, series, sources];
}

class OpeningHours extends Equatable {
  const OpeningHours(this.days, this.hours);
  final String days;

  /// « Fermé » ou « 11 h – 23 h ».
  final String hours;

  @override
  List<Object?> get props => [days, hours];
}

/// Page publique de l'établissement, telle que les clients la voient.
class PublicPage extends Equatable {
  const PublicPage({
    required this.name,
    required this.category,
    required this.description,
    required this.hours,
    required this.priceRange,
    required this.amenities,
    required this.rating,
    required this.reviews,
    required this.followers,
    required this.verified,
    this.closure,
    this.photos = 0,
  });

  final String name;
  final String category;
  final String description;
  final List<OpeningHours> hours;
  final String priceRange;
  final List<String> amenities;
  final double rating;
  final int reviews;
  final int followers;
  final bool verified;

  /// Fermeture exceptionnelle annoncée (« Fermé le 31 décembre »).
  final String? closure;
  final int photos;

  PublicPage copyWith({String? description, String? priceRange, List<String>? amenities, String? closure, bool clearClosure = false}) =>
      PublicPage(
        name: name,
        category: category,
        description: description ?? this.description,
        hours: hours,
        priceRange: priceRange ?? this.priceRange,
        amenities: amenities ?? this.amenities,
        rating: rating,
        reviews: reviews,
        followers: followers,
        verified: verified,
        closure: clearClosure ? null : (closure ?? this.closure),
        photos: photos,
      );

  @override
  List<Object?> get props => [name, category, description, hours, priceRange, amenities, rating, reviews, followers, verified, closure, photos];
}
