final class Artist {
  const Artist({this.id, this.name = '', this.avatarUrl, this.isFollowed});

  final String? id;
  final String name;
  final Uri? avatarUrl;
  final bool? isFollowed;
}
