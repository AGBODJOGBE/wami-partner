import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';
import '../theme/wami_colors.dart';
import 'haptics.dart';

/// Ligne cochable (« J'ai 18 ans ou plus »). La case est celle du système :
/// `CupertinoCheckbox` sur iPhone, `Checkbox` Material sur Android.
class WamiCheckRow extends StatelessWidget {
  const WamiCheckRow({super.key, required this.value, required this.onChanged, required this.child});
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void toggle() {
      WamiHaptics.tap(context);
      onChanged(!value);
    }

    return MergeSemantics(
      child: InkWell(
        onTap: toggle,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 32,
                height: 28,
                child: Checkbox.adaptive(value: value, activeColor: WamiColors.orange, onChanged: (_) => toggle()),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: TextStyle(fontSize: 15, height: 1.35, color: context.wami.ink),
                  child: Padding(padding: const EdgeInsets.only(top: 4), child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
