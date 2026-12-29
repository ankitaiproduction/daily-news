// Finds links in a chat message and decides whether they can be tapped, plus
// the "is this message only emoji?" test used for the big emoji bubble.

enum LinkKind {
  /// Safe to open in the browser.
  safe,

  /// Unknown or suspicious - shown as plain text with an (i) button.
  suspicious,
}

class LinkMatch {
  const LinkMatch({
    required this.text,
    required this.url,
    required this.kind,
    this.youtubeId,
  });

  /// Exactly as the person typed it.
  final String text;

  /// With a scheme, ready to open.
  final String url;

  final LinkKind kind;

  /// Set when this is a YouTube video link.
  final String? youtubeId;

  bool get isYouTube => youtubeId != null;
  bool get isSafe => kind == LinkKind.safe;
}

/// TLDs that are treated as real. A two-letter ending is always accepted
/// (country codes), except the free ones that spammers hand out.
const Set<String> _commonTlds = {
  'com', 'net', 'org', 'edu', 'gov', 'mil', 'int', 'info', 'biz', 'name',
  'pro', 'app', 'dev', 'io', 'co', 'me', 'tv', 'ai', 'gg', 'ly', 'be', 'gl',
  'fm', 'am', 'to', 'so', 'xyz', 'online', 'site', 'store', 'shop', 'blog',
  'news', 'live', 'link', 'club', 'mobi', 'tech', 'cloud', 'page', 'ink',
  'fun', 'world', 'today', 'life', 'media', 'studio', 'design', 'group',
  'network', 'email', 'works', 'tools', 'wiki', 'zone', 'one', 'run', 'show',
  'film', 'art', 'chat', 'games', 'video', 'watch', 'music', 'photo', 'pics',
  'social', 'space', 'website', 'digital', 'agency', 'solutions', 'services',
  'systems', 'company', 'business', 'finance', 'money', 'market', 'travel',
  'hotel', 'food', 'health', 'care', 'clinic', 'school', 'college', 'academy',
  'foundation', 'charity', 'family', 'house', 'garden', 'farm', 'pet', 'cafe',
  'bar', 'beer', 'pizza', 'coffee', 'kitchen', 'fashion', 'style', 'beauty',
  'salon', 'fitness', 'bike', 'auto', 'cars', 'taxi', 'flight', 'tours',
  'holiday', 'realty', 'rentals', 'estate', 'build', 'construction',
  'engineering', 'repair', 'cleaning', 'security', 'insurance', 'legal',
  'lawyer', 'accountant', 'tax', 'credit', 'bank', 'loans', 'capital',
  'exchange', 'trade', 'gold', 'gift', 'gifts', 'party', 'events', 'wedding',
  'tickets', 'booking', 'delivery', 'express', 'shipping', 'logistics',
  'transport', 'rent', 'lease',
};

/// Endings that are almost always spam.
const Set<String> _blockedTlds = {
  'tk', 'ml', 'ga', 'cf', 'gq', 'zip', 'mov', 'top', 'click', 'loan', 'work',
  'cam', 'rest', 'buzz', 'sbs', 'cfd', 'icu', 'quest', 'lol', 'autos', 'boats',
  'hair', 'skin', 'date', 'stream', 'download', 'racing', 'win', 'bid',
  'review', 'country', 'cricket', 'gdn', 'men', 'kim', 'vip', 'monster',
  'cyou', 'bond', 'bostik',
};

/// Link shorteners hide where the link really goes.
const Set<String> _shorteners = {
  'bit.ly', 'tinyurl.com', 't.co', 'goo.gl', 'rb.gy', 'is.gd', 'cutt.ly',
  'shorturl.at', 'ow.ly', 'buff.ly', 'adf.ly', 'rebrand.ly', 'tiny.cc',
  'lnkd.in', 'shorte.st', 'soo.gd', 'clck.ru', 'v.gd', 't.ly', 's.id', 'u.to',
  'shrtco.de', 'bl.ink', 'shorturl.com', 'bit.do', 'qps.ru', 'surl.li',
  'tr.im', 'x.co', 'cutt.us', 'clc.am', 'bitly.com',
};

const Set<String> _youtubeHosts = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'music.youtube.com',
  'youtube-nocookie.com',
  'www.youtube-nocookie.com',
};

/// Something that looks like a link: with a scheme, starting with www., or a
/// bare domain with a real ending.
final RegExp _candidate = RegExp(
  r'(?:https?:\/\/[^\s<>"]+)'
  r'|(?:www\.[^\s<>"]+)'
  r'|(?:(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}(?:\/[^\s<>"]*)?)',
);

/// Every link in a message, in the order they appear.
List<LinkMatch> findLinks(String body) {
  final out = <LinkMatch>[];
  for (final match in _candidate.allMatches(body)) {
    final link = classifyLink(match.group(0)!);
    if (link != null) out.add(link);
  }
  return out;
}

