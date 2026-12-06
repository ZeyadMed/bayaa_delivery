import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../utils/fonts.dart';

class CustomTextFormField extends FormField<String> {
  final String hintText;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixIconTap;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextEditingController? controller;
  final Iterable<String> autofillHints;
  final Color borderColor;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final ValueChanged<String>? onChanged;
  final AutovalidateMode autovalidateMode;
  final bool validateOnFocusLost;
  final bool readOnly;
  CustomTextFormField({
    super.key,
    String? initialValue,
    super.onSaved,
    super.validator, // <-- Validator added here
    this.hintText = '',
    this.prefixIcon,
    this.suffixIcon,
    this.readOnly = false,
    this.onSuffixIconTap,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.controller,
    this.autofillHints = const [],
    this.borderColor = AppColors.kcyancolor,
    this.inputFormatters,
    this.textAlign = TextAlign.left,
    this.onChanged,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.validateOnFocusLost = true,
  }) : super(
    initialValue: initialValue ?? controller?.text,
    builder: (FormFieldState<String> field) {
      final state = field as _CustomTextFieldState;
      return state.build(field.context);
    },
  );

  @override
  FormFieldState<String> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends FormFieldState<String> {
  late TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  CustomTextFormField get widget => super.widget as CustomTextFormField;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.initialValue);
    _controller.addListener(_handleChange);
    _focusNode = FocusNode();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant CustomTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_handleChange);
      _controller = widget.controller ?? TextEditingController();
      _controller.addListener(_handleChange);
      if (oldWidget.controller == null) {
        _controller.text = value ?? '';
      }
    }
    if (widget.initialValue != oldWidget.initialValue && _controller.text != widget.initialValue) {
      _controller.text = widget.initialValue ?? '';
    }
    if (value != _controller.text) {
      _controller.text = value ?? '';
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleChange);
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleChange() {
    final text = _controller.text;

    // ✅ Clear error UI as soon as user starts editing
    if (errorText != null) {
      setState(() {
        // Rebuild the widget — error will disappear
        // Validation will only return error when .validate() is called again
      });
    }

    if (text != value) {
      didChange(text); // updates internal value
    }
    widget.onChanged?.call(text);
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (!
        _focusNode.hasFocus && widget.validateOnFocusLost) {
      // Validate only when focus is lost (more user-friendly)
      // validate();
    }
  }


  @override
  Widget build(BuildContext context) {
    //final theme = Theme.of(context);
    final textDirection = Directionality.of(context);
    final locale = Localizations.localeOf(context);

    final textAlign = widget.textAlign == TextAlign.start || widget.textAlign == TextAlign.end
        ? (textDirection == TextDirection.ltr ? widget.textAlign : _flipTextAlign(widget.textAlign))
        : widget.textAlign;

    // Use RTL alignment if language is Arabic
    final resolvedTextAlign = locale.languageCode == 'ar'
        ? TextAlign.right
        : (textAlign != TextAlign.start && textAlign != TextAlign.end ? textAlign : TextAlign.left);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.kwhitecolor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextFormField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: widget.keyboardType,
        obscureText: widget.obscureText,
        inputFormatters: widget.inputFormatters,
        autofillHints: widget.autofillHints,
        style: const TextStyle(fontSize: 16, color: Colors.black),
        textAlign: resolvedTextAlign,
        autovalidateMode: widget.autovalidateMode,
        readOnly: widget.readOnly,
        // ✅ This is the key: Use the validator passed to CustomTextFormField
        validator: widget.validator,

        // ✅ Keep internal state in sync
        onChanged: (val) {
          if (val != value) {
            didChange(val); // updates FormField state
          }
          widget.onChanged?.call(val);
        },

        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          hintText: widget.hintText,
          hintStyle: TextStyle(
            color: Colors.grey,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            fontFamily: Fonts.font,
          ),
          border: InputBorder.none,
          prefixIcon: widget.prefixIcon != null
              ? Icon(widget.prefixIcon, color: AppColors.mainColor)
              : null,
          suffixIcon: widget.suffixIcon != null
              ? IconButton(
            icon: Icon(widget.suffixIcon, color: AppColors.kcyancolor),
            onPressed: widget.onSuffixIconTap,
          )
              : null,
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: widget.borderColor, width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: widget.borderColor, width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.red, width: 2),
            borderRadius: BorderRadius.circular(16),
          ),
          errorText: errorText,
          errorMaxLines: 3,
        ),
      ),
    );
  }

  TextAlign _flipTextAlign(TextAlign align) {
    switch (align) {
      case TextAlign.start:
        return TextAlign.end;
      case TextAlign.end:
        return TextAlign.start;
      default:
        return align;
    }
  }
}

