import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gifto/account/sign_out.dart';
import 'package:gifto/auth/auth_gateway.dart';
import 'package:gifto/core/l10n/app_localizations.dart';
import 'package:gifto/core/offline/offline_status.dart';
import 'package:gifto/events/event_client.dart';
import 'package:gifto/events/event_poll_client.dart';
import 'package:gifto/invitations/connections_client.dart';
import 'package:gifto/profile/me_client.dart';
import 'package:gifto/wishes/wish_amount.dart';
import 'package:gifto_api/api.dart' as generated;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  late final ProviderSubscription<AsyncValue<SignedInUser?>> _session;
  late final ProviderSubscription<OfflineStatus> _offline;
  final _amount = TextEditingController();
  final _currency = TextEditingController();
  SignedInUser? _user;
  MeProfile? _profile;
  List<ConnectionItem> _connections = [];
  List<generated.EventResponse>? _events;
  List<generated.EventPollResponse> _polls = [];
  final Map<String, Set<String>> _draftVotes = {};
  final List<DateTime> _options = [];
  final Set<String> _selected = {};
  final Map<String, List<generated.DrawExclusion>> _draftExclusions = {};
  DateTime? _date;
  String _kind = 'birthday';
  String? _beneficiary;
  String? _error;
  bool _busy = false;
  bool _editing = false;
  bool _yearly = false;
  bool _pollMode = false;
  int _generation = 0;
  Timer? _dayRefresh;

  @override
  void initState() {
    super.initState();
    _session = ref.listenManual(signedInUserProvider, (_, next) {
      final user = !next.isLoading && next is AsyncData<SignedInUser?>
          ? next.value
          : null;
      if (!identical(user, _user) || user == null) {
        _user = user;
        _clear();
        if (user != null) unawaited(_load());
      }
    }, fireImmediately: true);
    _offline = ref.listenManual(offlineStatusProvider, (previous, next) {
      if (next == OfflineStatus.offline) {
        _clear();
      } else if (previous == OfflineStatus.offline) {
        unawaited(_load());
      }
    });
  }

  @override
  void dispose() {
    _session.close();
    _offline.close();
    _dayRefresh?.cancel();
    _amount.dispose();
    _currency.dispose();
    super.dispose();
  }

  void _clear() {
    _generation++;
    _dayRefresh?.cancel();
    setState(() {
      _profile = null;
      _connections = [];
      _events = null;
      _polls = [];
      _draftVotes.clear();
      _options.clear();
      _selected.clear();
      _draftExclusions.clear();
      _amount.clear();
      _currency.clear();
      _date = null;
      _beneficiary = null;
      _error = null;
      _busy = false;
      _editing = false;
      _kind = 'birthday';
      _yearly = false;
      _pollMode = false;
    });
  }

  bool _current(int generation) =>
      mounted &&
      generation == _generation &&
      _user != null &&
      ref.read(offlineStatusProvider) == OfflineStatus.online;

  String _personName(generated.EventResponse event, AppLocalizations l10n) {
    if (event.beneficiaryId != null && event.beneficiaryId == _profile?.id) {
      return l10n.eventYou;
    }
    if (event.beneficiaryDisplayName?.trim().isNotEmpty == true) {
      return event.beneficiaryDisplayName!;
    }
    return l10n.eventUnnamedPerson;
  }

  Future<void> _load() async {
    if (_user == null ||
        ref.read(offlineStatusProvider) == OfflineStatus.offline) {
      return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _events = null;
    });
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_current(generation)) return;
      final profile = await ref.read(meClientProvider).get(token);
      if (!_current(generation)) return;
      final connections = await ref.read(connectionsClientProvider).get(token);
      if (!_current(generation)) return;
      final events = await ref.read(eventClientProvider).list(token);
      if (!_current(generation)) return;
      final polls = await ref.read(eventPollClientProvider).list(token);
      if (!_current(generation)) return;
      if (profile is MeLoadUnauthorized ||
          connections.result == ConnectionsResult.unauthorized ||
          events.result == EventResult.unauthorized ||
          polls.result == EventResult.unauthorized) {
        await signOut(ref);
        return;
      }
      if (profile is! MeLoaded ||
          connections.result != ConnectionsResult.loaded ||
          events.result != EventResult.loaded ||
          polls.result != EventResult.loaded) {
        throw StateError('Event data unavailable');
      }
      setState(() {
        _profile = profile.profile;
        _connections = connections.items;
        _events = events.events;
        _polls = polls.polls;
        _draftVotes
          ..clear()
          ..addEntries(
            polls.polls.map((poll) => MapEntry(poll.id, poll.myVotes.toSet())),
          );
        _currency.text = profile.profile.defaultCurrency ?? '';
        _busy = false;
      });
      _scheduleDayRefresh();
    } on Object {
      if (!_current(generation)) return;
      setState(() {
        _busy = false;
        _error = AppLocalizations.of(context).eventFailed;
      });
    }
  }

  void _scheduleDayRefresh() {
    _dayRefresh?.cancel();
    if (_events?.any((event) => event.yearly) != true) return;
    final now = DateTime.now().toUtc();
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    _dayRefresh = Timer(tomorrow.difference(now), () {
      if (!mounted || _editing) return;
      unawaited(_load());
    });
  }

  Future<void> _chooseDate() async {
    final generation = _generation;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (!_current(generation) || date == null) return;
    setState(() => _date = date);
  }

  String _dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  Future<void> _addOption() async {
    final generation = _generation;
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (!_current(generation) || date == null) return;
    if (_options.length < 20 &&
        !_options.any((item) => _dateKey(item) == _dateKey(date))) {
      setState(() => _options.add(date));
    }
  }

  Future<void> _create() async {
    if (_busy || _profile == null || !_current(_generation)) return;
    final l10n = AppLocalizations.of(context);
    final amount = parseWishAmount(_amount.text);
    final currency = _currency.text.trim().toUpperCase();
    if ((_pollMode ? _options.isEmpty : _date == null) ||
        amount == null ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
        (_kind == 'birthday' && _beneficiary == null)) {
      setState(() => _error = l10n.eventInvalid);
      return;
    }
    final generation = _generation;
    setState(() {
      _busy = true;
      _error = null;
    });
    EventReply result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_current(generation)) return;
      if (_pollMode) {
        final poll = await ref
            .read(eventPollClientProvider)
            .create(
              token,
              _selected.toList(),
              _options.toList(),
              amount,
              currency,
            );
        result = EventReply(poll.result);
      } else {
        result = await ref
            .read(eventClientProvider)
            .create(
              token,
              generated.CreateEventRequest(
                kind: _kind,
                beneficiaryId: _kind == 'birthday' ? _beneficiary : null,
                participantIds: _selected.toList(),
                date: _date!,
                targetTenThousandths: amount,
                currency: currency,
                yearly: _yearly,
              ),
            );
      }
    } on Object {
      result = const EventReply(EventResult.failed);
    }
    if (!mounted || !_current(generation)) return;
    if (result.result == EventResult.unauthorized) {
      await signOut(ref);
      return;
    }
    if (result.result != EventResult.created) {
      setState(() {
        _busy = false;
        _error = result.result == EventResult.invalid
            ? l10n.eventInvalid
            : l10n.eventFailed;
      });
      return;
    }
    setState(() {
      _busy = false;
      _editing = false;
      _selected.clear();
      _amount.clear();
      _date = null;
      _beneficiary = null;
      _yearly = false;
      _pollMode = false;
      _options.clear();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.eventCreated)));
    await _load();
  }

  Future<void> _pollAction(
    generated.EventPollResponse poll, {
    DateTime? chosen,
  }) async {
    if (_busy || !_current(_generation)) return;
    final generation = _generation;
    final l10n = AppLocalizations.of(context);
    if (chosen != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.pollTitle),
          content: Text(l10n.pollConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.pollChoose),
            ),
          ],
        ),
      );
      if (confirmed != true || !_current(generation)) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    EventPollReply result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_current(generation)) return;
      final client = ref.read(eventPollClientProvider);
      result = chosen == null
          ? await client.vote(
              token,
              poll.id,
              poll.options
                  .where(
                    (option) =>
                        _draftVotes[poll.id]!.contains(_dateKey(option.date)),
                  )
                  .map((option) => option.date)
                  .toList(),
            )
          : await client.finalize(token, poll.id, chosen);
    } on Object {
      result = const EventPollReply(EventResult.failed);
    }
    if (!_current(generation)) return;
    if (result.result == EventResult.unauthorized) {
      await signOut(ref);
    } else if (result.result == EventResult.created) {
      await _load();
    } else {
      setState(() {
        _busy = false;
        _error = l10n.eventFailed;
      });
    }
  }

  Future<void> _draw(generated.EventResponse event, {required bool run}) async {
    if (_busy || !_current(_generation)) return;
    final generation = _generation;
    final l10n = AppLocalizations.of(context);
    var exclusions = <generated.DrawExclusion>[];
    if (run) {
      final selected = await _chooseExclusions(event, generation, l10n);
      if (selected == null || !_current(generation)) return;
      exclusions = selected;
      _draftExclusions[event.id] = exclusions;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    EventReply result;
    try {
      final token = await ref.read(authGatewayProvider).freshIdToken();
      if (!_current(generation)) return;
      final client = ref.read(eventClientProvider);
      result = run
          ? exclusions.isEmpty
                ? await client.runDraw(token, event.id)
                : await client.runDrawWithExclusions(
                    token,
                    event.id,
                    exclusions,
                  )
          : await client.getMyDraw(token, event.id);
    } on Object {
      result = const EventReply(EventResult.failed);
    }
    if (!mounted || !_current(generation)) return;
    if (result.result == EventResult.unauthorized) {
      await signOut(ref);
      return;
    }
    setState(() => _busy = false);
    if (result.result == EventResult.drawn) {
      _draftExclusions.remove(event.id);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.eventDrawn)));
    } else if (result.result == EventResult.loaded &&
        result.recipient != null) {
      final name = result.recipient!.recipientDisplayName;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.eventMyRecipient),
          content: Text(
            name?.trim().isNotEmpty == true ? name! : l10n.eventUnnamedPerson,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        ),
      );
    } else {
      setState(() {
        _error = switch (result.result) {
          EventResult.unavailable => l10n.eventDrawUnavailable,
          EventResult.conflict => l10n.eventDrawConflict,
          EventResult.impossible => l10n.eventDrawImpossible,
          _ => l10n.eventFailed,
        };
      });
    }
  }

  Future<List<generated.DrawExclusion>?> _chooseExclusions(
    generated.EventResponse event,
    int generation,
    AppLocalizations l10n,
  ) {
    final rules = List<generated.DrawExclusion>.of(
      _draftExclusions[event.id] ?? [],
    );
    String? giver;
    String? recipient;
    var mutual = false;
    String rawName(String id) {
      if (id == _profile?.id) return l10n.eventYou;
      for (final connection in _connections) {
        if (connection.id == id) {
          return connection.displayName?.trim().isNotEmpty == true
              ? connection.displayName!
              : l10n.connectionUnnamed;
        }
      }
      return l10n.eventUnnamedPerson;
    }

    String name(String id) {
      final label = rawName(id);
      final ambiguous =
          event.participantIds
              .where((other) => rawName(other) == label)
              .length >
          1;
      return ambiguous ||
              label == l10n.eventUnnamedPerson ||
              label == l10n.connectionUnnamed
          ? '$label ($id)'
          : label;
    }

    return showDialog<List<generated.DrawExclusion>>(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          ref.watch(signedInUserProvider);
          ref.watch(offlineStatusProvider);
          if (!_current(generation)) {
            return AlertDialog(
              content: Text(l10n.eventOffline),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancelAction),
                ),
              ],
            );
          }
          return StatefulBuilder(
            builder: (context, update) => AlertDialog(
              title: Text(l10n.eventDraw),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.eventDrawConfirm),
                    Text(l10n.eventExclusionHelp),
                    if (event.participantIds.length > 128)
                      Text(l10n.eventExclusionLimit)
                    else ...[
                      DropdownButtonFormField<String>(
                        key: ValueKey('exclusion-giver-$giver'),
                        initialValue: giver,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.eventExclusionGiver,
                        ),
                        items: [
                          for (final id in event.participantIds)
                            DropdownMenuItem(
                              value: id,
                              child: Text(
                                name(id),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => update(() {
                          giver = value;
                          if (recipient == value) recipient = null;
                        }),
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey('exclusion-recipient-$giver-$recipient'),
                        initialValue: recipient,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.eventExclusionRecipient,
                        ),
                        items: [
                          for (final id in event.participantIds.where(
                            (id) => id != giver,
                          ))
                            DropdownMenuItem(
                              value: id,
                              child: Text(
                                name(id),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => update(() => recipient = value),
                      ),
                      CheckboxListTile(
                        key: const Key('exclusionMutual'),
                        contentPadding: EdgeInsets.zero,
                        value: mutual,
                        onChanged: (value) =>
                            update(() => mutual = value ?? false),
                        title: Text(l10n.eventExclusionMutual),
                      ),
                      TextButton(
                        key: const Key('addExclusion'),
                        onPressed:
                            giver == null ||
                                recipient == null ||
                                rules.length + (mutual ? 2 : 1) > 4096
                            ? null
                            : () => update(() {
                                final pair = generated.DrawExclusion(
                                  giverId: giver!,
                                  recipientId: recipient!,
                                );
                                if (!rules.contains(pair)) rules.add(pair);
                                if (mutual) {
                                  final reverse = generated.DrawExclusion(
                                    giverId: recipient!,
                                    recipientId: giver!,
                                  );
                                  if (!rules.contains(reverse)) {
                                    rules.add(reverse);
                                  }
                                }
                                giver = null;
                                recipient = null;
                              }),
                        child: Text(l10n.eventExclusionAdd),
                      ),
                      for (final rule in rules)
                        ListTile(
                          title: Text(
                            '${name(rule.giverId)} → ${name(rule.recipientId)}',
                          ),
                          trailing: IconButton(
                            tooltip: l10n.eventExclusionRemove,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => update(() => rules.remove(rule)),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancelAction),
                ),
                FilledButton(
                  key: const Key('confirmDraw'),
                  onPressed: giver != null || recipient != null
                      ? null
                      : () => Navigator.pop(context, rules),
                  child: Text(l10n.eventDraw),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = ref.watch(offlineStatusProvider) == OfflineStatus.offline;
    final locale = Localizations.localeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.eventsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (offline) Text(l10n.eventOffline),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          if (!offline && _events == null && !_busy)
            TextButton(onPressed: _load, child: Text(l10n.retryAction)),
          if (_events != null && !_editing) ...[
            if (_events!.isEmpty && _polls.isEmpty) Text(l10n.eventEmpty),
            for (final poll in _polls) ...[
              ListTile(
                title: Text('${l10n.eventExchange} — ${l10n.pollTitle}'),
              ),
              for (final option in poll.options)
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        key: Key(
                          'pollVote-${poll.id}-${_dateKey(option.date)}',
                        ),
                        value: _draftVotes[poll.id]!.contains(
                          _dateKey(option.date),
                        ),
                        onChanged: offline || _busy
                            ? null
                            : (value) => setState(() {
                                if (value == true) {
                                  _draftVotes[poll.id]!.add(
                                    _dateKey(option.date),
                                  );
                                } else {
                                  _draftVotes[poll.id]!.remove(
                                    _dateKey(option.date),
                                  );
                                }
                              }),
                        title: Text(
                          DateFormat.yMMMd(locale.toString())
                              .format(option.date),
                        ),
                        subtitle: Text(
                          '${option.count} ${l10n.pollVotes}'
                          '${option.count > 0 && poll.options.every((other) => option.count >= other.count) ? ' · ${l10n.pollMost}' : ''}',
                        ),
                      ),
                    ),
                    if (poll.organizerId == _profile?.id)
                      TextButton(
                        onPressed: offline || _busy
                            ? null
                            : () => _pollAction(poll, chosen: option.date),
                        child: Text(l10n.pollChoose),
                      ),
                  ],
                ),
              TextButton(
                key: Key('savePollVotes-${poll.id}'),
                onPressed: offline || _busy ? null : () => _pollAction(poll),
                child: Text(l10n.pollSaveVotes),
              ),
            ],
            for (final event in _events!) ...[
              ListTile(
                title: Text(
                  event.kind == 'birthday'
                      ? '${l10n.eventBirthday} — ${_personName(event, l10n)}'
                      : l10n.eventExchange,
                ),
                subtitle: Text(
                  '${DateFormat.yMMMd(locale.toString()).format(event.nextOccurrence ?? event.date)}'
                  '${event.yearly ? ' · ${l10n.eventYearly}' : ''} · '
                  '${formatWishAmount(event.targetTenThousandths, french: locale.languageCode == 'fr')} ${event.currency}',
                ),
              ),
              if (event.kind == 'exchange')
                Wrap(
                  children: [
                    if (event.organizerId == _profile?.id)
                      TextButton(
                        key: Key('runDraw-${event.id}'),
                        onPressed: offline || _busy
                            ? null
                            : () => _draw(event, run: true),
                        child: Text(l10n.eventDraw),
                      ),
                    TextButton(
                      key: Key('viewDraw-${event.id}'),
                      onPressed: offline || _busy
                          ? null
                          : () => _draw(event, run: false),
                      child: Text(l10n.eventMyRecipient),
                    ),
                  ],
                ),
            ],
            FilledButton(
              key: const Key('createEvent'),
              onPressed: offline || _busy
                  ? null
                  : () => setState(() => _editing = true),
              child: Text(l10n.eventCreate),
            ),
          ],
          if (_editing && _profile != null) ...[
            DropdownButtonFormField<String>(
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.eventsTitle),
              items: [
                DropdownMenuItem(
                  value: 'birthday',
                  child: Text(l10n.eventBirthday),
                ),
                DropdownMenuItem(
                  value: 'exchange',
                  child: Text(l10n.eventExchange),
                ),
              ],
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                      _kind = value!;
                      _beneficiary = null;
                      _pollMode = false;
                    }),
            ),
            Text(l10n.eventParticipants),
            CheckboxListTile(
              value: true,
              onChanged: null,
              title: Text(l10n.eventYou),
            ),
            for (final connection in _connections)
              CheckboxListTile(
                key: Key('eventParticipant-${connection.id}'),
                value: _selected.contains(connection.id),
                title: Text(
                  connection.displayName?.trim().isNotEmpty == true
                      ? connection.displayName!
                      : l10n.connectionUnnamed,
                ),
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        if (value == true) {
                          _selected.add(connection.id);
                        } else {
                          _selected.remove(connection.id);
                          if (_beneficiary == connection.id) {
                            _beneficiary = null;
                          }
                        }
                      }),
              ),
            if (_kind == 'birthday')
              DropdownButtonFormField<String>(
                key: ValueKey('beneficiary-${_selected.join(',')}'),
                initialValue: _beneficiary,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.eventBeneficiary),
                items: [
                  DropdownMenuItem(
                    value: _profile!.id,
                    child: Text(l10n.eventYou),
                  ),
                  for (final connection in _connections.where(
                    (item) => _selected.contains(item.id),
                  ))
                    DropdownMenuItem(
                      value: connection.id,
                      child: Text(
                        connection.displayName?.trim().isNotEmpty == true
                            ? connection.displayName!
                            : l10n.connectionUnnamed,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _beneficiary = value),
              ),
            if (_kind == 'exchange')
              CheckboxListTile(
                key: const Key('pollMode'),
                value: _pollMode,
                onChanged: _busy || offline
                    ? null
                    : (value) => setState(() {
                        _pollMode = value ?? false;
                        _yearly = false;
                      }),
                title: Text(l10n.pollCreate),
              ),
            if (_pollMode) ...[
              for (final option in _options)
                ListTile(
                  title: Text(
                    DateFormat.yMMMd(locale.toString()).format(option),
                  ),
                  trailing: IconButton(
                    onPressed: _busy || offline
                        ? null
                        : () => setState(() => _options.remove(option)),
                    icon: const Icon(Icons.delete_outline),
                    tooltip: MaterialLocalizations.of(context)
                        .deleteButtonTooltip,
                  ),
                ),
              TextButton(
                key: const Key('addPollDate'),
                onPressed: _busy || offline || _options.length >= 20
                    ? null
                    : _addOption,
                child: Text(l10n.pollAddDate),
              ),
            ] else ...[
              TextButton(
                key: const Key('eventDate'),
                onPressed: _busy || offline ? null : _chooseDate,
                child: Text(
                  _date == null
                      ? l10n.eventDate
                      : DateFormat.yMMMd(locale.toString()).format(_date!),
                ),
              ),
              CheckboxListTile(
                key: const Key('eventYearly'),
                value: _yearly,
                onChanged: _busy || offline
                    ? null
                    : (value) => setState(() => _yearly = value ?? false),
                title: Text(l10n.eventYearly),
              ),
            ],
            TextField(
              key: const Key('eventAmount'),
              controller: _amount,
              enabled: !_busy && !offline,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l10n.eventTarget),
            ),
            TextField(
              key: const Key('eventCurrency'),
              controller: _currency,
              enabled: !_busy && !offline,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: l10n.currencyTitle,
                helperText: l10n.currencyHint,
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      setState(() => _editing = false);
                      unawaited(_load());
                    },
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              key: const Key('saveEvent'),
              onPressed: _busy || offline ? null : _create,
              child: Text(l10n.eventCreate),
            ),
          ],
        ],
      ),
    );
  }
}
