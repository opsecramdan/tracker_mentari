import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/domain/user_model.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/presentation/auth_controller.dart';

class AdminUserScreen extends ConsumerWidget {
  const AdminUserScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Management User'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Buat Admin Baru',
            onPressed: () => _showCreateAdminDialog(context, ref),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          final users = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['uid'] = doc.id;
            return UserModel.fromFirestore(data);
          }).toList();

          final admins = users.where((u) => u.isAdmin).toList();
          final regularUsers = users.where((u) => !u.isAdmin).toList();
          final activeUsers = regularUsers
              .where((u) => !(u.isDisabled))
              .toList();
          final disabledUsers = regularUsers
              .where((u) => u.isDisabled)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Admin
              _SectionHeader(
                title: 'Admin',
                count: admins.length,
                color: Colors.deepPurple,
              ),
              const SizedBox(height: 8),
              ...admins.map(
                (u) => _UserCard(
                  user: u,
                  onToggleRole: () => _toggleRole(context, u, 'user'),
                  onToggleDisable: null,
                ),
              ),

              const SizedBox(height: 16),

              // Active users
              _SectionHeader(
                title: 'User Aktif',
                count: activeUsers.length,
                color: Colors.blue,
              ),
              const SizedBox(height: 8),
              ...activeUsers.map(
                (u) => _UserCard(
                  user: u,
                  onToggleRole: () => _toggleRole(context, u, 'admin'),
                  onToggleDisable: () => _confirmDisable(context, u, true),
                ),
              ),

              if (disabledUsers.isNotEmpty) ...[
                const SizedBox(height: 16),

                // Disabled users
                _SectionHeader(
                  title: '🚫 User Diblokir',
                  count: disabledUsers.length,
                  color: Colors.red,
                ),
                const SizedBox(height: 8),
                ...disabledUsers.map(
                  (u) => _UserCard(
                    user: u,
                    onToggleRole: null,
                    onToggleDisable: () => _confirmDisable(context, u, false),
                    isDisabled: true,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _toggleRole(
    BuildContext context,
    UserModel user,
    String newRole,
  ) async {
    await FirebaseFirestore.instance
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .update({'role': newRole});

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ ${user.name} dijadikan ${newRole == 'admin' ? 'Admin' : 'User biasa'}',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _confirmDisable(BuildContext context, UserModel user, bool disable) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(disable ? '🚫 Blokir User?' : '✅ Aktifkan User?'),
        content: Text(
          disable
              ? 'User "${user.name}" akan diblokir dan tidak bisa login.'
              : 'User "${user.name}" akan diaktifkan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseFirestore.instance
                  .collection(AppConstants.usersCollection)
                  .doc(user.uid)
                  .update({'isDisabled': disable});

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      disable
                          ? '🚫 ${user.name} berhasil diblokir'
                          : '✅ ${user.name} berhasil diaktifkan',
                    ),
                    backgroundColor: disable ? Colors.red : Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: disable ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            child: Text(disable ? 'Blokir' : 'Aktifkan'),
          ),
        ],
      ),
    );
  }

  void _showCreateAdminDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat Akun Admin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Admin',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final authService = ref.read(authServiceProvider);
                await authService.registerWithEmail(
                  name: nameController.text.trim(),
                  email: emailController.text.trim(),
                  password: passwordController.text,
                );

                final snap = await FirebaseFirestore.instance
                    .collection(AppConstants.usersCollection)
                    .where('email', isEqualTo: emailController.text.trim())
                    .limit(1)
                    .get();

                if (snap.docs.isNotEmpty) {
                  await snap.docs.first.reference.update({'role': 'admin'});
                }

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Akun admin berhasil dibuat!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Buat Admin'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback? onToggleRole;
  final VoidCallback? onToggleDisable;
  final bool isDisabled;

  const _UserCard({
    required this.user,
    required this.onToggleRole,
    required this.onToggleDisable,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isDisabled ? Colors.red.shade50 : null,
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundImage: user.photoUrl != null
                  ? NetworkImage(user.photoUrl!)
                  : null,
              backgroundColor: user.isAdmin ? Colors.deepPurple : Colors.blue,
              child: user.photoUrl == null
                  ? Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white),
                    )
                  : null,
            ),
            if (isDisabled)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.block, size: 10, color: Colors.white),
                ),
              ),
          ],
        ),
        title: Text(
          user.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDisabled ? Colors.red : null,
          ),
        ),
        subtitle: Text(
          user.email,
          style: TextStyle(color: isDisabled ? Colors.red.shade300 : null),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Role badge
            if (onToggleRole != null)
              GestureDetector(
                onTap: onToggleRole,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: user.isAdmin
                        ? Colors.deepPurple.withOpacity(0.1)
                        : Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    user.isAdmin ? 'ADMIN' : 'USER',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: user.isAdmin ? Colors.deepPurple : Colors.blue,
                    ),
                  ),
                ),
              ),

            // Block/Unblock button
            if (onToggleDisable != null) ...[
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  isDisabled ? Icons.lock_open_outlined : Icons.block_outlined,
                  color: isDisabled ? Colors.green : Colors.red,
                  size: 20,
                ),
                tooltip: isDisabled ? 'Aktifkan user' : 'Blokir user',
                onPressed: onToggleDisable,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
