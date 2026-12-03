import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../marketplace/marketplace_screen.dart';
import 'campus_social_post.dart';

class CampusSocialScreen extends StatelessWidget {
  const CampusSocialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const _SocialState(
        icon: Icons.groups_outlined,
        title: 'Kampüs ağı hazırlanıyor',
        detail: 'Öğrenci topluluğu burada buluşacak.',
      );
    }
    return const _SocialFeed();
  }
}

class _SocialFeed extends StatefulWidget {
  const _SocialFeed();

  @override
  State<_SocialFeed> createState() => _SocialFeedState();
}

class _SocialFeedState extends State<_SocialFeed> {
  String _filter = 'all';

  CollectionReference<Map<String, dynamic>> get _posts =>
      FirebaseFirestore.instance.collection('campusSocialPosts');

  Future<User?> _requireApprovedStudent() async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplaceAccountScreen(),
        ),
      );
      user = FirebaseAuth.instance.currentUser;
    }
    if (user == null || !mounted) return null;
    try {
      await user.reload();
      user = FirebaseAuth.instance.currentUser;
      if (user == null || !mounted) return null;
      if (!user.emailVerified) {
        _message('Önce e-posta adresini doğrula.');
        return null;
      }
      final profile = await FirebaseFirestore.instance
          .collection('marketplaceUsers')
          .doc(user.uid)
          .get();
      if (!mounted) return null;
      if (profile.data()?['verificationStatus'] != 'approved') {
        _message(
          'Gönderi ve yorum paylaşmak için Hesap bölümünden öğrenci hesabını doğrulatmalısın.',
        );
        return null;
      }
      return user;
    } catch (_) {
      if (mounted) _message('Hesap bilgisi doğrulanamadı. Yeniden dene.');
      return null;
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _createPost() async {
    final user = await _requireApprovedStudent();
    if (user == null || !mounted) return;
    final textController = TextEditingController();
    final nameController = TextEditingController(
      text: user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'BAÜN Öğrencisi',
    );
    var category = 'general';
    final formKey = GlobalKey<FormState>();
    final value = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Kampüste paylaş'),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Konu'),
                      items: const [
                        DropdownMenuItem(
                          value: 'general',
                          child: Text('Genel'),
                        ),
                        DropdownMenuItem(
                          value: 'question',
                          child: Text('Soru'),
                        ),
                        DropdownMenuItem(
                          value: 'study',
                          child: Text('Ders çalışma'),
                        ),
                        DropdownMenuItem(
                          value: 'event',
                          child: Text('Etkinlik'),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => category = value ?? 'general'),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: textController,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Mesajın',
                        hintText:
                            'Soru sor, çalışma grubu ara veya etkinlik paylaş.',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.length < 3) return 'En az 3 karakter yaz.';
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: nameController,
                      maxLength: 40,
                      decoration: const InputDecoration(
                        labelText: 'Görünen ad',
                      ),
                      validator: (value) => (value?.trim().length ?? 0) < 2
                          ? 'Görünen ad en az 2 karakter olmalı.'
                          : null,
                    ),
                    const Text(
                      'E-posta adresin gönderide gösterilmez. Paylaşımlar raporlanabilir ve ekip tarafından denetlenir.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(dialogContext, {
                  'text': textController.text.trim(),
                  'name': nameController.text.trim(),
                  'category': category,
                });
              },
              child: const Text('Paylaş'),
            ),
          ],
        ),
      ),
    );
    textController.dispose();
    nameController.dispose();
    if (value == null) return;
    try {
      await _posts.add({
        'authorId': user.uid,
        'authorName': value['name'],
        'category': value['category'],
        'text': value['text'],
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (mounted) _message('Paylaşım gönderilemedi. Biraz sonra tekrar dene.');
    }
  }

  Future<void> _reportPost(CampusSocialPost post) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _message('Bir paylaşımı bildirmek için hesabınla giriş yap.');
      return;
    }
    final reason = await _pickReportReason();
    if (reason == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('campusSocialReports')
          .doc('${post.id}_${user.uid}')
          .set({
            'postId': post.id,
            'reporterId': user.uid,
            'reason': reason,
            'status': 'open',
            'createdAt': FieldValue.serverTimestamp(),
          });
      if (mounted) _message('Bildirim proje ekibine iletildi.');
    } catch (_) {
      if (mounted) _message('Bildirim gönderilemedi.');
    }
  }

  Future<String?> _pickReportReason() => showDialog<String>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Paylaşımı bildir'),
      children: [
        for (final reason in const [
          'Uygunsuz içerik',
          'Spam veya yanıltıcı bilgi',
          'Taciz veya kişisel bilgi',
          'Diğer',
        ])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, reason),
            child: Text(reason),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 54,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          scrollDirection: Axis.horizontal,
          children: [
            for (final entry in const [
              ('all', 'Akış'),
              ('question', 'Sorular'),
              ('study', 'Ders çalışma'),
              ('event', 'Etkinlikler'),
              ('general', 'Genel'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(entry.$2),
                  selected: _filter == entry.$1,
                  onSelected: (_) => setState(() => _filter = entry.$1),
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _posts
              .where('status', isEqualTo: 'active')
              .orderBy('createdAt', descending: true)
              .limit(60)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _SocialState(
                icon: Icons.cloud_off_outlined,
                title: 'Akış yüklenemedi',
                detail: 'Bağlantını kontrol edip yeniden dene.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final posts = snapshot.data!.docs
                .map(CampusSocialPost.fromDocument)
                .where((post) => _filter == 'all' || post.category == _filter)
                .toList();
            if (posts.isEmpty) {
              return const _SocialState(
                icon: Icons.forum_outlined,
                title: 'Akış şimdilik sakin',
                detail: 'Bir soru sorabilir veya çalışma grubu arayabilirsin.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
              itemCount: posts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) => _SocialPostCard(
                post: posts[index],
                onReport: () => _reportPost(posts[index]),
                onRemove:
                    posts[index].authorId ==
                        FirebaseAuth.instance.currentUser?.uid
                    ? () async {
                        try {
                          await _posts.doc(posts[index].id).update({
                            'status': 'removed',
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                        } catch (_) {
                          if (mounted) _message('Paylaşım kaldırılamadı.');
                        }
                      }
                    : null,
                onComments: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _SocialCommentsScreen(post: posts[index]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _createPost,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Kampüste paylaş'),
          ),
        ),
      ),
    ],
  );
}

class _SocialPostCard extends StatelessWidget {
  const _SocialPostCard({
    required this.post,
    required this.onReport,
    required this.onRemove,
    required this.onComments,
  });

  final CampusSocialPost post;
  final VoidCallback onReport;
  final VoidCallback? onRemove;
  final VoidCallback onComments;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                child: Text(
                  post.authorName.isEmpty
                      ? 'Ö'
                      : post.authorName.characters.first,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.authorName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      _formatPostDate(post.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF737E8C),
                      ),
                    ),
                  ],
                ),
              ),
              Chip(
                label: Text(campusPostCategoryLabel(post.category)),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'report') onReport();
                  if (value == 'remove') onRemove?.call();
                },
                itemBuilder: (_) => [
                  if (onRemove != null)
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Paylaşımımı kaldır'),
                    )
                  else
                    const PopupMenuItem(value: 'report', child: Text('Bildir')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(post.text, style: const TextStyle(height: 1.4)),
          const Divider(height: 20),
          Row(
            children: [
              _LikeButton(postId: post.id),
              TextButton.icon(
                onPressed: onComments,
                icon: const Icon(Icons.mode_comment_outlined, size: 18),
                label: const Text('Yorumlar'),
              ),
              const Spacer(),
              const Text('E-posta gizli', style: TextStyle(fontSize: 11)),
            ],
          ),
        ],
      ),
    ),
  );
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.postId});
  final String postId;

  Future<void> _toggle(BuildContext context) async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplaceAccountScreen(),
        ),
      );
      user = FirebaseAuth.instance.currentUser;
    }
    if (user == null || !context.mounted) return;
    try {
      await user.reload();
      if (!context.mounted) return;
      user = FirebaseAuth.instance.currentUser;
      if (user == null || !user.emailVerified) {
        _snack(context, 'Beğenmek için e-posta adresini doğrula.');
        return;
      }
      final profile = await FirebaseFirestore.instance
          .collection('marketplaceUsers')
          .doc(user.uid)
          .get();
      if (!context.mounted) return;
      if (profile.data()?['verificationStatus'] != 'approved') {
        _snack(context, 'Beğenmek için öğrenci hesabını doğrulatmalısın.');
        return;
      }
      final like = FirebaseFirestore.instance
          .collection('campusSocialPosts')
          .doc(postId)
          .collection('likes')
          .doc(user.uid);
      final existing = await like.get();
      if (existing.exists) {
        await like.delete();
      } else {
        await like.set({
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'İşlem tamamlanamadı. Yeniden dene.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return TextButton.icon(
        onPressed: () => _toggle(context),
        icon: const Icon(Icons.favorite_border, size: 18),
        label: const Text('Beğen'),
      );
    }
    final like = FirebaseFirestore.instance
        .collection('campusSocialPosts')
        .doc(postId)
        .collection('likes')
        .doc(user.uid);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: like.snapshots(),
      builder: (context, snapshot) {
        final liked = snapshot.data?.exists == true;
        return TextButton.icon(
          onPressed: () => _toggle(context),
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: liked ? const Color(0xFFC7474D) : null,
          ),
          label: Text(liked ? 'Beğendin' : 'Beğen'),
        );
      },
    );
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SocialCommentsScreen extends StatefulWidget {
  const _SocialCommentsScreen({required this.post});
  final CampusSocialPost post;

  @override
  State<_SocialCommentsScreen> createState() => _SocialCommentsScreenState();
}

