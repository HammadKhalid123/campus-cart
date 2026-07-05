import 'dart:async';
import 'dart:convert';

import 'api_client_service.dart';
import 'app_logger.dart';
import '../utils/app_constants.dart';

class AiDescriptionService {
  final Map<String, String> _cache = {};

  Future<String> generateDescription({
    required List<int> imageBytes,
    required String mimeType,
    required String itemName,
    required String listingType,
    String? category,
    String? condition,
    String? price,
    String? rentalDuration,
    String? exchangeWantedItem,
    String? userNotes,
  }) async {
    final apiKey = AppConstants.geminiApiKey.trim();

    if (apiKey.isEmpty) {
      throw Exception('Gemini API key is missing.');
    }

    // Cache key must include prompt-driving fields so exchange/sell outputs
    // do not accidentally reuse each other for the same image.
    final imageSignature = base64Encode(imageBytes.take(96).toList());
    final cacheKey = [
      imageSignature,
      listingType.trim().toLowerCase(),
      itemName.trim().toLowerCase(),
      (category ?? '').trim().toLowerCase(),
      (condition ?? '').trim().toLowerCase(),
      (price ?? '').trim().toLowerCase(),
      (rentalDuration ?? '').trim().toLowerCase(),
      (exchangeWantedItem ?? '').trim().toLowerCase(),
      (userNotes ?? '').trim().toLowerCase(),
    ].join('|');

    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${AppConstants.geminiModel}:generateContent?key=$apiKey',
    );

