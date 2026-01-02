List<String> generateKeywords(String text) {
  final words = text.toLowerCase().split(' ');
  final keywords = <String>{};

  for (var word in words) {
    for (var i = 1; i <= word.length; i++) {
      keywords.add(word.substring(0, i)); // e.g. "p", "ph", "pho"
    }
  }

  return keywords.toList();
}
