// lib/avatar/living/avatar_customization_sheet.dart
// Avatar customization bottom sheet: character, skin, hair, eyes, clothing,
// accessories, proportions, graphics quality and the 3D asset pack status.
// Changes persist through AvatarCustomizationStore.
import 'package:flutter/material.dart';
import 'avatar_models.dart';
import 'avatar_asset_manager.dart';

Future<void> showAvatarCustomizationSheet(
  BuildContext context, {
  required AvatarCustomization initial,
  required AvatarAssetInfo assetInfo,
  required bool downloadConfigured,
  required ValueChanged<AvatarCustomization> onChanged,
  required Future<void> Function(void Function(double) onProgress) onDownload,
  required VoidCallback onClearCache,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SizedBox(
      height: MediaQuery.sizeOf(context).height * .47,
      child: AvatarCustomizationSheet(
        initial: initial,
        assetInfo: assetInfo,
        downloadConfigured: downloadConfigured,
        onChanged: onChanged,
        onDownload: onDownload,
        onClearCache: onClearCache,
      ),
    ),
  );
}

class AvatarCustomizationSheet extends StatefulWidget {
  final AvatarCustomization initial;
  final AvatarAssetInfo assetInfo;
  final bool downloadConfigured;
  final ValueChanged<AvatarCustomization> onChanged;
  final Future<void> Function(void Function(double) onProgress) onDownload;
  final VoidCallback onClearCache;

  const AvatarCustomizationSheet({
    super.key,
    required this.initial,
    required this.assetInfo,
    required this.downloadConfigured,
    required this.onChanged,
    required this.onDownload,
    required this.onClearCache,
  });

  @override
  State<AvatarCustomizationSheet> createState() =>
      _AvatarCustomizationSheetState();
}

class _AvatarCustomizationSheetState extends State<AvatarCustomizationSheet> {
  late AvatarCustomization _c = widget.initial;
  double? _dlProgress;
  bool _busy = false;

