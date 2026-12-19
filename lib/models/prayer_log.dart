class ScriptureVerse {
  final String category;
  final String reference;
  final Map<String, String> texts; // KJV, AMP, ESV, TPT

  const ScriptureVerse({
    required this.category,
    required this.reference,
    required this.texts,
  });

  static List<ScriptureVerse> getSection8Bank() {
    return const [
      // Morning Strength
      ScriptureVerse(
        category: 'Morning Strength',
        reference: 'Lamentations 3:22–23',
        texts: {
          'KJV': 'It is of the Lord\'s mercies that we are not consumed, because his compassions fail not. They are new every morning: great is thy faithfulness.',
          'AMP': 'It is because of the Lord’s lovingkindnesses that we are not consumed, Because His [tender] compassions never fail. They are new every morning; Great and beyond measure is Your faithfulness.',
          'ESV': 'The steadfast love of the Lord never ceases; his mercies never come to an end; they are new every morning; great is your faithfulness.',
          'TPT': 'The Lord’s love never ends; his mercies never stop. They are new every morning; great is your faithfulness.',
        },
      ),
      ScriptureVerse(
        category: 'Morning Strength',
        reference: 'Psalm 143:8',
        texts: {
          'KJV': 'Cause me to hear thy lovingkindness in the morning; for in thee do I trust: cause me to know the way wherein I should walk; for I lift up my soul unto thee.',
          'AMP': 'Let me hear Your lovingkindness in the morning, For I trust in You; Teach me the way in which I should walk; For I lift up my soul to You.',
          'ESV': 'Let me hear in the morning of your steadfast love, for in you I trust. Make me know the way I should go, for to you I lift up my soul.',
          'TPT': 'Let the morning bring me word of your unfailing love, for I have put my trust in you. Show me the way I should go, for to you I entrust my life.',
        },
      ),
      
      // Purity & Resisting Temptation
      ScriptureVerse(
        category: 'Purity & Resisting Temptation',
        reference: '1 Corinthians 10:13',
        texts: {
          'KJV': 'There hath no temptation taken you but such as is common to man: but God is faithful, who will not suffer you to be tempted above that ye are able; but will with the temptation also make a way to escape, that ye may be able to bear it.',
          'AMP': 'No temptation [regardless of its source] has overtaken or enticed you that is not common to human experience. God is faithful, He will provide the way of escape also, so that you will be able to endure it.',
          'ESV': 'No temptation has overtaken you that is not common to man. God is faithful, and he will not let you be tempted beyond your ability, but with the temptation he will also provide the way of escape.',
          'TPT': 'We all experience times of testing, which is normal for every human being. But God will be faithful to you. He will screen and filter the severity, nature, and timing of every test.',
        },
      ),
      ScriptureVerse(
        category: 'Purity & Resisting Temptation',
        reference: '2 Timothy 2:22',
        texts: {
          'KJV': 'Flee also youthful lusts: but follow righteousness, faith, charity, peace, with them that call on the Lord out of a pure heart.',
          'AMP': 'Run away from youthful lusts—pursue righteousness, faith, love, and peace with those [believers] who call on the Lord out of a pure heart.',
          'ESV': 'So flee youthful passions and pursue righteousness, faith, love, and peace, along with those who call on the Lord from a pure heart.',
          'TPT': 'Run as fast as you can from all the ambitions and lusts of youth; and chase after all that is pure.',
        },
      ),

      // Renewing the Mind
      ScriptureVerse(
        category: 'Renewing the Mind',
        reference: 'Romans 12:2',
        texts: {
          'KJV': 'And be not conformed to this world: but be ye transformed by the renewing of your mind, that ye may prove what is that good, and acceptable, and perfect, will of God.',
          'AMP': 'And do not be conformed to this world, but be transformed and progressively changed [as you mature spiritually] by the renewing of your mind.',
          'ESV': 'Do not be conformed to this world, but be transformed by the renewal of your mind, that by testing you may discern what is the will of God.',
          'TPT': 'Stop imitating the ideals and opinions of the culture around you, but be inwardly transformed by the Holy Spirit through a total reformation of how you think.',
        },
      ),
      ScriptureVerse(
        category: 'Renewing the Mind',
        reference: 'Philippians 4:8',
        texts: {
          'KJV': 'Finally, brethren, whatsoever things are true, whatsoever things are honest, whatsoever things are just, whatsoever things are pure, whatsoever things are lovely, whatsoever things are of good report; if there be any virtue, and if there be any praise, think on these things.',
          'AMP': 'Finally, believers, whatever is true, whatever is honorable, whatever is just, whatever is pure, whatever is lovely... think continually on these things.',
          'ESV': 'Finally, brothers, whatever is true, whatever is honorable, whatever is just, whatever is pure, whatever is lovely, whatever is commendable, if there is any excellence, if there is anything worthy of praise, think about these things.',
          'TPT': 'Keep your thoughts continually fixed on all that is authentic and real, honorable and admirable, beautiful and respectful, pure and holy, merciful and kind.',
        },
      ),

      // Grace After Failure
      ScriptureVerse(
        category: 'Grace After Failure',
        reference: '1 John 1:9',
        texts: {
          'KJV': 'If we confess our sins, he is faithful and just to forgive us our sins, and to cleanse us from all unrighteousness.',
          'AMP': 'If we [freely] admit that we have sinned and confess our sins, He is faithful and just and will forgive our sins and cleanse us continually.',
          'ESV': 'If we confess our sins, he is faithful and just to forgive us our sins and to cleanse us from all unrighteousness.',
          'TPT': 'But if we freely admit our sins when his light uncovers them, he will be faithful to forgive us every time.',
        },
      ),
      ScriptureVerse(
        category: 'Grace After Failure',
        reference: 'Psalm 51:10',
        texts: {
          'KJV': 'Create in me a clean heart, O God; and renew a right spirit within me.',
          'AMP': 'Create in me a clean heart, O God, And renew a right and steadfast spirit within me.',
          'ESV': 'Create in me a clean heart, O God, and renew a right spirit within me.',
          'TPT': 'Create a new, clean heart within me. Fill me with pure thoughts and holy desires, ready to please you.',
        },
      ),

      // Strength & Perseverance
      ScriptureVerse(
        category: 'Strength & Perseverance',
        reference: 'Philippians 4:13',
        texts: {
          'KJV': 'I can do all things through Christ which strengtheneth me.',
          'AMP': 'I can do all things [which He has called me to do] through Him who strengthens and empowers me [to fulfill His purpose].',
          'ESV': 'I can do all things through him who strengthens me.',
          'TPT': 'And I find that the strength of Christ’s explosive power infuses me to conquer every difficulty.',
        },
      ),
      ScriptureVerse(
        category: 'Strength & Perseverance',
        reference: 'Isaiah 40:31',
        texts: {
          'KJV': 'But they that wait upon the Lord shall renew their strength; they shall mount up with wings as eagles; they shall run, and not be weary; and they shall walk, and not faint.',
          'AMP': 'But those who wait for the Lord [who expect, look for, and hope in Him] Will gain new strength and renew their power.',
          'ESV': 'But they who wait for the Lord shall renew their strength; they shall mount up with wings like eagles; they shall run and not be weary; they shall walk and not faint.',
          'TPT': 'But those who entwine their hearts with Yahweh will experience divine strength. They will rise up on soaring wings and fly like eagles.',
        },
      ),
    ];
  }
}

