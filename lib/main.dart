import 'dart:ui';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drive-Thru Track Performance Test',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D1117), // 模拟 Vue 项目的深色背景
      ),
      home: const TrackSimulationScreen(),
    );
  }
}

class TrackSimulationScreen extends StatefulWidget {
  const TrackSimulationScreen({super.key});

  @override
  State<TrackSimulationScreen> createState() => _TrackSimulationScreenState();
}

class _TrackSimulationScreenState extends State<TrackSimulationScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _carCount = 15; // 默认 15 辆车，可以在界面上无限增加

  @override
  void initState() {
    super.initState();
    // 持续的动画循环驱动引擎
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15), // 跑完一整圈耗时 15 秒
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addCars() {
    setState(() {
      _carCount += 10;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('性能压测 - 当前同屏车辆: $_carCount'),
        backgroundColor: Colors.black45,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle),
            color: Colors.greenAccent,
            onPressed: _addCars,
            tooltip: '增加 10 辆车',
          ),
        ],
      ),
      body: Stack(
        children: [
          // 核心绘制层，使用 AnimatedBuilder 绑定动画控制器
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: TrackPainter(
                    animationValue: _controller.value,
                    carCount: _carCount,
                  ),
                );
              },
            ),
          ),
          // 压测提示说明
          const Positioned(
            bottom: 30,
            left: 30,
            child: Text(
              '请使用 Flutter Profile 模式 (flutter run --profile) 部署到真机查看真实 FPS。\n'
              '点击右上角 (+) 疯狂增加车辆数量，测试低端板子的 GPU 极限。',
              style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class TrackPainter extends CustomPainter {
  final double animationValue;
  final int carCount;

  TrackPainter({required this.animationValue, required this.carCount});

  @override
  void paint(Canvas canvas, Size size) {
    // 如果没有尺寸（比如第一帧还没 layout），直接跳过
    if (size.width <= 0 || size.height <= 0) return;

    // ==========================================
    // 1. 绘制车道轨道 (响应式计算，防止小屏幕爆屏)
    // ==========================================
    final path = Path();
    final double paddingX = size.width * 0.15; // 左右边距占 15%
    final double paddingY = size.height * 0.2; // 顶部边距占 20%
    final double curve = size.width * 0.2;     // 转弯半径占 20%
    
    // 画一个倒 U 型的大跑道
    path.moveTo(paddingX, size.height + 50); 
    path.lineTo(paddingX, paddingY + curve); 
    path.quadraticBezierTo(paddingX, paddingY, paddingX + curve, paddingY); 
    path.lineTo(size.width - paddingX - curve, paddingY); 
    path.quadraticBezierTo(size.width - paddingX, paddingY, size.width - paddingX, paddingY + curve); 
    path.lineTo(size.width - paddingX, size.height + 50); 

    // 画路面实体
    final double roadStrokeWidth = size.width * 0.12; // 路宽也响应式
    final roadPaint = Paint()
      ..color = const Color(0xFF2A2E35) 
      ..style = PaintingStyle.stroke
      ..strokeWidth = roadStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, roadPaint);

    // ==========================================
    // 2. 绘制路面中心虚线
    // ==========================================
    final centerLinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final metricsIterator = path.computeMetrics().iterator;
    if (!metricsIterator.moveNext()) return;
    final pathMetric = metricsIterator.current;
    final double totalLength = pathMetric.length;

    double distance = 0.0;
    bool draw = true;
    while (distance < totalLength) {
      double length = 24.0; 
      if (distance + length > totalLength) {
        length = totalLength - distance;
      }
      if (draw) {
        canvas.drawPath(pathMetric.extractPath(distance, distance + length), centerLinePaint);
      }
      distance += length;
      draw = !draw; 
    }

    // ==========================================
    // 3. 绘制移动的车流
    // ==========================================
    for (int i = 0; i < carCount; i++) {
      double progress = (animationValue + (i / carCount)) % 1.0;
      double distanceOnPath = progress * totalLength;

      Tangent? tangent = pathMetric.getTangentForOffset(distanceOnPath);
      if (tangent != null) {
        _drawCar(canvas, tangent.position, tangent.angle, i, size.width);
      }
    }
  }

  void _drawCar(Canvas canvas, Offset position, double angle, int index, double screenWidth) {
    // ===== 绘制车身 (会随轨道旋转) =====
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angle); // 自动跟随曲线旋转车身

    final double carScale = screenWidth / 1920.0; // 假设基准宽度 1920
    final double carLength = 70.0 * (carScale > 0.5 ? carScale : 0.5);
    final double carWidth = 36.0 * (carScale > 0.5 ? carScale : 0.5);
    final RRect carRRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: carLength, height: carWidth),
      const Radius.circular(8.0),
    );

    // 根据 index 赋予不同颜色，模拟 Vue 里面的 toneColor
    final Color carColor = index % 3 == 0
        ? const Color(0xFF00FF2A) // 绿色
        : (index % 3 == 1 ? const Color(0xFFFFB13D) : const Color(0xFFFF4040)); // 橙色, 红色

    // 画车身阴影
    canvas.drawRRect(
      carRRect.shift(const Offset(0, 8)), // 向下偏移模拟高度
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );

    // 画车体
    final carPaint = Paint()..color = carColor;
    canvas.drawRRect(carRRect, carPaint);

    // 画前后挡风玻璃
    final windowPaint = Paint()..color = Colors.black.withValues(alpha: 0.65);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(carLength * 0.17, 0), width: carLength * 0.2, height: carWidth - 8),
        const Radius.circular(3.0),
      ),
      windowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-carLength * 0.25, 0), width: carLength * 0.1, height: carWidth - 8),
        const Radius.circular(2.0),
      ),
      windowPaint,
    );

    canvas.restore(); // 恢复画布状态，防止文字跟着车身旋转

    // ===== 绘制悬浮标签 (保持永远正立) =====
    _drawFloatingLabel(canvas, position, index, carColor, carScale);
  }

  void _drawFloatingLabel(Canvas canvas, Offset carPosition, int index, Color toneColor, double scale) {
    final double safeScale = scale > 0.5 ? scale : 0.5;
    // 文字气泡相对于车辆中心向上偏移
    final Offset labelPosition = carPosition + Offset(0, -42 * safeScale);

    // 画一个微小的深色药丸背景
    final Paint pillPaint = Paint()..color = Colors.black.withValues(alpha: 0.85);
    final Rect pillRect = Rect.fromCenter(center: labelPosition, width: 70 * safeScale, height: 20 * safeScale);
    canvas.drawRRect(RRect.fromRectAndRadius(pillRect, Radius.circular(10 * safeScale)), pillPaint);

    // 画 TTL 文字
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'TTL 0${index % 5}:${(index * 17) % 60}'.padRight(5, '0'),
        style: TextStyle(
          color: toneColor == const Color(0xFF00FF2A) ? Colors.white : toneColor,
          fontSize: 11 * safeScale,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    
    // 居中对齐文字
    textPainter.paint(
      canvas,
      labelPosition - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  // 避免过度重绘：只在动画值或车辆总数变化时才重绘
  @override
  bool shouldRepaint(covariant TrackPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue || oldDelegate.carCount != carCount;
  }
}
