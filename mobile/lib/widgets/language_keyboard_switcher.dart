import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/language.dart';
import '../providers/language_provider.dart';
import 'package:provider/provider.dart';

class LanguageKeyboardSwitcher extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onTextChanged;
  final String hintText;

  const LanguageKeyboardSwitcher({
    Key? key,
    required this.controller,
    required this.onTextChanged,
    required this.hintText,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    // Determine text direction based on language
    final isRtl = _isRtlLanguage(languageCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                controller.clear();
                onTextChanged('');
              },
            )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.grey[100],
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          onChanged: onTextChanged,
          // RTL text settings
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          textAlign: isRtl ? TextAlign.right : TextAlign.left,
          // Define text input properties based on language
          textInputAction: TextInputAction.search,
          keyboardType: TextInputType.text,
        ),

        // Virtual keyboard for selected language (simplified example)
        if (_shouldShowVirtualKeyboard(languageCode))
          Container(
            margin: const EdgeInsets.only(top: 8),
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _getCommonCharactersForLanguage(languageCode)
                  .map((char) => _buildCharButton(context, char, controller))
                  .toList(),
            ),
          ),
      ],
    );
  }

  // Check if a language is RTL
  bool _isRtlLanguage(String languageCode) {
    return languageCode == 'urd_Arab' ||
        languageCode == 'kas_Arab' ||
        languageCode == 'snd_Arab';
  }

  // Determine if we should show virtual keyboard
  bool _shouldShowVirtualKeyboard(String languageCode) {
    // Show for non-Latin scripts
    return !languageCode.endsWith('_Latn');
  }

  // Get common characters for the selected language
  List<String> _getCommonCharactersForLanguage(String languageCode) {
    switch (languageCode) {
      case 'hin_Deva':
      case 'mar_Deva':
      case 'san_Deva':
        return ['अ', 'आ', 'इ', 'ई', 'उ', 'ऊ', 'ए', 'ऐ', 'ओ', 'औ', 'क', 'ख', 'ग', 'घ'];
      case 'tam_Taml':
        return ['அ', 'ஆ', 'இ', 'ஈ', 'உ', 'ஊ', 'எ', 'ஏ', 'ஐ', 'ஒ', 'ஓ', 'ஔ', 'க'];
      case 'tel_Telu':
        return ['అ', 'ఆ', 'ఇ', 'ఈ', 'ఉ', 'ఊ', 'ఎ', 'ఏ', 'ఐ', 'ఒ', 'ఓ', 'ఔ', 'క'];
      case 'kan_Knda':
        return ['ಅ', 'ಆ', 'ಇ', 'ಈ', 'ಉ', 'ಊ', 'ಎ', 'ಏ', 'ಐ', 'ಒ', 'ಓ', 'ಔ', 'ಕ'];
      case 'mal_Mlym':
        return ['അ', 'ആ', 'ഇ', 'ഈ', 'ഉ', 'ഊ', 'എ', 'ഏ', 'ഐ', 'ഒ', 'ഓ', 'ഔ', 'ക'];
      case 'ben_Beng':
      case 'asm_Beng':
        return ['অ', 'আ', 'ই', 'ঈ', 'উ', 'ঊ', 'এ', 'ঐ', 'ও', 'ঔ', 'ক', 'খ', 'গ', 'ঘ'];
      case 'urd_Arab':
        return ['ا', 'ب', 'پ', 'ت', 'ٹ', 'ث', 'ج', 'چ', 'ح', 'خ', 'د', 'ڈ', 'ذ'];
      default:
        return [];
    }
  }

  // Build a character button for the virtual keyboard
  Widget _buildCharButton(BuildContext context, String char, TextEditingController controller) {
    return InkWell(
      onTap: () {
        final currentText = controller.text;
        final selection = controller.selection;
        final newText = selection.isValid
            ? currentText.replaceRange(selection.start, selection.end, char)
            : currentText + char;

        controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(
            offset: selection.baseOffset + char.length,
          ),
        );
        onTextChanged(newText);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Theme.of(context).primaryColor.withOpacity(0.1),
        ),
        child: Text(
          char,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
      ),
    );
  }
}