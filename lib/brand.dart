import 'package:material_ui/material_ui.dart';
import 'theme.dart';

/// Shared EKD Connect mark + wordmark for join/auth/home.
class EkdBrandMark extends StatelessWidget {
  const EkdBrandMark({
    super.key,
    this.size = 56,
    this.showTagline = true,
    this.centered = false,
  });

  final double size;
  final bool showTagline;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final align = centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/ekd-connect.png',
          height: size,
          fit: BoxFit.contain,
          semanticLabel: 'EKD Connect',
        ),
        const SizedBox(height: 10),
        Text(
          'EKD Connect',
          textAlign: textAlign,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: EkdColors.brown,
                fontWeight: FontWeight.w700,
              ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            'Where everyone has a place.',
            textAlign: textAlign,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: EkdColors.charcoal.withValues(alpha: 0.75),
                ),
          ),
        ],
      ],
    );
  }
}
