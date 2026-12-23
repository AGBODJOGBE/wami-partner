/// Chemins de WAMI Business. Aucune dépendance : importable partout.
abstract final class BizRoutes {
  // Inscription
  static const welcome = '/welcome';
  static const code = '/welcome/code';
  static const verification = '/welcome/verification';

  // Onglets
  static const dashboard = '/dashboard';
  static const activity = '/activity';
  static const offer = '/offer';
  static const finances = '/finances';
  static const account = '/account';

  // Pages plein écran
  static const deskBooking = '/activity/desk-booking';
  static const checkIn = '/activity/check-in';
  static const seats = '/activity/seats'; // extra : id du départ
  static const boarding = '/activity/boarding'; // extra : id du départ
  static const payout = '/finances/payout'; // extra : Payout
  static const reviews = '/account/reviews';
  static const team = '/account/team';

  // v2 : page, publications, abonnés, réglages
  static const publications = '/publications';
  static const newPublication = '/publications/new';
  static const followers = '/followers';
  static const publicPage = '/page';
  static const preview = '/page/preview';
  static const settings = '/settings';

  // v2 : organisateur (extra : WamiEvent)
  static const newEvent = '/events/new';
  static const eventDetail = '/events/detail';
  static const cancelEvent = '/events/detail/cancel';
  static const entry = '/entry';
  static const scan = '/entry/scan';

  // v2 : contrôleur d'entrée
  static const gateEntry = '/gate/entry';
  static const gateScan = '/gate/entry/scan';
}