class SpiritualCheckInEntry {
  final String dateString;
  bool completed;
  bool morningPrayerLogged;
  bool eveningPrayerLogged;
  bool spokenToGod;
  bool reallyConnected;
  String closenessStatus;
  String? preventingObstacle;
  String? notes;
  String? spokenText;
  String? heardText;
  String? loggedTimeStr;
  // Bible / Quiet Time Reading fields
  bool bibleReadingLogged;
  String? bibleBook;
  String? bibleChapters;
  String? bibleReflection;

  SpiritualCheckInEntry({
    required this.dateString,
    this.completed = false,
    this.morningPrayerLogged = false,
    this.eveningPrayerLogged = false,
    this.spokenToGod = false,
    this.reallyConnected = false,
    this.closenessStatus = 'closer',
    this.preventingObstacle,
    this.notes,
    this.spokenText,
    this.heardText,
    this.loggedTimeStr,
    this.bibleReadingLogged = false,
    this.bibleBook,
    this.bibleChapters,
    this.bibleReflection,
  });

  Map<String, dynamic> toJson() => {
    'dateString': dateString,
    'completed': completed,
    'morningPrayerLogged': morningPrayerLogged,
    'eveningPrayerLogged': eveningPrayerLogged,
    'spokenToGod': spokenToGod,
    'reallyConnected': reallyConnected,
    'closenessStatus': closenessStatus,
    'preventingObstacle': preventingObstacle,
    'notes': notes,
    'spokenText': spokenText,
    'heardText': heardText,
    'loggedTimeStr': loggedTimeStr,
    'bibleReadingLogged': bibleReadingLogged,
    'bibleBook': bibleBook,
    'bibleChapters': bibleChapters,
    'bibleReflection': bibleReflection,
  };

  factory SpiritualCheckInEntry.fromJson(Map<String, dynamic> json) {
    return SpiritualCheckInEntry(
      dateString: json['dateString'],
      completed: json['completed'] ?? false,
      morningPrayerLogged: json['morningPrayerLogged'] ?? false,
      eveningPrayerLogged: json['eveningPrayerLogged'] ?? false,
      spokenToGod: json['spokenToGod'] ?? false,
      reallyConnected: json['reallyConnected'] ?? false,
      closenessStatus: json['closenessStatus'] ?? json['closeness'] ?? 'closer',
      preventingObstacle: json['preventingObstacle'],
      notes: json['notes'],
      spokenText: json['spokenText'],
      heardText: json['heardText'],
      loggedTimeStr: json['loggedTimeStr'],
      bibleReadingLogged: json['bibleReadingLogged'] ?? false,
      bibleBook: json['bibleBook'],
      bibleChapters: json['bibleChapters'],
      bibleReflection: json['bibleReflection'],
    );
  }
}

class PrayerRequest {
  final String id;
  final String requestText;
  final DateTime dateAdded;
  bool isAnswered;
  DateTime? dateAnswered;

  PrayerRequest({
    required this.id,
    required this.requestText,
    required this.dateAdded,
    this.isAnswered = false,
    this.dateAnswered,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'requestText': requestText,
    'dateAdded': dateAdded.toIso8601String(),
    'isAnswered': isAnswered,
    if (dateAnswered != null) 'dateAnswered': dateAnswered!.toIso8601String(),
  };

  factory PrayerRequest.fromJson(Map<String, dynamic> json) {
    return PrayerRequest(
      id: json['id'],
      requestText: json['requestText'] ?? json['request'],
      dateAdded: DateTime.parse(json['dateAdded']),
      isAnswered: json['isAnswered'] ?? false,
      dateAnswered: json['dateAnswered'] != null ? DateTime.parse(json['dateAnswered']) : null,
    );
  }
}
