/// The `icon` of each selector or urltest outbound, by tag.
Map<String, String> singBoxGroupIconsOf(Map<String, Object?> config) => {
  for (final section in ['outbounds', 'endpoints'])
    if (config[section] case final List items)
      for (final item in items)
        if (item case {
          'type': 'selector' || 'urltest',
          'tag': final String tag,
          'icon': final String icon,
        } when tag.isNotEmpty && icon.isNotEmpty)
          tag: icon,
};

/// [singBoxGroupIconsOf], with every outbound and endpoint `icon` removed:
/// sing-box rejects the field as unknown, so what it runs carries none.
Map<String, String> takeSingBoxGroupIcons(Map<String, Object?> config) {
  final icons = singBoxGroupIconsOf(config);
  for (final section in ['outbounds', 'endpoints']) {
    if (config[section] case final List items) {
      for (final item in items) {
        if (item is Map) item.remove('icon');
      }
    }
  }
  return icons;
}

