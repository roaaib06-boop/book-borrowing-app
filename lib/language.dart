import 'package:flutter/material.dart';

final nightMode = ValueNotifier<bool>(false);
final english = ValueNotifier<bool>(false);
String t(String arabic, String translation) =>
    english.value ? translation : arabic;
TextDirection get readingDirection =>
    english.value ? TextDirection.ltr : TextDirection.rtl;
