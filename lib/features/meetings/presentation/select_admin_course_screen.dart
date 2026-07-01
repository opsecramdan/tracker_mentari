import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../course/data/course_repository.dart';
import '../../course/domain/course_model.dart';
import '../../jole/data/jole_course_repository.dart';
import '../../jole/domain/jole_course_model.dart';

class SelectAdminCourseScreen extends ConsumerStatefulWidget {
  const SelectAdminCourseScreen({super.key});

  @override
  ConsumerState<SelectAdminCourseScreen> createState() =>
      _SelectAdminCourseScreenState();
}

class _SelectAdminCourseScreenState
    extends ConsumerState<SelectAdminCourseScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addCourse(
    BuildContext context,
    JoleCourseModel joleCourse,
  ) async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) return;

    try {
      final course = CourseModel(
        id: '',
        userId: user.uid,
        name: joleCourse.courseName,
        lecturer: '',
        sks: joleCourse.sks,
        colorHex: '1565C0',
        createdAt: DateTime.now(),
      );

      await ref.read(courseRepositoryProvider).addCourse(course);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${joleCourse.courseName} berhasil ditambahkan!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final coursesStream = ref
        .watch(joleCourseRepositoryProvider)
        .watchActiveCourses();

    return Scaffold(
      appBar: AppBar(title: const Text('Pilih Mata Kuliah')),
      body: Column(
        children: [
          // Search
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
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

          // List
          Expanded(
            child: StreamBuilder<List<JoleCourseModel>>(
              stream: coursesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final all = snapshot.data ?? [];
                final filtered = _searchQuery.isEmpty
                    ? all
                    : all
                          .where(
                            (c) => c.courseName.toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ),
                          )
                          .toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 48,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Mata kuliah tidak ditemukan',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final course = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.withOpacity(0.15),
                          child: Text(
                            course.courseName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          course.courseName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${course.sks} SKS · ${course.meetings.length} pertemuan · ${course.formattedPrice}/pertemuan',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: ElevatedButton(
                          onPressed: () => _addCourse(context, course),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Pilih'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
