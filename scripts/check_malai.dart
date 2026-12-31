import '../daayakattai_app/lib/daayakattai_engine.dart';

void main() {
  for (int i = 15; i <= 25; i++) {
    print('Index $i: ${Board.coordinateAt(i)}, isMalai: ${Board.isMalai(Board.coordinateAt(i))}');
  }
  print('Index 20: ${Board.coordinateAt(20)}, isMalai: ${Board.isMalai(Board.coordinateAt(20))}');
}
