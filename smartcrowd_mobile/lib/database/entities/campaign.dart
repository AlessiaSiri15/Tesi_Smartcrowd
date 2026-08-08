import "package:floor/floor.dart";

@entity
class Campaign {
  @primaryKey
  final String id;

  final String campaignIDMW;
  final String title;
  final String description;
  final String campaignType;
  final String? question;
  final String? geojson;
  final int? buffer;
  final String begin;
  final String end;
  final String timeToComplete;
  final int totalJobs;

  Campaign({
    required this.id,
    required this.campaignIDMW,
    required this.title,
    required this.description,
    required this.campaignType,
    this.question,
    this.geojson,
    this.buffer,
    required this.begin,
    required this.end,
    required this.timeToComplete,
    required this.totalJobs,
  });
}