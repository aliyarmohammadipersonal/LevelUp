import 'package:flutter/material.dart';
import '../weight/weight_screen.dart';

class WeightShortcut extends StatelessWidget {
  const WeightShortcut({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const WeightScreen()),
      ),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFF111317),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF2A2D33)),
        ),
        child: const Row(
          children: [
            Icon(Icons.monitor_weight_outlined, color: Color(0xFFF4F1E8)),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مدیریت وزن',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF4F1E8),
                      fontSize: 13,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'ثبت وزن، مشاهده‌ی نمودار و تعیین هدف',
                    style: TextStyle(color: Color(0xFFA4A7AF), fontSize: 10),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded, color: Color(0xFFF4F1E8)),
          ],
        ),
      ),
    );
  }
}
