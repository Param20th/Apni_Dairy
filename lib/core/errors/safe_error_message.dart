import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class SafeErrorMessage {
  static const _safeValidationMessages = {
    'Image must be 5 MB or smaller.',
    'Use JPG, PNG or WebP.',
    'Use JPG, PNG, WebP or ICO.',
  };

  static String admin(Object? error, {required String fallback}) {
    if (error is FormatException &&
        _safeValidationMessages.contains(error.message)) {
      return error.message;
    }

    final status = error is FunctionException ? error.status : null;
    final code = error is PostgrestException ? error.code : null;
    if (status == 401 || code == 'PGRST301') {
      return 'Your admin session could not be verified. Sign in again.';
    }
    if (status == 403 || code == '42501') {
      return "You don't have permission to perform this action.";
    }
    if (status == 409 || code == '23505') {
      return 'This request has already been processed.';
    }
    if (status == 429) {
      return 'Too many requests. Please try again later.';
    }
    if (status != null && status >= 500) {
      return 'Something went wrong. Please try again shortly.';
    }
    return fallback;
  }
}
