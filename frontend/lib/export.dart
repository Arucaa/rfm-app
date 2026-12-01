import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import 'api.dart';

/// Minta backend membuat laporan PDF, lalu buka menu bagikan Android.
Future<void> sharePdfReport(Map<String, dynamic> result) async {
  // Daftar pelanggan tidak perlu dikirim ulang untuk laporan.
  final slim = Map<String, dynamic>.from(result)..remove('customers');
  final bytes = await postJsonForBytes('/report/pdf', {'result': slim});
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
      fileNameOverrides: ['laporan_segmentasi.pdf'],
      subject: 'Laporan segmentasi pelanggan',
    ),
  );
}

String _q(Object? v) => '"${v.toString().replaceAll('"', '""')}"';

/// Buat CSV (ID pelanggan, nomor klaster, label) lalu buka menu bagikan.
Future<void> shareCustomersCsv(Map<String, dynamic> result) async {
  final customers = result['customers'] as List;
  final buf = StringBuffer('customer_id,cluster,segment_label\n');
  for (final c in customers) {
    buf.write('${_q(c['customer_id'])},${c['cluster']},${_q(c['label'])}\n');
  }
  final bytes = Uint8List.fromList(utf8.encode(buf.toString()));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'text/csv')],
      fileNameOverrides: ['segmentasi_pelanggan.csv'],
      subject: 'Tabel segmentasi pelanggan',
    ),
  );
}
