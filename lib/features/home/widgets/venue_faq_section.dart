import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../model/areana_models.dart';

/// Venue questions from the detail payload. One row opens at a time.
class VenueFaqSection extends StatefulWidget {
  const VenueFaqSection({super.key, required this.faqs});

  final List<AreanaVenueFaq> faqs;

  @override
  State<VenueFaqSection> createState() => _VenueFaqSectionState();
}

class _VenueFaqSectionState extends State<VenueFaqSection> {
  int? _openIndex;

  @override
  void didUpdateWidget(covariant VenueFaqSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_openIndex != null && _openIndex! >= widget.faqs.length) {
      _openIndex = null;
    }
  }

  void _toggle(int index) {
    AppHaptics.selection();
    setState(() => _openIndex = _openIndex == index ? null : index);
  }

  @override
  Widget build(BuildContext context) {
    final faqs = widget.faqs;
    if (faqs.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Questions & answers',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        10.h,
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < faqs.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.outline,
                  ),
                _FaqTile(
                  faq: faqs[i],
                  expanded: _openIndex == i,
                  onTap: () => _toggle(i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({
    required this.faq,
    required this.expanded,
    required this.onTap,
  });

  final AreanaVenueFaq faq;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Text(
              faq.question,
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: .w700,
                height: 1.3,
              ),
            ).expand(),
            8.w,
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 180),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ).paddingSymmetric(horizontal: 16, vertical: 14),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: .topCenter,
          child: expanded
              ? Text(
                  faq.answer,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textBody,
                    height: 1.45,
                  ),
                ).paddingOnly(left: 16, right: 16, bottom: 14)
              : const SizedBox(width: double.infinity),
        ),
      ],
    ).onTap(onTap);
  }
}
