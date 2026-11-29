import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class LazyLoadScrollView extends StatefulWidget {
  const LazyLoadScrollView({
    super.key,
    required this.itemCount,
    required this.builder,
    this.pageSize = 10,
    this.initialCount,
    this.threshold = 400,
    this.trailingSlivers = const [],
    this.controller,
    this.physics,
  });

  final int itemCount;

  final List<Widget> Function(BuildContext context, int visibleCount) builder;

  final int pageSize;

  final int? initialCount;

  final double threshold;

  final List<Widget> trailingSlivers;

  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  State<LazyLoadScrollView> createState() => _LazyLoadScrollViewState();
}

class _LazyLoadScrollViewState extends State<LazyLoadScrollView> {
  late int _visible = widget.initialCount ?? widget.pageSize;
  bool _scheduled = false;
  ScrollController? _ownController;

  ScrollController get _controller =>
      widget.controller ?? (_ownController ??= ScrollController());

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }


  void _checkAfterLayout() {
    if (!_hasMore) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = _controller;
      if (c.hasClients &&
          c.positions.length == 1 &&
          c.position.hasContentDimensions) {
        _check(c.position);
      }
    });
  }

  int get _shown => math.min(_visible, widget.itemCount);
  bool get _hasMore => _visible < widget.itemCount;

  bool _check(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical &&
        _hasMore &&
        metrics.extentAfter < widget.threshold) {
      _loadMore();
    }
    return false;
  }


  void _loadMore() {
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || !_hasMore) return;
      setState(() => _visible += widget.pageSize);
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    _checkAfterLayout();
    return NotificationListener<ScrollMetricsNotification>(

      onNotification: (n) => _check(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _check(n.metrics),
        child: CustomScrollView(
          controller: _controller,
          physics: widget.physics,
          slivers: [
            ...widget.builder(context, _shown),
            if (_hasMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                ),
              ),
            ...widget.trailingSlivers,
          ],
        ),
      ),
    );
  }
}
