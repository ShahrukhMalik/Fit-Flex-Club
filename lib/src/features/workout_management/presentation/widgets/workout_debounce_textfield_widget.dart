import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DebouncedTextField extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onChanged;
  final List<TextInputFormatter>? inputFormatters;
  const DebouncedTextField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.inputFormatters,
  });

  @override
  _DebouncedTextFieldState createState() => _DebouncedTextFieldState();
}

class _DebouncedTextFieldState extends State<DebouncedTextField> {
  Timer? _debounce;

  // Duration for debounce
  final Duration _debounceDuration = Duration(milliseconds: 500);

  void _onTextChanged(String value) {
    // Cancel the existing debounce timer
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
    }

    // Create a new debounce timer
    _debounce = Timer(_debounceDuration, () {
      // Trigger the callback after the debounce duration
      widget.onChanged(value);
    });
  }

  @override
  void dispose() {
    // Dispose the timer to prevent memory leaks
    _debounce?.cancel();
    super.dispose();
  }

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(FitFlexTokens.radiusSm),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: TextField(
        controller: widget.controller,
        onChanged: _onTextChanged,
        textAlign: TextAlign.center,
        inputFormatters: widget.inputFormatters,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        cursorColor: FitFlexTokens.peachDeep,
        style: FitFlexTokens.bodyStrong,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: FitFlexTokens.canvas,
          hintText: '–',
          hintStyle: FitFlexTokens.body.copyWith(color: FitFlexTokens.inkSoft),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          border: _border(FitFlexTokens.cardBorder, 1),
          enabledBorder: _border(FitFlexTokens.cardBorder, 1),
          focusedBorder: _border(FitFlexTokens.peachDeep, 1.5),
        ),
      ),
    );
  }
}