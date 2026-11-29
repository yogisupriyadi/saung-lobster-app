import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saunglobster/main.dart';
import 'package:saunglobster/screens/login_page.dart';
import 'package:saunglobster/widgets/komponen_ui.dart';

void main() {
  testWidgets('Aplikasi SaungLobster memuat LoginPage dengan elemen lengkap',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const SaungLobsterApp(homeOverride: LoginPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('SAUNG LOBSTER'), findsOneWidget);
    expect(find.text('Lupa password?'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    // Pastikan tombol Daftar Mitra Panen membuka mode registrasi petani
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Pelanggan'), findsOneWidget);
  });

  testWidgets('GlassPrimaryButton menampilkan animasi loading saat isLoading',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassPrimaryButton(
              label: 'Masuk',
              isLoading: true,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Memproses...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('GlassFeedbackDialog merender animasi sukses & tombol tutup',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  GlassFeedbackDialog.show(
                    context,
                    isSuccess: true,
                    title: 'Berhasil Uji',
                    message: 'Animasi feedback siap untuk pameran UAS.',
                  );
                },
                child: const Text('Buka Dialog'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();

    expect(find.text('Berhasil Uji'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Berhasil Uji'), findsNothing);
  });
}
