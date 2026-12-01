import 'package:flutter/material.dart';

import '../api.dart';
import '../export.dart';
import '../theme.dart';

Future<void> showExportSheet(BuildContext context, Map<String, dynamic> result) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => ExportSheet(result: result),
  );
}

class ExportSheet extends StatefulWidget {
  final Map<String, dynamic> result;
  const ExportSheet({super.key, required this.result});

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  String? _busy; // 'pdf' atau 'csv'
  String? _error;

  Future<void> _run(String kind) async {
    setState(() {
      _busy = kind;
      _error = null;
    });
    try {
      if (kind == 'pdf') {
        await sharePdfReport(widget.result);
      } else {
        await shareCustomersCsv(widget.result);
      }
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal membagikan file: $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Widget _option(IconData icon, String title, String subtitle, String kind) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      enabled: _busy == null,
      onTap: () => _run(kind),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: kBorder),
      ),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: scheme.onPrimaryContainer),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: _busy == kind
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chevron_right),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ekspor hasil',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Simpan ke Files atau Drive, atau kirim lewat aplikasi lain.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            _option(
              Icons.picture_as_pdf_outlined,
              'Laporan PDF',
              'Ringkasan, profil segmen, dan catatan metode',
              'pdf',
            ),
            const SizedBox(height: 10),
            _option(
              Icons.table_chart_outlined,
              'Tabel pelanggan (CSV)',
              'ID pelanggan beserta segmennya',
              'csv',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
