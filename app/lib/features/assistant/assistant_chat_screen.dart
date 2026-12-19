import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/clinical_cues.dart';
import '../../core/models/protocol_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/physio_theme.dart';

/// Opens Coach Mira's non-diagnostic Care Guide inside a spacious,
/// elder-friendly warm porcelain sheet from any screen.
void showMiraHelpSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: 0.88,
          child: Container(
            decoration: const BoxDecoration(
              color: PhysioColors.paper,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: PhysioColors.border, width: 1),
                left: BorderSide(color: PhysioColors.border, width: 1),
                right: BorderSide(color: PhysioColors.border, width: 1),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: const AssistantChatScreen(embedded: true),
          ),
        ),
      );
    },
  );
}

/// Non-diagnostic multilingual Care Assistant Chatbot ("Mira").
/// Helps elders with floor phone setup, loose-clothing 30° diagonal stance,
/// prescribed protocol steps, emergency voice abort, and 12 KB Doctor Cards.
class AssistantChatScreen extends ConsumerStatefulWidget {
  const AssistantChatScreen({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  ConsumerState<AssistantChatScreen> createState() =>
      _AssistantChatScreenState();
}

class _AssistantChatScreenState extends ConsumerState<AssistantChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _handleSend([String? presetText]) async {
    final text = (presetText ?? _inputController.text).trim();
    if (text.isEmpty || _isSending) return;

    if (presetText == null) {
      _inputController.clear();
    }

    setState(() => _isSending = true);
    _scrollToBottom();

    try {
      await ref.read(assistantChatProvider.notifier).sendMessage(text);
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }

  String _inputHintFor(SupportedLanguage lang) {
    switch (lang) {
      case SupportedLanguage.hi:
        return 'फ़ोन सेटअप, कपड़ों या अभ्यास के बारे में पूछें...';
      case SupportedLanguage.ta:
        return 'போன் அமைப்பு அல்லது பயிற்சி பற்றி கேளுங்கள்...';
      case SupportedLanguage.te:
        return 'ఫోన్ సెటప్ లేదా వ్యాయామం గురించి అడగండి...';
      case SupportedLanguage.kn:
        return 'ಫೋನ್ ಸೆಟಪ್ ಅಥವಾ ವ್ಯಾಯಾಮದ ಬಗ್ಗೆ ಕೇಳಿ...';
      case SupportedLanguage.en:
        return 'Ask Mira about floor setup, loose clothing, or exercises...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final messages = ref.watch(assistantChatProvider);
    final isBackendOnline = ref.watch(backendReachableProvider);

    // Pick dynamic suggested prompts from latest assistant reply if available,
    // otherwise fall back to locked localized quick prompts.
    List<String> quickPrompts = ClinicalCues.quickAssistantPrompts(lang);
    for (int i = messages.length - 1; i >= 0; i--) {
      final msg = messages[i];
      if (!msg.isUser && msg.suggestedPrompts.isNotEmpty) {
        quickPrompts = msg.suggestedPrompts;
        break;
      }
    }

    return ColoredBox(
      color: PhysioColors.paper,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.embedded ? double.infinity : 880,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Warm Header with Coach Mira Circular Portrait
              Container(
                padding: EdgeInsets.fromLTRB(
                  widget.embedded ? 18 : 24,
                  widget.embedded ? 14 : 18,
                  widget.embedded ? 12 : 24,
                  14,
                ),
                decoration: const BoxDecoration(
                  color: PhysioColors.white,
                  border: Border(
                    bottom: BorderSide(color: PhysioColors.border, width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.embedded)
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: PhysioColors.borderStrong,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        const _MiraPortrait(size: 50),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.of(lang).miraCareGuideTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: PhysioColors.ink,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: PhysioColors.spruce,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          isBackendOnline
                                              ? '${lang.fullName} · Online + Offline ready'
                                              : '${lang.fullName} · Offline Care Guide',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: PhysioColors.slate,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (widget.embedded)
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            tooltip: 'Close Mira Care Guide',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 26,
                              color: PhysioColors.ink,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Persistent Non-Diagnostic Safety Notice Strip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: const BoxDecoration(
                  color: PhysioColors.stone,
                  border: Border(
                    bottom: BorderSide(color: PhysioColors.border, width: 1),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: PhysioColors.spruce,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        AppStrings.of(lang).chatbotSafetyNotice,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: PhysioColors.slate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Scrollable Elder-Readable Conversation Feed
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    widget.embedded ? 16 : 24,
                    18,
                    widget.embedded ? 16 : 24,
                    12,
                  ),
                  itemCount: messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isSending && index == messages.length) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: _TypingIndicatorBubble(),
                      );
                    }
                    final message = messages[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ChatMessageBubble(message: message),
                    );
                  },
                ),
              ),

              // 4. 1-Tap Localized Quick Help Chips (compact horizontal rail for maximum chat room)
              Container(
                padding: EdgeInsets.fromLTRB(
                  widget.embedded ? 14 : 20,
                  8,
                  widget.embedded ? 14 : 20,
                  8,
                ),
                decoration: const BoxDecoration(
                  color: PhysioColors.paper,
                  border: Border(
                    top: BorderSide(color: PhysioColors.border, width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppStrings.of(lang).quickQuestionsTitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: PhysioColors.slate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (int i = 0; i < quickPrompts.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            _QuickHelpChip(
                              label: quickPrompts[i],
                              enabled: !_isSending,
                              onTap: () => _handleSend(quickPrompts[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 5. Large 56 dp Input Bar + Clear Send Button
              Container(
                padding: EdgeInsets.fromLTRB(
                  widget.embedded ? 14 : 20,
                  10,
                  widget.embedded ? 14 : 20,
                  widget.embedded ? 16 : 16,
                ),
                decoration: const BoxDecoration(
                  color: PhysioColors.white,
                  border: Border(
                    top: BorderSide(color: PhysioColors.border, width: 1),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: TextField(
                          controller: _inputController,
                          enabled: !_isSending,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSend(),
                          minLines: 1,
                          maxLines: 3,
                          style: const TextStyle(
                            fontSize: 16.5,
                            color: PhysioColors.ink,
                            height: 1.35,
                          ),
                          decoration: InputDecoration(
                            hintText: _inputHintFor(lang),
                            hintStyle: const TextStyle(
                              fontSize: 16,
                              color: PhysioColors.muted,
                            ),
                            filled: true,
                            fillColor: PhysioColors.paper,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: FilledButton(
                        onPressed: _isSending ? null : () => _handleSend(),
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(56, 56),
                          backgroundColor: PhysioColors.spruce,
                          disabledBackgroundColor: PhysioColors.borderStrong,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSending
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  const _ChatMessageBubble({required this.message});

  final AssistantChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: const BoxDecoration(
              color: PhysioColors.spruce,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(5),
              ),
            ),
            child: Text(
              message.text,
              style: const TextStyle(
                fontSize: 16.5,
                height: 1.45,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    if (message.safetyEscalated) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _MiraPortrait(size: 36),
          const SizedBox(width: 10),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: PhysioColors.clayWash,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(5),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(18),
                  ),
                  border: Border.all(
                    color: PhysioColors.terracotta,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 22,
                          color: PhysioColors.terracotta,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'STOP exercise & contact your clinician',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: PhysioColors.terracotta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message.text,
                      style: const TextStyle(
                        fontSize: 16.5,
                        height: 1.48,
                        color: PhysioColors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: PhysioColors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: PhysioColors.clayBorder),
                      ),
                      child: const Text(
                        'Safety tip: Say "Stop" or "रुको" anytime during a live session to halt immediately.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: PhysioColors.terracotta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _MiraPortrait(size: 36),
        const SizedBox(width: 10),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: PhysioColors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(5),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(color: PhysioColors.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: const TextStyle(
                      fontSize: 16.5,
                      height: 1.48,
                      color: PhysioColors.ink,
                    ),
                  ),
                  if (message.source != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message.source!.contains('offline')
                          ? 'Offline Care Guide'
                          : 'Mira Care Guide',
                      style: PhysioTheme.telemetry(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: PhysioColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickHelpChip extends StatelessWidget {
  const _QuickHelpChip({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PhysioColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PhysioColors.sageBorder, width: 1),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: enabled ? PhysioColors.spruceDark : PhysioColors.muted,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble();

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _MiraPortrait(size: 36),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: PhysioColors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(5),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
            border: Border.all(color: PhysioColors.border),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Mira is replying',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: PhysioColors.slate,
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (int i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    _dot(i),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _dot(int index) {
    final phase = (_controller.value - index * 0.22) % 1.0;
    final alpha = phase < 0.5 ? 0.3 + phase * 1.4 : 1.0 - (phase - 0.5) * 1.4;
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: PhysioColors.spruce.withValues(alpha: alpha.clamp(0.25, 1.0)),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _MiraPortrait extends StatelessWidget {
  const _MiraPortrait({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: PhysioColors.sageWash,
        border: Border.all(color: PhysioColors.spruce, width: 1.5),
      ),
      child: ClipOval(
        child: Transform.scale(
          scale: 1.18,
          child: Image.asset(
            'assets/characters/coach_avatar.png',
            fit: BoxFit.cover,
            semanticLabel: 'Coach Mira portrait',
            errorBuilder: (_, __, ___) => Icon(
              Icons.support_agent_rounded,
              size: size * 0.56,
              color: PhysioColors.spruce,
            ),
          ),
        ),
      ),
    );
  }
}
