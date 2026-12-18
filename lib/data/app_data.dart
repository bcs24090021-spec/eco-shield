import 'package:flutter/material.dart';
import '../models/waste.dart';

List<Waste> wasteItems = [
  Waste('Plastic bottle', 'Plastic recyclable', 'Empty, rinse, and squash it before recycling.', Icons.local_drink_outlined, Color(0xFF1876B8)),
  Waste('Cardboard box', 'Paper recyclable', 'Flatten it and keep it clean and dry.', Icons.inventory_2_outlined, Color(0xFFB87832)),
  Waste('Aluminium can', 'Metal recyclable', 'Rinse it and place it loose in the recycling bin.', Icons.local_drink_outlined, Color(0xFF66727A)),
  Waste('Food waste', 'Compostable', 'Compost where possible. Do not add to dry recyclables.', Icons.restaurant_outlined, Color(0xFF54973D)),
];

List<RecyclingPoint> recyclingPoints = [
  RecyclingPoint('Tzu-Chi Recycling Centre Sibu', 'Lorong Rejang Park 14, Sibu', '3.8 km', ['Paper', 'Plastic', 'Metal'], 2.3207, 111.8183, '084349712'),
  RecyclingPoint('Rejang Park Recycling Centre', 'Lorong Rejang Park 8, Sibu', '4.1 km', ['Plastic', 'Glass', 'Metal'], 2.3187, 111.8215, 'Not listed'),
  RecyclingPoint('Recycling Centre', 'Jalan Pahlawan 7, Sibu', '1.2 km', ['Paper', 'Plastic', 'Metal'], 2.2870, 111.8300, '084349712'),
];
