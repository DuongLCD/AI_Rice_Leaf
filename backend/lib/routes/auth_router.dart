import 'package:shelf_router/shelf_router.dart';
import '../controllers/auth_controller.dart';
import '../middlewares/auth_middleware.dart';

Router authRouter(AuthController controller, String jwtSecret){
    final router = Router();

  router.get('/me', authMiddleware(jwtSecret)(controller.me));
  router.post('/login', controller.login);
  router.post('/register/request-otp', controller.requestRegisterOtp);
  router.post('/register/verify', controller.verifyRegister);
  router.post('/forgot/request-otp', controller.requestForgotOtp);
  router.post('/forgot/reset', controller.resetPassword);
  return router;
}
