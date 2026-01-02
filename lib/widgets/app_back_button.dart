import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppBackButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String semanticsLabel;
  final bool alwaysShow; // Show even when Navigator can't pop

  const AppBackButton({
    super.key,
    this.onPressed,
    this.semanticsLabel = 'Back',
    this.alwaysShow = true,
  });

  @override
  State<AppBackButton> createState() => _AppBackButtonState();
}

class _AppBackButtonState extends State<AppBackButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    if (!widget.alwaysShow && !canPop) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color bg = theme.colorScheme.primary.withOpacity(isDark ? 0.20 : 0.12);
    final Color border = theme.colorScheme.primary.withOpacity(0.28);
    final Color icon = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Semantics(
        button: true,
        label: widget.semanticsLabel,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: () {
            HapticFeedback.selectionClick();
            if (widget.onPressed != null) {
              widget.onPressed!();
            } else {
              Navigator.maybePop(context);
            }
          },
          child: AnimatedScale(
            scale: _isPressed ? 0.90 : 1.0,
            duration: const Duration(milliseconds: 100),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: border),
                boxShadow: [
                  BoxShadow(
                    color: theme.shadowColor.withOpacity(_isPressed ? 0.04 : 0.08),
                    blurRadius: _isPressed ? 4.0 : 8.0,
                    offset: Offset(0, _isPressed ? 1.0 : 2.0),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: icon,
                size: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