class _SocialCommentsScreenState extends State<_SocialCommentsScreen> {
  final _controller = TextEditingController();
  bool _sending = false;

  CollectionReference<Map<String, dynamic>> get _comments => FirebaseFirestore
      .instance
      .collection('campusSocialPosts')
      .doc(widget.post.id)
      .collection('comments');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || _controller.text.trim().isEmpty) return;
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplaceAccountScreen(),
        ),
      );
      user = FirebaseAuth.instance.currentUser;
    }
    if (user == null || !mounted) return;
    try {
      await user.reload();
      user = FirebaseAuth.instance.currentUser;
      if (user == null || !user.emailVerified) {
        _showMessage('Yorum için e-posta doğrulaması gerekli.');
        return;
      }
      final profile = await FirebaseFirestore.instance
          .collection('marketplaceUsers')
          .doc(user.uid)
          .get();
      if (profile.data()?['verificationStatus'] != 'approved') {
        _showMessage('Yorum yazmak için öğrenci hesabını doğrulatmalısın.');
        return;
      }
      setState(() => _sending = true);
      await _comments.add({
        'authorId': user.uid,
        'authorName': user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'BAÜN Öğrencisi',
        'text': _controller.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      _controller.clear();
    } catch (_) {
      if (mounted) _showMessage('Yorum gönderilemedi. Tekrar dene.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Yorumlar')),
    body: Column(
      children: [
        Card(
          margin: const EdgeInsets.all(14),
          child: ListTile(
            title: Text(widget.post.authorName),
            subtitle: Text(
              widget.post.text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _comments
                .orderBy('createdAt', descending: true)
                .limit(100)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Yorumlar yüklenemedi.'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('İlk yorumu sen yaz.'));
              }
              final comments = snapshot.data!.docs.reversed.toList();
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: comments.length,
                itemBuilder: (context, index) {
                  final data = comments[index].data();
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(data['authorName'] as String? ?? 'Öğrenci'),
                    subtitle: Text(data['text'] as String? ?? ''),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: 300,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Yorum yaz…',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SocialState extends StatelessWidget {
  const _SocialState({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: const Color(0xFF547AA5)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(detail, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

String _formatPostDate(DateTime? date) {
  if (date == null) return 'Az önce';
  final now = DateTime.now();
  final difference = now.difference(date);
  if (difference.inMinutes < 1) return 'Az önce';
  if (difference.inHours < 1) return '${difference.inMinutes} dk önce';
  if (difference.inHours < 24) return '${difference.inHours} sa önce';
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
}
