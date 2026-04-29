import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class VaaniAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final bool isOnline;
  final double size;

  const VaaniAvatar({
    super.key,
    this.url,
    required this.name,
    this.isOnline = false,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: size / 2,
          backgroundColor: AppColors.sentBubble,
          backgroundImage: url != null
              ? CachedNetworkImageProvider(url!)
              : null,
          child: url == null
              ? Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: size * 0.4,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          )
              : null,
        ),
        if (isOnline)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}