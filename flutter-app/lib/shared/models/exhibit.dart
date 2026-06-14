class ArAsset {
  final String id;
  final String exhibitId;
  final String assetType;
  final String s3Key;
  final String? cdnUrl;
  final int?    fileSize;
  final String? format;
  final int?    durationSec;

  const ArAsset({
    required this.id, required this.exhibitId, required this.assetType,
    required this.s3Key, this.cdnUrl, this.fileSize, this.format, this.durationSec,
  });

  factory ArAsset.fromJson(Map<String, dynamic> j) => ArAsset(
    id:          j['id']          as String,
    exhibitId:   j['exhibitId']   as String,
    assetType:   j['assetType']   as String,
    s3Key:       j['s3Key']       as String,
    cdnUrl:      j['cdnUrl']      as String?,
    fileSize:    j['fileSize']    as int?,
    format:      j['format']      as String?,
    durationSec: j['durationSec'] as int?,
  );
}

class ExhibitContent {
  final String id;
  final String exhibitId;
  final String languageCode;
  final String title;
  final String description;
  final String? audioUrl;
  final String? transcript;
  final String? signLanguageUrl;

  const ExhibitContent({
    required this.id, required this.exhibitId, required this.languageCode,
    required this.title, required this.description,
    this.audioUrl, this.transcript, this.signLanguageUrl,
  });

  factory ExhibitContent.fromJson(Map<String, dynamic> j) => ExhibitContent(
    id:             j['id']             as String,
    exhibitId:      j['exhibitId']      as String,
    languageCode:   j['languageCode']   as String,
    title:          j['title']          as String,
    description:    j['description']    as String,
    audioUrl:       j['audioUrl']       as String?,
    transcript:     j['transcript']     as String?,
    signLanguageUrl:j['signLanguageUrl']as String?,
  );
}

class Exhibit {
  final String id;
  final String name;
  final String galleryId;
  final String museumId;
  final String? era;
  final String? category;
  final bool    isFeatured;
  final bool    isPublished;
  final String? audioUrl;
  final double? avgRating;
  final int     viewCount;
  final List<String> tags;
  final ExhibitContent? localizedContent;
  final List<ArAsset>   arAssets;

  const Exhibit({
    required this.id, required this.name,
    required this.galleryId, required this.museumId,
    this.era, this.category,
    this.isFeatured  = false,
    this.isPublished = false,
    this.audioUrl, this.avgRating,
    this.viewCount   = 0,
    this.tags        = const [],
    this.localizedContent,
    this.arAssets    = const [],
  });

  String get displayTitle   => localizedContent?.title       ?? name;
  String get displayDesc    => localizedContent?.description ?? '';
  String? get narrationUrl  => localizedContent?.audioUrl    ?? audioUrl;

  ArAsset? get primaryModel => arAssets
    .where((a) => a.assetType == 'model_primary')
    .fold<ArAsset?>(null, (_, a) => a);

  factory Exhibit.fromJson(Map<String, dynamic> j) {
    final contentJson = j['localizedContent'] as Map<String, dynamic>?;
    final assetsJson  = (j['arAssets'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Exhibit(
      id:               j['id']          as String,
      name:             j['name']        as String,
      galleryId:        j['galleryId']   as String,
      museumId:         j['museumId']    as String,
      era:              j['era']         as String?,
      category:         j['category']   as String?,
      isFeatured:       j['isFeatured']  as bool?   ?? false,
      isPublished:      j['isPublished'] as bool?   ?? false,
      audioUrl:         j['audioUrl']   as String?,
      avgRating:        (j['avgRating'] as num?)?.toDouble(),
      viewCount:        j['viewCount']  as int?    ?? 0,
      tags:             (j['tags'] as List?)?.cast<String>() ?? [],
      localizedContent: contentJson != null ? ExhibitContent.fromJson(contentJson) : null,
      arAssets:         assetsJson.map(ArAsset.fromJson).toList(),
    );
  }
}
