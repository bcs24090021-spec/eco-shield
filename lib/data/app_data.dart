import 'package:flutter/material.dart';

import '../models/waste.dart';

const defaultWasteItems = <Waste>[
  Waste(
    'Plastic bottle',
    'Plastic recyclable',
    'Empty, rinse, and squash it before recycling.',
    Icons.local_drink_outlined,
    Color(0xFF1876B8),
  ),
  Waste(
    'Cardboard box',
    'Paper recyclable',
    'Flatten it and keep it clean and dry.',
    Icons.inventory_2_outlined,
    Color(0xFFB87832),
  ),
  Waste(
    'Aluminium can',
    'Metal recyclable',
    'Rinse it and place it loose in the recycling bin.',
    Icons.local_drink_outlined,
    Color(0xFF66727A),
  ),
  Waste(
    'Food waste',
    'Compostable',
    'Compost where possible. Do not add to dry recyclables.',
    Icons.restaurant_outlined,
    Color(0xFF54973D),
  ),
];

List<Waste> wasteItems = defaultWasteItems;

// The three Sibu recycling listings selected for the app.
const defaultRecyclingPoints = <RecyclingPoint>[
  RecyclingPoint(
    'Tzu-Chi Recycling Centre Sibu',
    'Lot 1605, Lorong Rejang Park 14, 96000 Sibu',
    [],
    2.3086417,
    111.8383962,
    '084-349 712',
    operatorMapUrl: 'https://maps.app.goo.gl/Hc1BCDAKH2WyNAys9',
    googlePlaceId: 'ChIJ2U4yzpZ_9zERJdb36bfMTao',
  ),
  RecyclingPoint(
    'Rejang Park Recycling Centre',
    '14, Lor Rejang Park 8, 96000 Sibu',
    [],
    2.3076321,
    111.8369302,
    'Not listed',
    operatorMapUrl: 'https://www.google.com/maps/search/?api=1&query=Rejang+Park+Recycling+Centre%2C+Sibu&query_place_id=ChIJu7XA0DB_9zERN4ED7NVjwjE',
    googlePlaceId: 'ChIJu7XA0DB_9zERN4ED7NVjwjE',
  ),
  RecyclingPoint(
    'Recycling Centre',
    'Jalan Pahlawan 7, 96000 Sibu',
    [],
    2.3049929,
    111.8506601,
    '084-349 712',
    operatorMapUrl: 'https://maps.app.goo.gl/YF1buEajBwYhm4A3A',
    googlePlaceId: 'ChIJD1KqzwR_9zER36J271bjKDs',
  ),
];

List<RecyclingPoint> recyclingPoints = defaultRecyclingPoints;
