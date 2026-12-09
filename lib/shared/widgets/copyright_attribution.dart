import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class CopyrightFooter extends StatelessWidget {
  const CopyrightFooter({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.line, width: .7)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.copyright_rounded, size: 13, color: AppColors.subtle),
              SizedBox(width: 6),
              _CopyrightText(color: AppColors.muted, fontSize: 11),
            ],
          ),
        ),
      );
}

class CopyrightBadge extends StatelessWidget {
  const CopyrightBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_outlined, size: 14, color: AppColors.primaryLight),
            SizedBox(width: 7),
            _CopyrightText(color: AppColors.primaryLight, fontSize: 11),
          ],
        ),
      );
}

class _CopyrightText extends StatelessWidget {
  final Color color;
  final double fontSize;

  const _CopyrightText({required this.color, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final year = _faDigits(DateTime.now().year.toString());
    return Text(
      '© $year علی یارمحمدی',
      textDirection: TextDirection.rtl,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        letterSpacing: .1,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

String _faDigits(String value) => value.replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );
