import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/journal_image_service.dart';

class JournalImage extends StatefulWidget {
  const JournalImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  State<JournalImage> createState() => _JournalImageState();
}

class _JournalImageState extends State<JournalImage> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = loadJournalImage(widget.path);
  }

  @override
  void didUpdateWidget(covariant JournalImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _bytes = loadJournalImage(widget.path);
    }
  }

  Widget _placeholder(Widget child) => SizedBox(
    width: widget.width,
    height: widget.height,
    child: Center(child: child),
  );

  Widget _error() => _placeholder(
    const Tooltip(
      message: 'Не удалось загрузить фото',
      child: Icon(Icons.broken_image_outlined),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error();
        final bytes = snapshot.data;
        if (bytes == null) {
          return _placeholder(const CircularProgressIndicator());
        }
        return Image.memory(
          bytes,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (_, __, ___) => _error(),
        );
      },
    );
  }
}
