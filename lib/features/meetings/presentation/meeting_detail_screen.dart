import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../data/meeting_repository.dart';
import '../domain/meeting_model.dart';

final _firestore = FirebaseFirestore.instance;

class MeetingDetailScreen extends ConsumerStatefulWidget {
  final String courseId;
  final String courseName;
  final Color courseColor;

  const MeetingDetailScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseColor,
  });

  @override
  ConsumerState<MeetingDetailScreen> createState() =>
      _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends ConsumerState<MeetingDetailScreen> {
  void _showAddMeetingDialog(
    BuildContext context,
    List<MeetingModel> meetings,
  ) {
    MeetingType selectedType = MeetingType.regular;
    final titleController = TextEditingController();
    DateTime? selectedDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tambah Pertemuan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Pilih tipe
              const Text(
                'Tipe Pertemuan',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Row(
                children: MeetingType.values.map((type) {
                  final selected = selectedType == type;
                  Color chipColor;
                  switch (type) {
                    case MeetingType.regular:
                      chipColor = widget.courseColor;
                      break;
                    case MeetingType.uts:
                      chipColor = Colors.orange;
                      break;
                    case MeetingType.uas:
                      chipColor = Colors.red;
                      break;
                  }
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(type.label),
                        selected: selected,
                        selectedColor: chipColor.withOpacity(0.2),
                        onSelected: (_) =>
                            setModalState(() => selectedType = type),
                        labelStyle: TextStyle(
                          color: selected ? chipColor : Colors.grey,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                        side: BorderSide(
                          color: selected ? chipColor : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              if (selectedType == MeetingType.regular) ...[
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Judul Custom (opsional)',
                    hintText: 'cth: Praktikum 1',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.title),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (selectedType != MeetingType.regular) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blue.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${selectedType.label} hanya memiliki 1 checkbox "Submit ${selectedType.label}"',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    setModalState(() => selectedDate = picked);
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  selectedDate != null
                      ? _formatDate(selectedDate!)
                      : 'Set Tanggal (opsional)',
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final nextNumber = meetings.length + 1;
                    final repo = ref.read(meetingRepositoryProvider);

                    await repo.addMeeting(
                      courseId: widget.courseId,
                      meetingNumber: nextNumber,
                      week: nextNumber,
                      meetingType: selectedType,
                      customTitle: titleController.text.trim().isEmpty
                          ? null
                          : titleController.text.trim(),
                      date: selectedDate,
                    );

                    // Auto set deadline Sabtu jika ada tanggal
                    if (selectedDate != null) {
                      final meetings2 = await repo
                          .watchMeetings(widget.courseId)
                          .first;
                      if (meetings2.isNotEmpty) {
                        await repo.setAutoDeadline(
                          meetings2.last.id,
                          selectedDate!,
                        );
                      }
                    }

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${selectedType.label} berhasil ditambahkan',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.courseColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Tambah', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditTitleDialog(BuildContext context, MeetingModel meeting) {
    final controller = TextEditingController(text: meeting.customTitle ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${meeting.displayTitle}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Judul pertemuan',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(meetingRepositoryProvider)
                  .updateMeetingTitle(meeting.id, controller.text.trim());
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteMeeting(BuildContext context, MeetingModel meeting) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pertemuan?'),
        content: Text(
          'Pertemuan "${meeting.displayTitle}" dan semua aktivitasnya akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(meetingRepositoryProvider)
                  .deleteMeeting(meeting.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pertemuan dihapus'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, List<MeetingModel> meetings) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Progress?'),
        content: const Text(
          'Semua checklist aktivitas akan direset ke belum selesai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(meetingRepositoryProvider);
              for (final meeting in meetings) {
                await repo.updateMeetingStatus(meeting.id, false);
                final activities = await _firestore
                    .collection(AppConstants.activitiesCollection)
                    .where('meetingId', isEqualTo: meeting.id)
                    .get();
                for (final doc in activities.docs) {
                  await repo.toggleActivity(doc.id, false);
                }
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Progress berhasil direset'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final meetingsStream = ref
        .watch(meetingRepositoryProvider)
        .watchMeetings(widget.courseId);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.courseName),
        backgroundColor: widget.courseColor,
        foregroundColor: Colors.white,
        actions: [
          StreamBuilder<List<MeetingModel>>(
            stream: meetingsStream,
            builder: (context, snapshot) {
              final meetings = snapshot.data ?? [];
              return IconButton(
                icon: const Icon(Icons.restart_alt),
                tooltip: 'Reset semua progress',
                onPressed: meetings.isEmpty
                    ? null
                    : () => _confirmReset(context, meetings),
              );
            },
          ),
        ],
      ),
      floatingActionButton: StreamBuilder<List<MeetingModel>>(
        stream: meetingsStream,
        builder: (context, snapshot) {
          final meetings = snapshot.data ?? [];
          return FloatingActionButton.extended(
            onPressed: () => _showAddMeetingDialog(context, meetings),
            backgroundColor: widget.courseColor,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Tambah'),
          );
        },
      ),
      body: StreamBuilder<List<MeetingModel>>(
        stream: meetingsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Tidak ada pertemuan'));
          }

          final meetings = snapshot.data!;
          final completed = meetings.where((m) => m.completed).length;
          final overdue = meetings.where((m) => m.isOverdue).length;

          return Column(
            children: [
              // Progress header
              Container(
                color: widget.courseColor.withOpacity(0.1),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$completed / ${meetings.length} pertemuan selesai',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: meetings.isEmpty
                                    ? 0
                                    : completed / meetings.length,
                                backgroundColor: Colors.grey.shade300,
                                color: widget.courseColor,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${(completed / meetings.length * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: widget.courseColor,
                          ),
                        ),
                      ],
                    ),

                    // Warning overdue
                    if (overdue > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.red,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$overdue pertemuan melewati deadline!',
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Meeting list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                  itemCount: meetings.length,
                  itemBuilder: (context, index) {
                    return _MeetingCard(
                      meeting: meetings[index],
                      courseColor: widget.courseColor,
                      onEdit: () =>
                          _showEditTitleDialog(context, meetings[index]),
                      onDelete: () =>
                          _confirmDeleteMeeting(context, meetings[index]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Meeting Card ─────────────────────────────────────────────────────────────

class _MeetingCard extends ConsumerWidget {
  final MeetingModel meeting;
  final Color courseColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MeetingCard({
    required this.meeting,
    required this.courseColor,
    required this.onEdit,
    required this.onDelete,
  });

  Color get _typeColor {
    switch (meeting.meetingType) {
      case MeetingType.uts:
        return Colors.orange;
      case MeetingType.uas:
        return Colors.red;
      case MeetingType.regular:
        return courseColor;
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: meeting.date ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      helpText: 'Pilih tanggal ${meeting.displayTitle}',
    );
    if (picked != null) {
      final repo = ref.read(meetingRepositoryProvider);
      await repo.setMeetingDate(meeting.id, picked);
      // Auto set deadline ke Sabtu minggu yang sama
      await repo.setAutoDeadline(meeting.id, picked);
    }
  }

  // Dialog set deadline manual
  Future<void> _pickDeadline(BuildContext context, WidgetRef ref) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set Deadline',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih cara set deadline:',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),

            // Otomatis
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.auto_awesome, color: Colors.blue),
              ),
              title: const Text('Otomatis'),
              subtitle: const Text(
                'Sabtu di minggu yang sama dengan tanggal pertemuan',
              ),
              onTap: () async {
                Navigator.pop(ctx);
                if (meeting.date != null) {
                  await ref
                      .read(meetingRepositoryProvider)
                      .setAutoDeadline(meeting.id, meeting.date!);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('✅ Deadline otomatis diset ke Sabtu'),
                        backgroundColor: Colors.blue,
                      ),
                    );
                  }
                } else {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('⚠️ Set tanggal pertemuan dulu!'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                }
              },
            ),

            const Divider(),

            // Manual
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.edit_calendar, color: Colors.purple),
              ),
              title: const Text('Manual'),
              subtitle: const Text('Pilih sendiri tanggal deadline'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      meeting.deadline ?? meeting.date ?? DateTime.now(),
                  firstDate: DateTime(2024),
                  lastDate: DateTime(2030),
                  helpText: 'Pilih deadline pertemuan',
                );
                if (picked != null) {
                  final deadline = DateTime(
                    picked.year,
                    picked.month,
                    picked.day,
                    23,
                    59,
                    59,
                  );
                  await ref
                      .read(meetingRepositoryProvider)
                      .setDeadline(meeting.id, deadline);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '✅ Deadline diset ke ${_formatDate(deadline)}',
                        ),
                        backgroundColor: Colors.purple,
                      ),
                    );
                  }
                }
              },
            ),

            // Hapus deadline
            if (meeting.deadline != null) ...[
              const Divider(),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete_outline, color: Colors.red),
                ),
                title: const Text(
                  'Hapus Deadline',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await ref
                      .read(meetingRepositoryProvider)
                      .removeDeadline(meeting.id);
                },
              ),
            ],

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // Warna & label status deadline
  Widget _buildDeadlineBadge() {
    if (meeting.completed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          '✅ Selesai',
          style: TextStyle(
            fontSize: 10,
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (meeting.deadline == null) return const SizedBox();

    final days = meeting.daysUntilDeadline!;

    Color badgeColor;
    String badgeText;
    IconData badgeIcon;

    if (meeting.isOverdue) {
      badgeColor = Colors.red;
      badgeText = 'Terlambat ${days.abs()} hari!';
      badgeIcon = Icons.warning_amber_rounded;
    } else if (meeting.isDueToday) {
      badgeColor = Colors.red;
      badgeText = 'Deadline hari ini!';
      badgeIcon = Icons.alarm;
    } else if (days <= 2) {
      badgeColor = Colors.orange;
      badgeText = '$days hari lagi';
      badgeIcon = Icons.access_time;
    } else {
      badgeColor = Colors.blue;
      badgeText = '$days hari lagi';
      badgeIcon = Icons.event;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(badgeIcon, size: 10, color: badgeColor),
          const SizedBox(width: 3),
          Text(
            badgeText,
            style: TextStyle(
              fontSize: 10,
              color: badgeColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSpecial = meeting.meetingType != MeetingType.regular;

    // Warna border berdasarkan status deadline
    Color cardBorderColor = Colors.transparent;
    if (meeting.isOverdue) {
      cardBorderColor = Colors.red;
    } else if (meeting.isDueToday) {
      cardBorderColor = Colors.orange;
    } else if (isSpecial) {
      cardBorderColor = _typeColor.withOpacity(0.5);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cardBorderColor, width: 1.5),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: meeting.completed
              ? Colors.green
              : meeting.isOverdue
              ? Colors.red.withOpacity(0.15)
              : _typeColor.withOpacity(0.15),
          child: meeting.completed
              ? const Icon(Icons.check, color: Colors.white, size: 18)
              : meeting.isOverdue
              ? const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 18,
                )
              : isSpecial
              ? Icon(
                  meeting.meetingType == MeetingType.uts
                      ? Icons.assignment
                      : Icons.school,
                  color: _typeColor,
                  size: 18,
                )
              : Text(
                  '${meeting.meetingNumber}',
                  style: TextStyle(
                    color: _typeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        title: Row(
          children: [
            Text(
              meeting.displayTitle,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (isSpecial) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _typeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  meeting.meetingType.label,
                  style: TextStyle(
                    fontSize: 10,
                    color: _typeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            // Status + deadline badge
            Row(
              children: [
                _buildDeadlineBadge(),
                if (meeting.date != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '📅 ${_formatDate(meeting.date!)}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ],
            ),
            // Deadline info
            if (meeting.deadline != null && !meeting.completed)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Deadline: ${_formatDate(meeting.deadline!)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: meeting.isOverdue ? Colors.red : Colors.grey,
                  ),
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tombol set tanggal
            if (meeting.date != null)
              GestureDetector(
                onTap: () => _pickDate(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _typeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatDate(meeting.date!),
                    style: TextStyle(
                      fontSize: 11,
                      color: _typeColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
            else
              IconButton(
                icon: Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: Colors.grey.shade400,
                ),
                tooltip: 'Set tanggal',
                onPressed: () => _pickDate(context, ref),
              ),

            // More options
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
                if (value == 'deadline') _pickDeadline(context, ref);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'deadline',
                  child: Row(
                    children: [
                      Icon(Icons.alarm, size: 18, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Set Deadline'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Edit Judul'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Hapus', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        children: [
          _ActivityList(
            meetingId: meeting.id,
            courseColor: _typeColor,
            meetingType: meeting.meetingType,
            meetingCompleted: meeting.completed,
          ),
        ],
      ),
    );
  }
}

// ─── Activity List ─────────────────────────────────────────────────────────────

class _ActivityList extends ConsumerWidget {
  final String meetingId;
  final Color courseColor;
  final MeetingType meetingType;
  final bool meetingCompleted;

  const _ActivityList({
    required this.meetingId,
    required this.courseColor,
    required this.meetingType,
    required this.meetingCompleted,
  });

  IconData _icon(ActivityType type) {
    switch (type) {
      case ActivityType.pretest:
        return Icons.quiz_outlined;
      case ActivityType.forum:
        return Icons.forum_outlined;
      case ActivityType.posttest:
        return Icons.assignment_outlined;
      case ActivityType.questionnaire:
        return Icons.list_alt_outlined;
      case ActivityType.submit:
        return Icons.upload_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesStream = ref
        .watch(meetingRepositoryProvider)
        .watchActivities(meetingId);

    return StreamBuilder<List<ActivityModel>>(
      stream: activitiesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final activities = snapshot.data ?? [];
        activities.sort((a, b) => a.type.index.compareTo(b.type.index));

        final completedCount = activities.where((a) => a.completed).length;
        final allDone =
            activities.isNotEmpty && completedCount == activities.length;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: activities.isEmpty
                          ? 0
                          : completedCount / activities.length,
                      backgroundColor: Colors.grey.shade200,
                      color: allDone ? Colors.green : courseColor,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$completedCount/${activities.length}',
                    style: TextStyle(
                      fontSize: 12,
                      color: allDone ? Colors.green : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ...activities.map((activity) {
              return CheckboxListTile(
                value: activity.completed,
                onChanged: (val) async {
                  await ref
                      .read(meetingRepositoryProvider)
                      .toggleActivity(activity.id, val ?? false);

                  final updatedDone = activities
                      .map((a) {
                        if (a.id == activity.id) {
                          return a.copyWith(completed: val ?? false);
                        }
                        return a;
                      })
                      .every((a) => a.completed);

                  await ref
                      .read(meetingRepositoryProvider)
                      .updateMeetingStatus(meetingId, updatedDone);
                },
                activeColor: courseColor,
                title: Text(
                  activity.type == ActivityType.submit
                      ? 'Submit ${meetingType.label}'
                      : activity.type.label,
                ),
                secondary: Icon(
                  _icon(activity.type),
                  color: activity.completed ? courseColor : Colors.grey,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}
