import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wami_core/wami_core.dart';

import '../../features/account/presentation/cubit/account_cubit.dart';
import '../../features/account/presentation/pages/account_page.dart';
import '../../features/bonus/presentation/cubit/bonus_cubit.dart';
import '../../features/chat/presentation/cubit/chat_cubit.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/chat/domain/usecases/chat_usecases.dart';
import '../../features/history/presentation/cubit/history_cubit.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/intercity/presentation/cubit/intercity_cubit.dart';
import '../../features/intercity/presentation/pages/intercity_pages.dart';
import '../../features/missions/presentation/bloc/missions_bloc.dart';
import '../../features/missions/presentation/cubit/direct_ride_cubit.dart';
import '../../features/missions/presentation/pages/direct_ride_page.dart';
import '../../features/profile/presentation/cubit/profile_cubit.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/referrals/presentation/cubit/referrals_cubit.dart';
import '../../features/referrals/presentation/pages/referrals_page.dart';
import '../../features/vehicles/presentation/cubit/vehicles_cubit.dart';
import '../../features/vehicles/presentation/pages/vehicles_pages.dart';
import '../../features/bonus/presentation/pages/bonus_page.dart';
import '../../features/contract/presentation/cubit/contract_cubit.dart';
import '../../features/contract/presentation/pages/contract_page.dart';
import '../../features/notifications/presentation/cubit/notifications_cubit.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/earnings/presentation/cubit/earnings_cubits.dart';
import '../../features/earnings/presentation/pages/earnings_pages.dart';
import '../../features/missions/presentation/pages/active_mission_page.dart';
import '../../features/missions/presentation/pages/handover_and_summary_pages.dart';
import '../../features/missions/presentation/pages/missions_home_page.dart';
import '../../features/onboarding/domain/entities/partner.dart';
import '../../features/onboarding/presentation/cubit/onboarding_cubit.dart';
import '../../features/onboarding/presentation/pages/auth_pages.dart';
import '../../features/onboarding/presentation/pages/onboarding_pages.dart';
import '../../features/onboarding/presentation/pages/documents_renewal_page.dart';
import '../../features/account/presentation/pages/settings_help_pages.dart';
import '../../features/safety/presentation/cubit/safety_cubit.dart';
import '../../features/safety/presentation/pages/safety_pages.dart';
import '../../shared/local_store.dart';
import '../../shared/routes.dart';
import '../session/session_cubit.dart';

/// Navigation de WAMI Pro.
///
/// - Tant que le compte n'est pas actif, seules les pages d'inscription sont accessibles.
/// - Le parcours d'inscription partage un `OnboardingCubit` fourni par son ShellRoute.
/// - La mission en cours s'affiche en plein écran, au-dessus des onglets.
class AppRouter {
  AppRouter(this._session) {
    WamiScreen.homeRoute = ProRoutes.missions;
  }

  final SessionCubit _session;
  final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  static const _splash = '/splash';
  static const _signedOutPages = {
    ProRoutes.welcome,
    ProRoutes.code,
    ProRoutes.register,
    ProRoutes.login,
    ProRoutes.forgot,
  };

