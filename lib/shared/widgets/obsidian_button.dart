import 'package:flutter/material.dart';
import '../../app/tokens.dart';

enum ObsidianButtonStyle { primary, secondary, danger, gold }

class ObsidianButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final ObsidianButtonStyle style;
  final bool fullWidth;

  const ObsidianButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.style = ObsidianButtonStyle.primary,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
        ] else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 10),
        ],
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );

    Decoration decoration;
    Color textColor = Colors.white;

    switch (style) {
      case ObsidianButtonStyle.primary:
        decoration = BoxDecoration(
          gradient: ObsidianTokens.violetGradient,
          borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
          boxShadow: [
            BoxShadow(
              color: ObsidianTokens.imperialViolet.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
        break;
      case ObsidianButtonStyle.gold:
        decoration = BoxDecoration(
          gradient: ObsidianTokens.goldGradient,
          borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
          boxShadow: [
            BoxShadow(
              color: ObsidianTokens.antiqueGold.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
        textColor = ObsidianTokens.obsidian;
        break;
      case ObsidianButtonStyle.secondary:
        decoration = BoxDecoration(
          color: ObsidianTokens.graphite,
          borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
          border: Border.all(color: ObsidianTokens.slateBorder, width: 1.5),
        );
        textColor = ObsidianTokens.platinum;
        break;
      case ObsidianButtonStyle.danger:
        decoration = BoxDecoration(
          color: ObsidianTokens.crimsonError.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
          border: Border.all(color: ObsidianTokens.crimsonError, width: 1.5),
        );
        textColor = ObsidianTokens.crimsonError;
        break;
    }

    Widget container = Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: decoration,
      child: DefaultTextStyle(
        style: TextStyle(color: textColor),
        child: IconTheme(
          data: IconThemeData(color: textColor),
          child: child,
        ),
      ),
    );

    return InkWell(
      onTap: isLoading ? null : onPressed,
      borderRadius: BorderRadius.circular(ObsidianTokens.radiusMedium),
      child: fullWidth ? SizedBox(width: double.infinity, child: container) : container,
    );
  }
}
