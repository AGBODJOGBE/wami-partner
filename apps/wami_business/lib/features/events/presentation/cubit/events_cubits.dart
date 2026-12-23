import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wami_core/wami_core.dart';

import '../../../../shared/data_state.dart';
import '../../domain/entities/event.dart';
import '../../domain/usecases/events_usecases.dart';

class EventsCubit extends Cubit<DataState<List<WamiEvent>>> {
  EventsCubit(this._get, this._submit, this._cancel) : super(const DataState());
  final GetEvents _get;
  final SubmitEvent _submit;
  final RequestEventCancel _cancel;
  String _id = '';

  Future<void> load(String establishmentId) async {
    _id = establishmentId;
    emit(state.loading());
    emit(state.apply(await _get(establishmentId)));
  }

  Future<void> reload() => load(_id);

  /// Renvoie l'événement envoyé à l'équipe Catalogue, ou `null` (message d'erreur affiché).
  Future<WamiEvent?> submit(WamiEvent draft) async {
    emit(state.working());
    final r = await _submit((_id, draft));
    return r.fold(
      (f) {
        emit(state.failed(f));
        return null;
      },
      (e) {
        emit(state.ready([...?state.data, e]));
        return e;
      },
    );
  }

  Future<bool> requestCancel(String eventId, String reason, String? message) async {
    emit(state.working());
    final r = await _cancel((eventId, reason, message));
    if (!r.isOk) {
      emit(state.failed(r.fold((f) => f, (_) => const UnexpectedFailure())));
      return false;
    }
    await load(_id);
    return true;
  }
}

/// Ventes en direct d'un événement.
class SalesCubit extends Cubit<DataState<WamiEvent>> {
  SalesCubit(this._watch) : super(const DataState());
  final WatchSales _watch;
  StreamSubscription<WamiEvent>? _sub;

  void watch(String eventId) {
    emit(state.loading());
    _sub?.cancel();
    _sub = _watch(eventId).listen(
      (e) => emit(state.ready(e)),
      onError: (Object e) => emit(state.failed(const NetworkFailure())),
    );
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

class EntryState extends Equatable {
  const EntryState({this.list, this.scanned = const {}, this.last, this.busy = false, this.failure, this.pendingSync = 0});
  final EntryList? list;

  /// Codes acceptés sur ce téléphone.
  final Set<String> scanned;
  final EntryCheck? last;
  final bool busy;
  final Failure? failure;

  /// Entrées pas encore envoyées au serveur (hors ligne).
  final int pendingSync;

  /// Entrées : déjà entrés avant le téléchargement + acceptés ici.
  int get entered => (list?.passes.values.where((p) => p.usedAt != null && p.eventId == list!.eventId).length ?? 0) + scanned.length;
  int get total => list?.passes.values.where((p) => p.eventId == list!.eventId).length ?? 0;

  EntryState copyWith({EntryList? list, Set<String>? scanned, EntryCheck? last, bool? busy, Failure? failure, int? pendingSync}) => EntryState(
        list: list ?? this.list,
        scanned: scanned ?? this.scanned,
        last: last ?? this.last,
        busy: busy ?? this.busy,
        failure: failure,
        pendingSync: pendingSync ?? this.pendingSync,
      );

  @override
  List<Object?> get props => [list, scanned, last, busy, failure, pendingSync];
}

/// Contrôle à l'entrée : liste téléchargée, réponse immédiate sans réseau, synchronisation ensuite.
class EntryCubit extends Cubit<EntryState> {
  EntryCubit(this._download, this._sync) : super(const EntryState());
  final DownloadEntryList _download;
  final SyncEntries _sync;
  final _queue = <String>[];

  Future<void> download(String eventId) async {
    emit(state.copyWith(busy: true));
    final r = await _download(eventId);
    emit(r.fold((f) => state.copyWith(busy: false, failure: f), (l) => state.copyWith(busy: false, list: l)));
  }

  /// Réponse en moins d'une seconde : tout se passe sur le téléphone.
  EntryCheck? check(String code) {
    final list = state.list;
    if (list == null) return null;
    final c = CheckPass.check(list, code, state.scanned);
    if (c.verdict.ok) {
      _queue.add(c.code);
      emit(state.copyWith(last: c, scanned: {...state.scanned, c.code}, pendingSync: _queue.length));
      if (_queue.length >= 10) unawaited(sync());
    } else {
      emit(state.copyWith(last: c));
    }
    return c;
  }

  /// Envoie les entrées au serveur ; garde la file si le réseau manque.
  Future<void> sync() async {
    final list = state.list;
    if (list == null || _queue.isEmpty) return;
    final batch = List.of(_queue);
    final r = await _sync((list.eventId, batch));
    if (r.isOk) {
      _queue.removeRange(0, batch.length);
      emit(state.copyWith(pendingSync: _queue.length));
    }
  }
}
