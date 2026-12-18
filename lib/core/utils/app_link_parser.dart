String? tableIdFromAppLink(Uri uri) {
  final scheme = uri.scheme.toLowerCase();
  final isCustomMenuLink = scheme == 'myapp' && uri.host == 'menu';
  final isHttpsMenuLink =
      scheme == 'https' &&
      (uri.host == 'menu' || uri.pathSegments.contains('menu'));
  if (!isCustomMenuLink && !isHttpsMenuLink) return null;

  final tableId = uri.queryParameters['table']?.trim();
  return tableId == null || tableId.isEmpty ? null : tableId;
}
