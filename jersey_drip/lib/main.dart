import 'package:flutter/material.dart';

void main() {
  runApp(const MaterialApp(home: JerseyPreview()));
}

class JerseyPreview extends StatefulWidget {
  const JerseyPreview({super.key});

  @override
  State<JerseyPreview> createState() => _JerseyPreviewState();
}

class _JerseyPreviewState extends State<JerseyPreview> {
  Color jerseyColor = Colors.white;
  bool isShowingFront = true;
  String playerName = "YOUR NAME";

  void changeColor(Color newColor) {
    setState(() {
      jerseyColor = newColor;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEEEEE),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SizedBox(
                width: 400, 
                child: Stack(
                  alignment: Alignment.center, 
                  children: [
                    // Base Layer
                    Image.asset(
                      isShowingFront ? 'assets/images/base_layer1.png' : 'assets/images/base_layer2.png',
                      color: jerseyColor,
                      colorBlendMode: BlendMode.srcIn,
                    ),
                    Image.asset(
                      isShowingFront ? 'assets/images/shadow_layer1.png' : 'assets/images/shadow_layer2.png',
                    ),
                    
                    if (!isShowingFront)
                      Positioned(
                        top: 110, 
                        left: -40,
                        right: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              playerName.toUpperCase(),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                                color: jerseyColor == Colors.black ? Colors.white : Colors.black,
                              ),
                            ),
                            Text(
                              "10",
                              style: TextStyle(
                                fontSize: 65,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                                color: jerseyColor == Colors.black ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (isShowingFront)
                      Positioned(
                        top: 140,
                        left: -35,
                        right: 0,
                        child: Icon(
                          Icons.star, 
                          size: 40, 
                          color: jerseyColor == Colors.black ? Colors.white70 : Colors.black45
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 10),
            child: TextField(
              decoration: const InputDecoration(
                labelText: "ENTER NAME",
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (value) {
                setState(() {
                  playerName = value.isEmpty ? "YOUR NAME" : value;
                });
              },
            ),
          ),

          ElevatedButton.icon(
            onPressed: () => setState(() => isShowingFront = !isShowingFront),
            icon: const Icon(Icons.flip_camera_android),
            label: Text(isShowingFront ? "Switch to Back" : "Switch to Front"),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                colorButton(Colors.red),
                colorButton(Colors.blue),
                colorButton(Colors.green),
                colorButton(Colors.yellow),
                colorButton(Colors.black),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget colorButton(Color color) {
    return GestureDetector(
      onTap: () => changeColor(color),
      child: CircleAvatar(
        backgroundColor: color,
        radius: 25,
        child: jerseyColor == color ? const Icon(Icons.check, color: Colors.white) : null,
      ),
    );
  }
}
