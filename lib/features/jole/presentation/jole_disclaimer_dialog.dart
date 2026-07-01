import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JoleDisclaimerDialog extends StatefulWidget {
  final VoidCallback onAgreed;

  const JoleDisclaimerDialog({super.key, required this.onAgreed});

  @override
  State<JoleDisclaimerDialog> createState() => _JoleDisclaimerDialogState();
}

class _JoleDisclaimerDialogState extends State<JoleDisclaimerDialog> {
  bool _agreedToTerms = false;
  bool _agreedToPassword = false;
  bool _agreedToSecurity = false;

  bool get _canProceed =>
      _agreedToTerms && _agreedToPassword && _agreedToSecurity;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠️ PENTING!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      Text(
                        'Baca sebelum melanjutkan',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // Konten disclaimer
            _buildSection(
              icon: Icons.school_outlined,
              color: Colors.blue,
              title: 'Layanan JOLE — Untuk Kondisi Darurat',
              content:
                  'Layanan JOLE (Joki E-Learning) ini dirancang khusus '
                  'untuk membantu mahasiswa yang benar-benar dalam kondisi '
                  'mendesak — misalnya karena kesibukan pekerjaan, '
                  'kondisi darurat, atau waktu yang sangat terbatas.\n\n'
                  'Kami sangat menyarankan agar layanan ini TIDAK dijadikan '
                  'kebiasaan, karena proses belajar yang sesungguhnya '
                  'ada pada dirimu sendiri. Gunakan dengan bijak.',
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.security_outlined,
              color: Colors.red,
              title: 'Keamanan Data Sensitif',
              content:
                  'Untuk mengakses e-learning Mentari atas namamu, '
                  'kami memerlukan informasi sensitif berupa '
                  'USERNAME dan PASSWORD akun Mentari kamu.\n\n'
                  'Dengan menggunakan layanan ini, kamu mempercayakan '
                  'data tersebut kepada tim JOLE. Pastikan kamu telah '
                  'mempertimbangkan hal ini dengan matang sebelum melanjutkan.',
            ),

            const SizedBox(height: 16),

            _buildSection(
              icon: Icons.lock_reset_outlined,
              color: Colors.green,
              title: 'Wajib Ganti Password Setelah Selesai',
              content:
                  'Demi keamanan akunmu, kami sangat mewajibkan kamu '
                  'untuk segera mengganti password Mentari setiap kali '
                  'satu sesi JOLE telah selesai dikerjakan.\n\n'
                  'Jangan biarkan orang lain memiliki akses ke akunmu '
                  'lebih lama dari yang diperlukan.',
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 16),

            // Checkbox persetujuan
            const Text(
              'Pernyataan Persetujuan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),

            _buildCheckbox(
              value: _agreedToTerms,
              onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
              text:
                  'Saya memahami bahwa layanan JOLE hanya untuk '
                  'kondisi darurat dan tidak akan saya jadikan kebiasaan.',
            ),

            _buildCheckbox(
              value: _agreedToSecurity,
              onChanged: (v) => setState(() => _agreedToSecurity = v ?? false),
              text:
                  'Saya memahami risiko berbagi informasi sensitif '
                  '(username & password) dan telah mempertimbangkannya '
                  'dengan matang.',
            ),

            _buildCheckbox(
              value: _agreedToPassword,
              onChanged: (v) => setState(() => _agreedToPassword = v ?? false),
              text:
                  'Saya berkomitmen untuk mengganti password Mentari '
                  'segera setelah setiap sesi JOLE selesai dikerjakan.',
            ),

            const SizedBox(height: 20),

            // Tombol
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _canProceed
                        ? () {
                            Navigator.pop(context);
                            widget.onAgreed();
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: const Text(
                      'Saya Setuju & Lanjutkan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),

            if (!_canProceed) ...[
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Centang semua pernyataan untuk melanjutkan',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required IconData icon,
    required Color color,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(content, style: const TextStyle(fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.blue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                text,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper untuk show disclaimer
Future<void> showJoleDisclaimer(
  BuildContext context,
  VoidCallback onAgreed,
) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => JoleDisclaimerDialog(onAgreed: onAgreed),
  );
}
