import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

class NotificationProvider extends ChangeNotifier{
  Map<String,String> messageMap = {};
  Future<void> onMessage(Map<String,String> remoteMessage) async{
    messageMap = remoteMessage;
    notifyListeners();
  }
}