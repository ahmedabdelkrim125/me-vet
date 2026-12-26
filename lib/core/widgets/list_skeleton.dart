import 'package:flutter/material.dart';
import 'package:mivet_app/core/utils/responsive_extension.dart';
import 'package:skeletonizer/skeletonizer.dart';

class ListSkeleton extends StatelessWidget {
  final int count;

  const ListSkeleton({super.key, this.count = 5});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: Column(
        children: List.generate(
          count,
          (_) => Card(
            margin: EdgeInsets.only(bottom: 8.h),
            child: const ListTile(
              title: Text('INV-2026-0000'),
              subtitle: Text('2026/00/00'),
              trailing: Text('0000 ج.م'),
            ),
          ),
        ),
      ),
    );
  }
}
