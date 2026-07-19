import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/features/broadcast/domain/entities/comment_entity.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class CommentsSheet extends StatelessWidget {
  final List<Comment> comments;
  final TextEditingController _commentController = TextEditingController();
  final void Function(String content) onSend;

  CommentsSheet({
    super.key,
    required this.comments,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Padding(
      padding: mediaQuery.viewInsets,
      child: Container(
        height: mediaQuery.size.height * 0.75,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 100),
        decoration: BoxDecoration(
          color: globalColorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: globalColorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Close button
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                decoration: BoxDecoration(
                  color: globalColorScheme.primaryContainer
                      .withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: context.pop,
                  icon: Icon(
                    Icons.close,
                    color: globalColorScheme.onPrimaryContainer,
                    size: 20,
                  ),
                ),
              ),
            ),
            // List of comments
            Expanded(
              child: comments.isEmpty
                  ? Center(
                      child: Text(
                        "No comments yet.",
                        style: TextStyle(
                          color: globalColorScheme.onSurfaceVariant,
                          fontSize: 15,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: comments.length,
                      separatorBuilder: (context, index) => Divider(
                        color:
                            globalColorScheme.outline.withValues(alpha: 0.3),
                        height: 1,
                      ),
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        final displayName = comment.userName.trim().isEmpty
                            ? 'Anonymous'
                            : comment.userName.trim();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.transparent,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    globalColorScheme.primary,
                                    globalColorScheme.secondary,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  displayName[0].toUpperCase(),
                                  style: TextStyle(
                                    color: globalColorScheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            displayName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: globalColorScheme.onSurface,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comment.content,
                                style: TextStyle(
                                  color: globalColorScheme.onSurface,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('hh:mm a • MMM dd')
                                    .format(comment.timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: globalColorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 8),
                        );
                      },
                    ),
            ),
            // TextField to add comment
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: globalColorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: globalColorScheme.outline
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: TextField(
                      controller: _commentController,
                      onSubmitted: (value) {
                        final content = _commentController.text.trim();
                        if (content.isNotEmpty) {
                          onSend(content);
                          _commentController.clear();
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: TextStyle(
                          color: globalColorScheme.onSurfaceVariant,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        globalColorScheme.primary,
                        globalColorScheme.primaryContainer,
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.send_rounded,
                      color: globalColorScheme.onPrimary,
                      size: 20,
                    ),
                    onPressed: () {
                      final content = _commentController.text.trim();
                      if (content.isNotEmpty) {
                        onSend(content);
                        _commentController.clear();
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
