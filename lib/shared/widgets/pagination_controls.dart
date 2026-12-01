import 'package:flutter/material.dart';

class PaginationControls extends StatelessWidget {
  const PaginationControls({
    super.key,
    required this.pageText,
    this.onPrevious,
    this.onNext,
  });

  final String pageText;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final buttonStyle = TextButton.styleFrom(
      minimumSize: const Size(
        kMinInteractiveDimension,
        kMinInteractiveDimension,
      ),
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Text(pageText),
        TextButton(
          style: buttonStyle,
          onPressed: onPrevious,
          child: const Text('Anterior'),
        ),
        TextButton(
          style: buttonStyle,
          onPressed: onNext,
          child: const Text('Siguiente'),
        ),
      ],
    );
  }
}
