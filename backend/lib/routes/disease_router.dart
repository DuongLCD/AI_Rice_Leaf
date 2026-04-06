import 'package:backend/middlewares/auth_middleware.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../controllers/disease_controller.dart';
import '../controllers/schedule_controller.dart';

Router diseaseRouter(
  DiseaseController controller,
  ScheduleController scheduleController,
  String jwtSecret,
) {
  final router = Router();

  // ── Disease records (giữ nguyên) ─────────────────────────────
  router.get('/field/<fieldId>', controller.getByField);
  router.post('/', controller.create);
  router.post(
    '/weather-risk',
    authMiddleware(jwtSecret)(controller.predictWeatherRisk),
  );
  router.get(
    '/history',
    authMiddleware(jwtSecret)(controller.getDiseaseHistory),
  );
  router.get(
    '/risk-history',
    authMiddleware(jwtSecret)(controller.getRiskHistory),
  );
  router.patch('/<id>/status', controller.updateStatus);
  router.post('/advice', controller.getDiseaseAdvice);
  router.get('/relapse-check', controller.checkRelapse);
  router.get('/trend', controller.checkTrend);
  router.get('/summary', controller.getFieldSummary);

  // ── Schedule routes ──────────────────────────────────────────
  router.post(
    '/schedules',
    authMiddleware(jwtSecret)(scheduleController.create),
  );

  router.get(
    '/schedules/disease/<diseaseRecordId>',
    (Request req, String diseaseRecordId) =>
        authMiddleware(jwtSecret)(
          (Request r) => scheduleController.getByDiseaseRecord(r, diseaseRecordId),
        )(req),
  );

  router.get(
    '/schedules/<id>',
    (Request req, String id) =>
        authMiddleware(jwtSecret)(
          (Request r) => scheduleController.getById(r, id),
        )(req),
  );

  return router;
}