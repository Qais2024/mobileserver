import 'package:flutter/material.dart';
import 'package:serverm/screen.dart';
void main()async{
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    MaterialApp(
      home: Screen(),
      debugShowCheckedModeBanner: false,
    ),);
}
