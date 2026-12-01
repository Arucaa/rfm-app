/// Angka bulat dengan pemisah ribuan titik: 4535 -> "4.535".
String fmtInt(num v) {
  final s = v.round().abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return v < 0 ? '-$buf' : buf.toString();
}

/// Desimal dengan koma: 8.44 -> "8,4".
String fmtDec(num v, [int digits = 1]) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// Proporsi 0..1 menjadi persen: 0.3845 -> "38,5%".
String fmtPct(num share) => '${fmtDec(share * 100)}%';
