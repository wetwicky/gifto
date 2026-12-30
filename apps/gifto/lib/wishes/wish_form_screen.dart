import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/profile/me_profile.dart';
import 'package:gifto/wishes/list_detail.dart';
import 'package:gifto/wishes/wish_rules.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto/wishes/wishes_client.dart';
import 'package:gifto/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Add-wish ([wishId] null) and edit-wish ([wishId] non-null) form.
/// Used for /lists/:listId/wishes/new and /lists/:listId/wishes/:wishId/edit.
class WishFormScreen extends ConsumerStatefulWidget {
  const WishFormScreen({required this.listId, this.wishId, super.key});

  final String listId;
  final String? wishId;

  @override
  ConsumerState<WishFormScreen> createState() => _WishFormScreenState();
}

class _WishFormScreenState extends ConsumerState<WishFormScreen> {
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  final _amountController = TextEditingController();
  final _currencyController = TextEditingController();
  final _linkControllers = <TextEditingController>[];
  bool _prefilled = false;
  bool _currencyInitialized = false;
  bool _saving = false;
  String? _nameError;
  String? _notesError;
  String? _linksError;
  String? _amountError;
  String? _currencyError;
  String? _generalError;

  bool get _editing => widget.wishId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _amountController.dispose();
    _currencyController.dispose();
    for (final controller in _linkControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _replaceLinks(List<String> links) {
    final old = List<TextEditingController>.of(_linkControllers);
    _linkControllers
      ..clear()
      ..addAll(links.map((link) => TextEditingController(text: link)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in old) {
        controller.dispose();
      }
    });
  }

  void _loadAmount(WishPrice? amount) {
    _amountController.text = amount == null
        ? ''
        : formatWishAmount(
            amount.tenThousandths,
            french: Localizations.localeOf(context).languageCode == 'fr',
          );
    if (amount != null) {
      _currencyController.text = amount.currency;
      _currencyInitialized = true;
    }
  }

  WishItem? _findWish(ListDetailState? state) {
    if (state is! ListDetailReady) {
      return null;
    }
    for (final wish in state.detail.wishes) {
      if (wish.id == widget.wishId) {
        return wish;
      }
    }
    return null;
  }

  String _nameMessage(AppLocalizations l10n, WishNameCheck check) =>
      switch (check) {
        WishNameRequired() => l10n.wishNameRequired,
        WishNameTooLong() => l10n.wishNameTooLong,
        WishNameInvalidCharacters() => l10n.wishNameInvalidCharacters,
        WishNameValid() => '',
      };

  String _notesMessage(AppLocalizations l10n, WishNotesCheck check) =>
      switch (check) {
        WishNotesTooLong() => l10n.wishNotesTooLong,
        WishNotesInvalidCharacters() => l10n.wishNotesInvalidCharacters,
        WishNotesValid() => '',
      };

  String _nameReasonMessage(AppLocalizations l10n, String? reason) =>
      switch (reason) {
        'required' || 'empty' => l10n.wishNameRequired,
        'too_long' => l10n.wishNameTooLong,
        'invalid_characters' => l10n.wishNameInvalidCharacters,
        _ => l10n.wishSaveFailed,
      };

  String _notesReasonMessage(AppLocalizations l10n, String? reason) =>
      switch (reason) {
        'too_long' => l10n.wishNotesTooLong,
        'invalid_characters' => l10n.wishNotesInvalidCharacters,
        _ => l10n.wishSaveFailed,
      };

