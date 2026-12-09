import 'package:flutter/material.dart';

class RecordScrollPanel extends StatefulWidget {
  const RecordScrollPanel({super.key, required this.children, this.maxHeight = 360});
  final List<Widget> children;
  final double maxHeight;

  @override
  State<RecordScrollPanel> createState() => _RecordScrollPanelState();
}

class _RecordScrollPanelState extends State<RecordScrollPanel> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: widget.maxHeight),
    child: Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      trackVisibility: true,
      interactive: true,
      child: ListView(
        controller: _controller,
        primary: false,
        shrinkWrap: true,
        padding: const EdgeInsets.only(right: 12),
        children: widget.children,
      ),
    ),
  );
}
