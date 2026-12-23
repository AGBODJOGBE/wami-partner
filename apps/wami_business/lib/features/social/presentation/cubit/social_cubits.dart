import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/data_state.dart';
import '../../domain/entities/social.dart';
import '../../domain/usecases/social_usecases.dart';

class PublicationsCubit extends Cubit<DataState<List<Publication>>> {
  PublicationsCubit(this._get, this._publish) : super(const DataState());
  final GetPublications _get;
  final Publish _publish;
  String _id = '';

  Future<void> load(String establishmentId) async {
    _id = establishmentId;
    emit(state.loading());
    emit(state.apply(await _get(establishmentId)));
  }

  Future<void> reload() => load(_id);

  /// Renvoie `true` si la publication est en ligne.
  Future<bool> publish({required String text, required bool tonight, String? photoPath}) async {
    emit(state.working());
    final r = await _publish(PublishParams(establishmentId: _id, text: text, tonight: tonight, photoPath: photoPath));
    return r.fold(
      (f) {
        emit(state.failed(f));
        return false;
      },
      (p) {
        emit(state.ready([p, ...?state.data]));
        return true;
      },
    );
  }
}

class FollowersCubit extends Cubit<(StatsPeriod, DataState<FollowerStats>)> {
  FollowersCubit(this._get) : super((StatsPeriod.month, const DataState()));
  final GetFollowers _get;
  String _id = '';

  Future<void> load(String establishmentId, [StatsPeriod? period]) async {
    _id = establishmentId;
    final p = period ?? state.$1;
    emit((p, state.$2.loading()));
    emit((p, state.$2.apply(await _get((establishmentId, p)))));
  }

  Future<void> period(StatsPeriod p) => load(_id, p);
}

class PublicPageCubit extends Cubit<DataState<PublicPage>> {
  PublicPageCubit(this._get, this._save) : super(const DataState());
  final GetPublicPage _get;
  final SavePublicPage _save;
  String _id = '';

  Future<void> load(String establishmentId) async {
    _id = establishmentId;
    emit(state.loading());
    emit(state.apply(await _get(establishmentId)));
  }

  Future<bool> save(PublicPage page) async {
    emit(state.working());
    final r = await _save((_id, page));
    emit(state.apply(r));
    return r.isOk;
  }
}
