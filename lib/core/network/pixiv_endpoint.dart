enum PixivEndpoint {
  recommended('/v1/illust/recommended'),
  latest('/v1/illust/new'),
  trendingTags('/v1/trending-tags/illust'),
  ranking('/v1/illust/ranking'),
  search('/v1/search/illust'),
  following('/v2/illust/follow'),
  bookmarks('/v1/user/bookmarks/illust'),
  bookmarkDetail('/v2/illust/bookmark/detail'),
  bookmarkTags('/v1/user/bookmark-tags/illust'),
  artistWorks('/v1/user/illusts'),
  related('/v2/illust/related'),
  detail('/v1/illust/detail'),
  artistDetail('/v1/user/detail'),
  recommendedArtists('/v1/user/recommended'),
  searchArtists('/v1/search/user'),
  followingArtists('/v1/user/following'),
  followers('/v1/user/follower'),
  myPixiv('/v1/user/mypixiv'),
  addFollow('/v1/user/follow/add', method: 'POST'),
  removeFollow('/v1/user/follow/delete', method: 'POST'),
  addBookmark('/v2/illust/bookmark/add', method: 'POST'),
  removeBookmark('/v1/illust/bookmark/delete', method: 'POST');

  const PixivEndpoint(this.path, {this.method = 'GET'});

  final String path;
  final String method;
}
