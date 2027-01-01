import 'package:flutter/material.dart';

class IconMapper {
  static IconData getIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'morning':
      case 'sun':
      case '☀️':
        return Icons.wb_sunny_rounded;
      case 'afternoon':
      case 'cloud':
      case '⛅':
        return Icons.cloud_rounded;
      case 'evening':
      case 'moon':
      case 'bedtime':
      case 'sleep':
      case '🌙':
      case '😴':
      case '💤':
        return Icons.bedtime_rounded;
      case 'work':
      case 'business':
      case '💼':
        return Icons.work_rounded;
      case 'personal':
      case 'home':
      case '🏠':
        return Icons.home_rounded;
      case 'urgent':
      case 'fire':
      case '🔥':
        return Icons.local_fire_department_rounded;
      case 'food':
      case 'restaurant':
      case '🍔':
        return Icons.restaurant_rounded;
      case 'transport':
      case 'car':
      case '🚗':
        return Icons.directions_car_rounded;
      case 'shopping':
      case 'cart':
      case '🛍️':
        return Icons.shopping_cart_rounded;
      case 'salary':
      case 'money':
      case 'cash':
      case '💵':
      case '💰':
        return Icons.attach_money_rounded;
      case 'bonus':
      case 'gift':
      case 'party':
      case '🎉':
        return Icons.card_giftcard_rounded;
      case 'all':
      case 'target':
      case '🎯':
        return Icons.track_changes_rounded;
      case 'star':
      case '🌟':
        return Icons.star_rounded;
      case 'shield':
      case '🛡️':
        return Icons.shield_rounded;
      case 'crown':
      case '👑':
        return Icons.workspace_premium_rounded;
      case 'trophy':
      case '🏆':
        return Icons.emoji_events_rounded;
      case 'check':
      case '✅':
        return Icons.check_circle_rounded;
      case 'pin':
      case 'note':
      case '📌':
      case '📝':
        return Icons.push_pin_rounded;
      case 'list':
      case '📋':
        return Icons.list_alt_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}
