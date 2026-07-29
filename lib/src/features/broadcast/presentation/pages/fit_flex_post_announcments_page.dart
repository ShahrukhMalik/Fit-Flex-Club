import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'dart:io';

import 'package:fit_flex_club/src/core/common/widgets/fit_flex_header.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/announcement_entity.dart';

import 'package:fit_flex_club/src/features/broadcast/presentation/cubit/postannouncement/postannouncement_cubit.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/widgets/video_preview_widget.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// ignore: constant_identifier_names
enum PostedFor { Gym, Trainer }

class FitFlexPostAnnouncmentsPage extends StatefulWidget {
  static const route = 'post_announcement';
  const FitFlexPostAnnouncmentsPage({super.key});

  @override
  State<FitFlexPostAnnouncmentsPage> createState() =>
      _FitFlexPostAnnouncmentsPageState();
}

class _FitFlexPostAnnouncmentsPageState
    extends State<FitFlexPostAnnouncmentsPage> {
  final TextEditingController controller = TextEditingController();
  final ValueNotifier<PostedFor?> postByNotifier = ValueNotifier(
    null,
  );
  final ValueNotifier<Announcement?> announcementNotifier = ValueNotifier(null);

  @override
  void dispose() {
    controller.dispose();
    postByNotifier.dispose();
    announcementNotifier.dispose();
    super.dispose();
  }

  void _clearMedia() {
    final announcement = announcementNotifier.value;
    if (announcement != null) {
      // Entity.copyWith intentionally treats null as "keep the old value".
      // Build a clean draft here so removing an attachment cannot accidentally
      // publish the previously picked image or video.
      announcementNotifier.value = Announcement(
        id: announcement.id,
        trainerId: announcement.trainerId,
        gymId: announcement.gymId,
        gymName: announcement.gymName,
        trainerName: announcement.trainerName,
        postedFor: announcement.postedFor,
        content: announcement.content,
        postType: PostType.text,
        createdAt: announcement.createdAt,
      );
    }
    context.read<PostAnnouncementCubit>().removeMedia();
  }

  void _selectPostedFor(PostedFor value) {
    postByNotifier.value = value;
    final announcement = announcementNotifier.value ??
        Announcement(
          id: '',
          postType: PostType.text,
          postedFor: value,
          createdAt: DateTime.now(),
        );
    announcementNotifier.value = announcement.copyWith(postedFor: value);
  }

  void _onPost() {
    final postBy = postByNotifier.value;
    if (postBy == null) {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Announcement",
        message: "Choose whether you are posting for the Gym or as a Trainer.",
      );
      return;
    }

    final announcement = announcementNotifier.value;

    if (announcement == null) {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Announcement",
        message: "Add text or at least one media image or video to proceed.",
      );
      return;
    }

    final hasText = controller.text.trim().isNotEmpty;
    final hasMedia =
        announcement.mediaBytes != null || announcement.mediaPath != null;

    if (!hasText && !hasMedia) {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Announcement",
        message: "Add text or at least one media image or video to proceed.",
      );
      return;
    }

    if (!hasText && hasMedia) {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Announcement",
        message: "Continue without message, only with image or video?",
        cancelText: 'Cancel',
        confirmText: 'Confirm',
        onCancel: () => context.pop(),
        onConfirm: () =>
            context.read<PostAnnouncementCubit>().postAnnouncement(announcement),
      );
      return;
    }

    if (hasText && !hasMedia) {
      context.read<PostAnnouncementCubit>().postAnnouncement(
            announcement.copyWith(postType: PostType.text),
          );
      return;
    }

    // If both text and media are present
    context.read<PostAnnouncementCubit>().postAnnouncement(announcement);
  }

  void _showMediaPickerSheet(BuildContext context) {
    if (Platform.isIOS) {
      showCupertinoModalPopup(
        context: context,
        builder: (_) => CupertinoActionSheet(
          title: const Text('Choose Media'),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                context.pop();
                context.read<PostAnnouncementCubit>().pickImage();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(CupertinoIcons.photo, size: 20),
                  SizedBox(width: 8),
                  Text('Pick Photo'),
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                context.pop();
                context.read<PostAnnouncementCubit>().pickVideo();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(
                    CupertinoIcons.video_camera,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text('Pick Video'),
                ],
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => context.pop(),
            isDefaultAction: true,
            child: const Text('Cancel'),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: FitFlexTokens.card,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(FitFlexTokens.radiusXl)),
        ),
        builder: (_) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: FitFlexTokens.space8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: FitFlexTokens.cardBorder,
                    borderRadius: BorderRadius.circular(FitFlexTokens.radiusPill),
                  ),
                ),
                const SizedBox(height: FitFlexTokens.space8),
                ListTile(
                  leading: const Icon(Icons.photo_rounded,
                      color: FitFlexTokens.peachTextDeep),
                  title: const Text('Pick Photo', style: FitFlexTokens.body),
                  onTap: () {
                    Navigator.pop(context);
                    context.read<PostAnnouncementCubit>().pickImage();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.videocam_rounded,
                      color: FitFlexTokens.peachTextDeep),
                  title: const Text('Pick Video', style: FitFlexTokens.body),
                  onTap: () {
                    Navigator.pop(context);
                    context.read<PostAnnouncementCubit>().pickVideo();
                  },
                ),
                const SizedBox(height: FitFlexTokens.space8),
              ],
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PostAnnouncementCubit, PostAnnouncementState>(
      listener: (context, state) {
        if (state is PostAnnouncementLoading) {
          PlatformDialog.showLoadingDialog(
            context: context,
          );
        }

        if (state is PostAnnouncementError) {
          context.pop();
          PlatformDialog.showAlertDialog(
            context: context,
            title: "Announcement",
            message: state.failure.message ?? "Something went wrong",
          );
        }

        if (state is MediaPickerError) {
          // Media selection failed (e.g. permission denied). Surface a
          // recoverable message; no draft is posted.
          PlatformDialog.showAlertDialog(
            context: context,
            title: "Add media",
            message: state.message,
          );
        }

        if (state is PostAnnouncementComplete) {
          context.pop();
          context.pop();
        }
      },
      child: Scaffold(
        backgroundColor: FitFlexTokens.surface,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showMediaPickerSheet(context),
          backgroundColor: FitFlexTokens.peach,
          foregroundColor: FitFlexTokens.ink,
          elevation: 2,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg)),
          icon: const Icon(Icons.add_photo_alternate_rounded),
          label: const Text('Add media', style: FitFlexTokens.bodyStrong),
        ),
        body: Column(
          children: [
            FitFlexHeader(
              title: 'New Announcement',
              showBack: true,
              onBack: () => context.pop(),
              actions: [
                ValueListenableBuilder(
                  valueListenable: postByNotifier,
                  builder: (context, postBy, _) {
                    return GestureDetector(
                      onTap: _onPost,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: FitFlexTokens.space16, vertical: 9),
                        decoration: BoxDecoration(
                          color: FitFlexTokens.peach,
                          borderRadius:
                              BorderRadius.circular(FitFlexTokens.radiusPill),
                        ),
                        child: const Text(
                          'Post',
                          style: TextStyle(
                            color: FitFlexTokens.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  FitFlexTokens.space16,
                  FitFlexTokens.space16,
                  FitFlexTokens.space16,
                  100,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('POST AS', style: FitFlexTokens.overline),
                    const SizedBox(height: FitFlexTokens.space8),
                    ValueListenableBuilder(
                      valueListenable: postByNotifier,
                      builder: (context, postBy, _) {
                        return Row(
                          children: [
                            Expanded(
                              child: _SegmentPill(
                                label: 'Gym',
                                icon: Icons.storefront_rounded,
                                selected: postBy == PostedFor.Gym,
                                onTap: () => _selectPostedFor(PostedFor.Gym),
                              ),
                            ),
                            const SizedBox(width: FitFlexTokens.space8),
                            Expanded(
                              child: _SegmentPill(
                                label: 'Trainer',
                                icon: Icons.person_rounded,
                                selected: postBy == PostedFor.Trainer,
                                onTap: () =>
                                    _selectPostedFor(PostedFor.Trainer),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: FitFlexTokens.space20),
                    Text('MESSAGE', style: FitFlexTokens.overline),
                    const SizedBox(height: FitFlexTokens.space8),
                    Container(
                      decoration: BoxDecoration(
                        color: FitFlexTokens.card,
                        borderRadius:
                            BorderRadius.circular(FitFlexTokens.radiusLg),
                        border: Border.all(
                          color: FitFlexTokens.cardBorder,
                          width: 1,
                        ),
                      ),
                      child: TextFormField(
                        controller: controller,
                        minLines: 7,
                        maxLines: 12,
                        style: FitFlexTokens.body,
                        cursorColor: FitFlexTokens.peachDeep,
                        onChanged: (value) {
                          final announcement = announcementNotifier.value ??
                              Announcement(
                                id: '',
                                postType: PostType.text,
                                postedFor:
                                    postByNotifier.value ?? PostedFor.Gym,
                                createdAt: DateTime.now(),
                              );
                          announcementNotifier.value =
                              announcement.copyWith(content: value);
                        },
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Share an update with your members…',
                          hintStyle:
                              TextStyle(color: FitFlexTokens.inkSoft),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(FitFlexTokens.space20),
                        ),
                      ),
                    ),

                    // Media Preview from Cubit
                    BlocConsumer<PostAnnouncementCubit, PostAnnouncementState>(
                      listener: (context, state) {
                        if (state is MediaPicked) {
                          final announcement = announcementNotifier.value ??
                              Announcement(
                                id: '',
                                postType: PostType.text,
                                postedFor:
                                    postByNotifier.value ?? PostedFor.Gym,
                                createdAt: DateTime.now(),
                              );
                          if (state.type == MediaType.image) {
                            announcementNotifier.value = announcement.copyWith(
                              postType: PostType.image,
                              mediaBytes: state.bytes,
                            );
                          } else {
                            announcementNotifier.value = announcement.copyWith(
                              postType: PostType.video,
                              mediaPath: state.path,
                            );
                          }
                        }

                        if (state is PostAnnouncementInitial) {
                          announcementNotifier.value =
                              announcementNotifier.value?.copyWith(
                            postType: null,
                            mediaBytes: null,
                          );
                        }
                      },
                      builder: (context, state) {
                        if (state is MediaPicked) {
                          if (state.type == MediaType.image) {
                            return _MediaPreview(
                              onClear: _clearMedia,
                              child: state.path != null
                                  ? Image.file(
                                      File(state.path!),
                                      width: double.infinity,
                                      height: 240,
                                      fit: BoxFit.cover,
                                      filterQuality: FilterQuality.high,
                                    )
                                  : Image.memory(
                                      state.bytes!,
                                      width: double.infinity,
                                      height: 240,
                                      fit: BoxFit.cover,
                                      filterQuality: FilterQuality.high,
                                    ),
                            );
                          } else if (state.type == MediaType.video) {
                            return _MediaPreview(
                              onClear: _clearMedia,
                              child: SizedBox(
                                height: 240,
                                width: double.infinity,
                                child: VideoPreview(filePath: state.path),
                              ),
                            );
                          }
                        }
                        return const SizedBox.shrink(); // No media
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: FitFlexTokens.space12),
        decoration: BoxDecoration(
          color: selected ? FitFlexTokens.peachTint : FitFlexTokens.card,
          borderRadius: BorderRadius.circular(FitFlexTokens.radiusMd),
          border: Border.all(
            color: selected
                ? FitFlexTokens.peachDeep
                : FitFlexTokens.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color:
                  selected ? FitFlexTokens.peachTextDeep : FitFlexTokens.inkSoft,
            ),
            const SizedBox(width: FitFlexTokens.space8),
            Text(
              label,
              style: FitFlexTokens.bodyStrong.copyWith(
                color: selected
                    ? FitFlexTokens.peachTextDeep
                    : FitFlexTokens.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaPreview extends StatelessWidget {
  final Widget child;
  final VoidCallback onClear;
  const _MediaPreview({required this.child, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: FitFlexTokens.space12),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(FitFlexTokens.radiusLg),
            child: child,
          ),
          Positioned(
            top: FitFlexTokens.space8,
            right: FitFlexTokens.space8,
            child: GestureDetector(
              onTap: onClear,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: FitFlexTokens.ink.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded,
                    color: FitFlexTokens.onInk, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
