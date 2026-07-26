import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'package:fit_flex_club/src/features/workout_management/domain/entities/exercise_bp_entity.dart';
import 'package:fit_flex_club/src/features/workout_management/presentation/getexercises/getexercises_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart'; // For platform checks

class ExercisePickerBottomSheet extends StatefulWidget {
  final List<ExerciseEntity> exercises;

  const ExercisePickerBottomSheet({required this.exercises, super.key});

  @override
  _ExercisePickerBottomSheetState createState() =>
      _ExercisePickerBottomSheetState();
}

class _ExercisePickerBottomSheetState extends State<ExercisePickerBottomSheet> {
  // String? selectedCategory;
  String? selectedMuscleGroup;

  // Filtered list of exercises based on search and filters
  final ValueNotifier<List<ExerciseEntity>> filteredExercises =
      ValueNotifier([]);
  // {
  //   return widget.exercises.where((exercise) {
  //     final matchesSearch =
  //         exercise.name?.toLowerCase().contains(searchQuery.toLowerCase()) ??
  //             false;
  //     final matchesCategory = selectedCategory.value == null ||
  //         exercise.category == selectedCategory.value;
  //     final matchesMuscleGroup = selectedMuscleGroup == null ||
  //         exercise.muscleGroup == selectedMuscleGroup;

  //     return matchesSearch && matchesCategory && matchesMuscleGroup;
  //   }).toList();
  // }

  // String selectedCategory = 'Sort by';
  // String selectedOption = 'Popularity';
  final ValueNotifier<String?> searchQuery = ValueNotifier(null);
  final ValueNotifier<String?> selectedCategory =
      ValueNotifier(null); // Categories for the left-hand column
  final ValueNotifier<String?> selectedCategoryOption =
      ValueNotifier(null); // Categories for the left-hand column
  final ValueNotifier<String?> selectedMuscleGroupOption =
      ValueNotifier(null); // Categories for the left-hand column

  void filterExercises() {
    filteredExercises.value = widget.exercises.where((exercise) {
      // Handle the search query based on searchQuery.value only.
      if (searchQuery.value == null &&
          selectedCategoryOption.value == null &&
          selectedMuscleGroupOption.value == null) {
        return true;
      } else {
        final searchMatch = searchQuery.value != null
            ? exercise.name
                    ?.toLowerCase()
                    .contains(searchQuery.value!.toLowerCase()) ??
                false
            : true;

        // Handle category match.
        final categoryMatch = (selectedCategoryOption.value == null ||
            exercise.category == selectedCategoryOption.value);

        // Handle muscle group match.
        final muscleGroupMatch = (selectedMuscleGroupOption.value == null ||
            exercise.muscleGroup == selectedMuscleGroupOption.value);

        // Combine all conditions to ensure all filters are applied.
        return searchMatch && categoryMatch && muscleGroupMatch;
      }
    }).toList();
  }

  final List<String> categories = [
    'Category',
    'Muscle Group',
  ];

  @override
  void initState() {
    super.initState();
    searchQuery.addListener(
      () {
        filterExercises();
      },
    );
    selectedCategoryOption.addListener(
      () {
        filterExercises();
      },
    );
    selectedMuscleGroupOption.addListener(
      () {
        filterExercises();
      },
    );
    filteredExercises.value = widget.exercises;
    options[categories[0]] = widget.exercises
        .where((e) => e.category != null)
        .map(
          (e) => e.category,
        )
        .toSet()
        .toList();
    options[categories[1]] =
        widget.exercises.map((e) => e.muscleGroup).toSet().toList();
  }

  // Options for "Sort by" category
  Map<String, List<String?>> options = {};
  // Shows the filter action sheet (platform-specific)
  void _showFilters() {
    if (Platform.isIOS) {
      showCupertinoModalPopup(
          // barrierColor: FitFlexTokens.surface,
          context: context,
          builder: (_) {
            return _buildFilterWidget();
          });
    } else {
      showModalBottomSheet(
        context: context,
        builder: (_) {
          return _buildFilterWidget();
        },
      );
    }
  }

