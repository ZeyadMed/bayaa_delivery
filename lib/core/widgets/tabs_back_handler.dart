import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Back-button behaviour for a bottom-nav shell:
/// - on any tab other than the first one, back goes to the first tab;
/// - on the first tab, back must be pressed twice (within [exitWindow]) to exit.
///
/// Pages pushed on top of the shell keep their normal back behaviour, since
/// they are popped before this scope is consulted.
class TabsBackHandler extends StatefulWidget {
  const TabsBackHandler({
    super.key,
    required this.isOnFirstTab,
    required this.goToFirstTab,
    required this.child,
    this.exitWindow = const Duration(seconds: 2),
  });

  final bool isOnFirstTab;
  final VoidCallback goToFirstTab;
  final Widget child;
  final Duration exitWindow;

  @override
  State<TabsBackHandler> createState() => _TabsBackHandlerState();
}

class _TabsBackHandlerState extends State<TabsBackHandler> {
  DateTime? _lastBackPress;

  void _onBack() {
    if (!widget.isOnFirstTab) {
      _lastBackPress = null;
      widget.goToFirstTab();
      return;
    }

    final now = DateTime.now();
    final last = _lastBackPress;
    if (last != null && now.difference(last) < widget.exitWindow) {
      SystemNavigator.pop();
      return;
    }

    _lastBackPress = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'اضغط رجوع مرة أخرى للخروج',
            textAlign: TextAlign.center,
          ),
          duration: widget.exitWindow,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: widget.child,
    );
  }
}
