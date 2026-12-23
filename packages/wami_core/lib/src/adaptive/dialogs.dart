import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_colors.dart';

class WamiDialogAction<T> {
  const WamiDialogAction({required this.label, required this.value, this.isDefault = false, this.isDestructive = false});
  final String label;
  final T value;
  final bool isDefault;
  final bool isDestructive;
}

/// Alerte : `CupertinoAlertDialog` sur iPhone, `AlertDialog` Material 3 sur Android.
/// Renvoie la valeur de l'action touchée, ou `null` si fermée.
Future<T?> showWamiAlert<T>(
  BuildContext context, {
  required String title,
  String? message,
  required List<WamiDialogAction<T>> actions,
}) {
  if (context.isCupertino) {
    return showCupertinoDialog<T>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          for (final a in actions)
            CupertinoDialogAction(
              isDefaultAction: a.isDefault,
              isDestructiveAction: a.isDestructive,
              onPressed: () => Navigator.of(ctx).pop(a.value),
              child: Text(a.label),
            ),
        ],
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        for (final a in actions)
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(a.value),
            style: TextButton.styleFrom(
              foregroundColor: a.isDestructive ? Theme.of(ctx).colorScheme.error : context.wami.tint,
              textStyle: TextStyle(fontWeight: a.isDefault ? FontWeight.w700 : FontWeight.w500),
            ),
            child: Text(a.label),
          ),
      ],
    ),
  );
}

/// Menu d'actions : `CupertinoActionSheet` sur iPhone, panneau du bas Material sur Android.
Future<T?> showWamiActionSheet<T>(
  BuildContext context, {
  String? title,
  String? message,
  required List<WamiDialogAction<T>> actions,
  String cancelLabel = 'Annuler',
}) {
  if (context.isCupertino) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: title == null ? null : Text(title),
        message: message == null ? null : Text(message),
        actions: [
          for (final a in actions)
            CupertinoActionSheetAction(
              isDefaultAction: a.isDefault,
              isDestructiveAction: a.isDestructive,
              onPressed: () => Navigator.of(ctx).pop(a.value),
              child: Text(a.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(onPressed: () => Navigator.of(ctx).pop(), child: Text(cancelLabel)),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(message, style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: context.wami.muted)),
            ),
          for (final a in actions)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(
                a.label,
                style: TextStyle(
                  fontWeight: a.isDefault ? FontWeight.w700 : FontWeight.w500,
                  color: a.isDestructive ? Theme.of(ctx).colorScheme.error : null,
                ),
              ),
              trailing: a.isDefault ? const Icon(Icons.check, color: WamiColors.orange) : null,
              onTap: () => Navigator.of(ctx).pop(a.value),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Message bref, flottant au-dessus de la barre d'onglets (les deux systèmes).
void showWamiToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
    ));
}
