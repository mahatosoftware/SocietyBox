import 'package:go_router/go_router.dart';
import 'package:societybox/features/amenity_booking/presentation/amenity_booking_screen.dart';

List<GoRoute> amenityBookingRoutes() => [
      GoRoute(
        path: '/modules/amenities',
        builder: (context, state) => const AmenityBookingScreen(),
      ),
    ];
