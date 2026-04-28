import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'add_checkin_screen.dart';

class LogListScreen extends StatelessWidget {
  const LogListScreen({super.key});

  Future<void> deleteCheckIn(String docId, String photoUrl) async {
    try {
      // delete image in storage
      if (photoUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(photoUrl).delete();
      }

      // delete firestore doc
      await FirebaseFirestore.instance
          .collection('checkins')
          .doc(docId)
          .delete();
    } catch (e) {
      print("Delete error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Check-In Logs")),

      // ➕ ADD BUTTON
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCheckInScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),

      // 📡 FIRESTORE STREAM
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('checkins')
            .orderBy('createdAt', descending: true)
            .snapshots(),

        builder: (context, snapshot) {
          // ❌ ERROR STATE
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // ⏳ LOADING
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          // 🟡 EMPTY STATE
          if (docs.isEmpty) {
            return const Center(child: Text("No check-ins yet"));
          }

          // ✅ LIST
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index];

              return Card(
                child: ListTile(
                  title: Text(data['businessName'] ?? ''),

                  subtitle: Text(
                    "${data['note'] ?? ''}\n"
                    "${data['createdAt']?.toDate() ?? ''}",
                  ),

                  isThreeLine: true,

                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      deleteCheckIn(data.id, data['photoUrl'] ?? '');
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
