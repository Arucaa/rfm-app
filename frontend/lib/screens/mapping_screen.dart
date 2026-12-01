import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/column_menu.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/section_card.dart';
import '../widgets/step_header.dart';
import 'result_screen.dart';

class MappingScreen extends StatefulWidget {
  final Uint8List bytes;
  final String filename;
  final List<String> columns;
  final Map<String, dynamic> suggested;

  const MappingScreen({
    super.key,
    required this.bytes,
    required this.filename,
    required this.columns,
    required this.suggested,
  });

  @override
  State<MappingScreen> createState() => _MappingScreenState();
}

class _MappingScreenState extends State<MappingScreen> {
  String? customerId;
  String? date;
  String? invoiceId;
  String? amount;
  String? quantity;
  String? unitPrice;
  String? cancellation;
  bool useAmount = true;
  int k = 2;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    String? pick(String key) {
      final v = widget.suggested[key];
      return (v is String && widget.columns.contains(v)) ? v : null;
    }

    customerId = pick('customer_id');
    date = pick('date');
    invoiceId = pick('invoice_id');
    amount = pick('amount');
    quantity = pick('quantity');
    unitPrice = pick('unit_price');
    useAmount = !(quantity != null && unitPrice != null);
  }

  Future<void> _run() async {
    final missing = <String>[];
    if (customerId == null) missing.add('ID pelanggan');
    if (date == null) missing.add('Tanggal');
    if (invoiceId == null) missing.add('ID invoice/order');
    if (useAmount && amount == null) missing.add('Nilai transaksi');
    if (!useAmount && (quantity == null || unitPrice == null)) {
      missing.add('Quantity dan Harga satuan');
    }
    if (missing.isNotEmpty) {
      setState(() => _error = 'Lengkapi dulu: ${missing.join(', ')}.');
      return;
    }

    final mapping = <String, String>{
      'customer_id': customerId!,
      'date': date!,
      'invoice_id': invoiceId!,
      if (useAmount) 'amount': amount!,
      if (!useAmount) 'quantity': quantity!,
      if (!useAmount) 'unit_price': unitPrice!,
      if (cancellation != null) 'cancellation': cancellation!,
    };

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await postFile('/segment', widget.bytes, widget.filename, {
        'mapping': jsonEncode(mapping),
        'k': k.toString(),
      });
      if (!mounted) return;
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultScreen(result: result)));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _fileChip() {
    final mb = widget.bytes.length / (1024 * 1024);
    final size = mb >= 1
        ? '${fmtDec(mb)} MB'
        : '${fmtDec(widget.bytes.length / 1024, 0)} KB';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.description_outlined),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.filename,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(size, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _autoNote() {
    if (widget.suggested.isEmpty) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.only(bottom: 14, left: 4),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 16, color: Colors.black45),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kolom ditebak otomatis dari namanya. Periksa sebelum menjalankan.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  Widget _advanced(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Icon(
            Icons.tune,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text(
            'Pengaturan lanjutan',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownMenu<int>(
              label: const Text('Jumlah segmen (K)'),
              initialSelection: k,
              expandedInsets: EdgeInsets.zero,
              dropdownMenuEntries: [
                for (var i = 2; i <= 10; i++)
                  DropdownMenuEntry(value: i, label: '$i'),
              ],
              onSelected: (v) => setState(() => k = v ?? 2),
            ),
            if (k != 2)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'K selain 2 belum divalidasi pada penelitian. '
                  'Baca hasilnya dengan hati-hati.',
                  style: TextStyle(color: Colors.orange.shade800),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cols = widget.columns;
    return Scaffold(
      appBar: AppBar(),
      body: LoadingOverlay(
        visible: _loading,
        message: 'Memproses data...\nFile besar bisa butuh beberapa detik.',
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                children: [
                  const StepHeader(
                    step: 2,
                    title: 'Pemetaan kolom',
                    subtitle: 'Pilih kolom di file yang sesuai dengan tiap informasi.',
                  ),
                  _fileChip(),
                  _autoNote(),
                  SectionCard(
                    title: 'Identitas dan waktu',
                    icon: Icons.badge_outlined,
                    child: Column(
                      children: [
                        ColumnMenu(
                          label: 'ID pelanggan',
                          icon: Icons.person_outline,
                          columns: cols,
                          value: customerId,
                          onChanged: (v) => setState(() => customerId = v),
                        ),
                        ColumnMenu(
                          label: 'Tanggal transaksi',
                          icon: Icons.event_outlined,
                          columns: cols,
                          value: date,
                          onChanged: (v) => setState(() => date = v),
                        ),
                        ColumnMenu(
                          label: 'ID invoice/order',
                          icon: Icons.receipt_long_outlined,
                          columns: cols,
                          value: invoiceId,
                          onChanged: (v) => setState(() => invoiceId = v),
                        ),
                      ],
                    ),
                  ),
                  SectionCard(
                    title: 'Nilai transaksi',
                    icon: Icons.payments_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: true,
                              label: Text('Satu kolom nilai'),
                            ),
                            ButtonSegment(
                              value: false,
                              label: Text('Qty × harga'),
                            ),
                          ],
                          selected: {useAmount},
                          onSelectionChanged: (s) =>
                              setState(() => useAmount = s.first),
                        ),
                        const SizedBox(height: 16),
                        if (useAmount)
                          ColumnMenu(
                            label: 'Nilai transaksi',
                            icon: Icons.attach_money,
                            columns: cols,
                            value: amount,
                            onChanged: (v) => setState(() => amount = v),
                          )
                        else ...[
                          ColumnMenu(
                            label: 'Quantity',
                            icon: Icons.numbers,
                            columns: cols,
                            value: quantity,
                            onChanged: (v) => setState(() => quantity = v),
                          ),
                          ColumnMenu(
                            label: 'Harga satuan',
                            icon: Icons.sell_outlined,
                            columns: cols,
                            value: unitPrice,
                            onChanged: (v) => setState(() => unitPrice = v),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SectionCard(
                    title: 'Pembatalan (opsional)',
                    icon: Icons.block,
                    child: ColumnMenu(
                      label: 'Penanda pembatalan',
                      icon: Icons.cancel_outlined,
                      columns: cols,
                      value: cancellation,
                      optional: true,
                      helper:
                          'Baris yang nilainya diawali huruf "C" dibuang. '
                          'Contoh: InvoiceNo pada Online Retail.',
                      onChanged: (v) => setState(() => cancellation = v),
                    ),
                  ),
                  _advanced(context),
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
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    FilledButton.icon(
                      onPressed: _loading ? null : _run,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Jalankan segmentasi'),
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
