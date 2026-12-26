import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

/// One thing the learner just got, and what it is good for.
typedef News = ({Widget picture, String title, String note});

/// Everything a lesson brought besides XP and keping, together in one dialog.
Future<void> showNews(BuildContext context, List<News> news) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return GrowFromTap(
          child: AlertDialog(
            scrollable: true,
            title: const Text('Yang baru kamu dapat'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 16,
              children: [
                for (final item in news)
                  MergeSemantics(
                    child: Row(
                      spacing: 16,
                      children: [
                        item.picture,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 4,
                            children: [
                              Text(item.title, style: text.titleMedium),
                              Text(item.note, style: text.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Oke'),
              ),
            ],
          ),
        );
      },
    );
