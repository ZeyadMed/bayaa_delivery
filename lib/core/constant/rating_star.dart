import 'package:flutter/material.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final int maxStars;
  final double starSize;
  final Color filledColor;
  final Color unfilledColor;
  final TextStyle? ratingTextStyle;
  final TextStyle? countTextStyle;
  final String? reviewText;

  const RatingStars({
    super.key,
    required this.rating,
    this.maxStars = 5,
    this.starSize = 16,
    this.filledColor = Colors.amber,
    this.unfilledColor = Colors.grey,
    this.ratingTextStyle,
    this.countTextStyle,
    this.reviewText,
  }) : assert(
         rating >= 0 && rating <= maxStars,
         'Rating must be between 0 and $maxStars',
       );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Stack(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                maxStars,
                (index) =>
                    Icon(Icons.star, size: starSize, color: unfilledColor),
              ),
            ),
            Row(
              textDirection: TextDirection.rtl,
              mainAxisSize: MainAxisSize.min,
              children: List.generate(maxStars, (index) {
                double fillPercent = rating.toDouble() - index;
                if (fillPercent >= 1) {
                  fillPercent = 1;
                } else if (fillPercent <= 0) {
                  fillPercent = 0;
                }

                return ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return LinearGradient(
                      stops: [fillPercent, fillPercent],
                      colors: [filledColor, unfilledColor],
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.srcATop,
                  child: Icon(Icons.star, size: starSize, color: Colors.white),
                );
              }),
            ),
          ],
        ),
        // const SizedBox(width: 4),
        // Text(
        //   rating.toStringAsFixed(1),
        //   style: ratingTextStyle ??
        //       TextStyle(fontSize: 16.sp, color: Colors.grey[600]),
        // ),
        // if (reviewText != null) ...[
        //   const SizedBox(width: 4),
        //   Text(
        //     reviewText!,
        //     style: countTextStyle ??
        //         TextStyle(fontSize: 12, color: Colors.grey[600]),
        //   ),
        // ],
      ],
    );
  }
}
