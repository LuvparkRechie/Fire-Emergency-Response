import 'package:flutter/material.dart';

import '../app_theme/app_colors.dart';

class CustomTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final bool showBorder;
  final Color? backgroundColor;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final bool autofocus;
  final bool readOnly;
  final int? maxLength;
  final int? maxLines;
  final int? minLines;
  final bool enabled;
  final String? errorText;
  final String? helperText;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final double borderRadius;
  final Color? focusedBorderColor;
  final Color? enabledBorderColor;
  final Color? errorBorderColor;
  final bool showCounter;
  final bool showErrorBorder;
  final bool showRequiredIndicator;
  final TextStyle? hintStyle;
  final TextStyle? textStyle;
  final TextStyle? labelStyle;
  final TextStyle? errorStyle;
  final TextStyle? helperStyle;
  final Widget? prefixWidget;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;
  final TextCapitalization textCapitalization;
  final bool expands;
  final bool enableInteractiveSelection;
  final bool autocorrect;
  final SmartDashesType? smartDashesType;
  final SmartQuotesType? smartQuotesType;
  final bool enableSuggestions;
  final Iterable<String>? autofillHints;
  final TextAlign textAlign;
  final TextAlignVertical? textAlignVertical;
  final StrutStyle? strutStyle;
  final String? obscuringCharacter;
  final Brightness? keyboardAppearance;
  final bool isDense;
  final EdgeInsets? prefixIconPadding;
  final EdgeInsets? suffixIconPadding;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.showBorder = true,
    this.backgroundColor,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.autofocus = false,
    this.readOnly = false,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.enabled = true,
    this.errorText,
    this.helperText,
    this.focusNode,
    this.onTap,
    this.contentPadding,
    this.borderRadius = 12.0,
    this.focusedBorderColor,
    this.enabledBorderColor,
    this.errorBorderColor,
    this.showCounter = false,
    this.showErrorBorder = true,
    this.showRequiredIndicator = false,
    this.hintStyle,
    this.textStyle,
    this.labelStyle,
    this.errorStyle,
    this.helperStyle,
    this.prefixWidget,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
    this.textCapitalization = TextCapitalization.none,
    this.expands = false,
    this.enableInteractiveSelection = true,
    this.autocorrect = true,
    this.smartDashesType,
    this.smartQuotesType,
    this.enableSuggestions = true,
    this.autofillHints,
    this.textAlign = TextAlign.start,
    this.textAlignVertical,
    this.strutStyle,
    this.obscuringCharacter = '•',
    this.keyboardAppearance,
    this.isDense = false,
    this.prefixIconPadding,
    this.suffixIconPadding,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late FocusNode _focusNode;
  bool _hasFocus = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChange);
    if (widget.validator != null) {
      widget.controller.addListener(_validate);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    if (widget.validator != null) {
      widget.controller.removeListener(_validate);
    }
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  void _validate() {
    if (widget.validator != null) {
      final error = widget.validator!(widget.controller.text);
      if (mounted) {
        setState(() {
          _hasError = error != null;
        });
      }
    }
  }

  Color _getBorderColor() {
    if (_hasError && widget.showErrorBorder) {
      return widget.errorBorderColor ?? AppColors.error;
    }
    if (_hasFocus) {
      return widget.focusedBorderColor ?? AppColors.primaryRed;
    }
    return widget.enabledBorderColor ?? AppColors.borderColor;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasLabel = widget.labelText != null;
    final hasError = _hasError || widget.errorText != null;
    final currentErrorText =
        widget.errorText ??
        (hasError && widget.validator != null
            ? widget.validator!(widget.controller.text)
            : null);
    final hasHelper = widget.helperText != null;
    final showCounter = widget.showCounter && widget.maxLength != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Label with optional required indicator
        if (hasLabel)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Text(
                  widget.labelText!,
                  style:
                      widget.labelStyle ??
                      TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (widget.showRequiredIndicator)
                  Padding(
                    padding: const EdgeInsets.only(left: 2.0),
                    child: Text(
                      '*',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

        // Text field container
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: widget.showBorder
                ? Border.all(
                    color: _getBorderColor(),
                    width: hasError ? 1.5 : 1.0,
                  )
                : null,
            color: widget.enabled
                ? (widget.backgroundColor ?? AppColors.pureWhite)
                : AppColors.disabledBackground,
            boxShadow: _hasFocus
                ? [
                    BoxShadow(
                      color: (widget.focusedBorderColor ?? AppColors.primaryRed)
                          .withOpacity(0.15),
                      blurRadius: 12,
                      spreadRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focusNode,
            obscureText: widget.obscureText,
            obscuringCharacter: widget.obscuringCharacter!,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            style:
                widget.textStyle ??
                TextStyle(
                  color: widget.enabled
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: widget.maxLines == 1 ? null : 1.2,
                ),
            textAlign: widget.textAlign,
            textAlignVertical: widget.textAlignVertical,
            strutStyle: widget.strutStyle,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            maxLength: widget.maxLength,
            expands: widget.expands,
            readOnly: widget.readOnly,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            autocorrect: widget.autocorrect,
            enableSuggestions: widget.enableSuggestions,
            enableInteractiveSelection: widget.enableInteractiveSelection,
            smartDashesType: widget.smartDashesType,
            smartQuotesType: widget.smartQuotesType,
            onChanged: (value) {
              widget.onChanged?.call(value);
              if (widget.validator != null) {
                _validate();
              }
            },
            onSubmitted: widget.onSubmitted,
            onTap: widget.onTap,
            autofillHints: widget.autofillHints,
            keyboardAppearance: widget.keyboardAppearance,
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle:
                  widget.hintStyle ??
                  TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
              prefixIcon: widget.prefixWidget != null
                  ? Padding(
                      padding:
                          widget.prefixIconPadding ??
                          const EdgeInsets.only(left: 16, right: 12),
                      child: widget.prefixWidget,
                    )
                  : (widget.prefixIcon != null
                        ? Padding(
                            padding:
                                widget.prefixIconPadding ??
                                const EdgeInsets.only(left: 16, right: 12),
                            child: Icon(
                              widget.prefixIcon,
                              color: hasError
                                  ? AppColors.error
                                  : (widget.enabled
                                        ? (_hasFocus
                                              ? AppColors.primaryRed
                                              : AppColors.textSecondary)
                                        : AppColors.textTertiary),
                              size: 22,
                            ),
                          )
                        : null),
              prefixIconConstraints:
                  widget.prefixIconConstraints ??
                  const BoxConstraints(minWidth: 24, minHeight: 24),
              suffixIcon: widget.suffixIcon != null
                  ? Padding(
                      padding:
                          widget.suffixIconPadding ??
                          const EdgeInsets.only(left: 12, right: 16),
                      child: widget.suffixIcon,
                    )
                  : null,
              suffixIconConstraints:
                  widget.suffixIconConstraints ??
                  const BoxConstraints(minWidth: 24, minHeight: 24),
              border: InputBorder.none,
              contentPadding:
                  widget.contentPadding ??
                  EdgeInsets.symmetric(
                    horizontal:
                        widget.prefixIcon != null || widget.prefixWidget != null
                        ? 4
                        : 20,
                    vertical: widget.maxLines == 1
                        ? 18
                        : widget.isDense
                        ? 12
                        : 16,
                  ),
              filled: true,
              fillColor: Colors.transparent,
              isDense: widget.isDense,
              counterText: showCounter ? null : '',
              errorStyle: const TextStyle(height: 0, fontSize: 0),
              errorBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              enabledBorder: InputBorder.none,
            ),
            cursorColor: AppColors.primaryRed,
            cursorWidth: 2.0,
            cursorRadius: const Radius.circular(2.0),
          ),
        ),

        // Helper text, error text, and counter
        if (hasError || hasHelper || showCounter)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Error/Helper text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (currentErrorText != null)
                        Text(
                          currentErrorText,
                          style:
                              widget.errorStyle ??
                              TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      if (widget.helperText != null && !hasError)
                        Text(
                          widget.helperText!,
                          style:
                              widget.helperStyle ??
                              TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                        ),
                    ],
                  ),
                ),

                // Character counter
                if (showCounter && widget.maxLength != null)
                  Text(
                    '${widget.controller.text.length}/${widget.maxLength}',
                    style: TextStyle(
                      color: widget.controller.text.length > widget.maxLength!
                          ? AppColors.error
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
