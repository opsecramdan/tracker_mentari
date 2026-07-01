import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/jole_course_repository.dart';
import '../data/jole_repository.dart';
import '../domain/jole_course_model.dart';
import '../domain/jole_request_model.dart';
import '../presentation/payment_screen.dart';
import 'jole_detail_screen.dart';
import '../data/course_request_repository.dart';
import '../../notification/data/notification_repository.dart';
import '../../notification/domain/notification_model.dart';

class CreateJoleScreen extends ConsumerStatefulWidget {
  const CreateJoleScreen({super.key});

  @override
  ConsumerState<CreateJoleScreen> createState() => _CreateJoleScreenState();
}

class _CreateJoleScreenState extends ConsumerState<CreateJoleScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  JoleCourseModel? _selectedCourse;
  final Set<int> _selectedMeetingIndices = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _totalPrice =>
      _selectedMeetingIndices.length *
      (_selectedCourse?.pricePerMeeting ?? 5000);

  String _formatPrice(int price) =>
      'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

  Future<void> _submitRequest() async {
    if (_selectedCourse == null || _selectedMeetingIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih mata kuliah dan pertemuan dulu!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final user = ref.read(authServiceProvider).currentUser!;

    final selectedMeetings = _selectedMeetingIndices
        .map((i) => _selectedCourse!.meetings[i])
        .toList();

    final meetingItems = selectedMeetings
        .map(
          (m) => JoleMeetingItem(
            meetingId: '${_selectedCourse!.id}_${m.title}',
            meetingNumber:
                _selectedMeetingIndices.toList().indexOf(
                  _selectedMeetingIndices.toList().firstWhere(
                    (i) => _selectedCourse!.meetings[i].title == m.title,
                  ),
                ) +
                1,
            meetingTitle: m.title,
            price: m.pricePerMeeting,
          ),
        )
        .toList();

    final request = JoleRequestModel(
      id: '',
      userId: user.uid,
      userName: user.displayName ?? '',
      userEmail: user.email ?? '',
      courseId: _selectedCourse!.id,
      courseName: _selectedCourse!.courseName,
      meetings: meetingItems,
      totalPrice: _totalPrice,
      status: JoleStatus.pending,
      createdAt: DateTime.now(),
    );

    try {
      final requestId = await ref
          .read(joleRepositoryProvider)
          .createRequest(request);

      if (mounted) {
        // ← Langsung ke chat, skip payment
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => JoleDetailScreen(requestId: requestId),
          ),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '✅ Request JOLE terkirim! Silakan chat dengan admin.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showRequestCourseDialog() {
    final courseController = TextEditingController();
    int? selectedSks;
    int? selectedSemester;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.send_outlined, color: Colors.blue),
              SizedBox(width: 8),
              Text('Request Mata Kuliah Baru'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: courseController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Mata Kuliah',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.book_outlined),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [2, 3].map((sks) {
                    final selected = selectedSks == sks;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () => setDialogState(() => selectedSks = sks),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Colors.blue
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: selected
                                    ? Colors.blue
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Text(
                              '$sks SKS',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: selected ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<int>(
                  value: selectedSemester,
                  decoration: const InputDecoration(
                    labelText: 'Semester',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Pilih Semester'),
                  items: List.generate(8, (i) => i + 1)
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text('Semester $s'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedSemester = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                if (courseController.text.trim().isEmpty ||
                    selectedSks == null ||
                    selectedSemester == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lengkapi semua data!'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);

                final user = ref.read(authServiceProvider).currentUser!;

                // Simpan ke collection terpisah
                await ref
                    .read(courseRequestRepositoryProvider)
                    .createRequest(
                      userId: user.uid,
                      userName: user.displayName ?? '',
                      userEmail: user.email ?? '',
                      courseName: courseController.text.trim(),
                      sks: selectedSks!,
                      semester: selectedSemester!,
                    );

                // Notif ke semua admin
                await ref
                    .read(notificationRepositoryProvider)
                    .sendToAllAdmins(
                      title: '📚 Request Matkul Baru',
                      message:
                          '${user.displayName} request matkul "${courseController.text.trim()}" (${selectedSks} SKS, Semester $selectedSemester)',
                      type: NotificationType.newJoleRequest,
                    );

                // Popup konfirmasi ke user
                if (context.mounted) {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 28,
                          ),
                          SizedBox(width: 8),
                          Text('Request Terkirim!'),
                        ],
                      ),
                      content: const Text(
                        'Permintaan mata kuliah kamu telah berhasil dikirim ke admin.\n\n'
                        'Harap tunggu konfirmasi dalam 1x24 jam ke depan. '
                        'Kamu akan mendapat notifikasi jika sudah diproses.',
                      ),
                      actions: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('OK, Mengerti'),
                        ),
                      ],
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send),
              label: const Text('Kirim Request'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coursesStream = ref
        .watch(joleCourseRepositoryProvider)
        .watchActiveCourses();

    return Scaffold(
      appBar: AppBar(title: const Text('Request JOLE')),
      body: StreamBuilder<List<JoleCourseModel>>(
        stream: coursesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allCourses = snapshot.data ?? [];

          // Filter berdasarkan search
          final courses = _searchQuery.isEmpty
              ? allCourses
              : allCourses
                    .where(
                      (c) => c.courseName.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ),
                    )
                    .toList();

          return Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Cari mata kuliah...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                  ),
                ),
              ),

              // Course list
              Expanded(
                child: courses.isEmpty
                    ? _buildEmptyState()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        children: [
                          // Info harga
                          if (_selectedCourse != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.blue.withOpacity(0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.sell_outlined,
                                    color: Colors.blue,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Harga: ${_formatPrice(_selectedCourse!.pricePerMeeting)} / pertemuan',
                                    style: const TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Matkul list
                          ...courses.map((course) {
                            final isSelected = _selectedCourse?.id == course.id;
                            return _CourseCard(
                              course: course,
                              isSelected: isSelected,
                              selectedMeetingIndices: isSelected
                                  ? _selectedMeetingIndices
                                  : {},
                              onCourseSelected: () {
                                setState(() {
                                  _selectedCourse = course;
                                  _selectedMeetingIndices.clear();
                                });
                              },
                              onMeetingToggle: (index) {
                                setState(() {
                                  if (_selectedMeetingIndices.contains(index)) {
                                    _selectedMeetingIndices.remove(index);
                                  } else {
                                    _selectedMeetingIndices.add(index);
                                  }
                                });
                              },
                              onSelectAll: () {
                                setState(() {
                                  if (_selectedMeetingIndices.length ==
                                      course.meetings.length) {
                                    _selectedMeetingIndices.clear();
                                  } else {
                                    _selectedMeetingIndices.addAll(
                                      List.generate(
                                        course.meetings.length,
                                        (i) => i,
                                      ),
                                    );
                                  }
                                });
                              },
                            );
                          }),

                          // Request matkul baru
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _showRequestCourseDialog,
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text(
                              'Tidak ada yang cocok? Request matkul baru',
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              // Bottom total & submit
              if (_selectedMeetingIndices.isNotEmpty)
                _BottomBar(
                  totalPrice: _totalPrice,
                  count: _selectedMeetingIndices.length,
                  pricePerMeeting: _selectedCourse?.pricePerMeeting ?? 5000,
                  onSubmit: _submitRequest,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'Mata kuliah "$_searchQuery" tidak ditemukan'
                : 'Belum ada mata kuliah tersedia',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          const Text(
            'Coba request ke admin untuk menambahkan',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showRequestCourseDialog,
            icon: const Icon(Icons.send),
            label: const Text('Request Matkul ke Admin'),
          ),
        ],
      ),
    );
  }
}

// Course card widget
class _CourseCard extends StatelessWidget {
  final JoleCourseModel course;
  final bool isSelected;
  final Set<int> selectedMeetingIndices;
  final VoidCallback onCourseSelected;
  final ValueChanged<int> onMeetingToggle;
  final VoidCallback onSelectAll;

  const _CourseCard({
    required this.course,
    required this.isSelected,
    required this.selectedMeetingIndices,
    required this.onCourseSelected,
    required this.onMeetingToggle,
    required this.onSelectAll,
  });

  String _formatPrice(int price) =>
      'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? Colors.blue : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header matkul
          ListTile(
            leading: CircleAvatar(
              backgroundColor: isSelected ? Colors.blue : Colors.grey.shade200,
              child: Text(
                course.courseName.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              course.courseName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (course.description.isNotEmpty)
                  Text(
                    course.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                Text(
                  '${_formatPrice(course.pricePerMeeting)} / pertemuan · ${course.meetings.length} pertemuan tersedia',
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ],
            ),
            trailing: Icon(
              isSelected ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: isSelected ? Colors.blue : Colors.grey,
            ),
            onTap: onCourseSelected,
          ),

          // Meeting list (expand saat dipilih)
          if (isSelected && course.meetings.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Text(
                    'Pilih Pertemuan:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: onSelectAll,
                    child: Text(
                      selectedMeetingIndices.length == course.meetings.length
                          ? 'Batal Semua'
                          : 'Pilih Semua',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            ...course.meetings.asMap().entries.map((entry) {
              final index = entry.key;
              final meeting = entry.value;
              final isChecked = selectedMeetingIndices.contains(index);

              return CheckboxListTile(
                dense: true,
                value: isChecked,
                onChanged: (_) => onMeetingToggle(index),
                title: Text(
                  meeting.title,
                  style: const TextStyle(fontSize: 14),
                ),
                secondary: Text(
                  _formatPrice(meeting.pricePerMeeting),
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                activeColor: Colors.blue,
              );
            }),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

// Bottom bar total
class _BottomBar extends StatelessWidget {
  final int totalPrice;
  final int count;
  final int pricePerMeeting;
  final VoidCallback onSubmit;

  const _BottomBar({
    required this.totalPrice,
    required this.count,
    required this.pricePerMeeting,
    required this.onSubmit,
  });

  String _formatPrice(int price) =>
      'Rp ${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total:', style: TextStyle(fontSize: 15)),
              Text(
                _formatPrice(totalPrice),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$count pertemuan × ${_formatPrice(pricePerMeeting)}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: onSubmit,
              icon: const Icon(Icons.chat_outlined),
              label: const Text(
                'Chat dengan Admin',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
