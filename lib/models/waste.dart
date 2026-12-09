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
  const RecyclingPoint(this.name, this.address, this.distance, this.accepts, this.latitude, this.longitude, this.phoneNumber);
  final String name;
  final String address;
  final String distance;
  final List<String> accepts;
  final double latitude;
  final double longitude;
  final String phoneNumber;
}

class Submission {
  Submission(this.item, this.status, this.note, this.reviewed, {this.imagePath, DateTime? submittedAt}) : submittedAt = submittedAt ?? DateTime.now();
  final String item;
  final String status;
  final String note;
  final bool reviewed;
  final String? imagePath;
  final DateTime submittedAt;
}
