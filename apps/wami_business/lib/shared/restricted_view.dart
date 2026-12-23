import 'package:flutter/material.dart';
import 'package:wami_core/wami_core.dart';

import 'team_role.dart';

/// Module réservé au titulaire (finances, équipe) : ce que voit un gérant.
class RestrictedView extends StatelessWidget {
  const RestrictedView({super.key, required this.title, required this.role});
  final String title;
  final TeamRole role;

  @override
  Widget build(BuildContext context) {
    return WamiScreen(
      title: title,
      showBack: false,
      body: Padding(
        padding: const EdgeInsets.only(top: 60),
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          message: 'Réservé au titulaire du compte. Votre rôle (${role.label.toLowerCase()}) : ${role.rights.toLowerCase()}.',
        ),
      ),
    );
  }
}
