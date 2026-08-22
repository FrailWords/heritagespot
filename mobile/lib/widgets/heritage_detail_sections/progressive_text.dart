import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

/// Renders long narrative text a chunk at a time instead of one wall of
/// text — "Read more" reveals the next chunk, not the whole rest.
///
/// Sentence boundaries include the Devanagari danda (।) and Urdu full stop
/// (۔) alongside ASCII `.!?`, since Hindi/Marathi/Bengali and Urdu content
/// use those instead of a period — matching only ASCII punctuation would
/// silently fail to chunk those languages at all.
class ProgressiveText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final int sentencesPerChunk;

  const ProgressiveText(
    this.text, {
    Key? key,
    this.style,
    this.sentencesPerChunk = 3,
  }) : super(key: key);

  @override
  State<ProgressiveText> createState() => _ProgressiveTextState();
}

class _ProgressiveTextState extends State<ProgressiveText> {
  static final _sentenceBoundary = RegExp(r'(?<=[.!?।۔؟॥])\s+');
  static final _fallbackBoundary = RegExp(r'(\s{2,}|\.\.)');

  int _visibleChunks = 1;

  List<String> _chunk(String text) {
    List<String> paragraphs;
    if (text.contains('  ') || text.contains('..')) {
      paragraphs = text.split(_fallbackBoundary);
    } else {
      final sentences = text.split(_sentenceBoundary);
      paragraphs = [];
      for (int i = 0; i < sentences.length; i += widget.sentencesPerChunk) {
        final end =
            (i + widget.sentencesPerChunk > sentences.length)
                ? sentences.length
                : i + widget.sentencesPerChunk;
        paragraphs.add(sentences.sublist(i, end).join(' '));
      }
    }
    return paragraphs.where((p) => p.trim().isNotEmpty).toList();
  }

  String _localized(BuildContext context, String key) {
    final languageCode =
        Provider.of<LanguageProvider>(
          context,
          listen: false,
        ).currentLanguage?.code ??
        'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  @override
  void didUpdateWidget(ProgressiveText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _visibleChunks = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final paragraphs = _chunk(widget.text);
    final visible = paragraphs.take(_visibleChunks);
    final hasMore = _visibleChunks < paragraphs.length;
    final isExpanded = _visibleChunks > 1 && !hasMore;
    final textStyle =
        widget.style ??
        HeritageTheme.bodyLarge.copyWith(
          height: 1.5,
          color: HeritageTheme.neutral2,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...visible.map(
          (paragraph) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(paragraph.trim(), style: textStyle),
          ),
        ),
        if (hasMore || isExpanded)
          InkWell(
            onTap:
                () => setState(() {
                  _visibleChunks = hasMore ? _visibleChunks + 1 : 1;
                }),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _localized(context, hasMore ? 'read_more' : 'show_less'),
                style: HeritageTheme.labelMedium.copyWith(
                  color: HeritageTheme.primaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
