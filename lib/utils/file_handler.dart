// File handler with conditional imports
import 'dart:typed_data';
import 'file_handler_stub.dart'
    if (dart.library.html) 'file_handler_web.dart'
    if (dart.library.io) 'file_handler_io.dart';

// Re-export the functions
export 'file_handler_stub.dart'
    if (dart.library.html) 'file_handler_web.dart'
    if (dart.library.io) 'file_handler_io.dart';
