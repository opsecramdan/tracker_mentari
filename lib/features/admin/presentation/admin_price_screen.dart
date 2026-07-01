import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../jole/data/jole_price_repository.dart';
import '../../jole/domain/jole_price_model.dart';

class AdminPriceScreen extends ConsumerWidget {
  const AdminPriceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pricesStream = ref
        .watch(jolePriceRepositoryProvider)
        .watchAllPrices();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Harga Jole'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          // Set harga global
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Set harga global',
            onPressed: () => _showGlobalPriceDialog(context, ref),
          ),
          // Tambah harga manual
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Tambah harga',
            onPressed: () => _showAddPriceDialog(context, ref),
          ),
        ],
      ),
      body: StreamBuilder<List<JolePriceModel>>(
        stream: pricesStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final prices = snapshot.data ?? [];

          if (prices.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.price_change_outlined,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  const Text('Belum ada harga terdaftar'),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showAddPriceDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Harga'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: prices.length,
            itemBuilder: (context, index) {
              final price = prices[index];
              return _PriceCard(
                price: price,
                onEdit: () => _showEditPriceDialog(context, ref, price),
                onDelete: () => _confirmDelete(context, ref, price),
                onToggle: (val) => ref
                    .read(jolePriceRepositoryProvider)
                    .toggleActive(price.id, val),
              );
            },
          );
        },
      ),
    );
  }

  void _showGlobalPriceDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: '5000');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Harga Global'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Set harga yang sama untuk semua mata kuliah',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga per pertemuan',
                prefixText: 'Rp ',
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
              final price = int.tryParse(controller.text) ?? 5000;
              await ref.read(jolePriceRepositoryProvider).setGlobalPrice(price);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ Harga global diset ke Rp $price'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Set Semua'),
          ),
        ],
      ),
    );
  }

  void _showAddPriceDialog(BuildContext context, WidgetRef ref) {
    final courseNameController = TextEditingController();
    final priceController = TextEditingController(text: '5000');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Harga Matkul'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: courseNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Mata Kuliah',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga per pertemuan',
                prefixText: 'Rp ',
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
              await ref
                  .read(jolePriceRepositoryProvider)
                  .addPrice(
                    courseId: 'manual_${DateTime.now().millisecondsSinceEpoch}',
                    courseName: courseNameController.text.trim(),
                    pricePerMeeting: int.tryParse(priceController.text) ?? 5000,
                  );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _showEditPriceDialog(
    BuildContext context,
    WidgetRef ref,
    JolePriceModel price,
  ) {
    final controller = TextEditingController(text: '${price.pricePerMeeting}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Harga — ${price.courseName}'),
        content: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Harga per pertemuan',
            prefixText: 'Rp ',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final newPrice = int.tryParse(controller.text) ?? 5000;
              await ref
                  .read(jolePriceRepositoryProvider)
                  .updatePrice(price.id, newPrice);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Harga berhasil diupdate'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    JolePriceModel price,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Harga?'),
        content: Text('Hapus harga untuk ${price.courseName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(jolePriceRepositoryProvider).deletePrice(price.id);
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
}

class _PriceCard extends StatelessWidget {
  final JolePriceModel price;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  const _PriceCard({
    required this.price,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: price.isActive
              ? Colors.green.withOpacity(0.15)
              : Colors.grey.withOpacity(0.15),
          child: Icon(
            Icons.book_outlined,
            color: price.isActive ? Colors.green : Colors.grey,
          ),
        ),
        title: Text(
          price.courseName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          price.isActive ? price.formattedPrice : 'Nonaktif',
          style: TextStyle(
            color: price.isActive ? Colors.green : Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Toggle aktif
            Switch(
              value: price.isActive,
              onChanged: onToggle,
              activeColor: Colors.green,
            ),
            // More options
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'edit') onEdit();
                if (val == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Edit Harga'),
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
      ),
    );
  }
}
