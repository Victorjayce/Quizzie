class TopicModel{
  final String id;
  final String name;
  final int activeQuestionCount;

  TopicModel({required this.id, required this.name, required this.activeQuestionCount});

  factory TopicModel.fromJson(Map<String, dynamic> j) => TopicModel(
        id: j['id'] as String,
        name: j['name'] as String,
        activeQuestionCount: j['activeQuestionCount'] as int? ?? 0,
      );

  TopicModel copyWith({String? name, int? activeQuestionCount}) => TopicModel(
        id: id,
        name: name ?? this.name,
        activeQuestionCount: activeQuestionCount ?? this.activeQuestionCount,
      );
}
