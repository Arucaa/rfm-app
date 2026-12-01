import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/section_card.dart';
import 'mapping_screen.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _pickFile() async {
    setState(() => _error = null);
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx'],
    );
    if (picked.isEmpty) return;

    final file = picked.first;
    setState(() => _loading = true);
    try {
      final Uint8List bytes = await file.readAsBytes();
      final info = await postFile('/columns', bytes, file.name, {});
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MappingScreen(
            bytes: bytes,
            filename: file.name,
            columns: List<String>.from(info['columns'] as List),
            suggested: Map<String, dynamic>.from(info['suggested'] as Map),
          ),
        ),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _hero(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kSeed, Color(0xFF7C3AED)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.groups_2_outlined,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Segmentasi Pelanggan',
            style: text.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kelompokkan pelanggan dari data transaksi memakai RFM dan K-Means.',
            style: text.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, int n, String textValue) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              '$n',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(textValue)),
        ],
      ),
    );
  }

  Widget _need(IconData icon, String label) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      backgroundColor: kBackground,
      side: const BorderSide(color: kBorder),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LoadingOverlay(
        visible: _loading,
        message: 'Membaca file...',
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _hero(context),
                    const SizedBox(height: 16),
                    SectionCard(
                      title: 'Cara kerja',
                      icon: Icons.route_outlined,
                      child: Column(
                        children: [
                          _step(
                            context,
                            1,
                            'Unggah file transaksi (CSV atau Excel).',
                          ),
                          _step(
                            context,
                            2,
                            'Cocokkan kolom file dengan informasi yang dibutuhkan.',
                          ),
                          _step(
                            context,
                            3,
                            'Lihat segmen pelanggan beserta profilnya.',
                          ),
                        ],
                      ),
                    ),
                    SectionCard(
                      title: 'Data yang dibutuhkan',
                      icon: Icons.checklist_rtl,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _need(Icons.badge_outlined, 'ID pelanggan'),
                          _need(Icons.event_outlined, 'Tanggal'),
                          _need(
                            Icons.receipt_long_outlined,
                            'ID invoice/order',
                          ),
                          _need(Icons.payments_outlined, 'Nilai transaksi'),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: Colors.black45,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Gunakan data yang sudah dianonimkan.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  onPressed: _loading ? null : _pickFile,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Pilih file (CSV / Excel)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
