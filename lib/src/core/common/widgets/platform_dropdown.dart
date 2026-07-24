import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'dart:io';
import 'dart:ui';
import 'package:fit_flex_club/src/core/common/widgets/frosted_dropdown.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PlatformSpecificDropdown extends StatefulWidget {
  final List<Map<String, String>> options;
  final Map<String, String> initialValue;
  final ValueChanged<Map<String, String>> onChanged;
  final ValueChanged<String> onTap;
  final String pickerTitle;
  final Color borderColor;
  final Color downArrowColor;
  final Color selectedOptionColor;

  /// Optional icon shown before the selected label in the trigger pill.
  final IconData? leadingIcon;

  /// Message shown in the picker sheet when [options] is empty. Defaults to a
  /// generic "No `pickerTitle` available yet." — pass a contextual one (e.g.
  /// explaining why the list is empty) where it helps.
  final String? emptyMessage;

  const PlatformSpecificDropdown({
    super.key,
    required this.options,
    required this.initialValue,
    required this.onChanged,
    required this.onTap,
    required this.pickerTitle,
    required this.borderColor,
    required this.downArrowColor,
    required this.selectedOptionColor,
    this.leadingIcon,
    this.emptyMessage,
  });

  @override
  _PlatformSpecificDropdownState createState() =>
      _PlatformSpecificDropdownState();
}

class _PlatformSpecificDropdownState extends State<PlatformSpecificDropdown> {
  late Map<String, String> selectedValue;

  @override
  void initState() {
    super.initState();
    selectedValue = widget.initialValue;
  }

  void _showIosPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: FitFlexTokens.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Grab handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: FitFlexTokens.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Select ${widget.pickerTitle.toLowerCase()}",
                    style: const TextStyle(
                      color: FitFlexTokens.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (widget.options.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Text(
                    widget.emptyMessage ??
                        "No ${widget.pickerTitle.toLowerCase()} available yet.",
                    style: const TextStyle(
                      color: FitFlexTokens.inkSoft,
                      fontSize: 14,
                    ),
                  ),
                ),
              ...widget.options.map((option) {
                final isSelected = option == selectedValue;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      selectedValue = option;
                      widget.onChanged(option);
                    });
                    context.pop();
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? FitFlexTokens.peachTint
                          : FitFlexTokens.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? FitFlexTokens.peachTintBorder
                            : FitFlexTokens.cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            option.values.first,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: FitFlexTokens.ink,
                            ),
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: FitFlexTokens.peachDeep,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (true) {
      // iOS Dropdown
      return GestureDetector(
        onTap: () => _showIosPicker(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: FitFlexTokens.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FitFlexTokens.cardBorder, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.leadingIcon != null) ...[
                Icon(
                  widget.leadingIcon,
                  size: 17,
                  color: FitFlexTokens.peachTextDeep,
                ),
                const SizedBox(width: 7),
              ],
              Text(
                selectedValue.values.first,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: FitFlexTokens.ink,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: FitFlexTokens.inkSoft,
              ),
            ],
          ),
        ),
      );
    } else {
      // Android Dropdown
      return FrostedDropdown(
        options: widget.options,
        selectedValue: selectedValue,
        onChanged: (value) {
          setState(() {
            selectedValue = value;
            widget.onChanged(selectedValue);
          });
        },
        selectedOptionColor: widget.selectedOptionColor,
      );
      // return BackdropFilter(
      //   filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      //   child: Container(
      //     margin: EdgeInsets.all(12),
      //     decoration: BoxDecoration(
      //       color: Colors.white.withOpacity(0.1), // Semi-transparent
      //       borderRadius: BorderRadius.circular(20),
      //       border: Border.all(
      //         color: Colors.white.withOpacity(0.2),
      //       ),
      //     ),
      //     child: DropdownButtonHideUnderline(
      //       child: DropdownButton<Map<String, String>>(
      //         style: TextStyle(color: widget.selectedOptionColor),
      //         isDense: true,
      //         iconEnabledColor: widget.selectedOptionColor,
      //         value: selectedValue,
      //         items: widget.options
      //             .map(
      //               (option) => DropdownMenuItem(
      //                 value: option,
      //                 child: Text(
      //                   option.values.first,
      //                   style: TextStyle(
      //                     fontSize: 16,
      //                     color: FitFlexTokens.peachDeep,
      //                   ),
      //                 ),
      //               ),
      //             )
      //             .toList(),
      //         onChanged: (value) {
      //           setState(() {
      //             selectedValue = value!;
      //             widget.onChanged(selectedValue);
      //           });
      //         },
      //       ),
      //     ),
      //   ),
      // );
    }
  }
}
