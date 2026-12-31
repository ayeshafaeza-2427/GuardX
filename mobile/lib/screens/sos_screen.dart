import 'package:battery_plus/battery_plus.dart';
import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../services/emergency_native_service.dart';
import '../services/emergency_recorder_service.dart';
import '../services/offline_sync_service.dart';
import '../widgets/emergency_sos_button.dart';
import '../widgets/guardx_components.dart';

class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key, this.autoTrigger = false});
  final bool autoTrigger;

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _native = EmergencyNativeService();
  final _offline = OfflineSyncService();
  final _recorder = EmergencyRecorderService();

  bool _silentMode = false;
  bool _recordVideo = false;
  bool _busy = false;
  bool _isActivating = false;
  bool _activeLocal = false;
  bool _isRecording = false;
  int _pendingCount = 0;
  int? _batteryLevel;
  String? _statusMessage;
  String? _recordingNote;
  String? _smsBodyPreview;
  CachedLocation? _lastLoc;
  SosEventModel? _currentEvent;
  List<NativeSmsResult> _smsResults = const [];
  List<ContactModel> _lastContacts = const [];

  @override
  void initState() {
    super.initState();
    _restoreLocalState();
    if (widget.autoTrigger) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _activateOneTapSos());
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _restoreLocalState() async {
    final pending = await _offline.getPendingQueue();
    final lastLoc = await _offline.getLastLocation();
    final activeSnap = await _offline.getActiveIncidentSnapshot();
    int? bat;
    try {
      bat = await Battery().batteryLevel;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _pendingCount = pending.length;
      _lastLoc = lastLoc;
      _batteryLevel = bat;
      if (activeSnap != null) {
        _activeLocal = true;
        _statusMessage =
            'Restored active emergency session from device storage.';
      }
    });
  }

  Future<CachedLocation?> _captureBestLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (enabled) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 6),
            ),
          );
          final cached = CachedLocation(
            latitude: pos.latitude,
            longitude: pos.longitude,
            accuracyMeters: pos.accuracy,
            timestamp: DateTime.now(),
          );
          await _offline.saveLastLocation(cached);
          return cached;
        }
      }
    } catch (_) {}
    // Offline/GPS-unavailable fallback to last known cached location
    return _offline.getLastLocation();
  }

  Future<List<ContactModel>> _loadTrustedContacts() async {
    final authed = ref.read(authControllerProvider).isAuthenticated;
    if (authed) {
      try {
        final res = await ref.read(apiClientProvider).get('/contacts');
        if (res.data is List) {
          final parsed = (res.data as List)
              .whereType<Map>()
              .map((e) => ContactModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          await _offline.cacheContacts(parsed);
          return parsed;
        }
      } catch (_) {}
    }
    return _offline.getCachedContacts();
  }

  /// Immediate ONE-TAP SOS emergency workflow (zero hold delay, zero mandatory countdown).
  Future<void> _activateOneTapSos() async {
    if (_isActivating) return;
    _isActivating = true;
    final triggeredAt = DateTime.now();
    final user = ref.read(authControllerProvider).user;
    final userName = user?.fullName ?? 'GuardX User';

    setState(() {
      _busy = true;
      _activeLocal = true;
      _statusMessage = 'Emergency workflow started immediately…';
      _recordingNote = null;
      _smsResults = const [];
    });

    final clientEventId = 'sos-${triggeredAt.millisecondsSinceEpoch}';
    await _offline.saveActiveIncidentSnapshot({
      'client_event_id': clientEventId,
      'triggered_at': triggeredAt.toIso8601String(),
      'mode': _silentMode ? 'silent' : 'standard',
    });

    // 1. Start camera/mic recording in parallel (NEVER blocks SOS if denied or failed)
    if (_recordVideo) {
      _recorder.startRecording().then((rec) {
        if (!mounted) return;
        setState(() {
          _isRecording = rec.isRecording;
          _recordingNote = rec.isRecording
              ? 'Recording video & audio locally (stop to encrypt & upload).'
              : rec.error;
        });
      });
    }

    // 2. Capture best GPS (or last known cached location)
    final loc = await _captureBestLocation();
    final contacts = await _loadTrustedContacts();
    final smsRecipients = contacts
        .where((c) => c.smsEnabled && c.phone.trim().isNotEmpty)
        .toList();

    // 3. Account-based Guardian Circle alerts happen server-side via /sos/activate.
    //    No direct SMS sending is performed (Play Protect safe).
    final smsBody = EmergencyNativeService.buildEmergencySmsBody(
      userName: userName,
      latitude: loc?.latitude,
      longitude: loc?.longitude,
      locationTimestamp: loc?.timestamp,
      triggeredAt: triggeredAt,
      silent: _silentMode,
    );
    final smsLogs = <NativeSmsResult>[];

    if (mounted) {
      setState(() {
        _lastLoc = loc;
        _lastContacts = smsRecipients;
        _smsBodyPreview = smsBody;
        _smsResults = smsLogs;
      });
    }

    // 4. Notify backend when internet is available, OR persist to offline queue for sync
    final authed = ref.read(authControllerProvider).isAuthenticated;
    final payload = {
      'mode': _silentMode ? 'silent' : 'standard',
      'location_permission_granted': loc != null,
      'latitude': loc?.latitude,
      'longitude': loc?.longitude,
      'accuracy_meters': loc?.accuracyMeters,
      'location_label': loc != null
          ? 'GPS ${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}'
          : 'Location unavailable on device',
      'is_simulated': false,
      'share_duration_minutes': 120,
    };

    var onlineSaved = false;
    if (authed) {
      try {
        final res = await ref
            .read(apiClientProvider)
            .post('/sos/activate', data: payload);
        final ev =
            SosEventModel.fromJson(Map<String, dynamic>.from(res.data as Map));
        if (smsLogs.isNotEmpty) {
          try {
            await ref.read(apiClientProvider).post(
                  '/sos/${ev.id}/sms-status',
                  data: smsLogs.map((e) => e.toJson()).toList(),
                );
          } catch (_) {}
        }
        onlineSaved = true;
        if (mounted) {
          setState(() {
            _currentEvent = ev;
            _statusMessage =
                'SOS incident active. Guardian Circle notified in-app; use the button below to open your Messages app for SMS.';
          });
        }
        ref.invalidate(activeSosProvider);
        ref.invalidate(sosHistoryProvider);
      } catch (_) {
        onlineSaved = false;
      }
    }

    if (!onlineSaved) {
      await _offline.enqueue(
        PendingOfflineItem(
          id: clientEventId,
          type: 'sos_sync',
          createdAt: triggeredAt.toIso8601String(),
          payload: {
            'client_event_id': clientEventId,
            'mode': _silentMode ? 'silent' : 'offline_sms',
            'status': 'active',
            'latitude': loc?.latitude,
            'longitude': loc?.longitude,
            'accuracy_meters': loc?.accuracyMeters,
            'location_label': payload['location_label'],
            'is_simulated': false,
            'triggered_at': triggeredAt.toIso8601String(),
            'sms_logs': smsLogs.map((e) => e.toJson()).toList(),
          },
        ),
      );
      final q = await _offline.getPendingQueue();
      if (mounted) {
        setState(() {
          _pendingCount = q.length;
          _statusMessage = authed
              ? 'Offline or server unreachable. Incident saved locally & queued for sync.'
              : 'Local SOS active. Sign in when online to sync incident history to GuardX.';
        });
      }
    }

    if (mounted) {
      setState(() => _busy = false);
    }
    _isActivating = false;
  }

  Future<void> _stopAndSaveRecording() async {
    final rec = await _recorder.stopAndSaveLocal(eventId: _currentEvent?.id);
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _recordingNote = rec.savedPath != null
          ? 'Video saved locally. Attempting encrypted upload…'
          : rec.error;
    });
    if (rec.savedPath == null) return;

    final authed = ref.read(authControllerProvider).isAuthenticated;
    if (authed) {
      try {
        final form = FormData.fromMap({
          'title': 'SOS Video Evidence',
          'media_type': 'video',
          'event_id': _currentEvent?.id ?? '',
          'notes': 'Recorded during GuardX SOS activation.',
          'file': await MultipartFile.fromFile(
            rec.savedPath!,
            filename: rec.savedPath!.split(RegExp(r'[/\\]')).last,
          ),
        });
        await ref.read(apiClientProvider).post('/evidence/upload', data: form);
        ref.invalidate(evidenceProvider);
        if (mounted) {
          setState(() => _recordingNote =
              'Emergency video encrypted & uploaded to your Evidence Vault.');
        }
        return;
      } catch (_) {}
    }
    // Queue for upload when internet returns
    await _offline.enqueue(
      PendingOfflineItem(
        id: 'vid-${DateTime.now().millisecondsSinceEpoch}',
        type: 'evidence_upload',
        createdAt: DateTime.now().toIso8601String(),
        payload: {
          'file_path': rec.savedPath!,
          'title': 'SOS Video Evidence',
          'media_type': 'video',
          'event_id': _currentEvent?.id ?? '',
          'notes': 'Recorded offline during GuardX SOS; uploaded on reconnect.',
        },
      ),
    );
    final q = await _offline.getPendingQueue();
    if (mounted) {
      setState(() {
        _pendingCount = q.length;
        _recordingNote =
            'Offline: video saved locally & queued for encrypted Vault upload.';
      });
    }
  }

  Future<void> _syncQueue() async {
    setState(() => _busy = true);
    final res = await _offline.syncPending(ref.read(apiClientProvider));
    ref.invalidate(activeSosProvider);
    ref.invalidate(sosHistoryProvider);
    ref.invalidate(evidenceProvider);
    if (mounted) {
      setState(() {
        _pendingCount = res.remaining;
        _busy = false;
        _statusMessage = res.synced > 0
            ? 'Synced ${res.synced} pending emergency record(s). ${res.remaining} remaining.'
            : (res.remaining > 0
                ? 'Still unable to reach backend. ${res.remaining} item(s) remain safely queued.'
                : 'Everything is synced.');
      });
    }
  }

  Future<void> _confirmEndEmergency(SosEventModel? serverEvent) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('End Active Emergency?'),
        content: const Text(
          'Choose whether you are safe or if this was an accidental SOS activation. Any active recording will stop and save locally.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Keep Active')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: const Text('False Alarm')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GuardXColors.safe),
            onPressed: () => Navigator.pop(ctx, 'resolve'),
            child: const Text("I'm Safe"),
          ),
        ],
      ),
    );
    if (choice == null) return;
    if (_isRecording) {
      await _stopAndSaveRecording();
    }
    setState(() => _busy = true);
    if (serverEvent != null &&
        ref.read(authControllerProvider).isAuthenticated) {
      try {
        await ref.read(apiClientProvider).post(
          '/sos/${serverEvent.id}/$choice',
          data: {
            'notes': choice == 'resolve'
                ? 'Marked safe from mobile app.'
                : 'Accidental SOS cancelled.'
          },
        );
        ref.invalidate(activeSosProvider);
        ref.invalidate(sosHistoryProvider);
      } catch (_) {}
    }
    await _offline.saveActiveIncidentSnapshot(null);
    if (mounted) {
      setState(() {
        _currentEvent = null;
        _activeLocal = false;
        _busy = false;
        _statusMessage = choice == 'resolve'
            ? 'Marked safe and incident resolved.'
            : 'Accidental SOS cancelled.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final activeAsync = ref.watch(activeSosProvider);
    final historyAsync = ref.watch(sosHistoryProvider);
    final serverEvent = _currentEvent?.isActive == true
        ? _currentEvent
        : activeAsync.valueOrNull;
    final isEmergencyActive =
        _activeLocal || (serverEvent != null && serverEvent.isActive);

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'Emergency SOS',
        subtitle: 'Hold 2s to activate · 3s cancel · India 112',
        showBack: false,
        actions: [
          if (_pendingCount > 0)
            TextButton.icon(
              onPressed: _busy ? null : _syncQueue,
              icon: const Icon(Icons.sync_rounded,
                  size: 18, color: GuardXColors.caution),
              label: Text('$_pendingCount',
                  style: const TextStyle(color: GuardXColors.caution)),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              controller: _tabs,
              indicatorColor: GuardXColors.softLavender,
              labelColor: GuardXColors.softLavender,
              unselectedLabelColor: GuardXColors.darkTextMuted,
              tabs: const [
                Tab(text: 'SOS Console'),
                Tab(text: 'History'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    // Direct India 112 Emergency Services Call
                    PremiumCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      borderColor:
                          GuardXColors.coralRed.withValues(alpha: 0.55),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color:
                                  GuardXColors.coralRed.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.local_police_rounded,
                                color: GuardXColors.coralRed),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('India Emergency Helpline · 112',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontSize: 14)),
                                Text(
                                  'Opens phone dialer directly — GuardX does not claim direct police API dispatch.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: GuardXColors.coralRed,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _native.dialEmergency('112'),
                            icon: const Icon(Icons.call_rounded, size: 17),
                            label: const Text('Call 112'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_batteryLevel != null && _batteryLevel! <= 15) ...[
                      PremiumCard(
                        padding: const EdgeInsets.all(12),
                        borderColor:
                            GuardXColors.caution.withValues(alpha: 0.55),
                        child: Row(
                          children: [
                            const Icon(Icons.battery_alert_rounded,
                                color: GuardXColors.caution),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Low battery ($_batteryLevel%). Send SMS location early before device powers off.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (isEmergencyActive) ...[
                      // Active Emergency Card
                      PremiumCard(
                        borderColor: GuardXColors.coralRed,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const SafetyStatusBadge(
                                  label: 'ACTIVE EMERGENCY',
                                  color: GuardXColors.coralRed,
                                  filled: true,
                                  icon: Icons.warning_rounded,
                                ),
                                const Spacer(),
                                if (_isRecording)
                                  const SafetyStatusBadge(
                                    label: 'REC',
                                    color: GuardXColors.coralRed,
                                    icon: Icons.fiber_manual_record_rounded,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _lastLoc != null
                                  ? 'GPS: ${_lastLoc!.latitude.toStringAsFixed(5)}, ${_lastLoc!.longitude.toStringAsFixed(5)}'
                                  : (serverEvent?.locationLabel ??
                                      'GPS unavailable — attempting retry'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (_isRecording &&
                                _recorder.controller != null &&
                                _recorder.controller!.value.isInitialized) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  height: 160,
                                  width: double.infinity,
                                  child: CameraPreview(_recorder.controller!),
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _stopAndSaveRecording,
                                icon: const Icon(Icons.stop_circle_outlined,
                                    color: GuardXColors.coralRed),
                                label: const Text('Stop & Save Video to Vault'),
                              ),
                            ] else if (!_isRecording) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final rec = await _recorder.startRecording();
                                  if (!mounted) return;
                                  setState(() {
                                    _isRecording = rec.isRecording;
                                    _recordingNote = rec.isRecording
                                        ? 'Recording video & audio locally (stop to encrypt & upload).'
                                        : rec.error;
                                  });
                                },
                                icon: const Icon(Icons.videocam_rounded,
                                    color: GuardXColors.deepTeal),
                                label: const Text(
                                    'Start Video Evidence Recording'),
                              ),
                            ],
                            if (_recordingNote != null) ...[
                              const SizedBox(height: 8),
                              Text(_recordingNote!,
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                            if (_smsResults.isNotEmpty) ...[
                              const Divider(height: 22),
                              Text('Offline SMS Alerts (Messages App)',
                                  style:
                                      Theme.of(context).textTheme.labelLarge),
                              const SizedBox(height: 8),
                              ..._smsResults.map((r) {
                                final ok = r.status == 'sent' ||
                                    r.status == 'delivered';
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? GuardXColors.darkSurface
                                        : GuardXColors.lightSurfaceLow,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(r.recipientLabel,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(fontSize: 13)),
                                            Text(r.message,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall),
                                          ],
                                        ),
                                      ),
                                      SafetyStatusBadge(
                                        label: r.status.toUpperCase(),
                                        color: ok
                                            ? GuardXColors.safe
                                            : GuardXColors.deepTeal,
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            if (_smsBodyPreview != null) ...[
                              const SizedBox(height: 8),
                              PrimaryButton(
                                label: 'Open Messages App to Send SMS',
                                icon: Icons.sms_rounded,
                                color: GuardXColors.deepTeal,
                                foregroundColor: Colors.white,
                                onPressed: () => _native.openSmsComposer(
                                  phones: _lastContacts
                                      .map((e) => e.phone)
                                      .toList(),
                                  body: _smsBodyPreview!,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            PrimaryButton(
                              label: 'End Emergency / Mark Safe',
                              color: GuardXColors.safe,
                              foregroundColor: Colors.white,
                              icon: Icons.verified_user_rounded,
                              loading: _busy,
                              onPressed: () =>
                                  _confirmEndEmergency(serverEvent),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: EmergencySOSButton(
                            size: 186,
                            busy: _busy,
                            silent: _silentMode,
                            onActivated: _activateOneTapSos,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      PremiumCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Instant Alert Options',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Silent SOS mode'),
                              subtitle: const Text(
                                  'No loud alarm or heavy vibration on tap.'),
                              value: _silentMode,
                              onChanged: (v) => setState(() => _silentMode = v),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Record emergency video'),
                              subtitle: const Text(
                                  'Opt-in: requests Camera & Mic only when SOS starts.'),
                              value: _recordVideo,
                              onChanged: (v) =>
                                  setState(() => _recordVideo = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      PremiumCard(
                        padding: const EdgeInsets.all(14),
                        borderColor:
                            GuardXColors.deepTeal.withValues(alpha: 0.45),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: GuardXColors.deepTeal),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(_statusMessage!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // History Tab
                historyAsync.when(
                  loading: () => ListView(
                    padding: const EdgeInsets.all(16),
                    children: const [
                      LoadingSkeleton(height: 90),
                      SizedBox(height: 12),
                      LoadingSkeleton(height: 90)
                    ],
                  ),
                  error: (e, _) => ErrorState(
                    message:
                        friendlyError(e, 'Could not load emergency history.'),
                    onRetry: () => ref.invalidate(sosHistoryProvider),
                  ),
                  data: (events) {
                    if (!auth.isAuthenticated) {
                      return EmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'Sign in for cloud history',
                        message:
                            'Emergency alerts synced to your GuardX account appear here across mobile & web.',
                        actionLabel: 'Sign In',
                        onAction: () => context.push('/auth'),
                      );
                    }
                    if (events.isEmpty) {
                      return const EmptyState(
                        icon: Icons.history_rounded,
                        title: 'No emergencies recorded',
                        message:
                            'Your SOS activations and Guardian Circle alert logs will appear here.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: events.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final ev = events[i];
                        final color = ev.status == 'active'
                            ? GuardXColors.coralRed
                            : ev.status == 'resolved'
                                ? GuardXColors.safe
                                : GuardXColors.caution;
                        return PremiumCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SafetyStatusBadge(
                                    label: ev.isSimulated
                                        ? '${ev.status.toUpperCase()} · TEST'
                                        : ev.status.toUpperCase(),
                                    color: color,
                                  ),
                                  const Spacer(),
                                  Text(
                                    formatClockTime(ev.createdAt),
                                    style: GoogleFonts.splineSansMono(
                                        fontSize: 10.5,
                                        color: GuardXColors.darkTextMuted),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${ev.mode.replaceAll('_', ' ').toUpperCase()} · ${ev.locationLabel ?? 'No GPS'}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontSize: 14),
                              ),
                              if (ev.notifications.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${ev.notifications.length} alert record(s) logged',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  icon: const Icon(Icons.description_outlined,
                                      size: 16),
                                  label: const Text('Export Report'),
                                  onPressed: () async {
                                    try {
                                      final r = await ref
                                          .read(apiClientProvider)
                                          .get(
                                              '/notifications/export-sos/${ev.id}');
                                      if (!context.mounted) return;
                                      final d = Map<String, dynamic>.from(
                                          r.data as Map);
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text(
                                              'Incident Report Summary'),
                                          content: SingleChildScrollView(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text('ID: ${d['incident_id']}'),
                                                Text('Status: ${d['status']}'),
                                                Text(
                                                    'Date: ${formatClockTime(d['created_at']?.toString())}'),
                                                Text(
                                                    'Notes: ${d['description']}'),
                                                const SizedBox(height: 8),
                                                Text(
                                                    'Evidence attached: ${(d['evidence'] as List? ?? []).length}'),
                                                const SizedBox(height: 8),
                                                Text(
                                                  d['disclaimer']?.toString() ??
                                                      '',
                                                  style: Theme.of(ctx)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('Close')),
                                          ],
                                        ),
                                      );
                                    } on DioException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text(formatApiError(e, fallback: 'Could not export report.'))),
                                        );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Could not export report right now.')),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
