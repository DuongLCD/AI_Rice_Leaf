import 'package:shelf_router/shelf_router.dart';
import '../controllers/weather_controller.dart';

Router weatherRouter(WeatherController controller) {
  final router = Router();

  router.get('/', controller.getWeather);

  return router;
}