  void _apply(AvatarCustomization next) {
    setState(() => _c = next);
    widget.onChanged(next);
  }

  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _swatches(
      List<Color> colors, Color selected, ValueChanged<Color> pick) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: colors.map((c) {
        final sel = c.toARGB32() == selected.toARGB32();
        return GestureDetector(
          onTap: () => pick(c),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(
                color: sel
                    ? Theme.of(context).colorScheme.primary
                    : Colors.black.withValues(alpha: 0.15),
                width: sel ? 3 : 1,
              ),
            ),
            child: sel
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _chips(List<String> labels, int selected, ValueChanged<int> pick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(labels.length, (i) {
        final sel = i == selected;
        return ChoiceChip(
          label: Text(labels[i]),
          selected: sel,
          onSelected: (_) => pick(i),
        );
      }),
    );
  }

  String _sizeLabel(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Customize Avatar',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Changes preview live and are saved on this device.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            _section(
              'Character',
              SegmentedButton<AvatarGender>(
                segments: AvatarGender.values
                    .map((g) => ButtonSegment(
                          value: g,
                          icon: Icon(g == AvatarGender.male
                              ? Icons.man_rounded
                              : Icons.woman_rounded),
                          label: Text(g.label),
                        ))
                    .toList(),
                selected: {_c.gender},
                onSelectionChanged: (s) => _apply(_c.copyWith(gender: s.first)),
              ),
            ),
            _section(
                'Expression',
                _chips(
                  AvatarFace.values.map((face) => face.label).toList(),
                  _c.face.index,
                  (i) => _apply(_c.copyWith(face: AvatarFace.values[i])),
                )),
            _section(
                'Sportswear',
                _chips(
                  const ['Training', 'Relaxed', 'Slate joggers'],
                  _c.outfit,
                  (i) => _apply(_c.copyWith(outfit: i)),
                )),
            _section(
                'Trainers',
                _chips(
                  const ['Light', 'Charcoal'],
                  _c.lightShoes ? 0 : 1,
                  (i) => _apply(_c.copyWith(lightShoes: i == 0)),
                )),
            _section(
              'Skin tone',
              _swatches(
                  AvatarCustomization.skinTones,
                  _c.skinColor,
                  (_) => _apply(_c.copyWith(
                      skinTone: AvatarCustomization.skinTones.indexOf(_)))),
            ),
            _section(
                'Hairstyle',
                _chips(
                    _c.gender == AvatarGender.male
                        ? const ['Short', 'Swept']
                        : const ['Ponytail', 'Short ponytail'],
                    _c.hairStyle == 0 ? 0 : 1,
                    (i) => _apply(_c.copyWith(hairStyle: i)))),
            _section(
              'Hair colour',
              _swatches(AvatarCustomization.hairColors, _c.hairColor,
                  (c) => _apply(_c.copyWith(hairColor: c))),
            ),
            _section(
              'Eye colour',
              _swatches(AvatarCustomization.eyeColors, _c.eyeColor,
                  (c) => _apply(_c.copyWith(eyeColor: c))),
            ),
            _section(
              'Outfit colour',
              _swatches(AvatarCustomization.clothingColors, _c.clothingColor,
                  (c) => _apply(_c.copyWith(clothingColor: c))),
            ),
            if (widget.assetInfo.source == AvatarAssetSource.none)
              _section(
                  'Illustrated accessories',
                  _chips(AvatarCustomization.accessories, _c.accessory,
                      (i) => _apply(_c.copyWith(accessory: i)))),
            _section(
              'Height — ${(_c.heightScale * 100).round()}%',
              Slider(
                value: _c.heightScale,
                min: 0.9,
                max: 1.08,
                divisions: 18,
                label: '${(_c.heightScale * 100).round()}%',
                onChanged: (v) => _apply(_c.copyWith(heightScale: v)),
              ),
            ),
            _section(
              'Build — ${(_c.buildScale * 100).round()}%',
              Slider(
                value: _c.buildScale,
                min: 0.85,
                max: 1.2,
                divisions: 14,
                label: '${(_c.buildScale * 100).round()}%',
                onChanged: (v) => _apply(_c.copyWith(buildScale: v)),
              ),
            ),
            _section(
              'Graphics quality',
              SegmentedButton<AvatarQuality>(
                segments: AvatarQuality.values
                    .map((q) => ButtonSegment(value: q, label: Text(q.label)))
                    .toList(),
                selected: {_c.quality},
                onSelectionChanged: (s) =>
                    _apply(_c.copyWith(quality: s.first)),
              ),
            ),
            _section(
              '3D character pack',
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.view_in_ar_rounded,
                            size: 18, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${widget.assetInfo.sourceLabel} · ${_sizeLabel(widget.assetInfo.sizeBytes)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.downloadConfigured
                          ? 'Tap download to fetch the full-resolution ${_c.gender.label.toLowerCase()} character (cached offline afterwards).'
                          : 'Adam and Eve are included and available offline.',
                      style: theme.textTheme.bodySmall,
                    ),
                    if (_dlProgress != null) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(value: _dlProgress),
                    ],
                    if (widget.downloadConfigured ||
                        widget.assetInfo.source == AvatarAssetSource.downloaded)
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (widget.downloadConfigured)
                            ElevatedButton.icon(
                              onPressed: _busy || !widget.downloadConfigured
                                  ? null
                                  : () async {
                                      setState(() {
                                        _busy = true;
                                        _dlProgress = 0;
                                      });
                                      try {
                                        await widget.onDownload((p) {
                                          if (mounted) {
                                            setState(() => _dlProgress = p);
                                          }
                                        });
                                      } finally {
                                        if (mounted) {
                                          setState(() {
                                            _busy = false;
                                            _dlProgress = null;
                                          });
                                        }
                                      }
                                    },
                              icon: _busy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.download_rounded),
                              label: Text(
                                  _busy ? 'Downloading…' : 'Download pack'),
                            ),
                          if (widget.assetInfo.source ==
                              AvatarAssetSource.downloaded)
                            OutlinedButton(
                              onPressed: _busy ? null : widget.onClearCache,
                              child: const Text('Remove download'),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.restore),
              label: const Text('Reset appearance'),
              onPressed: () => _apply(
                  AvatarCustomization(gender: _c.gender, quality: _c.quality)),
            ),
          ],
        ),
      ),
    );
  }
}
