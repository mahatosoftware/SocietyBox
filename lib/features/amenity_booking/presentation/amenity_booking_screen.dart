import 'package:flutter/material.dart';
import 'package:societybox/core/authorization/permissions.dart';
import 'package:societybox/core/shared_engines/widgets/shared_booking_module_view.dart';
import 'package:societybox/features/module_registry/domain/module_definition.dart';

class AmenityBookingScreen extends StatelessWidget {
  const AmenityBookingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SharedBookingModuleView(
      moduleId: ModuleIds.amenityBooking,
      title: 'Amenity Booking',
      emptyIcon: Icons.event_available_rounded,
      categories: [
        'Clubhouse',
        'Party Hall',
        'Guest Room',
        'Badminton Court',
        'Tennis Court',
        'Swimming Pool',
        'Gym',
        'Yoga Room',
        'Co-working Space',
      ],
      managePermission: AppPermissions.amenityManage,
      bookActionLabel: 'Book Slot',
    );
  }
}
