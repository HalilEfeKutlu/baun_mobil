import 'package:flutter/material.dart';

/// A small, app-specific campus mark using university-inspired colors.
class BaunBrandMark extends StatelessWidget {
  const BaunBrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF173D64),
                borderRadius: BorderRadius.circular(size * .32),
              ),
              child: Center(
                child: Icon(
                  Icons.menu_book_rounded,
                  color: Colors.white,
                  size: size * .55,
                ),
              ),
            ),
          ),
          Positioned(
            right: size * .1,
            top: size * .1,
            child: Container(
              width: size * .2,
              height: size * .2,
              decoration: BoxDecoration(
                color: const Color(0xFFC7474D),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: size * .035),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
