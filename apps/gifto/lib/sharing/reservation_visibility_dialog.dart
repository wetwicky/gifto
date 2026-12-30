import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

Future<String?> chooseReservationVisibility(
  BuildContext context, {
  required String initial,
  required bool creating,
}) {
  final l10n = AppLocalizations.of(context);
  var selected = initial;
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(creating ? l10n.reserveWish : l10n.visibilityTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.visibilityExplanation),
              RadioGroup<String>(
                groupValue: selected,
                onChanged: (value) => update(() => selected = value!),
                child: Column(
                  children: [
                    for (final (value, label) in [
                      ('nothing', l10n.visibilityNothing),
                      ('anonymous', l10n.visibilityAnonymous),
                      ('full', l10n.visibilityFull),
                    ])
                      RadioListTile<String>(value: value, title: Text(label)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancelAction),
          ),
          TextButton(
            key: Key(creating ? 'confirmReservation' : 'confirmVisibility'),
            onPressed: () => Navigator.pop(context, selected),
            child: Text(creating ? l10n.reserveWish : l10n.visibilitySave),
          ),
        ],
      ),
    ),
  );
}
