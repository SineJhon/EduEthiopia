/// Departments and their existing learning subjects.
const Map<String, List<String>> courseSubjectsByDepartment = {
  'Freshman': [
    'Communicative English Language Skills',
    'General Psychology',
    'Geography',
    'Logic and Critical Thinking',
    'Mathematics for Natural Science',
    'Physics',
    'Physical Fitness',
  ],
  'Pre-Engineering': [
    'Anthropology',
    'Applied Mathematics I',
    'C++ Programming',
    'Communicative English II',
    'Entrepreneurship',
    'History of Ethiopia',
    'Introduction to Emerging Technologies',
    'Moral and Civics',
  ],
  'Others': [
    'Anthropology',
    'Communicative English II',
    'Entrepreneurship',
    'General Biology',
    'General Chemistry',
    'History of Ethiopia',
    'Introduction to Emerging Technologies',
    'Moral and Civics',
  ],
};

List<String> courseSubjectsForDepartment(String department) =>
    courseSubjectsByDepartment[department] ?? const <String>[];
