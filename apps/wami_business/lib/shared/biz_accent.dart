import 'package:flutter/material.dart';
import 'package:wami_core/wami_core.dart';

/// Accent de WAMI Business. Depuis la v2, une seule identité : l'orange WAMI,
/// comme l'app client et WAMI Pro (décision de décembre 2026).
abstract final class BizAccent {
  static const glow = WamiColors.accent;
  static const soft = Color(0xFFFFD0AE);
}

/// Feuille basse WAMI (actions, formulaires courts). Renvoie la valeur passée à `Navigator.pop`.
Future<T?> showBizSheet<T>(BuildContext context, {required List<Widget> Function(BuildContext) children}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: WamiSheet(children: children(sheetContext)),
    ),
  );
}
