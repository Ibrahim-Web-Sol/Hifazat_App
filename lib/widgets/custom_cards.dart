import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StandardCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const StandardCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg), // 20px
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.xxl), // 16px
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10, // shadow-sm to md
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class GradientCard extends StatelessWidget {
  final Widget child;
  
  const GradientCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl), // 32px
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFFDB2777)], // primary to pink-600
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xxxl), // 24px
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 25, // shadow-2xl
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class InfoBannerCard extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color baseColor;

  const InfoBannerCard({
    super.key, 
    required this.text, 
    required this.icon,
    this.baseColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.base), // 16px
      decoration: BoxDecoration(
        color: baseColor.withOpacity(0.1),
        border: Border.all(color: baseColor.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(AppRadius.xxl), // 16px
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: baseColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(AppRadius.md), // 12px
            ),
            child: Icon(icon, color: baseColor, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: AppColors.foreground, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}