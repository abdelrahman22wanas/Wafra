import 'package:flutter/material.dart';

/// Renders a medicine name left-to-right while the surrounding layout keeps
/// the app's direction.
///
/// Drug names are commercial English names in both UI languages. In an RTL
/// layout a bare `Text` can reorder digits, slashes and Latin punctuation, so
/// this forces [TextDirection.ltr] for the name and right-aligns it when the
/// surrounding UI is RTL.
class DrugName extends StatelessWidget {
  const DrugName(
    this.name, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.semanticsLabel,
  }) : _span = null;

  /// A highlighted name (search suggestions). The span is rendered with the
  /// same forced direction as the plain constructor.
  const DrugName.rich(
    TextSpan span, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.semanticsLabel,
  })  : name = null,
        _span = span;

  /// The plain name, or null for [DrugName.rich].
  final String? name;

  final TextSpan? _span;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Overrides the default alignment (start in LTR, right in RTL).
  final TextAlign? textAlign;

  /// Optional semantics label; when omitted the visible name is read.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final align = textAlign ?? (isRtl ? TextAlign.right : TextAlign.left);
    if (_span != null) {
      return Text.rich(
        _span,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: align,
        textDirection: TextDirection.ltr,
        semanticsLabel: semanticsLabel,
      );
    }
    return Text(
      name!,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: align,
      textDirection: TextDirection.ltr,
      semanticsLabel: semanticsLabel,
    );
  }
}
