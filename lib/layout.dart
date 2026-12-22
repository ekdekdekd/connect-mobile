import 'package:material_ui/material_ui.dart';

/// From this width on there is room for two columns (tablets, landscape).
const double kWideLayout = 700;

EdgeInsets pagePadding(double width) => EdgeInsets.symmetric(
  horizontal: width >= kWideLayout ? 24 : 16,
  vertical: 16,
);

/// A scrolling page that uses the full width. With [side], the two parts sit
/// next to each other on wide screens and below each other on phones.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.side});

  final List<Widget> children;
  final List<Widget>? side;

  Widget _column(List<Widget> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: items,
  );

  @override
  Widget build(BuildContext context) {
    final second = side;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final padding = pagePadding(box.maxWidth);
          if (second == null || box.maxWidth < kWideLayout) {
            return SingleChildScrollView(
              padding: padding,
              child: _column([
                ...children,
                if (second != null) ...[const SizedBox(height: 24), ...second],
              ]),
            );
          }
          return SingleChildScrollView(
            padding: padding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _column(children)),
                const SizedBox(width: 24),
                Expanded(child: _column(second)),
              ],
            ),
          );
        },
      ),
    );
  }
}
