import 'package:flutter/material.dart';

extension WidgetExtension on Widget {
  Widget sizedBox({double? height, double? width}) => SizedBox(
        height: height,
        width: width,
      );
  Padding addPadding({double? left, double? right, double? top, double? bottom}) => Padding(
        padding: EdgeInsets.only(left: left ?? 0, right: right ?? 0, top: top ?? 0, bottom: bottom ?? 0),
        child: this,
      );
  Padding addPaddingSymmetric({double? horizontal, double? vertical}) => Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontal ?? 0, vertical: vertical ?? 0),
        child: this,
      );
  FittedBox fitBox({BoxFit fit = BoxFit.scaleDown}) => FittedBox(fit: fit,child: this,);
}