  MediaQuery _buildFilterWidget() {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: SizedBox(
        height: 400,
        child: Container(
          padding: const EdgeInsets.all(10),
          color: FitFlexTokens.surface,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    // Left-hand column (Categories)
                    ValueListenableBuilder(
                      valueListenable: selectedCategory,
                      builder: (context, selectedCategoryValue, _) {
                        return SizedBox(
                          width: 120,
                          height: 300, // Restrict height
                          child: ListView.builder(
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              String currentCategory = categories[index];
                              return GestureDetector(
                                onTap: () =>
                                    selectedCategory.value = currentCategory,
                                child: Container(
                                  color: currentCategory ==
                                          selectedCategoryValue
                                      ? FitFlexTokens.peachTint
                                      : Colors
                                          .transparent, // Highlight selected category
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(
                                    children: [
                                      Text(
                                        currentCategory,
                                        style: TextStyle(
                                          fontSize: 14.0,
                                          fontWeight: currentCategory ==
                                                  selectedCategoryValue
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: currentCategory ==
                                                  selectedCategoryValue
                                              ? FitFlexTokens.peachTextDeep
                                              : FitFlexTokens.inkSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    // Vertical Divider (Ensure it's visible)
                    VerticalDivider(
                      color: FitFlexTokens.shadowColor,
                      thickness: 1, // Set a thickness to ensure visibility
                    ),
                    // Right-hand content (Options for selected category)
                    Expanded(
                      child: SizedBox(
                        height: 300,
                        child: ValueListenableBuilder(
                          valueListenable: selectedCategory,
                          builder: (context, selectedCategoryValue, _) {
                            return Material(
                              color: FitFlexTokens.surface,
                              child: ListView.builder(
                                itemCount:
                                    options[selectedCategoryValue]?.length ?? 0,
                                itemBuilder: (context, index) {
                                  String option =
                                      options[selectedCategoryValue]![index] ??
                                          "";
                                  return ValueListenableBuilder<String?>(
                                    valueListenable:
                                        selectedCategoryValue == categories[0]
                                            ? selectedCategoryOption
                                            : selectedMuscleGroupOption,
                                    builder: (context, selectedOptionValue, _) {
                                      return RadioListTile<String>(
                                        dense: true,
                                        visualDensity: VisualDensity.compact,
                                        value: option,
                                        groupValue: selectedOptionValue,
                                        onChanged: (String? value) {
                                          if (value != null) {
                                            if (selectedCategoryValue ==
                                                categories[0]) {
                                              selectedCategoryOption.value =
                                                  value;
                                            } else {
                                              selectedMuscleGroupOption.value =
                                                  value;
                                            }
                                          }
                                        },
                                        title: Text(option),
                                        activeColor:
                                            FitFlexTokens.peachDeep,
                                      );
                                    },
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Buttons at the bottom for Reset and Apply Filters
              Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Reset Button
                    CupertinoButton(
                      onPressed: () {
                        // Reset the selections to initial values
                        selectedCategory.value =
                            categories[0]; // Reset category
                        selectedCategoryOption.value =
                            null; // Reset selected option
                        selectedMuscleGroupOption.value =
                            null; // Reset selected option
                        Navigator.pop(context); // Close BottomSheet
                      },
                      child: Text("Reset"),
                    ),
                    // Apply Filters Button
                    CupertinoButton.filled(
                      onPressed: () {
                        // Apply the filters
                        Navigator.pop(context); // Close BottomSheet
                      },
                      child: Text("Done"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Material BottomSheet for Android
  Widget _buildMaterialFilterSheet() {
    return Column(
      children: [
        // ListTile(
        //   title: Text('Category'),
        //   trailing: DropdownButton<String>(
        //     value: selectedCategory,
        //     hint: Text('Select'),
        //     onChanged: (value) {
        //       setState(() {
        //         selectedCategory = value;
        //       });
        //       Navigator.pop(context);
        //     },
        //     items:
        //         widget.exercises.map((e) => e.category).toSet().map((category) {
        //       return DropdownMenuItem<String>(
        //         value: category,
        //         child: Text(category ?? 'Unknown'),
        //       );
        //     }).toList(),
        //   ),
        // ),
        // ListTile(
        //   title: Text('Muscle Group'),
        //   trailing: DropdownButton<String>(
        //     value: selectedMuscleGroup,
        //     hint: Text('Select'),
        //     onChanged: (value) {
        //       setState(() {
        //         selectedMuscleGroup = value;
        //       });
        //       Navigator.pop(context);
        //     },
        //     items: widget.exercises
        //         .map((e) => e.muscleGroup)
        //         .toSet()
        //         .map((muscleGroup) {
        //       return DropdownMenuItem<String>(
        //         value: muscleGroup,
        //         child: Text(muscleGroup ?? 'Unknown'),
        //       );
        //     }).toList(),
        //   ),
        // ),
        // TextButton(
        //   onPressed: () {
        //     setState(() {
        //       selectedCategory = null;
        //       selectedMuscleGroup = null;
        //     });
        //     Navigator.pop(context);
        //   },
        //   child: Text('Clear Filters', style: TextStyle(color: Colors.red)),
        // ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: FitFlexTokens.surface,
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(FitFlexTokens.radiusXl)),
      ),
      child: Column(
        children: [
          const SizedBox(height: FitFlexTokens.space12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: FitFlexTokens.cardBorder,
                borderRadius: BorderRadius.circular(FitFlexTokens.radiusPill),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Select exercise', style: FitFlexTokens.title),
            ),
          ),
          // Search Field with Filter Icon
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Expanded(child: _buildSearchField()),
                const SizedBox(width: FitFlexTokens.space8),
                _buildFilterButton(),
              ],
            ),
          ),
          // Exercise List
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: filteredExercises,
              builder: (context, exercises, _) {
                if (exercises.isEmpty) {
                  return const Center(
                    child: Text('No exercises found',
                        style: FitFlexTokens.caption),
                  );
                }
                return ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: exercises.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: FitFlexTokens.space8),
                  itemBuilder: (context, index) =>
                      _buildExerciseItem(exercises[index], index),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
          borderSide: BorderSide(color: c, width: w),
        );
    return TextField(
      style: FitFlexTokens.body,
      cursorColor: FitFlexTokens.peachDeep,
      onChanged: (value) {
        searchQuery.value = value;
        filterExercises();
      },
      decoration: InputDecoration(
        hintText: 'Search exercises',
        hintStyle: FitFlexTokens.body.copyWith(color: FitFlexTokens.inkSoft),
        prefixIcon: const Icon(Icons.search_rounded,
            color: FitFlexTokens.inkSoft, size: 20),
        filled: true,
        fillColor: FitFlexTokens.card,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: border(FitFlexTokens.cardBorder, 1),
        enabledBorder: border(FitFlexTokens.cardBorder, 1),
        focusedBorder: border(FitFlexTokens.peachDeep, 1.5),
      ),
    );
  }

  Widget _buildFilterButton() {
    return GestureDetector(
      onTap: _showFilters,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: FitFlexTokens.peachTint,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
          border: Border.all(color: FitFlexTokens.peachTintBorder),
        ),
        child: const Icon(Icons.tune_rounded,
            color: FitFlexTokens.peachTextDeep, size: 20),
      ),
    );
  }

  Widget _buildExerciseItem(ExerciseEntity exercise, int index) {
    return GestureDetector(
      onTap: () => Navigator.pop(context, exercise),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: FitFlexTokens.card,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
          border: Border.all(color: FitFlexTokens.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: FitFlexTokens.iconTile,
              height: FitFlexTokens.iconTile,
              decoration: BoxDecoration(
                color: FitFlexTokens.peachTint,
                borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.fitness_center_rounded,
                  color: FitFlexTokens.peachDeep, size: 22),
            ),
            const SizedBox(width: FitFlexTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name ?? '',
                    style: FitFlexTokens.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if ((exercise.muscleGroup ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(exercise.muscleGroup ?? '',
                        style: FitFlexTokens.caption),
                  ],
                ],
              ),
            ),
            if (exercise.category != null) ...[
              const SizedBox(width: FitFlexTokens.space8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: FitFlexTokens.coralTint,
                  borderRadius: BorderRadius.circular(FitFlexTokens.radiusPill),
                ),
                child: Text(
                  exercise.category ?? '',
                  style: const TextStyle(
                    color: FitFlexTokens.coralTextDeep,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FitFlexClubSelectExercisePage extends StatefulWidget {
  static const route = "/fit-flex-club-select-exercise";
  const FitFlexClubSelectExercisePage({
    super.key,
  });

  @override
  State<FitFlexClubSelectExercisePage> createState() =>
      _FitFlexClubSelectExercisePageState();
}

class _FitFlexClubSelectExercisePageState
    extends State<FitFlexClubSelectExercisePage> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<GetexercisesCubit, GetexercisesState>(
        builder: (context, state) {
          // if (state is SubjectFailed) {
          //   return ErrorOutput(message: state.message);
          // }
          if (state is GetExercisesComplete) {
            return CupertinoScrollbar(
              child: ExercisePickerBottomSheet(
                exercises: state.exercises,
              ),
            );
          }
          return SizedBox();
        },
      ),
    );
  }
}
