import 'dart:io';
import 'dart:ui';
import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

class PlatformDialog {
  // --- Shared branded chrome for the Material dialogs -----------------------

  static ShapeBorder get _dialogShape =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(24));

  /// Filled peach button — the primary/confirm action.
  static Widget _primaryAction({
    required String text,
    required VoidCallback onPressed,
  }) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: FitFlexTokens.peach,
        foregroundColor: FitFlexTokens.ink,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: Text(text),
    );
  }

  /// Quiet text button — cancel / dismiss. [destructive] tints it red.
  static Widget _secondaryAction({
    required String text,
    required VoidCallback onPressed,
    bool destructive = false,
  }) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor:
            destructive ? FitFlexTokens.red : FitFlexTokens.inkSoft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      child: Text(text),
    );
  }
  // Basic Alert Dialog
  static Future<void> showAlertDialog({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) async {
    if (Platform.isIOS) {
      return showCupertinoDialog(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) {
          return CupertinoAlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              if (cancelText != null)
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    onCancel?.call();
                  },
                  child: Text(cancelText),
                ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onConfirm?.call();
                },
                child: Text(confirmText ?? 'OK'),
              ),
            ],
          );
        },
      );
    }

    return showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: FitFlexTokens.card,
          surfaceTintColor: Colors.transparent,
          shape: _dialogShape,
          titleTextStyle: FitFlexTokens.title,
          contentTextStyle:
              FitFlexTokens.body.copyWith(color: FitFlexTokens.inkSoft),
          title: Text(title),
          content: Text(message),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          actions: [
            if (cancelText != null)
              _secondaryAction(
                text: cancelText,
                destructive: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onCancel?.call();
                },
              ),
            _primaryAction(
              text: confirmText ?? 'OK',
              onPressed: () {
                Navigator.of(context).pop();
                onConfirm?.call();
              },
            ),
          ],
        );
      },
    );
  }

  // Custom Content Dialog
  static Future<dynamic> showCustomDialog({
    required BuildContext context,
    required String title,
    required Widget content,
    bool? onlyUseContent,
    List<Widget>? actions,
    bool barrierDismissible = true,
  }) async {
    if (Platform.isIOS) {
      return showGeneralDialog(
        context: context,
        barrierDismissible: barrierDismissible,
        // showGeneralDialog asserts a non-null barrierLabel whenever
        // barrierDismissible is true; without it every iOS showCustomDialog call
        // throws and no dialog appears.
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        pageBuilder: (BuildContext context, __, _) {
          if (onlyUseContent ?? false) {
            return Padding(
              padding: const EdgeInsets.only(
                bottom: 200,
                top: 200,
                left: 20,
                right: 20,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: CupertinoPageScaffold(
                  backgroundColor: const Color.fromARGB(0, 0, 0, 0),
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: Stack(
                      children: [
                        BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                          child: Container(
                            color: Colors.white, // Semi-transparent background
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: content,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          } else {
            return CupertinoAlertDialog(
              title: Text(title),
              content: content,
              actions: actions ??
                  [
                    CupertinoDialogAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('OK'),
                    ),
                  ],
            );
          }
        },
      );
    }

    return showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: FitFlexTokens.card,
          surfaceTintColor: Colors.transparent,
          shape: _dialogShape,
          titleTextStyle: FitFlexTokens.title,
          contentTextStyle: FitFlexTokens.body,
          title: Text(title),
          content: content,
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          actions: actions ??
              [
                _primaryAction(
                  text: 'OK',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
        );
      },
    );
  }

  // Loading Dialog
  static Future<void> showLoadingDialog({
    required BuildContext context,
    String? message,
  }) async {
    if (Platform.isIOS) {
      return showCupertinoDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return CupertinoAlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CupertinoActivityIndicator(),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(message),
                  ),
              ],
            ),
          );
        },
      );
    }

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: FitFlexTokens.card,
          surfaceTintColor: Colors.transparent,
          shape: _dialogShape,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                color: FitFlexTokens.peachDeep,
                strokeWidth: 3,
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: FitFlexTokens.body
                        .copyWith(color: FitFlexTokens.inkSoft),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Bottom Sheet Dialog
  static Future<T?> showBottomSheetDialog<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    List<Widget>? actions,
  }) async {
    if (Platform.isIOS) {
      return showCupertinoModalPopup<T>(
        context: context,
        builder: (BuildContext context) {
          return CupertinoActionSheet(
            title: Text(title),
            message: content,
            actions: actions,
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      builder: (BuildContext context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: content,
            ),
            if (actions != null) ...actions,
            SafeArea(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
          ],
        );
      },
    );
  }

  // Action Sheet Dialog
  static Future<T?> showActionSheet<T>({
    required BuildContext context,
    required String title,
    required List<SheetAction> actions,
  }) async {
    if (Platform.isIOS) {
      return showCupertinoModalPopup<T>(
        context: context,
        builder: (BuildContext context) {
          return CupertinoActionSheet(
            title: Text(title),
            actions: actions.map((action) {
              return CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.of(context).pop(action.value);
                  action.onPressed?.call();
                },
                isDestructiveAction: action.isDestructive,
                child: Text(action.title),
              );
            }).toList(),
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          );
        },
      );
    }

    return showDialog<T>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: actions.map((action) {
                return ListTile(
                  title: Text(
                    action.title,
                    style: TextStyle(
                      color: action.isDestructive ? Colors.red : null,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).pop(action.value);
                    action.onPressed?.call();
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  // Date Picker Dialog
  static Future<DateTime?> showDatePickerDialog({
    required BuildContext context,
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    if (Platform.isIOS) {
      DateTime? selectedDate = initialDate;
      await showCupertinoModalPopup(
        context: context,
        builder: (BuildContext context) {
          return Container(
            height: 216,
            padding: const EdgeInsets.only(top: 6.0),
            margin: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            color: CupertinoColors.systemBackground.resolveFrom(context),
            child: SafeArea(
              top: false,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: initialDate,
                minimumDate: firstDate,
                maximumDate: lastDate,
                onDateTimeChanged: (DateTime newDate) {
                  selectedDate = newDate;
                },
              ),
            ),
          );
        },
      );
      return selectedDate;
    }

    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }
}

// Helper class for action sheet items
class SheetAction<T> {
  final String title;
  final T? value;
  final VoidCallback? onPressed;
  final bool isDestructive;

  SheetAction({
    required this.title,
    this.value,
    this.onPressed,
    this.isDestructive = false,
  });
}
