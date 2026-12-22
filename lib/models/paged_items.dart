class PagedItems<T> {
  
  final List<T> items;
  final String? pageToken;

  const PagedItems({
    required this.items,
    this.pageToken,
  });

}