import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';

class ProportionBar extends StatelessWidget {
  final List<Map<String, dynamic>> segments;
  const ProportionBar({super.key, required this.segments});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                for (var i = 0; i < segments.length; i++)
                  Expanded(
                    flex: ((segments[i]['size'] as num).toInt()).clamp(
                      1,
                      1 << 30,
                    ),
                    child: Container(
                      color: kSegmentColors[i % kSegmentColors.length],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (var i = 0; i < segments.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: kSegmentColors[i % kSegmentColors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${segments[i]['label']} (${fmtPct(segments[i]['share'] as num)})',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
