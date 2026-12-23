import 'package:flutter/material.dart';

import '../adaptive/haptics.dart';
import '../theme/wami_colors.dart';
import '../theme/wami_palette.dart';

/// Curseur à glisser pour les actions qui engagent (passer en ligne, client à bord,
/// terminer la course, retirer de l'argent) : un simple toucher ne suffit pas,
/// ce qui évite les erreurs en conduisant.
///
/// - Glisser le rond jusqu'au bout (80 % de la course) appelle [onConfirmed] ;
///   relâché avant, il revient.
/// - [reversed] : le rond part de la droite et se glisse vers la gauche
///   (ex. « Glisser pour passer hors ligne »).
/// - Lecteur d'écran : l'action reste accessible par un double toucher.
class WamiSlideToConfirm extends StatefulWidget {
  const WamiSlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = WamiColors.accent,
    this.foreground = WamiColors.nuit,
    this.reversed = false,
    this.loading = false,
    this.height = 64,
  });

  final String label;

  /// `null` : curseur désactivé (grisé).
  final VoidCallback? onConfirmed;
  final Color color;
  final Color foreground;
  final bool reversed;
  final bool loading;
  final double height;

  @override
  State<WamiSlideToConfirm> createState() => _WamiSlideToConfirmState();
}

class _WamiSlideToConfirmState extends State<WamiSlideToConfirm> with SingleTickerProviderStateMixin {
  late final AnimationController _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
    ..addListener(() => setState(() => _dx = _from * (1 - _back.value)));
  double _dx = 0;
  double _from = 0;
  bool _done = false;

  bool get _enabled => widget.onConfirmed != null && !widget.loading;

  @override
  void didUpdateWidget(WamiSlideToConfirm old) {
    super.didUpdateWidget(old);
    // Nouvelle étape (libellé changé) : le rond repart du début.
    if (old.label != widget.label) {
      _done = false;
      _dx = 0;
    }
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _release(double span) {
    if (_dx >= span * 0.8) {
      setState(() {
        _dx = span;
        _done = true;
      });
      WamiHaptics.confirm(context);
      widget.onConfirmed?.call();
      Future<void>.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        setState(() {
          _done = false;
          _dx = 0;
        });
      });
      return;
    }
    _from = _dx;
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.wami;
    final bg = _enabled ? widget.color : p.glass;
    final fg = _enabled ? widget.foreground : p.inkMuted;
    final thumb = widget.height - 12;
    return Semantics(
      button: true,
      enabled: _enabled,
      label: '${widget.label}. Glisser pour confirmer.',
      onTap: _enabled ? widget.onConfirmed : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final span = (box.maxWidth - thumb - 12).clamp(0.0, double.infinity);
          final offset = widget.reversed ? span - _dx : _dx;
          return GestureDetector(
            onHorizontalDragStart: _enabled && !_done ? (_) => _back.stop() : null,
            onHorizontalDragUpdate: _enabled && !_done
                ? (d) => setState(() {
                      final delta = widget.reversed ? -d.delta.dx : d.delta.dx;
                      _dx = (_dx + delta).clamp(0.0, span);
                    })
                : null,
            onHorizontalDragEnd: _enabled && !_done ? (_) => _release(span) : null,
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(widget.height / 2)),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: thumb + 12),
                      child: Center(
                        child: widget.loading
                            ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg))
                            : Opacity(
                                opacity: span == 0 ? 1 : (1 - (_dx / span) * 0.8).clamp(0.2, 1.0),
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w800),
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6 + offset,
                    top: 6,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        color: _enabled ? Colors.white : p.surface,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: Icon(
                        widget.reversed ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                        size: 30,
                        color: _enabled ? WamiColors.nuit : p.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
