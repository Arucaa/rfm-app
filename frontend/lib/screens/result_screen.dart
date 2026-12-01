import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';
import '../widgets/export_sheet.dart';
import '../widgets/proportion_bar.dart';
import '../widgets/section_card.dart';
import '../widgets/segment_card.dart';
import '../widgets/warning_card.dart';

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  const ResultScreen({super.key, required this.result});

  Widget _miniStat(IconData icon, String value, String caption) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    caption,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kSeed, Color(0xFF7C3AED)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${fmtInt(result['n_customers'] as num)} pelanggan',
            style: text.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'dari ${fmtInt(result['n_rows_uploaded'] as num)} baris data',
            style: text.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _miniStat(Icons.pie_chart_outline, '${result['k']} segmen', 'hasil pengelompokan'),
              const SizedBox(width: 10),
              _miniStat(
                Icons.shopping_bag_outlined,
                fmtPct(result['one_time_buyer_share'] as num),
                'pelanggan sekali beli',
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final segments = List<Map<String, dynamic>>.from(
      (result['segments'] as List).map((e) => Map<String, dynamic>.from(e)),
    );
    final warnings = List<String>.from(result['warnings'] as List);

    return Scaffold(
      appBar: AppBar(title: const Text('Hasil segmentasi')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                _summary(context),
                for (final w in warnings) WarningCard(message: w),
                SectionCard(
                  title: 'Komposisi pelanggan',
                  icon: Icons.donut_small_outlined,
                  child: ProportionBar(segments: segments),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
                  child: Text(
                    'Profil tiap segmen',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                for (var i = 0; i < segments.length; i++)
                  SegmentCard(
                    segment: segments[i],
                    color: kSegmentColors[i % kSegmentColors.length],
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: kBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: () => showExportSheet(context, result),
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Ekspor laporan'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.of(context).popUntil((route) => route.isFirst),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Mulai lagi'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
