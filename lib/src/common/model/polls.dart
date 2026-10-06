// ignore_for_file: public_member_api_docs, sort_constructors_first

class Poll {
  String id;
  String question;
  List<PollOption> options;
  List<String> usersVotedId;
  List<String> usersViewed;
  String endDate;
  String createdAt;
  String estateId;
  String? imageUrl;

  Poll({
    required this.usersVotedId,
    required this.createdAt,
    required this.usersViewed,
    required this.id,
    required this.question,
    required this.estateId,
    required this.options,
    required this.imageUrl,
    required this.endDate,
  });

  Poll copyWith({
    String? id,
    String? question,
    List<String>? usersViewed,
    List<PollOption>? options,
    List<String>? usersVotedId,
    String? endDate,
    String? imageUrl,
    String? createdAt,
    String? estateId,
  }) {
    return Poll(
        usersViewed: usersViewed ?? this.usersViewed,
        usersVotedId: usersVotedId ?? this.usersVotedId,
        estateId: estateId ?? this.estateId,
        createdAt: createdAt ?? this.createdAt,
        id: id ?? this.id,
        question: question ?? this.question,
        options: options ?? this.options,
        imageUrl: imageUrl ?? this.imageUrl,
        endDate: endDate ?? this.endDate);
  }

  // Create a factory constructor to deserialize data from Firestore
  factory Poll.fromMap(Map<String, dynamic> data) {
    List<PollOption> options = [];

    List<String> userVotedIds = [];

    List<String> usersViewed = [];

    if (data['users_voted_id'] != null) {
      for (var item in data['users_voted_id']) {
        userVotedIds.add(item);
      }
    }
    if (data['users_viewed'] != null) {
      for (var item in data['users_viewed']) {
        usersViewed.add(item);
      }
    }

    if (data['options'] != null) {
      for (var entry in data['options'].entries) {
        options.add(PollOption(
          text: entry.value['text'],
          votes: entry.value['votes'],
          voters: entry.value['voters'] != null
              ? List<String>.from(entry.value['voters'])
              : [],
        ));
      }
    }

    return Poll(
      usersViewed: usersViewed,
      usersVotedId: userVotedIds,
      estateId: data['estate_id'],
      createdAt: data['created_at'],
      endDate: data['end_date'],
      id: data['id'],
      question: data['question'],
      options: options,
      imageUrl: data['image_url'],
    );
  }


  Map<String, dynamic> toMap() {
    Map<String, dynamic> optionsMap = {};
    for (var option in options) {
      optionsMap[option.text] = {
        'text': option.text,
        'votes': option.votes,
        'voters': option.voters,
      };
    }

    return {
      'users_viewed': usersViewed,
      'users_voted_id': usersVotedId,
      'id': id,
      'created_at': createdAt,
      'end_date': endDate,
      'question': question,
      'options': optionsMap,
      'image_url': imageUrl,
      'estate_id': estateId,
    };
  }

  @override
  String toString() {
    return 'PollModel(id: $id, question: $question, options: $options, imageUrl: $imageUrl)';
  }

  int totalVotes() {
    return options.fold(0, (sum, option) => sum + option.votes);
  }
}

class PollOption {
  String text;
  int votes;
  List<String> voters;

  PollOption({
    required this.text,
    required this.votes,
    this.voters = const [],
  });

  @override
  String toString() {
    return 'PollOption( text:$text, votes:$votes, voters:$voters)';
  }
}

