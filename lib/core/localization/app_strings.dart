import 'package:flutter/material.dart';
import '../../providers/app_state.dart';

/// Lightweight bilingual helper supporting English (EN) and Bangla (বাংলা).
class AppStrings {
  static String tr(bool isBangla, String en, String bn) => isBangla ? bn : en;

  static Widget buildLanguagePill(
    BuildContext context,
    AppState appState, {
    bool onDark = false,
  }) {
    final isBn = appState.isBangla;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => appState.toggleLanguage(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: onDark
              ? Colors.white.withValues(alpha: 0.16)
              : (isBn ? Colors.green.shade50 : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: onDark
                ? Colors.white.withValues(alpha: 0.35)
                : (isBn ? Colors.green.shade400 : Colors.grey.shade300),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate,
              size: 14,
              color: onDark
                  ? Colors.white
                  : (isBn ? Colors.green.shade800 : Colors.grey.shade800),
            ),
            const SizedBox(width: 5),
            Text(
              isBn ? 'বাংলা' : 'EN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: onDark
                    ? Colors.white
                    : (isBn ? Colors.green.shade800 : Colors.grey.shade800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
