import 'package:flutter/material.dart';

class ColumnMenu extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<String> columns;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool optional;
  final String? helper;

  const ColumnMenu({
    super.key,
    required this.label,
    required this.icon,
    required this.columns,
    required this.value,
    required this.onChanged,
    this.optional = false,
    this.helper,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownMenu<String>(
        label: Text(label),
        leadingIcon: Icon(icon),
        helperText: helper,
        initialSelection: value ?? (optional ? '' : null),
        expandedInsets: EdgeInsets.zero,
        dropdownMenuEntries: [
          if (optional)
            const DropdownMenuEntry(value: '', label: '(tidak ada)'),
          ...columns.map((c) => DropdownMenuEntry(value: c, label: c)),
        ],
        onSelected: (v) => onChanged(v == '' ? null : v),
      ),
    );
  }
}
