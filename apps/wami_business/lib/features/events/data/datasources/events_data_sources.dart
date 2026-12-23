import 'dart:async';

import 'package:wami_core/wami_core.dart';

import '../../domain/entities/event.dart';

abstract interface class EventsRemoteDataSource {
  Future<List<WamiEvent>> events(String establishmentId);
  Future<WamiEvent> submit(String establishmentId, WamiEvent draft);
  Stream<WamiEvent> sales(String eventId);
  Future<EntryList> entryList(String eventId);
  Future<List<String>> sync(String eventId, List<String> codes);
  Future<void> requestCancel(String eventId, String reason, String? message);
}

EventStatus _status(Object? v) => EventStatus.values.where((s) => s.name == v).firstOrNull ?? EventStatus.draft;

PassCategory _category(Map<String, dynamic> j) => PassCategory(
      name: j['name'] as String? ?? '',
      price: (j['price'] as num?)?.toInt() ?? 0,
      quantity: (j['quantity'] as num?)?.toInt() ?? 0,
      sold: (j['sold'] as num?)?.toInt() ?? 0,
      perBuyerLimit: (j['per_buyer_limit'] as num?)?.toInt() ?? 10,
      salesEnd: j['sales_end'] as String? ?? '',
    );

WamiEvent _event(Map<String, dynamic> j) => WamiEvent(
      id: '${j['id']}',
      name: j['name'] as String? ?? '',
      venue: j['venue'] as String? ?? '',
      date: DateTime.tryParse(j['date'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      hours: j['hours'] as String? ?? '',
      status: _status(j['status']),
      categories: [for (final c in ((j['categories'] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>()) _category(c)],
      edition: j['edition'] as String? ?? '',
      description: j['description'] as String? ?? '',
      artists: [for (final a in (j['artists'] as List<dynamic>?) ?? const []) '$a'],
    );

/// Routes proposées (à créer côté serveur, voir README) : billetterie des organisateurs.
class EventsApiDataSource implements EventsRemoteDataSource {
  const EventsApiDataSource(this._api);
  final ApiClient _api;

  @override
  Future<List<WamiEvent>> events(String establishmentId) async {
    final j = await _api.get('/v1/business/establishments/$establishmentId/events');
    return [for (final e in ((j['items'] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>()) _event(e)];
  }

  @override
  Future<WamiEvent> submit(String establishmentId, WamiEvent d) async => _event(await _api.post('/v1/business/establishments/$establishmentId/events', body: {
        'name': d.name,
        'venue': d.venue,
        'date': d.date.toUtc().toIso8601String(),
        'hours': d.hours,
        'edition': d.edition,
        'description': d.description,
        'artists': d.artists,
        'categories': [
          for (final c in d.categories)
            {'name': c.name, 'price': c.price, 'quantity': c.quantity, 'per_buyer_limit': c.perBuyerLimit, 'sales_end': c.salesEnd},
        ],
      }));

  /// Interrogation toutes les 10 s en attendant le temps réel.
  @override
  Stream<WamiEvent> sales(String eventId) async* {
    while (true) {
      yield _event(await _api.get('/v1/business/events/$eventId'));
      await Future<void>.delayed(const Duration(seconds: 10));
    }
  }

  @override
  Future<EntryList> entryList(String eventId) async {
    final j = await _api.get('/v1/business/events/$eventId/entry-list');
    return EntryList(
      eventId: eventId,
      downloadedAt: DateTime.now(),
      passes: {
        for (final p in ((j['passes'] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>())
          (p['code'] as String).toUpperCase(): EntryPass(
            code: (p['code'] as String).toUpperCase(),
            eventId: '${p['event_id'] ?? eventId}',
            holder: p['holder'] as String? ?? '',
            category: p['category'] as String? ?? '',
            usedAt: p['used_at'] as String?,
            refunded: p['refunded'] as bool? ?? false,
          ),
      },
    );
  }

  @override
  Future<List<String>> sync(String eventId, List<String> codes) async {
    final j = await _api.post('/v1/business/events/$eventId/entries', body: {'codes': codes});
    return [for (final c in (j['rejected'] as List<dynamic>?) ?? const []) '$c'];
  }

  @override
  Future<void> requestCancel(String eventId, String reason, String? message) async {
    await _api.post('/v1/business/events/$eventId/cancel-request', body: {'reason': reason, if (message != null) 'message': message});
  }
}

/// Données fictives. Codes de démo au scan : P0001 à P0612 (valides), P0418 (déjà utilisé),
/// P0233 (remboursé), S0001 (autre événement).
class EventsFakeDataSource implements EventsRemoteDataSource {
  EventsFakeDataSource(this._fake);
  final FakeBackend _fake;

  final _events = <WamiEvent>[
    WamiEvent(
      id: 'ev-ny',
      name: 'Live Sessions · Nouvel An',
      venue: 'Place de l’Amazone, Cotonou',
      date: DateTime(DateTime.now().year, 12, 31, 20),
      hours: '20 h – 4 h',
      status: EventStatus.onSale,
      edition: '3e édition',
      artists: const ['DJ Kpo', 'Les Frères Kpètè'],
      categories: const [
        PassCategory(name: 'Standard', price: 5000, quantity: 800, sold: 508, salesEnd: 'jusqu’au 31 déc. 18 h'),
        PassCategory(name: 'VIP · espace lounge', price: 15000, quantity: 150, sold: 104, perBuyerLimit: 4, salesEnd: 'jusqu’au 30 déc.'),
      ],
    ),
    WamiEvent(
      id: 'ev-sunset',
      name: 'Sunset Session · Fidjrossè',
      venue: 'Plage de Fidjrossè · Le Ponton',
      date: DateTime(DateTime.now().year + 1, 2, 14, 16),
      hours: '16 h – 23 h',
      status: EventStatus.review,
      edition: '2e édition',
      categories: const [PassCategory(name: 'Standard', price: 3500, quantity: 600)],
    ),
  ];
  int _seq = 2;

  @override
  Future<List<WamiEvent>> events(String establishmentId) async {
    await _fake.latency(0.5);
    return List.of(_events);
  }

  @override
  Future<WamiEvent> submit(String establishmentId, WamiEvent draft) async {
    await _fake.latency(0.8);
    final e = WamiEvent(
      id: 'ev-${++_seq}',
      name: draft.name,
      venue: draft.venue,
      date: draft.date,
      hours: draft.hours,
      status: EventStatus.review,
      categories: draft.categories,
      edition: draft.edition,
      description: draft.description,
      artists: draft.artists,
    );
    _events.add(e);
    return e;
  }

  @override
  Stream<WamiEvent> sales(String eventId) async* {
    var e = _events.firstWhere((x) => x.id == eventId, orElse: () => throw const BusinessRuleException('unavailable'));
    yield e;
    if (e.status != EventStatus.onSale) return;
    var tick = 0;
    while (true) {
      await Future<void>.delayed(const Duration(seconds: 3));
      final i = tick++ % e.categories.length;
      final c = e.categories[i];
      if (c.remaining <= 0) continue;
      e = e.copyWith(categories: [for (var k = 0; k < e.categories.length; k++) k == i ? c.copyWith(sold: c.sold + 1) : e.categories[k]]);
      yield e;
    }
  }

  @override
  Future<EntryList> entryList(String eventId) async {
    await _fake.latency(1.2);
    const names = ['Afi D.', 'Kevin D.', 'Sena B.', 'Aïcha K.', 'Joël A.', 'Rodrigue H.', 'Romuald A.', 'Mireille H.'];
    final passes = <String, EntryPass>{};
    for (var n = 1; n <= 612; n++) {
      final code = 'P${n.toString().padLeft(4, '0')}';
      passes[code] = EntryPass(
        code: code,
        eventId: eventId,
        holder: names[n % names.length],
        category: n % 6 == 0 ? 'VIP · espace lounge' : 'Standard',
        usedAt: code == 'P0418' ? '20 h 14 · porte principale' : null,
        refunded: code == 'P0233',
      );
    }
    passes['S0001'] = const EntryPass(code: 'S0001', eventId: 'ev-sunset', holder: 'Sena B.', category: 'Standard');
    return EntryList(eventId: eventId, downloadedAt: DateTime.now(), passes: passes);
  }

  @override
  Future<List<String>> sync(String eventId, List<String> codes) async {
    await _fake.latency(0.5);
    return const [];
  }

  @override
  Future<void> requestCancel(String eventId, String reason, String? message) async {
    await _fake.latency(0.6);
    final i = _events.indexWhere((e) => e.id == eventId);
    if (i >= 0) _events[i] = _events[i].copyWith(status: EventStatus.cancelRequested);
  }
}
