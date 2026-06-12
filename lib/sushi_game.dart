import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// 双人同屏对战：游戏采用左右分屏布局，非常适合两位玩家同时点击屏幕操作。
// 强制横屏体验：启动时自动锁定为横向显示，适应桌面放置的场景。
// 动态配方系统：支持多种寿司配方（三文鱼寿司、玉子烧寿司、三文鱼卷、玉子烧卷），自动随机生成订单。
// 紧张倒计时：45秒全局倒计时，最后10秒倒计时文字变红，增加紧迫感！
// 触屏友好设计：食材按键巨大，完全为快速触屏盲按设计。

// Ingredients
const String rice = '🍚';
const String seaweed = '⬛';
const String salmon = '🐟';
const String egg = '🥚';

// Recipes
class Recipe {
  final String name;
  final String icon;
  final List<String> ingredients;

  const Recipe(this.name, this.icon, this.ingredients);
}

const List<Recipe> recipes = [
  Recipe('Salmon Nigiri', '🍣', [rice, salmon]),
  Recipe('Tamago Nigiri', '🍣', [rice, egg]), 
  Recipe('Salmon Roll', '🍙', [rice, seaweed, salmon]),
  Recipe('Egg Roll', '🍙', [rice, seaweed, egg]),
];

class SushiGameScreen extends StatefulWidget {
  const SushiGameScreen({super.key});

  @override
  State<SushiGameScreen> createState() => _SushiGameScreenState();
}

class _SushiGameScreenState extends State<SushiGameScreen> {
  int _timeLeft = 45;
  Timer? _timer;
  bool _isPlaying = false;
  
  int _p1Score = 0;
  int _p2Score = 0;
  
  late Recipe _p1Order;
  late Recipe _p2Order;
  
  final List<String> _p1Inputs = [];
  final List<String> _p2Inputs = [];

  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _resetGame();
  }

  void _resetGame() {
    setState(() {
      _timeLeft = 45;
      _p1Score = 0;
      _p2Score = 0;
      _p1Inputs.clear();
      _p2Inputs.clear();
      _p1Order = _getRandomRecipe();
      _p2Order = _getRandomRecipe();
      _isPlaying = true;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
        });
      } else {
        _timer?.cancel();
        setState(() {
          _isPlaying = false;
        });
        _showGameOver();
      }
    });
  }

  Recipe _getRandomRecipe() {
    return recipes[_random.nextInt(recipes.length)];
  }

  void _handleInput(int playerIndex, String ingredient) {
    if (!_isPlaying) return;

    setState(() {
      if (playerIndex == 1) {
        _p1Inputs.add(ingredient);
        _checkOrder(1);
      } else {
        _p2Inputs.add(ingredient);
        _checkOrder(2);
      }
    });
  }

  void _checkOrder(int playerIndex) {
    List<String> inputs = playerIndex == 1 ? _p1Inputs : _p2Inputs;
    Recipe target = playerIndex == 1 ? _p1Order : _p2Order;

    // Check if current inputs match the prefix of target ingredients
    bool isValidPrefix = true;
    for (int i = 0; i < inputs.length; i++) {
      if (i >= target.ingredients.length || inputs[i] != target.ingredients[i]) {
        isValidPrefix = false;
        break;
      }
    }

    if (!isValidPrefix) {
      // Wrong input, clear
      inputs.clear();
    } else if (inputs.length == target.ingredients.length) {
      // Correct!
      inputs.clear();
      if (playerIndex == 1) {
        _p1Score++;
        _p1Order = _getRandomRecipe();
      } else {
        _p2Score++;
        _p2Order = _getRandomRecipe();
      }
    }
  }

  void _showGameOver() {
    String winnerText = '';
    if (_p1Score > _p2Score) {
      winnerText = 'Player 1 (Red) Wins!';
    } else if (_p2Score > _p1Score) {
      winnerText = 'Player 2 (Blue) Wins!';
    } else {
      winnerText = 'It\'s a Tie!';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Time\'s Up!', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          content: Text('$winnerText\n\nP1 Score: $_p1Score\nP2 Score: $_p2Score', style: const TextStyle(fontSize: 24)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetGame();
              },
              child: const Text('Restart', style: TextStyle(fontSize: 24)),
            ),
          ],
        );
      }
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Row(
              children: [
                // Player 1 Area
                Expanded(
                  child: Container(
                    color: Colors.red.withValues(alpha: 0.1),
                    child: _buildPlayerArea(1, _p1Score, _p1Order, _p1Inputs, Colors.redAccent),
                  ),
                ),
                // Divider
                Container(width: 4, color: Colors.white24),
                // Player 2 Area
                Expanded(
                  child: Container(
                    color: Colors.blue.withValues(alpha: 0.1),
                    child: _buildPlayerArea(2, _p2Score, _p2Order, _p2Inputs, Colors.blueAccent),
                  ),
                ),
              ],
            ),
            // Global Timer
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24, width: 2),
                ),
                child: Text(
                  '$_timeLeft s',
                  style: TextStyle(
                    fontSize: 36, 
                    fontWeight: FontWeight.bold, 
                    color: _timeLeft <= 10 ? Colors.redAccent : Colors.white
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerArea(int playerIndex, int score, Recipe order, List<String> inputs, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Score
          Text('Score: $score', style: TextStyle(fontSize: 32, color: accentColor, fontWeight: FontWeight.bold)),
          
          // Order Display
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accentColor.withValues(alpha: 0.5), width: 2),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(order.icon, style: const TextStyle(fontSize: 48)),
                    const SizedBox(width: 10),
                    Text(order.name, style: const TextStyle(fontSize: 24, color: Colors.white70)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: order.ingredients.map((ing) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Text(ing, style: const TextStyle(fontSize: 40)),
                  )).toList(),
                ),
              ],
            ),
          ),

          // Inputs
          Container(
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: inputs.isEmpty 
                  ? [const Text('Tap ingredients below', style: TextStyle(color: Colors.white38, fontSize: 16))]
                  : inputs.map((ing) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(ing, style: const TextStyle(fontSize: 40)),
                    )).toList(),
            ),
          ),

          // Buttons
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Make buttons large and touch-friendly
                  return GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: (constraints.maxWidth / 2) / (constraints.maxHeight / 2),
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildIngredientButton(playerIndex, rice, accentColor),
                      _buildIngredientButton(playerIndex, seaweed, accentColor),
                      _buildIngredientButton(playerIndex, salmon, accentColor),
                      _buildIngredientButton(playerIndex, egg, accentColor),
                    ],
                  );
                }
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientButton(int playerIndex, String ingredient, Color accentColor) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white12,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(color: accentColor.withValues(alpha: 0.3), width: 2),
      ),
      onPressed: () => _handleInput(playerIndex, ingredient),
      child: Text(ingredient, style: const TextStyle(fontSize: 60)),
    );
  }
}
