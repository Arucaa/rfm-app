import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';

class SegmentCard extends StatelessWidget {
  final Map<String, dynamic> segment;
  final Color color;

  const SegmentCard({super.key, required this.segment, required this.color});

  String? _describe(String label) {
    if (label.startsWith('Aktif')) {
      return 'Belanja baru-baru ini, sering, dan nilainya besar.';
    }
    if (label.startsWith('Jarang')) {
      return 'Sudah lama tidak belanja dan jarang bertransaksi.';
    }
    return null;
  }

  Widget _tile(IconData icon, String value, String caption) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = segment['label'] as String;
    final description = _describe(label);
    final text = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: text.bodySmall?.copyWith(color: Colors.black54),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          fmtInt(segment['size'] as num),
                          style: text.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'pelanggan (${fmtPct(segment['share'] as num)})',
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _tile(
                          Icons.history,
                          '${fmtDec(segment['mean_recency'] as num, 0)} hari',
                          'terakhir belanja',
                        ),
                        const SizedBox(width: 8),
                        _tile(
                          Icons.repeat,
                          '${fmtDec(segment['mean_frequency'] as num)}x',
                          'jumlah transaksi',
                        ),
                        const SizedBox(width: 8),
                        _tile(
                          Icons.payments_outlined,
                          fmtInt(segment['mean_monetary'] as num),
                          'total belanja',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Semua angka adalah rata-rata per pelanggan.',
                      style: TextStyle(fontSize: 11, color: Colors.black45),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
