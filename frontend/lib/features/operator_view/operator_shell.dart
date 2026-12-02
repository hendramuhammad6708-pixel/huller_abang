import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/sesi.dart';
import '../pelanggan/pelanggan_controller.dart';
import '../pengaturan/pengaturan_controller.dart';
import '../penggilingan/padi_masuk_controller.dart';
import '../penggilingan/penggilingan_page.dart';
import '../penjemuran/penjemuran_page.dart';
import '../penjemuran/penjemuran_service.dart';
import 'pengambilan_beras_page.dart';

/// Kerangka tampilan Operator: Padi Masuk, Penjemuran, Penggilingan, dan
/// Pengambilan Beras.
/// Dirancang mobile-first dan dipakai [HomeShell] saat role bukan owner.
class OperatorShell extends StatefulWidget {
  const OperatorShell({super.key});

  @override
  State<OperatorShell> createState() => _OperatorShellState();
}

class _Menu {
  final String label;
  final IconData ikon;
  final IconData ikonAktif;
  const _Menu(this.label, this.ikon, this.ikonAktif);
}

class _OperatorShellState extends State<OperatorShell> {
  final _pelanggan = PelangganController();
  final _pengaturan = PengaturanController();
  final _padiMasuk = PadiMasukController();
  final _penggilingan = PadiMasukController(status: 'siap_giling');
  int _index = 0;

  @override
  void dispose() {
    _pelanggan.dispose();
    _pengaturan.dispose();
    _padiMasuk.dispose();
    _penggilingan.dispose();
    super.dispose();
  }

  static const _menu = [
    _Menu('Padi Masuk', Icons.grain_outlined, Icons.grain_rounded),
    _Menu('Penjemuran', Icons.wb_sunny_outlined, Icons.wb_sunny_rounded),
    _Menu('Penggilingan', Icons.settings_outlined, Icons.settings_rounded),
    _Menu(
      'Pengambilan Beras',
      Icons.rice_bowl_outlined,
      Icons.rice_bowl_rounded,
    ),
  ];

  Future<void> _keluar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(Icons.logout_rounded, size: 32),
        title: const Text('Keluar?', textAlign: TextAlign.center),
        content: const Text(
          'Anda akan keluar dari aplikasi.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) await Sesi.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    final nama = Sesi.instance.user?.nama ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _menu[_index].label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (nama.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Center(
                child: Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _keluar,
            iconSize: 24,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      // Lebar dibatasi agar tetap rapi di tablet
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: IndexedStack(
            index: _index,
            children: [
              PenggilinganPage(
                controller: _padiMasuk,
                pelanggan: _pelanggan,
                pengaturan: _pengaturan,
              ),
              PenjemuranPage(
                service: PenjemuranService(),
                onBukaPenggilingan: () => setState(() => _index = 2),
              ),
              PenggilinganPage(
                controller: _penggilingan,
                pelanggan: _pelanggan,
                pengaturan: _pengaturan,
              ),
              const PengambilanBerasPage(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 72, // area sentuh besar untuk operator di lapangan
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.mint,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final m in _menu)
            NavigationDestination(
              icon: Icon(m.ikon, size: 26),
              selectedIcon: Icon(m.ikonAktif, size: 26),
              label: m.label,
            ),
        ],
      ),
    );
  }
}
