import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/core/clock.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/sign_up/age_block_store.dart';
import 'package:gifto/sign_up/age_check.dart';
import 'package:gifto/sign_up/sign_up_draft.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _blockDuration = Duration(hours: 24);
const _yearRange = 120;

/// Neutral age screen, the first step of sign-up (ADR 0005).
///
/// The age is computed on the device. Nothing is sent and the month and year
/// are dropped with this widget's state.
class AgeScreen extends ConsumerStatefulWidget {
  const AgeScreen({super.key});

  @override
  ConsumerState<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends ConsumerState<AgeScreen> {
  late final Future<bool> _initiallyBlocked = _readBlock();
  bool _blocked = false;
  int? _month;
  int? _year;

  // The flag is a deterrent, not a security control (ADR 0005): when the
  // device storage fails, the question is asked and the message still shows.
  Future<bool> _readBlock() async {
    try {
      final until = await ref.read(ageBlockStoreProvider).read();
      final now = ref.read(clockProvider)();
      return until != null && until.isAfter(now);
    } on Object {
      return false;
    }
  }

  Future<void> _submit(int month, int year) async {
    final now = ref.read(clockProvider)();
    if (isFourteenOrOver(birthYear: year, birthMonth: month, today: now)) {
      ref.read(signUpDraftProvider.notifier).attestAge();
      context.pushReplacement(AppRoutes.signUpTerms);
      return;
    }
    ref.read(signUpDraftProvider.notifier).withdrawAge();
    setState(() {
      _blocked = true;
      _month = null;
      _year = null;
    });
    try {
      await ref.read(ageBlockStoreProvider).write(now.add(_blockDuration));
    } on Object {
      // See _readBlock.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signUpStart)),
      body: FutureBuilder<bool>(
        future: _initiallyBlocked,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const SizedBox.shrink();
          }
          if (_blocked || snapshot.data!) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.ageScreenUnderFourteen),
            );
          }
          return _question(context, l10n);
        },
      ),
    );
  }

  Widget _question(BuildContext context, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monthFormat = DateFormat.MMMM(locale);
    final currentYear = ref.read(clockProvider)().year;
    final month = _month;
    final year = _year;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.ageScreenQuestion),
          const SizedBox(height: 16),
          DropdownButton<int>(
            key: const Key('birthMonth'),
            hint: Text(l10n.ageScreenMonth),
            value: month,
            items: [
              for (var m = 1; m <= 12; m++)
                DropdownMenuItem(
                  value: m,
                  child: Text(monthFormat.format(DateTime(2000, m))),
                ),
            ],
            onChanged: (value) => setState(() => _month = value),
          ),
          DropdownButton<int>(
            key: const Key('birthYear'),
            hint: Text(l10n.ageScreenYear),
            value: year,
            items: [
              for (var y = currentYear; y >= currentYear - _yearRange; y--)
                DropdownMenuItem(value: y, child: Text('$y')),
            ],
            onChanged: (value) => setState(() => _year = value),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: month == null || year == null
                ? null
                : () => _submit(month, year),
            child: Text(l10n.continueAction),
          ),
        ],
      ),
    );
  }
}
