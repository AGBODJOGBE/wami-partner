import 'package:wami_core/wami_core.dart';

import '../entities/social.dart';
import '../repositories/social_repository.dart';

class GetPublications implements UseCase<List<Publication>, String> {
  const GetPublications(this._repo);
  final SocialRepository _repo;

  @override
  Future<Result<List<Publication>>> call(String establishmentId) => _repo.publications(establishmentId);
}

class PublishParams {
  const PublishParams({required this.establishmentId, required this.text, required this.tonight, this.photoPath});
  final String establishmentId;
  final String text;
  final bool tonight;
  final String? photoPath;
}

/// Règles : un texte de 3 à 500 caractères ; une photo obligatoire pour « Ce soir » (à valider).
class Publish implements UseCase<Publication, PublishParams> {
  const Publish(this._repo);
  final SocialRepository _repo;

  @override
  Future<Result<Publication>> call(PublishParams p) async {
    final text = p.text.trim();
    if (text.length < 3) return const Err(ValidationFailure('Écrivez quelques mots.'));
    if (text.length > 500) return const Err(ValidationFailure('500 caractères au plus.'));
    return _repo.publish(p.establishmentId, text: text, tonight: p.tonight, photoPath: p.photoPath);
  }
}

class GetFollowers implements UseCase<FollowerStats, (String, StatsPeriod)> {
  const GetFollowers(this._repo);
  final SocialRepository _repo;

  @override
  Future<Result<FollowerStats>> call((String, StatsPeriod) p) => _repo.followers(p.$1, p.$2);
}

class GetPublicPage implements UseCase<PublicPage, String> {
  const GetPublicPage(this._repo);
  final SocialRepository _repo;

  @override
  Future<Result<PublicPage>> call(String establishmentId) => _repo.publicPage(establishmentId);
}

class SavePublicPage implements UseCase<PublicPage, (String, PublicPage)> {
  const SavePublicPage(this._repo);
  final SocialRepository _repo;

  @override
  Future<Result<PublicPage>> call((String, PublicPage) p) async {
    if (p.$2.description.trim().length < 20) {
      return const Err(ValidationFailure('Décrivez votre lieu en une ou deux phrases (20 caractères au moins).'));
    }
    return _repo.savePublicPage(p.$1, p.$2);
  }
}
