import 'continue_watching_model.dart';
import 'trending_content_model.dart';

class HomeContentModel {
  final List<ContinueWatchingModel> continueWatching;
  final List<TrendingContentModel> trendingContent;

  HomeContentModel({
    required this.continueWatching,
    required this.trendingContent,
  });

  factory HomeContentModel.fromJson(Map<String, dynamic> json) {
    return HomeContentModel(
      continueWatching: (json['continueWatching'] as List<dynamic>?)
              ?.map((e) => ContinueWatchingModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      trendingContent: (json['trendingContent'] as List<dynamic>?)
              ?.map((e) => TrendingContentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'continueWatching': continueWatching.map((e) => e.toJson()).toList(),
      'trendingContent': trendingContent.map((e) => e.toJson()).toList(),
    };
  }
}
