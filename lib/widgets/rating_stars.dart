import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  final Color color;

  const RatingStars({
    super.key,
    required this.rating,
    this.size = 18,
    this.color = Colors.amber,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        IconData icon;
        if (index < rating.floor()) {
          icon = Icons.star_rounded;
        } else if (index < rating && (rating - index) >= 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, color: color, size: size);
      }),
    );
  }
}

class DriverRatingWidget extends StatefulWidget {
  final String driverId;
  const DriverRatingWidget({super.key, required this.driverId});

  @override
  State<DriverRatingWidget> createState() => _DriverRatingWidgetState();
}

class _DriverRatingWidgetState extends State<DriverRatingWidget> {
  double _avgRating = 0.0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _fetchRating();
  }

  Future<void> _fetchRating() async {
    try {
      final res = await Supabase.instance.client
          .from('reviews')
          .select('rating')
          .eq('driver_id', widget.driverId);
      
      if ((res as List).isNotEmpty) {
        final list = res as List;
        double sum = 0;
        for (var item in list) {
          sum += (item['rating'] as num).toDouble();
        }
        if (mounted) {
          setState(() {
            _avgRating = sum / list.length;
            _count = list.length;
          });
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingStars(rating: _avgRating, size: 16),
        if (_count > 0) ...[
          const SizedBox(width: 4),
          Text('($_count)', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]
      ],
    );
  }
}
