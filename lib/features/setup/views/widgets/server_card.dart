import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/setup/models/discovered_server.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_focusable.dart';

class ServerCard extends StatelessWidget {
  const ServerCard({
    required this.server,
    required this.onPressed,
    this.focusNode,
    this.current = false,
    super.key,
  });

  final DiscoveredServer server;
  final VoidCallback onPressed;
  final FocusNode? focusNode;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      focusNode: focusNode,
      onPressed: onPressed,
      builder: (context, focused) => AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
        color: focused ? AppColors.surfaceHigh : AppColors.surface,
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.orange.withValues(alpha: focused ? 1 : 0.16),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.dns_rounded,
                size: 40,
                color: focused ? Colors.white : AppColors.orange,
              ),
            ),
            const SizedBox(width: 28),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    server.name,
                    style: AppText.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(server.address, style: AppText.body),
                ],
              ),
            ),
            if (current)
              const Padding(
                padding: EdgeInsets.only(left: 16),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.running,
                  size: 40,
                ),
              ),
            Icon(
              Icons.chevron_right_rounded,
              size: 48,
              color: focused ? AppColors.orange : AppColors.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}
