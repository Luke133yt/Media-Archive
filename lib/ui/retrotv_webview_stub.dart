import 'package:flutter/material.dart';

bool get integratedBrowserSupported => false;

Widget buildIntegratedBrowser(String url, {Key? key}) =>
    const Center(child: Text('Browser integrato non disponibile su web.'));
