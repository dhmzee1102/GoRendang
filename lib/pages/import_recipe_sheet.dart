import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../recipe_store.dart';
import '../theme/dapur_theme.dart';

/// Opens the AI Recipe Import modal (Web, TikTok, Instagram -> Supabase).
Future<void> showImportRecipeSheet(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= DapurBreakpoints.tablet) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: const _ImportRecipeContent(),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const _ImportRecipeContent(),
  );
}

class _ImportRecipeContent extends StatefulWidget {
  const _ImportRecipeContent();

  @override
  State<_ImportRecipeContent> createState() => _ImportRecipeContentState();
}

class _ImportRecipeContentState extends State<_ImportRecipeContent> {
  final _urlController = TextEditingController();
  bool _loading = false;
  bool _saving = false;
  String? _error;
  Map<String, dynamic>? _generated;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String _detectPlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('tiktok.com')) return 'TikTok';
    if (lower.contains('instagram.com')) return 'Instagram';
    if (lower.startsWith('http')) return 'Web';
    return '';
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && mounted) {
      setState(() {
        _urlController.text = data!.text!.trim();
        _error = null;
      });
    }
  }

  Future<void> _generate() async {
    final url = _urlController.text.trim();
    if (url.isEmpty || !url.startsWith('http')) {
      setState(() => _error = context.tr('importInvalidLink'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _generated = null;
    });
    try {
      final recipe = await RecipeStore.instance.importRecipeFromUrl(url);
      if (mounted) {
        setState(() {
          _generated = recipe;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = context.tr(e is ImportRecipeException && e.busy
              ? 'importErrBusy'
              : 'importErrGeneric');
          _loading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    if (_generated == null) return;
    setState(() => _saving = true);
    try {
      await RecipeStore.instance.saveImportedRecipe(_generated!);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('importSaved', {
              'name': '${_generated!['name'] ?? context.tr('importUntitled')}',
            })),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = context.tr('importErrSave');
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final platform = _detectPlatform(_urlController.text);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: DapurColors.terracotta),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('importTitle'),
                    style: DapurTheme.display(context, size: 20),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: context.ink),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('importIntro'),
              style: TextStyle(fontSize: 13, color: context.mutedInk),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr('importHint'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(DapurRadii.control),
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (platform.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: DapurColors.terracotta.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          platform,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: DapurColors.terracotta,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: context.tr('importPaste'),
                      onPressed: _pasteFromClipboard,
                      icon: const Icon(Icons.content_paste_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading ? null : _generate,
                style: FilledButton.styleFrom(
                  backgroundColor: DapurColors.terracotta,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(context.tr(
                    _loading ? 'importExtracting' : 'importGenerate')),
              ),
            ),
            if (_generated != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(DapurRadii.control),
                  border: Border.all(color: context.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _generated!['name'] ?? context.tr('importUntitled'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: context.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.tr('minutes', {'n': _generated!['duration'] ?? 30})} · ${context.tr('kcal', {'n': _generated!['calories'] ?? 400})} · ${_generated!['cuisine'] ?? 'Malaysian'}',
                      style: TextStyle(fontSize: 12, color: context.mutedInk),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr('importIngredients', {
                        'n': (_generated!['ingredients'] as List?)?.length ?? 0,
                      }),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: context.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final ing in ((_generated!['ingredients'] as List?) ?? []).take(5))
                      Text(
                        '• ${ing['quantity'] ?? ''} ${ing['name'] ?? ''}',
                        style: TextStyle(fontSize: 12.5, color: context.mutedInk),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.bookmark_add_rounded),
                        label: Text(context
                            .tr(_saving ? 'importSaving' : 'importSave')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
