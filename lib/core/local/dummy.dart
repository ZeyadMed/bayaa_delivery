// import 'package:hive_flutter/hive_flutter.dart';
// import 'package:truest_flutter/core/enum/user_role.dart';
// import 'package:truest_flutter/core/model/user_model.dart';
// import 'package:truest_flutter/features/categories/model/category_model.dart';
// import 'package:truest_flutter/features/parent/exams/data/models/parent_exam_degree_model.dart';
// import 'package:truest_flutter/features/parent/home/data/models/son/son_data_model.dart';
// import 'package:truest_flutter/features/parent/reports/data/models/parent_reports_model.dart';
// import 'package:truest_flutter/features/student/home/data/models/alemny_teachers/alemny_teachers_model.dart';
// import 'package:truest_flutter/features/student/home/data/models/all_teachers_model_v2/all_teachers_model_v2.dart';
// import 'package:truest_flutter/features/student/home/data/models/raiting_model/raiting_model_v2.dart';
// import 'package:truest_flutter/features/student/home/data/models/teacher_details_model/teacher_details_model.dart';
// import 'package:truest_flutter/features/student/home/data/models/teacher_profile_lessons_v2_model/teacher_profile_lessons_v2_model.dart';
// import 'package:truest_flutter/features/student/lessons/data/models/feature_of_lesson_model/feacher_of_lesson_model.dart';
// import 'package:truest_flutter/features/student/lessons/data/models/file_of_lesson_model/file_of_lesson_model.dart';
// import 'package:truest_flutter/features/student/lessons/data/models/lessons_model/lessons_model.dart';
// import 'package:truest_flutter/features/student/lessons/data/models/show_all_lessons_for_student_model/show_all_lessons_for_student_model.dart';
// import 'package:truest_flutter/features/student/lessons/data/models/student_lesson_details/student_lesson_details_model.dart';
// import 'package:truest_flutter/features/teacher/exams/presentation/manager/model/exams_with_answers_model.dart';
// import 'package:truest_flutter/features/teacher/notes/manager/model/file_model/file_model.dart';
// import 'package:truest_flutter/features/teacher/quistion_and_answer/models/answer_model_v2.dart';
// import 'package:truest_flutter/features/teacher/quistion_and_answer/models/question_and_answer_model.dart';
// import 'package:truest_flutter/features/teacher/reports/model/report_detals/report_details_model.dart';
// import 'package:truest_flutter/features/teacher/reports/model/student_report_model.dart';
// import '../../../features/classes/model/classes_model.dart';
// import '../../../features/grades/model/grades_model.dart';
// import '../../../features/notifications/data/models/notification_model_v2.dart';
// import '../../../features/profile/data/model/notification_model.dart';
// import '../../../features/student/dates/model/attachments/attachment_model.dart';
// import '../../../features/student/dates/model/date_model.dart';
// import '../../../features/student/exams/data/models/show_history_exams_model/show_history_exams_model.dart';
// import '../../../features/student/exams/data/models/subject_exam_model/subject_exam_model.dart';
// import '../../../features/student/lessons/data/models/rate_model.dart';
// import '../../../features/student/teachers/model/teacher_model.dart';
// import '../../../features/subjects/model/subject_model.dart';
// import '../../../features/teacher/exams/presentation/manager/model/answers/answer model.dart';
// import '../../../features/teacher/exams/presentation/manager/model/exam_model.dart';
// import '../../../features/teacher/exams/presentation/manager/model/question_bank/question_bank_model.dart';
// import '../../../features/teacher/exams/presentation/manager/model/show_students_by_exam_model/show_students_by_exam_model.dart';
// import '../../../features/teacher/exams/presentation/manager/model/teacher_view_quizes/teacher_view_quizes_model.dart';
// import '../../../features/teacher/notes/manager/model/note_model.dart';
// import '../../../features/teacher/students/model/student_model.dart';
//
// import '../../helpers/logger.dart';
//
// part "user_cache_interface.dart";
// part "paginated_cache_interface.dart";
// part "token_cache_interface.dart";
// part "subjects_cache_interface.dart";
// part "grades_cache_interface.dart";
// part "classes_cache_interface.dart";
// part "children_cache_interface.dart";
//
// class HiveServiceImpl
//     implements
//         IUserCache,
//         ITokenCache,
//         IChildrenCache
// {
// // ---------------------- Boxes ----------------------
//   static const String userBoxName = 'user_box';
//   static const String tokenBoxName = 'token_box';
//   static const String subjectsBoxName = 'subjects_box';
//   static const String gradesBoxName = 'grades_box';
//   static const String classesBoxName = 'classes_box';
//   static const String childrenBoxName = 'children_box';
//
// // ----------------------- Keys ----------------------
//   static const String currentUserKey = 'current_user';
//   static const String accessTokenKey = 'access_token';
//   static const String subjectsKey = 'subjects';
//   static const String gradesKey = 'grades';
//   static const String classesKey = 'classes';
//   static const String childernKey = 'children';
//
//   static Box<UserModel>? _userBox;
//   static Box<String>? _tokenBox;
//   static Box? _subjectsBox;
//   static Box? _gradesBox;
//   static Box? _classesBox;
//   static Box<SonDataModel>? _childernBox;
//   // static Box? _currentChildernBox;
//
//   HiveServiceImpl._();
//
//   static final HiveServiceImpl instance = HiveServiceImpl._();
//
//   static Future<void> init() async {
//     await Hive.initFlutter();
//     Hive.registerAdapter(NotificationModelAdapter());
//     Hive.registerAdapter(DatesModelAdapter());
//     Hive.registerAdapter(TeacherModelAdapter());
//     Hive.registerAdapter(GradesModelAdapter());
//     Hive.registerAdapter(ClassesModelAdapter());
//     Hive.registerAdapter(CategoryModelAdapter());
//     Hive.registerAdapter(SubjectModelAdapter());
//     Hive.registerAdapter(AttachmentModelAdapter());
//     Hive.registerAdapter(StudentModelAdapter());
//     Hive.registerAdapter(ExamModelAdapter());
//     // Hive.registerAdapter(QuestionModelAdapter());
//     Hive.registerAdapter(AnswerModelAdapter());
//     Hive.registerAdapter(ExamAndAnswerModelAdapter());
//     Hive.registerAdapter(ExamAnswerAdapter());
//     Hive.registerAdapter(AnswerAdapter());
//     Hive.registerAdapter(QuestionAdapter());
//     Hive.registerAdapter(NoteModelAdapter());
//     Hive.registerAdapter(UserModelAdapter());
//     Hive.registerAdapter(UserRoleAdapter());
//     Hive.registerAdapter(QuestionAndAnswerModelAdapter());
//     Hive.registerAdapter(AnswerModelV2Adapter());
//     Hive.registerAdapter(QuestionModelAdapter());
//     Hive.registerAdapter(AnswersModelAdapter());
//     Hive.registerAdapter(StudentReportModelAdapter());
//     Hive.registerAdapter(ReportDetailsModelAdapter());
//     Hive.registerAdapter(AlemnyTeachersModelAdapter());
//     Hive.registerAdapter(AllTeachersModelV2Adapter());
//     Hive.registerAdapter(TeacherDetailsModelAdapter());
//     Hive.registerAdapter(RaitingModelV2Adapter());
//     Hive.registerAdapter(TeacherProfileLessonsV2ModelAdapter());
//     Hive.registerAdapter(TeacherViewExamsModelAdapter());
//     Hive.registerAdapter(FeacherOfLessonModelAdapter());
//     Hive.registerAdapter(FileOfLessonModelAdapter());
//     Hive.registerAdapter(StudentLessonDetailsModelAdapter());
//     Hive.registerAdapter(ShowAllLessonsForStudentModelAdapter());
//     Hive.registerAdapter(SubjectExamModelAdapter());
//     Hive.registerAdapter(LessonsModelAdapter());
//     Hive.registerAdapter(ShowHistoryExamsModelAdapter());
//     Hive.registerAdapter(ParentReportsModelAdapter());
//     Hive.registerAdapter(FileModelAdapter());
//     Hive.registerAdapter(SonDataModelAdapter());
//     Hive.registerAdapter(ParentExamDegreeModelAdapter());
//     Hive.registerAdapter(ShowStudentsByExamModelAdapter());
//     Hive.registerAdapter(RateModelAdapter());
//     Hive.registerAdapter(NotificationModelV2Adapter());
//
//     _userBox = await Hive.openBox<UserModel>(userBoxName);
//     _tokenBox = await Hive.openBox<String>(tokenBoxName);
//     _subjectsBox = await Hive.openBox(subjectsBoxName);
//     _gradesBox = await Hive.openBox(gradesBoxName);
//     _classesBox = await Hive.openBox(classesBoxName);
//     _childernBox = await Hive.openBox(childrenBoxName);
//   }
//
// // ---------------------- User ----------------------
//   @override
//   Future<void> cacheUserModel(UserModel user) async {
//     await _userBox?.put(currentUserKey, user);
//   }
//
//   @override
//   UserModel? getCachedUserModel() {
//     final user = _userBox?.get(currentUserKey);
//     if (user != null) {
//       // loggerVerbose('User fields: ${user.toJson()}'); // Make sure toJson() exists
//     }
//     return user;
//   }
//
//   @override
//   Future<void> updateCachedUserModel(UserModel user) async {
//     final currentUser = _userBox?.get(currentUserKey);
//
//     if (currentUser == null) {
//       await _userBox?.put(currentUserKey, user);
//       return;
//     }
//
//     UserModel updatedUser;
//     updatedUser = currentUser;
//     await _userBox?.put(currentUserKey, updatedUser);
//
//     // Debug log
//     logger('Updated user in cache: ${updatedUser.toJson()}');
//   }
//
//   @override
//   Future<void> clearUserModel() async {
//     await _userBox?.delete(currentUserKey);
//   }
//
//   // ---------------------- Token ----------------------
//   @override
//   Future<void> saveAccessToken(String token) async {
//     await _tokenBox?.put(accessTokenKey, token);
//   }
//
//   @override
//   String? getAccessToken() {
//     return _tokenBox?.get(accessTokenKey);
//   }
//
//   @override
//   Future<void> clearAccessToken() async {
//     await _tokenBox?.delete(accessTokenKey);
//   }
//
//
// // ------------------- Paginated Cache ---------------------
//   Future<void> _cachePage<T>(List<T> items, {required String cacheKey}) async {
//     final box = await Hive.openBox<T>(cacheKey);
//     await box.putAll(items.asMap());
//   }
//
// // Generic retrieval method
//   Future<List<T>> _getCachedPage<T>({required String cacheKey}) async {
//     final box = await Hive.openBox<T>(cacheKey);
//     return box.values.toList();
//   }
//
// // Generic clear method
//   Future<void> _clearCachedPage<T>({required String cacheKey}) async {
//     final box = await Hive.openBox<T>(cacheKey);
//     await box.clear();
//   }
//
// // ------------------ Childern --------------------
//
//   @override
//   Future<void> cacheChild(SonDataModel son,
//       {required String cacheKey}) async {
//     await _childernBox?.put(childernKey ,son);
//   }
//
//   @override
//   SonDataModel? getCachedChild()  {
//     final children = _childernBox?.get(childernKey);
//     if (children == null) {
//       return null;
//     }
//     return children;
//   }
//   @override
//   Future<void> updateCachedChild(SonDataModel son,
//       {required String cacheKey}) async {
//     final children = _childernBox?.get(childernKey);
//     if (children != null) {
//       await _childernBox?.put(childernKey, son);
//     }
//   }
//
//   @override
//   Future<void> clearCachedChildren({required String cacheKey}) async {
//     _childernBox?.clear();
//   }
//
//   // @override
//   // Future<void> saveSelectedChild(
//   //     {required SonDataModel son, required String cacheKey}) async {
//   //   await _currentChildernBox?.put(cacheKey, son);
//   // }
//
//   // @override
//   // Future<SonDataModel> getSelectedChild({required String cacheKey}) async {
//   //   final son = _currentChildernBox?.get(cacheKey);
//   //   if (son == null) {
//   //     return SonDataModel.empty();
//   //   }
//   //   return son;
//   // }
//
//   // @override
//   // Future<void> updateCachedChildren(List<SonDataModel> items,
//   //     {required String cacheKey}) async {
//   //   await _childernBox?.put(childernKey, items);
//   // }
//
// // ------------------ Generic ---------------------
//   static Future<Box<E>> openBox<E>(String boxName) async {
//     if (Hive.isBoxOpen(boxName)) return Hive.box<E>(boxName);
//     return await Hive.openBox<E>(boxName);
//   }
//
//   static Future<void> put<E>(String boxName, dynamic key, E value) async {
//     final box = await openBox<E>(boxName);
//     await box.put(key, value);
//   }
//
//   static Future<E?> get<E>(String boxName, dynamic key) async {
//     final box = await openBox<E>(boxName);
//     return box.get(key);
//   }
//
//   static Future<void> delete<E>(String boxName, dynamic key) async {
//     final box = await openBox<E>(boxName);
//     await box.delete(key);
//   }
//
//   static Future<void> clearBox<E>(String boxName) async {
//     final box = await openBox<E>(boxName);
//     await box.clear();
//   }
//
//   static Future<void> closeBox<E>(String boxName) async {
//     final box = Hive.box<E>(boxName);
//     await box.close();
//   }
//
//   Future<void> clearAll() async {
//     await _userBox?.clear();
//     await _tokenBox?.clear();
//     await _subjectsBox?.clear();
//     await _gradesBox?.clear();
//     await _classesBox?.clear();
//     await _childernBox?.clear();
//   }
// }