/// Turns one piece of text into a link, or null when it is not a link at all.
LinkMatch? classifyLink(String raw) {
  final text = _trimTrailing(raw);
  if (text.isEmpty) return null;

  final lower = text.toLowerCase();
  final hasScheme = lower.startsWith('http://') || lower.startsWith('https://');
  final hasWww = lower.startsWith('www.');
  final url = hasScheme ? text : 'https://$text';

  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return null;

  final host = uri.host.toLowerCase();
  final tld = host.contains('.') ? host.split('.').last : '';

  // A bare domain (no scheme, no www.) only counts as a link when its ending
  // is a real one - so "photo.jpg" or "e.g" stays plain text.
  if (!hasScheme && !hasWww && !_isRealTld(tld)) return null;

  final videoId = youtubeIdOf(uri);
  if (videoId != null) {
    return LinkMatch(
      text: text,
      url: url,
      kind: LinkKind.safe,
      youtubeId: videoId,
    );
  }

  final kind = _looksSuspicious(uri, host, tld)
      ? LinkKind.suspicious
      : LinkKind.safe;
  return LinkMatch(text: text, url: url, kind: kind);
}

/// The YouTube video id in a link, or null when it is not a YouTube link.
String? youtubeIdOf(Uri uri) {
  final host = uri.host.toLowerCase();
  if (host == 'youtu.be') {
    final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
    return _videoId(id);
  }
  if (!_youtubeHosts.contains(host)) return null;

  final segments = uri.pathSegments;
  if (segments.isNotEmpty && segments.first == 'watch') {
    return _videoId(uri.queryParameters['v'] ?? '');
  }
  if (segments.length >= 2 &&
      const {'shorts', 'embed', 'live', 'v'}.contains(segments.first)) {
    return _videoId(segments[1]);
  }
  return null;
}

String? _videoId(String raw) {
  final id = raw.trim();
  if (id.length < 6 || id.length > 20) return null;
  if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) return null;
  return id;
}

bool _isRealTld(String tld) {
  if (_blockedTlds.contains(tld)) return false;
  if (_commonTlds.contains(tld)) return true;
  return tld.length == 2 && RegExp(r'^[a-z]{2}$').hasMatch(tld);
}

bool _looksSuspicious(Uri uri, String host, String tld) {
  if (uri.scheme != 'http' && uri.scheme != 'https') return true;
  if (tld.isEmpty || !_isRealTld(tld)) return true;
  if (_blockedTlds.contains(tld)) return true;
  if (_shorteners.contains(host)) return true;
  if (host.contains('xn--')) return true;
  if (_isIpAddress(host)) return true;
  if (host.split('.').any((part) => part.isEmpty)) return true;
  return false;
}

bool _isIpAddress(String host) {
  if (host.contains(':')) return true; // IPv6
  final parts = host.split('.');
  if (parts.length != 4) return false;
  return parts.every((part) {
    final value = int.tryParse(part);
    return value != null && value >= 0 && value <= 255;
  });
}

/// Drops the punctuation that usually follows a link in a sentence.
String _trimTrailing(String raw) {
  var text = raw.trim();
  const tail = '.,;:!?)]}>\'"';
  while (text.isNotEmpty && tail.contains(text[text.length - 1])) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

// --------------------------------------------------------------- emoji --

const int _zwj = 0x200D;
const int _keycap = 0x20E3;

/// True for the code points that sit on their own (variation selectors, skin
/// tones, joiners) rather than starting a new emoji.
bool _isEmojiModifier(int rune) {
  if (rune == 0xFE0F || rune == 0xFE0E || rune == _zwj || rune == _keycap) {
    return true;
  }
  return rune >= 0x1F3FB && rune <= 0x1F3FF;
}

bool _isEmojiRune(int rune) {
  if (rune >= 0x1F000 && rune <= 0x1FAFF) return true; // faces, objects, flags
  if (rune >= 0x2600 && rune <= 0x27BF) return true; // ☀️ ❤️ ✅ ✨
  if (rune >= 0x2190 && rune <= 0x21FF) return true; // arrows
  if (rune >= 0x2300 && rune <= 0x23FF) return true; // ⌚ ⏰
  if (rune >= 0x2B00 && rune <= 0x2BFF) return true; // ⭐ ⬆️
  if (rune >= 0x3030 && rune <= 0x303D) return true;
  if (rune == 0x3297 || rune == 0x3299) return true;
  const singles = {
    0x00A9, 0x00AE, 0x203C, 0x2049, 0x2122, 0x2139, 0x24C2, 0x2934, 0x2935,
  };
  return singles.contains(rune);
}

/// How many emoji a message has when it is nothing but emoji, otherwise 0.
/// "😀" -> 1, "😀😀" -> 2, "Hi 😀" -> 0, "123" -> 0.
int emojiOnlyCount(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;

  var count = 0;
  for (final rune in trimmed.runes) {
    if (_isEmojiModifier(rune)) continue;
    if (_isEmojiRune(rune)) {
      count++;
      continue;
    }
    if (rune == 0x20 || rune == 0x0A || rune == 0x09) continue;
    return 0;
  }
  return count;
}

/// A message that is one to three emoji and nothing else - shown big.
bool isJumboEmoji(String text) {
  final count = emojiOnlyCount(text);
  return count >= 1 && count <= 3;
}