    final prompt = _buildPrompt(
      itemName: itemName,
      listingType: listingType,
      category: category,
      condition: condition,
      price: price,
      rentalDuration: rentalDuration,
      exchangeWantedItem: exchangeWantedItem,
      userNotes: userNotes,
    );

    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(imageBytes),
              }
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.5,
        'maxOutputTokens': 1200,
      }
    };

    // ✅ SINGLE REQUEST FLOW (with smart retry inside)
    final result = await _requestWithRetry(
      uri,
      payload,
      itemName: itemName,
      listingType: listingType,
      category: category,
      condition: condition,
      price: price,
      rentalDuration: rentalDuration,
      exchangeWantedItem: exchangeWantedItem,
      userNotes: userNotes,
    );

    _cache[cacheKey] = result;
    return result;
  }

  // ✅ FIXED: robust retry system
  Future<String> _requestWithRetry(
    Uri uri,
    Map<String, dynamic> payload,
    {
    required String itemName,
    required String listingType,
    String? category,
    String? condition,
    String? price,
    String? rentalDuration,
    String? exchangeWantedItem,
    String? userNotes,
  }
  ) async {
    int delay = 2;

    for (int attempt = 0; attempt < 4; attempt++) {
      try {
        final response = await ApiClientService.instance.postJson(
          uri,
          data: payload,
          headers: {'Content-Type': 'application/json'},
          maxAttempts: 1,
        );

        if ((response.statusCode ?? 0) == 200) {
          final rawBody = response.data;
          final body = rawBody is Map<String, dynamic>
              ? rawBody
              : jsonDecode(rawBody.toString()) as Map<String, dynamic>;

          final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'];

          if (text != null && text.toString().trim().isNotEmpty) {
            final generated = text.toString().trim();
            if (_isLowQualityOutput(generated)) {
              AppLogger.warn('Gemini output too generic; using fallback text.');
              return _fallback(
                itemName: itemName,
                listingType: listingType,
                category: category,
                condition: condition,
                price: price,
                rentalDuration: rentalDuration,
                exchangeWantedItem: exchangeWantedItem,
                userNotes: userNotes,
              );
            }
            return generated;
          }
        }

        final statusCode = response.statusCode ?? 0;
        if (statusCode == 503 || statusCode == 429) {
          await Future.delayed(Duration(seconds: delay));
          delay *= 2;
          continue;
        }

        break;
      } catch (_) {
        await Future.delayed(Duration(seconds: delay));
        delay *= 2;
      }
    }

    // ✅ NEVER FAIL HARD → ALWAYS FALLBACK
    return _fallback(
      itemName: itemName,
      listingType: listingType,
      category: category,
      condition: condition,
      price: price,
      rentalDuration: rentalDuration,
      exchangeWantedItem: exchangeWantedItem,
      userNotes: userNotes,
    );
  }

  String _buildPrompt({
    required String itemName,
    required String listingType,
    String? category,
    String? condition,
    String? price,
    String? rentalDuration,
    String? exchangeWantedItem,
    String? userNotes,
  }) {
    final normalizedType = listingType.trim().toLowerCase();
    final wantsLine = (exchangeWantedItem ?? '').trim().isEmpty
      ? ''
      : 'Wanted In Exchange: $exchangeWantedItem';
    final rentLine = (rentalDuration ?? '').trim().isEmpty
      ? ''
      : 'Rental Duration: $rentalDuration';

    if (normalizedType == 'exchange') {
      return '''
  You are an expert marketplace copywriter for student exchange listings.

  GOAL:
  Write a convincing, product-specific exchange description that sounds human and practical.

  STRICT RULES:
  - Use only the provided image and item details.
  - Do not use generic lines like "suitable for general use" or "verify with seller".
  - Mention what makes the item useful for campus/student life.
  - Keep tone natural, confident, and realistic.
  - Length: 110-150 words.
  - 2 short paragraphs + exactly 3 bullet points.

  ITEM DETAILS:
  Name: $itemName
  Listing Type: $listingType
  Category: $category
  Condition: $condition
  $wantsLine
  Notes from seller: $userNotes

  OUTPUT FORMAT:
  Paragraph 1: Item overview + visible highlights from image + use-case.
  Paragraph 2: Condition, who should exchange for it, and exchange intent.
  Then exactly 3 bullets starting with "- " describing practical strengths.
  ''';
    }

    return '''
You are a professional marketplace listing writer.

IMPORTANT RULES:
- Use ONLY the single image provided
- Do NOT assume extra images
- Write detailed and natural description
- 90–130 words minimum
- 2 paragraphs
- End with exactly 3 bullet points (-)

ITEM DETAILS:
Name: $itemName
Type: $listingType
Category: $category
Condition: $condition
Price: $price
${rentLine.isEmpty ? '' : '$rentLine\n'}Notes: $userNotes

FORMAT:
Paragraph 1: what it is + appearance + use
Paragraph 2: condition + value + suitability
Then 3 bullet points
''';
  }

  bool _isLowQualityOutput(String text) {
    final lower = text.toLowerCase();
    return lower.contains('listed on the marketplace') ||
        lower.contains('general use based on available information') ||
        lower.contains('please review the image carefully') ||
        lower.contains('verify condition before purchase');
  }

  String _fallback({
    required String itemName,
    required String listingType,
    String? category,
    String? condition,
    String? price,
    String? rentalDuration,
    String? exchangeWantedItem,
    String? userNotes,
  }) {
    final safeName = itemName.trim().isEmpty ? 'This item' : itemName.trim();
    final safeCategory = (category ?? '').trim().isEmpty
        ? 'General'
        : (category ?? '').trim();
    final safeCondition = (condition ?? '').trim().isEmpty
        ? 'Good'
        : (condition ?? '').trim();
    final note = (userNotes ?? '').trim();
    final normalizedType = listingType.trim().toLowerCase();

    if (normalizedType == 'exchange') {
      final wanted = (exchangeWantedItem ?? '').trim().isEmpty
          ? 'similar-value student essentials'
          : exchangeWantedItem!.trim();

      return '''
$safeName is a $safeCategory exchange listing suitable for students who need a reliable item for daily campus use. The listing focuses on practical value, and the item is presented as clean, usable, and ready for immediate handover.

Condition is marked as $safeCondition, making it a strong option for someone looking to swap instead of buying new. The owner is mainly looking for $wanted in return.${note.isEmpty ? '' : ' Seller note: $note'}

- Useful for regular student/campus needs
- Exchange-focused listing with clear expectations
- Good value option compared to buying new
''';
    }

    if (normalizedType == 'rent') {
      final safePrice = (price ?? '').trim().isEmpty ? 'reasonable' : price!.trim();
      final safeDuration = (rentalDuration ?? '').trim().isEmpty
          ? 'flexible duration'
          : rentalDuration!.trim();
      return '''
$safeName is listed in $safeCategory and is suitable for short-term student use. The item is presented as practical and convenient for everyday tasks where buying a brand-new product is not necessary.

Condition is $safeCondition with rental pricing around $safePrice for a $safeDuration plan.${note.isEmpty ? '' : ' Seller note: $note'} This makes it a budget-friendly option for temporary needs.

- Cost-effective for short-term usage
- Student-friendly and easy to use
- Practical alternative to full purchase
''';
    }

    final safePrice = (price ?? '').trim().isEmpty ? 'reasonable' : price!.trim();
    return '''
$safeName is listed under $safeCategory and is positioned as a practical product for daily student use. The item appears ready to use and suitable for users who want dependable performance without overspending.

Condition is $safeCondition with pricing around $safePrice, offering a fair value option.${note.isEmpty ? '' : ' Seller note: $note'} It is a solid pick for anyone looking for utility and affordability in one listing.

- Practical for everyday student needs
- Balanced condition and value
- Ready-to-use listing
''';
  }

  String inferMimeTypeFromPath(String path) {
    final lower = path.toLowerCase();

    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.heif')) return 'image/heif';

    return 'image/jpeg';
  }
}