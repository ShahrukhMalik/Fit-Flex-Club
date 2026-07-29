import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class MaterialWorkoutBottomSheet extends StatelessWidget {
  final TextEditingController controller;

  const MaterialWorkoutBottomSheet({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "New Workout Program",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Enter the name of the workout program in the field below:",
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: "Workout Program Name",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Reject empty or whitespace-only names, and persist the
                // trimmed value so a name is never just spaces.
                final trimmed = controller.text.trim();
                if (trimmed.isEmpty) {
                  Fluttertoast.showToast(
                      msg: 'Please enter a workout program name.');
                  return;
                }
                controller.text = trimmed;
                Navigator.of(context).pop();
              },
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }
}
