import 'package:wami_core/wami_core.dart';

import '../../domain/entities/social.dart';

abstract interface class SocialRemoteDataSource {
  Future<List<Publication>> publications(String establishmentId);
  Future<Publication> publish(String establishmentId, String text, bool tonight, String? photoPath);
  Future<FollowerStats> followers(String establishmentId, StatsPeriod period);
  Future<PublicPage> publicPage(String establishmentId);
  Future<PublicPage> savePublicPage(String establishmentId, PublicPage page);
}

Publication _publication(Map<String, dynamic> j) => Publication(
      id: '${j['id']}',
      text: j['text'] as String? ?? '',
      createdAt: DateTime.tryParse(j['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      tonight: j['tonight'] as bool? ?? false,
      views: (j['views'] as num?)?.toInt() ?? 0,
      goClicks: (j['go_clicks'] as num?)?.toInt() ?? 0,
      orders: (j['orders'] as num?)?.toInt() ?? 0,
    );

/// Routes proposées (à créer côté serveur, voir README) : `/v1/business/establishments/:id/...`.
class SocialApiDataSource implements SocialRemoteDataSource {
  const SocialApiDataSource(this._api);
  final ApiClient _api;

  String _base(String id) => '/v1/business/establishments/$id';

  @override
  Future<List<Publication>> publications(String establishmentId) async {
    final j = await _api.get('${_base(establishmentId)}/publications');
    return [for (final p in ((j['items'] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>()) _publication(p)];
  }

  @override
  Future<Publication> publish(String establishmentId, String text, bool tonight, String? photoPath) async {
    final fields = {'text': text, 'tonight': '$tonight'};
    final j = photoPath == null
        ? await _api.post('${_base(establishmentId)}/publications', body: {'text': text, 'tonight': tonight})
        : await _api.postForm('${_base(establishmentId)}/publications', fields: fields, files: {'photo': photoPath});
    return _publication(j);
  }

  @override
  Future<FollowerStats> followers(String establishmentId, StatsPeriod period) async {
    final j = await _api.get('${_base(establishmentId)}/followers', query: {'period': period.name});
    return FollowerStats(
      total: (j['total'] as num?)?.toInt() ?? 0,
      gained: (j['gained'] as num?)?.toInt() ?? 0,
      lost: (j['lost'] as num?)?.toInt() ?? 0,
      series: [for (final v in (j['series'] as List<dynamic>?) ?? const []) (v as num).toInt()],
      sources: {for (final e in ((j['sources'] as Map<String, dynamic>?) ?? const {}).entries) e.key: (e.value as num).toInt()},
    );
  }

  PublicPage _page(Map<String, dynamic> j) => PublicPage(
        name: j['name'] as String? ?? '',
        category: j['category'] as String? ?? '',
        description: j['description'] as String? ?? '',
        hours: [
          for (final h in ((j['hours'] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>())
            OpeningHours(h['days'] as String? ?? '', h['hours'] as String? ?? ''),
        ],
        priceRange: j['price_range'] as String? ?? '',
        amenities: [for (final a in (j['amenities'] as List<dynamic>?) ?? const []) '$a'],
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        reviews: (j['reviews'] as num?)?.toInt() ?? 0,
        followers: (j['followers'] as num?)?.toInt() ?? 0,
        verified: j['verified'] as bool? ?? false,
        closure: j['closure'] as String?,
        photos: (j['photos'] as num?)?.toInt() ?? 0,
      );

  @override
  Future<PublicPage> publicPage(String establishmentId) async => _page(await _api.get('${_base(establishmentId)}/page'));

  @override
  Future<PublicPage> savePublicPage(String establishmentId, PublicPage page) async => _page(await _api.put('${_base(establishmentId)}/page', body: {
        'description': page.description,
        'price_range': page.priceRange,
        'amenities': page.amenities,
        'closure': page.closure,
      }));
}

/// Données fictives.
class SocialFakeDataSource implements SocialRemoteDataSource {
  SocialFakeDataSource(this._fake);
  final FakeBackend _fake;

  final _items = <Publication>[
    Publication(
      id: 'p1',
      text: 'Live afrobeat dès 21 h avec Les Frères Kpètè. Entrée libre, poisson braisé à 4 000 F.',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      tonight: true,
      views: 2140,
      goClicks: 96,
      orders: 12,
    ),
    Publication(
      id: 'p2',
      text: 'Nouveau : poisson braisé sauce gombo.',
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      views: 3410,
      goClicks: 120,
      orders: 41,
    ),
    Publication(
      id: 'p3',
      text: 'Coucher de soleil sur la terrasse.',
      createdAt: DateTime.now().subtract(const Duration(days: 8)),
      views: 5870,
      goClicks: 210,
    ),
  ];
  PublicPage? _page;
  int _seq = 3;

  @override
  Future<List<Publication>> publications(String establishmentId) async {
    await _fake.latency(0.4);
    return List.of(_items);
  }

  @override
  Future<Publication> publish(String establishmentId, String text, bool tonight, String? photoPath) async {
    await _fake.latency(0.8);
    final p = Publication(id: 'p${++_seq}', text: text, createdAt: DateTime.now(), tonight: tonight, photoPath: photoPath);
    _items.insert(0, p);
    return p;
  }

  @override
  Future<FollowerStats> followers(String establishmentId, StatsPeriod period) async {
    await _fake.latency(0.4);
    return switch (period) {
      StatsPeriod.week => const FollowerStats(total: 1284, gained: 14, lost: 3, series: [1273, 1275, 1276, 1279, 1280, 1282, 1284], sources: {
          'Découvrir · « Ce soir »': 52,
          'Carte': 24,
          'Après une commande': 18,
          'Recherche': 6,
        }),
      StatsPeriod.month => const FollowerStats(total: 1284, gained: 46, lost: 12, series: [1250, 1254, 1253, 1260, 1264, 1262, 1268, 1272, 1276, 1275, 1280, 1284], sources: {
          'Découvrir · « Ce soir »': 48,
          'Carte': 27,
          'Après une commande': 19,
          'Recherche': 6,
        }),
      StatsPeriod.year => const FollowerStats(total: 1284, gained: 910, lost: 88, series: [380, 420, 470, 560, 610, 700, 790, 860, 940, 1050, 1170, 1284], sources: {
          'Découvrir · « Ce soir »': 44,
          'Carte': 30,
          'Après une commande': 20,
          'Recherche': 6,
        }),
    };
  }

  @override
  Future<PublicPage> publicPage(String establishmentId) async {
    await _fake.latency(0.4);
    return _page ??= const PublicPage(
      name: 'Le Palmier',
      category: 'Maquis · braisés',
      description: 'Maquis de braisés face à la mer, ambiance live le vendredi.',
      hours: [OpeningHours('Lundi', 'Fermé'), OpeningHours('Mar. – jeu.', '11 h – 23 h'), OpeningHours('Ven. – sam.', '11 h – 2 h'), OpeningHours('Dimanche', '12 h – 23 h')],
      priceRange: '3 000 – 6 000 F par personne',
      amenities: ['Terrasse', 'Parking', 'Mobile Money', 'Musique live'],
      rating: 4.6,
      reviews: 212,
      followers: 1284,
      verified: true,
      photos: 6,
    );
  }

  @override
  Future<PublicPage> savePublicPage(String establishmentId, PublicPage page) async {
    await _fake.latency(0.6);
    return _page = page;
  }
}
