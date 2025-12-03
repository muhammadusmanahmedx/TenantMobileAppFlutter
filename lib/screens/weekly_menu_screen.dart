import 'package:flutter/material.dart';
import '../models/mess_menu.dart';
import '../services/data_cache_service.dart';

class WeeklyMenuScreen extends StatefulWidget {
  const WeeklyMenuScreen({super.key});

  @override
  State<WeeklyMenuScreen> createState() => _WeeklyMenuScreenState();
}

class _WeeklyMenuScreenState extends State<WeeklyMenuScreen> {
  final DataCacheService _cache = DataCacheService();

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    if (!_cache.isMessMenuLoaded) {
      await _cache.fetchMessMenu();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: true,
        title: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.network(
                'https://res.cloudinary.com/dshjm6hcx/image/upload/v1759626645/images-removebg-preview_1_diabat.png',
                height: 40,
              ),
            ),
            Align(
              alignment: Alignment.center,
              child: const Padding(
                padding: EdgeInsets.only(top: 8.0),
                child: Text(
                  'Weekly Menu',
                  style: TextStyle(
                    color: Color(0xff003d5c),
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: !_cache.isMessMenuLoaded
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xff003d5c)),
            )
          : _cache.weeklyMenu.isEmpty
              ? const Center(
                  child: Text(
                    'No menu available',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: _cache.weeklyMenu
                        .map((menu) => _buildDayCard(menu))
                        .toList(),
                  ),
                ),
    );
  }

  Widget _buildDayCard(MessMenu menu) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xff003d5c), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xff003d5c),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
              ),
            ),
            child: Text(
              menu.day.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // Meals
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMealSection(
                  'BREAKFAST',
                  menu.breakfast,
                  menu.breakfastTime,
                  Icons.free_breakfast,
                ),
                const Divider(height: 24, thickness: 1),
                _buildMealSection(
                  'LUNCH',
                  menu.lunch,
                  menu.lunchTime,
                  Icons.lunch_dining,
                ),
                const Divider(height: 24, thickness: 1),
                _buildMealSection(
                  'DINNER',
                  menu.dinner,
                  menu.dinnerTime,
                  Icons.dinner_dining,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMealSection(
    String mealName,
    String items,
    String time,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xff003d5c), size: 20),
            const SizedBox(width: 8),
            Text(
              mealName,
              style: const TextStyle(
                color: Color(0xff003d5c),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xff003d5c).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                time,
                style: const TextStyle(
                  color: Color(0xff003d5c),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          items,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
