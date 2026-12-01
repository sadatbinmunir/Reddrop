import 'package:flutter/material.dart';

class DonorBadgeModel {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color badgeColor;
  final bool isUnlocked;
  final String requirement;

  const DonorBadgeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.badgeColor,
    required this.isUnlocked,
    required this.requirement,
  });
}
