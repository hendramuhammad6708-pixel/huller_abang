import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Placeholder modul pengambilan beras (halaman sungguhan dikerjakan Sprint 4,
/// branch feature/fe-pengambilan-beras). Boleh dibuka operator.
class PengambilanBerasPage extends StatelessWidget {
  const PengambilanBerasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Text(
              'Pengambilan Beras',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Catat beras yang diambil pelanggan',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.rice_bowl_rounded,
                    size: 56,
                    color: AppColors.mintText,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Modul Pengambilan Beras\nSegera Hadir',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Pengambilan beras dan daftar pelanggan\n'
                    'yang belum mengambil akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
