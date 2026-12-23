import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/wami_palette.dart';

/// Date et heure : roue iOS dans un panneau sur iPhone, calendrier et
/// horloge Material 3 sur Android.
Future<DateTime?> pickWamiDateTime(BuildContext context, {required DateTime initial, DateTime? first, DateTime? last}) async {
  final min = first ?? DateTime.now();
  final max = last ?? DateTime.now().add(const Duration(days: 60));
  if (context.isCupertino) {
    var value = initial;
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => Container(
        height: 320,
        color: ctx.wami.card,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
                  CupertinoButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('OK', style: TextStyle(fontWeight: FontWeight.w700))),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  initialDateTime: initial,
                  minimumDate: min.subtract(const Duration(minutes: 1)),
                  maximumDate: max,
                  use24hFormat: true,
                  minuteInterval: 5,
                  onDateTimeChanged: (d) => value = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return ok == true ? value : null;
  }
  final day = await showDatePicker(context: context, initialDate: initial, firstDate: min, lastDate: max);
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  if (time == null) return null;
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}
