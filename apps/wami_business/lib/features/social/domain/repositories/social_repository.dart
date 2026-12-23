import 'package:wami_core/wami_core.dart';

import '../entities/social.dart';

abstract interface class SocialRepository {
  Future<Result<List<Publication>>> publications(String establishmentId);
  Future<Result<Publication>> publish(String establishmentId, {required String text, required bool tonight, String? photoPath});
  Future<Result<FollowerStats>> followers(String establishmentId, StatsPeriod period);
  Future<Result<PublicPage>> publicPage(String establishmentId);
  Future<Result<PublicPage>> savePublicPage(String establishmentId, PublicPage page);
}
