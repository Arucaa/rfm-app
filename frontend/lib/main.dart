import 'package:flutter/material.dart';

import 'screens/upload_screen.dart';
import 'theme.dart';

void main() => runApp(const RfmApp());

class RfmApp extends StatelessWidget {
  const RfmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Segmentasi Pelanggan RFM',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const UploadScreen(),
    );
  }
}
