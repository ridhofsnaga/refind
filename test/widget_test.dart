import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:refind/core/theme/app_theme.dart';
import 'package:refind/core/utils/validators.dart';
import 'package:refind/core/widgets/empty_state.dart';
import 'package:refind/core/widgets/error_state.dart';
import 'package:refind/core/widgets/item_card.dart';
import 'package:refind/core/widgets/primary_button.dart';
import 'package:refind/core/widgets/segmented_control.dart';
import 'package:refind/core/widgets/status_chip.dart';
import 'package:refind/models/report_model.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('AppValidators', () {
    test('validasi nama lengkap, email, password, dan telepon Indonesia', () {
      expect(AppValidators.fullName('Ab'), isNotNull);
      expect(AppValidators.fullName('Muhammad Ridho'), isNull);

      expect(AppValidators.email('bukan-email'), isNotNull);
      expect(AppValidators.email('ridho@mahasiswa.ui.ac.id'), isNull);

      expect(AppValidators.password('1234567'), isNotNull);
      expect(AppValidators.password('rahasia123'), isNull);

      expect(AppValidators.optionalPhone(''), isNull);
      expect(AppValidators.optionalPhone('12345'), isNotNull);
      expect(AppValidators.optionalPhone('081234567890'), isNull);
    });

    test('validasi laporan dan bukti klaim minimal 20 karakter', () {
      expect(AppValidators.itemTitle('ab'), isNotNull);
      expect(AppValidators.itemTitle('Dompet Hitam'), isNull);

      expect(AppValidators.itemDescription('pendek'), isNotNull);
      expect(
        AppValidators.itemDescription('Dompet kulit hitam tertinggal di meja kantin.'),
        isNull,
      );

      expect(AppValidators.claimMessage('terlalu singkat'), isNotNull);
      expect(
        AppValidators.claimMessage(
          'Di bagian dalam ada stiker kecil dan kartu mahasiswa atas nama Ridho.',
        ),
        isNull,
      );
    });
  });

  group('ReportModel', () {
    test('memetakan status ke nilai progressValue', () {
      final now = DateTime.now();
      final active = ReportModel(
        id: 'r1',
        userId: 'u1',
        categoryId: 1,
        title: 'Kunci Motor',
        description: 'Kunci motor Honda Vario warna hitam.',
        type: 'lost',
        location: 'Parkiran FMIPA',
        incidentDate: now,
        status: 'active',
        createdAt: now,
        updatedAt: now,
      );
      expect(active.progressValue, 0.2);
      expect(active.copyWith(status: 'claimed').progressValue, 0.7);
      expect(active.copyWith(status: 'resolved').progressValue, 1.0);
    });
  });

  group('Core Widgets', () {
    testWidgets('PrimaryButton, StatusChip, ItemCard, EmptyState, ErrorState render dengan teks Indonesia',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Mulai Sekarang',
                    onPressed: () => tapped = true,
                  ),
                  StatusChip.reportStatus('active'),
                  StatusChip.claimStatus('approved'),
                  ItemCard(
                    title: 'Dompet Hitam',
                    type: 'lost',
                    status: 'active',
                    categoryName: 'Wallet & Money',
                    location: 'Kantin Pusat',
                    incidentDate: DateTime(2026, 11, 12),
                    isHighlighted: true,
                    onTap: () {},
                  ),
                  EmptyState(
                    title: 'Kosong',
                    message: 'Belum ada data',
                    actionLabel: 'Reset Filter',
                    onAction: () {},
                  ),
                  ErrorState(
                    message: 'Koneksi gagal',
                    onRetry: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Mulai Sekarang'), findsOneWidget);
      expect(find.text('Aktif'), findsWidgets);
      expect(find.text('Disetujui'), findsOneWidget);
      expect(find.text('Dompet Hitam'), findsOneWidget);
      expect(find.text('Reset Filter'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.tap(find.text('Mulai Sekarang'));
      expect(tapped, isTrue);
    });

    testWidgets('SegmentedControl aman saat kosong dan ItemCard tidak overflow di layar 360px',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SegmentedControl<String>(
                    items: const [],
                    selectedValue: '',
                    onChanged: (_) {},
                  ),
                  Expanded(
                    child: GridView.builder(
                      itemCount: 2,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 310,
                      ),
                      itemBuilder: (_, index) => ItemCard(
                        title: 'Tas Ransel Laptop Warna Hitam Panjang Sekali',
                        type: index == 0 ? 'lost' : 'found',
                        status: 'active',
                        categoryName: 'Bags',
                        location: 'Gedung Perpustakaan Pusat Lantai 3',
                        incidentDate: DateTime(2026, 11, 12),
                        isHighlighted: index == 0,
                        claimCount: 12,
                        onTap: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(ItemCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
