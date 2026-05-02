import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MoType {
  static TextStyle display(double size, {FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: weight,
        height: 1.2,
        letterSpacing: -0.3,
      );

  static TextStyle ui(double size, {FontWeight weight = FontWeight.w500}) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        height: 1.45,
      );

  static TextStyle mono(double size, {FontWeight weight = FontWeight.w500}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size,
        fontWeight: weight,
      );
}
