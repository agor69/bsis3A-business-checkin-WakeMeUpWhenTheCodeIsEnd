import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:geolocator/geolocator.dart';

class AddCheckInScreen extends StatefulWidget {
  const AddCheckInScreen({super.key});

  @override
  State<AddCheckInScreen> createState() => _AddCheckInScreenState();
}

class _AddCheckInScreenState extends State<AddCheckInScreen> {
  final businessCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final queueCtrl = TextEditingController();
  final patientCtrl = TextEditingController();

  File? imageFile;
  double? lat;
  double? lng;

  bool isLoading = false;

  final String createdBy = "Agor";
  final String proofLabel = "Agor-Clinic-0429";

  // 📸 PICK IMAGE
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.camera);

    if (file != null) {
      setState(() {
        imageFile = File(file.path);
      });
    }
  }

  // 📍 GET LOCATION
  Future<void> getLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    Position pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      lat = pos.latitude;
      lng = pos.longitude;
    });
  }

  // ☁️ SAVE TO FIREBASE
  Future<void> saveCheckIn() async {
    if (imageFile == null || lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Complete photo and location first")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final docRef = FirebaseFirestore.instance.collection('checkins').doc();

      final storageRef = FirebaseStorage.instance.ref().child(
        'checkins/${docRef.id}.jpg',
      );

      // upload image
      await storageRef.putFile(imageFile!);
      final photoUrl = await storageRef.getDownloadURL();

      // save firestore
      await docRef.set({
        "businessName": businessCtrl.text,
        "note": noteCtrl.text,
        "queueStatus": queueCtrl.text,
        "patientType": patientCtrl.text,
        "photoUrl": photoUrl,
        "lat": lat,
        "lng": lng,
        "createdBy": createdBy,
        "proofLabel": proofLabel,
        "createdAt": FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Check-In")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: businessCtrl,
              decoration: const InputDecoration(labelText: "Business Name"),
            ),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: "Note"),
            ),
            TextField(
              controller: queueCtrl,
              decoration: const InputDecoration(labelText: "Queue Status"),
            ),
            TextField(
              controller: patientCtrl,
              decoration: const InputDecoration(labelText: "Patient Type"),
            ),

            const SizedBox(height: 10),

            ElevatedButton(
              onPressed: pickImage,
              child: const Text("Capture / Pick Photo"),
            ),

            ElevatedButton(
              onPressed: getLocation,
              child: const Text("Get Location"),
            ),

            const SizedBox(height: 10),

            Text("Proof: $proofLabel"),
            Text("Lat: ${lat ?? '-'}"),
            Text("Lng: ${lng ?? '-'}"),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: isLoading ? null : saveCheckIn,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Text("Save Check-In"),
            ),
          ],
        ),
      ),
    );
  }
}
