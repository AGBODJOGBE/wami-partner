import 'package:wami_core/wami_core.dart';

import '../../domain/entities/social.dart';
import '../../domain/repositories/social_repository.dart';
import '../datasources/social_data_sources.dart';

class SocialRepositoryImpl implements SocialRepository {
  const SocialRepositoryImpl(this._remote);
  final SocialRemoteDataSource _remote;

  @override
  Future<Result<List<Publication>>> publications(String establishmentId) => guard(() => _remote.publications(establishmentId));

  @override
  Future<Result<Publication>> publish(String establishmentId, {required String text, required bool tonight, String? photoPath}) =>
      guard(() => _remote.publish(establishmentId, text, tonight, photoPath));

  @override
  Future<Result<FollowerStats>> followers(String establishmentId, StatsPeriod period) => guard(() => _remote.followers(establishmentId, period));

  @override
  Future<Result<PublicPage>> publicPage(String establishmentId) => guard(() => _remote.publicPage(establishmentId));

  @override
  Future<Result<PublicPage>> savePublicPage(String establishmentId, PublicPage page) => guard(() => _remote.savePublicPage(establishmentId, page));
}
