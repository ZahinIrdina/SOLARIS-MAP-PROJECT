
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/exam.dart';
import 'examination_details_view.dart';

const kAssignedExamMaroon = Color(0xFF990000);

class AssignedExaminationsView extends StatelessWidget {
  const AssignedExaminationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: kAssignedExamMaroon,
        foregroundColor: Colors.white,
        title: const Text(
          'My Assigned Examinations',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: uid == null
          ? const Center(
              child: Text('Please log in to continue.'),
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('exams')
                  .where(
                    'invigilatorIds',
                    arrayContains: uid,
                  )
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: kAssignedExamMaroon,
                    ),
                  );
                }

                if (snapshot.hasError) {
                  debugPrint(
                    'ASSIGNED EXAM ERROR: ${snapshot.error}',
                  );

                  return const Center(
                    child: Text(
                      'Unable to load assigned examinations.',
                    ),
                  );
                }

                final documents = snapshot.data?.docs ?? [];

                if (documents.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event_busy,
                            size: 55,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 14),
                          Text(
                            'No Assigned Examinations',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'You currently have no examinations '
                            'assigned to you.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final exams = documents
                    .map((doc) => Exam.fromDoc(doc))
                    .toList();

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: exams.length,
                  itemBuilder: (context, index) {
                    final exam = exams[index];

                    return Card(
                      color: Colors.white,
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: const CircleAvatar(
                          backgroundColor: kAssignedExamMaroon,
                          child: Icon(
                            Icons.menu_book,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          exam.courseCode,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            exam.courseName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: kAssignedExamMaroon,
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ExaminationDetailsView(
                                examId: exam.id,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
