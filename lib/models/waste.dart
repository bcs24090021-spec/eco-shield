import 'package:flutter/material.dart';

class Waste {
  const Waste(this.name, this.category, this.tip, this.icon, this.color);
  final String name;
  final String category;
  final String tip;
  final IconData icon;
  final Color color;
}

class RecyclingPoint {
  const RecyclingPoint(
    this.name,
    this.address,
    this.accepts,
    this.latitude,
    this.longitude,
    this.phoneNumber, {
    this.operatorMapUrl,
    this.googlePlaceId,
  });
  final String name;
  final String address;
  final List<String> accepts;
  final double latitude;
  final double longitude;
  final String phoneNumber;
  final String? operatorMapUrl;
  final String? googlePlaceId;
}

class Submission {
  Submission(
    this.item,
    this.status,
    this.note,
    this.reviewed, {
    this.imagePath,
    DateTime? submittedAt,
    required this.id,
    required this.canReportRecycling,
    this.recycledOn,
  }) : submittedAt = submittedAt ?? DateTime.now();

  final String id;
  final String item;
  final String status;
  final String note;
  final bool reviewed;
  final String? imagePath;
  final DateTime submittedAt;
  final bool canReportRecycling;
  final String? recycledOn;
}
