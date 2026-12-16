import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostaqem/src/core/translations/translations_repository.dart';
import 'package:mostaqem/src/screens/home/providers/home_providers.dart';
import 'package:mostaqem/src/shared/widgets/async_widget.dart';
import 'package:mostaqem/src/shared/widgets/tooltip_icon.dart';

/// Fullscreen Unsplash background: shimmer while the first image loads,
/// crossfade between images after that, retry button on error.
class RandomBackground extends ConsumerStatefulWidget {
  const new({this.wrap, super.key});

  /// Wraps each image, e.g. in an edge blur. Applied per image inside the
  /// crossfade: effects that snapshot their child (SoftEdgeBlur) kept showing
  /// the old picture when the image under them changed.
  final Widget Function(Widget image)? wrap;

  @override
  ConsumerState<RandomBackground> createState() => _RandomBackgroundState();
}

class _RandomBackgroundState extends ConsumerState<RandomBackground> {
  @override
  void initState() {
    super.initState();
    // The provider is keepAlive: without this, reopening fullscreen after a
    // failure would show the old error forever.
    if (ref.read(fetchRandomImageProvider).hasError) {
      // Not during build: Riverpod forbids modifying providers mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _retry();
      });
    }
  }

  void _retry() => ref.invalidate(fetchRandomImageProvider);

  @override
  Widget build(BuildContext context) {
    final image = ref.watch(fetchRandomImageProvider);
    // invalidate() is a "refresh": when() would keep the old error on screen
    // while refetching, so the retry button looked dead. Show the shimmer.
    if (image.isLoading && !image.hasValue) return const _Shimmer();
    return AsyncWidget(
      value: image,
      loading: () => const _Shimmer(),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.tr.something_went_wrong),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: Text(context.tr.retry),
            ),
          ],
        ),
      ),
      data: (url) {
        final image = SizedBox.expand(
          child: Image.network(url, fit: BoxFit.cover),
        );
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: KeyedSubtree(
            key: ValueKey(url),
            child: widget.wrap?.call(image) ?? image,
          ),
        );
      },
    );
  }
}

/// "Change image" button that turns into a progress ring (download progress
/// when known) until the next image is ready, and ignores clicks meanwhile.
class NextImageButton extends ConsumerStatefulWidget {
  const new({required this.message, super.key});
  final String message;

  @override
  ConsumerState<NextImageButton> createState() => _NextImageButtonState();
}

class _NextImageButtonState extends ConsumerState<NextImageButton> {
  var _loading = false;

  Future<void> _next() async {
    if (_loading || ref.read(fetchRandomImageProvider).isLoading) return;
    setState(() => _loading = true);
    try {
      await ref.read(fetchRandomImageProvider.notifier).next();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Also spin while the provider itself refetches (empty-buffer fallback).
    final busy = _loading || ref.watch(fetchRandomImageProvider).isLoading;
    final progress = ref.watch(nextImageProgressProvider);
    return ToolTipIconButton(
      message: widget.message,
      onPressed: _next,
      icon: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                // Indeterminate until bytes arrive, and once decoding.
                value: progress == null || progress >= 1 ? null : progress,
              ),
            )
          : const Icon(Icons.arrow_forward_outlined),
    );
  }
}

class _Shimmer extends StatefulWidget {
  const new();

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainerHigh;
    final highlight = scheme.surfaceContainerHighest;
    if (MediaQuery.disableAnimationsOf(context)) {
      return SizedBox.expand(child: ColoredBox(color: base));
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Highlight band sweeps from off-screen left to off-screen right.
        final x = -3 + 4 * _controller.value;
        return SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(x, -0.3),
                end: Alignment(x + 2, 0.3),
                colors: [base, highlight, base],
                stops: const [0.35, 0.5, 0.65],
              ),
            ),
          ),
        );
      },
    );
  }
}
