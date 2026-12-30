import 'package:flutter/material.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/screens/property/property_details_screen.dart';
import 'package:cribs_arena/services/quick_search_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/utils/formatters.dart';

class QuickSearchTagsWidget extends StatefulWidget {
  final double? latitude;
  final double? longitude;
  final int maxTags;

  const QuickSearchTagsWidget({
    super.key,
    this.latitude,
    this.longitude,
    this.maxTags = 10,
  });

  @override
  State<QuickSearchTagsWidget> createState() => _QuickSearchTagsWidgetState();
}

class _QuickSearchTagsWidgetState extends State<QuickSearchTagsWidget> {
  late final QuickSearchService _service;
  List<Property> _properties = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _service = QuickSearchService();
    _loadProps();
  }

  @override
  void didUpdateWidget(covariant QuickSearchTagsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _loadProps();
    }
  }

  Future<void> _loadProps() async {
    setState(() => _loading = true);
    try {
      final props = await _service.getTagProperties(
        latitude: widget.latitude,
        longitude: widget.longitude,
        max: widget.maxTags,
      );
      if (!mounted) return;
      setState(() {
        _properties = props;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _properties = const [];
        _loading = false;
      });
    }
  }

  String _labelFor(Property p) {
    String baseLabel;
    if (p.title.isNotEmpty && p.location.isNotEmpty) {
      baseLabel =
          '${p.title.split(',').first.trim()}, ${p.location.split(',').first.trim()}';
    } else if (p.type.isNotEmpty && p.location.isNotEmpty) {
      baseLabel = '${p.type}, ${p.location.split(',').first.trim()}';
    } else if (p.location.isNotEmpty) {
      baseLabel = p.location.split(',').first.trim();
    } else {
      baseLabel = p.title.isNotEmpty ? p.title : 'Property';
    }

    final dist = AppFormatters.formatDistance(p.distanceKm);
    return dist.isNotEmpty ? '$baseLabel • $dist' : baseLabel;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _properties.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _properties.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = _properties[index];
          return Material(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppDimens.radiusPill),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDimens.radiusPill),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PropertyDetailsScreen(property: p),
                ),
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                  border: Border.all(
                    color: AppColors.border,
                    width: AppDimens.borderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.home_work_outlined,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _labelFor(p),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
