import 'package:flutter_test/flutter_test.dart';
import 'package:saunglobster/models/stock_batch.dart';
import 'package:saunglobster/services/batch_qr_service.dart';

void main() {
  group('StockBatch & BatchQrService', () {
    test('generateBatchCode menghasilkan format SLB-YYYYMMDD-XXXX', () {
      final tgl = DateTime(2026, 11, 30, 14, 30);
      final code = BatchQrService.instance.generateBatchCode(tgl);

      expect(code, startsWith('SLB-20261130-'));
      expect(code.length, 17);
      expect(RegExp(r'^SLB-20261130-[A-Z0-9]{4}$').hasMatch(code), isTrue);
    });

    test('parseQrInput mengenali payload resmi, JSON ringkas, dan kode manual', () {
      final svc = BatchQrService.instance;

      final resmi = svc.parseQrInput('SAUNGLOBSTER_BATCH:abc123XYZ');
      expect(resmi.batchId, 'abc123XYZ');
      expect(resmi.batchCode, isNull);

      final jsonRes = svc.parseQrInput(
        '{"batchId":"doc99","batchCode":"SLB-20261130-ABCD"}',
      );
      expect(jsonRes.batchId, 'doc99');
      expect(jsonRes.batchCode, 'SLB-20261130-ABCD');

      final manual = svc.parseQrInput('slb-20261130-k9m2');
      expect(manual.batchId, isNull);
      expect(manual.batchCode, 'SLB-20261130-K9M2');
    });

    test('StockBatch.bisaDirestock hanya true saat status Label Dicetak', () {
      final base = StockBatch(
        id: 'batch001',
        batchCode: 'SLB-20261130-A2B3',
        namaPetani: 'Kolam Pak Rahmat',
        kotaAsal: 'Bandung Barat',
        kategoriId: 'konsumsi_4_5_inci',
        namaKategori: 'Konsumsi 4-5 Inci',
        beratKg: 6.5,
        catatanQc: 'Aktif, capit lengkap, Grade A',
        status: StockBatch.statusLabelDicetak,
        tanggalTimbang: DateTime(2026, 11, 30, 10, 0),
      );

      expect(base.qrPayload, 'SAUNGLOBSTER_BATCH:batch001');
      expect(base.bisaDirestock, isTrue);
      expect(
        base.copyWith(status: StockBatch.statusMasukStok).bisaDirestock,
        isFalse,
      );
      expect(
        base.copyWith(status: StockBatch.statusTerjual).bisaDirestock,
        isFalse,
      );
    });
  });
}