  void _leaveToDetail(String? message) {
    final messenger = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.listDetailPath(widget.listId));
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _leaveToLists(String message) {
    final messenger = ScaffoldMessenger.of(context);
    context.go('/');
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_saving || ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final nameCheck = checkWishName(_nameController.text);
    final notesCheck = checkWishNotes(_notesController.text);
    final amountText = _amountController.text.trim();
    final tenThousandths = amountText.isEmpty
        ? null
        : parseWishAmount(amountText);
    final currency = _currencyController.text.trim().toUpperCase();
    final invalidAmount = amountText.isNotEmpty && tenThousandths == null;
    final invalidCurrency =
        amountText.isNotEmpty && !RegExp(r'^[A-Z]{3}$').hasMatch(currency);
    final links = _linkControllers
        .map((controller) => controller.text.trim())
        .where((link) => link.isNotEmpty)
        .toList();
    final invalidLink = links.any((link) {
      final uri = Uri.tryParse(link);
      return uri == null ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          (uri.scheme != 'http' && uri.scheme != 'https');
    });
    if (nameCheck is! WishNameValid ||
        notesCheck is! WishNotesValid ||
        invalidLink ||
        invalidAmount ||
        invalidCurrency) {
      setState(() {
        _nameError = nameCheck is WishNameValid
            ? null
            : _nameMessage(l10n, nameCheck);
        _notesError = notesCheck is WishNotesValid
            ? null
            : _notesMessage(l10n, notesCheck);
        _linksError = invalidLink ? l10n.wishLinksInvalid : null;
        _amountError = invalidAmount ? l10n.wishAmountInvalid : null;
        _currencyError = invalidCurrency ? l10n.wishCurrencyInvalid : null;
        _generalError = null;
      });
      return;
    }

    final currentWish = _editing
        ? _findWish(ref.read(listDetailProvider(widget.listId)).value)
        : null;
    if (_editing && currentWish == null) {
      _leaveToDetail(l10n.wishGone);
      return;
    }

    setState(() {
      _saving = true;
      _nameError = null;
      _notesError = null;
      _linksError = null;
      _amountError = null;
      _currencyError = null;
      _generalError = null;
    });

    final client = ref.read(wishesClientProvider);
    WishWriteOutcome outcome;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!mounted) return;
      if (ref.read(offlineStatusProvider) == OfflineStatus.offline) {
        setState(() => _saving = false);
        return;
      }
      outcome = currentWish == null
          ? await client.create(
              token,
              widget.listId,
              name: nameCheck.value,
              notes: notesCheck.value,
              links: links,
              amount: tenThousandths == null
                  ? null
                  : WishPrice(tenThousandths, currency),
            )
          : await client.update(
              token,
              widget.listId,
              currentWish.id,
              ifMatch: currentWish.etag,
              name: nameCheck.value,
              notes: notesCheck.value,
              links: links,
              amount: tenThousandths == null
                  ? null
                  : WishPrice(tenThousandths, currency),
            );
    } on Object {
      outcome = const WishWriteFailed();
    }
    if (!mounted) {
      return;
    }

    final detailNotifier = ref.read(listDetailProvider(widget.listId).notifier);
    switch (outcome) {
      case WishWritten(:final wish):
        if (currentWish == null) {
          detailNotifier.added(wish);
          _leaveToDetail(l10n.wishAdded);
        } else {
          detailNotifier.updated(wish);
          _leaveToDetail(l10n.wishUpdated);
        }
      case WishWriteInvalid(:final field, :final reason):
        setState(() {
          _saving = false;
          if (field == 'notes') {
            _notesError = _notesReasonMessage(l10n, reason);
          } else if (field == 'links') {
            _linksError = l10n.wishLinksInvalid;
          } else if (field == 'amount') {
            if (reason == 'invalid') {
              _amountError = l10n.wishAmountInvalid;
            } else {
              _currencyError = l10n.wishCurrencyInvalid;
            }
          } else {
            _nameError = _nameReasonMessage(l10n, reason);
          }
        });
      case WishWriteLimitReached():
        await detailNotifier.refreshed();
        if (mounted) {
          setState(() {
            _saving = false;
            _generalError = l10n.wishLimitReached;
          });
        }
      case WishWriteConflict():
        final reloaded = await detailNotifier.refreshed();
        if (!mounted) {
          return;
        }
        if (reloaded is ListDetailSignedOut) {
          await signOut(ref);
          return;
        }
        if (reloaded is ListDetailGone) {
          _leaveToLists(l10n.listGone);
          return;
        }
        final fresh = _findWish(reloaded);
        if (fresh == null) {
          _leaveToDetail(l10n.wishGone);
          return;
        }
        setState(() {
          _saving = false;
          _nameController.text = fresh.name;
          _notesController.text = fresh.notes ?? '';
          _replaceLinks(fresh.links);
          _loadAmount(fresh.amount);
          _generalError = l10n.wishEditConflict;
        });
      case WishWriteNotFound():
        if (!_editing) {
          _leaveToLists(l10n.listGone);
          return;
        }
        final reloaded = await detailNotifier.refreshed();
        if (!mounted) {
          return;
        }
        if (reloaded is ListDetailGone) {
          _leaveToLists(l10n.listGone);
        } else {
          _leaveToDetail(l10n.wishGone);
        }
      case WishWriteOnboardingRequired():
        await ref.read(meProfileProvider.notifier).reload();
        if (mounted) {
          context.go('/');
        }
      case WishWriteUnauthorized():
        await signOut(ref);
      case WishWriteFailed():
        setState(() {
          _saving = false;
          _generalError = l10n.wishSaveFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final detailAsync = _editing
        ? ref.watch(listDetailProvider(widget.listId))
        : null;
    final profile = ref.watch(meProfileProvider).value;
    if (!_currencyInitialized && profile is MeReady) {
      _currencyController.text = profile.profile.defaultCurrency ?? '';
      _currencyInitialized = true;
    }

    if (_editing && !_prefilled && detailAsync is AsyncData<ListDetailState>) {
      final state = detailAsync.value;
      if (state is ListDetailReady) {
        final existing = _findWish(state);
        if (existing != null) {
          _prefilled = true;
          _nameController.text = existing.name;
          _notesController.text = existing.notes ?? '';
          _replaceLinks(existing.links);
          _loadAmount(existing.amount);
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _leaveToDetail(l10n.wishGone);
            }
          });
        }
      } else if (state is ListDetailGone) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _leaveToLists(l10n.listGone);
          }
        });
      }
    }

    final loadingEdit =
        _editing && !_prefilled && detailAsync is AsyncLoading<ListDetailState>;

    final errorColor = Theme.of(context).colorScheme.error;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.editWishTitle : l10n.addWishTitle),
      ),
      body: loadingEdit
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _nameController,
                    builder: (context, value, _) {
                      final count = wishNameLength(value.text);
                      return TextField(
                        key: const Key('wishNameField'),
                        controller: _nameController,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: l10n.wishNameLabel,
                          helperText: l10n.wishNameHint,
                          counterText: l10n.characterCounter(
                            count,
                            wishNameMaxCharacters,
                          ),
                        ),
                      );
                    },
                  ),
                  if (_nameError != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _nameError!,
                          style: TextStyle(color: errorColor),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _notesController,
                    builder: (context, value, _) {
                      final count = wishNotesLength(value.text);
                      return TextField(
                        key: const Key('wishNotesField'),
                        controller: _notesController,
                        enabled: !_saving,
                        minLines: 3,
                        maxLines: 8,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          labelText: l10n.wishNotesLabel,
                          helperText: l10n.wishNotesHint,
                          counterText: l10n.characterCounter(
                            count,
                            wishNotesMaxCharacters,
                          ),
                        ),
                      );
                    },
                  ),
                  if (_notesError != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _notesError!,
                          style: TextStyle(color: errorColor),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('wishAmountField'),
                    controller: _amountController,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.wishAmountLabel,
                      helperText: l10n.wishAmountHint,
                      errorText: _amountError,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('wishCurrencyField'),
                    controller: _currencyController,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => _currencyInitialized = true,
                    decoration: InputDecoration(
                      labelText: l10n.wishCurrencyLabel,
                      helperText: l10n.currencyHint,
                      errorText: _currencyError,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.wishLinksLabel),
                  for (final controller in _linkControllers)
                    Row(
                      key: ObjectKey(controller),
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller,
                            enabled: !_saving,
                            keyboardType: TextInputType.url,
                            decoration: InputDecoration(
                              labelText: l10n.wishLinkLabel,
                              hintText: 'https://example.com',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.wishLinkRemove,
                          onPressed: _saving
                              ? null
                              : () {
                                  setState(
                                    () => _linkControllers.remove(controller),
                                  );
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => controller.dispose(),
                                  );
                                },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  if (_linksError != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _linksError!,
                        style: TextStyle(color: errorColor),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const Key('addWishLink'),
                      onPressed: _saving
                          ? null
                          : () {
                              setState(
                                () => _linkControllers.add(
                                  TextEditingController(),
                                ),
                              );
                            },
                      icon: const Icon(Icons.add_link),
                      label: Text(l10n.wishLinkAdd),
                    ),
                  ),
                  if (_generalError != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _generalError!,
                          style: TextStyle(color: errorColor),
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 8,
                    overflowSpacing: 8,
                    children: [
                      TextButton(
                        onPressed: _saving ? null : () => _leaveToDetail(null),
                        child: Text(l10n.cancelAction),
                      ),
                      FilledButton(
                        key: const Key('wishSubmitButton'),
                        onPressed: (_saving || offline) ? null : _submit,
                        child: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _editing ? l10n.saveAction : l10n.addWishSubmit,
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
