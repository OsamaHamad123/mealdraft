import 'package:material_ui/material_ui.dart';

/// The limits restart at midnight UTC, so the user needs their own time.
String localClock(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time.toLocal()));
