import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:flutter/material.dart';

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
  State<PlatformSpecificDropdown> createState() =>
      _PlatformSpecificDropdownState();
}

class _PlatformSpecificDropdownState extends State<PlatformSpecificDropdown> {
  late Map<String, String> selectedValue;

  @override
  void initState() {
    super.initState();
    selectedValue = widget.initialValue;
  }

  @override
  void didUpdateWidget(covariant PlatformSpecificDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (selectedValue['id'] != widget.initialValue['id'] ||
        selectedValue['name'] != widget.initialValue['name']) {
      selectedValue = widget.initialValue;
    }
  }

  void _showIosPicker(BuildContext context) {
    // A focused text field leaves the keyboard visible when the picker is
    // opened. Besides obscuring options, that can cause the tap to be handled
    // by the still-focused field instead of the sheet on some iOS versions.
    FocusManager.instance.primaryFocus?.unfocus();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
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
                    });
                    widget.onChanged(option);
                    Navigator.of(sheetContext).pop();
                  },
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
  }
}
