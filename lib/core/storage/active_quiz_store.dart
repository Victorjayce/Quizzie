import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../data/models/quiz.dart';

class ActiveQuizStore {
  static const _key='active_quiz_session';
  final FlutterSecureStorage _store;
  ActiveQuizStore([FlutterSecureStorage? store]):_store=store??const FlutterSecureStorage();
  Future<void> save(String classroomId,QuizModel quiz) async => _store.write(key:_key,value:jsonEncode({'classroomId':classroomId,'quiz':{'id':quiz.id,'title':quiz.title,'status':'Live','type':quiz.type,'timeLimitSeconds':quiz.timeLimitSeconds,'questionCount':quiz.questionCount,'scheduledAt':quiz.scheduledAt.toIso8601String()}}));
  Future<Map<String,dynamic>?> read() async {final s=await _store.read(key:_key);if(s==null)return null;try{return Map<String,dynamic>.from(jsonDecode(s) as Map);}catch(_){await clear();return null;}}
  Future<void> clear()=>_store.delete(key:_key);
  QuizModel quizFrom(Map<String,dynamic> value)=>QuizModel.fromJson(Map<String,dynamic>.from(value['quiz'] as Map));
}
