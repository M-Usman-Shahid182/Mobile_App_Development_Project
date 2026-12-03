import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../utils/constants.dart';

class FoodCard extends StatelessWidget {
  final FoodItem item;
  final VoidCallback? onAdd;
  const FoodCard({super.key, required this.item, this.onAdd});

  Widget _emojiThumb() => Container(
        color: AppColors.chip,
        alignment: Alignment.center,
        child: Text(item.emoji, style: const TextStyle(fontSize: 44)),
      );

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                        ? Image.network(
                            item.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _emojiThumb(),
                          )
                        : _emojiThumb(),
                  ),
                ),
                if (item.badge != null)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: item.badge == 'Top Rated' ? Colors.orange : AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(item.badge!,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${item.restaurant} • ${item.area}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 2),
                  Text(item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.green)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('Rs. ${item.price}',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      const Icon(Icons.star, size: 14, color: AppColors.star),
                      Text(' ${item.rating}  ', style: const TextStyle(fontSize: 12)),
                      const Icon(Icons.access_time, size: 13, color: AppColors.textMuted),
                      Text(' ${item.time}', style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: onAdd,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                              color: AppColors.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.add, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