  late final GoRouter config = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: _splash,
    refreshListenable: _StreamListenable(_session.stream),
    redirect: _redirect,
    routes: [
      GoRoute(path: _splash, builder: (_, __) => const Scaffold(body: WamiLoading())),

      // ── Inscription ──
      ShellRoute(
        builder: (_, __, child) => BlocProvider(create: (_) => sl<OnboardingCubit>(), child: child),
        routes: [
          GoRoute(
            path: ProRoutes.welcome,
            builder: (_, __) => const WelcomePage(),
            routes: [
              GoRoute(path: 'code', builder: (_, __) => OtpPage(onRegistered: _session.markOnboarding)),
              GoRoute(path: 'profile', builder: (_, __) => RegisterProfilePage(onRegistered: _session.load)),
              GoRoute(path: 'login', builder: (_, __) => LoginPage(onLoggedIn: _session.load)),
              GoRoute(path: 'forgot', builder: (_, __) => const ForgotPasswordPage()),
              GoRoute(
                path: 'documents',
                builder: (_, __) => const DocumentsPage(),
                routes: [
                  GoRoute(path: 'capture', builder: (_, s) => CapturePage(type: s.extra! as DocumentType)),
                ],
              ),
              GoRoute(path: 'status', builder: (_, __) => VerificationPage(onActivated: _session.markActive)),
            ],
          ),
        ],
      ),

      // ── Onglets ──
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => WamiNavShell(
          navigationShell: shell,
          tabs: const [
            (Icons.two_wheeler_rounded, 'Conduire'),
            (Icons.bar_chart_rounded, 'Gains'),
            (Icons.account_balance_wallet_outlined, 'Portefeuille'),
            (Icons.person_outline_rounded, 'Compte'),
          ],
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: ProRoutes.missions, builder: (_, __) => const MissionsHomePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: ProRoutes.earnings,
              builder: (_, __) => BlocProvider(create: (_) => sl<EarningsCubit>()..load(), child: const EarningsPage()),
              routes: [
                GoRoute(
                  path: 'performance',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(
                    create: (_) => sl<PerformanceCubit>()..load(),
                    child: const PerformancePage(),
                  ),
                ),
              ],
            ),
          ]),
          // Portefeuille : les pages Retirer et Recharger ont leur propre cubit ; l'onglet se recharge au retour.
          StatefulShellBranch(routes: [
            GoRoute(
              path: ProRoutes.wallet,
              builder: (_, __) => BlocProvider(create: (_) => sl<PartnerWalletCubit>()..load(), child: const PartnerWalletPage()),
              routes: [
                GoRoute(
                  path: 'withdraw',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<PartnerWalletCubit>()..load(), child: const WithdrawPage()),
                ),
                GoRoute(
                  path: 'topup',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<PartnerWalletCubit>()..load(), child: const TopUpPage()),
                ),
                GoRoute(
                  path: 'transfer',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<TransferCubit>(), child: const TransferPage()),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: ProRoutes.account,
              builder: (_, __) => BlocProvider(
                create: (_) => sl<AccountCubit>()..load(),
                child: AccountPage(onLogout: _session.logout),
              ),
              routes: [
                GoRoute(
                  path: 'notifications',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(
                    create: (_) => sl<NotificationsCubit>()..load(),
                    child: const NotificationsPage(),
                  ),
                ),
                GoRoute(
                  path: 'bonus',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<BonusCubit>()..load(), child: const BonusPage()),
                ),
                GoRoute(
                  path: 'contract',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<ContractCubit>()..load(), child: const ContractPage()),
                ),
                GoRoute(
                  path: 'history',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<HistoryCubit>()..load(), child: const HistoryPage()),
                ),
                // Les écrans Véhicules partagent un même cubit pour que la liste reste à jour après un ajout.
                ShellRoute(
                  parentNavigatorKey: _rootKey,
                  builder: (_, __, child) => BlocProvider(create: (_) => sl<VehiclesCubit>()..load(), child: child),
                  routes: [
                    GoRoute(
                      path: 'vehicles',
                      builder: (_, __) => const VehiclesPage(),
                      routes: [GoRoute(path: 'add', builder: (_, __) => const AddVehiclePage())],
                    ),
                  ],
                ),
                GoRoute(
                  path: 'referrals',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<ReferralsCubit>()..load(), child: const ReferralsPage()),
                ),
                GoRoute(
                  path: 'profile',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(
                    create: (_) => sl<ProfileCubit>()..load(),
                    child: ProfilePage(onDeleted: _session.expire),
                  ),
                ),
                ShellRoute(
                  parentNavigatorKey: _rootKey,
                  builder: (_, __, child) => BlocProvider(create: (_) => sl<IntercityCubit>()..load(), child: child),
                  routes: [
                    GoRoute(
                      path: 'intercity',
                      builder: (context, __) => IntercityPage(
                        onNewOffer: () => context.push('${ProRoutes.intercity}/offer'),
                        onNewRoute: () => context.push('${ProRoutes.intercity}/route'),
                      ),
                      routes: [
                        GoRoute(path: 'offer', builder: (_, __) => const PublishOfferPage()),
                        GoRoute(path: 'route', builder: (_, __) => const NewRoutePage()),
                      ],
                    ),
                  ],
                ),
                // Documents : même cubit que l'inscription (liste et envoi des pièces).
                ShellRoute(
                  parentNavigatorKey: _rootKey,
                  builder: (_, __, child) => BlocProvider(create: (_) => sl<OnboardingCubit>(), child: child),
                  routes: [
                    GoRoute(
                      path: 'documents',
                      builder: (_, __) => const DocumentsRenewalPage(),
                      routes: [
                        GoRoute(path: 'capture', builder: (_, s) => CapturePage(type: s.extra! as DocumentType)),
                      ],
                    ),
                  ],
                ),
                GoRoute(
                  path: 'settings',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => SettingsPage(theme: sl<WamiThemeController>(), store: sl<LocalStore>()),
                ),
                GoRoute(
                  path: 'help',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const HelpPage(),
                ),
                GoRoute(
                  path: 'password',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => BlocProvider(create: (_) => sl<PasswordCubit>(), child: const ChangePasswordPage()),
                ),
              ],
            ),
          ]),
        ],
      ),

      // ── Sécurité ──
      GoRoute(
        path: ProRoutes.urgency,
        builder: (context, __) => BlocProvider(
          create: (_) => sl<SafetyCubit>(),
          child: UrgencyPage(missionId: context.read<MissionsBloc>().state.active?.offer.id),
        ),
      ),
      GoRoute(
        path: ProRoutes.reportPassenger,
        builder: (context, __) => BlocProvider(
          create: (_) => sl<SafetyCubit>(),
          child: ReportPassengerPage(missionId: context.read<MissionsBloc>().state.active?.offer.id),
        ),
      ),

      GoRoute(
        path: ProRoutes.directRide,
        builder: (_, __) => BlocProvider(create: (_) => sl<DirectRideCubit>(), child: const DirectRidePage()),
      ),

      // ── Mission en cours (plein écran) ──
      GoRoute(
        path: ProRoutes.mission,
        builder: (_, __) => const ActiveMissionPage(),
        routes: [
          GoRoute(path: 'handover', builder: (_, __) => const HandoverPage()),
          GoRoute(path: 'summary', builder: (_, __) => const MissionSummaryPage()),
          GoRoute(
            path: 'chat',
            builder: (context, __) {
              final m = context.read<MissionsBloc>().state.active;
              if (m == null) return const Scaffold(body: WamiLoading());
              final threadId = chatThreadId(missionId: m.offer.id, isDelivery: m.offer.kind.isDelivery);
              return BlocProvider(
                create: (_) => sl<ChatCubit>(param1: threadId)..start(),
                child: ChatPage(title: m.offer.customerName),
              );
            },
          ),
        ],
      ),
    ],
  );

  String? _redirect(BuildContext context, GoRouterState state) {
    final loc = state.matchedLocation;
    final inOnboarding = loc.startsWith(ProRoutes.welcome);
    switch (_session.state.phase) {
      case SessionPhase.unknown:
        return loc == _splash ? null : _splash;
      case SessionPhase.signedOut:
        return _signedOutPages.contains(loc) ? null : ProRoutes.welcome;
      case SessionPhase.onboarding:
        return inOnboarding && loc != ProRoutes.welcome ? null : ProRoutes.documents;
      case SessionPhase.review:
        return inOnboarding && loc != ProRoutes.welcome ? null : ProRoutes.status;
      case SessionPhase.active:
        return (inOnboarding || loc == _splash) ? ProRoutes.missions : null;
    }
  }
}

/// Relance l'évaluation des redirections à chaque changement de session.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
