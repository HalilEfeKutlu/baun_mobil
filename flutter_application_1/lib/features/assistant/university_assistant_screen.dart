import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'university_assistant_service.dart';

class UniversityAssistantScreen extends StatefulWidget {
  const UniversityAssistantScreen({super.key, this.service});

  final UniversityAssistantService? service;

  @override
  State<UniversityAssistantScreen> createState() =>
      _UniversityAssistantScreenState();
}

class _UniversityAssistantScreenState extends State<UniversityAssistantScreen> {
  static const _suggestions = [
    'Staj 1 dersini güz döneminde alabilir miyim?',
    'Bilgisayar Mühendisliği 3. sınıf dersleri neler?',
    'Bugün yemekte ne var?',
    'Öğrenci İşleri hangi binada?',
    'Erasmus başvuruları ne zaman?',
    'Yarın hangi etkinlikler var?',
    'Mezun olmak için kaç AKTS gerekiyor?',
  ];

  late final UniversityAssistantService _service =
      widget.service ?? UniversityAssistantService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <_AssistantMessage>[
    const _AssistantMessage(
      text:
          'Merhaba! Yemek menüsü, duyurular, kampüs birimleri ve ekip '
          'tarafından eklenen üniversite bilgileri hakkında yardımcı olabilirim. '
          'Kaynaklarda bulamadığım akademik kuralları tahmin etmem.',
      isUser: false,
    ),
  ];
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggestion]) async {
    if (_sending) return;
    final question = (suggestion ?? _controller.text).trim();
    if (question.isEmpty) return;
    _controller.clear();
    setState(() {
      _sending = true;
      _messages.add(_AssistantMessage(text: question, isUser: true));
    });
    _scrollToEnd();
    final answer = await _service.answer(question);
    if (!mounted) return;
    setState(() {
      _messages.add(
        _AssistantMessage(
          text: answer.text,
          isUser: false,
          sources: answer.sources,
          usedAi: answer.usedAi,
        ),
      );
      _sending = false;
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Üniversite asistanı'),
      actions: [
        IconButton(
          tooltip: 'Sohbeti temizle',
          onPressed: _sending
              ? null
              : () => setState(() {
                  _messages
                    ..clear()
                    ..add(
                      const _AssistantMessage(
                        text: 'Sohbet temizlendi. Yeni sorunu yazabilirsin.',
                        isUser: false,
                      ),
                    );
                }),
          icon: const Icon(Icons.delete_sweep_outlined),
        ),
      ],
    ),
    body: Column(
      children: [
        _AssistantNotice(),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: _messages.length + (_sending ? 1 : 0),
            itemBuilder: (context, index) {
              if (_sending && index == _messages.length) {
                return const _TypingIndicator();
              }
              return _MessageBubble(message: _messages[index]);
            },
          ),
        ),
        if (_messages.length == 1 && !_sending)
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _suggestions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => ActionChip(
                label: Text(_suggestions[index]),
                onPressed: () => _send(_suggestions[index]),
              ),
            ),
          ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  hintLocales: const [Locale('tr', 'TR')],
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 500,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Üniversiteyle ilgili bir şey sor…',
                    counterText: '',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: Color(0xFFE1E6ED)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: Color(0xFFE1E6ED)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Soruyu gönder',
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AssistantNotice extends StatelessWidget {
  const _AssistantNotice();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF1F8),
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF173D64)),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Yanıtlar kaynaklarla desteklenir. Akademik kararlar için fakültenin resmî bilgisini doğrula; sohbet hesabına ait özel bilgileri gönderme.',
            style: TextStyle(fontSize: 12, height: 1.35),
          ),
        ),
      ],
    ),
  );
}

class _AssistantMessage {
  const _AssistantMessage({
    required this.text,
    required this.isUser,
    this.sources = const [],
    this.usedAi = false,
  });

  final String text;
  final bool isUser;
  final List<AssistantSource> sources;
  final bool usedAi;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _AssistantMessage message;

  @override
  Widget build(BuildContext context) {
    final color = message.isUser ? const Color(0xFF173D64) : Colors.white;
    final foreground = message.isUser ? Colors.white : const Color(0xFF253448);
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .86,
        ),
        child: Card(
          color: color,
          margin: const EdgeInsets.symmetric(vertical: 5),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: TextStyle(color: foreground, height: 1.4),
                ),
                if (!message.isUser && message.sources.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    color: Colors.blueGrey.withValues(alpha: .18),
                  ),
                  const SizedBox(height: 5),
                  for (var index = 0; index < message.sources.length; index++)
                    _SourceLink(
                      index: index + 1,
                      source: message.sources[index],
                    ),
                  if (!message.usedAi)
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Text(
                        'Kaynak özeti · Yapay zekâ yanıtı şu an kullanılamıyor',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF737E8C),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.index, required this.source});

  final int index;
  final AssistantSource source;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: source.url == null ? null : () => launchUrl(source.url!),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            '[$index] ',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          Expanded(
            child: Text(
              source.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: source.url == null
                    ? const Color(0xFF737E8C)
                    : const Color(0xFF315D89),
              ),
            ),
          ),
          if (source.url != null)
            const Icon(Icons.open_in_new, size: 13, color: Color(0xFF737E8C)),
        ],
      ),
    ),
  );
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: EdgeInsets.all(14),
      child: SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );
}
