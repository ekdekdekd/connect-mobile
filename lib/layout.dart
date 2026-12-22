import 'dart:math';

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

class GalleryLayout {
  const GalleryLayout({
    required this.columns,
    required this.rows,
    required this.tile,
  });

  final int columns;
  final int rows;
  final Size tile;

  int get pageSize => columns * rows;
}

const double kGalleryGap = 8;

/// Finds the grid that shows everyone as large as possible, up to 5 by 5.
/// Whoever does not fit at a readable size goes to the next page.
GalleryLayout galleryLayout(int people, Size area) {
  const maxSide = 5;
  const smallest = Size(120, 90);
  Size tileFor(int columns, int rows) => Size(
    max(0, (area.width - kGalleryGap * (columns - 1)) / columns),
    max(0, (area.height - kGalleryGap * (rows - 1)) / rows),
  );
  // Tiles may be upright or wide, but not a narrow strip.
  Size shaped(Size cell) => Size(
    min(cell.width, cell.height * 16 / 9),
    min(cell.height, cell.width * 4 / 3),
  );

  GalleryLayout? best;
  var bestShown = 0;
  var bestArea = 0.0;
  for (var columns = 1; columns <= maxSide; columns++) {
    for (var rows = 1; rows <= maxSide; rows++) {
      final tile = shaped(tileFor(columns, rows));
      if (columns * rows > 1 &&
          (tile.width < smallest.width || tile.height < smallest.height)) {
        continue;
      }
      final shown = min(max(people, 1), columns * rows);
      final tileArea = tile.width * tile.height;
      if (shown > bestShown || (shown == bestShown && tileArea > bestArea)) {
        best = GalleryLayout(columns: columns, rows: rows, tile: tile);
        bestShown = shown;
        bestArea = tileArea;
      }
    }
  }
  return best!;
}

/// Shows [tiles] in pages that can be swiped or turned with the arrows.
class Gallery extends StatefulWidget {
  const Gallery({super.key, required this.tiles, required this.color});

  final List<Widget> tiles;
  final Color color;

  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _turn(int to) => _pages.animateToPage(
    to,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const barHeight = 48.0;
        final count = widget.tiles.length;
        var layout = galleryLayout(count, box.biggest);
        final paged = count > layout.pageSize;
        if (paged) {
          layout = galleryLayout(
            count,
            Size(box.maxWidth, max(0, box.maxHeight - barHeight)),
          );
        }
        final size = layout.pageSize;
        final pageCount = max(1, (count / size).ceil());
        final page = min(_page, pageCount - 1);
        return Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: pageCount,
                onPageChanged: (to) => setState(() => _page = to),
                itemBuilder: (context, index) => Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: kGalleryGap,
                    runSpacing: kGalleryGap,
                    children: [
                      for (final tile in widget.tiles.skip(index * size).take(size))
                        SizedBox(
                          // Rounded down so a full row always fits.
                          width: layout.tile.width.floorToDouble(),
                          height: layout.tile.height.floorToDouble(),
                          child: tile,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (paged)
              SizedBox(
                height: barHeight,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Previous page',
                      color: widget.color,
                      onPressed: page == 0 ? null : () => _turn(page - 1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      '${page * size + 1}–${min((page + 1) * size, count)} / $count',
                      style: TextStyle(color: widget.color),
                    ),
                    IconButton(
                      tooltip: 'Next page',
                      color: widget.color,
                      onPressed: page >= pageCount - 1
                          ? null
                          : () => _turn(page + 1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
