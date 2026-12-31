import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/guardx_models.dart';
import '../providers/auth_provider.dart';
import '../providers/guardx_providers.dart';
import '../widgets/contact_card.dart';
import '../widgets/guardx_components.dart';

final aiHealthProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    final res = await ref.watch(apiClientProvider).get('/health');
    if (res.data is Map) return Map<String, dynamic>.from(res.data as Map);
  } catch (_) {}
  return const {};
});

class CopilotScreen extends ConsumerStatefulWidget {
  const CopilotScreen({super.key});

  @override
  ConsumerState<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends ConsumerState<CopilotScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<CopilotMessageModel> _messages = [];
  String? _conversationId;
  String? _lastFailedPrompt;
  String _language = 'en';
  bool _sending = false;
  String? _error;

  static const _languages = [
    ('en', 'EN'),
    ('hi', 'हिन्दी'),
    ('te', 'తెలుగు'),
    ('ur', 'اردو'),
  ];

  static const _prompts = [
    ('Walking alone at night', Icons.nightlight_round),
    ('First-aid for a minor burn', Icons.medical_services_rounded),
    ('Being followed — what to do?', Icons.directions_run_rounded),
    ('Earthquake & flood prep', Icons.tsunami_rounded),
    ('Harassment safety steps', Icons.shield_rounded),
    ('SOS readiness checklist', Icons.checklist_rounded),
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: GuardXMotion.normal,
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text, {bool isRetry = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;
    final authed = ref.read(authControllerProvider).isAuthenticated;
    if (!authed) {
      context.push('/auth');
      return;
    }
    if (!isRetry) _inputCtrl.clear();
    setState(() {
      _sending = true;
      _error = null;
      _lastFailedPrompt = null;
      if (!isRetry) {
        _messages.add(
          CopilotMessageModel(
            id: 'local-${DateTime.now().millisecondsSinceEpoch}',
            sender: 'user',
            content: trimmed,
            provider: 'user',
            usedFallback: false,
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
      }
    });
    _scrollToBottom();

    try {
      final res = await ref.read(apiClientProvider).post(
        '/copilot/chat',
        options: Options(receiveTimeout: const Duration(seconds: 30)),
        data: {
          'message': trimmed,
          'language': _language,
          if (_conversationId != null) 'conversation_id': _conversationId,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      _conversationId = data['conversation_id']?.toString();
      final rawMsg = data['assistant_message'] is Map
          ? Map<String, dynamic>.from(data['assistant_message'] as Map)
          : const <String, dynamic>{};
      final usedFallback = data['used_fallback'] == true;
      final ai = CopilotMessageModel(
        id: rawMsg['id']?.toString() ?? 'ai-${DateTime.now().millisecondsSinceEpoch}',
        sender: 'assistant',
        content: rawMsg['content']?.toString() ?? 'I could not generate guidance right now.',
        provider: data['provider']?.toString() ?? rawMsg['provider']?.toString() ?? 'guardx',
        usedFallback: usedFallback,
        createdAt: rawMsg['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );
      setState(() => _messages.add(ai));
      ref.invalidate(copilotConversationsProvider);
      ref.invalidate(aiHealthProvider);
      _scrollToBottom();
    } on DioException catch (e) {
      setState(() {
        _lastFailedPrompt = trimmed;
        _error = formatApiError(e, fallback: 'GuardX Copilot is temporarily unavailable.');
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openHistory() async {
    final convs = await ref.read(copilotConversationsProvider.future);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Conversation History', style: Theme.of(context).textTheme.titleLarge),
                    const Spacer(),
                    TextButton.icon(
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New Chat'),
                      onPressed: () {
                        setState(() {
                          _conversationId = null;
                          _messages.clear();
                          _error = null;
                          _lastFailedPrompt = null;
                        });
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (convs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: Text('No saved conversations yet.')),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: convs.length,
                      itemBuilder: (_, i) {
                        final c = convs[i];
                        return ListTile(
                          leading: const Icon(Icons.chat_bubble_outline_rounded, color: GuardXColors.softLavender),
                          title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(formatFriendlyTime(c.updatedAt)),
                          trailing: IconButton(
                            tooltip: 'Delete conversation',
                            icon: const Icon(Icons.delete_outline_rounded, size: 20, color: GuardXColors.coralRed),
                            onPressed: () async {
                              try {
                                await ref.read(apiClientProvider).delete('/copilot/conversations/${c.id}');
                                setSheet(() => convs.removeAt(i));
                                if (_conversationId == c.id && mounted) {
                                  setState(() {
                                    _conversationId = null;
                                    _messages.clear();
                                  });
                                }
                                ref.invalidate(copilotConversationsProvider);
                              } catch (_) {}
                            },
                          ),
                          onTap: () async {
                            Navigator.pop(ctx);
                            try {
                              final r = await ref.read(apiClientProvider).get('/copilot/conversations/${c.id}/messages');
                              final list = (r.data is List ? r.data as List : const [])
                                  .whereType<Map>()
                                  .map((e) => CopilotMessageModel.fromJson(Map<String, dynamic>.from(e)))
                                  .toList();
                              if (mounted) {
                                setState(() {
                                  _conversationId = c.id;
                                  _error = null;
                                  _messages
                                    ..clear()
                                    ..addAll(list);
                                });
                                _scrollToBottom();
                              }
                            } on DioException catch (e) {
                              if (mounted) setState(() => _error = formatApiError(e));
                            }
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAiBadge(Map<String, dynamic> health) {
    final aiStatus = health['ai_status']?.toString() ?? '';
    final aiProvider = health['ai_provider']?.toString().toUpperCase() ?? '';
    if (aiStatus == 'healthy') {
      return SafetyStatusBadge(label: '$aiProvider LIVE', color: GuardXColors.safe, icon: Icons.auto_awesome_rounded);
    }
    if (aiStatus == 'configured_unverified') {
      return SafetyStatusBadge(label: '$aiProvider READY', color: GuardXColors.softLavender, icon: Icons.auto_awesome_rounded);
    }
    if (aiStatus.startsWith('degraded') || aiStatus == 'missing_api_key') {
      return const SafetyStatusBadge(label: 'FALLBACK MODE', color: GuardXColors.caution, icon: Icons.offline_bolt_rounded);
    }
    return const SafetyStatusBadge(label: 'AI COPILOT', color: GuardXColors.softLavender, icon: Icons.auto_awesome_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
    final health = ref.watch(aiHealthProvider).valueOrNull ?? const <String, dynamic>{};

    return Scaffold(
      appBar: GuardXAppBar(
        title: 'GuardX Copilot',
        subtitle: 'Calm safety & preparedness assistant',
        showBack: false,
        actions: [
          if (authed) ...[
            IconButton(
              tooltip: 'New chat',
              icon: const Icon(Icons.edit_square),
              onPressed: () => setState(() {
                _conversationId = null;
                _messages.clear();
                _error = null;
                _lastFailedPrompt = null;
              }),
            ),
            IconButton(
              tooltip: 'History',
              icon: const Icon(Icons.history_rounded),
              onPressed: _openHistory,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (!authed)
            Expanded(
              child: EmptyState(
                icon: Icons.auto_awesome_rounded,
                title: 'Meet GuardX Copilot',
                message: 'Sign in to ask safety questions in 4 languages, save chat history, and get real-time guidance.',
                actionLabel: 'Sign In to Chat',
                onAction: () => context.push('/auth'),
              ),
            )
          else ...[
            // Language selector strip
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [
                  Center(child: _buildAiBadge(health)),
                  const SizedBox(width: 10),
                  for (final (code, label) in _languages)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(label, style: const TextStyle(fontSize: 11.5)),
                        selected: _language == code,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _language = code),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _messages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      children: [
                        FadeSlideIn(
                          child: PremiumCard(
                            gradient: GuardXColors.heroGradient,
                            borderColor: GuardXColors.softLavender.withValues(alpha: 0.4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildAiBadge(health),
                                const SizedBox(height: 12),
                                Text(
                                  'How can I help keep you prepared?',
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Powered by Gemini with automatic retries and transparent offline safety guidance whenever live AI is unavailable.',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const FeatureSectionHeader(title: 'Try Asking'),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _prompts.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.95,
                          ),
                          itemBuilder: (_, i) {
                            final (prompt, icon) = _prompts[i];
                            return PremiumCard(
                              padding: const EdgeInsets.all(12),
                              onTap: () => _send(prompt),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Icon(icon, color: GuardXColors.softLavender, size: 19),
                                  Text(
                                    prompt,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          height: 1.25,
                                        ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _messages.length) {
                          return const Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: SafetyStatusBadge(
                                label: 'GuardX Copilot is thinking...',
                                color: GuardXColors.softLavender,
                                icon: Icons.auto_awesome_rounded,
                              ),
                            ),
                          );
                        }
                        return CopilotMessageBubble(message: _messages[i]);
                      },
                    ),
            ),
            if (_error != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: GuardXColors.coralRed.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: GuardXColors.coralRed.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 18, color: GuardXColors.coralRed),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!, style: const TextStyle(color: GuardXColors.coralRed, fontSize: 12)),
                    ),
                    if (_lastFailedPrompt != null)
                      TextButton(
                        onPressed: _sending ? null : () => _send(_lastFailedPrompt!, isRetry: true),
                        child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        textInputAction: TextInputAction.send,
                        minLines: 1,
                        maxLines: 3,
                        onSubmitted: _send,
                        decoration: const InputDecoration(
                          hintText: 'Ask about safety, first aid, routes...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : () => _send(_inputCtrl.text),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(46, 46),
                        backgroundColor: GuardXColors.deepTeal,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
