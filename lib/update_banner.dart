import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'app_update.dart';
import 'l10n.dart';

/// Puts the "new version is ready" banner above every page.
class UpdateBannerHost extends StatefulWidget {
  const UpdateBannerHost({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateBannerHost> createState() => _UpdateBannerHostState();
}

class _UpdateBannerHostState extends State<UpdateBannerHost> {
  late final AppLifecycleListener _lifecycle;
  Timer? _firstCheck;
  double? _progress;
  File? _apk;
  String? _apkVersion;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: refreshUpdateOffer);
    _firstCheck = Timer(const Duration(seconds: 4), refreshUpdateOffer);
  }

  @override
  void dispose() {
    _firstCheck?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// One tap: download inside the app, then hand the file to Android.
  Future<void> _install(MobileUpdateOffer offer) async {
    if (_progress != null) return;
    setState(() => _problem = null);
    try {
      var apk = _apkVersion == offer.version ? _apk : null;
      if (apk == null || !await apk.exists()) {
        setState(() => _progress = 0);
        apk = await downloadApk(
          offer,
          await updateCacheDirectory(),
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        );
        _apk = apk;
        _apkVersion = offer.version;
      }
      if (inMeeting.value) return;
      if (!await installApk(apk)) _problem = 'update.allowInstall';
    } catch (_) {
      _problem = 'update.downloadFailed';
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([updateOffer, inMeeting]),
      builder: (context, _) {
        final offer = updateOffer.value;
        final show = offer != null && !inMeeting.value;
        return Column(
          children: [
            if (show) _banner(context, offer),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: show,
                child: widget.child,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _banner(BuildContext context, MobileUpdateOffer offer) {
    final t = localeController.l10n;
    final progress = _progress;
    final text = progress != null
        ? t
              .t('update.downloading')
              .replaceAll('{percent}', '${(progress * 100).floor()}')
        : t
              .t(_problem ?? 'update.banner')
              .replaceAll('{version}', offer.version);
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: () => unawaited(_install(offer)),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: progress == null && _problem == null
                    ? Marquee(text: text)
                    : Text(text, maxLines: 2),
              ),
              TextButton(
                onPressed: progress == null
                    ? () => unawaited(_install(offer))
                    : null,
                child: Text(t.t('update.now')),
              ),
              IconButton(
                tooltip: t.t('update.later'),
                onPressed: progress == null ? () => dismissUpdate(offer) : null,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line of text that keeps scrolling past. Still if motion is turned off.
class Marquee extends StatefulWidget {
  const Marquee({super.key, required this.text});

  final String text;

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(widget.text, maxLines: 2);
    }
    final direction = Directionality.of(context);
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: style),
      textDirection: direction,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    final height = painter.height;
    painter.dispose();
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) => ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final travel = (box.maxWidth + width) * _controller.value;
              // Text enters from the side it is read from last.
              final left = direction == TextDirection.ltr
                  ? box.maxWidth - travel
                  : travel - width;
              return Stack(
                children: [
                  Positioned(left: left, width: width + 1, child: child!),
                ],
              );
            },
            child: Text(widget.text, maxLines: 1, softWrap: false),
          ),
        ),
      ),
    );
  }
}
