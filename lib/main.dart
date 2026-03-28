import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'config.dart';

void main() async {
  await AppConfig.load();
  runApp(MyApp());
}

class FileService {
  static String get baseUrl => AppConfig.serverUrl;

  static Future<Map<String, bool>> getEntries() async
  {
    Map<String, bool> entries = {};

    final response = await http.get(Uri.parse('$baseUrl/data'));
    
    if (response.statusCode == 200) {
      //print(response.headers);
      
      List<String> lines = response.body.split('\n');
      for (var line in lines) {
        List<String> entry = line.split(',');
        if(entry.length != 1){
          entries[entry[0]] = (entry[1].toLowerCase() == 'true') ? true : false;
        }
      }
      //print('entries: $entries');
      return entries;
      
    }else{
      throw Exception("Failed to load entries with status ${response.statusCode}");
    }
  }

  static Future<void> writeEntries(Map<String, bool> shoppingList) async
  {
    List<String> customEncondedBody = [];

    for (var entry in shoppingList.entries) {
      customEncondedBody.add("${entry.key},${entry.value}");
    }

    try {
      var response = await http.post(
        Uri.parse('$baseUrl/data'),
        headers: <String, String> {
          'Content-Type' : 'text/plain'
        },
        body: customEncondedBody.join('\n'));

      if (response.statusCode == 200) {
        
        //print(response.body);
      } else {
        // Handle errors
        throw Exception('Failed with Status code: ${response.statusCode}');
      }
      
    } catch (error) {
      //print('Post Error: $error');
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        title: 'Pantry Manager',
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange)),
        home: MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {

  int selectedPage = 0;

  void updateSelectedPage(int index)
  {
    setState(() {
      selectedPage = index;
    });
  }

  @override
  Widget build(BuildContext context) {


    List<Widget> page = [
      DefaultPage(onButtonPressed: updateSelectedPage),
      Center(child: Text('Recipes')),
      PantryPage(),
      EntriesPage(),
    ];

    return LayoutBuilder(builder: (context, constraints) {
        return Scaffold(
          body: Container(
              width: double.infinity,
              height: double.infinity,
              color: Theme.of(context).colorScheme.primaryContainer,
              child: page[selectedPage],
            ),
          floatingActionButton: (selectedPage == 0) ? null :  FloatingActionButton.small(
            onPressed: () {
              setState(() {
                selectedPage = 0;
              });
            },
            backgroundColor: Colors.white,
            child: Icon(Icons.home),
          ),
        );
      }
    );
  }
}

class DefaultPage extends StatelessWidget {
  final void Function(int) onButtonPressed;

  const DefaultPage({super.key, required this.onButtonPressed});

