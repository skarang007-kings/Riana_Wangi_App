import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/product.dart';
import '../../../data/models/product_review.dart';
import '../../../state/app_state.dart';
import 'video_controller_helper.dart';

class ProductReviewsSection extends StatefulWidget {
  final Product product;

  const ProductReviewsSection({super.key, required this.product});

  @override
  State<ProductReviewsSection> createState() => _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends State<ProductReviewsSection> {
  bool _mediaOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().fetchProductReviews(widget.product.id);
    });
  }

  Future<void> _openComposer(BuildContext context, AppState state) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReviewComposerSheet(product: widget.product),
    );
  }

  void _previewMedia(
    BuildContext context,
    ReviewMediaItem item,
    String apiBaseUrl,
  ) {
    final resolvedSource = _resolveMediaUrl(item.source, apiBaseUrl);
    showDialog<void>(
      context: context,
      builder: (_) => _MediaPreviewDialog(
        item: item,
        resolvedSource: resolvedSource,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.strings;
    final allReviews = state.reviewsForProduct(widget.product.id);
    final filteredReviews = _mediaOnly
        ? allReviews.where((r) => r.hasMedia).toList()
        : allReviews;
    final avgRating = state.averageRatingFor(widget.product);
    final totalCount = state.reviewCountFor(widget.product);
    final hasPurchased = state.hasPurchasedProduct(widget.product.id);
    final alreadyReviewed = state.hasReviewedProduct(widget.product.id);
    final canReview = state.canReviewProduct(widget.product.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                s.productReviewsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.softGreenTint,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: AppColors.ratingAmber,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${avgRating.toStringAsFixed(1)} ($totalCount)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Eligibility / Write Review card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: canReview ? AppColors.softGreenTint : AppColors.background,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(
              color: canReview
                  ? AppColors.primaryGreen.withValues(alpha: 0.4)
                  : AppColors.border,
            ),
          ),
          child: canReview
              ? Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.rate_review_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.verifiedPurchase,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.videoMax10sRule,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _openComposer(context, state),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        s.writeReview,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Icon(
                      alreadyReviewed
                          ? Icons.verified_rounded
                          : Icons.lock_outline_rounded,
                      size: 20,
                      color: alreadyReviewed
                          ? AppColors.primaryGreen
                          : AppColors.secondaryText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        alreadyReviewed
                            ? s.alreadyReviewedMsg
                            : (!hasPurchased
                                ? s.purchaseRequiredToReview
                                : s.alreadyReviewedMsg),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.secondaryText,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),

        // Filter chips (All / With Photo & Video)
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text('${s.allReviews} (${allReviews.length})'),
              selected: !_mediaOnly,
              onSelected: (_) => setState(() => _mediaOnly = false),
              selectedColor: AppColors.primaryGreen,
              backgroundColor: AppColors.background,
              labelStyle: TextStyle(
                color: !_mediaOnly ? Colors.white : AppColors.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              side: BorderSide(
                color: !_mediaOnly ? AppColors.primaryGreen : AppColors.border,
              ),
              shape: const StadiumBorder(),
              showCheckmark: false,
            ),
            ChoiceChip(
              label: Text(
                '${s.withMediaOnly} (${allReviews.where((r) => r.hasMedia).length})',
              ),
              selected: _mediaOnly,
              onSelected: (_) => setState(() => _mediaOnly = true),
              selectedColor: AppColors.primaryGreen,
              backgroundColor: AppColors.background,
              labelStyle: TextStyle(
                color: _mediaOnly ? Colors.white : AppColors.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              side: BorderSide(
                color: _mediaOnly ? AppColors.primaryGreen : AppColors.border,
              ),
              shape: const StadiumBorder(),
              showCheckmark: false,
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (filteredReviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              s.noReviewsYet,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          )
        else
          ...filteredReviews.map(
            (review) => _ReviewCard(
              review: review,
              strings: s,
              apiBaseUrl: state.api.baseUrl,
              onTapMedia: (item) =>
                  _previewMedia(context, item, state.api.baseUrl),
            ),
          ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final ProductReview review;
  final AppStrings strings;
  final String apiBaseUrl;
  final ValueChanged<ReviewMediaItem> onTapMedia;

  const _ReviewCard({
    required this.review,
    required this.strings,
    required this.apiBaseUrl,
    required this.onTapMedia,
  });

  @override
  Widget build(BuildContext context) {
    final initial =
        review.authorName.isNotEmpty ? review.authorName[0].toUpperCase() : 'R';
    final dateText =
        '${review.createdAt.day.toString().padLeft(2, '0')}/${review.createdAt.month.toString().padLeft(2, '0')}/${review.createdAt.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.softGreenTint,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.darkGreen,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            review.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                        if (review.verifiedPurchase) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.softGreenTint,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusPill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified,
                                  size: 11,
                                  color: AppColors.primaryGreen,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  strings.verifiedPurchase,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.darkGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        ...List.generate(
                          5,
                          (i) => Icon(
                            i < review.rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 14,
                            color: AppColors.ratingAmber,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          dateText,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            review.comment,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.primaryText,
              height: 1.45,
            ),
          ),
          if (review.media.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.media.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final item = review.media[idx];
                  return _MediaThumbnail(
                    item: item,
                    apiBaseUrl: apiBaseUrl,
                    onTap: () => onTapMedia(item),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MediaThumbnail extends StatelessWidget {
  final ReviewMediaItem item;
  final String apiBaseUrl;
  final VoidCallback onTap;

  const _MediaThumbnail({
    required this.item,
    required this.apiBaseUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = item.memoryBytes;
    final resolved = _resolveMediaUrl(item.source, apiBaseUrl);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: item.isVideo
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.deepForest,
                    child: const Center(
                      child: Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${(item.durationSeconds ?? 10).toStringAsFixed(0)}s',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : (bytes != null
                ? Image.memory(bytes, fit: BoxFit.cover)
                : AppImage(source: resolved, fit: BoxFit.cover)),
      ),
    );
  }
}

class _ReviewComposerSheet extends StatefulWidget {
  final Product product;

  const _ReviewComposerSheet({required this.product});

  @override
  State<_ReviewComposerSheet> createState() => _ReviewComposerSheetState();
}

class _ReviewComposerSheetState extends State<_ReviewComposerSheet> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _commentController = TextEditingController();
  final List<ReviewMediaItem> _media = [];
  int _rating = 5;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<ImageSource?> _pickSource(AppStrings s) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.chooseMediaSource,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primaryGreen,
                ),
                title: Text(s.gallery),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.primaryGreen,
                ),
                title: Text(s.camera),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addPhoto(AppStrings s) async {
    if (_media.length >= 5) {
      setState(() => _errorText = s.maxMediaReached);
      return;
    }
    final source = await _pickSource(s);
    if (source == null || !mounted) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1440,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      final mime = _guessImageMime(picked.name);
      setState(() {
        _errorText = null;
        _media.add(
          ReviewMediaItem(
            id: 'img-${DateTime.now().millisecondsSinceEpoch}',
            type: ReviewMediaType.image,
            source: picked.path,
            mimeType: mime,
            base64Data: base64Encode(bytes),
          ),
        );
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _errorText = err.toString());
    }
  }

  Future<void> _addVideo(AppStrings s) async {
    if (_media.length >= 5) {
      setState(() => _errorText = s.maxMediaReached);
      return;
    }
    final source = await _pickSource(s);
    if (source == null || !mounted) return;

    try {
      final picked = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(seconds: 10),
      );
      if (picked == null || !mounted) return;

      double durationSec = 5.0;
      VideoPlayerController? controller;
      try {
        controller = createVideoControllerFromPath(picked.path);
        await controller.initialize();
        final dur = controller.value.duration;
        if (dur > Duration.zero) {
          durationSec = dur.inMilliseconds / 1000.0;
        }
      } catch (_) {
        // Platform without native video decoder falls back to maxDuration=10s
      } finally {
        await controller?.dispose();
      }

      if (!mounted) return;
      if (durationSec > AppState.maxReviewVideoDurationSeconds) {
        setState(() => _errorText = s.videoTooLongError);
        return;
      }

      final bytes = await picked.readAsBytes();
      setState(() {
        _errorText = null;
        _media.add(
          ReviewMediaItem(
            id: 'vid-${DateTime.now().millisecondsSinceEpoch}',
            type: ReviewMediaType.video,
            source: picked.path,
            durationSeconds: double.parse(durationSec.toStringAsFixed(1)),
            mimeType: _guessVideoMime(picked.name),
            base64Data: base64Encode(bytes),
          ),
        );
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _errorText = err.toString());
    }
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final s = state.strings;
    final comment = _commentController.text.trim();
    if (comment.length < 3) {
      setState(() => _errorText = s.reviewCommentTooShort);
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await state.submitProductReview(
        productId: widget.product.id,
        rating: _rating,
        comment: comment,
        media: List<ReviewMediaItem>.from(_media),
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.reviewSubmittedMsg)),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = err.toString().contains('VIDEO_DURATION_EXCEEDED')
            ? s.videoTooLongError
            : err.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().strings;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.writeReview,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _submitting ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              Text(
                widget.product.localizedName(s.isId),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                s.reviewRatingPrompt,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(5, (idx) {
                  final star = idx + 1;
                  return IconButton(
                    padding: const EdgeInsets.only(right: 4),
                    constraints: const BoxConstraints(),
                    onPressed: () => setState(() => _rating = star),
                    icon: Icon(
                      star <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: AppColors.ratingAmber,
                      size: 34,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _commentController,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: s.reviewCommentHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    borderSide: const BorderSide(
                      color: AppColors.primaryGreen,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting ? null : () => _addPhoto(s),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(
                        s.addPhoto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting ? null : () => _addVideo(s),
                      icon: const Icon(Icons.videocam_outlined, size: 18),
                      label: Text(
                        s.addVideoMax10s,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),

              if (_media.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 78,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _media.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final item = _media[idx];
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _MediaThumbnail(
                            item: item,
                            apiBaseUrl: '',
                            onTap: () {},
                          ),
                          Positioned(
                            top: -4,
                            right: -4,
                            child: GestureDetector(
                              onTap: () => setState(() => _media.removeAt(idx)),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: AppColors.error,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],

              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: Text(
                  _submitting ? '...' : s.submitReview,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MediaPreviewDialog extends StatefulWidget {
  final ReviewMediaItem item;
  final String resolvedSource;

  const _MediaPreviewDialog({
    required this.item,
    required this.resolvedSource,
  });

  @override
  State<_MediaPreviewDialog> createState() => _MediaPreviewDialogState();
}

class _MediaPreviewDialogState extends State<_MediaPreviewDialog> {
  VideoPlayerController? _controller;
  bool _videoReady = false;
  bool _videoFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.item.isVideo) {
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = createVideoControllerFromPath(widget.resolvedSource);
      _controller = ctrl;
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.play();
      if (mounted) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _videoFailed = true);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = widget.item.memoryBytes;
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.item.isVideo
                      ? 'Video (${(widget.item.durationSeconds ?? 10).toStringAsFixed(0)}s)'
                      : 'Foto Ulasan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380, maxWidth: 420),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: widget.item.isVideo
                    ? (_videoReady && _controller != null
                        ? GestureDetector(
                            onTap: () {
                              setState(() {
                                if (_controller!.value.isPlaying) {
                                  _controller!.pause();
                                } else {
                                  _controller!.play();
                                }
                              });
                            },
                            child: AspectRatio(
                              aspectRatio: _controller!.value.aspectRatio,
                              child: VideoPlayer(_controller!),
                            ),
                          )
                        : Container(
                            height: 220,
                            color: AppColors.deepForest,
                            alignment: Alignment.center,
                            child: _videoFailed
                                ? const Text(
                                    'Video ulasan (maks. 10 detik)',
                                    style: TextStyle(color: Colors.white),
                                  )
                                : const CircularProgressIndicator(
                                    color: AppColors.accentGreen,
                                  ),
                          ))
                    : (bytes != null
                        ? Image.memory(bytes, fit: BoxFit.contain)
                        : AppImage(
                            source: widget.resolvedSource,
                            fit: BoxFit.contain,
                          )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _resolveMediaUrl(String source, String apiBaseUrl) {
  if (source.startsWith('/uploads/') && apiBaseUrl.isNotEmpty) {
    return '$apiBaseUrl$source';
  }
  return source;
}

String _guessImageMime(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

String _guessVideoMime(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.mov')) return 'video/quicktime';
  if (lower.endsWith('.webm')) return 'video/webm';
  return 'video/mp4';
}
