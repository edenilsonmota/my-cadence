import 'package:flutter/material.dart';

/// O ícone do Google Agenda, desenhado aqui (as cores são as do Google, iguais
/// nos dois temas), para a pessoa reconhecer de onde vêm os eventos.
class GoogleCalendarIcon extends StatelessWidget {
  const GoogleCalendarIcon({this.size = 24, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _Painter()),
  );
}

class _Painter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _darkBlue = Color(0xFF1967D2);
  static const _green = Color(0xFF34A853);
  static const _darkGreen = Color(0xFF188038);
  static const _yellow = Color(0xFFFBBC04);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 200)
      ..clipRRect(RRect.fromLTRBR(0, 0, 200, 200, const Radius.circular(16)));
    void rect(double l, double t, double r, double b, Color color) =>
        canvas.drawRect(Rect.fromLTRB(l, t, r, b), Paint()..color = color);
    rect(47, 47, 153, 153, Colors.white);
    rect(0, 0, 153, 47, _blue);
    rect(0, 0, 47, 153, _blue);
    rect(153, 0, 200, 47, _darkBlue);
    rect(153, 47, 200, 153, _yellow);
    rect(47, 153, 153, 200, _green);
    rect(0, 153, 47, 200, _darkGreen);
    canvas.drawPath(
      Path()
        ..moveTo(153, 153)
        ..lineTo(200, 153)
        ..lineTo(153, 200)
        ..close(),
      Paint()..color = _red,
    );
    final text = TextPainter(
      text: const TextSpan(
        text: '31',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 78,
          fontWeight: FontWeight.w600,
          color: _blue,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(100 - text.width / 2, 100 - text.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter old) => false;
}