  @override
  Widget build(BuildContext context){
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 300,
          child: Image.asset('assets/images/title.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
        
        SizedBox(height: 50),
        
        SizedBox(
          width: double.infinity,
          height: 75,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ElevatedButton(
              //   style: ElevatedButton.styleFrom(
              //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              //     backgroundColor: Colors.white,
              //     overlayColor: Colors.transparent
              //   ),
              //   onPressed: (){ onButtonPressed(1); },
              //   child: Image.asset('assets/images/receitas.png',
              //     filterQuality: FilterQuality.high,
              //   ),
              // ),

              SizedBox(width: 25,),

              // ElevatedButton(
              //   style: ElevatedButton.styleFrom(
              //     shape: RoundedRectangleBorder(
              //       borderRadius: BorderRadius.circular(10),
              //     ),
              //     backgroundColor: Colors.white,
              //     overlayColor: Colors.transparent
              //   ),
              //   onPressed: (){
              //     onButtonPressed(2);
              //   },
              //   child: Image.asset('assets/images/despensa.png',
              //     filterQuality: FilterQuality.high,
              //   ),
              // ),
            ],
          ),
        ),

        SizedBox(height: 25,),
        
        SizedBox(
          width: double.infinity,
          height: 75,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: Colors.white,
                  overlayColor: Colors.transparent
                ),
                onPressed: (){
                  onButtonPressed(3);
                }, 
                child: Image.asset('assets/images/list.png',
                  filterQuality: FilterQuality.high,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}

class EntriesPage extends StatefulWidget {
  const EntriesPage({super.key});

  @override
  State<EntriesPage> createState() => _EntriesPageState();
}

class _EntriesPageState extends State<EntriesPage>
{
  late Future<Map<String, bool>> _serverEntries;
  Map<String, bool> shoppingList = {};
  Timer? debounce;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _serverEntries = FileService.getEntries().then((entries) {
      shoppingList = entries;
      return entries;
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    debounce?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    // Skip if a write is pending to avoid overwriting local changes
    if (debounce?.isActive == true) return;
    try {
      final entries = await FileService.getEntries();
      if (mounted) {
        setState(() {
          shoppingList = entries;
        });
      }
    } catch (_) {
      // Silently ignore poll failures
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista'),
        actions: [
          ElevatedButton.icon(
            label: const Text('New Entry'),
            icon: Icon(Icons.add),
            onPressed: () async {
              final result = await _showTextInputDialog(context);
              if ((result != null && result.isNotEmpty)) {
                if (!shoppingList.containsKey(result)) {
                  setState(() {
                    shoppingList[result] = false;
                  });
                
                }else{
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text("Artigo já existe"),
                      duration: const Duration(milliseconds: 1500),
                      width: 150,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, bool>>(
        future: _serverEntries,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No entries found.'));
          }

          return ListView.builder(
            itemCount: shoppingList.length,
            itemBuilder: (context, index) {
              return Dismissible(
                background: Container(color: const Color.fromARGB(255, 168, 90, 84)),
                key: ValueKey<String>(shoppingList.keys.elementAt(index)),
                onDismissed: (DismissDirection direction){
                  setState(() {
                    shoppingList.remove(shoppingList.keys.elementAt(index));
                  });
                  makeHttpRequest();
                },
                child: ListTile(
                  leading: Checkbox(
                    checkColor: Colors.white,
                    value: shoppingList.values.elementAt(index),
                    onChanged: (bool? value) {
                      shoppingList[shoppingList.keys.elementAt(index)] = value!;
                      rearrangeEntries();
                      setState(() {/* Update Shopping List */});
                      makeHttpRequest();
                    },
                  ),
                  title: Text(
                    shoppingList.keys.elementAt(index),
                    style: (shoppingList.values.elementAt(index)) ? TextStyle(decoration: TextDecoration.lineThrough) : null,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void makeHttpRequest()
  {
    /* Wait half a second to not flood the server with unnecessary requests */
    debounce?.cancel();
    debounce = Timer(
      Duration(milliseconds: 500),
      (){FileService.writeEntries(shoppingList);}
    );
  }

  /* Rearrange entries so that the checked ones are always last */
  void rearrangeEntries()
  {
    bool clearMapEntries = true;
    List<String> keysToRearrange = [];

    for (var entry in shoppingList.entries) {
      if(entry.value){
        keysToRearrange.add(entry.key);
      
      }else{
        clearMapEntries = false;
      }
    }

    /* If all entries are checked, notify listeners and clear the map */
    if (clearMapEntries) 
    {
      
      shoppingList.clear();
    }else
    {
      for (var key in keysToRearrange) 
      {
        var tempEntryValue = shoppingList.remove(key);
        if (tempEntryValue != null) 
        {
          shoppingList[key] = tempEntryValue;
        }
      }
    }
  }

  Future<String?> _showTextInputDialog(BuildContext context) async
  {
    final TextEditingController controller = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Novo item'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Type something here...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop(controller.text.trim().toLowerCase());
              },
            ),
          ],
        );
      },
    );
  }
}

class PantryPage extends StatefulWidget {
  const PantryPage({super.key});

  @override
  State<PantryPage> createState() => _PantryPageState();
}

class _PantryPageState extends State<PantryPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pantry')),
      body: const Center(child: Text('Pantry page')),
    );
  }
}