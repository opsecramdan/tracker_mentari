import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/user_provider.dart';
import '../data/chat_repository.dart';
import '../data/jole_repository.dart';
import '../domain/chat_model.dart';
import '../domain/jole_request_model.dart';
import '../data/image_upload_service.dart';
import '../../notification/data/notification_repository.dart';
import '../../notification/domain/notification_model.dart'; // ← tambah ini

class JoleDetailScreen extends ConsumerStatefulWidget {
  final String requestId;

  const JoleDetailScreen({super.key, required this.requestId});

  @override
  ConsumerState<JoleDetailScreen> createState() => _JoleDetailScreenState();
}

class _JoleDetailScreenState extends ConsumerState<JoleDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(JoleRequestModel request, bool isAdmin) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // Anti-XSS check
    final xssPatterns = [
      RegExp(r'<script', caseSensitive: false),
      RegExp(r'javascript:', caseSensitive: false),
      RegExp(r'on\w+\s*=', caseSensitive: false),
      RegExp(r'eval\(', caseSensitive: false),
      RegExp(r'document\.', caseSensitive: false),
    ];

    if (xssPatterns.any((p) => p.hasMatch(text))) {
      _messageController.clear();
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.red.shade900,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Colors.red, width: 2),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.yellow,
                  size: 28,
                ),
                SizedBox(width: 8),
                Text(
                  'PERINGATAN!',
                  style: TextStyle(
                    color: Colors.yellow,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            content: const Text(
              '🚨 NGAPAIN BANG, HACKER ANDA??? 🚨\n\n'
              'Pesan kamu mengandung karakter berbahaya!\n'
              'Tindakan ini telah dicatat. 👀',
              style: TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            actions: [
              Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.yellow,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('OK FINE, GUE BERHENTI'),
                ),
              ),
            ],
          ),
        );
      }
      return;
    }

    final user = ref.read(authServiceProvider).currentUser!;
    final currentUser = ref.read(currentUserProvider).value;
    _messageController.clear();

    // Assign admin jika belum ada yang handle
    if (isAdmin && request.assignedAdminId == null) {
      await ref
          .read(joleRepositoryProvider)
          .assignAdmin(
            request.id,
            adminId: user.uid,
            adminName: currentUser?.name ?? user.displayName ?? '',
          );
    }

    final message = ChatMessage(
      id: '',
      requestId: widget.requestId,
      senderId: user.uid,
      senderName: currentUser?.name ?? user.displayName ?? '',
      senderType: isAdmin ? ChatSender.admin : ChatSender.user,
      message: text,
      createdAt: DateTime.now(),
    );

    await ref.read(chatRepositoryProvider).sendMessage(message);

    // Kirim notifikasi ke pihak lain
    if (isAdmin) {
      // Admin kirim pesan → notif ke user
      await ref
          .read(notificationRepositoryProvider)
          .sendNotification(
            userId: request.userId,
            title: '💬 Pesan Baru dari Admin',
            message:
                'Admin mengirim pesan di request JOLE "${request.courseName}"',
            type: NotificationType.newMessage,
            referenceId: request.id,
          );
    } else {
      // User kirim pesan → notif ke admin yang handle
      if (request.assignedAdminId != null) {
        await ref
            .read(notificationRepositoryProvider)
            .sendNotification(
              userId: request.assignedAdminId!,
              title: '💬 Pesan Baru dari User',
              message:
                  '${currentUser?.name ?? 'User'} mengirim pesan di JOLE "${request.courseName}"',
              type: NotificationType.newMessage,
              referenceId: request.id,
            );
      } else {
        // Notif ke semua admin jika belum ada yang handle
        await ref
            .read(notificationRepositoryProvider)
            .sendToAllAdmins(
              title: '💬 Pesan Baru - JOLE',
              message:
                  '${currentUser?.name ?? 'User'} mengirim pesan di JOLE "${request.courseName}"',
              type: NotificationType.newMessage,
              referenceId: request.id,
            );
      }
    }

    _scrollToBottom();
  }

  // Cek apakah admin ini boleh chat
  bool _canAdminChat(JoleRequestModel request, String currentAdminId) {
    if (request.assignedAdminId == null) return true; // belum ada yang handle
    return request.assignedAdminId == currentAdminId; // hanya admin yang assign
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).value;
    final isAdmin = currentUser?.isAdmin ?? false;
    final currentUserId = ref.watch(authServiceProvider).currentUser?.uid ?? '';

    return StreamBuilder<JoleRequestModel?>(
      stream: ref.watch(joleRepositoryProvider).watchAllRequests().map((list) {
        try {
          return list.firstWhere((r) => r.id == widget.requestId);
        } catch (_) {
          return null;
        }
      }),
      builder: (context, requestSnapshot) {
        final request = requestSnapshot.data;
        if (request == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final canChat = isAdmin ? _canAdminChat(request, currentUserId) : true;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.courseName, style: const TextStyle(fontSize: 16)),
                Text(
                  request.status.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
            actions: [
              // Info assigned admin
              if (request.assignedAdminId != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '👤 ${request.assignedAdminName ?? 'Admin'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              if (isAdmin && canChat)
                PopupMenuButton<JoleStatus>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (status) =>
                      _updateStatus(context, request, status),
                  itemBuilder: (_) => JoleStatus.values
                      .where((s) => s != JoleStatus.cancelled)
                      .map(
                        (s) => PopupMenuItem(
                          value: s,
                          child: Row(
                            children: [
                              Icon(s.icon, color: s.color, size: 18),
                              const SizedBox(width: 8),
                              Text(s.label),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
          body: Column(
            children: [
              // Request info
              _RequestInfoCard(request: request),

              // Admin locking notice
              if (isAdmin && !canChat)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.orange.shade50,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: Colors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Request ini sedang ditangani oleh ${request.assignedAdminName ?? "admin lain"}. '
                          'Kamu hanya bisa melihat percakapan.',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Chat
              Expanded(
                child: StreamBuilder<List<ChatMessage>>(
                  stream: ref
                      .watch(chatRepositoryProvider)
                      .watchMessages(widget.requestId),
                  builder: (context, chatSnapshot) {
                    final messages = chatSnapshot.data ?? [];

                    if (messages.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 48,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum ada pesan.\nMulai chat dengan admin!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    _scrollToBottom();

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg.senderId == currentUserId;
                        return _ChatBubble(message: msg, isMe: isMe);
                      },
                    );
                  },
                ),
              ),

              // Input chat
              if (request.status != JoleStatus.completed &&
                  request.status != JoleStatus.cancelled &&
                  canChat)
                _ChatInput(
                  controller: _messageController,
                  onSend: () => _sendMessage(request, isAdmin),
                  requestId: widget.requestId,
                  isAdmin: isAdmin,
                  maxImages: isAdmin ? 3 : 2,
                )
              else if (!canChat)
                const SizedBox()
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    request.status == JoleStatus.completed
                        ? '✅ Request ini sudah selesai'
                        : '❌ Request ini dibatalkan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: request.status == JoleStatus.completed
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateStatus(
    BuildContext context,
    JoleRequestModel request,
    JoleStatus newStatus,
  ) async {
    String? adminNote;
    if (newStatus == JoleStatus.completed) {
      adminNote = await _showAdminNoteDialog(context);
    }

    await ref
        .read(joleRepositoryProvider)
        .updateStatus(
          request.id,
          newStatus,
          adminNote: adminNote,
          adminId: ref.read(authServiceProvider).currentUser?.uid,
        );

    final statusMessage = ChatMessage(
      id: '',
      requestId: request.id,
      senderId: 'system',
      senderName: 'System',
      senderType: ChatSender.admin,
      message:
          '📢 Status diubah menjadi: ${newStatus.label}${adminNote != null ? '\n📝 Catatan: $adminNote' : ''}',
      createdAt: DateTime.now(),
    );

    await ref.read(chatRepositoryProvider).sendMessage(statusMessage);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status diubah ke ${newStatus.label}'),
          backgroundColor: newStatus.color,
        ),
      );
    }
  }

  Future<String?> _showAdminNoteDialog(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catatan Penyelesaian'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Tambahkan catatan untuk user...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _RequestInfoCard extends ConsumerWidget {
  final JoleRequestModel request;
  const _RequestInfoCard({required this.request});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(authServiceProvider).currentUser?.uid;
    final isOwner = currentUserId == request.userId;
    final canCancel = request.status == JoleStatus.pending;

    return Container(
      padding: const EdgeInsets.all(16),
      color: request.status.color.withOpacity(0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(request.status.icon, color: request.status.color, size: 20),
              const SizedBox(width: 8),
              Text(
                request.status.label,
                style: TextStyle(
                  color: request.status.color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                request.formattedPrice,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${request.meetings.length} pertemuan: ${request.meetings.map((m) => m.meetingTitle).join(', ')}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          // Tombol batal — hanya owner & status pending
          if (isOwner) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: canCancel
                  ? OutlinedButton.icon(
                      onPressed: () => _confirmCancel(context, ref, request),
                      icon: const Icon(
                        Icons.cancel_outlined,
                        color: Colors.red,
                        size: 18,
                      ),
                      label: const Text(
                        'Batalkan Request',
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Tidak dapat dibatalkan — status: ${request.status.label}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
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

  void _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    JoleRequestModel request,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Request?'),
        content: const Text(
          'Request JOLE ini akan dibatalkan. Tindakan ini tidak dapat diurungkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(joleRepositoryProvider).cancelRequest(request.id);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Request berhasil dibatalkan'),
                    backgroundColor: Colors.orange,
                  ),
                );
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;

  const _ChatBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final isSystem = message.senderId == 'system';

    if (isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            message.message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.blue, fontSize: 12),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: message.senderType == ChatSender.admin
                  ? Colors.deepPurple
                  : Colors.blue,
              child: Text(
                message.senderName.isNotEmpty
                    ? message.senderName[0].toUpperCase()
                    : 'A',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message.senderName,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                        if (message.senderType == ChatSender.admin) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Admin',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.deepPurple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isMe ? Colors.blue : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  // Di dalam Container pesan di _ChatBubble, ganti child:
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tampilkan gambar jika ada
                      if (message.imageUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            message.imageUrl!,
                            width: 200,
                            fit: BoxFit.cover,
                            loadingBuilder: (ctx, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                width: 200,
                                height: 150,
                                color: Colors.grey.shade200,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    value: progress.expectedTotalBytes != null
                                        ? progress.cumulativeBytesLoaded /
                                              progress.expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (ctx, error, stack) {
                              return Container(
                                width: 200,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.broken_image_outlined,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Gagal load gambar',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 11,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {},
                                      child: const Text(
                                        'Tap untuk buka',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      if (message.message != '📷 Mengirim gambar')
                        Text(
                          message.message,
                          style: TextStyle(color: isMe ? Colors.white : null),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
                  child: Text(
                    _formatTime(message.createdAt),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _ChatInput extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final String requestId;
  final bool isAdmin;
  final int maxImages;

  const _ChatInput({
    required this.controller,
    required this.onSend,
    required this.requestId,
    required this.isAdmin,
    required this.maxImages,
  });

  @override
  ConsumerState<_ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends ConsumerState<_ChatInput> {
  bool _isUploading = false;

  Future<void> _pickAndSendImage() async {
    try {
      // Cek limit gambar dulu
      final user = ref.read(authServiceProvider).currentUser!;
      final uploadedCount = await ref
          .read(chatRepositoryProvider)
          .countUserImages(widget.requestId, user.uid);

      if (uploadedCount >= widget.maxImages) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '❌ Batas upload gambar tercapai. '
                'Maksimal ${widget.maxImages} gambar per request.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final service = ImageUploadService();
      final file = await service.pickImage();
      if (file == null) return;

      setState(() => _isUploading = true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Mengupload gambar... (${uploadedCount + 1}/${widget.maxImages})',
                ),
              ],
            ),
            duration: const Duration(seconds: 30),
          ),
        );
      }

      final imageUrl = await service.uploadImage(file, widget.requestId);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }

      final currentUser = ref.read(currentUserProvider).value;

      final message = ChatMessage(
        id: '',
        requestId: widget.requestId,
        senderId: user.uid,
        senderName: currentUser?.name ?? user.displayName ?? '',
        senderType: widget.isAdmin ? ChatSender.admin : ChatSender.user,
        message: '📷 Mengirim gambar',
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
      );

      await ref.read(chatRepositoryProvider).sendMessage(message);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Gambar berhasil dikirim! '
              '(${uploadedCount + 1}/${widget.maxImages})',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal upload: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.read(authServiceProvider).currentUser;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Upload button dengan cek limit
            FutureBuilder<int>(
              future: user != null
                  ? ref
                        .read(chatRepositoryProvider)
                        .countUserImages(widget.requestId, user.uid)
                  : Future.value(0),
              builder: (context, snapshot) {
                final uploadedCount = snapshot.data ?? 0;
                final isLimitReached = uploadedCount >= widget.maxImages;

                if (_isUploading) {
                  return const SizedBox(
                    width: 40,
                    height: 40,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }

                return Stack(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.image_outlined,
                        color: isLimitReached
                            ? Colors.grey.shade300
                            : Colors.grey,
                      ),
                      onPressed: isLimitReached
                          ? () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '❌ Batas upload tercapai. '
                                    'Maks ${widget.maxImages} gambar.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          : _pickAndSendImage,
                      tooltip: isLimitReached
                          ? 'Batas upload tercapai'
                          : 'Upload gambar ($uploadedCount/${widget.maxImages})',
                    ),
                    // Badge counter
                    if (uploadedCount > 0)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: isLimitReached ? Colors.red : Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$uploadedCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),

            Expanded(
              child: TextField(
                controller: widget.controller,
                decoration: InputDecoration(
                  hintText: 'Ketik pesan...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => widget.onSend(),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.blue,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed: widget.onSend,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
