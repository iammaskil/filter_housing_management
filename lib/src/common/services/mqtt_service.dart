// ignore_for_file: avoid_print
// import 'package:mqtt_client/mqtt_client.dart';
// import 'package:mqtt_client/mqtt_server_client.dart';
// import 'dart:convert';

// class MqttService {
//   late MqttServerClient client;
//   bool isConnected = false;

//   // HiveMQ Configuration (replace with yours)
//   static const String BROKER = '5c7f22f99c7f4b3ab81f843afcd67122.s1.eu.hivemq.cloud';
//   static const int PORT = 8883;
//   static const String USERNAME = 'FILTER';
//   static const String PASSWORD = 'Filter123';
//   static const String TOPIC_PANIC = 'panic/event';

//   Future<bool> connect() async {
//     client = MqttServerClient(BROKER, 'flutter_app_${DateTime.now().millisecondsSinceEpoch}');
//     client.port = PORT;
//     client.secure = true;
//     client.logging(on: false);

//     client.onConnected = () {
//       print('MQTT connected to HiveMQ');
//       isConnected = true;
//     };
//     client.onDisconnected = () {
//       print('MQTT disconnected');
//       isConnected = false;
//     };

//     final connMessage = MqttConnectMessage()
//         .withClientIdentifier('flutter_app')
//         .keepAliveFor(60)
//         .withWillQos(MqttQos.atLeastOnce);
//     client.connectionMessage = connMessage;

//     try {
//       await client.connect(USERNAME, PASSWORD);
//       return isConnected;
//     } catch (e) {
//       print('MQTT connection failed: $e');
//       return false;
//     }
//   }

//   Future<void> publishPanic(Map<String, dynamic> panicData) async {
//     if (!isConnected) await connect();
//     final builder = MqttClientPayloadBuilder();
//     builder.addString(jsonEncode(panicData));
//     client.publishMessage(TOPIC_PANIC, MqttQos.atLeastOnce, builder.payload!);
//     print('Panic published to MQTT: ${panicData['panicId']}');
//   }

//   void disconnect() {
//     client.disconnect();
//     isConnected = false;
//   }
// }